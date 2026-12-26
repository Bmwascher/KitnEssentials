// PreToolUse hook (Bash|PowerShell): deny commands that destroy or sweep
// uncommitted work, and shell writes to addon code while the checkout is on
// main. Incidents this guard exists for: `git checkout --` and a
// sabotage-cleanup revert each destroyed live edits despite the standing
// memory rule, and `git add -A` swept a user's in-flight file into an
// unrelated commit.
// Denied git shapes (evaluated per command segment, so a safe segment cannot
// launder an unsafe one; global options between git and the subcommand are
// consumed first):
//   git checkout -- <path> / git checkout <ref> -- <path> / git checkout .
//   git checkout -f/--force/--pathspec-from-file
//   git switch -f/--force/--discard-changes
//   git restore <path>            (without --staged/-S: discards the worktree)
//   git restore --worktree/-W     (discards even alongside --staged)
//   git reset --hard / git clean (except -n/--dry-run) / git stash drop|clear
//   git commit -a/--all           (stages every modified file: the add -A sweep)
//   git add -A / --all / -u / --update / . / -- . / * / ** / :/ / :/* / :(top)*
// Allowed: branch switches (git checkout <branch>), git restore --staged,
// explicit-path staging (a root-relative :/Core/X.lua included), plain git
// stash.
// Denied on main only: writes to .lua/.xml inside the repo, outside dev/,
// .claude/ and References/, through sed -i, >, >>, tee, Set-Content, Out-File,
// Add-Content or Tee-Object. The Edit/Write branch guard cannot see shell
// writes. A cd/Set-Location earlier in the same command moves the directory
// relative targets resolve against (when it may fail or be skipped, both folders
// are checked), and an unquoted ~ and Git Bash /c/ paths are expanded; the repo
// and branch of the target come from git asked at the target's nearest existing
// ancestor, so junction spellings and not-yet-created folders resolve too.
// An optional git-guard.local.mjs beside this file adds machine-local write
// rules. It exports `targets` (a regex source for further file names),
// `isProtected(full)` and `denyReason({ top, rel, branch, where })`. The regex
// may not use numbered backreferences or a group named q, quoted or bare. When
// the file does not load or one of its rules throws, the rules here still run
// and an allowed call reports the error (not in Antigravity).
// Known limits: `git checkout <path>` without `--` is indistinguishable from a
// branch switch by text alone and is allowed. Matching is textual over the
// whole command, quoted strings included, so a command that merely mentions a
// denied shape (echo, grep, a script body) is denied too; put the shape in a
// variable when it must appear. PowerShell expands a quoted ~ as well; the hook
// reads it as a folder of that name. A write target with a space in it is
// recognized only in quotes, and one that holds ; | & < or > not at all; a cd
// operand with a space counts as unresolved, and a cd behind (, { or if is not
// seen. When git itself is not on PATH the write guard denies addon-code writes
// rather than guessing the branch.
// Output contract: silent exit 0 = allow; JSON permissionDecision=deny = block.
// Antigravity sends the command as toolCall.args.CommandLine and expects {} or
// {"decision":"deny"} instead.
import fs from 'node:fs';
import path from 'node:path';
import { baseDir, denyOutput, finish, git, homeDir, isRooted, native, nearestDir, readPayload, shellPath } from './_hook-lib.mjs';

const payload = readPayload();
if (!payload) finish();
const isAgy = Boolean(payload.hookEventName || payload.toolCall || payload.workspacePaths);
const bash = payload.tool_name === 'Bash';
const cmd = isAgy ? payload.toolCall?.args?.CommandLine : payload.tool_input?.command;

function allow() {
  finish(isAgy ? '{}' : '');
}
function deny(reason) {
  finish(isAgy ? JSON.stringify({ decision: 'deny', reason }) : denyOutput(reason));
}
if (!cmd) allow();

