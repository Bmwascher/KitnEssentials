# [Changelog](https://github.com/Bmwascher/KitnEssentials/blob/main/CHANGELOG.md)

## v4.16.40

### WoW Forever only

- New Waypoint Pin module under Quality of Life, off until you turn it on.
  A marker floats over whatever you track (a quest, a map pin you drop, a
  rare), with its distance and travel time in an info box (Ribbon, Brackets
  or Bare), a Navigator Bar you can move in Edit Mode, and a check mark when
  you arrive. When the target is off screen the pin slides along the screen
  edge with an arrow toward it. It can hide the game's own marker, adds
  `/way` when no other addon owns it, and links with TomTom and RestedXP.
  Dungeons and raids are left to the game's marker for now.

---

## v4.16.39

### WoW Forever only

- New Run Summary module under Dungeon Tools, off until you turn it on.
  Each dungeon visit is recorded: entering prints what you are racing, a
  first kill or new boss record prints a line, and leaving prints the run's
  time, deaths, XP, coins and best item with [Party], [Guild] and [Details]
  links. An optional run timer shows the clock, pace and bosses, and
  `/kes runs` opens a window of your dungeons, runs, guild board and
  instances used this hour. Two sharing switches, off by default, add a
  guild board of each player's best and live pace between KitnEssentials
  teammates.

---

## v4.16.38

### WoW Forever only

- Damage Meter gains a Threat view: pick Threat from a window's right-click
  selector or its Type dropdown, and that window lists the group's threat
  on your target (or your friendly target's target, or the first boss),
  showing who holds aggro and how close everyone else is to pulling it.
  Threat Bars picks the layout, Aggro Edge or Pull Aggro Row, and Show Pets
  lists pets; both sit on the Behavior tab. Two sounds, 80% Warning and
  Lost Aggro, are off until you turn them on. Segment and Report leave a
  Threat window, and it costs nothing unless one is on screen.

---

## v4.16.37

### Both clients

> **WoW Forever:** support is new and lightly tested on the live Forever client: most features have been checked, but not all. Expect some bugs, and please report any you find.

#### Interrupt Tracker

- Fixed a freeze that left the game window white for good. Nameplate Icons
  could cause it when a nameplate addon replaced a mob's nameplate while
  icons were on it, as at the end of a duel or when a mob turned hostile.
- Nameplate Icons now sit beside the game's own nameplate, each in a fixed
  place. "Gap to Health Bar" is now "Gap to Nameplate"; if the icons sit
  closer to or further from your nameplates than before, adjust it or the
  X Offset.
- A teammate's icon that would have shown blank now leaves the nameplate,
  faded past kicks sit after the live icons, and marker icons come last.

---

## v4.16.36

### WoW Forever only

- World Highlights, a new tab on the Quality of Life page, off by default:
  it lights what you can use in the world (herbs, ore, quest objects,
  chests, corpses with loot, quest givers and your fishing bobber) with
  Sparkles, Ring, Beam or Brackets, chosen per object. A node your skill
  cannot gather yet shows dimmed, and a line under it gives the skill. It
  turns on the game's interact targeting while it runs and puts your
  settings back when you turn it off. It stays dark in dungeons and raids,
  and stands by while another highlight addon runs.

---

## v4.16.35

### WoW Forever only

- What's Training gains a Recipes tab in the Professions window, on by
  default while What's Training is on: it lists each recipe you have not
  learned, with its required skill, source and cost, each marked by how
  far it can be trusted. Recipes that may be duplicates, seasonal or not
  in the game stay hidden until a setting shows them. A profession trainer
  visit replaces the estimates on what it lists.

---

## v4.16.34

### Dungeon Timers

- Seven boss reminders play a callout that says what to do: Lightfire on
  you plays "Spread" and Lightbloom's Might plays "Dmg Amp" instead of
  "Whisper"; Regurgitate under you plays "Move", and the Murder in a Row
  and Thornspike bleeds play "Bleed", instead of the plain ping. Crunched
  on you plays "Debuffed". A sound you picked for a reminder stays

---

## v4.16.33

### WoW Forever only

- RestedXP Guides theme: the Purge and Remove confirmations from the
  Guide Import popup now match the theme, at the popup's size, with Yes
  in red

---

## v4.16.32

### WoW Forever only

- **NEW:** What's Training, in Quality of Life, off by default. A panel
  lists every spell your class still has to learn, what each one costs,
  and whether your gold covers the next trainer visit. It sits beside the
  spellbook or a trainer, or opens alone with /kes training
- Learn from it at any trainer, where it replaces Train All while it is
  on. At your pet's Beast Training window it plans what the training
  points cover, and Blizzard's Train button buys
- A level-up shows a toast and a chat line, and old ranks on your bars
  swap only when you click

---

## v4.16.31

### WoW Forever only

- RestedXP Guides theme: the Guide Import popup now matches the theme,
  larger, with Import and Imported guides cards, a status line and the
  KitnUI bar

---

## v4.16.30

### WoW Forever only

- RestedXP Guides theme: hovering a step under NEXT STEPS shows its
  number and its full text, with a divider above the click hint

---

## v4.16.29

### WoW Forever only

- RestedXP Guides theme: a guide line that says "Click here" now opens
  its link in a box to copy, and a line that loads the next guide loads
  it. Shift-click still skips the step where Skipping Steps allows it

---

## v4.16.28

### WoW Forever only

- **NEW:** RestedXP Guides theme, in Skinning, off by default. RestedXP
  Guides takes KitnEssentials' look: one guide window in your accent, with
  a top bar naming the guide, a fold button and a cog for RestedXP's menu,
  the chapter and your progress, KitnEssentials step icons, and the
  waypoint arrow with KitnEssentials' text
- Hover a line's icon in a step and click it to skip just that line, as
  RestedXP's own checkbox does; a skipped line dims and takes a small
  check. A switch beside Lock Window turns it off
- Tooltips show each key beside its action, and the Active Targets and
  Active Items frames get a header band
- Set Up This Character changes RestedXP's settings to match, after a
  preview, and a new character is set up on its own while Set Up New
  Characters is on. Undo Setup puts them back, and turning the theme off
  restores everything

---

## v4.16.27

### WoW Forever only

- **NEW:** Campfire, in Quality of Life, off by default. It shows your Camp
  Benefits buff as a Round ring or a Simple bar while it lasts, or only
  from 5 minutes left by a setting, and lights up with a Camp Nearby alert
  when a fire is in range and the buff is low or gone
- Click the fire to sit. While seated it counts down to the landing and
  lists the bonuses you hold, with new ones in green as the buff lands and
  bonuses a class buff already covers dimmed
- A checklist shows Camp Benefits, Well Fed and Well-Rested at a fire
- A Sleeping Bag button shows Well-Rested's time at a fire, and anywhere
  once it has 5 minutes or less left; with Well-Rested gone it turns gray
  under a red "Missing". With no camp and no fire near, a kit button lights
  a fire
- A Show In card sets rest areas, mounts and combat. Round's bonus list
  stays on screen in combat, as read before the fight, unless turned off

---

## v4.16.25

### Both clients

- Dark Theme now skins the Guild & Communities dialogs: Community
  Settings, Invite with its Link Options view, Choose an icon, Create
  Channel, Notification Settings and the invitation cards take the dark
  look, with themed input boxes, checkboxes, dropdowns and buttons
- Community icons in those dialogs show as squares with a thin border,
  without the gold or blue ring

### WoW Forever only

- The guild's Preferred Play Settings dropdowns and Apply buttons take the
  dark look

---

## v4.16.24

### WoW Forever only

- Dark Theme's thin divider lines in the Progress Legacy window and the
  character window, and the reward level boxes' borders, stay one sharp
  pixel at any panel scale, including while the scale changes
- The reward level boxes and the Challenges divider take a new border
  color at once, without a reload
- The reward level numbers stay centered when the Blizzard Fonts frame
  skin, the Base Size or the skin font changes with the window open

---

## v4.16.23

### WoW Forever only

- Dark Theme now crops the character window's resistance icons to their
  school art, without the bronze frame and glow, with a thin border, on
  the player and pet stat lists
- The Progress Legacy window's side tabs show cropped, bordered icons
  like the character window's side tabs

---

## v4.16.22

### WoW Forever only

- Dark Theme now skins the Progress Legacy window's Tree page: the tree
  cards are flat plates with square icons and an accent on the selected
  tree, the page art and bronze frames are gone, the points bar, points
  badge and node rank numbers sit in flat bordered boxes, and the crown
  shield, Reset, Undo, talent nodes and arrows match the Challenges page
  and the talent window

---

## v4.16.21

### WoW Forever only

- Dark Theme now skins the talent window: talent nodes and arrows take a
  flat color for their state (gold maxed, green available, gray locked),
  the page art is dimmed, tree headers and the unspent talents count sit in
  bordered boxes, and the spec tabs, Reset, Undo and Activate buttons match
  the theme

---

## v4.16.20

### WoW Forever only

- Dark Theme now skins the Progress Legacy window's Challenges and Reward
  Track pages: flat dark page art, category rows, challenge cards and step
  rows, a KitnEssentials checkbox for tracking, and reward cards with a
  bordered level box

---

## v4.16.19

### WoW Forever only

- Dark Theme's Reputation, Skills, PvP, Currency and Statistics tabs are
  cleaner: bars use the KitnEssentials bar texture, the right pane no longer
  has its own dark box, the bronze list lines and pane rows are gone, and a
  selected row shows your accent color

---

## v4.16.18

### Both clients

- Tooltips now skins the tooltip on minimap icons from addons such as
  AtlasLoot and KitnEssentials

---

## v4.16.17

### WoW Forever only

- New Swing Timer setting under Combat, off by default: a bar for each weapon
  shows when your next melee swing or Auto Shot lands, with a countdown.
  Hunters can add a guide for when to stand still before the shot, and you
  can also show your target's estimated swing

---

## v4.16.16

### Both clients

- Tooltips now skins the close button on the item tooltip you open from a chat link

---

## v4.16.15

### WoW Forever only

- Dark Theme now skins the Prev and Next page arrows in the mailbox inbox

---

## v4.16.14

### WoW Forever only

- New Rare Alert setting under QoL, off by default: in the open world, a card
  at the top of the screen warns you when a rare is near, with its portrait,
  name, level, health, best drop and a pin to its spawn spot, and a horn.
  Click the card or press your key to target the rare; out of combat this
  also marks it with a skull. Picking KitnEssentials at the RareScanner
  conflict prompt turns off only RareScanner's rare scan

---

## v4.16.13

### WoW Forever only

- World Marker Cycler is now available (Group Tools, World Markers tab):
  place world markers at your cursor in your chosen order with one key,
  and clear them all with another

---

## v4.16.12

### Both clients

- Raid Control's panel text is one point smaller

### WoW Forever only

- Raid Control is now available (Dark Theme, General tab): ready check,
  countdowns, Everyone Assist, world markers and role counts; the
  difficulty, group arrangement, Vantus Rune and raid buff rows are left
  out because Forever has no use for them

---

## v4.16.11

### Both clients

- Fixed the chat window sliding out of the chat panel when you level up
  in combat; every chat window now returns to the panel when combat ends

---

## v4.16.10

### Both clients

- New Level Colors setting in the Tooltips skin, on by default: the level
  of an NPC you can attack is now colored by how hard it is for you, like a
  player's, and a skull-level unit's "??" shows red; turned off, levels are
  plain
- On WoW Forever, tooltip level colors follow the nameplate's level bands,
  so a tooltip and its nameplate show the same color

---

## v4.16.9

### WoW Forever only

- The Character and Inspect windows' side tabs match the Professions
  window: cropped, bordered icons that fill each tab, with the column just
  off the window
- The guild window's Preferred Play Settings tab is now skinned like the
  other guild tabs

---

## v4.16.8

### Both clients

- Side tab icons stay centered after a click instead of drifting left (the
  World Map quest log tabs on retail)

### WoW Forever only

- The Professions window's secondary profession bars stay inside their
  columns instead of overlapping past the window edge
- The unlearn buttons use the KE close X, the side tabs use cropped,
  bordered icons that fill each tab and sit just off the window, and the
  book's profession icons lose Blizzard's gold frames
- The AddOns window's buttons, dropdown, search box and checkbox are now
  skinned

---

## v4.16.7

### WoW Forever only

- New Mob Scout setting under QoL, off by default: in the open world, a
  hostile mob's tooltip lists its abilities with one control word each, how
  much of your physical damage its armor takes, and what it is immune to or
  resists. Hold a key to read what each ability does, below or above the
  tooltip as you choose, and a faint line marks where its lines start. It
  shows nothing in dungeons and raids, where the game keeps a mob's identity
  secret. Much of the table is older game data not checked against Forever, so
  a mob can differ from its lines. A manual install copies one more folder,
  KitnEssentials_Data, which retail never loads.

---

## v4.16.6

### WoW Forever only

- The Character window's Dark Theme skin now covers the level row, swaps the
  bronze bar beside the stats for a dim line, and uses the KE arrow on the
  stats toggle
- The ammo count reads over its icon instead of hiding behind it
- The Character window shows the ranged weapon's item level below the bow

---

## v4.16.5

### WoW Forever only

- Quest offers show their full text with the Quests skin on, instead of only
  the opening letters. The skin now turns on the game's Instant Quest Text
  setting, because the writing-in effect cannot show with its white text

---

## v4.16.4

### WoW Forever only

- The Spellbook's category icons stay inside the window. They no longer move
  past its left edge on some reloads

---

## v4.16.4

### Raid Control

- Group Sort is removed: the Default Arrangement and Split Arrangement
  buttons are gone from the Raid Control panel, and the panel is shorter
  to match

---

## v4.16.3

### Both clients

> **Beta:** WoW Forever support is new and has not been extensively tested
> on the live Forever client yet. Expect bugs, and please report any you
> find.

#### Chat

- Chat no longer leaves a wide gap before the names of new players. The Guide
  and Newcomer tags now follow the game's own rule for who sees them

### WoW Forever only

#### Damage Meter

- The Damage Meter no longer raises a Lua error on every repaint. Its bars show
  class icons, because the game now hides spec icons from addons on Forever

#### Settings Window

- The settings window shows an infinity mark beside its title and the word
  Forever beside the version number, both in your theme color

---

## v4.16.0

New Warrior tools, Druid Forms and stealth skip bars on Retail, a redone Raid
Cooldowns list and Party Stops page, and on WoW Forever the Interrupt Tracker,
Dungeon Tools, Class Tools, Combat Res and Ready Check Consumables.

### Both clients

> **Beta:** WoW Forever support is new and has not been extensively tested
> on the live Forever client yet. Expect bugs, and please report any you
> find.

#### Interrupt Tracker

- **NEW:** Show In card with Only in Dungeons, on by default. Turn it off and
  the tracker also runs in any party outside a raid: open world, delves and
  arenas
- The settings are split into two tabs, Bars and Nameplate Icons
- Show Bars and Nameplate Icons are now switches in each tab's card title bar,
  and print On or Off in chat

#### Healer Mana

- **NEW:** a Fallback Frame row on the Party tab, shown when Anchored To is
  Select Frame. While the main frame is hidden, Healer Mana sits on the first
  listed frame that is shown, with its own position values, or at the screen
  center when none is; it goes back when the main frame shows again
- With no Fallback Frame set, Healer Mana places exactly as before

#### CC Tracker

- The Tracked Crowd Control card lists every class as one row, its crowd
  control beside it with a count of how many are ticked, in place of the class
  dropdown
- **NEW:** Kitn Defaults button on the Tracked Crowd Control card: it resets
  the list to the default picks and keeps the spell IDs you added

#### Combat Texts

- The AGGRO line and its sound now show once a mob has attacked you for the new
  Show After time (0.5 s by default, 0 shows it at once as before)

#### Sounds

- **NEW:** a "Cancel" voice callout in every sound dropdown

#### Focus Castbar

- When you focus a mob part way through its cast, or the bar refreshes mid-cast,
  the kick mark now stands where your kick comes back, where it used to sit too
  early
- The settings preview keeps your name above the bar while Show Target Names is
  on, and the checkbox shows or hides it at once

#### Advanced Debuffs

- Hides only the debuffs you or your pet cast; debuffs other players put on you
  now show

#### Focus Marker

- The Ready Check Announce text fits its card again; the note about other addons
  being told your marker is in its tooltip

#### Addon Skins

- Better Friendlist: a friend in your zone gets a small accent-colored dot right
  after their zone, instead of a recolored zone line

#### Settings

- A page with a row of tabs, such as Kicks & Casts, now shows every tab on every
  open, including when you reopen or resize the window
- Switching Anchored To between a frame and the screen now resets the points to
  Center, Center, 0, 0, on every module's Position Settings card

#### Performance

- The cursor trail stops running while the mouse is still and its dots have
  faded, and starts again on your next move
- Holding Shift to fade the selected box and clicking away to deselect no longer
  check on every frame while Edit Mode is open
- The Range Checker text updates at your Update Throttle setting, and only while
  the text is showing

#### Profiler

- `/kes profiler cpu` lists frames that run one of Blizzard's shared handlers
  under their own heading. Those totals cover every addon using the handler, so
  they no longer top KitnEssentials' own ranking
- Every line of the report is reworded to read plainly: time used, calls, time
  per call, and which frames share a row

### Retail only

#### Executioner Stacks

- **NEW:** Class Tools > Warrior > Executioner Stacks, off by default: shows each
  Executioner stack and each hidden timer (from procs at 5 stacks) with its
  seconds left, for any warrior with Slayer's Dominance
- Four layouts: Bars, Pips, Icon, or only the Cancel icon, each with its own
  sizing options
- A Cancel icon with glow and the "Cancel" sound lights when canceling the buff
  gains damage, and can wait while Sudden Death is up
- A Create Macro button makes a "Cancel Exec" macro that cancels the buff
- Test Run, a page preview and Edit Mode movers for the tracker and the icon

#### Imminent Demise Counter

- **NEW:** Class Tools > Warrior > Imminent Demise Counter, off by default: shows
  0/3, 1/3 or 2/3 Slayer's Strikes toward the Sudden Death that Imminent Demise
  grants on every third, for any warrior with the talent
- When Execute lights up with a strike, the count sets itself right
- Three layouts: Icon, Pips or Text; Text can sit on Execute's icon in the
  Cooldown Manager
- Hide at 0/3, Test Run, Reset Count, a page preview and an Edit Mode mover

#### Spell Reflect Timers

- **NEW:** Spell Reflect Timers, on the Warrior tab under Class Tools (off by default).
  With BigWigs or LittleWigs, it counts down to this season's 8 dungeon boss
  casts that Spell Reflection can reflect, and names the spell
- The cue turns green with a "Spell Reflect" callout while a press would still be
  up when the hit lands, reads NOW at the cast, and hides once you press Spell
  Reflection in time
- While Spell Reflection is on cooldown the cue hides by default; a spell set to
  Always shows a red NO REFLECT instead, with a "No Reflect" callout
- When Spell Reflection comes back during a countdown, the cue fades back in
- Text display by default, centered, with the count kept in place so nothing
  shifts while it runs; an icon display with a glow is the other choice
- Settings: a mode per spell (each listed with its icon and dungeon), text and
  icon sizes, spell name size, spell name and its icons on or off, colors, glow,
  sounds, and a Press Sound that plays when you cast Spell Reflection
- Test runs a 6 second Thornspike countdown; the settings preview and Edit Mode
  show a Thornspike sample

#### Druid Forms

- **NEW:** Automation > General > Druid Forms, for druids only, everything off by
  default
- Leave Travel Form When an Action Is Blocked: when the game refuses an item or
  action because you are in Travel Form, you leave the form, so the next press
  works; never in the air
- Leave Ground Travel Form Where You Can Fly: after a fight outdoors where you
  can fly, you leave ground Travel Form and the game puts you in the flying one;
  never in instances or Mythic+
- Stay in Form When Casting: Never, Always, In Combat or In Combat (Guardian
  only) keeps you in form when you cast a spell the form blocks; back on Never,
  or on another character, your own game setting returns

#### Party Cooldowns

- **NEW:** Party Cooldowns > Skips, off by default: countdown bars for Shroud of
  Concealment, Mass Invisibility and your Invisibility Potion, so you know how
  long the stealth has left. Shroud's bar reads the party's rogue, so it shows a
  timer for everyone in the group; Mass Invisibility and the potion show your own
- The Skips bars sit in their own box with an Edit Mode mover, show the spell's
  icon, count in tenths under 10 seconds, and follow Party Cooldowns' on/off
  switch and Show In setting
- **NEW:** the Raid Cooldowns tab's Spells card now sits second and lists every
  class as one row; each spell's spec, charges and talent swap show in its hover
  tooltip
- **NEW:** an icon strip under the rows, with Move Left and Move Right, sets the
  Raid Cooldowns box's icon order spell by spell; until you move an icon the box
  keeps its usual order, and Kitn Defaults puts it back
- **NEW:** Shroud of Concealment and Mass Invisibility can be tracked in the Raid
  Cooldowns box, off by default; Shroud counts 3 minutes for a rogue with
  Stillshroud
- **NEW:** Icons Per Row for the Raid Cooldowns box (default 4); icons past that
  start a new row
- **NEW:** Healer Mana Below (off by default): while the box keeps its default
  place on Healer Mana, the box takes Healer Mana's spot and Healer Mana sits
  under it. Move both together from Healer Mana's Party position or in Edit Mode
- A party member is no longer inspected for the box while every Raid Cooldowns
  spell of their class is off
- Call of the Righteous now shortens Avenging Wrath by 15 sec per rank
- Elemental Shamans show Stormkeeper after Ascendance
- A Holy Paladin who picks Avenging Crusader sees it, with its own cooldown, in
  place of Avenging Wrath
- The Raid Cooldowns box shows a Shadow Priest's Vampiric Embrace
- Stack counts and charge counts now use the Timer Size. In the Raid Cooldowns
  box, charge counts use that box's Text Size
- The Icon Order card's Trinkets slot shows a trinket picture, and the card no
  longer has a Kitn Defaults button
- An icon that fails to draw no longer stops its timers; the error is reported
  once
- A broken saved position for the Raid Cooldowns or Potions box no longer causes
  an error

#### Party Stops

- The Spells card lists every class as one row, its stops beside it with a count
  of how many are ticked
- **NEW:** Set the icon order from a row of icons: click one, then Move Left or
  Move Right
- The two Enemies Watched sliders are gone: single-target stops watch 10 enemies
  and area stops 4. If you had changed either slider, it is back to these values
- "Only in a Party" is now "Hide While Solo", and its tooltip says what can still
  show while you are solo
- Names update as soon as you change a nickname
- Turning Blind tracking on while an enemy is already Blinded no longer starts a
  cooldown
- A rogue's Blind on an enemy not yet in combat now starts their cooldown
- A Devourer Demon Hunter shows Void Nova in place of Chaos Nova once their spec
  is known

#### Interrupt Tracker

- When another addon keeps inspecting your group, teammates' talented kicks and
  cooldowns now show after about 10 seconds instead of never (Party Cooldowns
  too)

#### Conflicts

- **NEW:** while the Group Finder Panel and EllesmereUI's Group Finder are both
  on, you are asked which to keep. Choosing KitnEssentials switches off only
  EllesmereUI's Group Finder; its signup helpers and settings page stay
- **NEW:** while the Interrupt Tracker's nameplate icons and EllesmereUI's Kick
  Tracker nameplate icons are both on, you are asked which to keep. Either choice
  turns off only the other's nameplate icons; both trackers' bars stay, and
  closing the prompt changes nothing

#### Combat Potion Ready

- New Display Mode: Icon shows the potion with a count and a cooldown swipe, with
  an Only While Ready option
- New optional Recklessness Stat line ("Reck: Haste") names the stat a Potion of
  Recklessness would raise, with its own prefix, colors, position and size, and a
  per-specialization selector; it works in keys while ratings are hidden

#### Focus Castbar

- The bar switches to the Kick Not Ready color when your kick goes away mid-cast,
  such as a dismissed pet
- A kick that changes mid-cast hides the mark until the next cast, rather than
  leaving one in the wrong place

#### Dungeon Timers

- The Hoardmonger (Den of Nalorakk) shows Phase Transition bars before 90%, 70%
  and 40% boss health
- Trash sounds follow "Mute all preset sounds" and "Sound channel", like boss
  sounds
- When the game misses a boss's end, the next pull clears the old fight's
  leftover timers

#### Inspect Talents

- The panel beside the inspect window now reads over several frames instead of
  one, which spreads out its work on each inspect, and shows the tree only once
  the read is complete. "Waiting for talent data..." can stay a blink longer
- If another addon's inspect answer arrives during a first read, the panel can
  stay on "Waiting for talent data..." until you close and reopen the window

#### Character Panel

- The whole-number item level now matches Blizzard's when your equipped level is
  below the game's minimum

#### Dark Theme

- The AddOn List's dropdown, search box, buttons and "Load out of date AddOns"
  checkbox now match the theme
- Skinned windows show their titles centered

#### Shaman Proc Cooldowns

- A single pipe as the separator shows as one pipe, without a stray letter after
  it

#### System Optimization

- The Current column uses the same words as the game's Graphics menu (Outline
  Mode "Good", Spell Density "Reduced" or "Everything") instead of numbers or
  mismatched names
- Revert All keeps any setting the game refuses to restore, warns you, and tries
  it again next time
- Apply All warns when it could not put your window mode back
- Mythic+ Lower View Distance keeps trying to restore your view distance when the
  game refuses it once

#### Automation

- Hide Error Messages now also hides the red ping error text
- Unticking Hide Helptips no longer turns tutorials on when the tick never
  managed to turn them off
- Auto-Cancel Transforms removes the fishing outfit when Fishing is the only item
  picked

### WoW Forever only

#### Interrupt Tracker

- **NEW:** The Interrupt Tracker, with its Bars and Nameplate Icons tabs, can now
  be turned on (it starts off)
- Teammates show their class kick, and Priest and Druid talent kicks once they
  have been inspected
- Your own row follows your stance, form and shield
- Rows sort by the role each player reports

#### Dungeon Tools

- **NEW:** Dungeon Tools is available: Death Notifications, Enemy Counter,
  Targeted Spells, Dungeon Casts, CC Tracker, Focus Macros (marker macro) and
  Keystone Helper's Instance Reset announcer, each off until you turn it on
- CC Tracker tracks Forever's long crowd controls at every rank: Polymorph,
  Repentance, Turn Undead, Freezing Trap, Scare Beast, Sap, Blind, Banish, Fear,
  Seduction, Hibernate, Entangling Roots and Shackle Undead
- Dungeon Casts follows your kick through stance, form and shield changes
- Focus Macros lists the nine Forever classes and announces your marker on a ready
  check only when you know a kick
- **NEW:** The Focus Kick tab can now be turned on (it starts off), and its macro
  casts the kick that matches your stance or form
- Settings and search show only the Dungeon Tools options that apply on Forever

#### Class Tools, Combat Res and Status Texts

- **NEW:** Available, each off until you turn it on: Custom Cooldowns, DoT Tracker
  and Missing Forms (Class Tools), Combat Res, and the Status Texts Combat Potion,
  Healer Mana and No Movement Alert
- Custom Cooldowns tracks the highest rank you know of any spell you add, at any
  rank
- DoT Tracker counts every rank of each class DoT; Mage and Paladin have none
- Missing Forms lets a Warrior pick a stance, a Paladin an aura (any aura to
  start) and a Druid a form, and warns a Priest when Shadowform is learned and not
  up
- Combat Res shows your own battle res: Rebirth for a Druid, Reincarnation for a
  Shaman, a Soulstone in your bags for a Warlock, as Ready or the time left
- Combat Potion reminds you when a combat potion in your bags is ready
- Healer Mana finds healers by their talents when they run an addon that shares
  them, otherwise by the role they picked, and counts every raid group
- No Movement Alert covers Charge, Intercept, Blink, Sprint, Dash and Feral Charge
  at the highest rank you know
- The class lists in these settings show the nine Forever classes

#### Ready Check Consumables

- **NEW:** Ready Check Consumables is available: the ready check row shows Food,
  Flask, Elixir, both weapon hands, Healthstone and, for Warlocks, Soulstone,
  filled with Forever consumables
- A click uses the item or casts the spell: Rogues apply poisons, Shamans their
  main-hand imbue, other classes a stone or oil, and Warlocks create a Healthstone
  or use or create a Soulstone
- The settings page shows only the options that apply on Forever

---

## v4.15.4

Nameplate interrupt icons are back, with the freeze fixed.

### Interrupt Tracker

- Nameplate Icons is back on: your saved setting applies again
- Fixed a game freeze the nameplate icons could cause in keys when a kick
  icon left a mob
- Icons on Marked Mobs works again: a teammate's ready kick shows on the mob
  carrying their focus marker before anyone kicks it
- Fixed empty icon-sized gaps that could appear beside a marked mob's
  health bar after a kick the game did not name
- Nameplate icons do less work as kicks come and go

---

## v4.15.2

Temporarily disabling nameplate interrupt icons, and less frame time from
Party Stops and the interrupt bars in big pulls.

### Interrupt Tracker

- We're temporarily disabling Nameplate Icons. Your setting is kept for when
  it returns, and the settings page says why it is off. The interrupt bars
  work as before
- The interrupt bars do less work in big pulls, for smoother frame rates

### Party Stops

- Area stops (Shockwave, Capacitor Totem, Chaos Nova and the like) watch at
  most 4 enemies by default, which costs much less in big pulls. A new
  slider, Enemies Watched, Area Stops, sets how many
- Corrected the cooldown talent cuts for Leg Sweep and Capacitor Totem

---

## v4.15.0

KitnEssentials now runs on WoW Forever. Also new: kick icons on enemy
nameplates, Party Stops, an Inspect Talents panel, caster names on External
Tracker and Movement Buffs, and settings pages that all follow one layout.

### WoW Forever (Beta)

> **Beta:** WoW Forever support is new and has not been extensively tested
> on the live Forever client yet. Expect bugs, and please report any you
> find.

- **NEW:** KitnEssentials loads on WoW Forever. Modules that work there
  run, everything else stays hidden, settings pages included
- Available: Home and Profiles, System Optimization, CVars, UI Scaling and
  Version Check; Dark Theme (more than 50 Blizzard windows in their Forever
  layouts, plus Progress Legacy, the Catalog Shop, the Talking Head and the
  PvP Rank, Skills and Statistics pages), Color Picker, Tooltips, Chat (with
  Chat History and Chat Links) and the Damage Meter; Addon Skins for Ace3,
  Baganator, BetterFriendlist, BigWigs, BugSack and Simulationcraft
- Also available: Character Panel, Inspect Panel and Compare Header (with
  missing-enchant warnings at level 60 and ranged-slot text); Player Buffs,
  Player Debuffs, Advanced Debuffs, External Tracker, Movement Buffs and
  Totem Tracker, with Forever spell lists; Combat Timer, Combat Texts,
  Cursor Effects, Player Crosshair, Range Display, Focus Castbar, Pet Status
  and Player Absorbs; Automation, Combat Logger, Merchant Pages, Secondary
  Stats, Spell Alert Opacity, Move Frames, Copy Anything and Slash Commands.
  The combat and Automation modules start off until you switch them on
- Copy from Retail: on the first Forever login of an account, a one-time
  popup explains how to export your Retail profile and opens the import box;
  the copy lands as a new profile, "KitnUI - Retail". Profiles, Sharing has
  a "Copy from Retail" card that opens the same box any time
