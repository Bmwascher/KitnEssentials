-- ╔══════════════════════════════════════════════════════════╗
-- ║  Conflicts.lua                                           ║
-- ║  Purpose: Detect rival addons that duplicate a KE        ║
-- ║           module's job, and let the user pick one.       ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

---------------------------------------------------------------------------------
-- A rival addon doing the same job as a KE module is a user choice, not
-- something to resolve silently: a conflict raises a prompt offering both
-- owners. Prompting is state-driven -- it fires only while BOTH sides are
-- enabled -- so it self-silences after a choice and returns only if the user
-- deliberately re-enables both. Nothing is stored, so nothing goes stale.
--
-- Two deliberate omissions, both easy to "fix" back by mistake:
--   * ElvUI detection is deliberately absent. UseElvUI already hard-disables
--     every Skin* module, so a branch for it would be unreachable.
--   * skinGated entries are skipped while KE:ShouldNotLoadModule() is true.
--     The saved Enabled flag stays true when ElvUI holds the module inert, so
--     testing the flag alone would prompt about a conflict that is not
--     happening.
---------------------------------------------------------------------------------

-- Read on each call: an EllesmereUI profile switch can replace the table.
local function EUIKickTrackerConfig()
    local db = _G._EMT_AceDB
    local cfg = type(db) == "table" and type(db.profile) == "table" and db.profile.kickTracker
    if type(cfg) ~= "table" then return nil end
    return cfg
end

-- Read on each call: a profile switch in RareScanner replaces the table.
local function RareScannerGeneral()
    local aceAddon = LibStub and LibStub("AceAddon-3.0", true)
    local addon = aceAddon and aceAddon:GetAddon("RareScanner", true)
    local db = type(addon) == "table" and addon.db
    local profile = type(db) == "table" and db.profile
    local general = type(profile) == "table" and profile.general
    if type(general) ~= "table" then return nil end
    return general
end

-- Read on each call, and called with pcall: the table belongs to another addon.
local function GlimmerSettings()
    local ns = _G.NaowhForever
    local settings = type(ns) == "table" and ns.GlimmerSettings
    if type(settings) ~= "table" then return nil end
    return settings
end