// `git`, then any global options: ones that take a separate value (-C, -c,
// --git-dir, --work-tree, ...), long flags with or without =value, and the
// short pager flags.
const VAL = String.raw`("[^"]*"|'[^']*'|\S+)`;
// A whole option token may itself be quoted ('--work-tree=C:/a b').
const OPT = String.raw`(-[cC]\s+${VAL}|--(git-dir|work-tree|namespace|exec-path|super-prefix|config-env|attr-source)(=${VAL}|\s+${VAL})|--[a-z-]+(=${VAL})?|-[pP]|'-[^']*'|"-[^"]*")`;
const GIT = String.raw`git(\.exe)?(\s+${OPT})*`;
const gitCmd = (rest, flags = 'i') => new RegExp(GIT + rest, flags);

const RE = {
  any: gitCmd(String.raw`\s+(checkout|switch|restore|add|commit|reset|clean|stash)\b`),
  checkoutPath: gitCmd(String.raw`\s+checkout\b[^>]*\s--(\s|$)`),
  checkoutDot: gitCmd(String.raw`\s+checkout\s+\.(\s|$)`),
  checkoutForce: gitCmd(String.raw`\s+checkout\b.*\s(-[a-zA-Z]*f[a-zA-Z]*|--force|--pathspec-from-file(=\S+)?)(\s|$)`, 's'),
  switch: gitCmd(String.raw`\s+switch\b`),
  restore: gitCmd(String.raw`\s+restore\b`),
  reset: gitCmd(String.raw`\s+reset\b`),
  clean: gitCmd(String.raw`\s+clean\b`),
  stashDrop: gitCmd(String.raw`\s+stash\s+(drop|clear)\b`),
  commit: gitCmd(String.raw`\s+commit\b`),
  add: gitCmd(String.raw`\s+add\b`),
  addArgs: new RegExp(String.raw`.*?${GIT}\s+add\b`, 'gis'),
};