- Retail profile strings import, and the chat line names any turned-on
  features this client does not have
- Focus Castbar skips Shield Bash without a shield and picks the kick again
  on a stance or off-hand change; Player Crosshair picks its range spell
  from your talents, class and Druid form; the Taunt countdown tracks Taunt,
  Growl and Flame Shock; Combat Texts also warns on low ranged weapon
  durability
- The Loot window glows quest items, as on retail
- Chat treats a first name and surname as one name for role icons, mentions
  and the keyword sound; a Role Icons card picks the role icons chat draws
- Options that need realms, Mythic+, keystones, the Group Finder or
  dual-spec profiles are left out there
- With the Gamepad interface style on, the skins stay off until you /reload
  in mouse and keyboard style; when the game won't let an addon reload the
  UI, a reload button appears to click instead

### Retail

Everything below is for Retail.

#### Interrupt Tracker

- **NEW:** Nameplate Icons: each teammate's kick icon (spell art,
  class-colored border, cooldown swipe and countdown) shows on the enemy
  nameplate they kicked, left of the health bar, in the same order on every
  client. When the game hides who kicked, only the right teammate's icon is
  revealed
- Icons wait on the mob each teammate announced as their focus marker
- New settings: Show Bars, Nameplate Icons, Show Above Overlapping
  Nameplates, Use Nicknames (bars show NSRT nicknames) and a Nameplate Icons
  card
- Sends and reads no addon messages, so it works the same whether or not
  teammates run KitnEssentials; the Kick Sync card is removed and an old
  Kick Sync setting does nothing
- A teammate's kick is named from the Damage Meter's Interrupts list, and
  their bar shows the kick as the meter counts it, even when the game hides
  who kicked
- Teammates' kick talents are read by inspecting them; a teammate whose
  talents cannot be read shows their longest cooldown
- Corrected cooldowns: Counterspell 20 s with Quick Witted, Mind Freeze 12 s
  after a qualifying kick, Pummel 13.5 s, Quell 18 s with Interwoven
  Threads, and a Balance Druid's Solar Beam 45 s with Light of the Sun when
  it interrupts a cast

#### Party Stops

- **NEW:** Module, off by default, on its own Party Stops tab under Kicks &
  Casts: one grid of icons for your party's crowd control (stuns, fears,
  knockbacks and grips, 19 spells), each counting down its cooldown once
  used, with the player's nickname in class color along the bottom
- A teammate's stop starts when its debuff appears on an enemy nameplate;
  your own starts from your cast. Talents are read inside dungeons, so a
  stop shows only for players who can have it
- Pick which spells show and their order, Icons Per Row, grow direction,
  icon size, spacing, timer and name text; any party, never raids, with an
  Only in Dungeons option; moves in KE Edit Mode

#### Focus Marker

- Announces "My Focus Marker is {rtN}" with the marker icon in chat, and
  tells EllesmereUI and MDT users' addons

#### Character Panel

- **NEW:** Inspect Talents panel beside the inspect window (on by default
  with Character Panel): the player's class, hero and spec trees, spec and
  hero icons, gear stat chips in the Secondary Stats colors, and a Copy
  Loadout button; a small arrow under the window's close button opens and
  closes it
- If you share their spec, a colored ring marks talents where your builds
  differ, with a legend row; turn it off with Compare With My Talents
- New Inspect Talents card: Show Talents Beside Inspect, Open Automatically,
  Show Gear Stats, Compare With My Talents and Node Size
- The settings open on inner tabs: Character, Inspect and Extras

#### External Tracker and Movement Buffs

- **NEW:** Caster Name card with Class Color, Name Color, Show Realm, Name
  Size, Name Position, X and Y offsets and Name Width; names now show by
  default, centered on each icon
- Hide My Own Name puts buffs you, your pet or your totems cast in their own
  block with no name; on by default
- Hide Buffs You Cast Yourself hides only your own casts again, so
  teammates' externals show

#### Party Cooldowns

- A new General tab, first in the strip, holds Show In, the font face and
  outline, and the colors the party frame icons, Potion bars and Raid
  Cooldowns share
- Icon Order card on the Cooldowns tab: drag Class Cooldowns, Racials and
  Trinkets into the order you want beside each party frame; the order also
  decides which icons stay when Max Cooldown Icons cuts the row. Active
  buffs always follow the cooldowns
- Timer Size and Show Decimals Below moved to the Cooldowns tab's Display
  Settings card
- Raid Cooldowns: an optional Healer position (Use Healer Position, off by
  default) moves the box to its own spot in a healer spec; its Edit Mode box
  is labeled Healer or Default and covers the whole row of preview icons
- Trinket cooldowns no longer disappear for the rest of the session when
  the game is slow to return a trinket's details
- Talent-based cooldowns use each teammate's correct talent ranks,
  including after they change spec; one failed inspect no longer leaves a
  teammate on fallback talents for longer
- The charge count no longer trusts its self-check when the game hides the
  answers, so a count it cannot confirm stays off

#### Totem Tracker

- The preview shows four icons

#### Settings

- Card titles follow one standard across about 30 pages (for example Focus
  Castbar's "Display Settings" and "Sound"; Home's "Preferences")
- About 26 pages list their cards in one order: the module's own cards
  first, then Display, Position, Font, Colors, Glow and Sound
- A switched-off module keeps its top card and description instead of a
  bare title bar
- Switches and checkboxes inside a page no longer print a chat line; the
  title-bar switch still prints On/Off
- DoT Tracker and Mythic+ Timer settings open on inner tabs (DoT: Tracking
  and Display; Mythic+ Timer: General, Timer, Forces, Objectives & Deaths
  and Enemy Overlay)
- Loot Roll and Ready Check Consumables use the standard Position Settings
  card, with Anchor From and To Screen added; the Loot Window card is now
  "Loot Window Position"
- Notes are reworded, with gold marking commands, other addons and the
  names of controls, tabs and cards
- The Close and Home Page buttons show a tooltip on hover

#### CC Tracker

- Gains Show Time Left, Swipe and Time Left Color

#### Damage Meter

- In combat, every death the meter sees happen reads as a clock time
  (1:07); raw seconds (240s) show only for a death already listed after a
  /reload or a long hitch
- A death recap longer than its list shows the newest lines, ending on the
  killing blow, in both the hover tip and the opened recap
- Death logs show damage only: the game's death recap does not include
  heals
- Windows tab, Sizing card: Window Width is now Bar Width, beside Bar
  Height, and the split sliders set exact pixel sizes
- Appearance tab, Header card: Match Text Size (on by default) and a Header
  Height slider
- While the settings are open, sample bars fill each window below its real
  rows, so sizes can be judged on an empty meter
- A UI scale change lays the meter out again without a /reload
- Shows its description while switched off

#### Dungeon Timers

- Kings' Rest, Dazar: a "NEW BOSS" alert with a new "New Boss" voice each
  time a new boss joins the fight
- Den of Nalorakk, Nalorakk: Defensive Stance on you plays "Safe"
- Altar of Fangs, Zul'jan: the two channel alerts carry "Move" and
  "Soaking" sounds; both stay off until you turn them on
- The Writhing Coil: an interrupted KICK 1 or KICK 2 line clears at once,
  silently, and an interrupted KICK 3 turns into a green DONE with a "Done"
  voice
- The BigWigs Messages list on the General tab includes the Storm Blessed
  WRONG TARGET warning (Temple of Sethraliss), following its "Show WRONG
  TARGET" checkbox
- Boss timers read the game's cast IDs again, which now arrive as text, so
  timers that follow or match a boss cast can recognize it

#### Focus Castbar

- Mute Sound On Kick CD keeps the cast sound muted for your kick's real
  cooldown, talents included (for example Counterspell 25 s, Mind Freeze
  15 s, Solar Beam 60 s)

#### Custom Cooldowns, DoT Tracker and No Movement Alert

- A single pipe character in a separator, spell name or custom text no
  longer breaks the line's colors
- The Spec pick on the settings page stays after Add, Remove or a color
  Reset

#### Dark Theme

- Inspect: the player's name is centered over the window, with the level
  and spec line just below it
- Housing: the Homes dropdown is skinned on both the House Information and
  Blueprints tabs, and the Blueprints page (list, group headers, details and
  budgets) is skinned too
- The Renown skin option is removed: its window no longer exists

#### Addon Skins

- BetterFriendlist: the status stripe stays 2 screen pixels wide at any
  window scale, the guild tab's scroll bar is skinned, and the old-style
  portrait shows one icon
- Mythic Dungeon Tools: the skin option is removed, since the addon now
  ships its own dark look

#### Tooltips

- Darker default backdrop. A color you picked yourself is kept

#### General

- Select Frame: the frame picker now picks the chat panel and the Damage
  Meter, and frames anchored to either land on it even when it appears later
- Edit Mode: Custom Cooldowns, No Movement Alert and the Mythic+ Timer
  follow the mouse when dragged at a Scale other than 1
- Reload Now, the Home page's Reload UI button, the minimap button's
  middle-click and /kes resetgui reload right away, in combat too
- System Optimization counts a graphics setting the game refuses as "could
  not be applied"
- A damaged block in an imported profile string is skipped instead of
  breaking that setting
- The UI Widgets Edit Mode box reads "Top Center Container"
- Bundled libraries updated: LibSpecialization, LibSharedMedia, AceDB,
  LibDBIcon and LibKeystone

---

## v4.14.1

### Party Cooldowns

- Party Cooldowns now show on DandersFrames party and arena frames, as they
  already do on Blizzard's party frames and EllesmereUI's

## v4.14.0

An update notice for new versions, a new K icon, and more Party Cooldowns
work.

### General

- **NEW:** Update notice. When someone in your guild or group runs a newer
  KitnEssentials, a chat line at login tells you a new version is out, and
  the settings window shows it next to your version
- **NEW:** "Show Update Notice in Chat" on the Home page turns the chat line
  off

### Minimap

- New K icon on the minimap button, in the addon list and in the M+ forces
  tooltip, purple fading to pink

### Party Cooldowns

- **NEW:** Guardian Druids show a Frenzied Regeneration cell with its
  charges. Berserk and Incarnation refill it, and uses while either is up
  spend nothing
- **NEW:** Unstable Felheart Crystal shows for anyone wearing it, starting
  when its shield lands on the wearer
- On your own row, a Well-Honed Instincts auto-cast spends no charge
- The Soulcoiler Ritual Vessel's cooldown now drops 30 seconds each time an
  ally dies, as it does in game
- Talents from another spec no longer hide a cooldown's other talent changes:
  Holy and Retribution Paladins now count Improved Blessing of Protection,
  Unbreakable Spirit and their Avenging Wrath talents
- The settings preview shows one trinket, one potion and one external per
  row instead of repeats
- Max Cooldown Icons and Max Active Buff Icons have tooltips explaining how
  they share a row with Icons Per Row

### Party Potions

- Each row shows the potion that was actually drunk, not always Light's
  Potential, and its Ready bar keeps that icon until the rows are cleared
- The settings preview shows a different listed potion on each sample row

### DoT Tracker

- Feral no longer lists Thrash

### Mythic+ Timer

- The live pull estimate keeps its trailing zero, so 3.40% no longer shows
  as 3.4%

### Raid Notifications

- The LOOT BOSS alert shows a new filled cat head, purple fading to pink
  with bright eyes, half again as large as before and clear on light
  backgrounds

### Addon Skins

- BetterFriendlist: the friends list portrait shows the same cat head

---

## v4.13.1

### Pet Status Text

- Demonology accepts the Felguard or the Felhunter in every instance, raids
  and keys included, and shows WRONG PET only for another demon

---

## v4.13.0

Season 2 Dungeon Timers, Custom Cooldowns, Divine Arbiter and Raid
Cooldowns, plus a long list of Party Cooldowns, Damage Meter and skin
work. Two saved settings reset with this update: lengths you typed into
the Party Cooldowns Spell CD boxes or the Trinket Cooldowns card are
deleted, because lengths now come from each player's talents, and the CC
Tracker's Max Enemies is replaced by Enemy CCs Shown, which starts at 5.

### Dungeon Timers

- **NEW:** Season 2 dungeons: boss timers and cues for Altar of Fangs,
  Den of Nalorakk, Kings' Rest, Murder Row, Ruby Life Pools, Temple of
  Sethraliss, The Blinding Vale and Voidscar Arena. They follow BigWigs'
  messages and bars, and each boss's sound-only reminders sit under it
- The settings page has six tabs: Dungeon Bosses, Dungeon Trash, General,
  Bars, Texts and Nameplates. A BigWigs Messages summary in the header
  has a Check now button, and the Dungeon Trash tab says when a Season 2
  dungeon has no trash alerts yet
- Season 2 bosses play their cue voices and show shorter texts, and 40
  more personal aura reminders are added, 28 of them on by default
- **NEW:** Ruby Life Pools wind map. During Kyrakka and Erkhart, a panel
  names the next wind's side and where the drop lands. In a key it follows
  BigWigs' Winds bars, and it hides when Erkhart dies. On by default at
  0.9 scale, with an Edit Mode mover. The Winds of Change row is off by
  default
- **NEW:** WRONG TARGET warning for Adderis and Aspix (Mythic and Mythic+,
  needs BigWigs with LittleWigs). While your target is the boss carrying
  Storm Blessed, red text shows above the screen's center with the
  buff's icon on each side and a Wrong Target sound, at most once every 3
  seconds. On by default, with a preview and a sound dropdown on its
  Storm Blessed row
- 37 new voice sounds are bundled and the other 40 are re-recorded, and
  the GGEZ sound is trimmed to 2.65 seconds. Sounds other modules use by
  default change too: Aggro in Combat Texts, Interrupt in Focus Castbar,
  Time Spiral and Whisper in Chat

### Custom Cooldowns

- **NEW:** Custom Cooldowns, the first tab under Class Tools > All
  Classes. Type a spell ID, choose All Specs or one spec, and the spell
  shows as a line such as "Spell Reflection - 18" while it counts. Off by
  default
- A spell with two or more charges shows only when every charge is spent
- Lines attach under Combat Texts by default, or sit at their own
  position with their own font and an Edit Mode mover. Options: Show When
  Ready, Hide Out of Combat, growth direction, spacing, colors and a
  ready sound

### DoT Tracker

- **NEW:** Show In card: Dungeons, Delves, Raids, Open World and Arenas /
  Battlegrounds, all ticked. Where it is hidden, nothing is counted
- **NEW:** Cooldown Manager card. Attach to Cooldown Manager (off by
  default) puts each DoT's count on its Cooldown Manager icon (Essential,
  Utility or Tracked Buffs), with Position on Icon (Above, Below or
  Center) and X and Y offsets. An attached count has no glow or target
  timer, and the other DoTs close up in the row
- Where no icon shows the DoT itself, Guardian's Thrash and Blood's Blood
  Plague counts sit on the Thrash or Blood Boil icon
- With EllesmereUI's Cooldown Manager, an attached count stays hidden
  until EllesmereUI shows the icon, usually at the DoT's first
  application after a /reload. The preview hides its sample then, and a
  note on the card says so
- DoT Tracker is the second tab under Class Tools > All Classes, after
  Custom Cooldowns. Speed is hidden when the glow is Pulse Border, and
  Rupture is no longer listed under Subtlety Rogue

### Divine Arbiter

- **NEW:** Divine Arbiter, on a new Paladin tab under Class Tools (it opens
  on that tab for a Paladin). Off by default. For a Retribution Paladin
  with the tier 4-piece, one icon shows while the Divine Arbiter buff is
  up: the spender to press next (Divine Storm or Templar's Verdict), with
  a 20 second countdown and a green glow
- Position, icon size, spacing, glow and timer are adjustable, with an
  Edit Mode mover. An optional sound plays once when a buff starts

### PI Assist

- The glow tries again when the game refuses the aura list call

### No Movement Alert

- Set to the Player Frame and attached to Combat Texts, it no longer
  jumps off the Combat Texts stack at login

### Party Cooldowns

- A cooldown's length comes from the spell's cooldown with the player's
  talents applied, for you and your teammates. A count keeps running when
  a talent read changes its length
- **NEW:** Two-charge spells show a charge digit (0, 1 or 2) and turn gray
  only at 0. The settings mark them "(2 charges)". Inside a key the digit
  is shown when the game allows the read, else the cell keeps a single
  timer
- Changed: the typed Spell CD boxes and the Trinket Cooldowns card are
  removed, and lengths you typed are deleted from every profile and on
  import
- **NEW:** Party Frame Icons, a switch heading the Cooldowns tab and on by
  default. Off removes every icon beside the party frames, while Potion
  Bars and Raid Cooldowns keep working
- On the Above and Below sides, Grow gains Center (cooldown icons centered
  on the frame's edge, buffs on their own line) and a centered column (Up
  above, Down below)
- Teammates' on-use trinkets show their gray cooldown icon on their row.
  A teammate's trinkets appear after a cold start without a manual
  inspect, and a read made before their gear is known is refused
- Soulcoiler Ritual Vessel is tracked: its cooldown cell starts when the
  shield buff lands on the wearer
- A Retribution Paladin with Radiant Glory no longer shows an Avenging
  Wrath cell once their talents are read
- Talent reads are steadier: your own talents wait for the talent data at
  login, a teammate who never answers rests after 3 inspects (was 12),
  and KE waits 3 seconds after another addon inspects someone
- Party rows stay in place while the game refuses a move, and are placed
  again once the roster settles. A switched-off spell no longer resets the
  counts of the spells after it, and a negative icon spacing no longer
  moves the icon row toward the party frame

### Raid Cooldowns

- The Party Cooldowns tab Healer Externals is now Raid Cooldowns. Your
  saved settings and the box's position carry over, and each healer's
  talents are read
- **NEW:** After each healer's external, the box shows Blessing of
  Protection (or Spellwarding), Roar of Sacrifice, Innervate and Spatial
  Paradox, then the raid cooldowns: Darkness, Anti-Magic Zone, Rallying
  Cry, Zephyr, Aura Mastery, Tranquility, Rewind, Divine Hymn, Power Word:
  Barrier, Spirit Link Totem and Dream Flight. All are on, party only, and
  each can be switched off in the Spells card
- Your own externals and raid cooldowns show in the box, first in each
  group, whether or not Include Yourself is on
- Searching "raid cooldowns" in the settings sidebar finds Party
  Cooldowns

### Potion Bars

- **NEW:** Dark Mode on the Potions tab, off by default. Bars fill with
  the class color at full strength, names are white while cooling and
  class-colored when ready, and the drained part uses your Background
  Color. Class Color Bars, Class Color Names and Bar Color gray out while
  it is on
- Members show their NSRT nickname on their bar, and your own bar shows the
  icon of the potion you drank
- The timer digits are no longer cut off at the bottom, and the bars snap
  back to the pixel grid after a move or restack. The bars and the Raid
  Cooldowns box wait until combat ends to take their place when the game
  refuses a move

### External Tracker

- **NEW:** Show Caster Name, off by default. On, the caster's name shows
  under each icon in class color

### Movement Buffs

- **NEW:** Show Caster Name, off by default, as in External Tracker

### CC Tracker

- Changed: Max Enemies is replaced by Enemy CCs Shown (1 to 15, default
  5), and a saved Max Enemies is deleted from every profile and on import
- The box is only as tall as the rows shown, so it no longer pushes up
  the screen. Up to 15 enemies are always tracked, and rows past the shown
  count slide into view as CCs above them end
- Dragging the Enemy CCs Shown slider no longer costs frame rate

### Damage Meter

- While the settings window or /kes edit is open, each meter window shows
  a numbered chip at the left of its header, in the theme color. The same
  numbers label the layout map, the size sliders and the Default Display
  rows. /kes dm report with no number posts the window numbered 1
- Pointing at a settings row, map box or size slider outlines that meter
  window and fades the others. Pointing at a meter window lights its row
  and box
- The page has four tabs: Windows, Appearance, Behavior and Spell History.
  Lock Dock and the Tip card are gone, and the dock always shows in
  /kes edit while the module is on
- The Windows tab has three layout buttons, a layout map where you drag a
  gap to resize windows, an Even Sizes button, labeled size sliders and a
  "Meter Size" readout in pixels
- The segment menu and view picker marks, and a saved Accent border, draw
  in the theme color instead of white
- Bar Spacing goes down to -1. At -1 outlined bars share one edge line and
  the last bar is never cut off

### Character Panel

- With Character Panel on and Dark Theme off, the inspect window's
  Transmog and Talents buttons sit side by side at the top, so the
  Talents button no longer covers the average item level. With Dark Theme
  on, nothing moves, and its dressing room button reads Transmog
- The four Ancient Hash'ey Battle Art glove enchants show Short, Verbose
  and Full labels, such as Shield and Fire DoT, in place of a cut-off
  purple name. A colored enchant name now shows in the normal text color

### Addon Skins

- Better Friendlist: the Modern window gets KE's flat dark look. This
  covers the side tabs, the Battle.net and filter bars, group headers,
  the Requests page and the Who and Raid buttons. KE dresses only the
  layout Better Friendlist is using and follows a live switch between
  Modern and Legacy
- Modern friend rows are flat, with a status stripe, a larger class icon
  (EllesmereUI's icons when it is loaded), a same-zone accent, a selection
  fill and an accent group count. The Kitn logo replaces the portrait, the
  close X is larger, and scroll bars hide while nothing scrolls
- The invite button shows Blizzard's invite glyph in KE colors in both
  layouts, and the Battle.net tag text is the same blue on both themes
- BigWigs' sound pickers (Sounds, Pull, Victory, Wipe, Battle Res, Auras,
  Keystones and boss ability sounds) get the same flat dark box as
  Countdown Type, search box included

### Skinning

- Reputation rows show the hover tint again

### Settings Window

- 22 cards on 18 pages that pick several things of one kind, such as
  where a module runs, which consumables, which specs, roles, filters or
  alerts, now show small checkboxes in a grid instead of a column of
  switches. Saved settings, tooltips and graying are unchanged
- Icon Spacing sliders go down to -1 on Advanced Debuffs, External
  Tracker, Movement Buffs, Player Buffs and Debuffs, Party Cooldowns,
  Raid Cooldowns, Shaman Proc Cooldowns, DoT Tracker, Ready Check
  Consumables and the Damage Meter's Spell History. At -1 neighboring
  icons share one border line
- Position sliders span the screen by default on every page that has a
  Position card (Dungeon Timers stays at -800 to 800)
- Grow and anchor dropdowns on several pages list their choices in a new
  order. Your saved picks are unchanged
- The resize grip starts sizing from where you press it, which stops the
  window jumping at the start of a drag
- PI Macro: the "Add /use 13 to the macro." note moved into the box's
  tooltip

### Glow Settings

- A Pixel glow keeps its dashes marching when you change only its color.
  Changing the line count, size or speed still restarts them

### Frame Anchoring

- Picking a Select Frame anchor that would loop no longer causes a Lua
  error. This covers the Top-Center widgets, the chat panel, alerts and
  event toasts anchored to the Blizzard frame they carry. The display goes
  to the screen and a chat line says why, once
- The chat panel refuses every chat window, its tab, the dock and the chat
  alert frame as an anchor, not only the window seated in it
- A name like "Parent.child" now anchors to that child. Edit Mode boxes
  cannot be picked, and the frame chooser skips them

### Profiles

- A profile name longer than 50 characters, or made only of spaces, is now
  refused with a message instead of causing an error. A saved global
  profile with such a name falls back to Default

### Libraries

- Bundled libraries are locked to exact versions, so every download runs
  the same code. Range Checker's range library is updated to its current
  version

---

## v4.12.0

### Party Cooldowns

- **NEW:** Party Buffs is now Party Cooldowns. Beside each teammate's party
  frame, a row shows their spec's offensive and personal defensive
  cooldowns and their racial at all times, plus trinket buffs while active.
  If you already use Party Buffs, the new rows show with no change to your
  settings
- An icon is full color when ready, shows its timer while its buff is up,
  then turns gray with the time left, such as "1:14". Earth Elemental,
  Invoke Xuen and Summon Infernal show their summon's time left first
- Lengths are listed per spec, since the game hides real cooldowns. When a
  key starts, class spells with a cooldown of 1:30 or longer go back to
  ready; trinkets keep counting. A cooldown already running when you
  /reload or join shows as ready until its next use
- Talents are read from teammates, so talent-swapped icons, shorter
  cooldowns and talent-only spells show correctly. A ready check outside a
  key reads them again
- Stoneform, Fireblood and Shadowmeld show for Dwarf, Dark Iron Dwarf and
  Night Elf teammates. Frostwyrm's Fury is on the Frost Death Knight list,
  off by default
- **NEW:** Glow While Active, on by default: an icon glows while its buff
  or summon is up, as a yellow Pulse Border by default. Buff icons glow
  too while this is on
- **NEW:** Max Cooldown Icons (default 6) sets how many cooldown icons come
  before the buff icons. Max Icons Per Member is now Max Active Buff Icons,
  and Timer Size sets both the timer and the gray countdown
- **NEW:** Icons Per Row (default 14) wraps a row onto more lines, and Grow
  picks which way they go. The Healer tab has its own Icons Per Row
  (default 3), Icon Size (default 32) and Grow, so Use in Healer Specs rows
  now wrap at 3 icons of 32 pixels until you change them
- The Tracked card lists Class Cooldowns (was Offensive CDs, now with
  defensives), Trinkets, Externals, Potions and Racials as checkboxes.
  Include Yourself, off by default, adds a row to your own frame
- The Class Cooldowns list has a class dropdown, a heading per spec, and
  per spell an on/off box, a Spell CD box and up and down arrows. Trinkets
  have a Trinket Cooldowns card for their lengths
- The settings preview shows sample teammates filled to your icon limits,
  and hides the real rows while it shows
- Changed for Party Buffs users: Externals now start off (tick it again to
  bring them back); Time-Left Swipe is off by default; Big Defensives and
  spells added by hand to Offensive CDs are gone; Frame Strata is removed,
  as rows always sit at the party frame's strata

### Potion Bars

- **NEW:** Potion Bars on the Party Cooldowns page's Potions tab, on by
  default. In a party, one movable box shows a bar per member for their
  combat potion's 5 minute cooldown, with their name in class color and the
  time left. Never in a raid or solo
- Starting a key clears every bar. A second potion drunk while a potion
  from before the key is still up starts that member's bar. Your own bar
  starts from your potion cast. Healing potions are not tracked
- Show Ready Bars and Include Yourself, both on by default, keep a "Ready"
  bar for members whose potion is ready and add your own bar
- Settings for size, Grow, spacing, timer text, bar and background colors
  (the background can be see-through), class colors, position and strata,
  with an Edit Mode mover

### Healer Externals

- **NEW:** Healer Externals on the Party Cooldowns page, on by default. In
  a party, a small box shows each party healer's external: Pain
  Suppression, Guardian Spirit, Ironbark, Life Cocoon, Blessing of
  Sacrifice or Time Dilation. Never solo, in a raid or in an arena
- An icon is full color while ready and turns gray with the time left when
  its buff lands on anyone in the party. Your own external is not shown.
  When a key starts, externals of 1:30 or longer go back to ready
- By default the box sits just above Healer Mana, or left of the screen's
  center while Healer Mana is off. Attach to Healer Mana places it above or
  below Healer Mana and matches its icon size

### Glow Settings

- Glows on aura icons start and stop with their aura (Party Cooldowns, Aura
  Externals, Time Spiral, Movement Buffs and PI Assist), so a hidden icon
  no longer runs its glow
- The Alert glow style animates six times faster at the same Speed

### Interrupt Tracker

- Inside a key, a teammate no longer shows twice, on a starred bar and on
  their Ready row. Every kick lands on one teammate's row
- When the game hides who kicked, the kick goes to the teammate the Damage
  Meter names, or else the one most likely to have used it: a ready kick
  first, then the shortest kick cooldown, then party order. These guesses
  are not marked and can now and then be wrong
- The * mark and the separate kick record bars are gone, and the frame is
  sized for five rows. Max Records and Teammate Kick Duration are removed
- Warrior and Protection Paladin rows count their kick's own cooldown

### Damage Meter

- Player names end just before the damage or healing value, so a long
  value no longer covers the name
- Spell, enemy and death recap rows have two lines: the name across the
  full row, with the numbers below in smaller, dimmer text. Heal rows in
  the death recap name the healer
- With Only on Mouseover ticked, the header icons hide again when the
  cursor leaves the header, even across a splitter between docked windows

### Healer Mana

- A healer from another realm now shows their spec icon
- New profiles get a new look: Healer Mana sits at the party frames with
  larger icons and text, and hides while your spec is a healer. It stays
  off by default, and an existing setup keeps its look and place
- Other displays can now pick Healer Mana as their Select Frame anchor
  (KitnEssentialsHealerMana)

### DoT Tracker

- The target timer shows whole seconds with no unit letter ("12", not
  "12 s"), at every length
- A DoT the game refuses to build no longer holds every DoT's count down
  until a /reload: it builds again when you leave combat
- An enemy whose nameplate the tracker cannot follow gives its place to the
  next enemy at once

### CC Tracker

- An enemy whose nameplate the tracker cannot follow no longer holds an
  empty row
- New profiles show up to 5 enemies (was 15), 10 pixels lower. An existing
  setup keeps its values

### Addon Theme

- **NEW:** Ulduar, a white theme preset. Text on a light accent turns dark
  so it stays readable

### Frame Anchoring

- Choosing a Select Frame anchor that is the display itself, sits inside
  it, is anchored to it, or is not a usable frame no longer causes a Lua
  error. The display goes to the screen at its saved points, and a chat line
  says why
- Edit Mode measures a drag against the anchor the display really uses, so
  the display no longer jumps when you let go

### Combat Texts

- Combat Texts no longer takes in an attached display that it is itself
  anchored to. That display keeps its own place and Edit Mode mover
- On the pages of displays that can attach to Combat Texts, the Position
  and Font cards follow whether the display is really attached, with a note
  when Combat Texts is off

### Shaman Proc Cooldowns

- The Position card offers Anchored To, and Edit Mode drags the display in
  the chosen frame's space

### Settings Window

- The resize grip grows or shrinks the window from its top-left corner and
  stops at the screen's right and bottom edges
- The window stays on whole pixels and on the screen, fits itself again
  after a UI scale or resolution change, and keeps its title bar in place
  when minimized
- Sound dropdowns list None first, then the sounds from A to Z

### Automation

- Hide Zone Text is now the only setting that hides zone text, and works
  whether Automation is on or off. Your profiles keep zone text hidden
  wherever it was hidden
- Hide Zone Text moves into the Interface Cleanup card, beside Hide
  Helptips; you can change it while Automation is on. Both follow a
  profile switch

### Dark Theme

- The Zone names row on the On-Screen Messages tab loses its Hide box (use
  Automation's Hide Zone Text), and its Preview shows only the zone names

### Skinning

- Ace3 settings windows: sliders take KE's slider look, and dropdown lists
  follow the Addon Config Windows (AceGUI) skin
- Hover highlights stay one pixel inside their border after a UI scale,
  resolution or Panel Scale change
- The Mythic+ tab's weekly affixes keep their square skin on every refresh
- BugSack: the Options tab, its dropdowns and its checkboxes take KE's skin

---

## v4.11.0

### Shaman Proc Cooldowns

- **NEW:** Shaman Proc Cooldowns, on a new Shaman tab in Class Tools. A
  countdown starts when Nature's Guardian or Thunderous Paws fires, so you
  can see when it can fire again. Off by default
- Nature's Guardian counts 45 seconds, or 30 with Natural Harmony (35 in
  arenas and battlegrounds). Thunderous Paws counts 20 seconds
- A tracker shows only while you know its talent and its box under Tracked
  Talents is ticked
- Shows as Text or Icons. Text can attach to Combat Texts, below No
  Movement Alert. Show When Ready and Play Sound When Ready are off by
  default
- It has its own Edit Mode mover, and shows a preview while a Combat
  settings page or Edit Mode is open

### Nicknames

- KitnEssentials' own nickname list is retired. Damage Meter, Death
  Notifications and Healer Mana now show only Northern Sky Raid Tools
  nicknames. If you saved nicknames in KitnEssentials and do not use
  Northern Sky Raid Tools, those players now show their character names

### DoT Tracker

- Each DoT's count and icon border now show the DoT's own color
- **NEW:** DoT Colors on the Count Text card, on by default. Off gives the
  old look: the Some Have It color and a black border
- **NEW:** Full Coverage Color, on by default: the count turns All Have It
  when every counted enemy has the DoT. Off, it keeps the DoT's own color
- Your DoTs lists one DoT per row, each with a Color swatch and a Reset
  button
- Corruption and Immolate share a row with Wither ("Corruption / Wither",
  "Immolate / Wither") and show Wither's icon while you know Hellcaller's
  Wither. The separate Wither row is gone
- New rows: Thrash for Feral and Guardian, Moonfire for Feral with Lunar
  Inspiration, Shadow Word: Madness, Unstable Affliction, Doom for
  Demonology and Dread Plague for Unholy. A talent row shows only while you
  know its talent
- Flame Shock's count tops out at 6 enemies, and Dread Plague's at 1
- Deep Wounds (Arms, Fury and Protection) shows only while you know Deep
  Wounds, Mortal Wounds or Colossus Decimator, and starts unticked. If you
  used it on Arms or Protection, tick it in Your DoTs to get its icon back
- Serpent Sting is removed, so Hunters see no tracker unless they add a
  DoT
- **NEW:** Only Enemies Fighting Your Group on the Who Counts card, on by
  default. Solo or in a party, an enemy counts only while you, your pet or
  a party member is on its threat list. In a raid, and for enemy players
  and their pets, counting works as before

### Combat Texts

- **NEW:** Attach to Combat Texts for Hunter's Mark Tracking, Havoc
  Tracker, Combat Potion Ready and Missing Forms, off by default. Attached,
  it joins the Combat Texts stack and moves with it, and its Position card
  and Edit Mode mover hide
- Attached Hunter's Mark, Havoc and Potion Ready text uses the Combat Texts
  font and outline in its own color. Missing Forms keeps its own icon size
  and caption font, with the caption above the icon
- The stack has a fixed order, top to bottom: the Combat Texts lines, Pet
  Status, Potion Ready, Missing Forms, No Movement Alert, Shaman Proc
  Cooldowns, Hunter's Mark and Havoc. A hidden entry leaves no gap
- **NEW:** Override Text Size, off by default, for attached Pet Status, No
  Movement Alert, Hunter's Mark, Havoc and Potion Ready. On, a Text Size
  slider sets that text's own size
- In the rare case where the game hides whether a line is shown during
  combat, the stack no longer leaves a gap or lets lines overlap

### Chat

- **NEW:** AFK/DND Tags on the Display Settings card, on by default. A
  player who is away or busy shows an orange [AFK] or red [DND] before
  their name, your own lines included
- Lines relayed from Discord show the Discord icon before the sender's
  name
- Typing "<Away>" or "<Busy>" in a message no longer turns it into a
  colored [AFK] or [DND]
- The chat panel, tab bar, edit box, Chat Copy window and web address
  popup borders draw one screen pixel thick at every UI scale (some scales
  drew two), and stay that way after a UI scale or resolution change
- The Display Settings, Backdrop, Chat Tabs and Chat Links cards are
  regrouped, with separator lines. No setting changes

### Raid Notifications

- **NEW:** Auto Ready When Benched in General Alerts, on by default. In
  raid group 7 or 8 outside any instance, a ready check someone else
  starts is answered Ready for you, with a line in chat. In combat it
  leaves the check to you
- Bonus Rolls Missing shows again in this season's Mythic+ dungeons and
  raids while your bought Nebulous Voidcores are below the cap, with the
  currency's current icon

### Automation

- Voidcore quest automation works at Orin Straylight instead of Decimus,
  and hands in the quest itself, even with Auto Turn In Quests off
- **NEW:** a Quest dropdown beside Auto Complete Voidcores (was Auto
  Voidcores) picks Gold, Veteran Mistcrest or Voidlight Marl. Gold by
  default
- While Auto Complete Voidcores is on, Auto Accept Quests and Auto Turn In
  Quests leave Orin's three Voidcore quests alone. Only the quest you
  picked is taken for you

### Party Buffs

- **NEW:** Use in Healer Specs, off by default. On, a healer spec places
  the icons by a separate Healer copy of Side of the Frame, Frame Strata, X
  Offset and Y Offset, and changing spec moves them at once
- The first time you turn it on, the Healer copy starts from your current
  placement, so nothing moves until you edit it
- Side of the Frame moves into the Position card. Default and Healer tabs
  above the card pick which placement you edit

### Interrupt Tracker

- The Position Mode card is gone. Default and Healer tabs above Position
  Settings pick which position you edit, and the Healer tab holds Use
  Healer Position. Your settings are unchanged
- A teammate from another realm who runs an addon that shares specs now
  gets their spec's interrupt, cooldown and place among the Ready rows, as
  a same-realm teammate does. A Balance Druid shows Solar Beam (60 s)
  instead of Skull Bash (15 s)

### Settings Window

- Position cards replace the two anchor-point grids with two dropdowns on
  one row: Anchor From, and To Screen's (To Frame's when anchored to a
  frame). Each lists the nine points, the cards are shorter, and the rows
  have a little more room between them