local CONFLICTS = {
    {
        module = "SkinTooltips",
        label  = "Tooltip",
        -- KE's skinning DB is nested, so the path is data rather than a flat
        -- profile[moduleName] lookup.
        dbPath = { "Skinning", "Tooltips" },
        -- Skipped wholesale when ElvUI owns skinning.
        skinGated = true,
        -- EllesmereUIBlizzardSkin restyles GameTooltip with its own dark style,
        -- the same frames SkinTooltips restyles. The other three are outright
        -- tooltip replacements.
        addons = { "TipTac", "TinyTooltip", "TacoTip", "EllesmereUIBlizzardSkin" },
        -- Rivals that expose a switch for JUST the conflicting feature. Turning
        -- the whole addon off would be disproportionate here: EUI's Blizz UI
        -- Enhanced also skins the character sheet, inspect sheet, great vault,
        -- group finder, socket panel, dragon riding and diminishing returns, and
        -- a user who picked KE for TOOLTIPS did not ask to lose any of that.
        -- Rivals with no resolver (TipTac, TinyTooltip, TacoTip) still get the
        -- whole-addon disable, which is right -- they are tooltip addons and
        -- nothing else.
        resolvers = {
            EllesmereUIBlizzardSkin = {
                label = "EllesmereUI's tooltip reskin",
                -- EllesmereUIDB is that addon's saved variable; customTooltips
                -- is its "Reskin Tooltip" toggle, and its own source shows the
                -- toggle governs only the game tooltip.
                apply = function()
                    if type(_G.EllesmereUIDB) ~= "table" then return false end
                    _G.EllesmereUIDB.customTooltips = false
                    return true
                end,
                -- Stateless companion to apply(). Flipping the switch leaves the
                -- addon loaded AND enabled, so the enable-state half of
                -- deviation 8 cannot see the resolution -- without this the next
                -- scan would re-raise a conflict the user just settled. Mirrors
                -- EUI's own test: absent means ON, only a literal false is off.
                isActive = function()
                    return type(_G.EllesmereUIDB) ~= "table"
                        or _G.EllesmereUIDB.customTooltips ~= false
                end,
            },
        },
    },
    {
        module = "Chat",
        label  = "Chat",
        dbPath = { "Skinning", "Chat" },
        skinGated = true,
        addons = { "Prat-3.0", "Chatter", "Glass", "ls_Glass",
                   "BasicChatMods", "EllesmereUIChat" },
    },
    {
        module = "LFGReminder",
        label  = "Dungeon Teleport Reminder",
        -- Flat single-element path: this module's settings are top-level,
        -- unlike the two skinning rows above whose DB is nested.
        dbPath = { "LFGReminder" },
        -- Deliberately NOT skinGated. The two rows above are skinning
        -- modules that go inert under ElvUI, so prompting about them would
        -- be prompting about a conflict that is not happening. This module
        -- runs regardless of ElvUI, so the gate must not apply.
        addons = { "EllesmereUIQoL", "MythicPlusTweaks" },
        resolvers = {
            EllesmereUIQoL = {
                label = "EllesmereUI's teleport prompt",
                -- EllesmereUIQoL_TeleportPrompt keeps its settings at
                -- EllesmereUIDB.teleportPrompt and tests `enabled ~= false`,
                -- so it is ON unless explicitly switched off. Flip that one
                -- switch rather than disabling the whole addon: EllesmereUI
                -- QoL carries features unrelated to this prompt, and a user
                -- who picked KE for the teleport popup did not ask to lose
                -- them.
                apply = function()
                    if type(_G.EllesmereUIDB) ~= "table" then return false end
                    if type(_G.EllesmereUIDB.teleportPrompt) ~= "table" then
                        _G.EllesmereUIDB.teleportPrompt = {}
                    end
                    _G.EllesmereUIDB.teleportPrompt.enabled = false
                    return true
                end,
                -- Stateless companion to apply(). Flipping the switch leaves
                -- the addon loaded AND enabled, so the enable-state check in
                -- LiveEnv cannot see the resolution -- without this the next
                -- scan would re-raise a conflict the user just settled.
                -- Mirrors EUI's own test: absent means ON, only a literal
                -- false is off.
                isActive = function()
                    if type(_G.EllesmereUIDB) ~= "table" then return true end
                    local cfg = _G.EllesmereUIDB.teleportPrompt
                    return type(cfg) ~= "table" or cfg.enabled ~= false
                end,
            },
            MythicPlusTweaks = {
                label = "Mythic+ Tweaks' teleport popups",
                -- Its party popup and its Group Finder popup both repeat this
                -- module's; its chat lines and other modules stay. It keeps
                -- this settings table and reads it on each event, so the
                -- switches flip in place: a new table would never be read.
                -- Its loader keeps any table already here and fills only nil
                -- keys, so a missing level is created; a level that is not a
                -- table is left alone.
                apply = function()
                    if _G.MythicPlusTweaksDB == nil then _G.MythicPlusTweaksDB = {} end
                    local db = _G.MythicPlusTweaksDB
                    if type(db) ~= "table" then return false end
                    if db.moduleDb == nil then db.moduleDb = {} end
                    if type(db.moduleDb) ~= "table" then return false end
                    local cfg = db.moduleDb.DungeonTeleports
                    if cfg == nil then
                        cfg = {}
                        db.moduleDb.DungeonTeleports = cfg
                    end
                    if type(cfg) ~= "table" then return false end
                    cfg.popupOnGroupCast = false
                    cfg.groupFormedPopup = false
                    return true
                end,
                -- Stateless companion to apply(). Its defaults fill only nil
                -- values, so an absent switch is on. Its module switch turns
                -- the whole teleport module off, popups included.
                isActive = function()
                    local db = _G.MythicPlusTweaksDB
                    if type(db) == "table" and type(db.modules) == "table"
                        and db.modules.DungeonTeleports == false then
                        return false
                    end
                    local cfg = type(db) == "table" and type(db.moduleDb) == "table"
                        and db.moduleDb.DungeonTeleports
                    if type(cfg) ~= "table" then return true end
                    return not (cfg.popupOnGroupCast == false and cfg.groupFormedPopup == false)
                end,
            },
        },
    },
    {
        module = "ReadyCheckConsumables",
        label  = "Ready Check Consumables",
        dbPath = { "ReadyCheckConsumables" },
        -- Not skinGated: the module runs whether or not ElvUI owns skinning.
        addons = { "NorthernSkyRaidTools" },
        resolvers = {
            NorthernSkyRaidTools = {
                label = "Northern Sky Raid Tools' Clickable Consumables",
                -- NSRT is that addon's saved variable; ConsumablesDisplay is
                -- its "Clickable Consumables" toggle, re-read on every
                -- READY_CHECK before its container is built. Flipping it
                -- touches no frame, which matters: the container and its
                -- parent are ancestors of SecureActionButtonTemplate buttons.
                -- The show function's `force` argument bypasses the toggle;
                -- nothing calls it. ReadyCheckSettings comes from NSRT's
                -- profile loader, so an absent table is not ours to create.
                apply = function()
                    if type(_G.NSRT) ~= "table"
                        or type(_G.NSRT.ReadyCheckSettings) ~= "table" then
                        return false
                    end
                    _G.NSRT.ReadyCheckSettings.ConsumablesDisplay = false
                    return true
                end,
                -- Stateless companion to apply(). Mirrors NSRT's own gate,
                -- which tests the toggle for truth; an unreadable table
                -- reads as active so the prompt is not silenced by a layout
                -- this code cannot see.
                isActive = function()
                    if type(_G.NSRT) ~= "table"
                        or type(_G.NSRT.ReadyCheckSettings) ~= "table" then
                        return true
                    end
                    return _G.NSRT.ReadyCheckSettings.ConsumablesDisplay
                        and true or false
                end,
            },
        },
    },
    {
        module = "GroupFinderPanel",
        label  = "Group Finder Panel",
        dbPath = { "GroupFinderPanel" },
        -- Not skinGated: the module runs whether or not ElvUI owns skinning.
        addons = { "EllesmereUIGroupFinder" },
        resolvers = {
            EllesmereUIGroupFinder = {
                label = "EllesmereUI's Group Finder",
                manual = "untick Enable Group Finder at /eui > UI Enhancements > Group Finder",
                -- It loads with its switch off, so the loaded test alone would
                -- prompt every EllesmereUI player with this module on. The
                -- switch keeps the addon's signup helpers and settings page.
                apply = function()
                    if type(_G.EllesmereUIDB) ~= "table" then return false end
                    if type(_G.EllesmereUIDB.groupFinder) ~= "table" then
                        _G.EllesmereUIDB.groupFinder = {}
                    end
                    _G.EllesmereUIDB.groupFinder.enabled = false
                    return true
                end,
                -- Stateless companion to apply(). Absent means OFF here, the
                -- opposite of the tooltip and teleport switches.
                isActive = function()
                    local db = _G.EllesmereUIDB
                    return type(db) == "table" and type(db.groupFinder) == "table"
                        and db.groupFinder.enabled == true
                end,
            },
        },
    },
    -- A resolver, because the whole-addon disable would take unrelated features.
    -- All three of its RestedXP parts collide: both windows silence the same
    -- frames, and both arrows post-hook the same text.
    {
        module = "SkinRestedXP",
        label = "RestedXP",
        dbPath = { "SkinRestedXP" },
        skinGated = true,
        addons = { "NaowhForever" },
        resolvers = {
            NaowhForever = {
                label = "Naowh Forever's RestedXP look",
                apply = function()
                    local settings = KE:RestedXPRivalSettings()
                    if not settings then return false end
                    settings.rxpWindow, settings.rxpThemes, settings.rxpArrowOn = false, false, false
                    return true
                end,
                -- It reads each of the three for truth; an unreadable table
                -- means nothing of it is on.
                isActive = function()
                    local settings = KE:RestedXPRivalSettings()
                    if not settings then return false end
                    return settings.rxpWindow == true or settings.rxpThemes == true
                        or settings.rxpArrowOn == true
                end,
            },
        },
    },
    -- No resolver: each of these addons is a single-purpose planner, so the
    -- whole-addon disable takes out exactly the conflicting feature.
    {
        module = "WhatsTraining",
        label  = "What's Training",
        dbPath = { "WhatsTraining" },
        addons = { "WhatsTraining", "NaowhForever_Training" },
    },
    -- No resolver: a single-purpose rival gets the whole-addon disable.
    { module = "WaypointPin", label = "Waypoint Pin", dbPath = { "WaypointPin" }, addons = { "WaypointUI" } },
    -- The next two rows carry no resolver, and that is deliberate.
    -- EllesmereUI ships each of these as its own single-purpose addon --
    -- own .toc, own SavedVariables, one feature -- so the whole-addon
    -- disable takes out exactly the conflicting feature and nothing else.
    -- That is why EllesmereUIChat has no resolver either. An EllesmereUI
    -- rival gets a resolver only where the whole-addon disable is wrong:
    -- EllesmereUIBlizzardSkin and EllesmereUIQoL bundle unrelated
    -- features, EllesmereUIGroupFinder loads with its switch off, and the
    -- last row's conflict is one feature of EllesmereUIMythicTimer.
    --
    -- Neither is skinGated, for the same reason as LFGReminder: both
    -- modules run whether or not ElvUI owns skinning, so the gate would
    -- silence a conflict that is genuinely happening.
    {
        module = "DamageMeter",
        label  = "Damage Meter",
        dbPath = { "DamageMeter" },
        addons = { "EllesmereUIDamageMeters" },
    },
    {
        module = "MythicPlusTimer",
        label  = "Mythic+ Timer",
        dbPath = { "MythicPlusTimer" },
        addons = { "EllesmereUIMythicTimer" },
    },
    -- One feature of EllesmereUIMythicTimer, so the whole-addon case stays
    -- with the row above, which must come first: choosing KE there disables
    -- the addon this row asks about. setting is that feature's own key. Not
    -- skinGated: the module runs whether or not ElvUI owns skinning.
    {
        module  = "KickTracker",
        label   = "Interrupt Tracker Nameplate Icons",
        dbPath  = { "KickTracker" },
        setting = "PlateIcons",
        addons  = { "EllesmereUIMythicTimer" },
        resolvers = {
            EllesmereUIMythicTimer = {
                label  = "EllesmereUI's Kick Tracker nameplate icons",
                -- ADDON_LABELS names this addon by its timer, which misreads
                -- on a kick icons prompt.
                button = "EllesmereUI Kick Tracker",
                manual = "untick Show on Nameplates at /eui > Secondary Addons > Mythic+ Tools > Kick Tracker",
                -- Per EllesmereUI profile: a profile switch can turn it back
                -- on, and the next scan asks again. Its database owns every
                -- level, so a missing one is a refusal, not a repair.
                apply = function()
                    local cfg = EUIKickTrackerConfig()
                    if not cfg then return false end
                    cfg.showPlates = false
                    return true
                end,
                -- Stateless companion to apply(). Unreadable reads as off, as
                -- EUI reads it, so the prompt never offers a choice it cannot
                -- carry out.
                isActive = function()
                    local cfg = EUIKickTrackerConfig()
                    return cfg ~= nil and cfg.enabled == true and cfg.showPlates ~= false
                end,
            },
        },
    },
    {
        module = "RareAlert",
        label  = "Rare Alert",
        dbPath = { "RareAlert" },
        addons = { "RareScanner" },
        resolvers = {
            RareScanner = {
                label  = "RareScanner's rare scan",
                manual = "untick Search for rare NPCs in RareScanner's General options",
                -- The flag covers rare alerts only: its containers, events and
                -- map keep working.
                apply = function()
                    local general = RareScannerGeneral()
                    if not general then return false end
                    general.scanRares = false
                    return true
                end,
                -- Unreadable reads as on: a wrong on costs a repeated prompt,
                -- a wrong off costs two alerts in silence.
                isActive = function()
                    local general = RareScannerGeneral()
                    return general == nil or general.scanRares ~= false
                end,
            },
        },
    },
    {
        module = "WorldHighlights",
        label  = "World Highlights",
        dbPath = { "WorldHighlights" },
        addons = { "ForeverLootSparkles", "Lueur", "Sparkles", "NaowhForever_QoL" },
        resolvers = {
            -- The bundle carries unrelated features and ships this one off, so
            -- only its own switch says whether it conflicts.
            NaowhForever_QoL = {
                label  = "Naowh Forever's Glimmer",
                button = "Naowh Forever's Glimmer",
                manual = "turn Glimmer off in Naowh Forever's settings",
                apply = function()
                    local settings = GlimmerSettings()
                    if not settings then return false end
                    local ok = pcall(settings.Set, "enabled", false)
                    return ok
                end,
                -- Unreadable reads as off, so the prompt never offers a choice
                -- it cannot carry out.
                isActive = function()
                    local settings = GlimmerSettings()
                    if not settings then return false end
                    local ok, on = pcall(settings.Get, "enabled")
                    return ok and on == true
                end,
            },
        },
    },
}

