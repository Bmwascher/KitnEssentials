-- ╔══════════════════════════════════════════════════════════╗
-- ║  GUI-MainFrame.lua                                       ║
-- ║  Purpose: Main settings frame, sidebar navigation,       ║
-- ║  and content area.                                       ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
local GUIFrame = KE.GUIFrame
local Theme = KE.Theme

local CreateFrame = CreateFrame
local C_Timer = C_Timer
local math = math

---------------------------------------------------------------------------------
-- Sidebar Data
---------------------------------------------------------------------------------

-- Search matches the whole query as ONE literal substring of the title or of
-- a single keyword, so a row hosting tabs spells out each tab label and every
-- keyword of each page it absorbed, as a phrase, apostrophe variants included.
GUIFrame.sidebarConfig = {
    {
        id = "settings_section",
        type = "header",
        text = "\226\128\162 Core",
        defaultExpanded = true,
        items = {
            { id = "HomePage", text = "Home Page", keywords = { "home", "home page", "start", "welcome", "overview", "about", "changelog", "theme", "color", "accent", "appearance", "skin", "preset", "tint" } },
            { id = "Profiles", text = "Profile Manager", keywords = { "profile", "profiles", "import", "export", "copy", "reset", "rename", "delete", "global", "sharing" } },
            { id = "CVars", text = "CVars", keywords = { "cvar", "cvars", "console", "variable", "setting", "world map", "world map scale", "map", "map scale", "scale", "maximized", "maximised", "fullscreen", "maximized map", "ui scaling", "core panels", "services", "panel scale", "panel scaling", "blizzard panels", "character frame", "professions scale", "group finder scale", "service panels" },
                gatedKeywords = { UIScalingHousing = { "housing", "housing scale" }, UIScalingLegacy = { "legacy / optional", "legacy", "legacy panels" } } },
            { id = "Optimize", text = "System Optimization", keywords = { "optimize", "performance", "fps", "cpu", "memory", "latency", "cvar" } },
        },
    },
    {
        id = "combat_section",
        type = "header",
        text = "\226\128\162 Combat",
        defaultExpanded = false,
        items = {
            { id = "ClassTools",    text = "Class Tools", keywords = { "class", "class tools", "tools", "all classes", "warlock", "hunter", "stance", "stance text", "form", "forms", "missing forms", "shapeshift", "druid", "warrior", "paladin", "priest", "presence", "aura", "utilities", "general", "glow", "tracker", "dot tracker", "dot", "dots", "multidot", "mage", "shaman" },
                gatedKeywords = {
                    ClassToolsEvoker = { "evoker", "dragon", "empower", "disintegrate", "disintegrate ticks", "ticks", "augmentation", "devastation", "preservation", "stasis" },
                    HavocTracker = { "havoc", "havoc tracker", "havoc warning", "havoc target", "target has havoc", "destruction", "destro", "destruction warlock", "warlock havoc" },
                    HuntersMark = { "hunters mark", "hunter's mark", "hunter: mark missing", "mark", "marksman", "beast mastery", "survival" },
                    ClassToolsPriest = { "priest: pi macro", "pi macro", "priest: pi assist", "pi assist", "power infusion", "power infusion assist", "pi", "assist", "burst", "raid frame", "macro", "builder", "trinket", "racial" },
                    Recuperate = { "recuperate", "heal", "button" },
                    TimeSpiral = { "time spiral" },
                    AlterTime = { "alter time" },
                    ShamanProcCooldowns = { "nature's guardian", "natures guardian", "thunderous paws", "ghost wolf" },
                    ClassToolsWarrior = { "spell reflect", "spell reflection", "reflect", "protection", "arms", "fury", "executioner", "executioner stacks", "slayer", "slayer's dominance", "slayers dominance", "sudden death", "cancel exec", "cancelaura", "hidden timers", "stacks", "imminent demise", "imminent demise counter", "demise", "sudden demise", "slayer's strike", "slayers strike" },
                } },
            { id = "CombatRes",     text = "Combat Res", keywords = { "battle res", "brez", "combat res", "resurrect", "raid res", "cr" } },
            { id = "CombatTexts",   text = "Combat Texts", keywords = { "combat text", "scrolling", "no target", "interrupt", "durability" } },
            { id = "CombatTimer",   text = "Combat Timer", keywords = { "combat timer", "encounter", "duration", "stopwatch", "fight length" } },
            { id = "Cursor",        text = "Cursor Effects", keywords = { "cursor", "mouse", "pointer", "trail", "circle", "taunt", "flame shock", "garrote", "provoke", "growl", "torment", "dark command", "hand of reckoning" },
                gatedKeywords = { CursorDispel = { "dispel", "cleanse", "purge", "magic", "curse", "poison", "disease", "debuff" } } },
            { id = "FocusCastbar",  text = "Focus Castbar", keywords = { "castbar", "cast", "focus", "casting", "interrupt" } },
            { id = "CombatCross",   text = "Player Crosshair", keywords = { "crosshair", "cross", "aim", "reticle", "player", "always show", "out of combat", "shape", "circle", "hide in range" } },
            { id = "RangeChecker",  text = "Range Display", keywords = { "range", "distance", "yards", "melee", "ranged" } },
            { id = "StatusTexts",   text = "Status Texts", keywords = { "status", "status texts", "texts", "pet", "pet status", "pet status texts", "hunter", "warlock", "demon", "summon", "absorb", "player absorbs", "shield", "heal absorb", "necrotic", "pw:s", "power word shield", "damage absorb", "overlay" },
                gatedKeywords = {
                    PotionReady = { "combat potion", "potion", "pot", "consumable" },
                    HealerMana = { "healer", "healer mana", "mana", "oom", "raid", "dungeon", "party" },
                    NoMovementAlert = { "movement", "no movement alert", "movement alert", "alert", "cooldown" },
                } },
            { id = "SwingTimer",    text = "Swing Timer", keywords = { "swing", "swing timer", "auto attack", "auto shot", "melee", "hunter", "wand", "seal", "heroic strike", "cleave", "maul", "raptor strike", "target estimate", "parry" } },
        },
    },
    {
        id = "aura_section",
        type = "header",
        text = "\226\128\162 Aura Tracking",
        defaultExpanded = false,
        items = {
            { id = "AuraHeaders_Buffs",   text = "Player Buffs", keywords = { "buff", "buffs", "player buffs", "aura", "auras", "weapon enchant", "enchant", "blizzard", "replace" } },
            { id = "AuraHeaders_Debuffs", text = "Player Debuffs", keywords = { "debuff", "debuffs", "player debuffs", "aura", "auras", "magic", "curse", "poison", "disease", "blizzard", "replace" } },
            { id = "AuraDebuffs",   text = "Advanced Debuffs", keywords = { "debuff", "debuffs", "aura", "boss", "dot", "magic", "curse", "poison", "disease" } },
            { id = "AuraExternals", text = "External Tracker", keywords = { "external", "externals", "defensive", "buff", "cooldown", "mitigation" } },
            { id = "PartyBuffs",    text = "Party Cooldowns", keywords = { "party", "party buffs", "party cooldowns", "cooldowns", "class cooldowns", "spells and cooldowns", "trinket cooldowns", "include yourself", "buff", "buffs", "external", "externals", "healer externals", "raid cooldowns", "defensive", "burst", "potion", "potions", "party potions", "potion bars", "trinket", "trinkets", "cooldown", "arena", "shroud", "mass invisibility", "skips" } },
            { id = "AuraMovement", text = "Movement Buffs", keywords = { "movement", "speed", "sprint", "buff", "mobility" } },
            { id = "TotemTracker",  text = "Totem Tracker", keywords = { "totem", "totems", "shaman", "evoker" } },
        },
    },
    {
        id = "qol_section",
        type = "header",
        text = "\226\128\162 QoL",
        defaultExpanded = false,
        items = {
            { id = "Automation",        text = "Automation", keywords = { "automation", "auto", "role", "quest", "repair", "sell", "accept", "group", "duel", "delete", "ah", "auction house", "house", "housing", "vantus rune", "merchant", "vendor", "pages", "shop", "buy", "buyback", "extend", "wide", "combat logger", "combat log", "logging", "advanced logging", "warcraftlogs", "raid", "scenario", "scenarios", "delve", "delves", "torghast", "warcraft recorder", "recorder", "preset" } },
            { id = "BonusRoll",         text = "Bonus Roll", keywords = { "bonus roll", "bonus", "coin", "roll", "pass", "auto pass", "auto-pass", "loot spec", "confirm", "seal" } },
            { id = "Campfire",          text = "Campfire", keywords = { "campfire", "camp", "camp benefits", "fire", "sit", "rest", "rested", "well-rested", "well rested", "sleeping bag", "bag", "kit", "camping", "buff", "reminder", "bonus", "bonuses" } },
            { id = "GroupTools",        text = "Group Tools", keywords = { "group", "raid tools", "utilities", "general", "raid", "raid notifications", "notification", "notifications", "alert", "gateway", "soulwell", "feast", "repair", "portal", "ready check", "consumables", "flask", "food", "rune", "missing", "world marker", "world markers", "marker", "raid marker", "cycle", "cycler" } },
            { id = "QualityOfLife",     text = "Quality of Life", keywords = { "quality of life", "qol", "spell alert opacity", "spell alert", "opacity", "proc", "alert", "glow", "overlay", "great vault alert", "great vault", "vault", "weekly", "reward", "chest", "copy anything", "copy", "spell id", "item id", "npc id", "aura id", "macro", "clipboard", "tooltip", "move frames", "move", "mover", "drag", "draggable", "reposition", "position", "window", "windows", "frame", "frames", "blizzard", "panel", "unlock", "slash", "slash command", "command", "commands", "shortcut", "reload" } },
            { id = "Scout",             text = "Mob Scout", keywords = { "scout", "mob scout", "mob", "npc", "tooltip", "abilities", "ability", "armor", "immune", "immunity", "immunities", "resist", "resists", "tame", "tameable", "pet family", "control", "stun", "pull" } },
            { id = "SecondaryStats",    text = "Secondary Stats Display", keywords = { "secondary stats", "stats", "stat", "crit", "critical strike", "haste", "mastery", "versatility", "vers", "leech", "lifesteal", "avoidance", "speed", "rating", "percent", "readout", "display" } },
            { id = "WhatsTraining",     text = "What's Training", keywords = { "training", "trainer", "spells", "ranks", "learn", "train all", "cost", "gold", "weapon master", "recipes", "professions" } },
            { id = "WaypointPin",       text = "Waypoint Pin", keywords = { "waypoint", "pin", "marker", "navigation", "navigator", "distance", "travel", "arrow", "tomtom", "restedxp" } },
        },
    },
    {
        id = "dungeons_section",
        type = "header",
        text = "\226\128\162 Dungeon Tools",
        defaultExpanded = false,
        items = {
            { id = "KeystoneHelper",              text = "Keystone Helper", keywords = { "keystone", "reset", "instance reset", "key", "announcer", "dungeon" },
                gatedKeywords = {
                    KeystoneHelperReminders = { "reroll", "mythic", "m+", "reminder" },
                    KeystoneHelperGeneral = { "group finder", "lfg", "premade", "affix", "filter", "sort", "raider io", "quick create", "list group", "playstyle", "teleport", "dungeon teleport", "popup", "portal" },
                } },
            { id = "DungeonAlerts",               text = "Dungeon Alerts", keywords = { "death notifications", "death", "notification", "died", "dead", "party", "m+", "mythic", "enemy counter", "enemy", "counter", "count", "mobs", "pull", "nameplate", "targeted spells", "targeted", "spells", "cast", "incoming", "self", "target", "warning" } },
            { id = "DTimers_Main", text = "Dungeon Timers", keywords = { "dungeon timers", "timer", "timers", "bigwigs", "boss", "season", "enable", "general", "bar", "bars", "color", "texture", "size", "text", "font", "label", "nameplate", "trash", "mob", "icon", "cooldown", "predict", "dungeon", "algethar", "aa", "mgt", "pos", "sott" } },
            { id = "KicksCasts",                  text = "Kicks & Casts", keywords = { "focus", "marker", "focus marker", "focus macros", "macro", "builder", "raid marker", "kick", "interrupt", "tracker", "cc", "m+", "dungeon casts", "dungeon cast", "cast", "mob", "enemy", "castbar", "cc tracker", "crowd control", "polymorph", "ring of frost", "hex", "repentance", "turn evil", "freezing trap", "scare beast", "sap", "blind", "banish", "fear", "seduction", "mesmerize", "hibernate", "entangling roots", "imprison", "sleep walk", "paralysis", "shackle horror" },
                gatedKeywords = {
                    FocusMarkerKick = { "focus kick" },
                    KickTracker = { "interrupt tracker" },
                    PartyStops = { "stop", "party" },
                } },
            { id = "RunSummary",                  text = "Run Summary", keywords = { "run", "runs", "summary", "boss", "kills", "record", "best", "clear", "timer", "pace", "instance", "this hour", "deaths", "guild board", "leave line" } },
        },
    },
    {
        id = "skinning_section",
        type = "header",
        text = "\226\128\162 Skinning",
        defaultExpanded = false,
        elvUIDisabled = true,
        items = {
            -- Dark Theme leads rather than sorting alphabetically: it is the
            -- section's master page and hosts most of the section's pages
            -- behind its own tab strip, either as a top-level tab, chained
            -- onto General, or nested inside the Elements sub-row.
            --
            -- An item without alwaysEnabled is grayed and unclickable under
            -- ElvUI. Dark Theme's General tab carries Color Picker and Raid
            -- Control, neither of which has an ElvUI gate of its own; Character
            -- Panel, Damage Meter, Mythic+ Timer and Skyriding UI are not skins.
            -- Chat and Tooltips do stand down, and stay clickable so their page
            -- can say so.
            --
            -- The keyword list absorbs the rows this page swallowed, so
            -- searching "raid control", "ilvl", "hex" or "objective tracker"
            -- still lands here. Words for a feature a client can withhold sit
            -- in gatedKeywords under that feature's id (the filter loop below).
            { id = "SkinBlizzardFrames", text = "Dark Theme", alwaysEnabled = true, keywords = { "blizzard", "frames", "chat config", "chat settings", "gm", "skin", "window", "dark theme", "dialog", "context menu", "right click", "font", "socket", "taxi", "flight", "guild invite", "addon skins", "widget", "widgets", "status bar", "progress", "power bar", "top center", "bar text", "alert", "alerts", "toast", "toasts", "loot", "achievement", "banner", "recipe", "level up", "anchor", "move", "position",
                "character", "inspect",
                "color", "colour", "picker", "rgb", "hex", "alpha", "opacity", "swatch", "class color",
                "role", "roles", "tank", "healer",
                "text", "message", "error", "raid warning", "ui error", "fonts", "replace fonts", "quest text", "objective tracker", "mail",
                "vehicle", "vehicle exit", "vehicle exit button", "exit", "leave", "eject", "dismount", "button",
                "frame skins", "loot roll", "loot window", "ui widgets", "alert frames",
                "skinned windows", "blizzard text everywhere", "category sizes",
                "on-screen messages", "error messages", "action status", "zone names", "zone text", "chat bubbles",
                "status bars", "text widgets", "spell icons", "top center container", "top center position",
                "alert stack position", "event toasts", "event toast position", },
                gatedKeywords = {
                    RaidControl = { "raid", "control", "raid control", "ready check", "readycheck", "countdown", "pull", "timer", "marker", "markers", "world marker", "raid marker", "difficulty", "assist", "everyone assist", "raid manager", "raid tools", "shared notes", "group" },
                    CharacterPanel = { "panel", "stats", "item level", "ilvl", "gear", "durability" },
                } },
            { id = "CharacterPanel",     text = "Character Panel", alwaysEnabled = true, keywords = { "character", "panel", "character panel", "character screen", "stats", "item level", "ilvl", "gear", "durability", "inspect", "enchant" },
                gatedKeywords = {
                    CharacterPanelSockets = { "gems", "sockets" },
                    CharacterPanelWindowButtons = { "great vault", "vault", "omnium", "window buttons" },
                } },
            { id = "Chat",               text = "Chat", alwaysEnabled = true, keywords = { "chat", "channel", "whisper", "tab", "timestamp", "copy", "guild", "message", "panel" } },
            { id = "DamageMeter",        text = "Damage Meter", keywords = { "damage meter", "dps", "damage", "healing", "threat", "meter", "recount", "details" }, alwaysEnabled = true },
            { id = "MythicPlusTimer",    text = "Mythic+ Timer", keywords = { "mythic plus", "m+", "keystone", "timer", "forces", "deaths", "splits", "objective", "personal best", "affix", "warpdeplete" }, alwaysEnabled = true },
            { id = "SkinRestedXP",       text = "RestedXP", keywords = { "restedxp", "rxp", "guide", "guides", "leveling", "arrow", "step", "steps", "step icons", "theme" } },
            { id = "DragonRiding",       text = "Skyriding UI", alwaysEnabled = true, keywords = { "skyriding", "dragonriding", "dragon riding", "vigor", "speed", "fly" } },
            { id = "SkinTooltips",       text = "Tooltips", alwaysEnabled = true, keywords = { "tooltip", "tooltips", "blizzard", "mouseover", "skin", "anchor", "cursor", "spell id", "item id", "aura id", "guild rank", "target", "health bar", "class color", "hide in combat" },
                gatedKeywords = { TooltipMythicPlus = { "mythic rating" } } },
        },
    },
}