- **NEW:** Death Notifications, Skyriding UI, Havoc Tracker, Hunter's Mark,
  Damage Meter and No Movement Alert (while not attached to Combat Texts)
  get Anchored To (Screen Center, Screen (UIParent), Player Frame or Select
  Frame). Nothing moves until you pick one, and Edit Mode drags follow the
  chosen frame
- The Death Notifications position card drops Anchor From, which had no
  effect, and its anchor dropdown spans the row
- A card note that wraps onto several lines no longer overlaps the row
  below it
- Closing the settings window while a World Marker Cycler keybind button
  reads "Press a key..." cancels the capture. Your next key press works as
  normal and the saved keybind stays
- With ElvUI, the Chat and Tooltips pages open from the sidebar and say
  that ElvUI handles them, instead of "Coming Soon"

### Dark Theme

- The Fonts tab has its own tabs: Skinned Windows, Blizzard Text and
  On-Screen Messages. The four message cards are now one On-Screen Messages
  card
- Elements gains an Alert Frames tab after UI Widgets. The alert and event
  toast settings move there, and Open Settings on those Edit Mode movers
  opens it
- Status Bars, Text Widgets, Spell Icons, Top-Center Container and Event
  Toasts switch on and off from their card's title bar, with a line in
  chat. A card that is off shows only its title bar
- One Text Widgets switch replaces Enable Text Widget Styling and Style
  Text
- Shorter labels throughout, for example Flat Bar + Backdrop (was Strip
  Blizzard Textures & Add Backdrop) and Spell Icons (was Widget Icons)
- Settings that have no effect now gray out: Category Sizes while Replace
  All Blizzard Fonts is off, Bar Label Size and Bar Text Size while Status
  Bars or their Restyle checkbox is off, and Backdrop and Border while Flat
  Bar + Backdrop is off
- Sidebar search finds Dark Theme by its tab and card names, such as
  "alert frames", "spell icons" or "on-screen messages"
- The top-center widgets Edit Mode mover is renamed Top-Center Container,
  to match its settings card

### Skinning

- Trade: when the other player changes their offer, the warning icon left
  of "Trade" on the Trade button shows again, with its tooltip
- Chat Settings, Text to Speech: the Play Sample and Defaults buttons, the
  voice dropdowns, the checkbox and the rate and volume sliders get the
  KitnEssentials look
- Scroll bar arrows show again on the guild charter, Guild Registrar,
  Click Casting, Trainer and Currency Transfer Log windows
- With the Character skin on, the dark plate behind the Reputation and
  Currency lists now follows tab switches: it shows on Reputation and
  Currency and hides on the Character tab
- The aura tooltip border draws one screen pixel thick at every UI scale,
  and stays that way after a UI scale change

### Addon Skins

- Mythic Dungeon Tools: the pull buttons, the new pull button and the
  enemy spell buttons are skinned only when both the Addon Config Windows
  (AceGUI) and Mythic Dungeon Tools rows are on
- RCLootCouncil: the "more info" arrow keeps its accent color after you
  click it, and borders stay one pixel wide after Ctrl+mouse wheel scaling

### Character Panel

- With the Character skin off and Widen Character Window on, the inset box
  on the Character tab widens to the stat pane, so the right column of
  slots sits inside it, and Blizzard's thin inner border is hidden

### Group Finder

- After KitnEssentials' Search button or a filter that searches, a
  "Searching..." cover hides the old results until new ones arrive, the
  search fails or the game blocks it. Hovering an old row no longer causes
  a Lua error
- With the Group Finder skin on, Start a Group no longer draws over the
  "Searching..." cover

### Aura Tracking

- External Tracker and Movement Buffs previews no longer draw the dark
  cooldown sweep, matching the live display. Any aura display with Swipe
  off does the same
- Player Buffs and Player Debuffs previews hide the countdown when Show
  Timer is off
- Advanced Debuffs, External Tracker and Movement Buffs, turned off in a
  vehicle and on again after you leave it, show at once instead of after
  the next loading screen. Turned on while you sit in a vehicle, they wait
  until you leave it
- Player Buffs and Player Debuffs, turned off and on again without a
  /reload, show the right auras at once

### No Movement Alert

- Attached to Combat Texts, it moves out of the way as soon as a Combat
  Texts line appears or disappears, or Combat Texts changes its font or
  spacing. Turning Combat Texts off or on moves it to its own spot and back
  at once
- The alert no longer leaves an extra Spacing gap after its last spell.
  Attached to Combat Texts, the gap below it matches the Combat Texts
  spacing instead of doubling it

### Havoc Tracker

- Changing the font, size, outline or color now asks for a /reload when
  you close the settings window. While attached, so do the attach toggle,
  the size override and the Combat Texts Font card

### Pet Status

- On a class with no pet, the settings preview follows Attach to Combat
  Texts and Combat Texts being turned on or off

### CC Tracker

- In the rare case where the game refused to build its rows, turning the
  module off and on brings them back without a /reload

### Class Tools

- Class Tools opens on the Shaman tab for a Shaman, instead of All Classes
- Sidebar search finds Class Tools for "shaman", "nature's guardian",
  "thunderous paws" and "ghost wolf"

### Dungeon Timers

- In the settings spell list, hovering a spell row now tints it. The
  selected row keeps its accent color

---

## v4.10.0

### DoT Tracker

- **NEW:** DoT Tracker, in Class Tools > All Classes. One icon per DoT your
  spec applies, with a count of how many enemies in combat carry yours
  ("3/6"). Off by default
- The count turns green when every counted enemy has the DoT; a DoT nobody
  has shows its icon with "0/6"
- Your DoTs lists each spec's DoTs with spell icons. Talent DoTs show only
  while the talent is known, and you can add or remove your own by spell ID
- Who Counts: only enemies in combat, up to 40 (20 by default)
- Layout: icon size, spacing, grow direction, the count on, beside, above or
  below the icon, and three count formats. With Show Icon off, the counts
  take the icons' places
- Target Timer shows your target's time left on the icon, and Glow lights
  the icon when every enemy has it. Both are off by default
- It can anchor to the screen, the player frame or a chosen frame

### CC Tracker

- **NEW:** CC Tracker, a fourth tab on Dungeon Tools > Kicks & Casts. Each
  enemy held by a long crowd control gets a row: the spell's icon, its time
  left and the enemy's name. Off by default
- Rows stack from the saved spot and close up when a crowd control ends. An
  enemy held by up to three shows them side by side, shortest first
- The time left reads the same as the nameplate's own countdown
- Tracks crowd control from anyone by default, or Mine Only. Every Crowd
  Control adds short stuns too
- Tracked Crowd Control shows one class at a time from a dropdown with
  class icons. Add or remove your own by spell ID
- Settings for icon size, row spacing, Max Enemies (up to 40), grow
  direction, the time left font and decimals, and the enemy name

### Alter Time

- **NEW:** Alter Time, for Mages, on a new Mage tab in Class Tools. When you
  cast Alter Time, your health at that moment ("62%") shows above Alter
  Time's icon in the Cooldown Manager's Tracked Buffs. Off by default
- The number clears on the return cast, after 10 seconds, on death and on a
  loading screen
- Attach To and Position on Icon (Above, Center or Below) set where it
  sits. Without a visible Alter Time icon it uses its own screen position

### Interrupt Tracker

- Every party member with a kick always has a row, ready or cooling, in and
  out of a key, and every ready row reads Ready
- Where the game hides who kicked (any dungeon), a teammate's kick that the
  damage meter names lands on their own row at once, with the kicked spell's
  icon and the mob's marker. A kick it cannot name stays a record
- In a key, a teammate's repeat kick can land on their row marked `*`: the
  meter's best guess, which can now and then be the wrong teammate. A
  Warrior's or Protection Paladin's credited row also reads `*`, as it may
  have been a throw or Avenger's Shield
- Entering a key keeps every row and its running cooldown
- "Max Bars" is now "Max Records" and limits only the records beside the
  rows, so the frame is taller
- **NEW:** a Balance Druid's Solar Beam has its own row
- Fewer false records: an enemy stopping a party member's cast, or one
  interrupt reported twice, no longer adds one

### Combat Texts

- **NEW:** an "AGGRO" line that shows in combat while a mob is attacking
  you. On by default inside Combat Texts (the module itself stays off by
  default) and never shown on a tank spec
- **NEW:** Instances Only (on by default: dungeons and raids, Mythic+
  included) and Pulse (off by default) for the AGGRO line
- **NEW:** an Aggro sound, in every sound list, played with the AGGRO line
  at most once every 2 seconds. On by default
- No Target is now on by default. If you have Combat Texts on and never
  ticked No Target, "NO TARGET" now shows in combat

### Pet Status

- **NEW:** Attach to Combat Texts, off by default. On, the pet text becomes
  the last line of the Combat Texts stack in its font, and its own position
  and font settings hide
- Warlocks with Grimoire of Sacrifice no longer see a false "PET DEAD" after
  sacrificing, or while the game hides the sacrifice buff in combat
- Warlocks: a "PET MISSING" or "PET DEAD" showing when a fight starts stays
  up through the fight. Summoning a demon clears it

### Great Vault Alert

- **NEW:** Reward Cover. At the vault, in a rested area with a reward to
  claim, each card holding a reward is covered by a card you click to
  reveal, one at a time, in any order. On by default inside Great Vault
  Alert (the module itself stays off by default)
- A reveal plays the Reveal Sound and flares in the item's quality color. A
  revealed card stays revealed on that character until you claim, across
  /reload; "Cover Revealed Cards Again" covers them again
- **NEW:** Bad Loot Line and Reveal Flavor (both on by default), and Chat
  Recap (off by default), which names your best reward after the last
  reveal

### Dungeon Teleport Reminder

- The LFG Reminder card is renamed Dungeon Teleport Reminder
- **NEW:** Party Teleports, on by default inside the module (the module
  itself stays off by default). When a party member teleports to a dungeon,
  a "Teleport Reminder" popup offers your own teleport there, and your own
  dungeon teleports are shared with the party
- Party teleports work in the open world and in any party dungeon, but not
  in a raid or inside a running key. A popup that arrives in combat waits
  until combat ends, and one dungeon prompts at most once a minute
- "Disable Feature" on a party popup turns off Party Teleports only
- The popup is wider and easier to read, and can no longer be dragged off
  screen. Group Finder prompts recognize every season's dungeons
- With Mythic+ Tweaks' teleport popups also on, you are asked once which
  to keep

### Party Buffs

- New defaults: icon size 36, spacing 1, timer size 14, and one decimal
  under 1 second. Settings you changed keep your values

### Time Spiral

- The display follows the Time Spiral buff itself instead of your movement
  spell's glow. The Warlock Soulburn false alert is gone, and it works again
  for Havoc Demon Hunters with Inertia or Dash of Chaos
- The timer counts the buff's real time left, the icon hides when you use
  the free cast, when the buff ends, or in a vehicle, and a buff already on
  you at a /reload shows
- Glow types are now Pixel, Ants, Proc Loop and Alert; a saved older type
  shows as the closest new one. **NEW:** Lines, Speed, Thickness and the
  other glow controls

### Character Panel

- An item above its track's normal cap, such as a 344 Myth piece, shows its
  track letter, and a crafted piece's "CR" is colored by its crest tier
- Enchant labels are rewritten: Verbose spells out the stats, Short says
  "Avoid", "&" joins two stats and "/" means either one. Earlier expansions'
  enchants show their own name, and Death Knight runeforges keep theirs
- Labels are cut at 32 characters instead of 18, and in Full two labels that
  would meet across the character model shrink together
- The same labels show on the Inspect window

### Addon Skins

- **NEW:** an RCLootCouncil skin, on by default and grayed out when
  RCLootCouncil is not installed. Its windows, tables, buttons, icons, menus,
  popups and timer bar get KitnEssentials' look, and RCLootCouncil gains a
  KitnUI skin
- Mythic Dungeon Tools: the window is skinned again, including its buttons,
  side panel, tooltips, progress bar and dungeon buttons

### Skinning

- With the Character skin off, the equipment flyout keeps Blizzard's look
- The Great Vault's two "Or" plates show their reward icon at the skinned
  size

### Spell History

- Every cast pushes the strip: older icons glide one step over and the
  newest fades in
- **NEW:** Fade Mode (Per Icon or Whole Strip) and Hold in Combat. Whole
  Strip with Hold in Combat is the new default: the strip fades as one after
  your last cast and stays at full strength through a fight

### Chat

- Chat settings: the Combat Log's Message Types sub-checkboxes show again,
  and the Combat Log and chat-window tabs size to their labels
- Chat History is split into Chat History and Saved Chat Types cards; Clear
  History asks before it deletes anything
- Chat History listens only while the chat skin is on

### UI Widgets

- Text widgets that Blizzard draws larger than your Font Size keep
  Blizzard's size, and stay centered. Font Size is now a minimum

### Havoc Tracker

- The Havoc warning lets clicks through, shows no tooltip, and stays dark
  on a friendly target

### Nicknames

- Where you have both a Northern Sky Raid Tools nickname and an older
  KitnEssentials nickname for someone, the Northern Sky one shows

### Raid Notifications

- The settings page is regrouped into General Alerts and Boss Alerts, with
  each alert's description in a tooltip on its switch

### Settings Window

- Buttons and dropdowns sit on a plate darker than the card behind them
- Compact checkboxes respond only over the box and its label text
- On the Movement Buffs and Aura Externals pages, changing the glow type
  moves the cards below the Glow card with it

---

## v4.9.2

### Performance

- KitnEssentials holds about 12% less memory at login, and about 15% less
  once you have opened the usual windows
- **NEW:** The settings pages ship as a second addon folder, KitnEssentials
  Options, loaded the first time you open settings each session. Until then
  they use no memory at all. Manual installs must copy both folders
- Modules now work only where they apply. Dungeon tools sleep outside
  dungeons, combat tools outside combat and group tools while you are solo,
  so an enabled module you are not using costs next to nothing
- The settings window no longer uses more memory the longer you browse it,
  and the Dungeon Timers dungeon page redraws about twice as fast
- Dark Theme skins ten windows the first time you open them instead of at
  login (Chat Settings, Merchant, Trade, Mail, the AddOn List, Help,
  Petition, the expansion landing page, the Clock and the Stopwatch), which
  cuts the frames those windows build at login by about a quarter
- Damage Meter windows build their bars as they are needed: 9 rows each at
  login instead of 40

### Party Buffs

- **NEW:** icons on the party frames show a teammate's cooldown buffs,
  potions and trinkets while they are up. Off by default
- **NEW:** timer text with font settings, and category colors as an inner
  ring (off by default)
- Wider icon size and offset ranges; icons default to 32
- Tracks the Liquid Luster potion, and attaches to the party frames after a
  /reload in a group

### Damage Meter

- **NEW:** Spell History: a strip of the casts you press, fading out, with
  its own mover or attached to a chosen frame or any meter edge. It also
  shows items and toys
- A stored key now keeps the full spell breakdown for its Run Summary and
  totals for its other pulls, so stored keys take less space. Those pulls
  show "Detail not kept for this pull"
- Switching the module off forgets the stored keys
- Reset on Instance Entry no longer resets on a difficulty flicker inside
  the same instance, and forgets the last instance when you leave the group
- Idle meter windows update when a group member's spec icon changes
- Reports are refused with a message while the game locks chat
- Segments settings are tidier: Reset on Logout sits beside Reset on Key
  Start, with one note per setting

### Kick Tracker

- Keeps working when a key blocks addon messages: your own row and the kick
  records still show
- Teammates see your talented kick cooldown and the time left on it, and a
  teammate's timer can no longer run past their kick's cooldown
- Kick records show a star and the target's raid marker, and synced rows
  show the spell that was kicked
- Demonology kicks follow the active demon, a Warrior's two kicks share one
  row, and Mind Freeze is shortened by Coldthirst after a successful
  interrupt
- Bars fill more smoothly

### Focus Macros

- The Focus Marker page is renamed Focus Macros
- **NEW:** Marker from Class: each class gets its own marker, picked from
  one dropdown with icons, with a per-class override. On by default; untick
  it to keep a single marker
- **NEW:** a per-character focus kick macro on its own tab, kept up to date
  when your spec or pet changes
- The macro previews say which /macro tab holds each macro
- The marker announce is skipped while the game locks chat

### Settings Window

- The sidebar is reorganized: new Group Tools, Dungeon Alerts and Kicks and
  Casts pages, and the Utilities page is gone. Class Tools is split into
  class tabs and opens on your class. Great Vault Alert moves to Quality of
  Life and Combat Logger to Automation
- Refreshed colors for buttons, fields, sliders, switches, dropdowns and
  sub-tabs, with hover and pressed looks
- The header menu is replaced by a Toggle Anchors button, tinted while edit
  mode is on
- Escape in a slider's number box cancels what you typed instead of
  applying it, and Enter applies once
- A slider's last step is saved when the page closes
- A settings link used in combat opens that page after combat
- If the KitnEssentials Options folder is missing or from a different
  version, settings says so and retries on the next open; Home and Profiles
  still work. If it is only disabled, opening settings enables it for you
- Labels and tooltips use American spelling throughout; searching the
  sidebar with the British spellings still finds the same pages

### Edit Mode

- **NEW:** the selected mover shows a tooltip with its live position

### CVars

- **NEW:** a UI Scaling tab to scale Blizzard panels; the World Map card
  moves there
- The Optimization group is renamed Gameplay and Interface
- Dragging a UI Scaling slider is smoother, and skin borders stay crisp

### UI Widgets

- **NEW:** bar texture, text centering and icon skin controls
- Widget text keeps KE's font through the game's refreshes, and spell icons
  in widget containers are cropped and bordered

### Chat

- Chat history is saved per character, so one character's history no longer
  loads on all the others
- **NEW:** A Clear Other Characters button removes the saved chat of your
  other characters
- Saved chat of a character you have not played for over 90 days is removed
  at login

### Skinning

- Context menus are skinned by default while Dark Theme is on. If you had
  unticked them, untick them again
- More of the Reputation pane, the Talents & Spellbook collapse arrow, the
  Text to Speech checkboxes and progress bars in tooltips get the house skin

### LFG Reminder

- The popup is restyled as a dungeon row with the dungeon's art, and comes
  back after combat if combat hid it

### Prompts

- KE's own prompts replace several game popups that could cause
  blocked-action errors. Prompts wait until combat ends and show in order

### Dungeon Tools

- Dungeon Casts bars recolor when a cast turns uninterruptible or
  interruptible mid-cast
- Targeted Spells no longer switches itself on for fresh installs and new
  profiles; profiles that already have it on stay on
- Changing a Dungeon Casts setting while a cast sits in the preview no
  longer errors
- Dungeon Trash no longer shows its prompt after being switched off

### Automation

- Auto-Confirm Loot Roll accepts the "will become soulbound" confirm for you
- With Omnium Foil off, KE no longer shows the minimap landing-page button
  where the game hides it
- /kitn friendplates turns friendly player nameplates on and off again
- The /kitn actioncam command is removed

### Move Frames

- The hero talent picker scales with the talent window and no longer errors
  after the talent window is moved

### Addon List

- KitnEssentials and KitnEssentials Options are listed under a Kitn Suite
  category

### Fixes

- Raid Control's ready check, countdown and assistant buttons gray out
  while the game restricts party actions
- Mythic+ Timer splits are skipped while the game locks chat
- Socketing a gem from the character sheet no longer errors
- Fishing's outfit cancel and Stasis Tracker no longer error in combat
- Group Finder Panel changes Blizzard's filter only while Party Fit is on
- Combat Potion Ready shows at once after a reload mid-fight
- Disintegrate Ticks and No Movement Alert ignore other players' spec
  changes
- The Totem Tracker destroy-totem macro does nothing while the module is off
- A World Markers key capture left waiting is canceled when its page
  changes

### Profiler

- Saved snapshots are capped at 20
- **NEW:** /kes profiler census counts frames on demand. It freezes the
  game for a few seconds and refuses to start in combat

---

## v4.8.0

### Profile Manager

- **NEW:** the page is rebuilt as three tabs. Profile holds the status line,
  the active profile, create, copy, rename and global mode; Sharing holds
  export and import; Reset holds delete and reset to defaults, in red
- **NEW:** deleting or resetting a profile asks you to type its name first
- **Changed:** profile strings are now written with the game's own encoder
  and start with `!KE2!`. Strings exported before this version no longer
  import; the import dialog says so and asks for a fresh export
- Nickname strings use the same encoder
- Importing a string switches to the new profile straight away; a string
  from an older version opens an Import Failed dialog with a Try Again
  button
- The import dialog fills the profile name from the pasted string unless you
  typed one, and the status line colors the active profile, global mode and
  the profile count
- Switching, renaming or importing a profile rebuilds the settings page once
- The sidebar search finds the page by rename, delete, global and sharing
- Settings left behind by modules removed in earlier versions are cleared
  from every saved profile on the next login, so exported profiles carry
  only live settings. Nothing you use changes; a profile created or reset
  from now on opens Raid Notifications at its own defaults
- Two bundled libraries the old strings needed are gone

### Ready Check Consumables

- **NEW:** a timer bar under the ready check popup counts the check down; on
  by default, with a toggle on the settings page
- **NEW:** Warn when a buff runs low: a food, flask, rune or weapon enchant
  with less time left than your threshold turns its timer red and glows. On
  by default; the threshold slider is on the settings page
- **NEW:** Shaman weapon imbues and shields, and Paladin Lightsmith rites,
  are checked alongside the other consumables. On by default. A Shaman's
  weapon slots show the imbue that belongs on that hand; the click still
  casts the shield that applies them
- Icons show the actual item or spell you have, and hovering an icon shows
  its tooltip (togglable)
- The Warlock Soulstone slot tells three states apart: someone is confirmed
  protected, the stone is on cooldown so someone probably is, and nobody is
  (click to cast). In a raid, a stone you put on yourself no longer aims the
  next click back at you instead of the healer
- A Warlock carrying both Healthstones sees the Demonic one's tooltip
- Clicking the flask or weapon enchant icon uses the item the icon shows,
  with ties between equal flasks settled the same way every time. Main hand
  and off hand remember their last enchant separately, and a remembered item
  you no longer carry falls back to a compatible one you do
- The flask stat each specialization prefers is updated across every class,
  so the flask a click offers when you carry several matches current stat
  priorities
- Counts and icons refresh when your bags, cooldowns, group or
  specialization change while a check is open, and a burst of changes
  repaints the row once instead of once per change. Categories you have
  hidden do no work at all
- Weapon enchant detection reads the current game data directly, so oils and
  imbues show correctly again, and characters carrying more than forty buffs
  no longer have their food, flask or rune missed
- When you start the check yourself the row sits above the ready check popup
  and takes clicks
- The row and the popup close together the moment the countdown reaches
  zero. A player who never answered no longer gets the "you were away" chat
  line
- The first click of a session works even before the game has loaded the
  item's data
- Icons no longer stay dead after combat ends in the middle of a ready
  check; the row hides and rebuilds cleanly on every path, and the preview
  box in the settings panel is its own frame, separate from the live row
- The settings page is regrouped: sizing, then the low-buff warning and the
  flask and rune filters, then the popup behavior, with shorter labels. The
  Warlock requirement moved from a note to the Healthstone toggle's tooltip,
  and the three text colors sit in one row with a note that no longer cuts
  off

### Conflicts

- **NEW:** Northern Sky Raid Tools' own consumables bar can be switched off
  from KitnEssentials so only one bar shows at a ready check. While both
  bars are on you are asked which to keep; nothing changes until you answer

### Damage Meter

- **NEW:** Reset on Instance Entry, off by default, in Auto or Ask mode. It
  reads the dungeon's real difficulty, waits for another open prompt instead
  of replacing it, and starting a keystone never counts as a new entry
- **NEW:** Reset on Logout, off by default, applied at your next login
- Death times in combat show as minutes and seconds
- An ally's breakdown opens in combat when their spec is the only one of its
  kind in their class; otherwise, or on a pinned window, it is refused
  rather than shown wrong
- The breakdown tooltip header names the meter type, and the in-combat
  breakdown closes up its empty percent column
- The Deaths window updates when a feign-death tag changes
- The group-fight hold ends 5 seconds after you are alive and idle outside
  an encounter
- Windows whose meter type saw no update are no longer repainted, and the
  shared combat tracker runs only while a module uses it

### Combat Timer

- Follows your own combat and always stops when you leave it
- Keeps its boss hold after a /reload or a loading screen mid-encounter

### Mythic+ Timer

- **NEW:** Hover Log Style on the Deaths card: Each Death (with time), the
  existing list, or Deaths per Player, one row per player with a count
- The death list you get by hovering the deaths count draws in the game
  tooltip, so it takes your tooltip skin and font; names and times render at
  full strength
- The deaths list opens beside its headline, up and to the left, instead of
  under the mouse, and swaps to the right when the HUD sits at the left
  screen edge
- The deaths list keeps two players with the same name on different realms
  apart instead of counting them as one
- The forces tooltip's Count row uses the addon's cat head

### Sounds

- **NEW:** a "Time Spiral" voice callout, in every sound dropdown
- Most voice callouts are re-recorded in one voice, so a pull's callouts
  sound alike and start at the same moment
- "Dispell" is now "Dispel". If you picked it by hand in a sound dropdown,
  pick "Dispel" again

### Time Spiral

- **NEW:** Buff Sound plays once when you receive the Time Spiral buff. On
  by default, playing the "Time Spiral" callout
- No longer errors on a spell ID the game hides

