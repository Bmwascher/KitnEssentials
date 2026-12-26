// PreToolUse hook (Edit|Write): deny edits to addon code while the checkout is on main.
// Exempt: dev/, .claude/, References/, and any non-.lua/.xml file (TOC, CHANGELOG, README,
// docs) so the release workflow keeps working on main.
// The file's repo and branch come from git, asked at the file's nearest existing
// ancestor, so relative paths, 8.3 spellings, the symlinked AddOns folder and a file in
// a folder that does not exist yet all resolve to the same checkout instead of escaping
// a string-prefix check. When git is not on PATH the edit is denied rather than guessed.
// Output contract: silent exit 0 = allow; JSON permissionDecision=deny = block.
import path from 'node:path';
import { baseDir, denyOutput, finish, git, native, nearestDir, readPayload } from './_hook-lib.mjs';

const payload = readPayload();
const file = payload?.tool_input?.file_path;
if (!file || !/\.(lua|xml)$/i.test(file)) finish();

const at = nearestDir(path.resolve(baseDir(payload), file));
if (!at) finish();

const prefix = git(at.dir, 'rev-parse', '--show-prefix');
if (prefix.missing) {
  finish(denyOutput(`git is not on PATH, so the branch of '${file}' cannot be checked before editing addon code. Fix PATH and retry.`));
}
if (!prefix.ok) finish(); // not inside any repo
const rel = prefix.lines[0] + at.tail;
if (/^(dev|\.claude|References)\//i.test(rel)) finish();

const branch = git(at.dir, 'branch', '--show-current');
if (!branch.ok || branch.lines[0].toLowerCase() !== 'main') finish();

finish(denyOutput(`Checkout is on 'main' and '${native(rel)}' is addon code (.lua/.xml). Project rule: never do feature work on main - create or switch to a feature branch first (git switch -c <branch>), then retry the edit. Release files (.toc, CHANGELOG, README, dev/) are exempt from this guard.`));