-- Searching a dungeon by name must still surface the Dungeon Timers page
-- now that the per-dungeon sidebar items are gone. Names come from the
-- registry so a future season lands in search with no edit here.
for _, section in ipairs(GUIFrame.sidebarConfig) do
    if section.id == "dungeons_section" then
        for _, item in ipairs(section.items) do
            if item.id == "DTimers_Main" then
                for _, d in ipairs(KE.DungeonTimerDungeons or {}) do
                    item.keywords[#item.keywords + 1] = d.name:lower()
                end
            end
        end
    end
end

-- Rows for withheld features leave the table itself, so the sidebar, its
-- search and Edit Mode's categories all agree. A section left empty goes too.
-- An admitted row's words for a feature the client can withhold join its
-- keywords only where that feature is admitted.
for i = #GUIFrame.sidebarConfig, 1, -1 do
    local section = GUIFrame.sidebarConfig[i]
    section.items = KE:FilterAvailableEntries(section.items)
    for _, item in ipairs(section.items) do
        if item.gatedKeywords then
            for featureId, words in pairs(item.gatedKeywords) do
                if KE:IsFeatureAvailable(featureId) then
                    for _, word in ipairs(words) do item.keywords[#item.keywords + 1] = word end
                end
            end
            item.gatedKeywords = nil
        end
    end
    if #section.items == 0 then
        table.remove(GUIFrame.sidebarConfig, i)
    end
end

---------------------------------------------------------------------------------
-- Content Area
---------------------------------------------------------------------------------
function GUIFrame:CreateContentArea(parent)
    local T = Theme

    -- Three points fully constrain the frame, so the pane absorbs every resize
    -- delta while the sidebar keeps its fixed width. The left edge offsets from
    -- the frame rather than anchoring to the sidebar, which does not exist yet:
    -- CreateSidebar runs after this function.
    local content = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    content:SetPoint("TOPLEFT", parent, "TOPLEFT", T.borderSize + T.sidebarWidth, -(T.headerHeight + T.borderSize))
    content:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -T.borderSize, -(T.headerHeight + T.borderSize))
    content:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -T.borderSize, T.borderSize)

    content:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    -- The window paints one fill for the whole body. A second fill here would
    -- stack with it and drive the result toward opaque.
    content:SetBackdropColor(0, 0, 0, 0)

    -- Derived arithmetically rather than read off the frame: an anchor-only
    -- frame can still measure 1x1 before its first layout pass, and the content
    -- builders below must never see a zero-width parent.
    local function ResolveContentWidth()
        local frameWidth = parent:GetWidth()
        if not frameWidth or frameWidth <= 1 then
            frameWidth = T.sidebarWidth + T.contentWidth + (T.borderSize * 2)
        end
        return frameWidth - T.sidebarWidth - (T.borderSize * 2)
    end

    -- Scroll frame
    local scrollFrame = CreateFrame("ScrollFrame", nil, content, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    scrollFrame:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)

    -- Style scrollbar
    local scrollbarWidth = T.scrollbarWidth or 14
    if scrollFrame.ScrollBar then
        local sb = scrollFrame.ScrollBar
        sb:ClearAllPoints()
        sb:SetPoint("TOPRIGHT", content, "TOPRIGHT", -3, -T.paddingSmall - 12)
        sb:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -3, T.paddingSmall + 12)
        sb:SetWidth(scrollbarWidth - 4)
        if sb.Background then sb.Background:Hide() end
        if sb.Top then sb.Top:Hide() end
        if sb.Middle then sb.Middle:Hide() end
        if sb.Bottom then sb.Bottom:Hide() end
        if sb.trackBG then sb.trackBG:Hide() end
        if sb.ScrollUpButton then sb.ScrollUpButton:Hide() end
        if sb.ScrollDownButton then sb.ScrollDownButton:Hide() end
        sb:SetAlpha(0)
    end

    -- Smooth mousewheel scrolling
    local SCROLL_STEP = 40
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(_, delta)
        if scrollFrame.ScrollBar then
            local sb = scrollFrame.ScrollBar
            local current = sb:GetValue()
            local minVal, maxVal = sb:GetMinMaxValues()
            local newValue = current - (delta * SCROLL_STEP)
            if newValue < minVal then newValue = minVal end
            if newValue > maxVal then newValue = maxVal end
            sb:SetValue(newValue)
        end
    end)

    -- Scroll child. Initial width set synchronously so content builders never
    -- see a zero-width parent (the existing deferred UpdateScrollChildWidth
    -- below still runs to handle scrollbar width adjustments later).
    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetHeight(1)
    scrollChild:SetWidth(ResolveContentWidth())
    scrollFrame:SetScrollChild(scrollChild)

    -- Scrollbar visibility
    local scrollbarVisible = false
    local function UpdateScrollChildWidth()
        local width = ResolveContentWidth()
        if scrollbarVisible then
            width = width - scrollbarWidth
        end
        scrollChild:SetWidth(width)
    end

    local function UpdateScrollBarVisibility()
        if scrollFrame.ScrollBar then
            local contentH = scrollChild:GetHeight()
            local frameH = scrollFrame:GetHeight()
            local needsScrollbar = contentH > frameH
            local flipped = needsScrollbar ~= scrollbarVisible
            scrollbarVisible = needsScrollbar
            scrollFrame.ScrollBar:SetAlpha(needsScrollbar and 1 or 0)
            UpdateScrollChildWidth()
            -- The bar's width came or went, so card notes may wrap differently.
            -- A minimized window cannot change width (the grip is hidden), so
            -- a flip from collapsing it is undone by the restore.
            if flipped and not GUIFrame.minimized then GUIFrame:QueueLabelRecheck() end
        end
    end

    content.UpdateScrollBarVisibility = UpdateScrollBarVisibility

    scrollFrame:HookScript("OnScrollRangeChanged", UpdateScrollBarVisibility)
    scrollChild:HookScript("OnSizeChanged", UpdateScrollBarVisibility)
    scrollFrame:HookScript("OnSizeChanged", UpdateScrollBarVisibility)
    scrollFrame:HookScript("OnShow", function()
        C_Timer.After(0, UpdateScrollBarVisibility)
    end)
    content:SetScript("OnSizeChanged", function()
        UpdateScrollChildWidth()
    end)

    -- Initial width (deferred so content has resolved its size)
    C_Timer.After(0, UpdateScrollChildWidth)

    content.scrollFrame = scrollFrame
    content.scrollChild = scrollChild
    parent.content = content
    self.contentArea = content
    return content