### Tooltips

- **NEW:** cursor offset sliders
- The settings page is regrouped
- An NPC whose name the game hides gets its reaction color, and a player
  with no class color keeps the default name color

### Disintegrate Ticks

- **NEW:** Highlight Last Tick, with its own color
- No longer errors on values the game hides

### Enemy Counter

- **NEW:** switch it off per specialization

### Loot Roll

- With Loot Roll in Replace mode the bonus roll coin prompt sits above the
  highest shown roll bar, keeping its spacing above the tallest roll bar
  content at any size, so a roll and the prompt never overlap
- The prompt moves when a bar shows or hides, including a prompt that is
  already up, and follows the bars when you move them in edit mode

### Raid Notifications

- The LOOT BOSS alert shows the addon's cat head on either side, drawn bare
  on the screen instead of inside a black framed square, cropped to its art
  so it fills its space and draws larger

### Minimap

- The minimap button uses the same cat head; seven unused image files are
  gone from the download

### Chat

- Boss and monster lines the game hides from addons show in chat instead of
  being dropped; a boss emote in another language keeps its text, and a boss
  line with a stray percent sign no longer errors
- Chat Copy stays readable when a line holds control characters or broken
  text

### Inspect Panel

- An enchant name or item track label that is not ready on the first read is
  retried, so it fills in instead of staying blank; retries and the
  missing-enchant marker behave correctly with enchant names off and after a
  settings change
- Inspecting does less work: slots that never show gems are skipped, and
  bursts of inspect events are handled in one pass

### Pet Status Text

- Demonology expects the Felhunter in a running key, accepts either pet in a
  Mythic dungeon before the key starts, and no longer shows WRONG PET in the
  open world

### Great Vault Alert

- Only listens for the vault opening while you are in a rested area, which
  is where the vault is; elsewhere it watches nothing

### Hunter's Mark Tracking

- Any hunter's mark on the boss counts, not only your own

### LFG Reminder

- The popup shows the role you were accepted as

### Optimize

- The Stacking Nameplates row no longer reports a false difference, and the
  nameplate overlap values show as plain numbers

### Skinning

- The one-time "text outlines are missing" notice names the addon that is
  blocking outlines at the moment it prints, not the one found a few seconds
  earlier
- The skinned BugSack tabs sit below the window in BugSack's own order,
  their border meeting the window

### Taint Report

- The report finds BugGrabber when it is installed as !BugGrabber

### Settings

- Every module page opens with a short plain-English description under its
  switch, with the addon and slash command names it depends on picked out in
  gold. The old dash-bullet notes in that spot are gone; notes beside
  individual settings are unchanged
- Every module switch in a card header prints its On/Off line in chat, using
  the card's own title; ten modules that used to flip silently now say so,
  and six are renamed: Healer Mana Tracker, Dungeon Trash Tracker, Reroll
  Key Reminder, Blizzard Texts, Chat and Chat Links
- Every button in the settings window and its dialogs sits on a darker
  plate, so it stands out from the card behind it
- Missing Forms, Vehicle Exit Button, No Movement Alert and Player Buffs
  redraw their page once per switch click; picking a class on a
  per-specialization card or in No Movement Alert redraws only that card;
  the No Movement Alert page no longer rebuilds on every spell tick
- Dungeon Trash Tracker shows its description only while it is on, like
  every other module
- Position settings sit directly above Font on the Player Buffs, Player
  Debuffs and Tooltips pages
- The Automation sub-cards each describe themselves under their own switch,
  in white text like the rest of the settings
- Sliders keep the last value of a fast drag, and a value typed into a
  slider's box is saved straight away
- Pressing Enter in the first box of a two-field dialog accepts both fields

### Fixes and Performance

- Disintegrate Ticks, Stasis Tracker, Kick Tracker and the Damage Meter's
  feign-death check receive only your own casts, so they do less work in
  groups
- Great Vault Alert, Kick Tracker, World Marker Cycler and the deaths
  tooltip no longer error when the game hides a value from addons, and Great
  Vault Alert and Stasis Tracker no longer error on a cast unit the game
  hides
- World Marker Cycler catches up on markers placed during chat lockdown once
  it lifts

---

## v4.7.0

### Bonus Roll

- **NEW module, on by default:** a confirmation before a bonus roll coin is
  spent. Clicking the dice opens a dialog naming your current loot spec with
  Spend and Pass, and the game's own prompt keeps running behind it. The older
  Confirm Bonus Roll tick under Automation is gone; the confirmation is live for
  everyone rather than only Automation users
- **NEW:** Automatically Pass In, all boxes off by default, passes the roll for
  you in the content you choose - open world, delves and scenarios, and each
  dungeon or raid difficulty
- Every decision it makes is printed in chat, and a Preview the Prompt button
  shows the dialog without spending anything

### Priest: PI Assist

- **NEW module, off by default, Priest only:** puts a pulsing border on the raid
  frame of the player your Power Infusion macro targets while they have a burst
  cooldown up, so you can see the moment to press it. It follows the macro's
  target, watches 37 burst cooldowns you can switch on or off individually, and
  can play a sound
- Options for healers only, a grace period, and holding the glow back until your
  own Power Infusion is off cooldown

### Keystone Helper

- **Changed, and it resets a setting:** the two keystone reminders now share one
  look and one position instead of carrying a font, size, color and mover each.
  If you had styled them separately, both now use the shared settings and the
  second mover is gone. Edit Mode shows one element, `Keystone Helper: Reminders`
- The reminder's key line uses the short dungeon names players actually say,
  taken from BigWigs when it is loaded, and the Group Finder dungeon toggles use
  the same words. Several read differently as a result
- The reminder icon no longer lands on a half pixel at odd sizes

### Dungeon Casts

- **Changed, on for everyone using the module:** a kickable cast now reads your
  own interrupt. The bar is tinted while your kick is ready, dims to 45% while
  the caster is out of your range, carries a white mark where your kick comes
  back, and a cast aimed at you carries a pulsing gold border - never on a tank
  spec. Each of the four has its own tick and color, plus an optional shade of
  the window you will get your kick back in
- **NEW:** a Pulse Border glow style on the target glow, with its own thickness
  and an optional pulse

### Mythic+ Timer

- **NEW:** Pull estimate, on by default: a gray segment after the credited
  forces and a (+count - percent) label for the enemies you have pulled but not
  yet killed; the segment shrinks as kills land. Toggle it under Features >
  Forces, and its color has its own swatch under Display > Forces Colors
- The death list is easier to read: a darker backdrop and more space between rows
- Switching to a profile that turns the timer on repaints its bars, background,
  fonts and position right away
- The Forces card's three toggles share one row, with the color swatches
  separated from the banded color controls

### Chat

- **NEW:** a whisper sound now ships with the addon and comes preselected for
  both whispers and Battle.net whispers. Playing a sound on whisper is still off
  by default - if you had it on without ever choosing a sound, you will start
  hearing this one, so pick another or turn the option off under Chat > Whisper
  Sounds
- Currency you gain shows its icon in chat, the way a currency you link yourself
  already did - Great Vault rewards and dungeon crests included
- Community channel lines no longer go missing in a dungeon, raid or rated match:
  when the game refuses to resolve a channel's name there, the line prints
  without its tag instead of being dropped
- Community channel notices print in a key again instead of erroring, and the
  edit box no longer creeps its text right each time you switch to a community
  channel and back
- The General tab flashes for a whisper again while another tab is in front,
  even when the game hides who sent it
- Guild and Community chat: the message box is usable again

### Secondary Stats Display

- **NEW:** the tracker can be turned off for individual specializations. A spec
  you untick really stops the module rather than just hiding it, under Quality of
  Life > Secondary Stats Display

### Move Frames

- **NEW:** Hold To Move, a modifier you must hold to drag a window. Default None,
  so dragging works as before until you choose one
- **NEW:** Remember Positions, off by default, keeps each window where you last
  dragged it. The two loot roll windows stay draggable but are never remembered
- Windows the game protects can be dragged again - the Group Finder once its
  result list is up, and the Quick Keybind panel - and its handles open without
  error in combat

### Cursor

- **NEW:** Black Border, off by default, draws a black edge on the outer and
  inner side of the cursor ring, with its own thickness slider. It follows
  whichever ring style you use and applies to the GCD ring and cast circle too

### Skinning

- **NEW:** Top-Center Widgets under UI Widgets: move the top-of-screen objective
  display (the keystone objective line, delve and event bars) with the Edit Mode
  mover, scale it, set its layer, or hide it. Off by default; turning it off
  returns the display to where the game had it
- Selected tabs, rows and buttons across every skinned window share one highlight
  strength, and scrollbar thumbs, tab fills, ticked checkboxes and slider fills
  all take a new theme color as soon as the preset is swapped
- Guild message of the day and guild information follow the Skin Font face, size
  and outline as you change them, without reopening the panel
- Addon option trees (BigWigs, Details, WeakAuras) keep their own row coloring,
  and option tabs squeezed onto a second row no longer overlap
- Quest rewards keep their quality-colored border when a quest is shown twice,
  the chosen reward is outlined cleanly, follower rewards are skinned, and the
  already-known marker sits inside the reward button
- Right-click menus opened after a taller one no longer draw an oversized
  backdrop; scrolling menus keep their panel sized to the visible rows
- Cooldown Manager: the Group Buffs tab, its filter panel and its alert dialog
  are skinned
- Buff and debuff tooltips are themed like every other tooltip, the Dungeon
  Finder queue popup is bordered, and World Map quest rewards get a backdrop
- Mount Journal, Pet Journal, Encounter Journal suggestions and mail attachment
  icons no longer go blank when their rows are first drawn
- Button labels keep their size when hovered or disabled instead of jumping
- Hovering a world-quest, delve or Prey map pin no longer throws an error, and
  UI widget text sits where the game places it instead of being stretched
- Item Upgrade slot art stays inside its border when the slot is emptied
- BigWigs queue timer follows the ready-check box that is actually shown
- BetterFriendlist: the invite button keeps its hover, raid names render without
  smooth scaling, and tab rows no longer flicker when clicked

### Blizzard Fonts

- **NEW:** when another addon owns Blizzard's stock fonts, KitnEssentials says so
  once at login instead of quietly standing down. Raid warnings and macro names
  are where you notice it, and the message names the setting to change. Nothing
  is printed if the stand-down costs you nothing
- The Blizzard Fonts row grays out while such an addon is installed, and says
  which one
- The font sweeps follow the face picked on the Blizzard Frames page, and the
  picker reaches stock text without a reload
- Zone text returns as soon as Blizzard Messages is switched off, and raid
  warning text stays sharp through its grow-and-shrink animation

### Character Panel

- **Changed:** on both the character and inspect sheets the item level sits on
  the top edge of each icon with the enchant on the bottom, the two having
  swapped places, and gems sit beside the item level. The weapons put their text
  on their outward side with the upgrade track inline
- **Changed:** an enchant whose tooltip prints its effect rather than a name now
  reads as its stat words without the numbers, so a spellthread reads
  "Int & Stam" instead of "41 Int & 115 Stam"
- **NEW:** Show Enchant Rank, off by default, appends a crafted enchant's tier
- Crafted items read `CR` rather than `C`, so they no longer look like the
  Champion track, and the upgrade-track letter on a maxed item sits inside its
  icon corner
- A weapon enchant that procs a secondary stat reads `Proc Sec`

### Automation

- **Changed:** five automations now act inside dungeons, raids, keys and rated
  matches, where the game's addon restrictions used to stop them - selling grays
  and repairing at a vendor, quick signup and auto queue confirm, the persistent
  signup note, and accepting and turning in quests. The legacy greeting hand-in
  keeps its refusal, and Skip Cinematics is narrowed to cinematics the game says
  can be canceled. Its movie half was removed because the call it used no longer
  exists
- Role checks are answered again inside dungeons, raids and rated matches, using
  the roles you have ticked in the Dungeon Finder
- Auto Repair reports the full cost when you close the merchant window before the
  repair finishes settling

### Focus Castbar

- **Changed:** only an interrupted cast holds the bar. A cast that finishes or is
  canceled hides it at once, and the Cast Success color is gone with it
- Setting focus on someone already mid-cast no longer plays the cast sound, and a
  cast that stops and immediately continues re-syncs the bar instead of ending it

### Totem Tracker

- **NEW:** the totem bar can be moved and anchored from EllesmereUI's unlock
  mode, the way the chat panel and damage meter already could. Nothing changes if
  you do not use EllesmereUI

### Aura Displays

- Auras lasting longer than a day now show days: a buff that read `30h` reads
  `1d`. Every aura display, not just buffs

### Settings

- **NEW:** Expand All Sidebar Sections on the Home Page, off by default. With it
  on, every sidebar section is open each time the window opens instead of only
  Core

### Combat Logger

- **NEW:** a Mythic Flex tick for the flexible Mythic raid difficulty the Lairs
  use, on by default like Mythic, so a Lair starts the combat log
- A raid the game files under a party difficulty is decided by its difficulty
  rather than its instance type, so it logs under the raid ticks

### CVars

- **NEW:** a Floating Combat Text size slider, under the four Floating Combat
  Text toggles. It shows the client's current value and writes nothing until you
  move it

### Alert Frames

- The bonus roll prompt no longer bounces between two positions
- **Changed:** with Loot Roll in Replace mode the prompt sits where a roll bar
  would, and ordinary roll windows no longer ride the alert stack when Loot Roll
  is off

### Movement Alert

- Charge spells like Shimmer read their cooldown directly instead of a charge
  count the game hides in dungeons and raids, so the alert no longer shows a
  phantom countdown with a charge still banked, or stays silent after the last
  one is spent
- Spirit Walk is recognized from the spell you actually cast, so it can no longer
  produce two rows at once

### No Movement Alert

- The class dropdown opens on your own class every time instead of remembering
  the last one you looked at

### Dungeon Timers

- Turning the module off clears any running timer bars, and a bar that was about
  to appear from a boss message no longer shows up afterward

### Player Crosshair

- The Augmentation Evoker range check uses Azure Strike. Living Flame reaches
  further on Augmentation than the rest of the kit, so the crosshair read as in
  range for targets your other abilities could not actually reach

### Raid Control

- Converting a party to a raid during a fight fills in the raid-only rows the
  moment you leave combat

### LFG Quick Create

- A tile the game refuses to list now says so in chat instead of looking like a
  dead click

### LFG Reminder

- Switching to a profile that turns the reminder on applies that profile's scale,
  position and Disable-Feature text right away

### Vehicle Exit

- The leave-vehicle button stays where you put it after a flight path or an Edit
  Mode save

### Performance

- Group Sort, the tooltip skin, the Group Finder skin, Focus Castbar and Movement
  Alert no longer do background work while their feature is off or idle
- A party member changing specialization no longer rebuilds your own interrupt
  cache, and Loot Roll writes its mover position once rather than twice

### Fixes

- The Power Infusion assist border follows the raid frame that is actually on
  screen when another addon swaps its party and raid headers
- Glow controls stay grayed after leaving and returning to a page with the glow
  switched off, on Dungeon Casts, External Tracker and Movement Buffs
- On the Dungeon Casts page each Your Interrupt color or slider grays with its
  own tick, and on the Bonus Roll page the auto-pass rows no longer clip their
  labels. The Bonus Roll module switch moved to the card header, like every other
  module
- Tooltips closing after showing a widget set no longer taint the interface, and
  the Group Finder applicant viewer's art recrops without tainting the listing

### Developer

- `/kes trace [Frame] [secs]` reports which addon file moves or resizes a frame,
  for chasing a window that will not stay where it is put

---

## v4.6.0

### CVars
- **NEW:** A Dev tab holding the addon-restriction console variables, for
  testing how the interface behaves in a restricted state. The page is now
  split into General and Dev, and the Dev tab only appears if your client
  offers those variables
- The Auto Loot: Rate slider has been removed. Fast Loot replaces it and skips
  the delay entirely

### Tooltips
- **NEW:** Show Icon IDs adds the icon file number beneath the existing spell
  and item ID lines. Off by default, and it follows the Show Spell/Item IDs
  setting rather than drawing on its own

### Automation
- **NEW:** Fast Loot takes loot the instant it is available, skipping the
  game's brief fade. It leaves fishing alone and only acts when auto loot is
  already in effect
- **NEW:** Delete Confirmation now offers two styles: a button you click to
  confirm, or having the word typed in for you
- **NEW:** Quick Signup. Double-click a group listing to sign up without
  pressing the button, and hold your chosen key to keep the dialog open
- **NEW:** Your signup note now survives moving between listings instead of
  clearing each time
- Settings that only make sense together are now paired on one row, and the
  dependent control is hidden while the setting above it is off. Auto Loot with
  Fast Loot, Auto Repair with Use Guild Funds, Delete Confirmation with its
  style, and Housing Auto-Roll with its roll type
- Repair messages now read as plain sentences instead of bracketed asides, and
  a Repair Cost Style setting chooses how much of the bill is spelled out. They
  no longer run off the edge of a narrow chat window
- Hide Talking Head now also stops the voice-over instead of only hiding the
  frame

### Healer Mana
- Settings are now split into Party and Raid tabs. The Configure For dropdown
  is gone
- **NEW:** Raid can use its own font face, and can leave your own row out when
  your specialization heals

### Class Tools
- **NEW:** Disintegrate tick marks can now hide EllesmereUI's own cast bar tick
  markers while they are drawing, and put them back when you change
  specialization or switch the feature off

### Chat
- Pressing Up to recall a line that contains an item, spell or keystone link
  no longer causes a blocked-action error while you are in combat or in a
  restricted instance. The line is skipped with a one-time notice, and Alt+Up
  still recalls it; plain lines recall as before
- Protected commands such as /ping and /cast no longer enter the Up/Down
  recall history

---

## v4.5.0

### Secondary Stats Display
- **NEW:** A movable readout for Crit, Haste, Mastery and Versatility, with
  optional Leech, Avoidance and Speed. Each stat can show a percentage, a
  rating, or both, with decimal places, separator and label styles, and full
  Edit Mode placement
- Rows can read label first (Crit: 800) or value first (800: Crit), and the
  block lines up on the matching edge

### Movement Buffs
- **NEW:** A display for movement speed buffs on yourself, anchored beside the
  player frame, under Aura Tracking. It ships switched off
- The list holds 85 spells with 60 enabled to start. The rest, including
  Stealth, Greater Invisibility, Hover and Time Spiral, are listed but off so
  you can enable only what you want
- Buffs you cast on yourself and buffs other players give you share the display
- Add your own spell IDs or switch off any shipped one. Kitn Defaults restores
  the shipped list without deleting rows you added

### Class Tools
- **NEW:** The class-gated modules now share one Class Tools page under Combat:
  Disintegrate ticks, Havoc Tracker, Hunter's Mark, Missing Forms and the
  Stasis tracker
- Ebon Might Tracker, Ebon Might Extension Helper, Prescience Tracker and
  Burning Rush have been removed, along with their settings pages
- Patch 12.1 hides aura identity while you are in combat, so the tracking these
  modules were built on is no longer possible. They were removed rather than
  left to fail quietly

### Damage Meter
- **NEW:** Click any group member's bar during combat to open their spell
  breakdown live. Two players of the same class and spec cannot be told apart
  mid-fight, so those open once combat ends. Percentages are hidden in a live
  ally breakdown and return when the fight ends
- **NEW:** Northern Sky Raid Tools nicknames now appear on meter bars and in the
  dungeon death message. A nickname you have saved yourself still wins. The
  meter's own nickname toggle is gone; NSRT's Enable Nicknames is the only
  switch now
- The meter's clock and the Combat Timer now read one shared combat clock, so
  they no longer drift apart on the same fight
- In the open world the meter waits until you enter combat yourself before it
  starts. Dungeons are unchanged
- Redrew all twelve meter icons so they hold their shape at the size they are
  drawn. The old ones blurred into gray smudges. The four buttons at the top
  right are a quarter larger and now match each other, and the report button is
  a new picture that no longer looks dimmer than its neighbors
- The meter loads on a fresh install again. It asked for a piece of shared code
  the addon never included, so it only ever worked when another addon you
  happened to have supplied it first

### Combat Timer
- The timer no longer keeps counting after a wipe. It stops when the group
  leaves combat, and zoning out mid-fight clears it
- Across a chain pull it now measures the whole engagement instead of
  restarting when the boss engages. The meter's clock still restarts at the
  boss, in step with the bars below it, so the two differ on purpose there

### Healer Mana
- Northern Sky Raid Tools nicknames now appear on healer bars

### Aura Tracking
- All five aura displays can count the last few seconds with one decimal. Look
  for Show Decimals Below (sec) in Font Settings, or in the Appearance card on
  the Player Buffs and Player Debuffs pages. Set it to 0 to switch decimals off
- The Debuff Tracker, External Cooldowns and Movement Buffs start at 1 second;
  Player Buffs and Player Debuffs start off. Weapon enchant timers follow the
  same setting
- The settings preview now counts down the way the real display does. It used
  to round up, so it read a second ahead
- Fixed your buffs and debuffs disappearing when you opened an aura settings
  page inside a Mythic+ key, a raid boss fight or combat. They stayed gone
  until you reloaded, and now return as soon as you close the page

### Aura Externals
- You now choose which buffs the display shows. Thirty-eight spells ship
  enabled, covering externals, raid-wide cooldowns and support buffs, and you
  can add any spell you like
- Two buttons refill the list: one restores everything shipped, the other
  enables only the spells the game itself flags as external defensives
- Each entry shows its spell icon, and the list reads alphabetically
- A new option hides buffs you cast on yourself, leaving only what other
  players put on you. Note this hides your own raid cooldowns too
- The sound now plays for anything on your list, including spells you added. It
  previously played for a fixed seven and ignored everything else
- Timers count down the way the Cooldown Manager does, rather than reading a
  second higher
- Shipped settings retuned: three icons per row across two rows, a slower and
  chunkier pixel glow, and the application sound on by default
- The spell list and application sound are now the same controls the Movement
  Buffs page uses, so both pages behave identically
- The Label box is now Custom Name, and shipped rows no longer come with one
  filled in. The list shows the game's own name for each spell, so it stays
  correct in your language and after a spell is renamed

### Glow Settings
- Pixel Glow is back. It was quietly replaced by the Ants style and now draws
  its marching dashed border again, including inside dungeons where the old
  version froze
- The Ants glow no longer draws from the wrong part of its artwork, the Alert
  glow animates instead of crawling, and tinted glows look lit rather than flat
- Switching a glow off now stops its animations instead of only hiding them

### Frame Anchoring
- Fixed anything set to anchor to Player Frame attaching to Blizzard's player
  frame instead of your unit frame addon's. It happened on every login and
  usually corrected itself a moment later, so most of the time you never saw it
- Inside a Mythic+ key, a raid boss fight or combat the correction was blocked
  and the wrong position stuck for the rest of the run. External Cooldowns, the
  Debuff Tracker and Movement Buffs were where you noticed it
- The fix checks again during login, covers every display with the Player Frame
  anchor, and stops running once the login is over

### Enemy Casts
- **NEW:** An interrupted cast now names who kicked it, in their class color,
  and holds the bar for a moment so you can read it
- With Combat Only on, pulling a mob that is already casting shows its bar
  straight away instead of waiting for its next cast
- An interrupted cast no longer keeps the old target name beside the
  "Interrupted by" text
- Target names no longer disappear from live cast bars when you change a
  display setting, and turning Show Cast Target off and back on brings them
  straight back. They used to stay hidden until each mob's next cast

### Combat Texts
- Interrupt notices now match your own, pet and supported projectile interrupts
  to the hostile cast they stopped, rather than accepting any nearby
  interrupted cast. This ends the friendly-spell misattributions caused by a
  missed kick, while keeping Warlock pet interrupts, Avenger's Shield and Solar
  Beam
- The notice shows Interrupted, the stopped spell's icon in standard styling,
  and a muted blue spell name on one aligned line

### Combat Cross
- The visibility setting is now a dropdown with six choices, matching the
  Cursor module: Always Visible, In Combat, Out of Combat, In Instance
  (Dungeon/Raid), Solo and Hidden
- **NEW:** In Instance shows the cross in any dungeon or raid, in and out of
  combat
- The old In Party and In Raid choices are gone. If you used either, your
  setting becomes In Instance automatically

### Character Sheet
- **NEW:** Your Mythic+ rating now appears where the race line used to be,
  colored by rating. Nothing shows if you are unrated this season
- **NEW:** The alt-click comparison flyout tints each item's border to its
  rarity, the same as the equipped slots. Turning Item Rarity Borders off turns
  these off too
- Your name and level sit centered over your character rather than over the
  window

### Chat
- Battle.net whispers in your replayed chat history now show the right sender.
  They could show a different friend's name after a relog, because the stored
  name tag is only valid for the session that stored it
- Redrew the copy icon so it reads as two sheets of paper. At the size it is
  drawn the old one blurred into a single shape

### Group Finder
- Fixed the bug that filled your screen with errors after browsing groups. The
  panel used to filter Blizzard's result list itself, which broke the list for
  the rest of the session; it now hands your choices to Blizzard's own filter
- The panel is now the Mythic+ filter pane and nothing else. It appears when
  you search for Mythic+ groups and hides the rest of the time
- The Quick Access buttons are gone. Every one had become a trip to the Premade
  Groups page, and any that did more reintroduced the errors above
- Raider.IO's profile now sits one pixel from whichever panel is on the right
  and stays there. The gap used to grow a pixel every time a profile drew
- Turning the module off hands Blizzard's filter back the way it found it, and
  so does a filter addon loading while you play
- Double-clicking a category tile starts a group again straight after the
  Group Finder opens, instead of only once the season data had loaded

### Role Icons
- One setting now picks which role icons the Group Finder and group chat both
  draw, replacing a hidden option only half the addon read
- Nine icon styles, including six new bundled sets. The style list shows each
  set's actual icons instead of naming them
- Role icons in party and raid chat now appear for everyone in the group. They
  previously appeared for you alone
- The icons no longer flash the stock artwork before ours while you browse
  groups outside a dungeon

### No Movement Alert
- Abilities with a single charge, such as Shimmer, are tracked as charge
  abilities instead of plain cooldowns
- Only the talent you actually have shows for a paired choice. Blink and
  Shimmer, Dash and Tiger Dash, and Roll and Chi Torpedo no longer appear
  together, and the untalented half is no longer the one that shows
- Cooldowns count down for their full length. Some, such as Flying Serpent
  Kick, appeared for about a second and then vanished

### Targeted Spells
- Enemies that begin casting at you before they are in combat no longer create
  an entry. Casts from enemies already fighting are unaffected
- Casts from enemies on nameplates beyond the first forty are now tracked
- Significantly cheaper to run: it watches only the nameplates around you
  instead of every casting unit in the world, shares one timer across pending
  casts, reuses the important-cast glow, and caps its animation at 60 frames a
  second

### Disintegrate Ticks
- Normal and chained tick placement now follows the current channel timing,
  including four- and five-tick talent setups
- Ticks draw on every visible supported Blizzard, Midnight Simple Unit Frames,
  EllesmereUI, AzortharionUI and EQOL cast bar. The obsolete UUF, BCDM, Ayije
  and NephUI integrations are removed; warning text, appearance and tick-width
  settings are unchanged

### World Markers
- Clearing markers during combat no longer leaves the cycle stranded partway
  through the list. The next marker you place starts from the top again

### Focus Marker
- The macro is now named !FocusMarker, so it sorts to the top of your macro
  list
- If you already had one named FocusMarker, delete it and drag the new one to
  your bar. The addon will not adopt the old one

### Automation
- **NEW:** After an auto repair the message names the payer: guild funds, your
  own gold, or a split with the guild's share shown. A repair you clicked
  yourself, or one another addon made, still reports the cost without naming a
  payer
- A guild rank with unlimited withdrawal can now use guild funds. Those ranks
  previously always paid their own gold, whatever the setting said
- Closing the merchant window immediately after a repair no longer loses the
  message. The report waits a moment for the bill to settle
- With junk in your bags and a guild-funded repair, the junk may sell a
  fraction of a second later than before

### Vantus Rune
- The Guild Bank button follows the active Baganator skin and falls back to
  Blizzard's Guild Bank, so changing skins no longer makes it disappear
- Added the current rune icon with KitnEssentials styling. The button border
  and label update immediately when the theme accent changes

### LFG Reminder
- The dungeon teleport shortcuts point at the current season's dungeons
- The teleport tooltip now sits beside the button at any interface scale

### Skinning
- The BigWigs queue timer bar follows the ready check box that is actually
  shown, instead of drifting off the popup
- Multi-row tab strips in addon options no longer overlap
- Character frame tabs keep the standard tab text size

### Addon Theme
- The Addon Theme page has left the sidebar. It opens as a Customize Theme
  popup from the title bar, with the eight presets as a chip strip
- **NEW:** Also Tint Skinned Frames. On by default, so nothing changes unless
  you want it to. Turn it off to hold skinned Blizzard frames at a fixed
  neutral color while the settings window still follows your accent. Takes
  effect on the next reload

### Settings Window
- Sidebar sections are now in alphabetical order. Class Utilities is gone as a
  section: Totem Tracker moved to Aura Tracking and Priest: PI Macro to QoL
  Utilities. Combat Potion, Healer Mana, No Movement Alert, Pet Status and
  Player Absorbs share one Status Texts page
- Redrew the home, menu and minimize icons in the title bar, the collapse arrow
  used across the window, and the tick and cross on every checkbox. Each is now
  drawn for the smallest size it appears at
- The three title bar icons are larger and match the close button beside them
  instead of sitting under it
- The collapse arrow is a different shape, turned sideways for slider steppers,
  dropdowns and sidebar sections. The old one became a thin spike whenever it
  turned
- The checkbox tick and cross are close to the same size. The old tick was
  nearly twice the cross
- The highlight on the selected page follows the theme accent and is easier to
  see
- The version number no longer repeats the addon name

### Profiler
- **NEW:** The settings window shows a live CPU readout at the bottom of the
  sidebar, updating every few seconds, telling you what share of your current
  frame KitnEssentials is using. Hover it for an explanation
- **NEW:** Detailed CPU profiling makes the game slower and is easy to leave
  on. If it is still on after a reload you get a chat warning and a popup
  offering to switch it off and reload for you. The popup waits until you are
  out of combat, and the sidebar shows a Detailed profiler: ON line meanwhile
- `/kes profiler cpu` separates direct frame CPU from overlapping frame-tree
  totals, reports normalized reset-window rates, and explains its own
  attribution limits
- Snapshot comparisons refuse CPU and frame deltas after a profiler reset
  instead of presenting incomparable numbers

---

## v4.4.8

### Advanced Debuffs
- Debuffs cast by you or your pet are now always excluded. The old PLAYER filter
  toggle is gone; the remaining filters are optional extra exclusions
- Stagger and two additional Deserter variants no longer appear in the display

### Character Panel
- Main-hand and off-hand upgrade ranks now use their own centered line above
  each centered item level in both the Character and Inspect panels, preventing
  the weapon labels from overlapping
- Inspecting a player whose specialization is hidden no longer throws an
  error; the average item level waits until it can be read safely

### Housing Dashboard
- Fixed the dashboard sometimes opening blank even though the character owns a
  house. It now refreshes the house list once when Blizzard's panel gets stuck

### Tooltips
- Show IDs in Always mode now also works on Blizzard player-aura tooltips,
  including combat-restricted buffs