---------------------------------------------------------------------------------
-- Decision layer (pure)
---------------------------------------------------------------------------------

-- Walks a dbPath through a profile table. Returns nil rather than erroring
-- when a step is missing, so one malformed entry skips instead of breaking
-- the whole scan. The type guard is defensive only: every dbPath comes from
-- the CONFLICTS table above, so no test can reach it.
local function ResolveDB(profile, dbPath)
    if type(dbPath) ~= "table" then return nil end
    local node = profile
    for _, key in ipairs(dbPath) do
        if type(node) ~= "table" then return nil end
        node = node[key]
    end
    if type(node) ~= "table" then return nil end
    return node
end

local function KESideOn(conflict, moduleDB)
    if not moduleDB.Enabled then return false end
    return conflict.setting == nil or moduleDB[conflict.setting] == true
end

-- The live environment the in-game paths run against. Returns nil before the
-- DB exists, which makes every caller a no-op during early login.
local function LiveEnv()
    if not (KE.db and KE.db.profile) then return nil end
    return {
        profile = KE.db.profile,
        -- "Loaded AND still enabled". DisableAddOn does not unload an addon,
        -- so a rival the user just turned off keeps reporting as loaded until
        -- the reload; without the enable-state half, /kes conflicts would
        -- re-raise the conflict they just resolved. Statelessness is the
        -- point: re-enabling the rival re-arms the prompt by itself.
        -- The > 0 comparison is Blizzard's own, from its addon list.
        -- The optional second argument is the rival's resolver. A resolver
        -- flips the rival's OWN switch rather than disabling it, which leaves
        -- the addon loaded and enabled, so the two checks above cannot see that
        -- the conflict is settled. Asking the resolver is what keeps the
        -- subsystem stateless on that path too. The global read lives HERE, in
        -- the presentation layer, so the decision layer stays pure.
        isLoaded = function(name, resolver)
            if not (C_AddOns and C_AddOns.IsAddOnLoaded) then return false end
            if not C_AddOns.IsAddOnLoaded(name) then return false end
            if C_AddOns.GetAddOnEnableState
                and (C_AddOns.GetAddOnEnableState(name) or 0) <= 0 then
                return false
            end
            if resolver and resolver.isActive then return resolver.isActive() end
            return true
        end,
        -- The other half of isLoaded: DisableAddOn does not unload an addon, so
        -- a rival the player just turned off still runs until the reload.
        isRunning = function(name, resolver)
            if not (C_AddOns and C_AddOns.IsAddOnLoaded) then return false end
            if not C_AddOns.IsAddOnLoaded(name) then return false end
            if resolver and resolver.isActive then return resolver.isActive() end
            return true
        end,
        shouldNotLoad = KE:ShouldNotLoadModule() and true or false,
    }
