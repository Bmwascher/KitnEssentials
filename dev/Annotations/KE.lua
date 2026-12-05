---@meta
-- ╔══════════════════════════════════════════════════════════╗
-- ║  Annotations/KE.lua — type-only definitions              ║
-- ║                                                          ║
-- ║  Loaded by wowlua-ls for editor autocomplete + nil-      ║
-- ║  checking. NOT loaded by WoW (not listed in any .xml     ║
-- ║  manifest). NOT shipped (stripped from the zip by        ║
-- ║  .pkgmeta's '- dev' entry; the folder IS tracked in git).║
-- ║                                                          ║
-- ║  Add fields/methods here as the LS flags them. This is   ║
-- ║  a living seed — extend, don't replace.                  ║
-- ╚══════════════════════════════════════════════════════════╝

---@class AceDB
---@field profile table
---@field global table
---@field defaults table
---@field sv table
---@field keys table<string, string|boolean>
local AceDB

---@class KETheme
---@field accent number[]
---@field rowHeight number
---@field rowHeightLast number
---@field rowHeightSeparator number
---@field paddingSmall number
---@field paddingMedium number
---@field paddingLarge number
---@field bgLight number[]
---@field bgMedium number[]
---@field bgDark number[]
---@field bgButton number[]
---@field border number[]
---@field borderSize number
---@field textPrimary number[]
---@field textSecondary number[]
---@field sidebarWidth number
---@field contentWidth number
---@field fieldBg number[]
---@field fieldBorder number[]
---@field controlBg number[]
---@field controlHover number[]
---@field controlPressed number[]
---@field controlBorder number[]
---@field listBg number[]
---@field listBorder number[]
---@field thumbRest number[]
---@field thumbHover number[]
---@field knobOff number[]
---@field divider number[]
local KETheme

-- Animation curves created via C_CurveUtil.CreateCurve() in Core/Curves.lua.
-- Typed as CurveObjectBase (the wowlua-ls alias for LuaCurveObjectBase) so
-- they're accepted by APIs like UnitHealthPercent / DurationObject:Evaluate.
---@class KE.Curves
---@field HealthMissingAlpha CurveObjectBase
---@field DurationDecimals CurveObjectBase
---@field IsLongCast LuaCurveObject

---@class KE.FramePool
local KE_FramePool = {}

--- Create a new typed pool.
---@param factory  fun(holder: Frame): table
---@param resetter fun(kit: table)?
---@return KE.FramePool
function KE_FramePool:New(factory, resetter) end

--- Borrow a kit, reparenting it to `parent`. Grows the pool on demand.
---@param parent Frame
---@return table kit
function KE_FramePool:Acquire(parent) end

--- Mark every active kit as idle. Reparents kits back to the pool's
--- hidden holder. Always called at the top of a render.
function KE_FramePool:ReleaseAll() end

--- One curated dungeon entry (Modules/DungeonTools/DungeonTimers/DungeonRegistry.lua).
---@class KE.DungeonTimerEntry
---@field key string
---@field name string
---@field iconID number? # nil = no icon; the dropdown label falls back to the question mark
---@field instanceID number
---@field season number

--- Shared combat clock/liveness machine (Core/CombatState.lua). KE.CombatState
--- is the live singleton, built at file load; New(deps) is exposed for specs.
---@class KE.CombatState
local KE_CombatState = {}

---@param deps table
---@return KE.CombatState
function KE_CombatState.New(deps) end

---@return boolean
function KE_CombatState:IsLive() end

---@return boolean
function KE_CombatState:IsFrozen() end

---@return number? seconds
function KE_CombatState:GetDuration() end

---@return boolean
function KE_CombatState:GroupInCombat() end

---@return number
function KE_CombatState:Generation() end

---@param key string
---@param callbacks { OnStart: fun()?, OnStop: fun(reason: string)?, OnGroupClear: fun()?, OnClockTick: fun(seconds: number?)? }
function KE_CombatState:RegisterListener(key, callbacks) end

---@param key string
function KE_CombatState:UnregisterListener(key) end

function KE_CombatState:OnRegenDisabled() end
function KE_CombatState:OnRegenEnabled() end
function KE_CombatState:OnEncounterStart() end
---@param success any
function KE_CombatState:OnEncounterEnd(success) end
---@param unit string?
function KE_CombatState:OnUnitFlags(unit) end
function KE_CombatState:OnPvPMatchComplete() end
function KE_CombatState:OnEnteringWorld() end
function KE_CombatState:OnRosterUpdate() end

--- Shared context gate (Core/Context.lua). KE.Context is the live singleton,
--- built at file load; New(deps) is exposed for specs.
---@class KE.Context
local KE_Context = {}

---@alias KE.ContextGroup "zone"|"group"|"key"|"spec"

---@class KE.ContextFacts
---@field inInstance boolean?
---@field instanceType string?
---@field difficultyID number?
---@field inGroup boolean?
---@field inRaid boolean?
---@field keyActive boolean?
---@field specID number?

---@class KE.ContextSubscription
---@field needs KE.ContextGroup[]
---@field predicate fun(facts: KE.ContextFacts): boolean?
---@field onEnter fun()?
---@field onLeave fun()?
---@field onUnknown "open"|"closed"

---@param deps table
---@return KE.Context
function KE_Context.New(deps) end

---@param key string
---@param options KE.ContextSubscription
---@return boolean subscribed
function KE_Context:Subscribe(key, options) end

---@param key string
function KE_Context:Unsubscribe(key) end

---@param key string
---@return boolean
function KE_Context:IsActive(key) end

--- Re-reads the subscriber's own groups, then re-runs its predicate.
---@param key string
function KE_Context:Evaluate(key) end

---@param key string
---@param fn fun(event: string, unit: string)
---@return boolean subscribed
function KE_Context:SubscribeSpec(key, fn) end

---@param key string
function KE_Context:UnsubscribeSpec(key) end

--- Shared inspect queue and talent reader
--- (Modules/Core/GroupInspect/GroupInspect.lua).
---@class KE.GroupInspect
---@field frame Frame?
---@field locateMs number?

---@class KE.GroupInspectHandle

---@class KE.GroupInspectCallbacks
---@field Wants fun(guid: string): boolean
---@field OnlyStale (fun(guid: string): boolean)?
---@field OnRead (fun(guid: string, unit: string, snapshot: KE.GroupInspectSnapshot))?
---@field OnChanged (fun(guid: string, snapshot: KE.GroupInspectSnapshot?))?

---@class KE.GroupInspectSnapshot
---@field spec number?
---@field ranks table<number, number>
---@field absent table<number, boolean>
---@field covered table<number, boolean>
---@field readAt number?
---@field stale string?
---@field reason string?

---@class KE
---@field db AceDB
---@field FONT string
---@field LSM table
---@field Theme KETheme
---@field GUIFrame table
---@field EditMode table
---@field ProfileManager table
---@field LEGACY_EXPORT_MESSAGE string
---@field GUI table
---@field FramePool KE.FramePool
---@field CCTrackerRules table
---@field ScoutRules table
---@field ScoutData table
---@field TrainingRules table
---@field RecipeRules table
---@field Training table
---@field TrainingOwnsTrainer fun(): boolean
---@field DataSources table<string, string>
---@field BuildData fun(name: string): table?, string?
---@field CC_TRACKER_SEEDS table
---@field RunRules table
---@field PartyStopsRules table
---@field PartyStopsData table
---@field PlateSlots table
---@field DoTTrackerRules table
---@field SwingTimerRules table
---@field CampfireRules table
---@field CampfireViews table
---@field CampfireButtons table
---@field WaypointRules table
---@field WaypointPinViews table
---@field WaypointPinLinks table
---@field ShamanProcRules table
---@field ExecutionerRules table
---@field ImminentDemiseRules table
---@field SpellReflectRules table
---@field RestedXPSafe table
---@field RestedXPRules table
---@field RestedXPTheme table
---@field RestedXPArrow table
---@field RestedXPIcons table
---@field RestedXPSetup table
---@field RestedXPWindowModel table
---@field RestedXPWindow table
---@field RestedXPImporter table
---@field PositionCardRules table
---@field DOT_TRACKER_SEEDS table
---@field CDMIcons table
---@field CombatState KE.CombatState
---@field GroupInspect KE.GroupInspect
---@field Context KE.Context
---@field FocusAnnounce table # Modules/DungeonTools/KicksCasts/FocusAnnounce.lua
---@field Waypoint table?
---@field curves KE.Curves
---@field Skins table # Modules/Skinning/*.lua shared namespace (KE.Skins)
---@field msgContainer Frame? # message-popup singleton (Core/Widgets.lua)
---@field promptDialog Frame? # prompt-dialog singleton (Core/Widgets.lua)
---@field activePrompt Frame? # currently-open prompt; nil when closed
---@field PlayerAbsorbsFormat { Format: fun(amount:any, abbreviate:boolean, hideWhenZero:boolean):string }
---@field RatingCompare table # Modules/Combat/StatusTexts/RatingCompare.lua (retail only)
---@field DungeonTimerDungeons KE.DungeonTimerEntry[] # Modules/DungeonTools/DungeonTimers/DungeonRegistry.lua
---@field IS_FOREVER boolean # Core/Client.lua: true on the Forever client, decided once from the interface version
---@field BASELINE_LOAD boolean? # Core/BaselineLoad.lua: true only when the TOC loaded the baseline lists
local KE = {}

-- ─── Print / chat ─────────────────────────────────────────
--- Real def (Core/Globals.lua) takes ONE arg and concatenates it into
--- the "Kitn|rEssentials:" prefix string — NOT varargs. Extra args at a
--- call site are silently ignored (a real, documented KE:Print bug).
---@param msg string|number
function KE:Print(msg) end

--- Run fn now, or defer it to the next PLAYER_REGEN_ENABLED when in combat
--- lockdown. Queued closures run once, FIFO, each wrapped in
--- xpcall(fn, geterrorhandler()) so one erroring closure can't drop the rest
--- of the queue. Secure-frame mutations (state drivers, secure attributes,
--- Show/Hide on protected frames) route through this instead of executing
--- blocked mid-combat.
---@param fn fun()
function KE:RunAfterCombat(fn) end

--- Recommend disabling a redundant external addon when a KE module runs alongside it.
---@param addon string       addon folder name to detect via C_AddOns.IsAddOnLoaded
---@param label string       display name shown to the user
---@param moduleName string  the KE module's display name
---@param slash string       slash hint to toggle the KE module off
---@param state table        table holding the once-flag (caller's db)
---@param key string         once-flag field on `state`
function KE:WarnRedundantAddon(addon, label, moduleName, slash, state, key) end

--- All interrupt spell IDs represented by Core/Interrupts.lua, shared by
--- announce consumers. Callers treat the returned table as read-only.
---@return table<number, true>
function KE:GetInterruptAnnounceSpellSet() end

--- Row matcher for searchable dropdowns (Core/Globals.lua). True when
--- `query` matches `displayText` as a case-insensitive plain substring,
--- with inline |T...|t texture tags stripped first; falls back to `key`
--- when `displayText` is nil. A nil or empty query always matches.
---@param displayText string|nil
---@param key string|number|nil
---@param query string|number|nil
---@return boolean
function KE.DropdownSearchMatches(displayText, key, query) end

--- Countdown text (Core/Globals.lua): "m:ss" from 60 s, whole seconds from
--- 1 s, one decimal below. Plain numbers only.
---@param remaining number
---@return string
function KE:FormatCountdown(remaining) end

--- The opaque color of `top` drawn at `alpha` over `base`
--- (Core/AddonTheme.lua). Both inputs' own alpha is ignored.
---@param top number[]
---@param alpha number
---@param base number[]
---@return number r
---@return number g
---@return number b
function KE.BlendColor(top, alpha, base) end

--- True when the color's relative luminance is above 0.6
--- (Core/AddonTheme.lua): dark text reads on it, white does not.
---@param r number
---@param g number
---@param b number
---@return boolean
function KE.IsLightColor(r, g, b) end

-- ─── Module utilities ─────────────────────────────────────
--- True when ElvUI is loaded AND the user has opted into ElvUI handling
--- this area (db.profile.UseElvUI.Enabled) — module init checks this to
--- skip loading its own skinning/handling in favor of ElvUI's.
---@return boolean?
function KE:ShouldNotLoadModule() end

-- ─── Color resolution ─────────────────────────────────────
--- Read a saved color table (which may be sparse) and fall back per-index.
---@param saved number[]?
---@param default number[]
---@return number r
---@return number g
---@return number b
---@return number a
function KE:ResolveColor(saved, default) end

---@param mode string?
---@param color number[]?
---@return number r
---@return number g
---@return number b
---@return number a
function KE:GetAccentColor(mode, color) end

---@param text string
---@return string
function KE:ColorTextByTheme(text) end

---@param text string
---@return string
function KE:Gold(text) end

---@param db table
---@param entry table
---@return number r, number g, number b, number a
function KE:ReadCardColor(db, entry) end

---@param db table
---@param entry table
---@param r number
---@param g number
---@param b number
---@param a number
function KE:WriteCardColor(db, entry, r, g, b, a) end

-- ─── Slash commands ───────────────────────────────────────
---@return boolean
function KE:IsWAEnabled() end

---@param enabled boolean
---@return boolean newState
function KE:SetWAEnabled(enabled) end

---@param arg string?  "on", "off", or anything else to report the state
function KE:HandleWACommand(arg) end

-- ─── Font helpers ─────────────────────────────────────────
---@param name string?
---@return string
function KE:GetFontPath(name) end

---@param barName string?
---@return string
function KE:GetStatusbarPath(barName) end

---@param outline string?
---@return string
function KE:GetFontOutline(outline) end

--- Single source of truth for the font-outline dropdown option list used by
--- every GUI font card (Core/Globals.lua). `flags.includeMono` adds
--- MONOCHROME, omitted from the base set since it is not universally
--- appropriate.
---@param flags { includeMono: boolean? }?
---@return { key: string, text: string }[]
function KE:GetFontOutlineOptions(flags) end

--- Adds or strips the SLUG glyph-renderer flag per the profile-wide toggle.
--- Outlined text above a size ceiling is left unslugged.
---@param flags string?
---@param size number?
---@return string?
function KE:SlugFlags(flags, size) end

--- Maps retired outline keys to their surviving equivalent for display.
---@param value string?
---@return string
function KE:NormalizeFontOutline(value) end

--- The profile-wide font, resolved by KE:GetFontPath when a module has none.
---@return string
function KE:GetGlobalFont() end

--- The list key every font dropdown offers as its first entry. Never stored.
KE.FONT_FOLLOW_GLOBAL = "*global*"

--- The name prefix of every Edit Mode box (Core/EditMode.lua).
KE.EDIT_MODE_BOX_PREFIX = "KE_EditMode_"

--- Adds the follow-the-global entry to an LSM font list and returns the list.
--- Handles both the hash and the ordered-array list shapes. effectiveName
--- overrides the label's font name where the pick inherits from a module face
--- rather than the profile-wide one.
---@param fontList table?
---@param effectiveName string?
---@return table
function KE:AddFollowGlobalFont(fontList, effectiveName) end

--- What a dropdown pick should store: nil for the follow-the-global sentinel,
--- the key itself otherwise.
---@param key string?
---@return string?
function KE:StoredFontFace(key) end

---@param fontPath string
---@return boolean
function KE:IsFontValid(fontPath) end

--- Any object carrying SetFont, not just a FontString: EditBox and SimpleHTML
--- both reach here, and SimpleHTML's textType-first signature is branched on
--- inside. A nil name means "no per-module choice" and resolves to the global
--- font (KE:GetFontPath).
---@param fontStr FontString|EditBox|SimpleHTML
---@param name string?
---@param size number
---@param outline string?
---@return boolean
function KE:ApplyFont(fontStr, name, size, outline) end

--- Narrower than KE:ApplyFont on purpose: the shadow calls below the font
--- application are unverified on a SimpleHTML frame, and nothing passes one.
---@param fontStr FontString|EditBox
---@param face string?
---@param size number
---@param outline string?
---@param shadowConfig table?
function KE:ApplyFontToText(fontStr, face, size, outline, shadowConfig) end

--- Preset/alias color for arbitrary display text, or nil when nothing matches
--- (defined in DungeonTimers.lua; shared with the Dungeon Trash resolvers).
---@param text string?
---@return number[]? color
function KE.ResolveTrashPresetColor(text) end

--- Split text-mode layout shared by the boss text timers and the Dungeon Trash
--- alerts (defined in DungeonTimers.lua): label is the static pivot, icon off
--- its LEFT, timer off its RIGHT; 2px icon gap / 5px timer gap.
---@param anchor Frame
---@param label FontString
---@param timerText FontString
---@param iconFrame Frame?
---@param showIcon boolean?
---@param align string?
function KE.ApplySplitTextLayout(anchor, label, timerText, iconFrame, showIcon, align) end

--- Countdown string of the split-layout timers (defined in DungeonTimers.lua):
--- tenths below the threshold, whole seconds rounded up at or above it.
---@param seconds number
---@param threshold number? 30 when nil
---@return string
function KE.FormatSplitTimer(seconds, threshold) end

function KE:ValidateProfileFonts() end

function KE:FillProfileDefaults() end

--- Rewrites the pre-opt-in "module left enabled" absence as an explicit true.
--- Reads the raw saved variables, so it MUST run before AceDB:New.
function KE:MigrateModuleEnableDefaults() end

--- Renames the Combat Logger's two retired profile keys and clears the old
--- ones. Reads the raw saved variables, so it MUST run before AceDB:New.
function KE:MigrateCombatLoggerKeys() end

--- Runs every saved-key rename on one profile table, ignoring the
--- once-per-install record; an absent old key is skipped.
---@param profile table
function KE:MigrateProfileKeys(profile) end

--- Whether Hide Zone Text ends ticked when the two old zone text settings
--- merge; nil when an import carries no old key and is left untouched.
---@param profile table
---@param elvuiLoaded boolean
---@param fromImport boolean
---@return boolean|nil
function KE.ZoneTextCarryOver(profile, elvuiLoaded, fromImport) end

--- The per-character saved table (KitnEssentialsCharDB), or nil; created
--- only when `create` is true.
---@param create boolean?
---@return table|nil
function KE:GetCharStore(create) end

--- Moves the current character's chat history from the account file into
--- the per-character store. Runs right after AceDB:New.
function KE:MigrateChatHistoryToCharStore() end

--- Deletes the chat history of every account record proven to be another
--- character's (KE:ClassifyLegacyCharacterRecord); does nothing without an
--- identity.
---@return number characters
---@return number lines
function KE:ClearOtherCharsChatHistory() end

--- Deletes another character's chat history from the account file when its
--- newest dated line is over 90 days old; prints once when it clears any.
--- Unresolved records are kept.
function KE:ClearStaleChatHistory() end

--- AceDB's key for this character plus the name parts the record classifier
--- needs; nil when the database or a regional name cannot be read.
---@return { charKey: string, name: string?, regional: boolean }|nil
function KE:GetPlayerIdentityParts() end

--- "owned" for the current key, "other" for a record proven to be another
--- character's, "unresolved" when nothing tells them apart.
---@param key any
---@param entry any
---@param identity table?
---@return "owned"|"other"|"unresolved"
function KE:ClassifyLegacyCharacterRecord(key, entry, identity) end

--- Whether this client names characters "First Surname" (regional names on).
---@return boolean
function KE:UsesSurnames() end

--- The separator the client puts between a first name and a surname.
---@return string
function KE:GetSurnameSeparator() end

--- The full name the client shows for a first name and surname: nil for a
--- secret, missing or empty name; the name alone without a usable surname.
---@param name any
---@param surname any
---@return string?
function KE:JoinCharacterName(name, surname) end

-- Core/ProfileManager.lua export string codec
---@param tbl table
---@return string|nil encoded
function KE:EncodeForExport(tbl) end

---@param encoded string
---@return table|nil
function KE:DecodeFromExport(encoded) end

-- ─── Dungeon Timers registry (Modules/DungeonTools/DungeonTimers/DungeonRegistry.lua) ─
--- Distinct seasons present in `registry`, ascending.
---@param registry KE.DungeonTimerEntry[]
---@return number[]
function KE.GetDungeonTimerSeasons(registry) end

--- Registry entries for one season, in registry order.
---@param registry KE.DungeonTimerEntry[]
---@param season number
---@return KE.DungeonTimerEntry[]
function KE.GetDungeonTimerDungeonsForSeason(registry, season) end

--- Initial Dungeons-tab selection: the instance the player is standing in
--- wins, then the saved selection (validated — a stale key falls through),
--- then the newest season's first dungeon.
---@param registry KE.DungeonTimerEntry[]
---@param instanceID number?
---@param saved { season: number?, dungeon: string? }?
---@return number? season
---@return string? dungeonKey
function KE.ResolveDungeonTimerSelection(registry, instanceID, saved) end

--- Dropdown row label: icon tag + name. Falls back to the question-mark
--- texture when iconID is absent.
---@param iconID number?
---@param name string
---@return string
function KE.GetDungeonTimerDungeonLabel(iconID, name) end

--- Groups sorted boss groups for the Dungeon Bosses tab: each boss lists its
--- timer rows, then its reminder (aura) rows; firstReminder is the index of
--- the first reminder row. ordinal = bossOrder, else the group's position in
--- `bosses`; a boss with no rows is left out.
---@param bosses { id: any, name: string, bossOrder: number?, items: table[] }[]
---@return { id: any, name: string, ordinal: number, spells: table[], firstReminder: integer? }[]
function KE.GroupDungeonTimerBossRows(bosses) end

--- Settings-page row order for one boss: rows named in rowOrder first, in its
--- order (a number names a spell row by id, a string a cue by cueName), then the
--- other rows in their incoming order. A nil or empty rowOrder returns items.
---@param items table[]
---@param rowOrder (number|string)[]?
---@return table[]
function KE.OrderDungeonTimerBossRows(items, rowOrder) end

--- Season-scoped coverage counts for the General tab.
---@param registry KE.DungeonTimerEntry[]
---@param encounterData table<number, table>
---@param trashData table<number, table>
---@param season number
---@param isReminder fun(rule: table): boolean
---@return { dungeons: number, bosses: number, timers: number, reminders: number, trashEnemies: number, trashAbilities: number }
function KE.CountDungeonTimerCoverage(registry, encounterData, trashData, season, isReminder) end

-- ─── Frame / position helpers ────────────────────────────
--- Real signature (Core/Globals.lua). `Config` is REQUIRED — its
--- anchorFrameType/ParentFrame fields are indexed unconditionally (via
--- ResolveAnchorFrame) even though the fields themselves are optional.
--- `SetParent` is an optional boolean; truthy reparents `frame` to the
--- resolved anchor frame before positioning. Also snaps the frame to the
--- pixel grid at the end (KE:SnapFrameToPixels). `followers` goes to
--- ResolveAnchorFrame; it is an argument, never a Config field, because Config
--- is often the saved table and a frame must not be saved.
---@param frame Frame
---@param posConfig { AnchorFrom: string?, AnchorTo: string?, XOffset: number?, YOffset: number? }
---@param Config { anchorFrameType: string?, ParentFrame: string?, Strata: string? }
---@param SetParent boolean?
---@param followers Frame[]?
function KE:ApplyFramePosition(frame, posConfig, Config, SetParent, followers) end

---@param frame Frame
---@param config table?
function KE:ApplyBackdrop(frame, config) end

---@param tex Texture
---@param zoom number?
function KE:ApplyIconZoom(tex, zoom) end

---@param frame Frame
---@param color number[]?
function KE:AddIconBorders(frame, color) end

--- Font, zero shadow and a center anchor for every FontString region of a
--- Cooldown frame (Core/Widgets.lua). A nil cooldown is a no-op.
---@param cooldown Cooldown?
---@param fontFace string?
---@param fontSize number
---@param fontOutline string?
function KE:ApplyCooldownTextStyle(cooldown, fontFace, fontSize, fontOutline) end

---@param frame Frame
---@param color number[]?
---@param borderParent Frame? # frame level control; defaults to `frame` (Core/Widgets.lua)
function KE:AddBorders(frame, color, borderParent) end

--- Never nil: every refusal and every missing name falls back to UIParent.
--- With `asParent` the result is always a frame. Without it, a texture or
--- font string can also come back; the checker cannot pick a return type by
--- an argument's value, so that case is stated here and not in the type.
---@param anchorFrameType string?
---@param parentFrameName string?
---@param frame Frame? # the frame being placed; SELECTFRAME refuses it, its children and its dependents
---@param asParent boolean? # the result becomes a parent, so it must also be a frame
---@param followers Frame[]? # frames moved onto `frame` after placement; SELECTFRAME refuses them and their dependents
---@return Frame
function KE:ResolveAnchorFrame(anchorFrameType, parentFrameName, frame, asParent, followers) end

--- True when `candidate` cannot anchor `frame` (or parent it, with `asParent`):
--- not a region (a secret value, an unreadable table or a forbidden region
--- counts as not a region), not a frame when a parent is needed, the frame itself, or a
--- region whose parent or anchor chain reaches it. With no frame, only the
--- type tests apply. `followers` are frames the caller anchors or parents to
--- `frame` after placing it; each is refused, and so is any region whose chain
--- reaches one.
---@param frame Frame?
---@param candidate any
---@param asParent boolean?
---@param followers Frame[]?
---@return boolean
function KE:IsUnsafeAnchor(frame, candidate, asParent, followers) end

--- True when `name` is an Edit Mode box's or tool frame's name, or a dotted
--- name inside one.
---@param name any
---@return boolean
function KE:IsEditModeBoxName(name) end

--- A Select Frame name's region, or nil when the name cannot anchor `frame`
--- (an Edit Mode box, a missing root or child, or an unsafe candidate). Any
--- region can anchor; with `asParent` only a frame passes. The second return
--- is true only when the name's first part is not a global yet.
---@param name any
---@param frame Frame?
---@param asParent boolean?
---@param followers Frame[]?
---@return Region? candidate
---@return boolean rootMissing
function KE:ResolveSelectFrame(name, frame, asParent, followers) end

---@param frame Frame
---@return boolean
function KE:CanReanchorNow(frame) end

--- For modules that resolve the anchor and place the frame themselves; `fn` is
--- that module's own reposition function (Core/Globals.lua anchor repair).
---@param frame Frame
---@param isPlayerFrame fun(): boolean? # is this frame's CURRENT anchor type PLAYERFRAME
---@param fn fun() # replays the module's own placement
function KE:RegisterAnchorRepair(frame, isPlayerFrame, fn) end

--- Re-places every frame KE:ApplyFramePosition placed on a Select Frame name
--- under `name` while that name was not a global yet. The target's owner calls
--- it once it has built the frame (Core/Globals.lua, late anchor targets).
---@param name string
function KE:AnnounceAnchorTarget(name) end

--- Names the gate that Core/Globals.lua's late re-place and PLAYERFRAME repair,
--- and KE:MayReanchorAlone, ask in place of KE:CanReanchorNow(frame) before
--- `frame` moves alone: for a frame that moves only together with others. nil
--- removes it.
---@param frame Frame
---@param gate (fun(): boolean)?
function KE:SetAnchorGate(frame, gate) end

--- Whether a pass that moves `frame` alone may move it now: the gate
--- KE:SetAnchorGate named for it, or else KE:CanReanchorNow(frame).
---@param frame Frame
---@return boolean
function KE:MayReanchorAlone(frame) end

---@param anchorFrom string
---@return string
function KE:GetTextPointFromAnchor(anchorFrom) end

---@param anchorFrom string
---@return string
function KE:GetTextJustifyFromAnchor(anchorFrom) end

-- ─── Pixel-perfect helpers (Core/PixelPerfect.lua) ───────
--- Live size of 1 screen pixel in addon coords: 768 / (physH * effScale).
--- Use to snap sizes/offsets/borders onto the actual screen pixel grid.
---@return number
function KE:GetPixelSize() end

--- Symmetric rounding around zero: snaps `value` to the nearest pixel
--- multiple using the cached pixel size from KE:GetPixelSize.
---@param value number?
---@return number
function KE:PixelSnap(value) end

--- Snaps `frame`'s current position to the integer screen-pixel grid by
--- nudging its stored SetPoint offset. Called automatically by
--- KE:ApplyFramePosition; also exposed for direct per-frame use.
---@param frame Frame?
function KE:SnapFrameToPixels(frame) end

-- ─── Edit-mode overlay geometry (Core/Globals.lua) ───────
--- Four SIGNED edge insets for an icon grid pinned to one corner of its own
--- container and growing away from it. The pair on each axis cancels, so the
--- box slides with the grid rather than growing to the union of the two.
---@param cols number?
---@param rows number?
---@param size number?
---@param spacing number?
---@param pin string?
---@param growLeft boolean
---@param growUp boolean
---@return number left, number right, number top, number bottom
function KE:GetGridOverlayInset(cols, rows, size, spacing, pin, growLeft, growUp) end

--- How far a fixed-size decoration hung outside one edge of a host reaches
--- past that edge, and past each of the two perpendicular edges. Both
--- non-negative; the caller decides which edges they land on.
---@param size number?
---@param gap number?
---@param hostSize number?
---@return number outward, number cross
function KE:GetSideDecorationInset(size, gap, hostSize) end

--- One snap decision shared by the live drag and the commit, so the two can
--- only ever agree. Pure: the caller supplies the grid in `context`.
---@param x number desired center, in the caller's units (UIParent's, or the frame's own for an own-scale drag)
---@param y number
---@param context table? { enabled, spacing, originX, originY, candidatesX,
---       candidatesY, edgeLeft, edgeCenterX, edgeRight, edgeBottom,
---       edgeCenterY, edgeTop, thresholdScale }
---@param suppressed boolean? true while the suppress modifier is held
---@return number snappedX
---@return number snappedY
---@return boolean onCenterX true only when the result is the origin itself
---@return boolean onCenterY
---@return number? guideX nil unless an element won this axis
---@return number? guideY
function KE:SnapCenter(x, y, context, suppressed) end

--- Resolves an arrow key and the modifier state into a nudge delta. nil for
--- any other key, so one call both recognizes an arrow and resolves it.
---@param key string?
---@param ctrlDown boolean?
---@return number? deltaX
---@return number? deltaY
function KE:ArrowNudgeDelta(key, ctrlDown) end

--- Turns an absolute center into the two offsets a SetPoint stores. Pure by
--- contract: calls no API, so the caller proves every number clean first.
---@param centerX number
---@param centerY number
---@param anchorFrom string
---@param anchorTo string
---@param frameWidth number
---@param frameHeight number
---@param parentLeft number
---@param parentBottom number
---@param parentWidth number
---@param parentHeight number
---@return number offsetX
---@return number offsetY
function KE:ResolveAnchorOffsets(centerX, centerY, anchorFrom, anchorTo,
                                frameWidth, frameHeight,
                                parentLeft, parentBottom, parentWidth, parentHeight) end

---@param centerX number
---@param centerY number
---@param anchorFrom string
---@param anchorTo string
---@param frameWidth number
---@param frameHeight number
---@param parentLeft number
---@param parentBottom number
---@param parentWidth number
---@param parentHeight number
---@return number offsetX
---@return number offsetY
---@return number representedX
---@return number representedY
function KE:ResolveRepresentablePlacement(centerX, centerY, anchorFrom, anchorTo,
                                frameWidth, frameHeight,
                                parentLeft, parentBottom, parentWidth, parentHeight) end

-- ─── GUI helpers ─────────────────────────────────────────
-- Accepts both FontStrings and EditBoxes — both expose SetFont. The
-- callers in Core/Widgets.lua use it on EditBoxes (the search/import
-- inputs) where the underlying type is `EditBox & BackdropTemplate`.
---@param fontStr FontString|EditBox
---@param size string|number  -- "small" | "normal" | "large", or a point size
function KE:ApplyThemeFont(fontStr, size) end

-- Matches the real signature in Core/Widgets.lua. Most params are optional;
-- the common usage shape is
--   KE:CreatePrompt(title, text, false, nil, false, nil, nil, nil, nil,
--                   onAccept, onCancel, "Accept", "Cancel")
---@param title string
---@param text string
---@param showEditBox boolean?
---@param editBoxLabelText string?
---@param useTexture boolean?
---@param texturePath string?
---@param textureSizeX number?
---@param textureSizeY number?
---@param textureColor number[]?
---@param onAccept function?
---@param onCancel function?
---@param acceptText string?
---@param cancelText string?
---@param showSecondEditBox boolean?
---@param secondEditBoxLabel string?
---@param opts { acceptColor: number[]?, cancelColor: number[]?, closeIsNeutral: boolean?, requireTyped: string?, onSecondTextChanged: fun(text: string, dialog: Frame)?, waitIfBusy: boolean?, parkKey: string?, acceptOnly: boolean?, onShown: fun()? }?
function KE:CreatePrompt(title, text, showEditBox, editBoxLabelText, useTexture, texturePath, textureSizeX,
                              textureSizeY, textureColor, onAccept, onCancel, acceptText, cancelText,
                              showSecondEditBox, secondEditBoxLabel, opts) end

--- True only when `typed` equals `required` exactly (Core/Widgets.lua): the
--- gate behind a prompt's `opts.requireTyped`.
---@param typed string?
---@param required string?
---@return boolean
function KE.PromptTypedGateOpen(typed, required) end

--- True when a prompt raised with opts.waitIfBusy must wait because another
--- prompt is showing, combat is on, or others already wait (Core/Widgets.lua).
---@param waitIfBusy boolean?
---@param promptShowing boolean
---@param inCombat boolean?
---@param queued boolean?
---@return boolean
function KE.PromptWaits(waitIfBusy, promptShowing, inCombat, queued) end

--- Appends a waiting prompt's packed arguments after removing any entry with
--- the same non-nil `accept`; false, with nothing added, when the queue holds
--- `cap` entries (Core/Widgets.lua).
---@param queue table[]
---@param entry table
---@param cap integer
---@return boolean
function KE.PromptQueueAdd(queue, entry, cap) end

--- Removes the entry whose `accept` is `accept`, keeping the order of the
--- rest; a nil `accept` removes nothing (Core/Widgets.lua).
---@param queue table[]
---@param accept function?
function KE.PromptQueueRemove(queue, accept) end

--- Removes and returns the oldest waiting entry, or nil (Core/Widgets.lua).
---@param queue table[]
---@return table?
function KE.PromptQueueTake(queue) end

--- Keeps a prompt the full queue refused, replacing any parked entry with the
--- same `key` or the same non-nil `accept` (Core/Widgets.lua).
---@param parked table[]
---@param entry table
---@param key string
function KE.PromptPark(parked, entry, key) end

--- Moves parked entries into `queue`, oldest first, while it holds fewer than
--- `cap` (Core/Widgets.lua).
---@param parked table[]
---@param queue table[]
---@param cap integer
function KE.PromptUnpark(parked, queue, cap) end

--- Makes a prompt wait: appended to `queue`, or parked when the queue holds
--- `cap` entries and `entry.parkKey` is set; false when refused (Core/Widgets.lua).
---@param queue table[]
---@param parked table[]
---@param entry table
---@param cap integer
---@return boolean
function KE.PromptHold(queue, parked, entry, cap) end

--- Closes the prompt, shown or waiting, whose accept callback is `accept`,
--- running neither callback (Core/Widgets.lua).
---@param accept function?
function KE:ClosePromptIfOwner(accept) end

--- Wraps KE:CreatePrompt with the standard reload-required chrome
--- (Core/Widgets.lua). Returns the singleton prompt dialog frame.
---@param reason string?
---@return Frame
function KE:CreateReloadPrompt(reason) end

--- A new Reload Now accept for a module's own reload prompt. Its click asks
--- for the reload first, as the shared prompt's does, then runs `work`
--- (Core/Widgets.lua).
---@param work fun()?
---@return fun()
function KE:NewReloadAccept(work) end

--- Whether `accept` came from KE:NewReloadAccept, which makes its prompt a
--- reload prompt (Core/Widgets.lua).
---@param accept function?
---@return boolean
function KE.IsReloadAccept(accept) end

--- The prompt accept click: on a reload prompt `reload` first, then
--- `closePrompt(dialog, false)`, then the accept it returns, with the edit box
--- texts the prompt's mode passes (Core/Widgets.lua).
---@param dialog table
---@param closePrompt fun(dialog: table, runCancel: boolean): function?
---@param reload fun()
function KE.RunPromptAccept(dialog, closePrompt, reload) end

--- The skinning reload prompt; `extra` is appended to its text
--- (Core/Widgets.lua).
---@param extra string?
---@return Frame
function KE:SkinningReloadPrompt(extra) end

--- Reloads the UI. For a click or keypress only, as its first step; an event
--- or timer caller opens KE:CreateReloadPrompt instead (Core/Widgets.lua).
function KE:ReloadUI() end

--- Marks a reload as owed. Skinning toggles call this instead of prompting;
--- the GUI frame's OnHide raises one prompt for the whole session.
function KE:FlagReloadNeeded() end

--- Raises the deferred prompt if one is owed, and clears the flag.
---@return Frame?
function KE:FlushPendingReloadPrompt() end

-- ─── Nicknames (Core/Nicknames.lua) ──────────────────────
--- Normalized key ("Name-NormalizedRealm") from a raw name STRING ("Name" or
--- "Name-Realm"; the realm side is normalized defensively). Pure string
--- helper; nil when either side is unresolvable.
---@param rawName string?
---@param fallbackRealm string? # normalized realm for suffix-less names
---@return string?
function KE:BuildNicknameKey(rawName, fallbackRealm) end

-- ─── Versions (Core/VersionCompare.lua) ────────────────────
--- Numeric-segment version compare; a missing segment counts as 0 and an
--- unparseable value sorts lowest.
---@param a string?
---@param b string?
---@return number # -1 | 0 | 1
function KE:CompareVersions(a, b) end

--- The newest version another copy reported that is newer than the installed
--- one, or nil (Modules/Core/VersionCheck.lua).
---@return string?
function KE:GetNewerVersion() end

-- ─── Skinning (Modules/Skinning/DarkTheme/EUIWindows.lua) ──────────
--- Pure. Which of our skin keys EllesmereUI already covers.
---@param env { loaded: boolean, version: string?, getStyle: (fun(euiKey: string): string?)? }
---@return table set # [skinKey] = euiKey (unfiltered row) | resolved record
---                   { euiKey, addons, partialLabel, partialTooltip }
---                   (filtered row); never nil
function KE:BuildSkinSuppressionSet(env) end

--- Live. Reads the globals, resolves once, caches on KE.Skins.suppressed.
---@return table set # [skinKey] = euiKey | resolved record; never nil
function KE:ResolveSkinSuppression() end

--- Nothing outside Modules/Skinning/DarkTheme/EUIWindows.lua may index
--- KE.Skins.suppressed directly -- these two accessors are the only
--- shape-safe reads of it.
--- Is THIS ONE registration suppressed? Returns the owning euiKey string
--- when it is, nil when it is not.
---@param key string # skin key (KE.Skins.skinIndex / skinStatus key)
---@param addon string? # the Blizzard addon this registration came from
---@return string? euiKey
function KE.Skins.GetSuppression(key, addon) end

--- How much of `key` does EllesmereUI own?
---@param key string
---@return string state # "none" | "full" | "partial"
---@return string? euiKey
---@return string? partialLabel
---@return string? partialTooltip
function KE.Skins.GetSuppressionState(key) end

-- ─── Skinning (Modules/Skinning/SkinAPI.lua) ──────────────
--- Mutates the palette in place, then repaints only cached backdrops still
--- wearing the old color. Re-colors every skinned window with no reload.
---@param bg number[]?     {r,g,b,a} or nil to leave unchanged
---@param border number[]? {r,g,b,a} or nil to leave unchanged
function KE.Skins.SetSkinColors(bg, border) end

--- Paints tex the border color now and again whenever the border color
--- changes (KE.Skins.SetSkinColors with a border, KE.Skins.RefreshPalette).
---@param tex Texture?  nil is ignored
function KE.Skins.PaintBorder(tex) end

--- Re-applies every registered string with no reload.
---@param face string?    LibSharedMedia font name, "" for the addon's own font, nil to leave unchanged
---@param size number?    base size 8-20, nil to leave unchanged
---@param outline string? "NONE" | "OUTLINE" | "THICK", nil to leave unchanged
function KE.Skins.SetSkinFont(face, size, outline) end

--- Puts a plate one frame level below its owner, floored at 0. Writes only
--- when the level differs.
---@param owner Frame?  nil returns nil
---@param plate Frame?  defaults to the owner's KE backdrop
---@return Frame? plate # nil when there is no owner or no plate
function KE.Skins.RelevelPlate(owner, plate) end

--- Removes every mask texture from tex.
---@param tex Texture?  nil, or a region without mask methods, is ignored
function KE.Skins.ClearMasks(tex) end

--- A skin body returns this when its window or addon is missing, so verify
--- reads "skipped (<reason>)" instead of "ok".
---@param reason string?  defaults to "no reason given"
---@return table sentinel
---@return string reason
function KE.Skins.Skip(reason) end

--- A vertical line one physical pixel wide on host, created once and returned
--- on every call. Its width follows the host's scale; color and anchors are
--- fixed at creation.
---@param host Frame?  nil returns nil
---@param align "LEFT"|"CENTER"|"FROM_CENTER"  LEFT: host's left edge; CENTER: centered; FROM_CENTER: left edge on the center line
---@param color number[]  {r,g,b,a}
---@return Texture? line
function KE.Skins.VerticalLine(host, align, color) end

-- ─── Skinning (Modules/Skinning/DarkTheme/Frames/LFG.lua) ──────────
--- Repaints the Group Finder search rows and role count strips with the
--- current set. Applicant role buttons keep Blizzard's art.
function KE.Skins.RefreshLFGRoleIcons() end

-- ─── Skinning (Modules/Skinning/Chat/ChatRoleIcons.lua) ───────
--- Builds the chat role icon escape strings for one set.
---@param set string
---@return table<string, string>
function KE.BuildChatRoleIconStrings(set) end

--- Cache keys for one group member's chat role icon: the bare name, and the
--- name qualified with a normalized realm. playerRealm substitutes for a
--- missing member realm. With surnames on, realm is the member's surname and
--- the one key is the joined full name. Callers must pass already-guarded
--- plain values.
---@param name string?
---@param realm string?
---@param playerRealm string?
---@param surnames boolean?
---@return string|nil bareKey
---@return string|nil qualifiedKey
function KE.ChatRoleIconKeys(name, realm, playerRealm, surnames) end

---@param text string|nil
---@return boolean
function KE.ChatRecallStores(text) end

---@param text string|nil
---@param restricted boolean
---@return boolean
function KE.ChatRecallRefused(text, restricted) end

---@param text string
---@return string
function KE.SanitizeCopyLine(text) end

--- Accepts or refuses one chat member by identity readability.
---@param role any
---@param name any
---@param realm any
---@return string|nil name
---@return string|nil realm
function KE.AcceptChatMember(role, name, realm) end

-- ─── Skinning (Modules/Skinning/DarkTheme/RoleIconSamples.lua) ───────
--- Returns the selected role icon set: any key of KE.ROLE_ICON_ART, or
--- "blizzard" or "circle". Falls back to "modern" for anything else.
---@return string
function KE.Skins.GetRoleIconSet() end

--- Builds one role icon set's dropdown label: three inline icons, no text.
---@param set string
---@return string
function KE.BuildRoleIconSample(set) end

-- ─── KitnEssentials AceAddon globals ──────────────────────
---@class KitnEssentials
---@field db AceDB
KitnEssentials = {}

---@param name string
---@param ... string
---@return AceModule
function KitnEssentials:NewModule(name, ...) end

---@param name string
---@param silent boolean?
---@return AceModule?
function KitnEssentials:GetModule(name, silent) end

---@param name string
function KitnEssentials:EnableModule(name) end

---@param name string
function KitnEssentials:DisableModule(name) end

---@return KE
function KitnEssentials:GetNamespace() end

--- The live theme accent (Core/Main.lua), each value from 0 to 1.
---@return number r
---@return number g
---@return number b
function KitnEssentials:GetThemeAccent() end

--- fn runs with the accent after every theme refresh; registering the same
--- function again does nothing.
---@param fn fun(r: number, g: number, b: number)
function KitnEssentials:RegisterThemeCallback(fn) end

-- AceModule shape (what every KE:NewModule() returns).
-- Module-specific methods (function MOD:UpdateTicks() etc.) are not
-- declared here; `undefined-field` is disabled in .wowluarc.json so the
-- per-module method explosion doesn't flood the Problems panel.
---@class AceModule
---@field db table
---@field name string
local AceModule

---@return boolean
function AceModule:IsEnabled() end

---@param state boolean
function AceModule:SetEnabledState(state) end

--- Ace3 RegisterEvent: handler may be a string (method name on self),
--- a function, or omitted (Ace looks for self[event] as the handler).
---@param event string
---@param handler? string|function
function AceModule:RegisterEvent(event, handler) end

function AceModule:UnregisterAllEvents() end

-- AceHook-3.0 supports two argument shapes:
--   self:Hook(funcName, handler?)         — hooks _G[funcName]
--   self:Hook(object, method, handler?)   — hooks object[method]
-- Same for SecureHook / RawHook / HookScript / SecureHookScript.
-- The wowlua-ls built-in Ace3 stub only exposes the 3-arg object form,
-- so we add the 1-arg-string overload here so call sites like
-- `self:SecureHook("TalkingHead_LoadUI", fn)` don't flag.
---@overload fun(self: AceModule, functionName: string, handler: function|string?)
---@param object table
---@param method string
---@param handler function|string?
function AceModule:SecureHook(object, method, handler) end

---@overload fun(self: AceModule, functionName: string, handler: function|string?)
---@param object table
---@param method string
---@param handler function|string?
function AceModule:Hook(object, method, handler) end

--- RawHook additionally accepts a hookSecure boolean, either as a 3rd arg
--- after the object/method/handler form or, string-object shorthand, right
--- after the handler: `self:RawHook(functionName, handler, hookSecure)`.
---@overload fun(self: AceModule, functionName: string, handler: function|string?, hookSecure: boolean?)
---@param object table
---@param method string
---@param handler function|string?
---@param hookSecure boolean?
function AceModule:RawHook(object, method, handler, hookSecure) end

---@param msg string
function AceModule:Hide(msg) end

-- Module lifecycle fields cleared back to nil on disable.
---@class CharacterPanel
---@field _decimalIlvlHooked boolean?

---@class MapScale
---@field _regenPending boolean?

-- Automation's transform picker is a cross-module public surface (the GUI
-- reads it from a different file in Task 4), unlike the module-private
-- methods the AceModule note above says to skip. GetHideTransformItem is a
-- PLAIN FUNCTION field (dot call); SetHideTransformItem is a METHOD (colon
-- call) -- the GUI depends on that asymmetry.
---@class Automation: AceModule
---@field HideTransformsData { order: string[], labels: table<string, string>, items: table[] }
local Automation

---@param key string
---@return boolean
function Automation.GetHideTransformItem(key) end

---@param key string
---@param enabled boolean
function Automation:SetHideTransformItem(key, enabled) end

-- ---------------------------------------------------------------------------
-- Backfilled public KE: methods, grouped by source file. The pre-commit hook
-- refuses a new `function KE:Name` whose name is absent from this file.
-- ---------------------------------------------------------------------------

-- Core/AddonTheme.lua
---@param key string
---@return any color # number[] for a color key, or the raw scalar/boolean ThemeDefaults value
function KE:GetThemeColor(key) end

function KE:RefreshTheme() end

--- The color the skinning palette receives: the accent, or the neutral
--- when TintSkins is off.
---@return number[] color
function KE:GetSkinBrandColor() end

---@param enabled boolean
function KE:SetTintSkins(enabled) end

---@param mode string
function KE:SetThemeMode(mode) end

---@param presetName string
function KE:SetThemePreset(presetName) end

---@param key string
---@param r number
---@param g number
---@param b number
---@param a number?
function KE:SetCustomColor(key, r, g, b, a) end

function KE:CopyPresetToCustom() end

function KE:ResetTheme() end

function KE:NotifyThemeChange() end

---@param fn fun(r: number, g: number, b: number)
function KE:AddThemeCallback(fn) end

-- Core/Colors.lua
---@return number[]
function KE:GetPlayerClassColor() end

---@param classToken string?
---@return number[]
function KE:GetClassColor(classToken) end

---@param classToken string?
---@return string
function KE:GetClassColorHex(classToken) end

---@param text string
---@param classToken string?
---@return string
function KE:ColorTextByClass(text, classToken) end

---@param r number?
---@param g number?
---@param b number?
---@return string
function KE:RGBAToHex(r, g, b) end

---@param r number?
---@param g number?
---@param b number?
---@return string
function KE:ColorCode(r, g, b) end

---@param text string
---@param r number?
---@param g number?
---@param b number?
---@return string
function KE:WrapColor(text, r, g, b) end

---@return string
function KE:GetThemeColorHex() end

--- Accepts an {r,g,b,a} table, a hex string ("#RRGGBB"/"#RRGGBBAA"), or
--- 0-1 or 0-255 numeric components.
---@param r number|string|table
---@param g number?
---@param b number?
---@param a number?
---@return any color # CreateColor(...) ColorMixin
function KE:CreateColor(r, g, b, a) end

---@param Min number
---@param Max number
---@param ... any
---@return number r
---@return number g
---@return number b
function KE:ColorGradient(Min, Max, ...) end

-- Core/Conflicts.lua
--- Builds the ordered list of conflict prompts to raise.
---@param env table # { profile: table, isLoaded: fun(addonName: string, resolver: table?): boolean, shouldNotLoad: boolean? }
---@return table queue array of { module, label, dbPath, source, resolver, setting }; never nil
function KE:BuildConflictQueue(env) end

---@param moduleName string
---@param env table?
---@return string|nil rival the rival addon's folder name
function KE:GetModuleConflict(moduleName, env) end

---@param moduleName string
---@param env table?
---@return string|nil rival the rival addon's folder name
function KE:GetRunningRival(moduleName, env) end

---@param addonName string
---@return string label what the player calls this addon
function KE:GetConflictAddonLabel(addonName) end

---@return table nodes object ID to { category, skill needed }
function KE.GetWorldHighlightsNodes() end

--- Rescans and raises any outstanding conflict prompts.
function KE:ScanAddonConflicts() end

--- The saved table of the other addon that dresses RestedXP, or nil.
---@return table|nil
function KE:RestedXPRivalSettings() end

-- Core/Defaults.lua
---@return table Defaults
function KE:GetDefaultDB() end

-- Core/Globals.lua
--- Returns the LSM font NAME a module is configured with, never a file path.
---@param moduleDB table?
---@return string? fontName
function KE:GetEffectiveFont(moduleDB) end

---@return boolean?
function KE:IsEditModeActive() end

function KE:Init() end

---@param anchor string?
---@return string
function KE:GetPointFromAnchor(anchor) end

---@param name string?
---@param mapID number?
---@return string?
function KE:AbbreviateDungeonName(name, mapID) end

---@param name string?
---@return number?
function KE:GetChallengeMapIDByName(name) end

---@param dungeonKey string?
---@return string?
function KE:GetDungeonShortName(dungeonKey) end

---@param itemId string?
---@return string? sectionId
function KE:GetSectionForItem(itemId) end

--- Whether this load runs a feature: a module, sidebar row, sub-tab or
--- optional integration id. A retail load admits every id but a Forever-only
--- one; a baseline load (KE.BASELINE_LOAD) only the baseline. Decided once per
--- session; saved flags never change it.
---@param featureId string?
---@return boolean available
---@return string? reason
function KE:IsFeatureAvailable(featureId) end

--- True after a baseline load (KE.BASELINE_LOAD), the availability policy's
--- own answer; for a branch that picks a Forever value.
---@return boolean
function KE:IsBaselineLoad() end

--- How an import or export judges a top-level profile block: "core" always
--- stays, "nested" is judged per sub-block, "feature" follows the owner id
--- returned with it (Core/Availability.lua).
---@param key string
---@return string kind
---@return string? owner
---@return boolean? mapped
function KE:ProfileBlockOwner(key) end

--- Turns on per-spec profiles for db where this client admits them; false
--- when the library is absent or the feature is withheld.
---@param db AceDB
---@return boolean enhanced
function KE:EnhanceDualSpec(db) end

--- The entries ({ id = ... }) this client admits; the same list when it
--- withholds nothing. A retail load withholds only Forever-only entries.
---@param entries table[]
---@return table[]
function KE:FilterAvailableEntries(entries) end

--- The entries ({ key = ... }) whose skin key this client admits, in input
--- order; always a new table.
---@param entries table[]
---@return table[]
function KE:FilterAvailableFrameSkins(entries) end

--- Whether a skin registered under key may run and show a Frame Skins row.
--- A retail load admits every key except a Forever-only window's; a baseline
--- load only its admitted window and addon skins.
---@param key string?
---@return boolean available
function KE:IsFrameSkinAvailable(key) end

---@param value any
---@return number
function KE:RoundOffset(value) end

---@param point string?
---@return number x, number y
function KE:GetAnchorFractions(point) end

---@param hostPoint string?
---@param elementPoint string?
---@param xOffset number?
---@param yOffset number?
---@param elementW number?
---@param elementH number?
---@param hostW number?
---@param hostH number?
---@return number left, number right, number top, number bottom
function KE:GetTextOverlayInset(hostPoint, elementPoint, xOffset, yOffset,
                                elementW, elementH, hostW, hostH) end

---@param grid number[] four numbers, left/right/top/bottom
---@param elements number[][] zero or more of the same shape
---@return number left, number right, number top, number bottom
function KE:CombineOverlayInsets(grid, elements) end

---@param fontString FontString?
---@return string?
function KE:FontKey(fontString) end

---@param cache table?
---@param role string?
---@param fontKey string?
---@param width number?
---@param height number?
function KE:CommitTextExtent(cache, role, fontKey, width, height) end

---@param fs FontString?
---@return number?, number?
function KE:MeasureFontString(fs) end

---@param unit string? "player" selects the character sheet; anything else, inspect
---@return boolean
function KE:EUISheetActive(unit) end

---@param unit string? "player" selects the character sheet; anything else, inspect
---@param element string # "ilvl" | "enchant" | "gems" | "track" | "missingEnchant" | "headerText" | "avgIlvl" | "socketPanel"
---@return boolean
function KE:EUIDrawsSlotElement(unit, element) end

---@return string? role "TANK", "HEALER" or "DAMAGER"; nil with no spec
function KE:GetPlayerSpecRole() end

---@return boolean
function KE:IsPlayerHealerSpec() end

---@return boolean
function KE:IsPlayerTankSpec() end

--- The Forever role rule: the spec library's talent role as it is; with no
--- answer, "DAMAGER" for a character with a spec and nil without one.
---@param libraryRole string?
---@param hasSpec boolean
---@return string?
function KE:ResolveForeverRole(libraryRole, hasSpec) end

---@param enabledSpecs table<number, boolean>?
---@param specId number?
---@return boolean
function KE:IsSpecEnabled(enabledSpecs, specId) end

---@return number?
function KE:GetPlayerSpecId() end

---@param template string? XML template the caller's frames also need
---@return boolean
function KE:AuraContainersAvailable(template) end

---@return boolean
function KE:InRealInstancedContent() end

--- forceContext (optional): "HEALER" / "DEFAULT" overrides the live spec-driven
--- resolution; nil resolves live (UseHealerPosition + current spec).
---@param db table
---@param forceContext string?
---@return table posConfig
---@return string? anchorFrameType
---@return string? parentFrame
---@return string? strata
function KE:GetActivePositionConfig(db, forceContext) end

---@param frame Frame
---@param db table
---@param setParent boolean?
function KE:ApplyActivePosition(frame, db, setParent) end

-- Core/Interrupts.lua
--- Ordered list of { id, cd } entries to try in priority order, or nil when
--- the spec is unknown or has no candidate (a tracker kick is none).
---@param specID number
---@return { id: number, cd: number }[]?
function KE:GetInterruptCandidatesForSpec(specID) end

--- Union of all candidate IDs, the tracker kick and announce extras for one
--- spec, or nil when unknown.
---@param specID number
---@return table<number, true>?
function KE:GetInterruptSpellSet(specID) end

--- The candidate whose id is trackedID, else the first candidate.
---@param candidates { id: number, cd: number }[]
---@param trackedID number?
---@return { id: number, cd: number }?
function KE:PickTrackedKick(candidates, trackedID) end

--- The kick a cooldown tracker shows for a spec whose pet it cannot see: the
--- `tracked` candidate, else the first; the spec's tracker kick when it has
--- no candidate; nil when the spec has no kick.
---@param specID number
---@return { id: number, cd: number }?
function KE:GetTrackedKickForSpec(specID) end

--- Every candidate and tracker kick ID across specs (announce extras excluded).
--- Callers treat the returned table as read-only.
---@return table<number, true>
function KE:GetInterruptKickSpellSet() end

--- The spell ID a cooldown tracker keys a kick on (aliases collapsed).
---@param spellID number
---@return number
function KE:GetCanonicalKickSpell(spellID) end

--- One kick's cooldown for a spec, alias-aware; nil when the spec lacks it.
---@param specID number?
---@param kickID number
---@return number?
function KE:GetKickCooldownForSpec(specID, kickID) end

--- A spec's talent-added kicks, or nil.
---@param specID number
---@return { id: number, cd: number, requires: number }[]?
function KE:GetExtraKicksForSpec(specID) end

--- The entry for a talent-added kick, or nil.
---@param spellID number
---@return { id: number, cd: number, requires: number }?
function KE:GetExtraKick(spellID) end

--- The largest table cooldown of a canonical kick ID, or nil when unknown.
---@param kickID number
---@return number?
function KE:GetKickCooldownCap(kickID) end

--- The first candidate isKnown accepts whose `forms` list, when present,
--- holds formID. A nil or secret formID meets no `forms` list. A `shield`
--- candidate also needs hasShield() to return true; without a reader it is
--- skipped. The reader runs at most once. Pure.
---@param candidates { id: number, cd: number, forms: number[]?, shield: boolean? }[]
---@param isKnown fun(spellID: number): boolean
---@param formID number?
---@param hasShield (fun(): boolean)?
---@return { id: number, cd: number, forms: number[]?, shield: boolean? }?
function KE:SelectInterruptCandidate(candidates, isKnown, formID, hasShield) end

--- The player's kick for a spec: the first candidate in the player or pet
--- spellbook whose form condition the current shapeshift form meets and,
--- for a shield kick, with a shield equipped; or nil.
---@param specID number?
---@return { id: number, cd: number, forms: number[]?, shield: boolean? }?
function KE:ResolvePlayerInterrupt(specID) end

--- The Kick Tracker's definition of a canonical kick: `base` seconds, an
--- optional `specBase`, talent `modifiers` and a `success` rule; nil when the
--- kick has none.
---@param kickID number
---@return { base: number, specBase: table<number, number>?, modifiers: { talent: number, seconds: number?, multiplier: number? }[]?, success: { talent: number, seconds: number }? }?
function KE:GetKickDefinition(kickID) end

--- The talents to inspect for a spec's kicks, as a set; empty when none.
--- Callers treat the returned table as read-only.
---@param specID number
---@return table<number, true>
function KE:GetKickTalentDemand(specID) end

--- The form a Forever stance or form spell gives, and whether that form
--- cannot be left; nil for any other spell, a nil id and on retail.
---@param spellID number?
---@return number? formID
---@return boolean? fixed
function KE:GetShapeshiftFormOfSpell(spellID) end

-- Modules/DungeonTools/PlateAnchor.lua
--- The health bar a nameplate addon draws for this plate, to anchor icons
--- beside; the plate itself when none is usable, nil without a plate. On
--- EllesmereUI Nameplates, also that addon's own plate frame.
---@param plate table?
---@return table? anchor
---@return table? euiPlate
function KE:ResolvePlateAnchor(plate) end

-- Core/Main.lua
function KE:SetupMinimapIcon() end

-- Core/Nicknames.lua
---@param unit string Unit token (e.g., "player", "party2")
---@return string name Nickname from the external provider, else raw UnitName
function KE:GetNicknameOrName(unit) end

---@param subject string Unit token, "Name" or "Name-Realm"
---@return string|nil nickname Plain nickname from the external provider, or nil
function KE:GetNSRTNickname(subject) end

---@param foreign string|nil Nickname from the external provider
---@param realName string|nil Plain name the provider was asked about
---@return string|nil nickname The provider's nickname, or nil when it only echoes the name
function KE:ResolveNicknamePrecedence(foreign, realName) end

function KE:RefreshNicknameTags() end

-- Core/PixelPerfect.lua
function KE:UpdatePixelCache() end

--- Ideal UI scale (768 / physH). Used for scrollbar step clamping.
---@return number
function KE:GetPixelScale() end

--- Snaps to the nearest even pixel multiple.
---@param value number?
---@return number
function KE:PixelSnapEven(value) end

--- Floors to a half-pixel boundary.
---@param value number?
---@return number
function KE:PixelHalfFloor(value) end

---@param value number?
---@param dim number?
---@return number?
function KE:PixelSnapCenter(value, dim) end

---@param obj Frame
---@param anchor string
---@param p1 Frame|number?
---@param p2 string|number?
---@param p3 number?
---@param p4 number?
function KE:PixelPoint(obj, anchor, p1, p2, p3, p4) end

---@param frame Frame
---@param w number
---@param h number?
function KE:PixelSize(frame, w, h) end

---@param frame Frame
---@param w number
function KE:PixelWidth(frame, w) end

---@param frame Frame
---@param h number
function KE:PixelHeight(frame, h) end

---@param obj Frame
---@param anchor Frame?
---@param xOff number?
---@param yOff number?
function KE:PixelInside(obj, anchor, xOff, yOff) end

---@param obj Frame
---@param anchor Frame?
---@param xOff number?
---@param yOff number?
function KE:PixelOutside(obj, anchor, xOff, yOff) end

--- Backwards-compat alias for PixelSnap.
---@param value number?
---@return number
function KE:PixelRound(value) end

---@return number
function KE:PixelBestSize() end

---@param tex Texture
function KE:DisableTextureSnap(tex) end

function KE:ResnapAllBorders() end

-- Core/Secret.lua
---@secret-guard value is-secret
---@param value any
---@return boolean
function KE:IsSecretValue(value) end

---@secret-guard value accessible
---@param value any
---@return boolean
function KE:NotSecretValue(value) end

---@secret-guard value accessible
---@param value any
---@return boolean
function KE:IsSafeValue(value) end

---@secret-guard object is-secret
---@param object any
---@return boolean
function KE:IsSecretTable(object) end

---@secret-guard object accessible
---@param object any
---@return boolean
function KE:NotSecretTable(object) end

---@secret-guard value accessible
---@param value any
---@return boolean
function KE:CanAccessValue(value) end

---@secret-guard value is-secret
---@param value any
---@return boolean
function KE:CanNotAccessValue(value) end

---@param object any
---@return boolean?
function KE:HasSecretValues(object) end

---@param object any
---@return boolean
function KE:NoSecretValues(object) end

--- True when `frame`'s parent is `parent`. A secret or unreadable parent
--- counts as not the same.
---@param frame any a region
---@param parent any
---@return boolean
function KE:SameParent(frame, parent) end

---@param body any text to wrap, secret or not
---@param prefix string|nil
---@param suffix string|nil
---@return any|nil joined
function KE:WrapSecretText(body, prefix, suffix) end

---@return boolean
function KE:AreAuraIdentitiesHidden() end

--- The identifier is whatever the guarded query passes: id, name, name with
--- subtext, or link.
---@param spellIdentifier any
---@return boolean
function KE:IsAuraHiddenForSpell(spellIdentifier) end

---@param unit any
---@param updateInfo table?
---@return boolean
function KE:IsUnreadableAuraPayload(unit, updateInfo) end

---@param unit string
---@return string?
function KE:GetSafeUnitName(unit) end

---@param unit string
---@return string?
function KE:GetSafeUnitGUID(unit) end

---@param fontString FontString
---@return string?
function KE:GetSafeText(fontString) end

--- Calls `fn(...)` under pcall. The first failure under each `label` in a
--- session goes to the game's error handler; the call's results are returned.
---@param label string
---@param fn function
---@param ... any
---@return boolean ok
---@return any ...
function KE:SafeCall(label, fn, ...) end

--- 0 = none, 1 = partial, 2 = full.
---@return number
function KE:GetRestrictionState() end

---@return boolean
function KE:IsFullyRestricted() end

---@return boolean
function KE:IsRestricted() end

---@return boolean
function KE:CanMakeProtectedCalls() end

--- targetState: 0 = run when fully clear, 1 = run when partial or clear.
---@param targetState number
---@param callback fun()?
function KE:DeferUntilUnrestricted(targetState, callback) end

-- True while a chat send would be refused: chat lockdown, or a Chat, keystone
-- or encounter restriction.
---@return boolean
function KE:IsChatMessagingLocked() end

---@param callback fun(newState: number, oldState: number)?
function KE:RegisterRestrictionListener(callback) end

---@param callback fun(newState: number, oldState: number)?
function KE:UnregisterRestrictionListener(callback) end

-- Core/TextureSnap.lua
---@param obj Frame|Texture?
function KE:DisablePixelSnap(obj) end

-- Core/Widgets.lua
---@param timer number
---@param text string
---@param fontSize number
---@param parentFrame Frame?
---@param xOffset number?
---@param yOffset number?
---@return Frame?
function KE:CreateMessagePopup(timer, text, fontSize, parentFrame, xOffset, yOffset) end

-- Modules/QoL/QualityOfLife/SlashCommands.lua
---@return boolean
function KE:HasAuraAddon() end

function KE:ApplySlashCommands() end