- Spell and Item ID labels are brighter red, and pet ability tooltips now show
  Spell IDs when one is available

### Vantus Rune
- Updated the Guild Bank helper to withdraw the highest-quality current-tier
  Vantus Rune

---

## v4.4.2

### Auction House Filter
- The Current Expansion filter applies automatically again on patch 12.1.
  The filter moved behind the Auction House button, so the old direct
  setting no longer changed it

### Alerts and Loot Toasts
- Bonus Roll prompts now appear at the configured alert position immediately.
  They previously opened at the bottom of the screen and moved only after an
  item alert appeared

### Player Buffs
- Long-duration buffs now show whole hours once they reach one hour, so a
  23-hour buff reads 23h instead of 1406m

---

## v4.4.0

### Settings Window
- The settings window is now see-through again. Each part of the window was
  painting its own background on top of the others, and the stack added up to
  nearly solid. The window paints one background now, so the sidebar, the
  content area and the bottom bar all let the game show through
- Changing your accent color no longer paints the window solid again

### Settings Sidebar
- The Optimize section is gone. Its System Optimization page now sits in a new
  Core section at the top, alongside Profile Manager and Addon Theme
- Core also has a Home Page row, so the welcome page is reachable from the
  sidebar instead of only from the house icon in the title bar
- Skinning has moved to the bottom of the sidebar
- The Combat section's first row is called Combat Res again. Searching for
  "battle res" still finds it
- Pet Status Texts, Missing Forms, Hunter: Mark Missing and Healer Mana are now
  four tabs on one Status Texts page at the bottom of the Combat section. They
  were four separate rows spread across three sections
- Searching the sidebar for any of those names still finds the page, including
  the older names "Pet Status Texts" and "Hunter: Mark Missing"
- Character Panel has its own row in the Skinning section, under Dark Theme. It
  used to be buried as the fourth tab inside Dark Theme's Elements row
- With ElvUI handling the skinning, Dark Theme now shows only its General tab.
  The Elements tab is gone there because everything left on it configures a skin
  that stands down for ElvUI. Character Panel stays available on its own row

### Tabs
- Tabs inside a page are now only as wide as their own labels, with a hairline
  gap between them, instead of stretching to share the full row

### Fonts
- Every font dropdown now starts with "Use Global Font", so a module can follow
  the Global Font from the home page instead of being pinned to one face. The
  entry names the font it will use, for example "Use Global Font (Expressway)"
- Changing the Global Font now moves every module that is left on it, including
  skinned Blizzard windows and tooltips. Those two stayed on Expressway before
- If you deliberately picked Expressway for tooltips or UI widgets, they now
  follow the Global Font instead. The game could not tell that choice apart from
  never having picked one, so it reads as "follow the global font"
- The Mythic+ Timer font cards name the font they actually inherit, so the
  Deaths card shows the base card's font rather than the addon-wide one

### Havoc Tracker
- **NEW:** For Destruction Warlocks, a module warns you when your own Havoc is
  sitting on the target you are already hitting, which wastes it. It shows a
  large text on screen, defaulting to "Havoc Target", and hides again when you
  switch to a clean target
- Off by default. Turn it on under Combat, Status Texts, Havoc Tracker, where it
  is the fifth tab. You can set the text, color, font, size and position
- The position is draggable using /kes edit as "Havoc Warning"
- Other classes and other Warlock specs see nothing at all, not even a mover

### Healer Mana
- Separate Raid Settings now covers the whole look, not just the position. Font
  sizes, icon size, frame width, spacing, grow direction, text offsets and the
  high mana color can all differ between Dungeon and Raid
- New Configure For switcher picks which of the two you are editing, and the
  on-screen preview follows your choice, so Raid can be set up from a party
- Turning Separate Raid Settings on copies your current Dungeon look across, so
  nothing changes until you deliberately edit a Raid value
- Look and layout changes now apply the moment your group type changes, instead
  of waiting for a reload
- The tracker decides Dungeon or Raid once and holds it, instead of re-asking
  part way through drawing itself. It used to be able to size itself for one
  mode and place itself by the other
- Innervate Tracker and Maintenance Tracker are gone. Healer Mana, which shared
  their page, moved to the Status Texts page above. If you had either enabled,
  their saved settings stay in your profile but nothing reads them

### Character Panel
- New Great Vault button on the character window, beside the Omnium Foil button.
  Clicking it opens and closes the Great Vault. It does nothing in combat, on
  purpose, and no longer throws an error when you try
- Both window buttons now share one Button Size slider, and both settings have
  moved from the Automation page to the Character Panel page. The Omnium row is
  gone from Automation
- New Widen Character Window option. It makes the window wider so the item level
  and enchant text on each slot clears the 3D model. The Reputation and Currency
  tabs are left alone. Turning it off puts the window back exactly as Blizzard
  had it
- Enchant names have a new style choice: Short, Verbose or Full. For "Hex of
  Leeching" those read "Leech", "Leeching" and "Hex of Leeching". Switching is
  live
- An item that is still upgrading now shows how far along it is next to its item
  level, for example 334 M4/6. A fully upgraded item goes back to the plain
  track letter in the corner. This can be switched off on its own
- The enchant helper now applies an enchant on a single click when only one slot
  can take it. It stands down if something is already on your cursor, or if a
  spell is already waiting for a target, and it will not guess between two rings
- New toggle for the overlays drawn on the inspect frames of other players.
  Turning it off now sticks: the overlays used to come back the next time you
  inspected someone
- The Gem Socket Helper card is now called "Socket & Enchant Helpers", and the
  two toggles sit side by side
- Character Panel settings now follow you when you switch profiles. Before, the
  module kept reading the profile you just left
- Switching the Character Panel off now actually stops it drawing. Overlays no
  longer repaint when you change gear, open the paper doll tab, or click a
  setting with the module off
- Turning the Character Panel off and on again brings the decimal item level
  back. It used to stay gone for the rest of the session

### Character Skin
- Equipped slot borders are now tinted by item rarity, with its own toggle on a
  new Character Skin card. ElvUI paints its own, so the option grays out when
  ElvUI is running
- The character stat rows fade at both ends instead of sitting on a flat plate

### Combat Logger
- The page is rebuilt around three content cards: Dungeons, Raids and a flat PvP
  card that lists Rated Arena, Solo Shuffle, Skirmish, Rated BG, Battleground
  and War Game as plain ticks
- New Scenarios card. It covers delves, Torghast and anything else the game
  counts as a scenario. It used to only cover Torghast
- Two new buttons. One turns on Advanced Combat Logging without a reload and
  tells you when it is already on. The other ticks every content type Warcraft
  Recorder can record and turns Advanced Combat Logging on with it
- The "Ask About Advanced Combat Logging" option now reads as a positive. It was
  worded the other way round before. Your existing choice is carried over, so a
  profile that had the question switched off keeps it switched off
- Searching the sidebar now finds the page for "scenario", "delve" and
  "recorder"

### CVars
- Four rows are gone: Death Effects, Fullscreen Glow, Sharpen Textures and Raid:
  Water Detail. System Optimization already owns all four
- Every row now reads its real value from your client when the page opens, and a
  row your client does not have is not drawn at all
- "Find Yourself Anywhere: Outline" now works. It needs a master switch that was
  never being written, so ticking it did nothing before. Turning it off no
  longer switches off a circle or icon highlight you set elsewhere
- The "Character & Effects" card is now called "Character Visibility"

### World Map Scale
- New Maximized Scale slider, so the full-screen map and the small map can have
  different sizes. There was only one slider before
- The map is only resized while it is closed. A change made with the map open,
  or during a fight, is held and applied the moment it is safe
- The card is now called "World Map Scale", and searching the sidebar finds it
  for "maximized"

### Cursor Effects
- The taunt countdown at the cursor now also tracks Flame Shock on Elemental and
  Restoration Shaman, and Garrote on Assassination Rogue
- The spell is read from your spellbook instead of your role, so any spec that
  has one gets the countdown, talent overrides included. A spec with none draws
  nothing
- The Taunt Countdown description now highlights the spell names it tracks

### Player Crosshair
- New Always Show option keeps the crosshair on screen out of combat, not only
  during a fight
- New Shape dropdown draws the crosshair as a circle instead of a cross
- New Hide When In Range option draws the crosshair only while your target is
  out of range. It works on its own, separate from the range warning colors
- The crosshair now comes back up after a reload in the middle of a fight. It
  used to stay hidden until the next fight started

### Blizzard Frames
- The Vehicle Exit Button settings have moved. They now sit on the Blizzard
  Frames page, under Elements, next to Loot Roll and UI Widgets. The old
  Vehicle Exit row in the sidebar is gone
- The Vehicle Exit Button now stands down when ElvUI is running, because ElvUI
  already places that button with its own mover. Two movers were fighting over
  the same button

### Raid Notifications
- No longer throws an error the first time an alert appears. The alert text was
  being written before its font was set

### Tooltips
- No longer throw an error when you hover a spell reward on the world map.
  Those small built-in tooltips are now left alone properly

### Group Finder
- The player counts beside the role icons no longer cut off to "..." when a
  group needs two digits of damage dealers. The numbers sit closer to their
  icons and the spare room now separates the roles

### Combat Res
- No longer sits off to the right of its own backdrop. The frame was measured
  before it had any text to measure, so it came out too narrow and the display
  spilled past its box
- The backdrop now fits its text instead of sitting wider than it, and it holds
  still as the timer counts down instead of shifting with the digits

---

## v4.3.2

### Alerts and Loot Toasts
- Fixed achievement, task and loot toasts landing on top of each other instead
  of stacking. Every toast was being pulled back to the top of the stack the
  moment it appeared
- Fixed a bonus roll reward toast appearing in the wrong place and then jumping.
  The loot window already owns that toast, so it is now left where the loot
  window puts it
- The Talking Head frame (the portrait box that appears when an NPC speaks) no
  longer gets dragged onto your toast stack, and no longer loses the position
  you set for it in Edit Mode

### Loot Roll
- Fixed two sets of loot roll windows appearing at once, Blizzard's and ours.
  The way the addon switched Blizzard's off stopped working in this patch
- If the addon ever cannot switch Blizzard's windows off, it now says so in
  chat instead of quietly showing you both

---

## v4.3.1

### All modules
- Every module now starts switched off. A fresh install shows nothing until
  you turn on what you want, instead of arriving with three dozen features
  already running
- Your existing setup is untouched. On the first login after this update,
  everything you had switched on stays switched on, and everything you had
  switched off stays off
- Keystone Helper is the one page without a single master switch, so its three
  features (Instance Reset, Reroll Key, Your Key) each start switched off
  instead

### Profiles
- Fixed an error when switching profiles. Every module now reads the new
  profile before any of them are switched on or off, so a module shutting
  down can no longer read settings the old profile no longer holds

---

## v4.3.0

### Chat
- **NEW:** Chat Links. Items, currencies, spells, achievements, keystones and
  PvP talents linked in chat now show their icon in front of the link, and the
  crafting quality can read as a colored number instead of the small gem. Icon
  height, width and aspect ratio are yours to set. Off by default, in
  Skinning > Chat > Chat Links
- **NEW:** Clickable web addresses. An address posted in chat is colored, and
  clicking it opens a copy box pinned above the chat window it came from, as
  wide as that window and tall enough to show a long address in full. Part of
  the Chat Links card, with its own color picker
- **NEW:** Chat History. Your chat comes back after a reload or a relogin, per
  character, with the time each line first arrived. Keep 50 to 500 lines,
  choose which chat types are stored, and clear everything with one button.
  Anything received while you are inside a dungeon, raid or battleground is
  never stored. Needs the chat skin on. Off by default
- **NEW:** What you type in the chat box is kept per character too, so the Up
  arrow still recalls it after a reload
- **NEW:** Keyword Highlight. Words you list are colored inside the message
  body, with an optional sound and a switch that keeps the sound quiet while
  you are fighting. Your own name is highlighted in mint by default
- **NEW:** Class Color Mentions colors player names typed inside a message.
  Names that are also ordinary words can be excluded by name
- **NEW:** Merge Achievement Spam collapses several people earning the same
  achievement into one line, keeping the achievement's own color
- **NEW:** Match Damage Meter Size sizes the chat panel to the Damage Meter's
  backdrop. The meter has no height setting, so matching the two by hand meant
  guessing; the two panel sliders gray out while it is on and your own numbers
  come back untouched when you turn it off
- Fixed chat refusing to send any message that carried a link while you were in
  combat
- Messages the client hides from you inside instances carry their timestamp
  again
- The copy chat button now shows a copy icon

### Damage Meter
- **NEW:** the spell breakdown for your own bar opens and keeps refreshing
  during combat, instead of waiting for the fight to end
- **NEW:** death recaps open during combat, and for every row in the Deaths
  list rather than only your own
- Your own feign death no longer shows in the Deaths list as a death
- The header combat clock now follows the fight the bars are counting instead
  of timing from the moment the addon noticed combat. A reload in the middle of
  a fight no longer leaves the clock blank, and a fight under a second no longer
  prints 0:00
- Fixed a rebuild race. Switching the meter off and straight back on inside one
  moment left two builds walking the windows, and the older one could leave a
  window hidden

### Automation
- **NEW:** Announce Repair Cost prints what a repair cost in your own chat,
  whoever paid for it and whatever started it. On by default, in
  Quality of Life > Automation > Vendors

### EllesmereUI
- **NEW:** the chat panel and the Damage Meter dock are published into
  EllesmereUI's unlock mode, so EUI elements can be anchored to them and can
  match their width or height
- Anchors now survive an EllesmereUI layout import, and a size match still
  reaches a frame that appears late

---

## v4.2.0

### Automation
- Fixed a crash that could take the whole game client down. Hide Tutorials
  walked a panel's frames by calling itself once per level, and a deep tree
  such as a talent window or the map canvas could exhaust the client's own
  stack. It now walks the same frames from a queue

### Spell Alert Opacity
- Fixed the per-spec switches. Turning a spec on wrote the opposite value, so
  a spec you switched off could never be switched back on and the box came
  back unticked. Any spec you already turned off will turn on correctly now
- Moving the opacity slider no longer quietly overrides your per-spec choice

### Achievements
- Fixed the Achievement panel losing all of its skinning in patch 12.1. The
  search box moved inside the header and the old lookup stopped the skin
  before it started

### Raid Control
- **NEW:** a 5 second countdown, so the row is now 5s, 10s and 20s
- **NEW:** Check Vantus Runes names anyone in the raid without a rune, in your
  own chat only
- **NEW:** a raid buff strip above the world markers. Each class buff dims when
  nobody in the raid brings it
- In a party the panel drops the raid-only rows and shrinks to fit
- All of the panel's text is two points larger

### Vehicle Exit Button
- **NEW:** the vehicle and taxi exit button is skinned to match, and can be
  placed anywhere. Skinning > Vehicle Exit Button, with Toggle Anchors and
  anchor-to-frame support

### Battle.net Toasts
- Friend and Battle.net toasts are back and skinned. The skin follows Frame
  Skins > Misc Dialogs; the position above the chat panel comes from the Chat
  module

### Housing
- The Housing dashboard side tabs are skinned again on patch 12.1
- The House Level and Endeavors tabs are skinned

### Chat
- Pings in chat name whoever pinged again

### Tooltips
- Hostile creatures read in their reaction color again instead of a class
  color. Blizzard's class lookup answers for creatures too, which made every
  hostile mob wear Warrior tan
- An enemy's Target line is class-colored when the target is a player

### Combat Logger
- The chat message now names the content logging started for
- It tells you when it takes over a log that was already running, and it will
  not close a log it did not start
- Advanced combat logging no longer asks for a reload. It never needed one

### Dark Theme
- Window colors moved to the top of the General page instead of their own tab
- Addon skins moved below frame skins instead of their own tab
- The pink selection highlight is softer on every skinned panel
- Notes across the General page, the Color Picker and Raid Control carry a
  KE-colored dash

### Friends List
- The Battle.net account row is centered again, and the tabs sit tight

---

## v4.1.1

### Automation
- Fixed a several-second freeze on every login and reload, felt as the frame
  rate dropping to single digits until the interface settled. The Hide
  Helptips feature was asking an expensive patch 12.1 security question of
  every frame in the game; it now asks it only of actual helptip buttons,
  and its startup scan is spread thinly enough that it can no longer be felt.
  This affected everyone, since Hide Helptips is on by default

---

## v4.1.0

**Advanced Debuffs** and **External Tracker** have been rebuilt on top of the
game's own aura display system. That rebuild is the actual fix for the patch
12.1 crashes that led to the earlier advice to switch both modules off:
**if you disabled either one, turn it back on.**

### Advanced Debuffs
- Rebuilt on the game's own aura display system, fixing the patch 12.1
  crashes. Turn this module back on if you had switched it off
- The movable frame is now named `KE_AuraDebuffsAnchor` instead of
  `KE_AuraDebuffs`. Anything anchored directly to the old name will fall back
  to its own default position; re-anchor it to the new name
- The custom Blocklist can now only block spells the game itself lets addons
  identify by name. The settings card already warned this could happen; it
  is now the actual behavior rather than a caveat
- The INCLUDE_NAME_PLATE_ONLY tick box on the Filtering Options card works
  for the first time. It never did anything useful before. Everyone starts
  with it ticked, which shows exactly the debuffs this display always showed.
  Untick it if you also want debuffs the game flags as nameplate-only

### External Tracker
- Rebuilt on the game's own aura display system, fixing the patch 12.1
  crashes. Turn this module back on if you had switched it off
- The movable frame is now named `KE_AuraExternalsAnchor` instead of
  `KE_AuraExternals`. Anything anchored directly to the old name will fall
  back to its own default position; re-anchor it to the new name
- The glow on a tracked external now uses the game's own glow art instead of
  the drawn-in glow it used before, so its appearance changes for everyone.
  The choices are now Ants, Proc Loop and Alert; Color and Speed still work,
  but the Lines, Length, Thickness, Border, Scale and Start Animation settings
  are gone because the new art has no use for them
- Two changes that only affect you if **Include Defensives** is turned on.
  Externals now appear as a group first, followed by your own big cooldowns,
  instead of the two being mixed together in the order they landed. And half
  the icon slots, rounded down, are now held for your own cooldowns even when
  none are running, so six slots that used to show six incoming externals now
  show three. Turning Include Defensives off restores the old behavior. This
  comes from how the game's own aura display divides its slots and cannot be
  tuned away
- The sound now plays only for a fixed list of externals (Blessing of
  Sacrifice, Guardian Spirit, Ironbark, Life Cocoon, Time Dilation and Roar
  of Sacrifice) instead of for anything landing on you. Anything outside
  that list is silent

### Player Buffs and Player Debuffs
- Both work again, rebuilt on the game's own aura display system
- Both ship switched off. Turn them on to replace the game's own buff and
  debuff frames
- Existing settings carry over
- All eight growth directions are still there, now set with three controls
  instead of one list
- Weapon enchants and right-click to cancel a buff both still work

### Patch 12.1 stability
- Every tool that reads buffs and debuffs now asks the game, spell by spell,
  whether it is allowed to look before it looks. Patch 12.1 hides that
  information far more often than before, and assuming otherwise is what
  produced the errors in keystones, raids and rated play
- Covers Ebon Might Helper, Prescience Tracker, Hunter's Mark, Dragonriding,
  Ready Check Consumables, No Movement Alert, Burning Rush, Pet Status Text and
  the automatic buff canceling
- Burning Rush now reads whether it is running from the spell's own activation
  glow instead of from your buffs, so it stays right while the game is hiding
  that information
- Pet Status Text no longer tells you your pet is missing when the game simply
  will not say which buffs it has
- Displays that were forced to skip an update while the game was hiding
  information now catch up on their own once it lifts, instead of staying stale
  until something else happened to refresh them

### Dungeon Trash
- An internal timing helper that watched your group's buffs has been removed.
  Patch 12.1 never allowed it to read that during a pull, so it was already
  doing nothing at the only moments it was meant to matter. Cast timing is
  unchanged

---

## v4.0.5

Two more patch 12.1 crash fixes, both reported from live play.

### Raid Notifications
- Fixed a flood of errors during raid pulls. The **Reset Boss** alert read the
  game's buff-change message, and patch 12.1 hides that information in raids
  and dungeons, so every buff change threw an error. It now checks before it
  reads, and the alert still rebuilds itself once combat ends, as before

### Automation
- Fixed **Hide Helptips** stopping the game with "script ran too long". The
  one-off scan that hides Blizzard tutorial buttons checked every frame in the
  game in a single pass, which with a large addon collection takes longer than
  the game allows. It now works through the list in small batches
- The same scan no longer repeats on every zone and dungeon load, and no longer
  gives up for the rest of the session if one frame refuses to be checked

---

## v4.0.4

More patch 12.1 fixes, both in code that reads buffs.

### Automation
- Fixed a flood of errors from **Hide Transforms** in dungeons and raids. The
  check meant to hold the sweep back asked the game a question patch 12.1 no
  longer answers, so it never held anything back. It now asks the supported
  way and skips the sweep while the game hides buff information

### Maintenance Tracker
- Stopped the group scan from erroring in the same places. The tracker keeps
  its last reading there and carries on counting it down, instead of reading
  as though nobody is buffed

---

## v4.0.3

Another patch 12.1 fix.

### Skinning
- Fixed a skin error on the Recruit A Friend rewards list. Patch 12.1 moved
  the month label into a wrapper, so the skin was coloring something that no
  longer accepted a color

---

## v4.0.2

One more patch 12.1 fix, following on from 4.0.1.

### Skinning
- Fixed a flood of errors coming from skinned windows. Where the game now
  hides a window's size from addons, the border around it tried to do maths
  with that size and failed, repeatedly. The border skips that step on those
  windows now and looks exactly the same

---

## v4.0.1

Compatibility fixes for patch 12.1. Nothing new here, this release removes
the errors the patch introduced.

### Character Panel
- Fixed an error when opening the character panel. The patch removed the
  function the missing-enchant warning used to check your level, so the
  **No Enchant** warning is back
- Inspecting a player outside your group no longer risks an error from the
  gear overlays. Slots the game will not let us read are skipped instead

### Tooltips
- Fixed an error when mousing over units the game now hides information
  about. Player tooltips keep their class colors
- The rebuilt level line now steps aside on those hidden units instead of
  erroring, so they show the standard Blizzard line

### Totem Tracker
- Fixed an error when clicking **Create Macro**. The patch moved the macro
  limit the button checks against

---

## v4.0.0

The largest release so far. Skinning has been rebuilt around one engine
instead of a dozen separate modules, Edit Mode has been through four rounds of
work, and there is a new batch of quality of life tools. Several settings pages
have moved or merged, so it is worth a look through the sidebar after updating.

### Edit Mode
- **NEW:** boxes now snap to each other. Drag a frame near another and it locks
  to that frame's left, center or right edge, and to its bottom, middle or top,
  with a line showing where the lock happened. The two directions decide
  separately, so a frame can line up horizontally with one neighbor and
  vertically with another
- **NEW:** hold **Alt** while dragging to turn snapping off for as long as you
  hold it. Works on both the grid and the new element snapping
- **NEW:** center guides and a coarse grid, both toggleable, so you can see what
  a drag is aiming at
- **NEW:** right-click a box for its settings, add Shift to hide that box for
  the session, or Ctrl to put the frame back where it started
- **NEW:** arrow keys and the mouse wheel nudge the selected frame a pixel at a
  time, or ten with Ctrl held
- **NEW:** a category selector narrows the screen to one area at a time, so a
  busy layout stops being a wall of overlapping boxes
- The nudge tool was redesigned around a single column with the set-once
  preferences moved behind a chevron, and it is a good deal shorter than it was
- Selection boxes now cover text you have dragged off its icon. Timer and stack
  text parked outside an icon used to be text you could neither grab nor see
  highlighted
- Frames now land on exactly the position that gets saved, rather than up to
  half a pixel away from it

### Skinning
- **NEW:** a single skinning engine replaces the previous per-area modules.
  Around fifty Blizzard windows are covered, character, spellbook, talents,
  professions, auction house, bags, mail, guild, collections, weekly rewards,
  the settings panel and many more
- **NEW:** loot frame, loot roll and loot roll bar skins
- **NEW:** skins for several external addons, so a mixed UI stops looking
  assembled from parts
- **NEW:** global font control, including a slug renderer toggle for sharper
  text at small sizes
- **NEW:** UI widget skinning covers the top-of-screen widget sets, and the
  tooltip status bar is themed with everything else
- Action bars, auras, the micro menu, the raid manager, Battle.net, the Details
  backdrop and the general clean-up options are now tabs and cards inside the
  skinning pages rather than separate sidebar entries

### Quality of Life
- **NEW:** Move Frames, a temporary mover for Blizzard windows that do not
  normally remember where you put them
- **NEW:** Copy Anything, copy text out of tooltips, chat and most UI text
- **NEW:** Color Picker, RGB and alpha entry added to Blizzard's picker, so a
  color can be typed rather than hunted for
- **NEW:** Raid Control, a compact raid utility panel
- **NEW:** Group Sort, keeps party and raid frames in a consistent order
- **NEW:** Merchant Pages, wider vendor windows with fewer pages to click
  through
- **NEW:** Map Scale, an adjustable size for the minimized world map
- **NEW:** Alert Frames, moves Blizzard's achievement and loot alerts somewhere
  less intrusive
- The Quality of Life page now gathers several small modules that used to have
  their own sidebar entries

### Dungeons and Mythic+
- **NEW:** Group Finder Panel, a reworked group finder with the information
  that matters on one screen
- **NEW:** LFG Quick Create, make a listing in a couple of clicks
- **NEW:** LFG Reminder, a nudge when you have a group listed and have stopped
  paying attention to it
- **NEW:** Dungeon Timers is now one tabbed page with season and dungeon
  dropdowns, instead of a long flat list
- Dungeon trash tracking gained aura-based detection for casts that previously
  went unnoticed

### Combat
- **NEW:** Aura Headers, control over the player buff and debuff rows, with
  both handled by one settings page
- Castbar and target castbar settings merged into a single page
- Dispel Glow and Dispel on Cursor merged into one Healer Tools page

### Damage Meter
- **NEW:** segment history is kept per character, so a key you ran yesterday is
  still there to look at

### Interface
- **NEW:** settings pages that carry a lot of options are now tabbed, which
  makes the long ones navigable
- **NEW:** a shared colors card, so the color controls behave the same way on
  every page that has them
- **NEW:** conflict detection warns when another addon is doing the same job as
  a module you have enabled
- Dropdowns with long lists are now searchable
- The sidebar search matches on keywords as well as page titles

### Custom Nicknames
- Custom Nicknames is hidden. The unit frame tags are gone and the settings
  page with them. Nicknames already saved still appear on Damage Meter bars,
  death notifications and healer mana, and nothing has been deleted; the
  feature can come back if the integration it depended on ever does

### Position Controller
- Position Controller and the standalone World Map page are gone; their jobs
  are covered by Edit Mode and by Map Scale

### Font Outlines
- The soft outline font renderer has been retired. Text set to it now renders
  as a normal outline

---

## v3.4.2

### Mythic+ Timer
- Count objectives like Pit of Saron's "Quarry Camps" (6/6) showed an absurd
  delta against your best time, often +19:00 or worse. The objective's clear
  time was already correct; the stored personal best was not. Older builds
  recorded that best at the moment the *first* camp was tagged (around 80
  seconds), and because a best time is only ever overwritten by a faster one, a
  real ~21-minute completion could never replace it. Those poisoned records are
  now cleared the next time you run the dungeon, and the following completion
  sets an honest baseline
- The moment a count objective completes is now recorded exactly. It was stamped
  from a clock that only refreshes once per second, so every 6/6 time came in up
  to a second early, and since that time becomes your personal best, the error
  was baked into every delta after it. Boss kill times carried a smaller version
  of the same lag through their back-dating math and now read the live clock too
- Reloading mid-run no longer re-times an already-completed count objective to
  the moment of the reload, it keeps the time it actually finished at
- Personal bests are better protected from bad data: disabling the module
  mid-key, or switching profiles mid-run, could previously let a different run's
  clear times be written over your records. In-flight run data is now also
  stamped per character, so one character's run can never adopt another's

### Totem Tracker
- An Augmentation Evoker's dupes are totems, and only two of them ever showed no
  matter how many were up. The tracker mirrored Blizzard's totem frame, which
  loses them, it now reads the totem slots itself, so all four dupes appear,
  each with its own countdown
- **NEW:** the module is no longer Shaman-only. Evokers get the bar, its
  preview, and its position settings, all of which were previously locked out
- **NEW:** "Show Decimals Below (sec)", under the threshold you set (default 5),
  the countdown switches to tenths of a second, so four staggered dupe timers
  stay readable at a glance
- Icon order no longer shuffles between refreshes
- The destroy-all-totems macro now covers every totem slot; its fifth click
  previously pointed at a button that was never created

### Profiles
- Switching profiles now applies everything live, modules turn on and off to
  match the new profile immediately, no /reload required. The one exception is
  Skinning modules, whose changes can't be unwound in place: if a switch changes
  one of those, you get a single reload prompt (and only then)
- Renaming your active profile no longer leaves the addon pointing at the old
  name
- Switching from the Profiles page back to a profile you'd just left silently
  did nothing until the page was reopened, it works in place now
- Profile copies, renames, and resets used to refresh every module several times
  over; each operation now applies exactly once
- Toggling a module off and on while its settings page is open brings its
  preview back immediately, instead of waiting for you to visit another section
  and return

### Skinned Action Bars
- Changing mouseover fade settings while hovering a bar now takes effect on the
  spot, instead of holding the old behavior until the mouse left
- Repeatedly disabling and re-enabling the bag-bar mouseover fade stacked up
  stale fade behavior behind the scenes, teardown is clean now
- All mouseover bars now share one lightweight cursor watcher instead of each
  running their own

### Skyriding UI
- The settings preview's demo speed ("420%") could stick on the real HUD after
  closing settings, lingering until your first glide, it's cleared the moment
  the preview ends
- Disabling the module while its preview was showing could leave a speed updater
  running in the background

### Dungeon Casts
- The "Show Raid Target Icon" toggle now applies to bars on the spot, the
  preview previously ignored the flip entirely

### World Marker Cycler
- Disabling the module now releases its place/clear keybinds immediately. They
  previously stayed bound until a /reload, and a disable during combat left them
  bound even after that combat ended

### General
- Settings changes that touch protected frames, action-bar skinning, the
  Skyriding UI, Recuperate's button, world-marker keybinds, made during combat
  now apply the moment combat ends, instead of being silently dropped
- The mana percent unit-frame tag could error during combat in Midnight
- The TalkingHead auto-hide kept working only until you toggled Automation off
  and on
- All chat output now uses the standard "KitnEssentials:" prefix (a few messages
  said "Kitn:")

---

## v3.4.1

### Dungeon Timers
- Better out-of-the-box defaults for the trash tracker's nameplate cooldown
  icons: they now anchor to the right side of the plate, at icon size 30 with a
  1px gap

---

## v3.4.0

### Dungeon Timers
- **NEW:** Dungeon Trash Tracker, countdown timers for dangerous trash-pack
  casts, covering 8 dungeons: Pit of Saron, Skyreach, Seat of the Triumvirate,
  Algeth'ar Academy, Windrunner Spire, Magisters' Terrace, Maisara Caverns, and
  Nexus-Point Xenas. With the combat log gone in Midnight, the tracker
  identifies each mob and predicts its next cast purely from what nameplates
  expose, curated cast data matched against live observation of the pull. On by
  default
