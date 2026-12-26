// Shared by branch-guard, git-guard and luacheck-postedit. Runs on Windows and
// macOS: paths are resolved natively, and repo-relative paths always use "/".
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

export const isWindows = process.platform === 'win32';

// Windows starts a program found in the current folder before one on PATH, so
// a repo could supply its own git.exe. This switches that off for every spawn.
process.env.NoDefaultCurrentDirectoryInExePath = '1';

export function readPayload() {
  try {
    const payload = JSON.parse(fs.readFileSync(0, 'utf8').replace(/^\uFEFF/, ''));
    return payload && typeof payload === 'object' ? payload : null;
  } catch {
    return null;
  }
}

// Synchronous write: process.exit can drop buffered output on a pipe.
export function finish(output, code = 0) {
  if (output) fs.writeSync(code === 0 ? 1 : 2, `${output}\n`);
  process.exit(code);
}

export function denyOutput(reason) {
  return JSON.stringify({
    hookSpecificOutput: {
      hookEventName: 'PreToolUse',
      permissionDecision: 'deny',
      permissionDecisionReason: reason,
    },
  });
}

export function baseDir(payload) {
  return payload.cwd || process.env.CLAUDE_PROJECT_DIR || process.cwd();
}

export function native(p) {
  return isWindows ? p.replace(/\//g, '\\') : p;
}

// Bash reads ~ and a bare cd from HOME, which on Windows can differ from the
// profile folder that PowerShell uses.
export function homeDir(bash) {
  return (bash && process.env.HOME) || os.homedir();
}

// The path a shell command really names: ~ is the home folder unless it is
// quoted (in Bash also when a backslash follows, which escapes the next letter),
// and Git Bash (not PowerShell) spells C:\ as /c/.
export function shellPath(p, { quoted, bash }) {
  const expanded = quoted ? p : p.replace(bash ? /^~(?=\/|$)/ : /^~(?=[\\/]|$)/, () => homeDir(bash));
  return isWindows && bash ? expanded.replace(/^\/([a-z])(\/|$)/i, '$1:/') : expanded;
}

// Drive-relative and root-relative spellings count as rooted on Windows.
export function isRooted(p) {
  return isWindows ? /^([\\/]|[a-z]:)/i.test(p) : p.startsWith('/');
}

// The nearest existing folder above a file, and the rest of the path below it:
// a new file in a new folder still belongs to the repo above it.
export function nearestDir(full) {
  let dir = path.dirname(full);
  const tail = [path.basename(full)];
  while (!fs.existsSync(dir)) {
    const parent = path.dirname(dir);
    if (parent === dir) return null;
    tail.unshift(path.basename(dir));
    dir = parent;
  }
  return { dir, tail: tail.join('/') };
}

export function git(dir, ...args) {
  const r = spawnSync('git', ['-C', dir, ...args], { encoding: 'utf8', windowsHide: true });
  return {
    missing: r.error?.code === 'ENOENT',
    ok: r.status === 0,
    lines: (r.stdout || '').split(/\r?\n/).map((l) => l.trim()),
  };
}