end

--- Builds the ordered list of conflict prompts to raise.
--- env.profile        the AceDB profile table
--- env.isLoaded       function(addonName, resolver?) -> boolean
--- env.shouldNotLoad  true when ElvUI owns skinning
---@return table queue array of { module, label, dbPath, source, resolver, setting }; never nil
function KE:BuildConflictQueue(env)
    local queue = {}
    if type(env) ~= "table" then return queue end
    if type(env.profile) ~= "table" or type(env.isLoaded) ~= "function" then
        return queue
    end

    for _, conflict in ipairs(CONFLICTS) do
        -- A module this client withholds never prompts, even with its saved
        -- flag on: answering would disable the rival for a module not running.
        if not (conflict.skinGated and env.shouldNotLoad)
            and KE:IsFeatureAvailable(conflict.module) then
            local moduleDB = ResolveDB(env.profile, conflict.dbPath)
            if moduleDB and KESideOn(conflict, moduleDB) then
                for _, addonName in ipairs(conflict.addons) do
                    local resolver = conflict.resolvers and conflict.resolvers[addonName]
                    if env.isLoaded(addonName, resolver) then
                        queue[#queue + 1] = {
                            module   = conflict.module,
                            label    = conflict.label,
                            dbPath   = conflict.dbPath,
                            source   = addonName,
                            resolver = resolver,
                            setting  = conflict.setting,
                        }
                    end
                end
            end
        end
    end

    return queue