- Trash alerts render on the same bar and text stacks as the boss timers, same
  position, same styling, continuing the stack below any boss rows, so there's
  no separate trash anchor to manage
- Alerts are per-mob: two mobs winding up the same spell show two timers, each
  tied to its own caster
- **NEW:** on-nameplate cooldown icons, each enemy's upcoming casts show as
  countdown icons attached to its nameplate, configured on the new Nameplates
  settings tab (icon size, timer text size, anchor side, gap, offsets, strata)
  with a live preview. Works with the default nameplates and Plater; other
  nameplate addons best-effort
- Every tracked ability is editable from its dungeon's spell list: per-ability
  enable, tank/healer/DPS role filters, custom label, bar color, reveal-at lead
  time, decimal countdown threshold, a per-ability nameplate icon toggle, and
  reset-to-default
- Three sound slots per ability, each with a Test button, when the alert
  appears, when it expires, and when the cast actually starts. The cast-start
  sound names the right spell when two abilities share a timer, and stays silent
  rather than guess
- **NEW:** default cast-start voices, 44 hand-picked abilities across the 8
  dungeons ship a fitting voice line ("AoE", "Frontal", "Feet", "Interrupt",
  ...) that calls out the moment the real cast begins; override or mute any of
  them per ability, and abilities with a sound show an "S" badge in the spell
  list
- Timers follow the pull as it happens: kicks, cast completions,
  cast-into-channel transitions, and deaths re-anchor the next prediction, and
  timers survive nameplate flicker instead of resetting
- Trash timers stand down during boss encounters whose adds could be mistaken
  for trash (Pit of Saron's Ick & Krick)
- A one-time warning popup appears if a tank in your group has Lindormi's
  Guidance active, the keystone NPC's assist changes enemy cast behavior and
  breaks the trash timers

### Damage Meter
- With "Behind Bars Only" the backdrop's 1px top border was hidden under the
  first bar row, it now caps the bars with the same inset as the other sides
- The gap between docked meter windows is tighter (4px → 1px)

---

## v3.3.0

### Interrupt Tracker
- **NEW:** Rebuilt for 12.0.5, the module works again. Detection now keys off
  the interrupt events Midnight still exposes, replacing the older approach
  that stopped working after the patch
- Your own interrupt keeps its live per-spec cooldown bar, as before
- **NEW:** Kick Sync, teammates running KitnEssentials or a compatible interrupt
  addon get real, live cooldown bars: kicks broadcast to the party, and presence
  is announced on zone-in so synced bars are there from the first pull. Toggle:
  "Sync Kicks with Party Addon Users" (on by default)
- Teammates without a sync-capable addon can't expose exact cooldowns in 12.0.5,
  their kicks show as temporary class-colored record bars ("> Name") that drain
  out and disappear; the new "Teammate Kick Duration" slider (5-30s) controls
  how long they linger
- Roster bars are verified-only: a bar appears once a teammate's kick data is
  confirmed, so the list never shows dead bars that can't update

### Character Panel
- Socketed gems could show as empty on your character sheet at the first login
  after a game patch, correcting only after a /reload or zone change, the panel
  now loads gem data during login and fills the icons in as they resolve
- **NEW:** Shift-click a gem in the Gem Socket Helper to replace every equipped
  socket holding that same gem in one action; your unique (meta) gem is left
  untouched. The slots that will change glow, and a footer shows the count while
  you hold Shift
- Opening the character panel and inspecting other players is a little lighter,
  each gear slot is now read once per refresh instead of several times

### Mythic+ Timer
- Count objectives like Pit of Saron's "Quarry Camps Liberated" (6/6) showed the
  wrong completion time, the moment the first camp was tagged rather than when
  the sixth finished, because the game never advances that objective's timer
  past its first tick. The row now records the true completion time

### Damage Meter
- A boss's segment row could stay uncolored, missing its green (kill) or red
  (wipe) tint, when the boss was pulled while already in combat; the fight's
  outcome now tags reliably regardless of when the game created its combat
  session
- **NEW:** "Theme Color Header" toggle (Font settings), tint the meter window's
  title with your KitnUI theme accent instead of white
- **NEW:** "Behind Bars Only" toggle (Backdrop settings), wrap the backdrop
  around just the bar rows, leaving the header title floating above it

---

## v3.2.1

### Targeted Spells
- Casts shorter than 2 seconds showed their icons but no countdown, the cooldown
  widget's built-in 2-second minimum countdown duration is now zeroed
- Rebuilding an entry mid-cast (retargets, replace-by-unit) could drop its
  countdown or release a live entry while it was still in use
- Targeted Spells is now ON by default, with a one-time fixup so profiles saved
  under v3.2.0's default-off setting pick it up too; disabling it afterward
  sticks
- Default anchor recentered on the screen

### Damage Meter
- Cross-realm group members now resolve their spec icons (names matched without
  the realm suffix)
- A boss pull chained immediately after the previous fight ended could steal
  that fight's kill/wipe tagging in segment history
- Death recap times in long fights could render abbreviated ("1Ks"), now always
  plain seconds
- The dock self-repairs after profile switch, copy, or reset operations

### Mythic+ Timer
- Clearing your splits now also clears the forces personal best
- Dungeon-name title-casing now applies only on English clients

### General
- **NEW:** /kes help (or any unrecognized command) lists every subcommand in
  chat
- Prompt dialogs no longer risk an error from protected keyboard input when
  opened in combat
- The one-time redundant-addon warning can no longer mark itself as shown
  without actually displaying

---

## v3.2.0

### Targeted Spells
- **NEW:** Targeted Spells module (Dungeons), enemy casts aimed at YOU shown
  as mirrored icon + countdown + icon entries, driven by nameplates and
  built for the protected combat data in 12.0. Entries stack under a
  repositionable anchor, compact as casts end, and cap at a configurable
  Max Entries
- Important spells get a pixel glow on both icons (toggleable)
- Interrupted casts linger for a second before dropping: both icons desaturate
  and the countdown swaps to a red outlined X
- Countdown styling: font face, size, and outline, a text color picker, a
  decimal precision slider (0-2), and a Text Spacing slider for the
  icon-to-timer gap
- Show In filters per content type, Dungeons and Delves on by default; Raids,
  Open World, and Arenas/Battlegrounds opt-in
- Casts longer than 60 seconds (broken multi-day NPC channels) are hidden
  automatically
- Off-screen casters only produce nameplates with an off-screen-nameplates
  option enabled; a one-time prompt offers to turn it on
- Edit Mode support and a live looping GUI preview

### Dungeon Casts
- Enemy casts longer than 60 seconds (broken multi-day NPC channels) no longer
  render

### Focus & Target Castbars
- Enemy casts longer than 60 seconds no longer render on the Target and Focus
  castbars

### General
- Fixed an error that could break Blizzard's casting bar when confirming a
  talent or spec change

---

## v3.1.0

### Damage Meter
- **NEW:** Nicknames on the meter, names you've set in Custom Nicknames now
  display on the meter bars, hover tooltips, and the out-of-combat breakdown
  rows in place of real character names. Display-only: chat reports still post
  real names. Your own bar always shows its nickname; other players' nicknames
  hold through a fight once they've been seen. Toggle with "Use Nicknames" (on
  by default)
- **NEW:** Combat clock, an optional bracketed fight timer ("[2:41]") on window
  1's header that ticks while you fight and freezes, dimmed, at the final time
  when combat ends. It shares the corner with the header action buttons: mousing
  over the header swaps the buttons in, and the clock returns when the mouse
  leaves. Off by default
- Segment menu overhaul, Current and Overall now sit in a fixed footer below the
  fight list so a long history can't scroll them away, the menu matches its
  window's width, and it opens pre-scrolled to the newest fights
- Bar layout, the rank number moved between the spec icon and the name (icon
  first, then "1. Name") and hugs the name, and the value column now reserves a
  fixed width so growing numbers no longer squeeze names mid-fight
- "Always Show Self" is now role-aware, damage views pin your row as a DPS or
  tank, healing views pin it as a healer, and the remaining views (Damage Taken,
  Interrupts, Dispels, ...) no longer force a zero row in
- The dock now clamps to the screen, so the meter can't be dragged or end up
  positioned off-screen
- Interrupts and Dispels hover tooltips showed a meaningless DPS column, count
  views now read Amount and share % only
- The segment menu's kill/wipe coloring skipped a final boss whose kill
  completed the key, the run's "+NN" history entry took the green instead. Both
  the boss row and the run row now tint

### Mythic+ Timer
- **NEW:** "Text Line" threshold mode, swaps the timer bar and its tick labels
  for a single collapsing timer line ("+2 Chest (26:24): 5:31") that always
  shows the next reward still in reach: the countdown runs teal while you're
  ahead, flips to a red +overshoot when a cutoff falls, drops to the next tier,
  and locks green or red at the finish. The final tier timer bare completion and
  reads "Timed"
- **NEW:** "Below Bar" threshold label position, keeps every cutoff visible:
  live cutoffs count down under their ticks, and passed cutoffs gray out to
  their absolute times as permanent pacing marks
- **NEW:** Thresholds font card, the +3/+2/+1 labels and the race line get their
  own font face, size, and outline, independent of the global HUD font
- **NEW:** "Live Sub-Seconds" timer option (replaces the old milliseconds
  toggle), the running timer ticks a smooth tenths-of-a-second digit ten times
  per second, driven by a precise clock so it never drifts or jitters. The
  frozen completion time always shows full milliseconds regardless of the toggle
- **NEW:** Show Forces Bar toggle, hide the bar and the forces text becomes a
  stacked HUD row for an all-text look; plus a new forces format that appends an
  "Enemy Forces" label to the percent
- **NEW:** Row Spacing slider, tune the vertical gap between HUD rows and boss
  rows
- **NEW:** Optional dungeon name on the key row, which is restyled to "+12 Kings
  Rest" with dot-separated affixes ("Fortified · Peril · Tyrannical")
- Completion colors refreshed: the timer lands green on a timed finish (was
  gold), completed forces recolor the percent text instead of the bar fill, PB
  targets read gray-white, and the key row reads white; boss clear times drop
  their brackets
- Threshold labels in the Above and Below positions right-align to their tick
  marks, so labels near the end of the bar no longer collide or clip the frame
  edge
- The PB readout beside the timer sits in a fixed slot against the timer's
  reserved width, so it no longer shifts as the timer digits change
- Left-edge boss-row times (Time Position "Start") read time-first with the PB
  delta beside them, mirroring the right-edge order
- The deaths hover log backdrop now matches the Damage Meter panels (solid dark
  fill, black border)
- The enemy overlay showed the raw progress fraction as the forces percent
  ("0.02%" instead of "2.47%") on nameplates and the tooltip Count line, both
  now display the game's pre-formatted percent
- Walking out of a live key and re-entering could blank the timer HUD and
  permanently lose the run's boss splits and death log, run state now survives
  the walk-out and restores on re-entry
- Config page polish: bar color controls gray out while their bar is hidden,
  Count Brackets enables only for count-bearing formats, and the tooltip toggle
  now leads the Overlay tab

### Keystone Helper
- **NEW:** Keystone Helper module, three Mythic+ keystone QoL reminders in one
  Dungeon & Party Utilities page
- **NEW:** Instance Reset Announcer, posts a configurable message to party/raid
  chat whenever you reset instances (the announcer that disappeared with the old
  WarpDeplete Forces module, back as a standalone feature)
- **NEW:** Reroll Key Reminder, after you time a key at or above your own
  keystone's level, a keystone icon pops up glowing "REROLL KEY?" for 5 minutes
  and flips to "NEW KEY" once you've rerolled
- **NEW:** "Your Key?" Reminder, walking into a Mythic 0 dungeon that matches
  your owned keystone shows a "Your Key?" prompt so you remember to slot it, and
  clears the moment the key goes in
- Both reminders share one appearance and screen position (icon size, font with
  soft-outline support, text colors), each with its own glow color; a key line
  under the icon shows your keystone as "(dungeon icon) Dungeon Name - level"

### GUI
- The combined Macro Builders page split into standalone pages, Power Infusion
  Macro now lives under Class Utilities ("Priest: PI Macro") and Focus Marker
  under Dungeon & Party Utilities. Settings carry over unchanged

---

## v3.0.3

### Damage Meter
- "Always Show Self" no longer pins your row into the Deaths view, your death
  could be forced out of chronological order. The Deaths log now always reads in
  time order
- Player names now display without their realm suffix, so cross-realm and raid
  bars are no longer cluttered with "-Realm"
- Spec icons now resolve for pug and cross-realm players whose spec the game
  client doesn't report directly, and fall back to the class icon when the spec
  still can't be determined instead of showing nothing

### Player Absorbs
- **NEW:** Player Absorbs module, an on-screen readout of your own damage-absorb
  shield and heal-absorb, shown as text with optional spell icons and anchored
  to your player frame by default (auto-detects ElvUI and other supported unit
  frames, falls back to the Blizzard frame) or repositioned anywhere via
  /kes edit
- **NEW:** Two number modes, abbreviated (1.2M-style) that fades a configurable
  duration after the last change, or full numbers that stay while a shield is up
  and clear instantly at zero
- **NEW:** Layout options, grow the shield and heal-absorb readouts down, up,
  side-by-side (left/right), or split to opposite flanks with an adjustable gap;
  plus icon side, icon/row spacing, and auto-centering when only one is active
- **NEW:** Themable, LSM font with soft-outline support, separate shield and
  heal-absorb colors, icon size, and fade duration, all on a dedicated config
  page
- Works with the protected combat data in 12.0: the readout only formats
  absorb amounts for display, never does math with them, and only ever
  reads your own data

---

## v3.0.2

### Damage Meter
- **NEW:** Detects when Details! is running alongside the KitnEssentials meter
  and posts a one-time chat reminder that you only need one. While the
  KitnEssentials meter is active it also turns off the now-redundant
  KitnEssentials "Details Backdrop" skin automatically

### Mythic+ Timer
- **NEW:** Detects when the external WarpDeplete addon is running alongside the
  Mythic+ Timer and posts a one-time chat reminder that you only need one

---

## v3.0.1

### Damage Meter
- The default 3-window layout shipped squished into half its intended width on
  fresh installs. New installs now render at full width, and any profile already
  created on v3.0.0 is corrected automatically on update

---

## v3.0.0

### Damage Meter
- **NEW:** Damage Meter module, a standalone damage/healing meter built on
  the game's own 12.0 damage-meter data (no external meter addon required).
  Replaces Blizzard's built-in meter and renders into a multi-window dock
  wrapped by one shared, auto-sizing backdrop
- **NEW:** Proportional multi-window dock, arrange windows into columns and
  stacked rows, resize panes by dragging the gaps, and rearrange them by
  dragging boxes on a live layout map in the GUI
- **NEW:** Per-content auto-swap, each window stores a separate layout per
  context (Default / Dungeon / Mythic+ / Raid / Arena / Battleground / Scenario)
  and switches automatically as you change content, inheriting from Default
  until overridden
- **NEW:** Meter types, Damage Done, Healing Done, Damage Taken, Enemy Damage
  Taken, Avoidable Damage Taken, Deaths, Interrupts, and Dispels, switchable per
  window via a right-click view selector or the GUI
- **NEW:** Out-of-combat detail views, click a bar for a per-spell breakdown,
  a death-recap timeline, and a Targets list of the top enemies a player hit;
  plus a hover quick-peek tooltip
- **NEW:** Segment history, pick Current, Overall, or a recent fight from a
  per-window picker; the Deaths view shows a M:SS death time
- **NEW:** Report to chat, a header button (and /kes dm report) posts a window's
  totals, DPS, and share % to a chosen channel (Say / Party / Raid / Instance /
  Guild / Officer)
- **NEW:** Class-colored bars with icon, name, and total | per-second;
  configurable visible-bar count, Always-Show-Self, realm-name display,
  decimals, and rank numbers
- Works with the protected combat data in 12.0: amounts feed the game's own
  bar-fill and number-formatting display paths with no arithmetic on them,
  and the meter ticks only in combat (fully detaches when idle)

### Mythic+ Timer
- **NEW:** Mythic+ Timer module, a self-contained keystone timer HUD (no
  external WarpDeplete needed). Count-up timer with +3/+2/+1 threshold marks and
  remaining-time labels, aggregate forces bar, per-boss objective list with
  clear times and personal-best deltas, and an authoritative deaths line with a
  class-colored, timestamped hover log
- **NEW:** Personal bests, stores your best time per dungeon and key level,
  shows live per-boss and overall splits during the run, and previews PB targets
  during the starting countdown
- **NEW:** Challenger's Peril aware, recomputes the +3/+2/+1 cutoffs when the
  affix is active
- **NEW:** Enemy overlay, optional per-mob forces count on enemy tooltips and a
  per-pull % on nameplates (folds in and replaces the standalone WarpDeplete+
  overlay; decoupled from the external addon)
- **NEW:** Quality of life, auto-inserts your keystone at the font of power,
  hides Blizzard's objective tracker during a key (combat-safe), and can post
  each boss split time to party chat
- **NEW:** Fully themable, LSM font and bar texture, configurable colors with
  accent/custom toggles, six-tab config page (/kes mt), /kes edit repositioning,
  and a Rookery +12 live preview
- Works with the protected combat data in 12.0: aggregate forces and death
  count use plain math where the game allows it, per-enemy and per-unit
  tooltip forces are guarded, and the timer ticks only during a run and
  fully detaches when idle

### Advanced Debuffs
- **NEW:** Advanced Debuffs module, bar-based dispellable-debuff display with
  built-in cooldown swipe, native countdown text, per-dispel-type border color,
  and a per-type atlas overlay (Magic / Curse / Poison / Disease / Enrage /
  Bleed). Subsumes the older Boss Debuffs module; existing settings migrate
  automatically on first load
- **NEW:** Encounter-aura support, works on boss debuffs whose details are
  protected in 12.0+. Built to work with the protected combat data, so
  dispel type and countdown render correctly even when the raw aura
  information is hidden from addons
- **NEW:** Border Color Mode toggle, pick between dispel-type-driven border
  (Magic = blue, Curse = purple, Poison = green, Disease = orange, etc.) or a
  fixed user color
- **NEW:** Filtering, Show My Debuffs Only and per-type include/exclude.
  Blocklist by spell ID for unhelpful one-offs (e.g. Curse-of-Tongues spam)
- **NEW:** Element Positions card, adjust timer text and stack count placement
  independently of the icon
- Icon size slider headroom raised so larger icon configurations behave
  correctly at the upper end of the range

### External and Defensive Buffs
- **NEW:** External and Defensive Buffs module, displays external defensive
  cooldowns cast onto you (Pain Suppression, Ironbark, Blessing of Sacrifice,
  etc.) with built-in cooldown swipe, native countdown text, configurable glow
  per cast, and an optional Test sound when an external lands. Curated list of
  common externals + an Include Defensives toggle for your own ones
- **NEW:** BigWigs glow integration, when BigWigs flags an incoming raid hit,
  the matching defensive aura on your bar lights up
- **NEW:** Sound Test button, auditions the currently-selected Test sound from
  the GUI without waiting for a real cast

### Character Panel
- **NEW:** Character Panel module, replaces and expands the older Missing
  Enchants/Gems module. Adds per-slot item level, enchant labels, gem icons,
  item-track letters (M/H/C/V/A), an interactive Gem Socket Helper, a decimal
  character-pane item level, race text + faction icon on the name line, and an
  inspect-frame overlay that mirrors all of it onto other players. The module
  was renamed internally; settings you previously customized under the old
  module will fall back to defaults
- **NEW:** Per-slot item level on every equipped slot (player and inspect). On
  the player's own panel the value reads the item's actual current level, so
  heirlooms and level-scaled gear match the tooltip exactly (no more
  templated readings like 371 on an item that's actually 71)
- **NEW:** Decimal item level, the character-stats item level shows two decimals
  (e.g. 642.38). Optional, lives on the Display card
- **NEW:** Per-slot enchant labels, short stat nicknames (e.g. "Crit%+", "Mast",
  "Speed"). Crafted enchants strip their trailing quality-atlas markup. Missing
  enchants render as a single red "No Enchant" line on the same slot anchor
- **NEW:** Missing-gem cue, empty gem sockets render as a red socket icon inline
  with the gem strip, replacing the older "No Gem" text line so the cue sits
  naturally beside any filled gems
- **NEW:** Item-track indicators, single-letter overlays on each slot for the
  gear track (M for Myth, H for Hero, C for Champion, V for Veteran, A for
  Adventurer)
- **NEW:** Gem Socket Helper (player only), hovering an empty socket pops a list
  of compatible gems from your bags; clicking a gem sockets it directly.
  Multi-socketed items now target the correct socket position (the prior
  implementation could send the click to the wrong socket on items with mixed
  filled/empty rows)
- **NEW:** Inspect frame support, same-zone inspects render the same overlays on
  Blizzard's Inspect frame, including a 2-decimal **inspect** average item level
  (Blizzard's Inspect frame shows none natively). The render is bound to
  inspect-open and driven by a per-item async load queue, so gemmed sockets
  resolve without you having to hover the slot, and idle inspect frames don't
  accumulate background work
- **NEW:** Auto-disable for BetterCharacterPanel, if BCP is loaded on enable,
  KitnEssentials disables it for the current character and chat-prompts a
  /reload. The two would double-render every overlay otherwise; BCP's
  feature set is now covered here and then some
- All overlays are on by default on a fresh install with tuned font sizes, so
  the panel works without opening the GUI first

### Totem Tracker
- **NEW:** Totem Tracker (Shaman-only), bar-based active-totem display with
  per-totem name, remaining-time text, and a per-button destroy button.
  Configurable row height, button spacing, and timer-text visibility;
  Edit Mode integrated for repositioning, with the same GUI preview button
  the other tracker modules use. Silent no-op for non-Shaman characters;
  combat-safe, destroy buttons hide in lockdown rather than erroring

### WindTools Game Bar
- **NEW:** WindTools Game Bar hider, opt-in toggle to hide WindTools' Game Bar
  without unloading WindTools

### Focus & Target Castbar
- Kick-ready highlight uses the cast-type (interruptable) color instead of
  falling back to a generic state
- Mid-cast interruptibility flips (boss / immunity windows) now correctly
  re-route through the kick indicator so the bar reflects the new state
- The kick cooldown indicator now tracks the interrupt's actual cooldown
  directly and stays accurate across spec/talent changes, with no
  per-frame polling
- Bar color refreshes as soon as you change a theme or color setting in
  the GUI
- **NEW:** Important-spell glow (Focus), the focus castbar can glow on casts
  Blizzard flags as important (lethal-if-not-interrupted). Pick the glow style
  (Pixel or Autocast) and tune color, line/particle count, frequency, length,
  thickness, scale, and border. Off by default
- **NEW:** Out-of-range dimming (Focus), optionally fade the focus castbar when
  your interrupt is out of range of the focus, so a glance tells you whether you
  can kick. Range is measured against your spec's real interrupt spell. Off by
  default
- **NEW:** Ignore Friendly Focus, optionally hide the focus castbar entirely for
  a focus you can't attack

### Death Notifications
- **NEW:** Focus-death voice reminder, when your focus dies while you're in
  combat, an optional Text-to-Speech line plays (default "Focus Dead") so you
  know to retarget without watching the frame. Off by default; toggle and edit
  the spoken text on the Death Notifications page

### WarpDeplete+
- A Hunter's Feign Death is no longer counted as a death by the death tracker
  (your own or a party member's)
- The standalone WarpDeplete+ overlay module has been retired; its forces
  tracking and enemy-overlay features are now built into the Mythic+ Timer
  module above

### Raid Notifications
- "BONUS ROLLS MISSING" no longer reappears after a mid-key /reload inside an
  active keystone, and the Reset Boss reminder no longer briefly fires during
  combat

### Position Controller
- **NEW:** SkironCooldownManager support, Player and Target frames auto-anchor
  beside whichever cooldown manager is loaded (SkironCooldownManager or
  Ayije_CDM), no manual configuration needed
- **NEW:** ElvUI mover write-through, positions are written through ElvUI's
  mover system instead of being placed directly, so placements survive
  /reload and zone changes without ElvUI reverting them
- Position Controller GUI rebuilt: Player/Target cards collapsed to Enable + X/Y
  offset (active CDM resolves the parent), Focus/Pet keep the full anchor
  picker, Ignore Healer Specs lifted into the master card

### Spell Alerts
- **NEW:** Per-spec toggles for every class, opt individual specs in or out of
  the proc-flash overlay via a 4-column class/spec grid. Keyed by global spec ID
  so selections survive talent/class swaps
- Opacity slider moved above the spec grid for quicker access

### Pixel-Perfect Rendering
- X/Y offset sliders now move every positioned frame by exactly one physical
  pixel per click at perfect UI scale (1440p / 1080p / 720p). The prior snap
  math used the wrong divisor, producing a buggy grid where some integer slider
  clicks visibly didn't move the frame
- Pixel snapping is now always-on for every frame the addon positions, and
  the per-module "Snap to Pixel Grid" toggle has been removed from every
  position card. At perfect UI scale the snap does nothing to integer
  offsets; off-grid frames (e.g. anchored to ElvUI panels at fractional
  positions) are corrected automatically
- 1px icon and frame borders now stay crisp through UI-scale changes, the border
  textures resnap when the screen size or scale changes

### Healer Utilities
- **NEW:** Healer Utilities, a dedicated sidebar section gathering
  healer-specific tools. Healer Mana moved here, and Dispel on Cursor is now
  reachable from this section too (same settings as the Cursor Effects page)

### Innervate Tracker
- **NEW:** Innervate Tracker, shows an icon + countdown while Innervate is
  active on you, with a configurable label ("FREE" by default), glow, and
  alert sound. Because Innervate's buff is hidden in 12.0, it's detected by
  watching your spec's heal spells drop to zero mana cost. Healer-capable
  classes only (Druid, Paladin, Priest, Shaman, Monk, Evoker); position via
  Edit Mode

### Maintenance Tracker
- **NEW:** Maintenance Tracker, one icon per key maintenance buff showing how
  many group members currently have it and the lowest remaining duration across
  them, color-coded by urgency (green, amber, then red as it runs low).
  Spec-aware:
  Atonement (Discipline Priest), Renewing + Enveloping Mist (Mistweaver Monk),
  Rejuvenation incl. Germination (Restoration Druid), Riptide (Restoration
  Shaman), Echo (Preservation Evoker). Multi-spell specs render side-by-side
  with a configurable growth direction. Adjustable urgency thresholds/colors,
  font, and count size; editable position with a GUI preview

### Dispel Glow
- **NEW:** Dispel Glow, highlights ElvUI party/raid/tank frames with a
  colored border + top fade whenever a dispellable debuff is present,
  including dungeon-mechanic debuffs a normal debuff display can't see.
  Border color follows your dispel-type palette; border thickness is
  adjustable. Requires ElvUI
- The Dispel Type Colors palette is now shared between Advanced Debuffs and
  Dispel Glow, edit it from either page and both update

### Healer Mana
- Delve companion NPCs (Valeera Sanguinar and similar) were being tracked as
  healers, they report a healer role but have a token 1-point mana pool, so the
  bar rendered at a meaningless percent. Non-player units now must have a real
  mana pool to be picked up; player healers pass through across disconnects, and
  legitimate mana-using NPC followers (e.g. Cylestia in follower dungeons) still
  track normally
- Mana percentage failed to render inside delves. Blizzard restricts
  party-member power queries there, so the reading now goes straight to the
  display text instead of through addon math, and the underlying value renders
  correctly

### Dungeon Timers
- Text-mode entries now show the spell icon inline as a prefix on the label
- Phase-bar audio: cleaned up sound-cue triggering on phase transitions so cues
  don't stack on rapid threshold crossings

### Font Outlines
- **NEW:** Slug and Outline Slug outline picks added to every module's Font
  Outline dropdown. Both engage Blizzard's vector glyph renderer (mathematically
  pixel-stable text), eliminating sub-pixel rasterization variance that bitmap
  rendering otherwise produces. Outline Slug is the recommended pick if you want
  crisp text at every screen position
- Soft outline rendering improved, text rendered with the "Soft" pick now
  uses the vector glyph renderer internally for both the main text and all
  8 shadow copies, reducing the halo-edge variance that was visible at
  certain screen positions

### Automation
- **NEW:** Auto-accept resurrection, automatically accepts incoming resurrection
  requests when you're out of combat. Sender guard hardened to ignore requests
  with no resurrector identity
- Auction House Filter folded into the Automation tab, its three toggles
  (expansion filter, search auto-focus, craft orders filter) now live alongside
  the other auto-accept / auto-turn-in / auto-resurrection options

### Ready Check Consumables
- Smarter flask picker, when you have multiple flask buffs active, ready-check
  icons now resolve to the highest-tier one rather than the first match

### Focus Marker
- **NEW:** No Overwrite option, uses the game's newer marker syntax in the
  generated macro so your marker only lands on an unmarked target instead
  of overwriting another player's icon. On by default; the macro's
  anti-toggle clear line is skipped in this mode so it can't wipe an
  existing marker first

### Tags
- **NEW:** `kes:mana:percent` tag, shows the unit's mana % below 100, hidden
  at full mana

### Sidebar
- Section labels relabeled for clarity: "Combat Utilities", "General
  Utilities", "Dungeon & Party Utilities". Module entries renamed too: Aura
  Debuffs is now "Advanced Debuffs", Aura Externals is now "External and
  Defensive Buffs"
- Auction House Filter sidebar entry removed (its toggles now live in the
  Automation tab)

### System Optimization
- Recommended graphics preset reworked to a "high world, low raid" profile, the
  open world now stays at high quality and only **raids & battlegrounds** drop
  to performance settings, instead of lowering quality everywhere
- **NEW:** Raid & BG Graphics card, a separate recommended profile (shadows,
  SSAO, particles, depth/compute effects, view distance, etc.) that applies only
  inside raids and battlegrounds via Blizzard's separate-raid-settings toggle
- **NEW:** an extra tweaks card: camera field of view (90°), max camera zoom,
  nameplate stacking and overlap, minimum world-text size, and disabling
  auto-push-spells-to-actionbar
- **NEW:** Expanded FPS limits (max FPS, loading-screen FPS cap, higher
  background FPS) and cosmetic toggles (screen-flash override, camera & UI
  shake)
- View Distance & Detail rows merged into the Base Graphics Quality card; Spell
  Queue Window (180 ms) retained
- If you'd optimized previously, the panel will flag the new recommendations,
  click *Optimize All* again to adopt them (your original values stay restorable
  via Revert)

### Recuperate
- Reduced idle CPU: a redundant dead-state check was being re-evaluated on
  every player health change; the button still hides while you're dead
  through its existing health-based fade

### Shared Media
- Added the "Details! Slash" status bar texture and a "Gun1" alert sound to the
  shared media options (selectable anywhere KitnEssentials offers a bar texture
  or sound dropdown)

### Bloodlust Tracker
- The Bloodlust Tracker module has been removed

### Hide ActionBars
- The Hide ActionBars module has been removed

---

## v2.0.1

### Automation
- **NEW:** Auto Voidcores: Gold: automatically accepts and completes the
  weekly Nebulous Voidcores: Gold quest from Decimus end-to-end, even when
  general auto-accept/turn-in is off. Honors the same Pause-modifier
  (Shift/Ctrl/Alt/None) as the other quest automation toggles

### Ready Check Consumables
- Added Impossible Royal Roast / Royal Roast to the food buff detection
  table; the non-Hearty variants were missing, so eating them registered as
  no-food on the ready-check icons

### Home Page
- Active Profile row moved into the top greeting card alongside
  Version/Author/Credit; the standalone Profile card and its redundant
  Character/Realm line have been removed. Slimmer top-of-page layout without
  losing the profile-name display

---

## v2.0.0

### Dungeon Timers
- **NEW:** Curated dungeon ability timer system: every mechanic across all 8
  supported dungeons is hand-tuned with deliberate cast and channel
  durations, displayed as a bar or text alert with a clear role tag (tank /
  heal / mechanic / kick / move / other). No per-trigger upkeep, no
  import/export workflow, install and play
- **NEW:** Phase tracker: countdown text for HP%-driven boss transitions
  (Gemellus 50%, Crawth 75% / 45%, Commander Kroluk 66% / 33%). Shows a
  lead-in countdown in the seconds before a phase swap, then flashes "Phase
  Transitioned" briefly when the threshold is crossed, without ever reading
  the boss's protected health value
- **NEW:** Role-based filtering: every curated spell is tagged with which
  player role(s) should see it (tank / heal / mechanic / kick / move /
  other), configurable via per-spell role overrides in the dungeon page.
  Falls back to always showing damage-role spells when passive role
  detection isn't available
- **NEW:** Boss absorb shield bars: for encounters with a curated shield
  entry, spawns a dedicated bar that tracks the absorb's remaining
  percentage and scales with your Mythic+ keystone level
- **NEW:** Post-cast bars: for abilities where the dangerous window is after
  the cast (ground effects, dispatched adds), the bar continues for a
  configurable duration after the cast finishes instead of vanishing on
  completion
- **NEW:** Spawn-on-message bars: for abilities BigWigs announces as a
  message rather than a timer, the curated entry can opt into spawning a
  bar on that message with a curator-supplied duration
- **NEW:** Phantom follow-up bars: for abilities where one cast triggers a
  delayed secondary effect, a second bar spawns automatically when the
  parent's cast resolves
- **NEW:** Per-spell display overrides: switch any spell between bar and
  text mode, adjust show-at-seconds, time offset, decimal threshold, color,
  on-show / on-hide sound, and custom display label, all independently from
  the module-wide defaults
- **NEW:** Curated display-text preset chips: 15 hand-picked label/color
  combinations (ADD, AMP, AOE, CLEAR, DANCE, DODGE, FEET, FRONTAL, HIDE,
  MOVE, PULL, SOAK, SPREAD, STACK, TANK HIT) plus a hidden VULN preset, all
  selectable from a chip grid in the spell detail pane. Color-only aliases
  inherit color from the canonical preset without overwriting the curator's
  text
- **NEW:** Reset Overrides card: per-dungeon Reset rows plus a "Reset All
  Dungeons" master that wipes every user-customized spell/phase override
  back to curated defaults in one click
- **NEW:** Boss death "hold" behavior: when a boss is killed mid-cast,
  in-progress bars are held at their current value rather than abruptly
  snapped to zero
- Bundled sound cues: 33 mechanic-matched voice cues ("Drop", "Spread",
  "Stack", "Intermission", etc.) pre-assigned to every curated spell and
  phase; per-spell and per-phase dropdowns offer the full sound library plus
  a master mute toggle and sound channel dropdown on the General page
- The old trigger-based editor has been retired; existing configurations
  are cleaned up automatically on first load

### Soft Outline
- Bars and overlays using soft-outline text could leave "ghost shadow"
  silhouettes visible on hidden elements. Hidden or fully transparent elements
  now correctly hide their shadows too

### Ready Check Consumables
- Distinct food buff detection for the recently-deduplicated Blooming Feast,
  Hearty Blooming Feast, and Champion's Bento. Blizzard split these consumables
  onto separate buffs, so food detection now correctly identifies which feast
  each player ate

### GUI
- Dragging the settings window or an edit-mode handle now starts from the
  point you clicked instead of jumping to the frame's anchor

---

## v1.22.0

### Raid Notifications
- **NEW:** Bonus Rolls Missing: shows "BONUS ROLLS MISSING" while inside one
  of the 8 seasonal Mythic+ dungeons or 3 seasonal raids and your Nebulous
  Voidcore is below the seasonal cap. Hides automatically during combat,
  when an M+ keystone activates, when you cap, and when you leave the
  seasonal zones. Per-alert toggle in the GUI (default on); skips characters
  who haven't yet engaged with the currency system

### Class Status Texts
- **NEW:** Wrong Pet warning, Demonology Warlock only. Shows "WRONG PET" in
  orange when a pet other than the Felguard is summoned (Imp, Voidwalker,
  Felhunter, Sayaad). Priority above the existing Dead and Passive warnings,
  since fixing the wrong pet supersedes reviving it. Configurable text and
  color in the Pet Status sub-tab
- No Movement Alert: Warlock Demonic Circle: Teleport label changed from
  "CIRCLE" to "PORT" for clarity (the alert fires on the teleport, not the
  circle placement)

### Automation
- **NEW:** Auto-Confirm Loot Roll Popup: auto-dismisses the Need / Greed /
  Disenchant confirmation dialog so a single Roll click commits the action
- **NEW:** Housing Item Auto-Roll: auto-passes (or auto-needs, configurable)
  on housing items detected via item class. Dismisses any resulting confirm
  popup automatically
- **NEW:** Confirm Bonus Rolls: adds a confirmation dialog before the M+
  end-of-dungeon and raid bonus roll commits, preventing accidental clicks.
  The popup shows your active loot spec inline (icon + class-colored name)
  so you can verify before committing

### Ready Check Consumables
- **NEW:** Warlock Soulstone slot pulses a yellow pixel-glow when the spell
  is off cooldown but no group member currently has a Soulstone, a visible
  "go cast it" nudge. Stops once Soulstone is applied
- **NEW:** Warlock Healthstone slot is now clickable; left-click out of
  combat casts Create Soulwell. Non-Warlocks see no clickable behavior

### Time Spiral Tracker
- Countdown text always shows 1 decimal place. Previously switched to
  whole-second mode under 10 seconds, which produced awkward "10.5 → 10"
  jumps during the first half-second of the 10.5s buff

---

## v1.21.0

### Ready Check Consumables
- **NEW:** Warlock Soulstone slot now auto-targets a healer. Click priority:
  your current target (if friendly) > the healer who currently has your
  Soulstone aura > the first living healer in your group > mouseover/target/
  self fallback chain
- Once you Soulstone a specific healer, the slot remembers them and
  re-targets them on every subsequent click, even after the buff is
  consumed on death, until they leave the group or you manually pick someone
  else
- To switch healers manually: click on the new healer to make them your
  target, then click the Soulstone icon. The cast goes to your manual pick
  and the sticky cache updates so the new healer auto-receives every cast
  going forward

### Focus Castbar
- **NEW:** Raid Marker: shows the focus target's raid marker icon (Skull,
  Cross, etc.) next to the cast bar when they're casting. Configurable
  anchor (Left/Center/Right), size, and X/Y offsets in a new "Raid Marker"
  card. Per-card "Show Raid Marker" toggle (default on) disables the marker
  without affecting the rest of the focus bar

### Raid Notifications
- **NEW:** Bench Alert: shows "BENCHED" with a hearthstone icon when sitting
  in subgroup 7 or 8 of a Mythic raid (the conventional bench groups).
  Per-alert toggle in the GUI (default on); hides automatically when you're
  moved off the bench, the raid leader switches difficulty off Mythic, you
  leave the raid group, or you zone out of the instance

### Healer Mana Tracker
- **NEW:** OFFLINE display state: when the party healer disconnects, the row
  stays visible with grayed text reading "OFFLINE" and a dimmed icon,
  instead of vanishing entirely. Reconnect restores the live mana %
  automatically on the next tick
- Cross-realm Discipline vs Holy priest icons now resolve correctly.
  Previously defaulted to the Disc icon for any cross-realm priest healer
  because spec data wasn't available without a manual inspect

### Castbar (Focus / Target)
- "Interrupted by `<name>`" text now resolves correctly for warlock pet
  kicks (Felhunter Spell Lock, Felguard Axe Toss) and any non-player
  interrupter. Previously degraded to a bare "Interrupted" with no name
  attribution. Works in non-restricted contexts (open world / quest mobs);
  in M+ / raids / rated PvP, Blizzard keeps the interrupter's identity
  private server-side and the bar falls back to "Interrupted"

### Cursor Circle
- GCD ring color no longer briefly flashes uncolored when the texture refreshes

### Hide Bars
- Disabling Hide Bars no longer wipes your saved keybind. Toggle off, toggle on,
  your hotkey still works without re-entering it in the GUI

### Dragon Riding
- Toggling Dragon Riding off then on used to stack a duplicate set of frame
  hooks each cycle. After 3 toggles, every mount-up was running
  speed/vigor/second wind work 4 times over with 4 concurrent timers competing.
  This now installs exactly once per session

### Missing Enchants
- Equipment-change updates no longer die after toggling Missing Enchants off
  then on. The slot warning text now refreshes on gear swap as expected without
  needing a reload

### Dispel Cursor
- Toggling Dispel Cursor off then on no longer leaves the cursor text frame
  visible-but-frozen with no cursor-follow or cooldown numbers. Full
  functionality now restores on re-enable without a reload

### Automation
- The master Enable toggle now actually disables every behavior. Previously,
  flipping it off only stopped one internal check while every other behavior
  (hide toasts, hide zone text, auto-sell, auto-repair, auto-quest, auto-decline
  duels, skip cinematics, etc.) silently kept firing until reload
- Auto Role Check and Auto Fill DELETE sub-toggles now respect runtime
  changes; flipping them off mid-session immediately suppresses the
  behavior, where previously they were only checked at install time

### Position Controller
- Disabling the master "Enable Position Controller" toggle now prompts for
  a reload. Behavior is suppressed immediately on disable, but re-enabling
  does not prompt, it's a clean path

### Hunter's Mark Warning
- Edit Mode label renamed from "Hunter's Mark" to "Hunter's Mark Warning",
  clearer when browsing modules in the Edit Mode panel

### Dungeon Timers
- **Restored:** Quick Preset card on every trigger's Display tab, pick from
  14 color-coded labels (ADD, AMP, AOE, DODGE, FEET, FRONTAL, HIDE, KICK,
  PULL, SOAK, SPREAD, STACK, TANK HIT) and the dropdown stamps a consistent
  label and color onto the trigger so styling stays uniform across
  dungeons. Detected automatically on render, if the trigger already
  matches a preset the dropdown shows it, otherwise it shows "None
  (Custom)" and edits stay non-destructive
- **NEW:** Hover-tooltip FAQ on the Message Filter input and Match dropdown,
  explains the three Match modes (Contains, Exact Match, Pattern) with
  examples, plus the recipe for filtering out an in-progress cast wrapper
  when a spell has both a countdown bar and a cast-duration bar that share
  the same Spell ID

### Interrupt Tracker
- Party member specs now populate automatically without an explicit
  inspect, and there's no inspect contention with other addons (Details,
  inspect tools, etc.)