// Flag tests are case-sensitive: `-S` (staged) and `-s` (--source) differ.
function gitReason(seg) {
  if (!RE.any.test(seg)) return null;
  if (RE.checkoutPath.test(seg) || RE.checkoutDot.test(seg) || RE.checkoutForce.test(seg)) {
    return 'git checkout with a pathspec or --force discards uncommitted work (standing rule: never git checkout unstaged changes - it has destroyed live edits before). Stash or commit first, or copy the file aside; branch switches without a pathspec are allowed.';
  }
  if (RE.switch.test(seg) && /\s(-[a-zA-Z]*f[a-zA-Z]*|--force|--discard-changes)(\s|$)/.test(seg)) {
    return 'git switch -f/--discard-changes throws away uncommitted work (same standing rule as git checkout --). Stash or commit first; a plain branch switch is allowed.';
  }
  if (RE.restore.test(seg)) {
    const staged = /(\s|^)(--staged|-S)\b/.test(seg);
    const worktree = /(\s|^)(--worktree|-W)\b/.test(seg);
    if (!staged || worktree) {
      return 'git restore that touches the working tree discards uncommitted work (same standing rule as git checkout --). Use git restore --staged to unstage, or stash/copy before discarding.';
    }
  }
  if (
    (RE.reset.test(seg) && /\s--hard(\s|$)/.test(seg)) ||
    (RE.clean.test(seg) && !/\s(-[a-zA-Z]*n[a-zA-Z]*|--dry-run)(\s|$)/.test(seg)) ||
    RE.stashDrop.test(seg)
  ) {
    return 'This git command discards uncommitted or stashed work (standing rule: never discard without an explicit instruction). Copy the work aside first, or ask.';
  }
  // A cluster whose first letter takes an argument (-m, -C, -c, -F, -t, -u,
  // -S) carries that argument attached, so an `a` inside it is not the flag.
  if (RE.commit.test(seg) && /\s(--all|-(?![mCcFtuS])[a-zA-Z]*a[a-zA-Z]*)(\s|$)/.test(seg)) {
    return "git commit -a stages every modified file (family AGENTS.md git rules: stage by explicit path - the index may carry someone else's in-flight edits). git add the files you mean, then commit.";
  }
  if (RE.add.test(seg)) {
    for (const t of seg.replace(RE.addArgs, '').split(/\s+/)) {
      const bare = t.replace(/^["']+|["']+$/g, '');
      // Clustered short options count too (`-uv`, `-Av`). Dots, bodies made
      // only of stars and slashes, and any magic pathspec (:/ or :(...)) with
      // such a body name the whole tree.
      if (/^(\.|\.\/[*/]*|[*/]+|:(\([^)]*\))?[*/]*|--all|--update)$/i.test(bare) || /^-[a-zA-Z]*[uA]/.test(t)) {
        return "Blanket staging is banned (family AGENTS.md git rules: stage by explicit path - git add -A once swept a user's in-flight file into an unrelated commit). List the files you mean to stage.";
      }
    }
  }
  return null;
}

// Each chained segment is evaluated independently: `git restore --staged A &&
// git restore B` must not let the first segment's --staged bless the second.
// The elements at odd positions are the separators; the & of 2>&1 is not one, and
// an operator at the end of a line goes on with the next line.
const segments = String(cmd).replace(/(&&|\|\||\|)(?:\s|\\\r?\n)+/g, '$1 ').split(/(\r?\n|&&|\|\||[;|]|(?<!>)&(?!>))/);
for (const seg of segments) {
  const reason = gitReason(seg);
  if (reason) deny(reason);
}

// Every target of a command is judged: an exempt one must not hide the next.
// `after` is what must come before the targets in the segment.
function writeShapes(name) {
  const target = String.raw`(?:(?<q>["'])(?<quoted>(?:[^"'|;&<>]*\s)?(?:${name}))\k<q>|["']?(?<bare>${name})["']?)(?=[\s"'|;&)]|$)`;
  const each = (source) => new RegExp(source, 'gi');
  return [
    { after: /\bsed(\.exe)?\s+(-[a-zA-Z]*i|--in-place)/i, target: each(String.raw`\s${target}`) },
    { after: /\btee(\.exe)?(?=\s)/i, target: each(String.raw`\s${target}`) },
    { target: each(String.raw`>{1,2}\s*${target}`) },
    { target: each(String.raw`\b(Set-Content|Out-File|Add-Content|Tee-Object)\b[^|;&]*?(-(Literal|File)?Path\s+|\s)${target}`) },
  ];
}
function targetsOf(seg, { after, target }) {
  const found = after?.exec(seg);
  if (after && !found) return [];
  return [...seg.slice(found ? found.index + found[0].length : 0).matchAll(target)].map((m) => m.groups);
}
// The local names are matched in a pass of their own, so a local target earlier
// in a command cannot hide an addon write from the rule here.
const WRITES = writeShapes(String.raw`[^\s"'|;&<>]+\.(lua|xml)`);
const localUrl = new URL('./git-guard.local.mjs', import.meta.url);
let local = null;
let localError = '';
function localFailed(e) {
  localError = `git-guard.local.mjs failed, so its rules are off: ${e}`;
  return null;
}
try {
  if (fs.existsSync(localUrl)) {
    local = await import(localUrl.href);
    WRITES.push(...writeShapes(local.targets));
  }
} catch (e) {
  localFailed(e);
}
function askLocal(rule, arg) {
  try {
    return local?.[rule](arg) ?? null;
  } catch (e) {
    return localFailed(e);
  }
}

// cwd is null after a directory change the hook could not resolve.
function writeReason({ quoted, bare }, cwd) {
  const t = native(shellPath(quoted ?? bare, { quoted: quoted !== undefined, bash }));
  const isAddon = /\.(lua|xml)$/i.test(t);
  if (cwd === null && !isRooted(t)) {
    return isAddon
      ? `An earlier directory change in this command cannot be resolved, so the branch of '${t}' cannot be checked before a shell write to addon code. Use an absolute path or the Edit tool.`
      : null;
  }
  const full = path.resolve(cwd ?? '', t);
  const at = nearestDir(full);
  if (!at) return null;
  // Two lines: the toplevel, then the prefix (empty at the top).
  const repo = git(at.dir, 'rev-parse', '--show-toplevel', '--show-prefix');
  if (repo.missing) {
    return isAddon || askLocal('isProtected', full)
      ? `git is not on PATH, so the branch of '${t}' cannot be checked before a shell write to ${isAddon ? 'addon' : 'protected'} code. Use the Edit tool, or fix PATH.`
      : null;
  }
  if (!repo.ok || !repo.lines[0]) return null;
  const rel = (repo.lines[1] || '') + at.tail;
  if (isAddon && /^(dev|\.claude|References)\//i.test(rel)) return null;
  const branch = git(at.dir, 'branch', '--show-current').lines[0];
  let where = `'${full}' (repo path '${native(rel)}', branch '${branch}')`;
  if (!isRooted(t)) {
    where += `. The relative path '${t}' resolved against '${cwd}'; git -C does not change that directory`;
  }
  if (!isAddon) return askLocal('denyReason', { top: path.resolve(repo.lines[0]), rel, branch, where });
  if (branch.toLowerCase() !== 'main') return null;
  return `Checkout is on 'main' and this command writes addon code: ${where}. Project rule: never do feature work on main - switch to a feature branch first (git switch -c <branch>). Shell writes are guarded here because the Edit/Write branch guard cannot see them.`;
}

// Directory tracking across segments: cd/pushd move, popd restores, and a
// target the hook cannot resolve (a variable, `cd -`, a missing operand) makes
// the directory null, after which relative writes are denied rather than
// resolved against the wrong place. `cwds` holds every folder the shell may be
// in, because a change does not always take:
// - Behind && or to no existing folder, it may not run or may fail. What follows
//   in its && chain runs only if it worked, so the old folders wait in `stayed`
//   and join when the chain ends.
// - Behind || it may be skipped, and in a pipe it moves a subshell only. What
//   follows runs either way, so the old folders join at once.
// - An & runs the whole list before it in a subshell: the folders of the list's
//   start join.
// The directory stack is unknown after any of these, and a popd may then end in
// any folder the command has been in, or in none known.
const workspace = Array.isArray(payload.workspacePaths) ? payload.workspacePaths[0] : null;
let cwds = [path.resolve(!payload.cwd && isAgy && workspace ? workspace : baseDir(payload))];
let listStart = cwds;
let stayed = [];
const visited = new Set(cwds);
const stack = [];
const join = (dirs) => { cwds = [...new Set([...cwds, ...dirs])]; };
const isFolder = (dir) => fs.existsSync(dir) && fs.statSync(dir).isDirectory();
for (const [i, seg] of segments.entries()) {
  if (i % 2) {
    if (seg !== '&&' && seg !== '|') {
      join(stayed);
      stayed = [];
      if (seg === '&') {
        join(listStart);
        stack.length = 0;
      }
      if (seg !== '||') listStart = cwds;
    }
    continue;
  }
  const from = cwds;
  const mayStay = /^\|/.test(segments[i - 1] ?? '') || segments[i + 1] === '|';
  const conditional = mayStay || segments[i - 1] === '&&';
  const keepOld = () => (mayStay ? join(from) : stayed.push(...from));
  if (/^\s*(popd|Pop-Location)\b/i.test(seg)) {
    cwds = stack.pop() ?? [null, ...visited];
    if (conditional) {
      stack.length = 0;
      keepOld();
    }
    continue;
  }
  const move = seg.match(/^\s*(?<verb>cd|chdir|pushd|sl|Set-Location|Push-Location)\b(?<rest>.*)$/is);
  if (move) {
    const rest = move.groups.rest.trim();
    const pushes = /^(pushd|Push-Location)$/i.test(move.groups.verb);
    const operand = rest.match(/^(-(Literal)?Path\s+)?(?<q>["']?)(?<d>[^\s"'$`]+)["']?\s*$/i)?.groups;
    if (operand && operand.d !== '-') {
      const d = shellPath(operand.d, { quoted: operand.q !== '', bash });
      // An absolute change is known again whatever came before.
      cwds = from.map((dir) => (dir === null && !isRooted(d) ? null : path.resolve(dir ?? '', d)));
    } else {
      cwds = [rest === '' && !pushes ? homeDir(bash) : null];
    }
    for (const dir of cwds) if (dir !== null) visited.add(dir);
    const certain = !conditional && cwds.every((dir) => dir === null || isFolder(dir));
    if (!certain) keepOld();
    if (pushes && certain) stack.push(from);
    else if (pushes) stack.length = 0;
    continue;
  }
  for (const write of WRITES) {
    for (const target of targetsOf(seg, write)) {
      for (const cwd of cwds) {
        const reason = writeReason(target, cwd);
        if (reason) deny(reason);
      }
    }
  }
}
if (localError && !isAgy) finish(localError, 1);
allow();