end

--- Live lookup: "is this module (or a setting row's feature) off WHILE
--- another addon does its job".
--- Stateless on purpose, so it self-corrects when the rival is uninstalled --
--- there is no stored "disabled by a conflict" flag to go stale. Pass env to
--- drive it headlessly; omit it in game.
---@return string|nil rival the rival addon's folder name
function KE:GetModuleConflict(moduleName, env)
    env = env or LiveEnv()
    if not env then return nil end

    for _, conflict in ipairs(CONFLICTS) do
        if conflict.module == moduleName then
            if conflict.skinGated and env.shouldNotLoad then return nil end
            local moduleDB = ResolveDB(env.profile, conflict.dbPath)
            -- `not moduleDB` matters: an unreadable DB means the module's
            -- state is UNKNOWN, not off. BuildConflictQueue's `moduleDB and
            -- KESideOn(...)` fails closed for the same nil, but here the
            -- polarity is inverted, so the same expression would fail OPEN and
            -- report a conflict for a module we could not read.
            if not moduleDB or KESideOn(conflict, moduleDB) then return nil end
            for _, addonName in ipairs(conflict.addons) do
                local resolver = conflict.resolvers and conflict.resolvers[addonName]
                if env.isLoaded(addonName, resolver) then return addonName end
            end
            return nil
        end
    end

    return nil
end

--- Live lookup: "does a rival's code still run this session". The opposite
--- polarity of GetModuleConflict, for a module that must not write while a
--- rival does. Pass env to drive it headlessly; omit it in game.
---@return string|nil rival the rival addon's folder name
function KE:GetRunningRival(moduleName, env)
    env = env or LiveEnv()
    if not (env and env.isRunning) then return nil end

    for _, conflict in ipairs(CONFLICTS) do
        if conflict.module == moduleName then
            for _, addonName in ipairs(conflict.addons) do
                local resolver = conflict.resolvers and conflict.resolvers[addonName]
                if env.isRunning(addonName, resolver) then return addonName end
            end
            return nil
        end
    end

    return nil
end

---------------------------------------------------------------------------------
-- Prompt queue
---------------------------------------------------------------------------------

-- The saved table of the other addon that dresses RestedXP, or nil. The guide
-- window also refuses to start while that addon's window is on.
function KE:RestedXPRivalSettings()
    local db = _G.NaowhForeverDB
    local settings = type(db) == "table" and db.account
    return type(settings) == "table" and settings or nil
end

-- Folder names read badly in a prompt; show what the user calls them.
local ADDON_LABELS = {
    ["EllesmereUIBlizzardSkin"] = "EllesmereUI BlizzUI Enhanced",
    ["EllesmereUIChat"] = "EllesmereUI Chat",
    ["EllesmereUIDamageMeters"] = "EllesmereUI Damage Meters",
    ["EllesmereUIGroupFinder"] = "EllesmereUI Group Finder",
    ["EllesmereUIMythicTimer"] = "EllesmereUI Mythic+ Timer",
    ["Prat-3.0"] = "Prat",
    ["BasicChatMods"] = "Basic Chat Mods",
    ["NorthernSkyRaidTools"] = "Northern Sky Raid Tools",
    ["MythicPlusTweaks"] = "Mythic+ Tweaks",
    ["NaowhForever"] = "Naowh Forever",
    ["ForeverLootSparkles"] = "Forever Loot Sparkles",
    ["NaowhForever_QoL"] = "Naowh Forever",
}

---@return string label what the player calls this addon
function KE:GetConflictAddonLabel(addonName)
    return ADDON_LABELS[addonName] or addonName
end

local promptQueue = {}
local promptActive = false
-- ONE reload prompt after every conflict is answered, never one per choice.
-- KE:CreatePrompt is a singleton that hides the active dialog, so a per-choice
-- reload prompt would be replaced by the next conflict prompt before it could
-- be clicked.
local pendingReload = false

-- Recursive: the accept and cancel closures call it to advance the queue.
-- `local function` puts the name in scope inside its own body, so no forward
-- declaration is needed.
local function ShowNextPrompt()
    -- An earlier answer can turn a later item's rival off: choosing KE on the
    -- Mythic+ Timer row disables the addon the nameplate icons row asks about.
    local env = LiveEnv()
    local item = table.remove(promptQueue, 1)
    while item and env and not env.isLoaded(item.source, item.resolver) do
        item = table.remove(promptQueue, 1)
    end
    if not item then
        promptActive = false
        if pendingReload then
            pendingReload = false
            KE:CreateReloadPrompt("Addon conflicts resolved - reload to apply.")
        end
        return
    end
    promptActive = true

    local friendly = ADDON_LABELS[item.source] or item.source
    local resolver = item.resolver

    -- A one-feature row names that feature on both sides; "module" would
    -- name the whole KE module the player keeps.
    local subject
    if item.setting then
        subject = (resolver and resolver.label or friendly) ..
            " and the KitnEssentials " .. item.label
    else
        subject = friendly .. " and the KitnEssentials " .. item.label .. " module"
    end

    KE:CreatePrompt(
        item.label .. " Conflict",
        subject .. " are both enabled - running both will cause visual and" ..
            " functional conflicts.\n\nWhich would you like to use?",
        false, nil, false, nil, nil, nil, nil,
        function()
            -- Prefer the rival's own switch where it has one, so choosing KE
            -- over a tooltip clash does not also take out the eight unrelated
            -- features that ship in the same addon. Where a manual path exists
            -- the whole-addon disable would take more than asked; elsewhere
            -- it still resolves the conflict, the outcome the user asked for.
            if resolver and resolver.apply and resolver.apply() then
                KE:Print(resolver.label .. " disabled - reload to apply.")
                pendingReload = true
            elseif resolver and resolver.manual then
                KE:Print("Could not switch off " .. resolver.label .. " - " .. resolver.manual .. ".")
            else
                if C_AddOns and C_AddOns.DisableAddOn then
                    C_AddOns.DisableAddOn(item.source)
                end
                KE:Print(friendly .. " disabled - reload to apply.")
                pendingReload = true
            end
            ShowNextPrompt()
        end,
        -- On a whole-module row Escape and the close button reach THIS
        -- callback too, an accepted risk. The chat line is the mitigation: an
        -- accidental dismissal announces what it did instead of changing
        -- state silently.
        function()
            local moduleDB = ResolveDB(KE.db and KE.db.profile, item.dbPath)
            if item.setting then
                if moduleDB then moduleDB[item.setting] = false end
                KE:Print("KitnEssentials " .. item.label .. " disabled - reload to apply.")
            else
                if moduleDB then moduleDB.Enabled = false end
                KE:Print("KitnEssentials " .. item.label .. " module disabled - reload to apply.")
            end
            pendingReload = true
            ShowNextPrompt()
        end,
        -- Green marks the recommended choice at a glance; the label is a
        -- FontString so the escape renders. Both buttons read "Use X" because
        -- the choice is symmetric -- "Keep" implied the other option was the
        -- destructive one.
        "|cff00ff00Use KitnEssentials|r",
        "Use " .. (resolver and resolver.button or friendly),
        nil, nil,
        -- On a one-feature row Escape and the close button run neither
        -- callback: only a click may turn off part of a module the player
        -- kept on. The next scan reclaims the stalled queue.
        item.setting and { closeIsNeutral = true } or nil
    )
end

---------------------------------------------------------------------------------
-- Scanner
---------------------------------------------------------------------------------

--- Rescans and raises any outstanding conflict prompts. Public so
--- `/kes conflicts` can retest a fix without a relog.
function KE:ScanAddonConflicts()
    -- Stall recovery: our callbacks are the only thing that clears
    -- promptActive, and an unrelated KE:CreatePrompt replaces the singleton
    -- and drops them. If no prompt is on screen at all, ours died unanswered --
    -- reclaim rather than stall forever.
    if promptActive and not KE.activePrompt then
        promptActive = false
        -- Drop the stranded tail too. Whatever survived belongs to a session
        -- whose callbacks are gone, and the rebuild below re-derives every
        -- conflict that is still live -- keeping it would queue each survivor
        -- twice.
        wipe(promptQueue)
    end

    -- A rescan while a prompt is open would append a second copy of a queue
    -- the open session already covers.
    if promptActive then return end

    local env = LiveEnv()
    if not env then return end

    local queue = self:BuildConflictQueue(env)
    for _, item in ipairs(queue) do
        promptQueue[#promptQueue + 1] = item
    end

    if #promptQueue > 0 then
        ShowNextPrompt()
    end
end

local scanner = CreateFrame("Frame")
scanner:RegisterEvent("PLAYER_ENTERING_WORLD")
scanner:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    -- Delayed so the login rush settles first. 2s, not 5s: longer reads as
    -- a hang.
    C_Timer.After(2, function()
        -- RunAfterCombat defers to PLAYER_REGEN_ENABLED when in combat, so a
        -- mid-pull login never gets a prompt over the fight.
        KE:RunAfterCombat(function()
            -- Set BEFORE the scan, not after: this is the point from which a
            -- later module enable is worth rescanning for. Core/Main.lua's
            -- EnableModule hook reads it, so the startup enable burst -- which
            -- runs before this fires -- does not trigger one scan per module.
            KE.loginConflictScanDone = true
            KE:ScanAddonConflicts()
        end)
    end)
end)