---

## v1.20.0

### Dungeon Timers
- **NEW:** Spell browser updates results live as you type, no more clicking
  through pages to find what you typed
- **NEW:** "No Timer Selected" placeholder card now shown on every sub-tab
  (Trigger / Display / Load / Actions) when nothing is selected, instead of
  a blank panel
- General page dungeon list now sorted alphabetically to match the sidebar
  order
- Master Enable toggle now prompts for a reload when toggled and grays out
  all sections and sub-tab buttons immediately so you don't accidentally
  edit while the module is off
- Sub-tab clicks (Trigger / Display / Load / Actions) are now properly
  disabled when the module is off, was just visually grayed before
- Trigger Enable toggle now applies immediately (no need to click another
  timer to see the preview update)
- Switching trigger types in the dropdown no longer flashes a stale bar
  before the new type renders
- Disabled triggers in the timer list are now visibly grayed instead of
  looking the same as enabled ones
- Trigger note grammar tightened, the "Trigger" tab said "Click +" instead
  of "Click New" with an inconsistent comma vs. the other three tabs
- Switching between dungeons no longer leaves the previous dungeon's
  preview bars ticking in the background, a sharp drop in CPU when
  navigating across dungeon panels
- Bar fill animation no longer redraws every frame when the change wouldn't
  move the bar by even one pixel, same smoothness, less CPU
- BigWigs encounter timers no longer overwrite a still-extending
  in-progress bar from the same trigger; the new bar defers until the
  extension naturally expires
- Bar / Texts settings sliders no longer fire a stray callback when their
  min/max values are reconfigured
- Selecting a timer entry in the list is now noticeably lighter on memory
  and CPU

### Ready Check Consumables
- With two 1H weapons, applying oil to the off-hand no longer lit up the
  main-hand slot too. The detection logic was tripping a gotcha that made the
  main-hand slot mirror the off-hand state when the main-hand was unenchanted

### Interrupt Tracker
- Cooling preview bars now skip redraws when the bar wouldn't visibly move
- No longer runs background updates when no bars are active, so it costs
  nothing per frame while idle

### Combat Timer
- No longer runs background updates when not running, so it costs nothing
  per frame out of combat with no preview

### Cursor Circle / Dispel Cursor
- Per-frame position work skips when the cursor is stationary, these were
  the largest single source of idle CPU usage

### Time Spiral / Range Display
- Timer text and range text skip the redraw when the displayed string is
  identical to the prior tick

### Castbar (Focus / Target) and Dungeon Casts
- Throttled from 10 Hz to 30 FPS so every decimal tick in the 0.9 to 0.1
  final-second window is visible

### Soft Outline
- Shadows on wide left/right-justified text no longer ghost in the opposite
  corner when the text sits in a stretched container
- Fade-in/out animations no longer break when multiple soft-outlined text
  elements are on screen at once
- Eliminates a rare crash from rapid fade transitions on soft-outline text

### Raid Notifications
- Clears its preview state on disable so re-enabling doesn't show a stale
  preview

### GUI
- Theme switching now properly refreshes pool-reused cards and widgets
  (some cached cards previously kept the old palette until reload)
- Resize-grip on the GUI window no longer spazzes when clicked rapidly
- Navigating between sections no longer needlessly re-triggers every
  module's preview
- Switching between module pages reuses the page's widgets instead of
  building them fresh, so pages open noticeably faster

### Profiler
- **NEW:** In-game CPU and memory profiler (`/kes profiler`) with named
  snapshots, top-function deltas, and per-walk diffing. Useful for
  diagnosing performance regressions
- Measurement accuracy improved using Blizzard's newer 12.0 profiling data

---

## v1.19.0

### GUI
- **NEW:** Refreshed settings panel: bigger default window, full-width tabs
  across the top, and a sidebar that no longer squishes when you open a
  Dungeon Timer page
- **NEW:** Snap to Pixel Grid toggle now sits inline next to the Strata
  dropdown in every Position card with a short "ON for crisper text / OFF
  for precise positioning" hint
- Card 1 across modules trimmed to Enable + a one-line Note. Format/Display
  options moved into a dedicated card between Position and Font (Battle
  Res, Combat Timer, etc.)
- Several module pages reorganized for breathing room, notably Boss
  Debuffs, Combat Cross, Prescience Tracker, Ready Check Consumables, CVars
  Nameplates, and Great Vault Alert

### Dungeon Timers
- Settings now split into three sub-pages: Bars / Texts / General, instead
  of one tall scroll

### Skyriding UI
- The bars and Whirling Surge icon now center as a single visual unit;
  previously, setting Position XOffset = 0 centered just the bars while the
  icon hung off to one side

### Missing Enchants/Gems
- **NEW:** Master Enable toggle on Card 1, with the existing per-feature
  toggles (gem sockets, enchants, BetterCharacterPanel skip) moved into a
  General Settings card so individual checks can be turned off without
  disabling the whole module

### WarpDeplete+
- The standalone Instance Reset Announcer module is now folded into
  WarpDeplete+'s settings, same toggle and editable message, one less
  sidebar entry. Existing settings migrate automatically on first reload

### Profiles
- Switching profiles via the Profiles tab no longer leaves modules in a
  broken state; modules with active previews, partial color edits, or
  new-since-last-version settings all survive the switch cleanly
- Profiles auto-repair on load: saved font names that no longer resolve
  (e.g. a font-providing addon was uninstalled) reset to the project
  default, and settings added in newer versions get filled in for older
  saved profiles

---

## v1.18.0

### Position Controller (new module, replaces Racials Anchor)
- **NEW:** Anchors ElvUI Player / Target / Focus / Pet frames to other
  frames (the Essential Cooldown Viewer by default), with a per-frame
  chooser for the parent target and per-frame anchor + offset overrides.
  Includes a Focus frame option
- **NEW:** Live status indicator on the top card: green when ElvUI is
  loaded, yellow when the standalone ElvUI_Anchor addon is detected (yields
  to it to avoid two layers competing), red when ElvUI is missing
- **NEW:** Ignore Healer Specs toggle (default on): anchoring no-ops on
  healer specs so ElvUI's profile positions take back over for healing
  layouts
- **NEW:** CDM Racials Anchor section consolidated into this module, fully
  independent of the master toggle. Live pet-status indicator (green when a
  pet bar is visible, red when not). Supports both ElvUI and Unhalted Unit
  Frames pet bars
- One-time migration carries the previous Racials Anchor settings (anchor
  points, offsets, pet bar offset) into the new CDM Racials section on
  first login

### Spell Alert Opacity (new module)
- **NEW:** Per-spec toggle for Blizzard's spell activation overlay (proc
  flashes), with each spec's icon rendered inline before its name. Useful
  for silencing proc flashes on tank/healer specs that don't need them
- **NEW:** Opacity slider so the flashes can be dimmed without hiding them
  entirely

### Missing Enchants/Gems
- Equipment-change updates now collapse rapid swaps into a single debounced
  update, instead of running a full re-scan on every gear change. Also
  removed a duplicate handler that fired alongside it
- Disabling the module now restores the Blizzard character-panel background
  textures it hid, instead of leaving the model scene blank until reload

### World Map
- Map scale callbacks now properly unregister when the module is disabled
  or the Scale toggle is turned off, instead of staying registered doing
  nothing

### Combat Resurrection
- Frame width is now sized correctly on first apply; the timer and charge
  text used to render too narrow until something forced a re-size (e.g.
  opening Edit Mode twice)

### Skyriding UI
- Speed text now centers over the visible bars + surge icon extent, not
  just the bars; when the icon is on the left or right of the bar block,
  the text shifts so it stays visually centered over the whole module

### GUI
- New reusable sub-tab widget: Castbars, Evoker Suite, Macro Builders, and
  Class Status Texts now share a single tab implementation. Tabs span the
  full content width on each page, and an end-of-frame click debounce
  prevents the rapid-click render race that previously affected Evoker
  Suite
- Copy Anything module removed, the QoL sidebar was getting long and the
  feature wasn't widely used

---

## v1.17.0

### Death Notifications (new module)
- **NEW:** On-screen alerts when party/raid members or your focus target
  dies. Lives under the Dungeons section in the sidebar, active in 5-man
  dungeons by default with an opt-in toggle for raids
- **NEW:** Party/raid death messages render the dying player's name in
  their class color with a high-resolution circular class portrait next to
  it (Custom Nicknames apply automatically, a nicknamed party member shows
  their nickname instead of character name). Configurable text format with
  a `%name` placeholder
- **NEW:** Focus death gets its own configurable text + color (defaults to
  "FOCUS DIED" in red)
- **NEW:** Soft-outline shadow rendering, smooth alpha fade-out at end of
  duration, throttled to 4 party deaths per 10s so a wipe doesn't spam the
  screen
- Standard KE config surface: Behavior toggles (per-context activation,
  class color, class icon, format), Font Settings, Display (duration /
  spacing / grow direction), Position card with Snap to Pixel Grid

### Skyriding UI
- **NEW:** Reworked pill rendering: each charge has a 1px outset border
  that overlaps cleanly with adjacent pills for sharp shared dividers; pill
  background is a darkened version of the bar color so empty/recharging
  pills read as "dark <color>" instead of translucent black over the world
- **NEW:** Whirling Surge converted from a third bar row to a square icon
  with cooldown sweep and countdown text, sits to the side of the bars
  (configurable left/right), auto-sizes to match the bar block height or
  accepts a manual 16-64px override
- **NEW:** Behavior card with six toggles: Hide When Grounded, Hide When
  Full, Use Thrill Color, Show Second Wind, Flip Bar Order, Show Speed Text
- Recharging vigor pill no longer uses a special "lighter" color; partial
  fill against the dark background reads as the recharging state naturally
- Colors card collapsed to a 1x3 layout; orphan color entries removed
- Card order updated: Enable, Behavior, Size, Colors, Surge Icon, Position
- Default colors changed: pink Vigor and light cyan Second Wind; default
  Bar Height bumped to 16; Thrill color override defaults off

### Pixel-Perfect Rendering
- **NEW:** Per-module Snap to Pixel Grid checkbox in the Position card,
  fixes soft-outline halos when frames anchor to ElvUI panels at sub-pixel
  screen positions. Default OFF preserves precise integer-offset slider
  behavior; flip ON once positioned. Available on Combat Timer, Battle Res,
  Combat Texts, Range Display, Combat Potion Ready, Class Status Texts
  (Stance / Pet Status), Raid Notifications, Enemy Counter, and Healer Mana
- 1px borders across the skinning suite (Action Bars, Micro Menu, Auras,
  Battle.net, Tooltips, Details Backdrop) and standalone modules (Dungeon
  Timers, Dungeon Casts, Vantus Rune, World Map search box, Disintegrate
  tick width, Ebon Might Tracker border, Skyriding UI pills) are now crisp
  at any UI scale
- Right-anchored frame edges (the Combat Timer's right bracket, Range
  Display, Enemy Counter, Action Bars column positioning) now land on exact
  pixels, eliminating residual halos at non-1.0 UI scales

### Range Display
- Now shows `28+` (or whatever cap your class has) instead of just `28`
  when the target is beyond the addon's longest available range check,
  typically opposite-faction players or hostile NPCs where hostile spell
  ranges cap at ~25-40y depending on class/spec. The `+` indicates the
  value is a lower bound, not an exact distance

### Combat Timer
- Brackets split into edge-pinned text elements, eliminating the
  right-bracket "shifting" that occurred when digit width changed (9 to 10,
  99 to 100) due to the previous shared layout
- Soft-outline ghost shadows now properly clear when switching the outline
  style to "None" instead of lingering until reload

### Time Spiral Tracker
- Spec-keyed priority list with alt-talent fallbacks: picks the right
  movement spell for your current spec/talent automatically, and handles
  spec changes and talent reconfiguration live without reload
- Multi-spell proc handler preserves the spec-detected spell pick when
  several procs fire in quick succession

### Raid Notifications
- Gateway Usable Reminder now suppresses itself when there's no Warlock in
  the group, and rechecks automatically on roster changes

### Healer Mana
- Settings edits now refresh existing frames in place instead of requiring
  a reload

### Vantus Rune
- Fixed the confirmation popup's withdrawal bar overhanging the popup's
  right edge; bar borders now sit cleanly within the popup background

### GUI
- Position Card row heights tightened (~16px overall); dropdown/slider rows
  reduced from 40 to 36, snap row at 44; snap toggle reordered between
  offsets and strata since it directly affects offset behavior

---

## v1.16.3

### Ebon Might Tracker
- **NEW:** Pandemic Highlight: glow overlay during the last 4s of an Ebon
  Might buff, with 4 selectable glow styles (pixel, autocast, button, proc)
  and a configurable color. Forces the frame visible during the refresh
  window even when *Only Show on Crit* is enabled, so pandemic windows are
  never missed
- **NEW:** Main Stat card with an *Update from Current Stat* button, saves
  your primary stat as the first-cast bootstrap baseline. Auto-saves on
  combat exit and login; the button is a manual fallback for mid-fight
  gear/stat changes. Arcane Intellect is factored out automatically
- Rewrote crit detection: replaced the persisted baseline classifier with a
  30s rolling cast-history window. Crit is now locked at cast time so
  mid-buff stat shifts (trinket procs, AI drop, gear swaps) no longer flip
  the border color partway through a buff
- Dupe detection switched to a live signal driven by the duplicate totem
  state, flips the dupe color the moment the duplicate spawns or expires
  during an active buff, instead of inferring from aura magnitude
- Added Pandemic Color picker; Colors card now lays out as a 2x2 grid
  (Base / Crit / Dupe / Pandemic)

### Kick Tracker
- Removed a Warlock interrupt spell that Blizzard removed from the class in
  12.0.5
- Module is currently non-functional in 12.0.5 due to API changes;
  alternative detection methods are being investigated for a future release

---

## v1.16.2

### Dungeon Casts
- Fixed enemy cast bars silently dropping for every player-targeted hostile
  cast in 12.0. Target names now render correctly for all casts
- Target names for player targets display with their class color
- Long target names truncate cleanly at the region edge instead of
  overlapping the spell name or time column
- Fixed the time text occasionally truncating to "..." at larger font
  sizes; width reservation now measures your configured font, size, and
  outline once per settings change and caches it, so any font combination
  fits without manual tuning

### Focus Castbar / Target Castbar
- Fixed party member name highlighting that was silently broken in 12.0.
  Previously only your own name would ever light up. The castbar now shows
  a single target name (player, party member, or NPC) with class color for
  player targets, more informative than the old highlight-one-of-five
  behavior

### Dungeon Timers
- Fixed stale text warnings firing after a boss died; bars with a Timer
  Offset were being held through boss-disable cleanup even when their
  countdown still had several seconds left. Bars are now only kept alive
  when they're inside their own extension tail, not when the fight ended
  mid-countdown

---

## v1.16.1

### Packaging
- The CurseForge changelog tab now renders headers, bullets, bold, and
  inline code properly. Wago was already displaying this correctly, no
  regression there

---

## v1.16.0

### World Map
- **NEW:** City Map Icons for Silvermoon, Stormwind, and Orgrimmar:
  trainers, innkeepers, portals, vendors, and class-hall teleports. Click an
  icon to set a waypoint
- **NEW:** Icon Style selector (Regular item icons / Small minimap-style
  with glow backdrop)
- **NEW:** "Only Show Trainers for Learned Professions" filter
- Renamed module from "World Map Scaler" to "World Map"

### WarpDeplete+
- **NEW:** Per-mob nameplate % overlay with configurable font, color mode
  (theme/custom), and anchor
- **NEW:** Death log persists across reload within the same M+ key
- Forces tracking now uses Blizzard's 12.0.5 data directly
- Live pull-forces overlay removed; a 12.0.5 restriction blocks it. The
  tooltip and nameplate % displays still work
- Fixed the death tooltip and class-color display for 12.0.5

### Ebon Might Tracker
- Fixed crit/dupe detection breaking in 12.0.5 combat. The tracker now
  learns your baseline value automatically and remembers it across reloads
  instead of relying on a live stat read that stopped working mid-encounter
- **NEW:** Chronowarden apex Dupe proc detection (Spell ID 1259175)
- **NEW:** Automatically rechecks when death, charm, or AFK state changes

### Bloodlust Tracker
- Fixed repeated sound triggers in heavy raid combat; sound now plays once
  by default instead of looping until the bar ends
- Fixed a rare error caused by invalid animation dimensions

### Disintegrate Ticks
- Fixed 12.0.5 tick spacing; tick timing is now calculated from the
  channel's actual duration instead of relying on a haste read that's
  blocked in encounters

---

## v1.15.0

### Healer Mana (new module)
- **NEW:** Shows the party healer's name, mana %, and spec or class icon,
  configurable font, position, color, icon size, and icon type
- **NEW:** "Hide when my spec is a healer" toggle for self-healers
- Custom Nicknames apply automatically to the display
- Preview defers to the real healer when one's in your party

### Instance Reset (new module)
- **NEW:** Announces to party/raid chat when you reset instances,
  configurable message

### Dungeon Timers
- **NEW:** "Load KES Presets" button: imports curated preset triggers for
  the selected dungeon scope (dedup on repeat clicks)
- Reset button now scope-aware, "Reset All Dungeons" or "Reset [Dungeon
  Name]" based on the Dungeon dropdown
- Fixed Export/Import silently dropping triggers after a deleted entry

### Combat
- Protection Paladin Avenger's Shield announce + fade-out restored
- Balance Druid Solar Beam announce via Combat Texts

### GUI
- Fixed single-edit-box dialogs clipping their label (adaptive height,
  mirroring the v1.13.0 confirmation-prompt fix)
- Sidebar sections default to collapsed (except Settings)
- Dungeons sidebar alphabetical

### Core
- 12.0.5 interface support

---

## v1.14.3

### Combat Castbars
- Fixed green kick-ready tick marker wiggling between pixels during enemy
  casts, now stays rock-steady for the life of each cast

---

## v1.14.2

### Combat Castbars (Warlock)
- Fixed Focus/Target castbar sound not muting and bar staying in "kick not
  ready" color after casting Axe Toss on Demonology Warlock with Felguard
  out

---

## v1.14.1

### Ready Check Consumables
- Fixed an error when a ready check started or finished during combat; the
  consumable row now hides cleanly once combat ends

### Combat Castbars (Warlock)
- Fixed castbars showing "kick not ready" color and playing the interrupt
  sound even when a pet kick was available

---

## v1.14.0

### Ready Check Consumables (new module)
- **NEW:** Clickable consumable icon row attached to the ready check popup,
  tracks food, flask, main-hand & off-hand weapon enhancements (oils/
  stones/ammo), augment rune, healthstone, and Warlock Soulstone
- **NEW:** Click-to-use icons that are safe to click even in combat
- **NEW:** Context-aware slot visibility: off-hand enhancement hides when
  no OH weapon equipped, healthstone hides when no Warlock in group, class
  slot Warlock-only
- **NEW:** Dual-mode positioning: auto-anchor to the ready check popup for
  non-starters, a screen-anchored fallback for the starter (the game skips
  the popup for whoever initiates), plus a full custom-anchor mode
- **NEW:** Close button for the ready check starter so the icon row can be
  dismissed without waiting for the timeout
- **NEW:** Compatibility toggles: *Use flasks only from raid cauldron*
  (Fleeting variants only) and *Use only unlimited augment rune* (DF/TWW
  unlimited only, with a pixel-glow prompt when the rune is in bags but not
  applied)
- **NEW:** GUI configuration panel under Utilities -> Ready Check
  Consumables with Enable / General / Visible Consumables / Position / Font
  / Colors cards plus a mock ready check preview popup for settings preview

### Combat Potion Ready
- Display Text moved out of the Enable card into a new *Display &
  Visibility* card; three visibility toggles flattened into a single
  3-column row

---

## v1.13.1

### Custom Nicknames
- **NEW:** Unhalted Unit Frames support via the `[kes:nickname]` tag family
- **NEW:** Class color variants `[kes:nickname:color]` and
  `[kes:nickname:color:N]` (N = 1-30) for Unhalted Unit Frames
- **NEW:** `:color:short` / `:color:medium` / `:color:long` named width
  variants for Unhalted Unit Frames
- Available Tags card split into shared block + Unhalted Unit Frames-only
  subsection
- Unhalted Unit Frames path placeholder added to the Note section

