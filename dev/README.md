# KitnEssentials headless tests

Static analysis + headless unit/smoke tests that run **outside** the game, as a
fast layer *under* in-game `/reload` testing. They do **not** replace it —
anything visual, secure-frame, taint, EditMode, or true event-sequence behavior
is still verified in-game.

All of this tooling is **git-tracked but stripped from the player zip** via
`.pkgmeta` `ignore:`. Players never receive `dev/`, `.busted`, `.luacheckrc`,
or `.github/`.

## What runs

| Layer | Tool | Catches |
|-------|------|---------|
| Static analysis | `luacheck` | typo'd/undefined globals, unused vars, shadowing (12.0 API contract lives in `.luacheckrc`) |
| Compile smoke | `busted` → `dev/spec/smoke_spec.lua` | syntax errors in any shipped `Core/`, `Modules/`, `GUI/`, `KitnEssentials_Options/`, `KitnEssentials_Data/` file (one check per file; `dev/spec/data_build_spec.lua` builds each stored source) |
| Unit specs | `busted` → `dev/spec/*_spec.lua` | logic in pure + API-adjacent code |

### The honesty boundary (read this before trusting a mock)

`dev/spec/_wow_mock.lua` stubs only what a test touches. A mock verifies *"does my
code branch correctly given a value I **declare** secret/restricted"* — **not**
*"is my understanding of 12.0 secret/taint semantics correct."* True
secret/taint runtime behavior is in-game-only. Tests that lean on declared
secret values say so in comments; keep that distinction when adding specs.

### Testability tiers

- **Tier 1 — pure data/logic** (e.g. `Core/Interrupts.lua`): load and assert directly, no mock.
- **Tier 2 — logic around the WoW API** (e.g. `Core/Secret.lua`): drive via `dev/spec/_wow_mock.lua`; deterministically fire events through recorded frame handlers.
- **Tier 3 — frame layout / visual / EditMode / GUI**: in-game only. Out of scope here.
- **Lint specs** (`dev/spec/lint/`): schema and cross-table walks over curated
  data. They run with the suite but pin data shape, not behavior; a behavior
  spec never lives there and a data pin never lives outside it.

## Running

From the repo root:

```sh
busted            # unit specs + compile smoke
luacheck .        # static analysis (strict — zero-warning baseline since 2026-06-11)
```

## One-time local setup

### Second addon folder (settings pages)

The settings pages ship as their own load-on-demand addon,
`KitnEssentials_Options/` at the repo root. The AddOns folder needs a second
junction to it, made once per machine with the game closed: the client reads
the AddOns folder list at launch, so a `/reload` does not pick up a new
folder. From PowerShell:

    cmd /c mklink /J "C:\Program Files (x86)\World of Warcraft\_retail_\Interface\AddOns\KitnEssentials_Options" "$HOME\Documents\KitnDev\KitnEssentials\KitnEssentials_Options"

On a branch without the folder the junction dangles and the client lists
nothing for it.

### Third addon folder (Forever data tables)

Forever's data tables ship as one load-on-demand addon, `KitnEssentials_Data/`
at the repo root, whose only manifest is `KitnEssentials_Data_Forever.toc`. Each
client's AddOns folder needs a junction to it, made once per machine with the
game closed, and the client then needs a restart. Retail never loads the
folder; its junction is there so the retail smoke can read how that client
treats it. From PowerShell:

    cmd /c mklink /J "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\KitnEssentials_Data" "$HOME\Documents\KitnDev\KitnEssentials\KitnEssentials_Data"

    cmd /c mklink /J "C:\Program Files (x86)\World of Warcraft\_retail_\Interface\AddOns\KitnEssentials_Data" "$HOME\Documents\KitnDev\KitnEssentials\KitnEssentials_Data"

On a branch without the folder the junction dangles and the client lists
nothing for it.

A later table adds one generated file, written through
`dev/scripts/_data_source.lua`, and one toc line with the file conditions. Its
module loads it the way `Scout:LoadData` does, and these steps belong to the
folder: out of combat only, deferring to `PLAYER_REGEN_ENABLED`;
`C_AddOns.DoesAddOnExist` before `C_AddOns.LoadAddOn`; `KE.BuildData` with the
table's name; the whole path timed; and on any failure one chat line with the
reason, no error, and nothing added.

