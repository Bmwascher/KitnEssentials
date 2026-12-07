# KitnEssentials

[![Lint](https://github.com/Bmwascher/KitnEssentials/actions/workflows/lint.yml/badge.svg)](https://github.com/Bmwascher/KitnEssentials/actions/workflows/lint.yml)
[![Test](https://github.com/Bmwascher/KitnEssentials/actions/workflows/test.yml/badge.svg)](https://github.com/Bmwascher/KitnEssentials/actions/workflows/test.yml)

Standalone combat, quality of life, dungeon, and skinning modules for **KitnUI**.

KitnEssentials adds HUD elements, aura trackers, automation, dungeon tools, and Blizzard UI skinning through a fully themed settings panel. Every module starts switched off, so a fresh install shows nothing until you turn on what you want, and each one is independently toggleable and repositionable via a built-in edit mode.

## Features

- **Dozens of modules** — combat HUD, aura tracking, automation, dungeon tools, and UI skinning
- **Dark themed GUI** — custom settings panel with sidebar navigation and 8 color themes
- **Edit mode** — drag any element to reposition, with snapping to a grid and to other elements' edges and centers, center guides, keyboard nudging, per-category filtering, and anchor and strata controls
- **Profile system** — save, copy, and reset per-character or shared profiles
- **Global font** — set one font for every module, with per-module overrides still available
- **Sidebar search** — filter every page by name or keyword as you type
- **Minimap button** — quick access to settings, edit mode, and reload
- **Update notice** — a chat line at login when someone in your guild or group runs a newer version

The sections below mirror the settings panel, so anything listed here is where you will find it in game.

## Core

| Page | Description |
|---|---|
| Home Page | Welcome page and the general settings below |
| Profile Manager | Import, export, copy, and reset profiles, with per-character and global support |
| Addon Theme | 8 WoW-themed color presets, class color mode, fully custom colors, and an optional tint for skinned Blizzard frames — opens as a popup from the title bar |
| CVars | One-click console variable panel that reads its values live from your client; a UI Scaling tab that scales Blizzard windows such as the character, professions and auction house panels, with an optional scale per category, and holds the windowed and maximized world map scale; and a Dev tab of addon-restriction variables for testing |
| System Optimization | One-click performance pass covering frame rate, memory, latency, and related console variables |

The home page also carries the general settings: minimap button, login message, update notice, Global Font, and Slug font rendering. Slug is Blizzard's GPU glyph renderer — it gives sharper text but is unavailable in some locales, so it can be turned off for everything at once.

## Combat

| Module | Description |
|---|---|
| Class Tools | Class tools on one page with a tab per class, opening on your own class: All Classes (Custom Cooldowns, which shows any spell you choose as a countdown line such as "Spell Reflection - 18"; DoT Tracker, which counts how many enemies in combat carry each of your DoTs and can put each count on its Cooldown Manager icon; Missing Forms stance, form, aura, and Evoker attunement alerts; Recuperate one-click self-heal with health-based visibility; Time Spiral movement proc tracker with glow and countdown), Evoker (Disintegrate tick marks and Preservation Stasis tracker), Hunter (Hunter's Mark alert), Mage (Alter Time, which shows your health at the cast on Alter Time's icon), Paladin (Divine Arbiter, which shows the Retribution spender to press next while the tier 4-piece buff is up), Priest (PI Macro, which builds a Power Infusion macro with trinkets, racials, and potions, and PI Assist, which glows the raid frame of your PI target while their burst cooldown runs), Shaman (Shaman Proc Cooldowns, a countdown after Nature's Guardian or Thunderous Paws fires), Warlock (Havoc warning), and Warrior (Spell Reflect Timers, a countdown to dungeon boss casts Spell Reflection can catch, with BigWigs or LittleWigs; Executioner Stacks, each stack and hidden timer with a cue for canceling the buff; and Imminent Demise Counter, Slayer's Strikes toward the next Sudden Death) |
| Combat Res | Combat res charge tracker with timer |
| Combat Texts | Combat enter/exit, no target warning, an AGGRO line with an optional sound while a mob is attacking you, interrupt announce with spell icon, and low durability warnings. Pet Status, Potion Ready, Missing Forms, No Movement Alert, Hunter's Mark, Havoc and Shaman Proc Cooldowns can attach to its stack |
| Combat Timer | Configurable in-combat duration display |
| Cursor Effects | Cursor-following ring with GCD overlay and multiple textures, plus optional dispel and taunt cooldown countdowns at the cursor — tabbed page |
| Focus Castbar | Repositionable cast bar with kick indicators, target names, focus raid marker, important-spell glow, out-of-range dimming, color settings, and cast sound alert |
| Player Crosshair | Static crosshair overlay with range warning (melee, ranged, healer), cross or circle shape, optional always-on display, and an option to show it only while out of range |
| Range Display | Target range text with out-of-range color warning |
| Status Texts | On-screen status readouts on one tabbed page: Combat Potion reminder, Healer Mana, No Movement Alert, Pet Status, and Player Absorbs |

## Aura Tracking

| Module | Description |
|---|---|
| Player Buffs | Replacement player buff header with weapon-enchant support and full layout control |
| Player Debuffs | Replacement player debuff header with dispel-type coloring and full layout control |
| Advanced Debuffs | Bar-based harmful-debuff display with cooldown swipe, native countdown text, dispel-type border color and atlas overlay, automatic player/pet-source exclusion, optional extra exclusion filters, a nameplate-only toggle, and a blocklist covering the spells the game lets addons identify by name (subsumes the older Boss Debuffs module) |
| External Tracker | External defensive cooldowns cast onto you (Pain Suppression, Ironbark, Blessing of Sacrifice, and similar) with cooldown swipe, native countdown text, configurable glow per cast, BigWigs glow integration on incoming raid hits, the caster's name under each icon, and a sound test |
| Party Cooldowns | Each party member's important cooldowns beside their party frame, on Blizzard's party frames, EllesmereUI's or DandersFrames': their spec's offensive and personal defensive spells and their racial, full color when ready, a timer while the buff is up with an optional glow, then gray with the time left. Trinket buffs, and externals and potions they receive, show while active, the Potions tab shows each member's combat potion cooldown as a bar in one movable box, and the Skips tab shows countdown bars for Shroud of Concealment, Mass Invisibility and your Invisibility Potion. The Raid Cooldowns tab shows your own and each party member's externals and raid cooldowns, such as Pain Suppression, Darkness or Rallying Cry, as icons in a movable box that can sit above or below Healer Mana. Specs and talents come from LibSpecialization or an automatic inspect, so cooldown lengths follow each player's talents and two-charge spells show a charge count. Per-spec spell lists with on/off and order, a Party Frame Icons switch, centered grow on the Above and Below sides, per-content visibility, optional category border colors, an Include Yourself option, and an optional separate placement for healer specs |
| Totem Tracker | Bar tracker for active totems with destroy buttons, configurable layout, and edit-mode integration. Tracks **all four Augmentation Evoker dupes** with independent timers — the default UI shows only two |

## QoL

| Page | Description |
|---|---|
| Automation | Auto-repair with a repair cost announcement, auto-sell, fast loot, a choice of delete confirmation style, auto-confirm queues, Group Finder quick signup with a persistent signup note, auto-slot keystone, skip cinematics, hide event toasts and zone text, merchant and auction house conveniences, one-click withdrawal of the highest-quality current-tier Vantus Rune from the guild bank, and opt-in Druid Forms helpers for Travel Form and for staying in form while casting. Its Combat Logger tab logs combat automatically for raids, dungeons, M+, PvP, arenas, and scenarios including delves, with per-content toggles, a one-click Advanced Combat Logging switch, and a Warcraft Recorder preset |
| Group Tools | Three raid and group tools on one page: Raid Notifications (gateway usability, reset and loot boss reminders, Mythic bench alert, seasonal bonus rolls), Ready Check (clickable consumable icons on ready check, including Warlock Soulstone with auto-target healer), and World Markers (cycle markers at the cursor with drag-to-reorder priority) |
| Quality of Life | Five tools on one page: Spell Alert Opacity (per-spec opt-in grid for Blizzard's proc overlay flashes, plus an opacity slider), Move Frames (drag Blizzard windows anywhere), Great Vault Alert (shows your loot spec when opening the Great Vault, with class color and sound, and covers each reward card until you click to reveal it), Copy Anything (pull spell, item, NPC, and aura IDs to the clipboard from tooltips), and Slash Commands (shorthand commands such as `/rl`, `/cd`, `/fs`, `/leave`, `/reset`, `/mute`, `/music`) |
| Secondary Stats Display | Movable readout for Crit, Haste, Mastery and Versatility, with optional Leech, Avoidance and Speed, per-stat percent or rating, direction, decimal and label styles, and Edit Mode placement |

## Dungeon Tools

| Module | Description |
|---|---|
| Keystone Helper | Keystone reminders and group tools on one tabbed page: party or raid announce on instance reset, a glowing "reroll your key" prompt after timing a key at or above your keystone's level, a "Your Key?" prompt when entering the Mythic 0 dungeon matching your keystone, plus a reworked group finder panel with filtering, a quick-create listing tool, a reminder when you have a group listed and stop watching it, and a Dungeon Teleport Reminder that offers your dungeon teleport when you join a group or a party member teleports |
| Dungeon Alerts | Three pages on one row: Death Notifications (on-screen alert when party or raid members, or your focus target, die, with class portrait and color, configurable text format, and an optional voice reminder when your focus dies in combat; covers dungeons once you switch it on, raid activation is opt-in), Enemy Counter (number of enemies currently in combat via nameplate scanning, with editable prefix and combat-only visibility), and Targeted Spells (mirrored icon and countdown entries for enemy casts targeting you, with important-spell glow, an interrupt indicator, per-content filters, and adjustable layout, font, and colors) |
| Kicks & Casts | Five pages on one row: Focus Macros (a focus-and-mark macro with an optional marker per class and party ready-check announce, plus an optional per-character focus interrupt macro), Interrupt Tracker (party interrupt cooldown bars rebuilt for 12.0.5 that need no addon messages, teammates' kicks credited from the damage meter where the game hides the kicker, talents read by inspect, kick icons on the enemy nameplates each teammate kicked, NSRT nicknames, dark mode, and healer position override), Party Stops (a grid of your party's stuns, fears, knockbacks and grips, each counting down its cooldown, with the player's nickname), Dungeon Casts (enemy cast bars for M+ nameplates with icon, target text, raid icons, bar stacking, and interruptible or shielded status colors), and CC Tracker (each enemy held by a long crowd control, with the spell's icon, its time left and the enemy's name) |

## Dungeon Timers

Curated dungeon ability timers driven by BigWigs events, with hand-tuned cast durations, voice cues, a phase tracker for HP-based encounter transitions, role-based filtering, and per-spell display overrides. A separate Dungeon Trash Tracker predicts trash-pack casts from nameplate observation, with on-nameplate countdown icons and per-ability sounds. Encounter extras include the Ruby Life Pools wind map (the next wind's side and where the drop lands) and a WRONG TARGET warning for the shielded boss on Adderis and Aspix.

| Tab | Description |
|---|---|
| Dungeon Bosses | Per-dungeon boss abilities and personal aura reminders. Season 2: Altar of Fangs, Den of Nalorakk, Kings' Rest, Murder Row, Ruby Life Pools, Temple of Sethraliss, The Blinding Vale, and Voidscar Arena. Season 1: Algeth'ar Academy, Magisters' Terrace, Maisara Caverns, Nexus-Point Xenas, Pit of Saron, Seat of the Triumvirate, Skyreach, and Windrunner Spire |
| Dungeon Trash | Per-dungeon trash-pack casts and sounds |
| General | Master enable, BigWigs integration with a BigWigs Messages check, and role filtering |
| Bars | Bar color, texture, size, and growth |
| Texts | Font, outline, and label formatting |
| Nameplates | Trash tracker icons, countdowns, and per-ability sounds |

## Skinning

| Page | Description |
|---|---|
| Dark Theme | One skinning engine across roughly fifty Blizzard windows, dialogs, context menus, and toasts, on a four-tab page: General (window colors included), Fonts, Skins (Blizzard frames, with skins for several third-party addons below them), and Elements (loot roll, loot window, UI widgets, character screen). Also carries the Color Picker additions (typed RGB and alpha entry in Blizzard's picker) and Raid Control (a group panel with ready check, a 5, 10 or 20 second countdown, difficulty, everyone-assist, world markers, a role count, a Vantus Rune check, and a raid buff strip) |
| Vehicle Exit Button | The vehicle and taxi exit button, skinned to match, and placeable anywhere with anchor-to-frame support |
| Chat | Custom movable chat panel with tab styling, short channel names, timestamps with live clock samples, chat copy, message fading, class-colored Battle.net whispers, AFK/DND tags, guild login and logout messages, and whisper sounds. Also carries Chat Links (icons in front of linked items, currencies, spells, achievements, keystones and PvP talents, numerical crafting quality, and clickable web addresses with a copy box), Chat History (per-character chat and typing recall restored after a reload, with the original timestamps), keyword highlight with an optional sound, class-colored mentions, and achievement merging |
| Damage Meter | Standalone multi-window damage and healing meter built on the 12.0 damage meter API, replacing Blizzard's built-in one. Proportional dock with shared backdrop, per-content auto-swapping layouts, eight meter types, class-colored bars with nickname support, header combat clock anchored to the game's own fight timer, spell breakdown for your own bar and death recaps for any row that stay open in combat, target details, segment history, and report-to-chat |
| Mythic+ Timer | Self-contained keystone timer HUD — count-up timer with +3/+2/+1 threshold marks, aggregate forces bar, per-boss objective list with clear times and personal-best deltas, deaths line with class-colored hover log, personal-best splits, Challenger's Peril aware cutoffs, enemy tooltip and nameplate forces overlay, keystone auto-insert, Blizzard objective-tracker hider, boss-split party chat posts, and a live preview. Five-tab config page (`/kes mt`) |
| Skyriding UI | Skyriding vigor bar with second wind tracker and whirling surge cooldown icon |
| Tooltips | Tooltip backdrop and font restyling, cursor anchoring, spell, item, aura, and pet ability IDs including Always-mode Blizzard aura coverage and optional icon IDs, guild rank, Mythic rating, target line, class-colored health bar, and hide-in-combat |

## WoW Forever

KitnEssentials also runs on WoW Forever, with the parts that work there: Home and Profiles, System Optimization, CVars, UI Scaling and Version Check; Dark Theme with its window skins, Elements, fonts and context menus, Color Picker, Raid Control, Tooltips, Chat, the Damage Meter and several Addon Skins; Character Panel, Inspect Panel and Compare Header; Player Buffs, Player Debuffs, Advanced Debuffs, External Tracker, Movement Buffs and Totem Tracker; Combat Timer, Combat Texts, Combat Res, Cursor Effects, Player Crosshair, Range Display, Focus Castbar, Pet Status, Player Absorbs, Combat Potion, Healer Mana and No Movement Alert; Custom Cooldowns, DoT Tracker and Missing Forms from Class Tools; the Interrupt Tracker, Focus Macros, Death Notifications, Enemy Counter, Targeted Spells, Dungeon Casts, CC Tracker and Keystone Helper's Instance Reset announcer; Ready Check Consumables and World Marker Cycler; and Automation, Combat Logger, Merchant Pages, Secondary Stats, Spell Alert Opacity, Move Frames, Copy Anything and Slash Commands. Everything else stays hidden on Forever: it does not load, and its settings do not appear. Options that need realms, Mythic+, keystones or the Group Finder are left out there, and a one-time Copy from Retail popup brings your Retail profile across. Forever also has modules of its own, all off by default: Waypoint Pin, World Highlights, What's Training, Campfire, Rare Alert and Mob Scout under QoL; Swing Timer under Combat; Run Summary under Dungeon Tools; and a RestedXP Guides theme under Skinning. Its Damage Meter adds a Threat view.

## Slash Commands

`/kes` (also `/kitnessentials` and `/dunnigan`) is the base command for all of the below.

| Command | Description |
|---|---|
| `/kes` or `/kes gui` | Toggle settings GUI. In combat it queues, and the panel opens when combat ends |
| `/kes edit` or `/kes unlock` | Toggle edit mode |
| `/kes profiler` or `/kes prof` | Performance profiler (`/kes profiler help` lists its subcommands) |
| `/kes taint` | Open a copyable protected-action diagnostic report (`/kes taint clear` clears it) |
| `/kes mt` | Open the Mythic+ Timer settings page (`/kes mt clearsplits` clears stored personal bests with confirmation) |
| `/kes dm` | Toggle the Damage Meter dock (`/kes dm reset` clears segment history, `/kes dm report [count] [channel]` posts the view to chat) |
| `/kes resetgui` | Reset GUI position and size |
| `/kes help` or any unrecognized command | List all commands in chat |

## Installing by Hand

The download holds three folders, `KitnEssentials`, `KitnEssentials_Options` and `KitnEssentials_Data`. Copy all three into `Interface/AddOns`; the second one holds the settings pages, and the third holds data tables for WoW Forever, which retail never loads.

## Troubleshooting

If WoW reports that KitnEssentials tried to use a protected function, run `/kes taint` before or after `/reload` and paste the complete report with the steps that triggered it. The addon name in the report is Blizzard attribution, not proof of which addon originally caused the taint.

## Credits

Built on the **NorskenUI** framework. Both **NorskenUI** and **AtrocityEssentials** have been a steady source of ideas — thanks to both projects.

## Related Addons

- [**KitnUI**](https://www.curseforge.com/wow/addons/kitnui) — EllesmereUI-based profile installer