### ProfileManager
- Fixed a crash on profile create / switch / copy / rename / reset (root
  cause of "my profile disappeared" reports)

---

## v1.13.0

### Custom Nicknames (new module)
- **NEW:** Map characters (`Name-Realm`) to personal nicknames on ElvUI unit
  frames via a new tag family: `[kes:nickname]`, `[kes:nickname:N]` (1-30),
  and named variants `:short` (6), `:medium` (10), `:long` (20). Falls back
  to the character's name when no nickname is set
- **NEW:** GUI with Add/Update form (Use Current Target helper + realm
  auto-append), saved list grouped by nickname with click-to-edit rows
- **NEW:** Import/Export, Replace-mode toggle paired with Import, Clear All
  danger-zone button
- **NEW:** Live search box with filter-aware count (`N of M`), row flash on
  save/import, disabled Export/Clear All when empty, popup-based error
  surfacing for import failures

### GUI
- Fixed confirmation popups clipping text under the button row when the
  message wrapped past the default dialog height, affects Dungeon Timers'
  *Reset All Triggers* and every other multi-line prompt. Dialog now
  measures the rendered text height and expands only when needed

---

## v1.12.3

### Bloodlust Tracker
- Fixed sound stutter during heavy raid combat; dropped the poll rate and
  added a minimum time between restarts so the loop no longer spams the
  sound engine when the sound channel saturates

### Dungeon Timers
- Fixed an extend-timer overwrite race, a new BigWigs timer arriving
  mid-extension now defers instead of silently hiding the visible extension
- Extended bars are no longer cut short when BigWigs stops its own bars or
  a boss module disables

### Cursor Circle
- Removed 3 non-functional crosshair/heart textures (Crosshair 1, Crosshair
  2, Heart) from the texture dropdown

---

## v1.12.2

### Dungeon Timers
- Fixed bar previews being invisible when the bar group was anchored to
  another addon's frame (for example ElvUI unit frames)
- Unified anchor pattern across Dungeon Timers / Dungeon Casts / Interrupt
  Tracker, identical X/Y offsets now produce identical positions across the
  three modules

### Dungeon Casts / Interrupt Tracker
- Edit mode overlay now wraps just the anchor bar instead of the full
  stack, fixing misalignment with center-based anchor points

---

## v1.12.1

### Dungeon Timers
- **NEW:** 14 color-coded display presets (AOE, DODGE, SOAK, FRONTAL, KICK,
  TANK HIT, etc.), one-click label + color for common warning types
- **NEW:** Full anchor system for bar/text groups: anchor frame type,
  parent frame selection, and strata
- Fixed BigWigs stopping timers that still have extended time remaining
- Fixed pull/break countdown triggering unrelated timers with empty spell
  ID filters
- Fixed position changes not applying until reload
- Fixed bar/text previews ignoring anchor frame setting

### Dungeon Casts
- Fixed cast bar group shifting position when bar count changed, switched
  to the same anchor pattern used by Interrupt Tracker

---

## v1.12.0

### Dungeon Casts (new module)
- **NEW:** Enemy cast bars for M+ nameplates with icon, target text, raid
  icons, bar stacking, and interruptible/shielded status colors. Only
  active in 5-player dungeons

### Dungeon Timers (new module)
- **NEW:** BigWigs-integrated per-dungeon timer system with trigger editor,
  bar/text display groups, role-based load conditions, and spell browser
- **NEW:** Per-trigger display overrides
- **NEW:** Import/Export system, share timer configurations per-dungeon or
  all-at-once. Reset all triggers with confirmation prompt

### GUI
- **NEW:** Section-based previews, opening the GUI only previews modules in
  the active sidebar section (edit mode still shows all)
- **NEW:** Full content-area takeover panels for the dungeon trigger editor
  pages
- **NEW:** Dungeon Timers sidebar entries gray out and stop responding to
  clicks while their module is off, or can be marked always enabled

### Combat Cross / Combat Texts / Core
- Fixed a crash caused by fading frames that contain soft-outline text
  children

### Boss Debuffs
- Fixed an error that could occur when clicking away from the encounter
  exclusion list
- Moved from Encounter Tools to Combat. Encounter Tools section removed

### Interrupt Tracker
- Moved from Combat to Dungeons section
- GUI restructured into Frame Settings and Bar Appearance cards matching
  the Dungeon Casts pattern

### Theme
- Fixed missing theme-change handling in Potion Ready, Enemy Counter, Raid
  Notifications, No Movement Alert, and Stasis Tracker, theme color changes
  now update these modules immediately

### Target Castbar
- Added to the preview system (was missing)

---

## v1.11.0

### Combat Texts
- **NEW:** "No Target" warning: persistent text displayed when in combat
  with no target selected. Debounced to prevent flicker during rapid
  target changes. Disabled by default, configurable text and color
- GUI: "No Target Warning" card with enable toggle, color picker, and text
  input

### Time Spiral
- **NEW:** Countdown timer text overlay on the icon showing remaining proc
  duration with dynamic decimal formatting. Configurable font, size,
  outline, and color
- **NEW:** Infernal Strike added for Demon Hunter
- Improved talent detection reliability
- GUI: Merged "Text Settings" and "Font Settings" into a single "Label
  Text" card. Added "Timer Settings" card for countdown display

### Automation
- **NEW:** Hide all tutorial/helptip popups at load time
- **NEW:** Hold Shift when opening a vendor to bypass auto-sell junk

### Hunter's Mark
- Nameplate tracking now works during combat instead of being completely
  blocked
- Fixed false "missing mark" warnings caused by protected combat data

### Auras Skinning
- Fixed buff icons not being re-styled when buffs are gained or lost, and
  buff rows now re-space live as auras change
- Defensive auras also now re-style live when gained or lost

---

## v1.10.5

### Enemy Counter
- Fixed inaccurate mob count: dead mobs with lingering nameplates are no
  longer counted, and friendly NPCs are excluded

---

## v1.10.4

### WarpDeplete+
- Fixed duplicate death entries in the death log, replaced with
  state-based per-player tracking that clears when a player is alive again
  (battle-rez safe)
- Fixed death names not showing in class color
- Fixed the death count shown in the header not matching the tooltip list.
  The per-death time penalty is now learned automatically (5s below +12,
  15s with Xal'atath's Guile)
- Fixed the pull-forces overlay sometimes disappearing when re-entering
  combat quickly after a drop

### Ebon Might Tracker
- GUI reorganized: Mode dropdown and toggles (Only Show on Crit, Combat
  Only) moved from the Enable card into a separate Display Settings card.
  Color pickers (Base, Crit, Dupe) consolidated to a single horizontal row

---

## v1.10.3

### Ebon Might Tracker (new module)
- **NEW:** Augmentation Evoker tracker: shows active Ebon Might duration
  with crit and duplicate-cast detection
- **NEW:** Two display modes, Icon + Countdown (spell icon with centered
  timer) and Border + State Label (iconless border with "CRIT"/"DUPE" label
  above)
- **NEW:** Border dynamically recolors and thickens on crit/dupe
  (transparent to magenta/orange, 1px to 2px)
- **NEW:** Only Show on Crit toggle
- Evoker only

### Bloodlust Tracker
- Simplified to two modes: animated overlay, and Static Icon with countdown.
  The Chipi Chipi, 9MM Bang and Sarah Gamer Word presets, the sound-only
  mode and the haste-approximation detection fallback have been removed
- **NEW:** Combat Only toggle
- Fixed a multi-trigger sound bug where a single Bloodlust/Heroism/Time
  Warp cast could play the alert more than once
- Unified anchor behavior across both modes

### Prescience Tracker
- "Aug Buffs Tracker" is now "Prescience Tracker", since the module only
  tracks Prescience and Shifting Sands. Existing profiles reset this
  module's settings to defaults
- Fixed the role icon drawing behind the main buff icon
- Fixed the Class Color Names toggle leaking state across GUI page rebuilds

### Evoker Suite
- Tab order and labels updated: Disintegrate / Stasis / Ebon Might /
  Prescience. The Ebon Might tab now hosts the Extension Helper (sound
  alert) and the new Tracker (visual display) in a shared card stack
- Fixed the tab bar corrupting when rapidly switching away from the
  Disintegrate tab; rapid clicks are now debounced into a single refresh

### GUI
- Fixed a rare zero-width layout race for tabbed pages

---

## v1.10.2

### WarpDeplete+
- "WarpDeplete Forces" is now "WarpDeplete+", reflecting its wider scope
  (forces, death fixes and tooltip)
- Fixed pull-forces overlay double-counting with WarpDeplete's own killed
  tracker, now only counts alive mobs
- Fixed death tooltip showing "No Recorded Player Deaths" in M+
- Fixed death names not class-colored

---

## v1.10.1

### Enemy Counter (new module)
- **NEW:** Displays the number of enemies currently in combat via nameplate
  scanning. Editable prefix with toggle, combat-only visibility option,
  standard font/color

### WarpDeplete Forces
- Unhidden sidebar entry for the Dungeons section

---

## v1.10.0

### Battle.net Toast (new module)
- **NEW:** Dark theme skinning for BNet notification toasts with custom
  anchor positioning and EditMode support

### WarpDeplete Forces (new module)
- **NEW:** Restores live pull forces tracking to WarpDeplete, bypassing
  12.0's protected combat data via mob identification
- **NEW:** Tooltip shows per-mob forces in M+. All 8 Midnight Season 1
  dungeons covered

### ElvUI Tags
- **NEW:** `[kes:group]`, shows "Group: X" only while in a raid group

### GUI
- **NEW:** Dungeons sidebar section (hidden pending further testing)

---

## v1.9.2

- Internal maintenance; nothing player-visible

---

## v1.9.1

### Battle Res / Combat Timer / No Movement Alert
- Fixed a crash that could occur when opening the GUI right after combat
  ends

---

## v1.9.0

### Boss Debuffs (new module)
- **NEW:** Shows icons for external debuffs applied to you during boss
  encounters. 1-5 icons with growth direction, cooldown spiral, duration
  text, mouseover tooltip, encounter blacklist with hover reference
- **NEW:** Visibility modes, Boss Encounters, Instance Combat, Always in
  Combat

### Racials Anchor (new module)
- **NEW:** Repositions the Ayije CDM racials bar with custom X/Y offsets
  and automatic pet bar offset for pet classes. Supports ElvUI and Unhalted
  Unit Frames pet frames

### Icons
- Centralized icon zoom and border helper so all icon modules now use a
  consistent 0.3 zoom + 1px pixel-perfect borders

### GUI Sidebar
- **NEW:** Encounter Tools section for encounter-specific modules
- Alphabetical ordering for Combat, Utilities, and QoL sections
- Renames: Combat Res -> Battle Res, Combat Cross -> Player Crosshair,
  Dragon Riding UI -> Skyriding UI

### Custom Buffs
- The section and all four of its modules (Buff Icons, Buff Bars,
  Externals/Defensives, Movement Buffs) have been removed

### Battle Res / Combat Timer / No Movement Alert
- Fixed edit mode borders that were 1px off or oversized; frames now size
  dynamically from their content

### Slash Commands
- Fixed the `/wa` slash command not respecting addon forks or a disabled
  WeakAuras installation

### Raid Notifications
- Fixed a "Font not set" error during profile switch; settings are now
  applied before showing preview alerts

### Aug Buffs Tracker
- Fixed frames being created on non-Evoker characters

---

## v1.8.6

### Edit Mode
- Class-restricted modules (Evoker Suite, Hunter's Mark) no longer show
  previews on non-matching classes. Any module can support this via a class
  restriction option

---

## v1.8.5

### Combat Potion Ready (new module)
- **NEW:** Displays "Potion Ready" text when a combat potion is in bags and
  off cooldown. 22 potions tracked (regular + fleeting)
- **NEW:** Visibility toggles, Instance Only, Combat Only, Hide for Healer
  Specs
- Standard color mode (class/custom/theme), soft-outline default, anchored
  to the Utility Cooldown Viewer

---

## v1.8.4

### Battle Res
- Fixed the module not respecting its disabled state on login or profile
  switch

### Missing Enchants/Gems
- Fixed double text overlays when BetterCharacterPanel is loaded; silently
  skips if BCP is present
- Fixed events not being properly unregistered when the module is disabled

---

## v1.8.3

### Missing Enchants/Gems (new module)
- **NEW:** Red warnings on the character panel for missing enchants and
  empty gem sockets
- **NEW:** Expansion-aware enchant slots, tooltip-based gem socket
  detection ("Prismatic Socket"), combined text display ("No Enchant / No
  Gem")
- **NEW:** Configurable font, size, and outline. Hide Character Panel
  Background toggle

### World Map Scaler (new module)
- **NEW:** Adjustable minimized world map scale (1.0-2.0x)
- **NEW:** Coordinate waypoint search bar with live preview. Accepts
  multiple input formats (`/way`, comma-separated, spaces). Super-tracks
  waypoints automatically

### ElvUI Tags
- **NEW:** `[kes:name-classcolor]`, unit name with class/reaction color
- **NEW:** `[kes:target:separator]`, white » only when target exists
- **NEW:** `[kes:target:name-classcolor]`, target name with class/reaction
  color
- Tags only load when ElvUI is present

### Home Page
- **NEW:** General Settings card with "Show Minimap Button" and "Show
  Command in Chat on Login" toggles

---

## v1.8.2

### Combat Texts
- **NEW:** Interrupt Text: displays the interrupted spell name and icon on
  a successful kick, with spec-aware detection. Works in dungeons, with
  configurable text, color and fade
- "Interrupt Announce" is now "Interrupt Text"
- Combat Enter/Exit combined into a single "Combat Messages" card with one
  enable toggle
- Per-type fade durations, Combat Messages and Interrupt Text each have
  their own slider (shared Fade Duration removed)
- Updated defaults, enabled, MEDIUM strata, Y offset 125, spacing 0, gray
  enter/exit colors, blue interrupt
- Tighter message stacking, frame height matches font size instead of a
  hardcoded value

---

## v1.8.1

### Focus Castbar
- **NEW:** Mute sound when kick on CD: suppresses the cast alert sound
  while your interrupt is on cooldown. Spec-aware, event-based cooldown
  tracking
- Fixed the interrupt spell ID not caching at login; previously required a
  zone change before working
- Rewrote interrupt data from class-keyed to spec-keyed. Fixes stale
  cooldown values (DK 15->12s, Mage 24->20s, Priest 45->30s) and per-spec CD
  differences (Evoker 20/18s, Shaman 12/30s, Warlock 24/30s)
- Updated defaults, enabled, 350x30, blue casting/channeling, red
  not-interruptible, green hold/tick, hide non-interruptible casts, sound on
  (Interrupt, Master)

### Interrupt Tracker
- Fixed a channel-kick false positive rate

### CVars
- **NEW:** "Always Compare Items" toggle, disable to show item comparison
  tooltips only while holding Shift

---

## v1.8.0

### Great Vault Spec Alert (new module)
- **NEW:** Shows your loot specialization with class color and spec icon on
  opening the Great Vault. Configurable sound, chat message, alert
  duration, font, and position

### Vantus Rune Withdrawer (new module)
- **NEW:** Guild Bank button to withdraw one Vantus Rune by priority
  (Radiant Gold > Radiant Silver)
- **NEW:** Pre-flight checks (existing rune, bag space, withdrawal limits),
  confirmation popup with countdown, cross-realm failure detection

---

## v1.7.3

### GUI
- Fixed mousewheel scrolling jumping top-to-bottom, content and sidebar now
  scroll smoothly instead of jumping

### Aug Buffs Tracker
- Fixed edit mode overlay misaligned with entry bounds

---

## v1.7.2

### Aug Buffs Tracker
- **NEW:** Name truncation, "Max Characters" slider (0 = full name) to
  shorten long player names
- Fixed all entries disappearing simultaneously in combat; roster updates
  now do an additive check outside combat instead of a full wipe that could
  fail mid-fight
- Replaced Stack Direction + Growth Direction with a single Growth
  Direction dropdown (Down/Up/Right/Left)

### Stance Texts
- Fixed Evoker attunements not detecting in combat; detection moved from
  buff scan to shapeshift form (like Warrior)

---

## v1.7.1

### Aug Buffs Tracker
- **NEW:** Growth Direction setting, entries grow Down, Up, Left, or Right
  from the anchor. Resizing the tracker no longer shifts its entries
- Fixed entries randomly disappearing in combat caused by ID collisions
  across different players in raids
- Buff tracking now updates additively during combat instead of wiping and
  rescanning

### Raid Notifications
- Loot Boss save detection has been removed; it proved unreliable

---

## v1.7.0

### GUI
- **NEW:** Sidebar Search, real-time search bar at the top of the sidebar.
  Filters modules by name as you type, hides non-matching sections,
  force-expands matching sections, shows "No results found" for empty
  queries. Clear button (X) and ESC to reset. Clears automatically on GUI
  close. Theme-aware

---

## v1.6.9

### Aug Buffs Tracker (new module)
- **NEW:** Tracks Prescience and Shifting Sands on party/raid members for
  Augmentation Evoker. Buff icon, countdown timer, role badge, and player
  name per tracked target
- **NEW:** Horizontal/vertical stacking, icon size, separate name/timer
  fonts, class-colored names, crit color for Prescience
- Added as the 4th tab in Evoker Suite
- Aura tracking is now safe to use during combat

### Raid Notifications
- **NEW:** Loot Boss save detection, suppresses "LOOT BOSS" when already
  saved to the boss (pre-cached on zone-in, compared on encounter end)

---

## v1.6.8

### Evoker Suite
- **NEW:** Stasis Tracker, Preservation Evoker module displaying stored
  spell icons and a 30-second countdown bar during Stasis. Configurable
  icon size, spacing, growth direction (horizontal/vertical), bar side, bar
  color mode, and font
- **NEW:** Ebon Might Helper, Augmentation module that plays a warning
  sound when casting an extender spell (Eruption, Fire Breath, Upheaval)
  that won't refresh Ebon Might. Smart polling handles mid-cast haste
  changes. Configurable sound and channel
- Combined Disintegrate Ticks, Stasis Tracker, and Ebon Might Helper into a
  single tabbed GUI page under Utilities

---

## v1.6.7

### Interrupt Tracker
- **NEW:** Healer position override, auto-swaps to a separate position/
  anchor when playing a healer spec. Enabled by default

### Focus Castbar / Target Castbar
- Uninterruptible casts no longer cause an error, and the option that hides
  them works again

### No Movement Alert
- Debug messages no longer print to chat. The same cleanup covers Bloodlust
  Tracker, Battle Res, Cursor Circle, Disintegrate Ticks and Dispel Cursor

---

## v1.6.6

### Raid Notifications
- Fixed Reset Boss and Loot Boss alerts triggering in dungeons and M+, now
  restricted to Normal/Heroic/Mythic raids only (difficulty 14-16)

---

## v1.6.5

### GUI Sidebar
- Tab mergers to reduce clutter: Focus & Target Castbar combined with a
  tab switcher (Combat); Class Status Texts combined Pet Status, Class
  Stance, No Movement Alert, and Dispel CD on Cursor into one 4-tab page
  (Utilities); Macro Builders combined Focus Marker and Power Infusion
  (Utilities)
- Sidebar item count trimmed for Combat and Utilities. All module backends
  unchanged
- Added kick indicator note on both castbar GUI pages explaining bar color
  override behavior

### GUI
- Updated defaults, Pet Status Text (enabled, medium strata, size 26,
  accent passive color), No Movement Alert (enabled, theme color, size 16,
  "NO %n - %t" format), Dispel Cursor (enabled, cyan text, offset 3)

### No Movement Alert
- Demon Hunter Shift has been removed from the spell list; three-charge
  spells cannot be tracked under the 12.0.5 cooldown restrictions

---

## v1.6.4

### No Movement Alert (new module)
- **NEW:** Shows remaining cooldown when your movement ability is
  unavailable. Auto-detects class spell (highest priority known)
- **NEW:** Configurable display format with spell name and timer
  placeholders
- **NEW:** Max Cooldown threshold (default 30s), only shows the alert when
  remaining cooldown drops below the threshold, hiding long-CD spells like
  Dash until they're nearly ready

### Raid Notifications
- Alerts no longer show while you're dead; updated default colors and font
  size

### GUI
- Settings hints now use a consistent gray helper-label style, and module
  descriptions use a standard note format

---

## v1.6.2

### Raid Notifications (replaces Gateway Alert)
- Gateway usability alert joined by **Reset Boss** (lust debuff reminder
  between pulls) and **Loot Boss** (reminder to loot after a boss kill).
  Per-alert toggles, shared font/color/position, configurable alert
  duration. Existing Gateway Alert settings migrate automatically

---

## v1.6.1

### Raid Notifications (replaces Gateway Alert)
- Gateway usability alert joined by **Reset Boss** and **Loot Boss**
  alerts. Per-alert toggles, shared font/color/position, configurable
  duration. Existing Gateway Alert settings migrate automatically

---

## v1.6.0

### Interrupt Tracker (new module)
- **NEW:** Tracks party interrupt cooldowns in real-time via status bars.
  Event-correlation detection
- **NEW:** Class/dark color modes with drain/fill animations, channel kick
  detection, icon desaturation on CD, Warlock pet kick support, role-based
  sorting

### Bloodlust Tracker (new module)
- **NEW:** Animated sprite overlay + sound on Bloodlust/Heroism/Time Warp.
  Presets: Pedro, Chipi Chipi, 9MM Bang (sound only), Sarah Gamer Word
  (sound only)
- **NEW:** Basic icon + countdown mode, sated debuff detection with
  optional haste-approximation fallback, Instance Only toggle

### Focus Castbar
- **NEW:** Sound alert on focus target cast start, with a sound picker and
  channel selection

### Gateway Alert
- **NEW:** Gateway shard icons flanking the alert text (toggleable)
- **NEW:** Color mode selector (Class/Custom/Theme)

### Focus Marker
- Ready check announce now silently skips for specs without an interrupt
  ability

---

## v1.5.1

### Pet Status Texts
- Fixed preview not showing on non-pet classes until a GUI change; frame
  now applies position and font on first preview open

---

## v1.5.0

### Class Stance Texts (new module)
- **NEW:** Displays customizable text labels for your current Warrior
  stance, Paladin aura, or Evoker attunement with per-stance colors

### Missing Buffs
- Buff, food, flask, enchant and poison tracking has been removed in favour
  of the BuffReminders addon. The stance text feature moved into the new
  Class Stance Texts module

---

## v1.4.3

### Disintegrate Ticks
- Fixed chain-cast tick placement firing too early; first tick now uses
  the correct interval calculation

---

## v1.4.2

### Minimap Button
- Tooltip styled with gold-colored click keywords and gray "Essentials"
  text for better visual hierarchy

---

## v1.4.1

### Minimap Button (new module)
- **NEW:** KitnUI cat icon on the minimap. Left-click opens settings,
  right-click toggles edit mode, middle-click reloads UI

### Automation
- **NEW:** Auto Confirm Queue toggle, auto-clicks Sign Up on LFG
  application dialogs (Ctrl bypass)
- **NEW:** Auto Slot Keystone toggle, auto-slots your keystone when opening
  the M+ UI
- **NEW:** Hide Event Toasts and Hide Zone Text toggles in the Cinematics &
  Dialogs card

### Combat Logger
- **NEW:** Quiet Mode toggle, suppresses chat messages when logging starts/
  stops

### GUI
- Hamburger menu dropdown delay bumped from 0.1s to 0.3s for easier mouse
  navigation

### PI Macro Builder
- Restored backward compatibility with existing `/run` macros using the PI
  macro

---

## v1.4.0

### Auction House Filter (new module)
- **NEW:** Auto-applies Current Expansion filter and focuses the search bar
  for the Blizzard AH and Craft Orders. Replaces the old single toggle from
  Automation

### Combat Logger (new module)
- **NEW:** Automatic combat logging for raids, dungeons, M+, PvP, arenas,
  and scenarios
- **NEW:** Per-content-type toggles, 30-second delayed stop for Warcraft
  Recorder compatibility, ACL prompt on login

### Power Infusion Macro Builder (new module)
- **NEW:** Auto-creates and manages a PI macro with trinkets, Vampiric
  Embrace, racial, potion/fleeting potion, and custom `/use` line.
  Extracted from Slash Commands into its own module with full GUI
- Now auto-creates the macro (no longer requires a pre-existing "PI" macro)

### Disintegrate Ticks
- Haste-aware tick placement, channel chaining support, Hover
  mid-Disintegrate deduplication, spell ID filter on channel stop

### GUI
- Title bar font bumped to large (16px)
- Fixed intermittent resize-grip drag conflict with frame movement

---

## v1.3.1

### GUI
- **NEW:** Utilities sidebar section between Combat and Quality of Life.
  Moved Gateway Alert, Pet Status Texts, Time Spiral Tracker, Recuperate
  Button, Dispel CD on Cursor, Disintegrate Castbar Ticks, World Marker
  Cycler, and Focus Marker Macro Builder into Utilities
- Skinning section auto-collapses when ElvUI is detected
- Skinning sidebar reordered, General UI Clean Up and Buffs/Debuffs pinned
  at top, rest alphabetized
- Range Checker Text is now Range Display
- Color pickers paired side-by-side where previously stacked (Combat
  Timer, Range Display)
- Automation page: all toggle pairs now side-by-side (Cinematics,
  Merchant, Quest, Social, Convenience)
- Combat Cross: Range Warning checkboxes paired side-by-side
- Recuperate: Load conditions and Button Size merged into "General
  Settings" card. Added full anchor frame controls
- Disintegrate Ticks: Note text split into two clear lines

### Target / Focus Castbar
- **NEW:** Target Names card on Target Castbar with enable toggle, anchor,
  font size, and offset controls
- **NEW:** Target Names enable toggle on Focus Castbar

---

## v1.3.0

### Focus Marker Macro Builder (new module)
- **NEW:** Auto-creates and manages a focus target + raid marker macro.
  Marker icon grid selector, mark-only mode, no-raid marking, no-toggle,
  ready check announce, custom macro name/icon/conditionals

### Target Castbar
- Fixed target names using hardcoded positioning with no GUI controls

### Focus Marker
- Fixed a setting inversion causing marker spam on repeated clicks

---

## v1.2.0

### Disintegrate Castbar Ticks (new module)
- **NEW:** Evoker-only (Devastation/Preservation). Displays tick marks on
  your cast bar during Disintegrate channels with a configurable "DON'T
  CLIP" warning for Mass Disintegrate. Supports Unhalted Unit Frames,
  BetterCooldownManager, Ayije CDM, and Blizzard cast bars

### World Marker Cycler (new module)
- **NEW:** Cycles through world markers at cursor position with
  customizable keybinds and drag-to-reorder marker priority. Interactive
  keybind capture with modifier support

### GUI Sidebar
- **Renames:** "Dispel on Cursor" to "Dispel CD on Cursor", "Time Spiral" to
  "Time Spiral Tracker"
- Time Spiral Tracker: added note clarifying it works for all classes
- Standardized note prefixes with accent-colored dash across all pages
- CVars "enabled" text color changed from accent to green for better
  visibility

---

## v1.1.5

### ActionBars
- Adjusted cooldown text styling to reduce conflicts with the game's
  ability-availability system

---

## v1.1.4

### Battle Res
- Fixed an error that could block casting spells caused by a conflict in
  charge-tracking code

---

## v1.1.3

### Battle Res
- Fixed tracker only showing on Druids during encounters, added
  event-driven updates so it triggers reliably

### Tooltips
- Fixed errors on embedded widget tooltips

---

## v1.1.1

### Sidebar / GUI Theme
- Hover and selection gradient overlays now update dynamically with theme
  changes
- Fixed Copy/Reset button clicks not registering correctly

---

## v1.1.0

### Addon Theme (new system)
- **NEW:** 8 WoW-themed color presets (KitnUI, Nighthold, Firelands,
  Icecrown, Dreamsurge, Twilight, Sunwell, Torghast), class color mode, and
  full custom color mode
- **NEW:** Paint icon button in the header bar for quick theme access
- **NEW:** Hamburger menu in the header bar with Reload UI, Blizzard Edit
  Mode, Kitn Edit Mode, and Cooldown Manager shortcuts

### GUI
- Merged Profiles and Theme into a unified "Settings" sidebar section
- Moved Cursor Circle from Quality of Life to Combat section
- Personal Defensives and Personal Movement Buffs have been removed from
  the sidebar; ACDM handles them now

### GUI
- The custom color picker no longer errors when its color is unset
- Refreshing the theme can no longer lock the game in a loop
- The sidebar's accent bar and selection highlight update with theme changes

### ActionBars
- The proc glow no longer errors on buttons that have no size yet

### Dispel Cursor
- Cursor updates are throttled, and the module fully stops when disabled

### Font Outlines
- Outlined text no longer errors on protected combat text
- CursorCircle / CombatCross: now update live with theme color changes

---

## v1.0.9

### Dispel on Cursor (new module)
- **NEW:** Shows your dispel cooldown timer following your cursor.
  Auto-detects class dispel spell

### Cursor Circle
- **NEW:** Crosshair and heart texture options. Texture selector now
  supports a multi-row grid layout

---

## v1.0.8

### CustomOutline
- Fixed errors on focus castbar and other secure frames, added secret/
  tainted value guards to all text and alpha comparisons

### Tooltips
- Reverted to manual textures; the alternate backdrop-based approach still
  triggered errors on protected tooltips

---

## v1.0.7

### Combat Cross
- **NEW:** Range warning, cross changes color when target is out of range
  (melee/ranged/healer spec support)

### Recuperate
- **NEW:** Configurable Load in Raid/Party toggles
- **NEW:** Health alpha curve (visible when missing health, hidden at full
  health). Dead/ghost handling

### Missing Buffs
- Improved compatibility with protected aura data

### ActionBars
- The proc glow now matches the button size

---

## v1.0.6

### Tooltips
- Replaced backdrop-based tooltip skinning with manual textures to avoid
  errors on protected tooltips (world map points of interest, quest
  tooltips, etc.)

---

## v1.0.5

### Missing Buffs
- **NEW:** Food buff tracking (Well Fed, Sated, etc.)
- **NEW:** Rogue Stealth tracking with icon display
- **NEW:** "Hide When Mounted" option for stance & spec buffs
- **NEW:** Druid Forms "Only Show in Combat" option

---

## v1.0.4

### Tooltips
- Fixed an error when skinning the tooltip

---

## v1.0.3

### Packaging
- Removed `.png` from the ignore list

---

## v1.0.2

- Internal maintenance; nothing player-visible

---

## v1.0.1

### Core
- Fixed KitnEssentials import error

---

## v1.0.0

### Combat
- Combat Timer, Combat Cross, Combat Res, Combat Texts, Pet Status Texts,
  Gateway Alert, Target Castbar, Focus Castbar, Range Checker, TimeSpiral,
  Cursor Circle, Recuperate

### Custom Buffs
- Buff Icons, Buff Bars, Personal Defensives, Personal Movement Buffs

### Quality of Life
- Automation, Copy Anything, Dragon Riding UI, Missing Buffs, Hunters Mark
  Missing, Hide ActionBars, CDM Racials Anchor

### Skinning
- Action Bars, Auras, Tooltips, Micro Menu, Blizzard Messages, Blizzard
  Mouseover, Blizzard Raid Manager, Details Backdrop, UI Cleanup

### GUI
- Full GUI with theme support, edit mode, and profile management