### Windows (hererocks — Lua 5.1.5, matching WoW and CI)

The suite runs under Lua **5.1.5** everywhere (WoW's embedded major version):
a dedicated hererocks tree holds the interpreter plus busted/luacov, wired up
by the scoop LuaRocks. Needs python and a C compiler (mingw gcc) on PATH.

```powershell
scoop install luarocks
python -m pip install hererocks
python -m hererocks "$HOME\Documents\KitnDev\tools\lua51" -l 5.1.5
luarocks --lua-version=5.1 --lua-dir="$HOME\Documents\KitnDev\tools\lua51" --tree="$HOME\Documents\KitnDev\tools\lua51" install busted 2.3.0-1
luarocks --lua-version=5.1 --lua-dir="$HOME\Documents\KitnDev\tools\lua51" --tree="$HOME\Documents\KitnDev\tools\lua51" install luacov 0.17.0-1
luarocks --lua-version=5.1 --lua-dir="$HOME\Documents\KitnDev\tools\lua51" --tree="$HOME\Documents\KitnDev\tools\lua51" install luacheck
```

The tree is not relocatable: hererocks writes its absolute path into the
`bin\*.bat` launchers, `activate.ps1`, `luaconf.h` and the manifest, and
compiles it into `lua51.dll` as the default `package.path`. After a folder
move, rewrite the text files or rebuild with the commands above.

luacheck must be the LuaRocks rock (runs through the tree's `lua.exe`), NOT
the standalone `luacheck.exe` from scoop/GitHub releases: that binary is
unsigned and Windows 11 **Smart App Control** blocks it outright
(CodeIntegrity events 3033/3077; SAC has no per-file exclusions). Confirmed
2026-07-03 — the old standalone exe is parked at
`%LOCALAPPDATA%\Programs\luacheck\luacheck.exe.sac-blocked`.

(Skip hererocks' own LuaRocks (`-r`) — its Windows installer is broken; the
scoop LuaRocks manages the tree fine via `--lua-version/--lua-dir/--tree`.)

Prepend the tree's `bin` to your **user PATH** so `lua`, `busted`, and
`luacov` (and the pre-push hook) resolve from it:

```powershell
[Environment]::SetEnvironmentVariable(
  "Path", "$HOME\Documents\KitnDev\tools\lua51\bin;" + [Environment]::GetEnvironmentVariable("Path","User"), "User")
```

Git Bash does not search PATHEXT, so it cannot run the `.bat` launchers by
plain name. Add sh shims in `~/bin` (first on Git Bash's PATH); they live
outside the tree so a rebuild keeps them, and name the `.bat` by absolute
path so no other `luacheck` on PATH can win:

```sh
mkdir -p ~/bin
for t in busted luacheck luacov; do
  printf '#!/bin/sh\nexec "%s/Documents/KitnDev/tools/lua51/bin/%s.bat" "$@"\n' "$HOME" "$t" > ~/bin/$t
done
```

### Linux / WSL / the cloud

```sh
bash dev/scripts/setup-lua-toolchain.sh
```

CI no longer uses this; it remains for Claude Code cloud environments — point
the **Claude Code on the web** environment setup script at it so cloud
sessions have `luacheck` + `busted` and the recurring "no Lua interpreter / no
busted on this box" message stops.

## Pre-push gate (optional)

```sh
git config core.hooksPath dev/githooks
```

Runs the comment and commit-message guards over the pushed range, then
`luacheck` on the Lua files the push changes (the whole tree on a
`.luacheckrc` change or when the changed set cannot be read), `busted` on
a push to main only, and wowlua-ls, all blocking. A feature push lints the
working tree; a push to main always tests the pushed commit itself, in a
temporary checkout of it. Also
prints a non-blocking note when `.luacheckrc` drifts from the local WoW API
reference (see `dev/scripts/check-luacheckrc-drift.lua`), when a file the
Forever client loads uses a Retail-only API or Blizzard global
(`dev/scripts/check-forever-api.lua`), and when `References/`
breaks the folder rule (`dev/scripts/check-references-folders.lua`; the same
check runs at Claude Code session start). Override a single
push with `git push --no-verify`. On a feature push, a tool that isn't on
PATH is skipped with a notice (CI still runs everything); a push to main
blocks when luacheck or busted is missing, because it lands before CI runs.

The `commit-msg` and `pre-commit` guards match against a word list kept in
`dev/githooks/upstream-names.local.sh`, which is gitignored: this repo is
public, and publishing the list leaks the provenance the guards exist to keep
out of history and shipped comments. The list has no tracked copy, so keep a
private copy outside the checkout and restore it from there after a re-clone,
alongside `.claude/` and `AGENTS.md`. Both guards block outright when the file
is absent rather than waving everything through. Format:

```sh
stems='a|b|c'      # reference sources, matched anywhere in a token
shorts='x|y'       # their short forms, matched at word boundaries only
compat='d|e'       # addons the project legitimately names, see below
provenance='...'   # the vocabulary, dates included, that makes a compat name a leak
namesCI='F|G'      # people/agents, word-bounded, case-insensitive
namesCS='H|I'      # people/agents that double as plausible WoW words, capitalized only
```

`stems` and `shorts` block on sight. `compat` holds addons KE detects, skins,
or stands modules down under, so their names belong in ordinary entries and
comments; those block only where `provenance` matches the same message or
comment line — "stand down when ElvUI handles skinning" passes, "port the
ElvUI skin path" does not. Moving a name between the two sets is a one-line
edit, and beats living on `--no-verify`.

`commit-msg` uses `stems`, `shorts`, `compat`, and `provenance`; `pre-commit`
uses all of those plus `namesCI` and `namesCS`. A guard blocks when any set it
needs is missing or empty.

Every guard also blocks origin vocabulary that names no addon: "the upstream
reference", "reference fix", "build 745", "ported verbatim". An unnamed
upstream is still provenance; a message or comment says what the change does
and why it is right, never where it came from. That pattern is `ng_origin` in
`dev/githooks/lib/name-guards.sh`, tracked because it is ordinary English, and
it scrubs the API reference clone first so "api reference" and
"reference build 12.1.0.69382" pass.

`dev/scripts/*.lua` comments get a second scan with the provenance rules
only: the names, the short names, the origin vocabulary and the compat gate,
but not the history and date rules, because tooling comments legitimately
cite `References/` paths, dates and `file.lua:N` positions.
`check-references-folders.lua` stays out of it, since it documents the
`References/` folder rule. `pre-commit` and `pre-push` run it beside the
shipped scan; `ng_dev_paths` in `dev/githooks/lib/name-guards.sh` is its path
set. The extractor reads Lua and XML comments only, so `.ps1` and `.sh` files
are swept by hand.

`pre-commit` also reads the added code lines of the staged diff (comments
stripped) and blocks `COMBAT_LOG_EVENT_UNFILTERED`,
`CombatLogGetCurrentEventInfo(` and `self:RegisterUnitEvent(`, and blocks a
new `function KE:Name` whose name has no stub in the staged
`dev/Annotations/KE.lua`. `pwsh dev/scripts/test-claude-hooks.ps1` covers
these cases too.

`pre-push` then re-runs both scans, blocking, over everything the push would
publish, one commit at a time: each commit's own added comments and its own
message. The commit-time hooks are skippable with `--no-verify` and other
tools commit without them at all, so this is the last gate before anything
reaches the remote. Per commit rather than end to end, because a comment
added in one commit and removed in a later one never shows up in a range diff
yet still publishes. Tag pushes are scanned too, since a tag carries commits
of its own.

The commit set is whatever the destination remote does not have: bounded by
the sha git advertises when this clone holds that object, and otherwise by
what `git ls-remote` says that remote carries right now, since local tracking
refs go stale when a branch is deleted or rewritten and a stale ref would
subtract commits the remote never had. Only shas this clone holds can be
subtracted, so the answer over-scans at worst, and a remote that cannot be
answered subtracts nothing at all rather than falling back to the stale refs
this exists to avoid, and says so. Any failure to READ a commit or list a
range blocks the push instead of reading as a clean scan. Merges are diffed against their first
parent, so a comment invented while resolving a conflict is caught. Block
comments are followed through their body lines, which carry no delimiter of
their own, in Lua at any bracket level and in XML. All three hooks share one
matcher, `dev/githooks/lib/name-guards.sh`, and refuse to run without it or
without a valid word list.

One gap is known and left open. A line added INSIDE a block comment whose
opener the hunk does not contain reads as ordinary code, because a diff
carries no state from above the hunk. Closing it means scanning the postimage
of each changed file rather than the diff, which would also promote Lua long
strings from an accepted false positive to a correctness requirement.

Which tier a name belongs in is not a judgment call: anything this project
names in its own comments goes in `compat`, including a module that kept the
title it was ported under and an addon the conflict registry documents.
`compat` is matched inside words, not at word boundaries, so a short entry
carries `\b` bounds, or a three-letter name matches inside longer words.
`stems` is for names that never legitimately appear. The list is gitignored,
so no diff review can check that, and

```sh
bash dev/scripts/check-comment-guards.sh
```

is what does: it loads the list and fails if any name in `stems`, `shorts`,
`namesCI` or `namesCS` appears in a shipped comment at HEAD. It reads the
committed tree,
so an uncommitted edit cannot talk it into passing, and it feeds each file to
the hooks' own extractor as a synthetic diff, so block comment bodies are read
by the one parser rather than a second approximation of it. Run it after every
list edit; it takes about half a minute. It also reports pre-existing
provenance and history references, which nothing enforces, since the hooks
only ever read added lines.

## Spelling

The project writes American English everywhere: comments, help strings,
docs, identifiers. `dev/scripts/check-spelling.sh` is the gate: `pre-commit`
runs it with `--staged` on the added lines of every staged file, and the
`spelling` job in `lint.yml` runs it over every tracked text file. Blizzard
identifiers and game item names that carry a British spelling are scrubbed
by the allow list at the top of the script; extend that list, never the
pattern. The sweep that converted the tree used a case-preserving rewrite
over comments, strings and identifiers alike, so a renamed helper is the
same name everywhere.

`Libs/` is out of scope: the comment rules govern what this project writes,
not the third-party code it embeds, and upstream library headers carry dates
and version stamps by right.

Version forms the history ban catches: a dotted release such as `v1.20.0`,
and a bare internal build number of two to four digits such as `v828`. The
bare form is token-bounded rather than digit-bounded as the dates below are:
a stamp is always its own word in prose, so `pre-v828` and `backup_v828`
block while `savev828` does not, a letter running into the `v` being the tell
that it is an identifier. It needs two digits, so a `v1` major stays clear.
Neither form records anything a reader can open, which is the objection to
both. Measured over the whole codebase when the rule was added: 34 hits, no
false positives.

Date forms the comment ban catches: a numeric triple in either order, with
`/`, `-` or `.` as the separator, the same one twice; and a whole month word
in any case, separated from its year by spaces, tabs or a comma. So
`2026-05-10`, `2026/05/10`, `2026.05.10`, `05/10/2026`, `05-10-2026`,
`05.10.2026`, `05/10/26`, `10-05-26` and `August 2026` all block, and so do
the same forms embedded in a timestamp or a filename, such as
`2026-05-10T14:30` and `backup_2026-05-10`.

Three deliberate exclusions keep it off this codebase's own vocabulary. The
month must be a word of its own, or "augmentation 2026" reads as a date. A
two-digit year needs one component that can be a month and another that can be
a day, so spell range and rank lists such as `30/33/36` stay clean. And a
two-digit year does not take the dot, because `8.6.10` is a version string;
`05.10.26` therefore passes. What is left is a rank triple in date shape,
`5/10/15`, which blocks.

## Updating the API reference

```sh
lua dev/scripts/update-api-reference.lua
lua dev/scripts/update-api-reference.lua --client forever
```

The first command fast-forwards the `.wow-api-reference` clone (and the
BlizzardInterfaceResources clone) to the live build, then reports every API
change since the last update that intersects KE's used surface — removed or
changed functions/events/enums you use, C-side global/CVar changes, and
notable additions. Exit 1 means something you use changed — read the
report before coding. `--report-only` re-prints without fetching;
`--seed` re-baselines. Snapshots live in
`KitnDev\tools\wow-reference\api-drift-snapshots\`, beside the clones.

The second runs the same watch for the Forever client: it fast-forwards the
Forever clone (`wow-api-reference-forever`), keeps its own snapshot, and
counts as used only what the files in `load-list.lua --client camelot` use.
It tracks no C-side dump, and it stops with an error when the clone is
missing; the script never creates it.

## Two clients

```sh
lua dev/scripts/smoke-clients.lua [base]
lua dev/scripts/check-forever-api.lua
```

`smoke-clients.lua` prints, for each file a branch changed against `base`
(default `main`), whether Retail, Forever or both load it, and ends with the
clients the branch must be smoked on.

`check-forever-api.lua` reads every file the Forever client loads and reports
a use of something only Retail has: an API the Forever docs lack, or a
Blizzard global that Forever's own UI source defines in no file it loads. A
use that is guarded at run time goes in `dev/scripts/forever-api-allow.lua`
with its reason; exit 1 means an unlisted use, or a listed one that is gone.

## Updating the embedded libraries

```powershell
pwsh dev/scripts/check-lib-updates.ps1
pwsh dev/scripts/check-lib-updates.ps1 -Update LibSpecialization
```

Players get exactly the library versions pinned under `externals` in
`.pkgmeta`, and `Libs/` holds the same files. The first command lists every
pin that upstream has moved past; it also runs at Claude Code session start,
asking upstream at most once per 20 hours. `-Update <name>` (feature branch
only) moves the pin to the newest tag or HEAD, or to `-To <ref>`, and
rebuilds `Libs/<name>` the way the packager would. Library code ships, so the
bump gets a `/reload` smoke, then the Package check workflow confirms the zip
matches. The script header holds the rules.

LibRangeCheck-3.0 is the exception: it is no external, because its tracked
copy carries a local fix. `dev/scripts/tracked-libs.psd1` records its
upstream base and the fixed line; the first command reports when upstream
moves past that base or the line goes missing, and `-Update` refuses it and
prints the hand process instead.

## wowlua-ls checker

`dev/scripts/wowlua-check.ps1` runs the standalone wowlua-ls release in
`KitnDev\tools\wowlua-ls\` (no VS Code needed; `WOWLUA_LS` overrides the
path). Install it, or update it by hand, with:

```powershell
pwsh dev/scripts/update-wowlua-ls.ps1
```

It verifies the download against the release's `checksums.txt` and keeps the
replaced binary as `wowlua_ls.previous.exe`.

## Weekly checks (scheduled task)

`dev/scripts/api-drift-weekly.ps1` runs every Tuesday: it updates wowlua-ls
(re-running the checker after an update), then runs the API drift watch for
Retail and for Forever.
Nothing pops up; when anything happened, it appends to
`KitnDev weekly check <date>.txt` on the Desktop. Register it after a PC
reset, from the primary checkout (a worktree path would register the
worktree's copy):

```powershell
$script = (Resolve-Path dev\scripts\api-drift-weekly.ps1).Path
$action = New-ScheduledTaskAction -Execute "conhost.exe" -Argument "--headless `"C:\Program Files\PowerShell\7\pwsh.exe`" -NoProfile -ExecutionPolicy Bypass -File `"$script`""
$trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Tuesday -At 13:07
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable
Register-ScheduledTask -TaskName "KitnEssentials API Drift Watch" -Action $action -Trigger $trigger -Settings $settings -Force
```

To change only the launch command of an existing task, keep its settings with
`Set-ScheduledTask -TaskName "KitnEssentials API Drift Watch" -Action $action`.

`-TestReport` writes a sample note to check the wiring.

## Claude Code hooks (restore after a re-clone or PC reset)

Everything under `.claude/` is gitignored, so the edit-time lint hook and the
main-branch guard die with the checkout. The tracked templates in
`dev/claude-hooks/` are the durable copies — restore them (and the pre-push
`core.hooksPath` config) with:

```powershell
pwsh dev/scripts/install-claude-hooks.ps1
```

Agent config more broadly — `.claude/`, `.agents/`, `AGENTS.md`, `CLAUDE.md`,
and `dev/docs/` — is deliberately local-only; none of it lives in git. After
a re-clone, restore it from the local backup/export, not from this repo.

Idempotent; merges missing hook entries per event (keyed on the tracked hook
script) and never overwrites existing entries or personal permissions in
either settings file. Live hooks are installed copies: change the template
under `dev/claude-hooks/` and re-run the installer.

User-scope hooks (`~/.claude/hooks/`, wired in `~/.claude/settings.json` from
`user-settings.template.json`, so every project on the machine gets them):
`branch-guard.mjs` (PreToolUse Edit|Write, blocks .lua/.xml edits on main),
`git-guard.mjs` (PreToolUse Bash|PowerShell, blocks git shapes that discard
or blanket-stage work, and shell writes to addon code on main) and
`luacheck-postedit.mjs` (PostToolUse, lints every .lua edit), sharing
`_hook-lib.mjs`. They find the repo from the edited path, not from the project
setting. They are Node scripts so the same files run on Windows and macOS;
Node.js must be installed first (the installer stops without it). On macOS the
wowlua-ls half of the lint hook is skipped, because its wrapper script is
Windows-only. Write rules for one machine go in an optional
`git-guard.local.mjs` beside the installed copy (contract: the header of
`git-guard.mjs`); the installer never touches it.

Project-scope hook (`.claude/hooks/`, from `settings.template.json`):
`agents-mirror-sync.ps1` (PostToolUse, rebuilds the `.agents/skills` mirror
through `dev/scripts/sync-agents-mirror.ps1` after any skill or command
edit; `-Check` reports drift). `lib-update-check.ps1` (SessionStart) prints
the library pins behind upstream. `file-map-check.ps1` (SessionStart) runs
`lua dev/scripts/file-map.lua --refresh`, which rebuilds the file map when
its inputs changed and prints the map's path.

Run `pwsh dev/scripts/test-claude-hooks.ps1` after editing any of them; it
exercises every documented deny and allow case against a throwaway main
worktree and fails when a live copy differs from its template. The test script
runs on Windows only.

## Multi-model review (parsec plugin)

Design debates, the diff gate (Opus pre-review, cross-vendor debate, Fable
last look), the build lanes and their session records live in the parsec
plugin, installed user-scope; its per-project config is the gitignored
`.claude/parsec.toml` (parsec `setup` writes it). Gate order and ledger
states: `KitnDev/.claude/workflows/multi-model-execution.md`.

## Adding a spec

Simple files load directly via `helpers.loadModule`; the big modules
(DungeonTimers, Core/Globals, DamageMeter core, PixelPerfect, Nicknames)
have ready-made stub sets in `dev/spec/_ke_loader.lua` — use those instead
of hand-rolling stubs.

```lua
local helpers = require("dev.spec._helpers")
local mock    = require("dev.spec._wow_mock")   -- only if the file touches WoW API
local L       = require("dev.spec._ke_loader")  -- per-module loaders (stubs + real load)

describe("MyThing (Modules/.../MyThing.lua)", function()
    it("does the thing", function()
        mock.install()                       -- Tier 2 only
        local KE = helpers.loadModule("Modules/Foo/MyThing.lua", { Print = function() end })
        assert.equals(expected, KE:SomePureFunction(input))
    end)
end)

describe("Globals helpers", function()
    it("resolves sparse colors", function()
        local KE = L.loadGlobals()           -- stub set + real Core/Globals.lua
        assert.same({ 1, 0, 0.549, 1 }, { KE:ResolveColor(nil, { 1, 0, 0.549, 1 }) })
    end)
end)
```

Install mocks and stubs unconditionally in `setup`/`before_each` (no `or`
guards latching stale globals), and give any spec that branches on
declared-secret values the honesty-boundary comment (see above).

Local and CI both run busted under Lua **5.1.5** — the same major version as
WoW's embedded runtime — and `luacheck` enforces 5.1 semantics statically on
top. Keep all spec/harness code 5.1-compatible.