end

---------------------------------------------------------------------------------
-- Navigation
---------------------------------------------------------------------------------
function GUIFrame:CreateMainFrame()
    if self.mainFrame then return end

    local T = Theme

    local frame = CreateFrame("Frame", "KE_GUIFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate")
    local defaultW, defaultH, defaultY = 950, 700, 50
    frame:SetSize(defaultW, defaultH)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, defaultY)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetResizable(true)
    -- Kept on the table because ToggleMinimize has to drop the height minimum
    -- to collapse and put it back to restore, and two copies of these numbers
    -- would drift.
    GUIFrame.minWidth, GUIFrame.minHeight = 950, 550
    frame:SetResizeBounds(GUIFrame.minWidth, GUIFrame.minHeight)
    frame:EnableMouse(true)
    frame:SetClampedToScreen(true)
    -- Resize/move instrumentation. Faults here are intermittent, so the log
    -- has to be armed before it happens rather than switched on after.
    -- The flag hangs off the FRAME because that is what has a global name --
    -- the addon table is private to the file scope and unreachable from /run:
    --   /run KE_GUIFrame.DEBUG_RESIZE = true
    -- Every handler on both the move path and the size path reports, so the
    -- ORDER they fire in is visible -- a move and a size both engaging is the
    -- shape worth ruling in or out, and it cannot be seen from the end state.
    GUIFrame.isResizing = false
    local function resizeLog(tag)
        if not frame.DEBUG_RESIZE then return end
        local point, _, relativePoint, xOfs, yOfs = frame:GetPoint()
        KE:Print(string.format("%s w=%.1f h=%.1f %s>%s %.1f,%.1f sizing=%s",
            tag, frame:GetWidth() or -1, frame:GetHeight() or -1,
            tostring(point), tostring(relativePoint),
            xOfs or 0, yOfs or 0, tostring(GUIFrame.isResizing)))
    end

    frame:SetScript("OnSizeChanged", function() resizeLog("size") end)

    local function placeTopLeft(x, y)
        x, y = KE:PixelSnap(x), KE:PixelSnap(y)
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
        return x, y
    end

    -- The corner is anchored explicitly, so whatever point the game anchored to
    -- cannot shift the window when its size changes.
    local function settleWindow(x, y, w, h)
        local maxW, maxH = GUIFrame.ResizeRoom(KE:PixelSnap(x), KE:PixelSnap(y),
            UIParent:GetWidth(), UIParent:GetHeight(), GUIFrame.minWidth, GUIFrame.minHeight)
        w, h = GUIFrame.FitWindowSize(KE:PixelSnap(w), KE:PixelSnap(h),
            GUIFrame.minWidth, GUIFrame.minHeight, maxW, maxH)
        frame:SetSize(w, h)
        return placeTopLeft(x, y)
    end

    -- Not before the first show: a frame that has never been laid out can
    -- report nil or stale edges.
    local function readTopLeft()
        local left, top = frame:GetLeft(), frame:GetTop()
        if not (left and top) then return nil end
        return left, top - UIParent:GetHeight()
    end

    local function saveWindowPoint(x, y)
        if not (KE.db and KE.db.global) then return end
        local gs = KE.db.global.GUIState.frame
        if x then
            gs.point, gs.relativePoint, gs.xOffset, gs.yOffset = "TOPLEFT", "TOPLEFT", x, y
        else
            local point, _, relativePoint, xOfs, yOfs = frame:GetPoint()
            gs.point, gs.relativePoint, gs.xOffset, gs.yOffset = point, relativePoint, xOfs, yOfs
        end
    end

    local moving = false
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(f)
        if GUIFrame.isResizing then
            resizeLog("moveBlocked")
            return
        end
        resizeLog("moveStart")
        moving = true
        f:StartMoving(true)
    end)
    -- A collapsed window can be moved, so the size is never touched here.
    frame:SetScript("OnDragStop", function(f)
        resizeLog("moveStop")
        local wasMoving = moving
        moving = false
        if not wasMoving or GUIFrame.isResizing then return end
        f:StopMovingOrSizing()
        local x, y = readTopLeft()
        if x then x, y = placeTopLeft(x, y) end
        saveWindowPoint(x, y)
    end)

    -- Backdrop
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = T.borderSize,
    })
    frame:SetBackdropColor(T.bgDark[1], T.bgDark[2], T.bgDark[3], T.bgDark[4])
    frame:SetBackdropBorderColor(T.border[1], T.border[2], T.border[3], T.border[4])

    -- Title bar
    local header = CreateFrame("Frame", nil, frame)
    header:SetHeight(T.headerHeight)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", T.borderSize, -T.borderSize)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -T.borderSize, -T.borderSize)

    local title = header:CreateFontString(nil, "OVERLAY")
    title:SetPoint("LEFT", header, "LEFT", T.paddingMedium, 0)
    KE:ApplyThemeFont(title, "large")
    title:SetText(KE:ColorTextByTheme("Kitn") .. "Essentials")
    GUIFrame.titleText = title

    if KE.IS_FOREVER then
        local foreverMark = header:CreateTexture(nil, "OVERLAY")
        foreverMark:SetSize(32, 16)
        foreverMark:SetPoint("LEFT", title, "RIGHT", 0, 0)
        foreverMark:SetTexture("Interface\\AddOns\\KitnEssentials\\Media\\GUITextures\\ForeverMark.png")
        foreverMark:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 1)
        foreverMark:SetTexelSnappingBias(0)
        foreverMark:SetSnapToPixelGrid(true)
        GUIFrame.foreverMark = foreverMark
    end

    -- Close button (custom cross texture)
    local closeBtn = CreateFrame("Button", nil, header)
    closeBtn:SetSize(22, 22)
    closeBtn:SetPoint("RIGHT", header, "RIGHT", -6, 0)
    -- The window hides under the mouse, so the tooltip is cleared here rather
    -- than left to OnLeave.
    closeBtn:SetScript("OnClick", function(self)
        if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        GUIFrame:Hide()
    end)
    local closeIcon = closeBtn:CreateTexture(nil, "ARTWORK")
    closeIcon:SetAllPoints()
    closeIcon:SetTexture("Interface\\AddOns\\KitnEssentials\\Media\\GUITextures\\KitnCustomCrossv3.png")
    closeIcon:SetRotation(math.rad(45))
    closeIcon:SetVertexColor(T.textPrimary[1], T.textPrimary[2], T.textPrimary[3], T.textPrimary[4])
    closeBtn:SetScript("OnEnter", function(self)
        closeIcon:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 1)
        if GameTooltip:IsForbidden() then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Close")
        GameTooltip:Show()
    end)
    closeBtn:SetScript("OnLeave", function(self)
        closeIcon:SetVertexColor(T.textPrimary[1], T.textPrimary[2], T.textPrimary[3], T.textPrimary[4])
        if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)

    -- Minimize button: collapses the window to its title bar so in-world
    -- elements can be adjusted without closing the page you are working on.
    -- Sits next to close because both are window-state controls.
    local minimizeBtn = CreateFrame("Button", nil, header)
    minimizeBtn:SetSize(18, 18)
    minimizeBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
    local minimizeIcon = minimizeBtn:CreateTexture(nil, "ARTWORK")
    minimizeIcon:SetAllPoints()
    minimizeIcon:SetTexture("Interface\\AddOns\\KitnEssentials\\Media\\GUITextures\\collapse.png")
    minimizeIcon:SetVertexColor(T.textSecondary[1], T.textSecondary[2], T.textSecondary[3], 1)
    minimizeIcon:SetTexelSnappingBias(0)
    minimizeIcon:SetSnapToPixelGrid(true)

    -- The arrow points at what the click does: down to collapse, up to
    -- restore. Unrotated the texture already points down.
    local function PaintMinimizeArrow()
        minimizeIcon:SetRotation(GUIFrame.minimized and math.pi or 0)
    end
    PaintMinimizeArrow()
    GUIFrame.PaintMinimizeArrow = PaintMinimizeArrow

    minimizeBtn:SetScript("OnEnter", function(self)
        minimizeIcon:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 1)
        if GameTooltip:IsForbidden() then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(GUIFrame.minimized and "Expand" or "Minimize")
        GameTooltip:Show()
    end)
    minimizeBtn:SetScript("OnLeave", function(self)
        minimizeIcon:SetVertexColor(T.textSecondary[1], T.textSecondary[2], T.textSecondary[3], 1)
        if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    minimizeBtn:SetScript("OnClick", function()
        GUIFrame:ToggleMinimize()
    end)
    GUIFrame.minimizeBtn = minimizeBtn

    -- Toggle Anchors button
    local editModeBtn = CreateFrame("Button", nil, header)
    editModeBtn:SetSize(18, 18)
    editModeBtn:SetPoint("RIGHT", minimizeBtn, "LEFT", -8, 0)
    local editModeIcon = editModeBtn:CreateTexture(nil, "ARTWORK")
    editModeIcon:SetAllPoints()
    editModeIcon:SetTexture("Interface\\AddOns\\KitnEssentials\\Media\\GUITextures\\KitnCustomMove.png")
    editModeIcon:SetVertexColor(T.textSecondary[1], T.textSecondary[2], T.textSecondary[3], 1)
    editModeIcon:SetTexelSnappingBias(0)
    editModeIcon:SetSnapToPixelGrid(true)
    editModeBtn.icon = editModeIcon

    -- Exposed so EditMode's Enter/Exit and theme changes can repaint it.
    local editModeHovered = false
    local function PaintEditModeButton()
        local lit = editModeHovered or (KE.EditMode and KE.EditMode:IsActive())
        local c = lit and T.accent or T.textSecondary
        editModeIcon:SetVertexColor(c[1], c[2], c[3], 1)
    end
    GUIFrame.PaintEditModeButton = PaintEditModeButton

    editModeBtn:SetScript("OnEnter", function(self)
        editModeHovered = true
        PaintEditModeButton()
        if GameTooltip:IsForbidden() then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Toggle Anchors")
        GameTooltip:Show()
    end)
    editModeBtn:SetScript("OnLeave", function(self)
        editModeHovered = false
        PaintEditModeButton()
        if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    end)
    editModeBtn:SetScript("OnClick", function()
        if KE.EditMode then
            KE.EditMode:Toggle()
        end
    end)
    GUIFrame.editModeBtn = editModeBtn

    -- Home button (custom texture)
    local homeBtn = CreateFrame("Button", nil, header)
    homeBtn:SetSize(18, 18)
    homeBtn:SetPoint("RIGHT", editModeBtn, "LEFT", -8, 0)
    local homeIcon = homeBtn:CreateTexture(nil, "ARTWORK")
    homeIcon:SetAllPoints()
    homeIcon:SetTexture("Interface\\AddOns\\KitnEssentials\\Media\\GUITextures\\HomeButtonv2.png")
    homeIcon:SetVertexColor(T.textSecondary[1], T.textSecondary[2], T.textSecondary[3], 1)
    homeBtn:SetScript("OnEnter", function(self)
        homeIcon:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 1)
        if GameTooltip:IsForbidden() then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Home Page")
        GameTooltip:Show()
    end)
    homeBtn:SetScript("OnLeave", function(self)
        homeIcon:SetVertexColor(T.textSecondary[1], T.textSecondary[2], T.textSecondary[3], 1)
        if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    homeBtn:SetScript("OnClick", function()
        GUIFrame:DropQueuedPage()
        GUIFrame:SelectSidebarItem("HomePage")
    end)

    -- Header bottom border
    local headerBorder = header:CreateTexture(nil, "BORDER")
    headerBorder:SetHeight(T.borderSize)
    headerBorder:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerBorder:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerBorder:SetColorTexture(T.border[1], T.border[2], T.border[3], T.border[4])

    -- Close on ESC (popup first, then clear search if focused, then the window)
    frame:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then
            self:SetPropagateKeyboardInput(false)
            if GUIFrame.themePopupShown then
                GUIFrame:HideThemePopup()
            elseif GUIFrame.searchEditBox and GUIFrame.searchEditBox:HasFocus() then
                GUIFrame.searchEditBox:SetText("")
                GUIFrame.searchEditBox:ClearFocus()
            else
                GUIFrame:Hide()
            end
        else
            self:SetPropagateKeyboardInput(true)
        end
    end)
    frame:EnableKeyboard(true)

    -- Restore saved position and size. Worked out from the saved values, not
    -- measured: at creation the window has not been shown or laid out, and at
    -- a later refit it may be hidden.
    local function restoreFromSaved()
        local gs = KE.db and KE.db.global and KE.db.global.GUIState.frame
        local w, h = defaultW, defaultH
        if gs and gs.width and gs.height then
            w, h = gs.width, gs.height
        end
        local screenW, screenH = UIParent:GetWidth(), UIParent:GetHeight()
        local x, y
        if gs and gs.point then
            x, y = GUIFrame.TopLeftFromPoint(gs.point, gs.relativePoint, gs.xOffset, gs.yOffset,
                w, h, screenW, screenH)
        end
        -- A saved name that is not an anchor point would make SetPoint error.
        if not x then
            x, y = GUIFrame.TopLeftFromPoint("CENTER", "CENTER", 0, defaultY, w, h, screenW, screenH)
        end
        -- A save from a larger screen can put the corner off this one, and the
        -- room measured from there would not fit the screen.
        x, y = GUIFrame.ClampCorner(x, y, screenW, screenH, GUIFrame.minWidth, GUIFrame.minHeight)
        settleWindow(x, y, w, h)
    end
    restoreFromSaved()

    -- A resolution or UI-scale change refits the window from the saved values,
    -- one frame later so the pixel cache has caught up. Nothing is saved, so
    -- going back to the larger screen restores the saved size.
    local refitPending = false
    local function refit()
        refitPending = false
        -- The grip's own stop settles the window.
        if GUIFrame.isResizing then return end
        local collapsed = GUIFrame.minimized and frame:GetHeight()
        restoreFromSaved()
        if collapsed then
            GUIFrame._savedHeight = frame:GetHeight()
            frame:SetHeight(collapsed)
        end
        -- Labels were measured at the old width. A hidden or collapsed
        -- window defers the check to its next show.
        GUIFrame:ResetLabelRebuilds()
        GUIFrame:QueueLabelRecheck()
    end
    frame:RegisterEvent("UI_SCALE_CHANGED")
    frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    frame:SetScript("OnEvent", function()
        if refitPending then return end
        refitPending = true
        C_Timer.After(0, refit)
    end)

    -- One reload prompt per GUI session, raised on the way out. Hooked on the
    -- FRAME rather than GUIFrame:Hide so no close path can skip it -- the
    -- Escape key, the combat auto-close and the profile switcher all reach
    -- here. Set BEFORE the Hide() below, which is inert because only a user
    -- action ever sets the flag.
    frame:SetScript("OnHide", function()
        if KE.FlushPendingReloadPrompt then KE:FlushPendingReloadPrompt() end
    end)

    frame:Hide()
    self.mainFrame = frame
    self.header = header
    self.title = title

    -- Overlay for dropdowns (renders above content)
    KE.GUIOverlay = CreateFrame("Frame", nil, UIParent)
    KE.GUIOverlay:SetAllPoints(UIParent)
    KE.GUIOverlay:SetFrameStrata("TOOLTIP")
    KE.GUIOverlay:SetFrameLevel(1)
    KE.GUIOverlay:EnableMouse(false)

    -- Create sidebar and content area
    self:CreateContentArea(frame)
    self:CreateSidebar(frame)

    -- Bottom bar (version text + resize handle)
    local bottomBar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    bottomBar:SetHeight(T.footerHeight)
    bottomBar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", T.borderSize, T.borderSize)
    bottomBar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -T.borderSize, T.borderSize)
    bottomBar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    bottomBar:SetBackdropColor(0, 0, 0, 0)
    -- Held on the frame so ToggleMinimize can hide it with the rest of the body.
    GUIFrame.bottomBar = bottomBar

    -- Top border on the bottom bar
    local bottomBarBorder = bottomBar:CreateTexture(nil, "OVERLAY")
    bottomBarBorder:SetHeight(T.borderSize)
    bottomBarBorder:SetPoint("TOPLEFT", bottomBar, "TOPLEFT", 0, 0)
    bottomBarBorder:SetPoint("TOPRIGHT", bottomBar, "TOPRIGHT", 0, 0)
    bottomBarBorder:SetColorTexture(T.border[1], T.border[2], T.border[3], T.border[4])

    -- Version text (left side)
    local versionText = bottomBar:CreateFontString(nil, "OVERLAY")
    versionText:SetPoint("LEFT", bottomBar, "LEFT", T.paddingSmall, 0)
    KE:ApplyThemeFont(versionText, "small")
    GUIFrame.versionText = versionText
    GUIFrame:RefreshVersionText()

    -- Resize grip (right side, custom texture)
    local resizeGrip = CreateFrame("Button", nil, bottomBar)
    resizeGrip:SetSize(23, 23)
    resizeGrip:SetPoint("BOTTOMRIGHT", bottomBar, "BOTTOMRIGHT", 0, 0)
    local resizeTex = resizeGrip:CreateTexture(nil, "ARTWORK")
    resizeTex:SetAllPoints()
    resizeTex:SetTexture("Interface\\AddOns\\KitnEssentials\\Media\\GUITextures\\KitnCustomResizeHandle23px.png")
    resizeTex:SetVertexColor(T.textMuted[1], T.textMuted[2], T.textMuted[3], 0.6)
    local grabW, grabH
    -- OnMouseUp reaches the grip after a drag too, so it and OnHide are the
    -- only stops; the isResizing guard makes a second call a no-op.
    local function stopAndSaveResize()
        if not GUIFrame.isResizing then return end
        resizeLog("sizeStop")
        GUIFrame.isResizing = false
        frame:StopMovingOrSizing()

        -- A press with no drag can still register a pixel of change; a click
        -- must not commit it.
        local w, h = GUIFrame.KeepGrabSize(grabW, grabH, frame:GetWidth(), frame:GetHeight())
        grabW, grabH = nil, nil

        -- The game re-anchors to a point of its own choosing on stop, so the
        -- top-left corner is set again after the size, at whole pixels.
        local x, y = readTopLeft()
        if x then
            x, y = settleWindow(x, y, w, h)
        else
            frame:SetSize(KE:PixelSnap(w), KE:PixelSnap(h))
        end
        if KE.db and KE.db.global then
            local gs = KE.db.global.GUIState.frame
            gs.width = frame:GetWidth()
            gs.height = frame:GetHeight()
        end
        saveWindowPoint(x, y)
        resizeLog("sizeSaved")
        GUIFrame:ResetLabelRebuilds()
        GUIFrame:QueueLabelRecheck()
    end
    -- The maximum is the room to the screen's right and bottom edges, so the
    -- drag stops there instead of the screen clamp moving the window.
    resizeGrip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or GUIFrame.isResizing then return end
        resizeLog("sizeStart")
        local x, y = readTopLeft()
        if x then
            local maxW, maxH = GUIFrame.ResizeRoom(x, y, UIParent:GetWidth(), UIParent:GetHeight(),
                GUIFrame.minWidth, GUIFrame.minHeight)
            frame:SetResizeBounds(GUIFrame.minWidth, GUIFrame.minHeight, maxW, maxH)
            if frame.DEBUG_RESIZE then
                resizeLog(string.format("sizeBounds %.1fx%.1f", maxW, maxH))
            end
        end
        GUIFrame.isResizing = true
        grabW, grabH = frame:GetWidth(), frame:GetHeight()
        local alwaysStartFromMouse = true
        frame:StartSizing("BOTTOMRIGHT", alwaysStartFromMouse)
    end)
    -- Only the button that started the resize ends it.
    resizeGrip:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then stopAndSaveResize() end
    end)
    resizeGrip:SetScript("OnHide", stopAndSaveResize)
    resizeGrip:SetScript("OnEnter", function()
        resizeTex:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 0.8)
    end)
    resizeGrip:SetScript("OnLeave", function()
        resizeTex:SetVertexColor(T.textMuted[1], T.textMuted[2], T.textMuted[3], 0.6)
    end)

    -- Adjust content area to account for bottom bar
    if self.contentArea then
        self.contentArea:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -T.borderSize, T.footerHeight)
    end
end

---------------------------------------------------------------------------------
-- Page Rendering
---------------------------------------------------------------------------------

-- Combat handling: Close GUI on entering combat, reopen on leaving combat
local combatFrame = CreateFrame("Frame")
combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
combatFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
combatFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        -- A Show still waiting a frame for its build counts as open.
        local pending = GUIFrame._openPending
        GUIFrame._openPending = nil
        if GUIFrame:IsShown() then
            GUIFrame.reopenAfterCombat = true
            GUIFrame:Hide()
        elseif pending then
            GUIFrame.reopenAfterCombat = true
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if GUIFrame.reopenAfterCombat then
            GUIFrame.reopenAfterCombat = nil
            GUIFrame:Show()
        end
    end
end)
