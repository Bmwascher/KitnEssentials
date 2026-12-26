// PostToolUse hook (Edit|Write): run luacheck, then the wowlua-ls check, on
// the edited .lua file.
// Clean file -> exit 0 with zero output (costs no tokens).
// Warnings/errors -> exit 2 with luacheck output on stderr, which Claude Code
// feeds back to the model as blocking feedback so it fixes them immediately.
// The file's repo comes from git, asked from the file's own directory, so
// relative paths, 8.3 spellings and the symlinked AddOns folder are linted
// against the repo's own .luacheckrc instead of escaping a string-prefix check.
// Fail-open by design: with git, luacheck or .luacheckrc missing the edit is
// not blocked; the pre-push gate and CI still lint everything.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { baseDir, finish, git, isWindows, native, readPayload } from './_hook-lib.mjs';

const payload = readPayload();
const file = payload?.tool_input?.file_path;
if (!file || !/\.lua$/i.test(file)) finish();

const full = path.resolve(baseDir(payload), file);
if (!fs.existsSync(full)) finish();

// Two lines: the toplevel, then the prefix (empty at the top).
const repo = git(path.dirname(full), 'rev-parse', '--show-toplevel', '--show-prefix');
if (!repo.ok || !repo.lines[0]) finish();
const root = path.resolve(repo.lines[0]);
if (!fs.existsSync(path.join(root, '.luacheckrc'))) finish();

// Fast-skip paths .luacheckrc excludes anyway (it also self-skips via exclude_files).
const relPosix = (repo.lines[1] || '') + path.basename(full);
if (/^(Libs|References)\//i.test(relPosix)) finish();
const rel = native(relPosix);

// Windows launchers only on Windows: Git Bash puts ~/bin first, and its
// extensionless sh shim cannot be started here. An app opened from the macOS
// Dock can miss the Homebrew and LuaRocks folders on PATH, so those are added.
function findLuacheck() {
  const dirs = (process.env.PATH || '').split(path.delimiter).filter(Boolean);
  let names = ['luacheck'];
  if (isWindows) {
    names = ['luacheck.exe', 'luacheck.bat', 'luacheck.cmd'];
    if (process.env.LOCALAPPDATA) dirs.push(path.join(process.env.LOCALAPPDATA, 'Programs', 'luacheck'));
  } else {
    dirs.push('/opt/homebrew/bin', '/usr/local/bin', path.join(os.homedir(), '.luarocks', 'bin'));
  }
  for (const dir of dirs) {
    for (const name of names) {
      const candidate = path.join(dir, name);
      if (fs.existsSync(candidate)) return candidate;
    }
  }
  return null;
}

const luacheck = findLuacheck();
if (!luacheck) finish(); // tool missing: don't block every edit

// Lint by repo-relative path from the repo root so exclude_files and the
// per-directory overrides in .luacheckrc match the same spelling.
const opts = { cwd: root, encoding: 'utf8', windowsHide: true };
const flags = ['--config', '.luacheckrc', '--no-color'];
const lint = /\.(bat|cmd)$/i.test(luacheck)
  ? spawnSync('cmd.exe', ['/d', '/s', '/c', `""${luacheck}" "${rel}" ${flags.join(' ')}"`], { ...opts, windowsVerbatimArguments: true })
  : spawnSync(luacheck, [rel, ...flags], opts);

const problems = [];
if (!lint.error && lint.status !== 0) {
  problems.push(`${lint.stdout || ''}${lint.stderr || ''}`.trimEnd());
  problems.push(`luacheck reported issues in ${rel} - fix them now (config: .luacheckrc).`);
}

// wowlua-ls type and secret-value diagnostics for the same file. The whole
// tree is checked (about a second) because the cross-file context is what
// makes the secret tracking accurate; exit 3 means the tool is absent here
// and the pre-push gate is the backstop. The wrapper script is Windows-only.
const wowlua = path.join(root, 'dev', 'scripts', 'wowlua-check.ps1');
if (isWindows && fs.existsSync(wowlua)) {
  const wl = spawnSync('pwsh', ['-NoProfile', '-NonInteractive', '-File', wowlua, '-Path', rel], opts);
  if (wl.status === 1) {
    problems.push(`${wl.stdout || ''}${wl.stderr || ''}`.trimEnd());
    problems.push(`wowlua-ls reported warnings in ${rel} - fix them now (rules: .claude/rules/wowlua-annotations.md).`);
  }
}

if (problems.length) finish(problems.join('\n'), 2);
finish();
