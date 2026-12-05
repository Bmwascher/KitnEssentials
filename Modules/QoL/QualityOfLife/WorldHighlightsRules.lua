-- ╔══════════════════════════════════════════════════════════╗
-- ║  WorldHighlightsRules.lua                                ║
-- ║  Purpose: The pure rules behind World Highlights: no     ║
-- ║           frames and no events, so the spec suite        ║
-- ║           drives them.                                   ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local pairs = pairs
local tonumber = tonumber
local type = type

local Rules = {}
KE.WorldHighlightsRules = Rules

Rules.INTERACT_CVAR = "SoftTargetInteract"
Rules.PLATE_CVAR = "SoftTargetNameplateInteract"
Rules.SPARKLE_FLAG = "outlineModeShowLootEffectWhenDisabled"

local SOFT_CVARS = {
    { "SoftTargetInteractRange", "15" },
    { "SoftTargetInteractOnlyInRange", "0" },
    { "SoftTargetIconInteract", "1" },
    { "SoftTargetIconGameObject", "1" },
    { "SoftTargetLowPriorityIcons", "1" },
}
-- A change to one of these while the module runs is set back, and the latest outside
-- value is the one restored. Range and the interact setting stay the player's.
local KEPT_CVARS = {
    softtargetinteractonlyinrange = "SoftTargetInteractOnlyInRange",
    softtargeticoninteract = "SoftTargetIconInteract",
    softtargeticongameobject = "SoftTargetIconGameObject",
    softtargetlowpriorityicons = "SoftTargetLowPriorityIcons",
}
local QUEST_CVARS = {
    { Rules.SPARKLE_FLAG, "1" },
}

local GAME_OBJECTS = { herb = true, ore = true, quest = true, chest = true, bobber = true }
local CURSOR_WORDS = {
    herb = "herb", mine = "ore", mining = "ore",
    -- A giver's cursor for a repeatable, important or meta quest does not say "quest".
    quest = "quest", recurring = "quest", important = "quest", wrapper = "quest",
}
local GUID_OBJECT = "^GameObject%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)%-"

local REACH_HOLD, LOCK_HOLD = 0.15, 0.6
local BURST_COOLDOWN = 3
local UNREADABLE = "unreadable"
local SKILL_ORANGE, SKILL_YELLOW, SKILL_GREEN = 25, 50, 100
local PROFESSION_NAME = { herb = "Herbalism", ore = "Mining" }
local TIER_TEXT = {
    orange = "Skill-up every gather",
    yellow = "Skill-up likely",
    green = "Skill-up unlikely",
    gray = "No skill-up",
}

---------------------------------------------------------------------------------
-- CVar records
---------------------------------------------------------------------------------

-- A client can read a written number back in another form, 15 as 15.000000,
-- and that is not a player change.
function Rules.Same(a, b)
    if a == b then return true end
    local x, y = tonumber(a), tonumber(b)
    return x ~= nil and x == y
end

-- The record { own, wrote } exists only while the module owns the CVar. A value
-- that no longer matches the last write was set by the player, so a restore
-- leaves it alone. wanted == nil means restore. A locked call only defers, so no
-- setting changes in a fight. Callers run after the client has loaded its CVars, so
-- a nil current is a CVar this client does not have, and a record of it is dead.
function Rules.RunCVar(record, current, wanted, locked, trySet)
    if type(record) ~= "table" or type(record.own) ~= "string" or type(record.wrote) ~= "string" then
        record = nil
    end
    if locked then return record, true end
    if type(current) ~= "string" then return nil, false end
    if record and not Rules.Same(current, record.wrote) then record = nil end
    if wanted == nil then
        if not record or Rules.Same(current, record.own) then return nil, false end
        if trySet(record.own) then return nil, false end
        return record, false
    end
    if Rules.Same(current, wanted) then return record, false end
    if trySet(wanted) then
        return { own = record and record.own or current, wrote = wanted }, false
    end
    return record, false
end

-- Each entry is { cvar, wanted }; a nil wanted asks for that CVar's restore.
function Rules.QuestList(keepSparkle)
    local list = {}
    for i = 1, #QUEST_CVARS do
        local entry = QUEST_CVARS[i]
        list[i] = { entry[1], keepSparkle and entry[2] or nil }
    end
    return list
end

-- The interact setting is asked for once per enable, so a player who turns the
-- game's Enable Interact Key off keeps it off.
function Rules.ApplyList(lookFor, keepSparkle, interactSet)
    local list = {}
    if not interactSet then list[1] = { Rules.INTERACT_CVAR, "3" } end
    for i = 1, #SOFT_CVARS do list[#list + 1] = SOFT_CVARS[i] end
    list[#list + 1] = { "SoftTargetInteractArc", lookFor or "2" }
    local quest = Rules.QuestList(keepSparkle)
    for i = 1, #quest do list[#list + 1] = quest[i] end
    return list
end

-- The game's Enable Interact Key box writes Any (3) when ticked and Gamepad (1) when
-- not, so the keyboard's interact is off at 0 or 1.
function Rules.InteractOff(value)
    local n = tonumber(value)
    return n == 0 or n == 1
end

-- A CVAR_UPDATE name, in whatever case it comes, as the kept CVar it names, or nil.
function Rules.KeptCVar(name)
    if type(name) ~= "string" then return nil end
    return KEPT_CVARS[name:lower()]
end

-- The kept CVars in pending, each once, with the value the apply writes.
function Rules.KeepList(pending)
    local list = {}
    for i = 1, #SOFT_CVARS do
        local entry = SOFT_CVARS[i]
        if pending[entry[1]] and Rules.KeptCVar(entry[1]) then list[#list + 1] = entry end
    end
    return list
end

local function KeptWanted(cvar)
    for i = 1, #SOFT_CVARS do
        if SOFT_CVARS[i][1] == cvar and Rules.KeptCVar(cvar) then return SOFT_CVARS[i][2] end
    end
    return nil
end

-- An outside change to a kept CVar, noted when it happens, so a set-back that waits
-- for combat, or a restore that comes first, keeps the latest value. moved marks a
-- record whose own came from such a change: a later change back to the written value
-- then owns nothing, while a rewrite of the value already there changes nothing.
function Rules.NoteChange(record, cvar, value)
    if type(value) ~= "string" then return record end
    if type(record) ~= "table" or type(record.own) ~= "string" or type(record.wrote) ~= "string" then
        record = nil
    end
    local wrote = record and record.wrote or KeptWanted(cvar)
    if wrote == nil then return record end
    if Rules.Same(value, wrote) then
        if record and not record.moved then return record end
        return nil
    end
    return { own = value, wrote = wrote, moved = true }
end

-- A kept CVar is set back at most this often per session or enable. Past it, the
-- change stays and is noted, so no other writer can keep the two going.
Rules.KEEP_LIMIT = 5

function Rules.KeepDue(count)
    return (count or 0) < Rules.KEEP_LIMIT
end

-- A kept CVar is owed a set-back only while its record holds an outside change: an
-- event that changed nothing, or a change back to the written value, needs none.
function Rules.SetBackDue(record)
    return type(record) == "table" and record.moved == true
end

-- A kept CVar past its limit is left as changed until a reload, so an apply leaves it
-- out too. counts holds each one's spent set-backs, the refused one included.
function Rules.WithoutCapped(list, counts)
    local out = {}
    for i = 1, #list do
        local cvar = list[i][1]
        local capped = Rules.KeptCVar(cvar) and (counts[cvar] or 0) > Rules.KEEP_LIMIT
        if not capped then out[#out + 1] = list[i] end
    end
    return out
end

-- The echo of the module's own write: the setting being written, now at the value
-- written. Any other change during that write, to another setting or to another
-- value, is an outside change.
function Rules.IsEcho(name, current, writingName, writingValue)
    if type(name) ~= "string" or type(writingName) ~= "string" or type(current) ~= "string" then return false end
    return name:lower() == writingName:lower() and Rules.Same(current, writingValue)
end

---------------------------------------------------------------------------------
-- What may light, and where
---------------------------------------------------------------------------------

function Rules.IsGameObject(category)
    return GAME_OBJECTS[category] == true
end

-- Nothing can light in combat or in any instance, PvP and arena included.
function Rules.PlaceOpen(facts)
    return not (facts.inCombat or facts.inInstance)
end

-- A plate on a corpse or a giver can carry a mob's GUID, and the Interrupt
-- Tracker brings a waiting kick icon back to any plate with that GUID, so both
-- stay dark while its plates run.
function Rules.CategoryOpen(category, facts)
    if not Rules.PlaceOpen(facts) then return false end
    if facts.trackerPlates and not Rules.IsGameObject(category) then return false end
    return true
end

-- A skill of 0 or less is a character without the profession. A quest may still
-- let it use the object, so the quest wins and only the cursor can lock it.
function Rules.ObjectCategory(nodeCategory, isBobber, cursorCategory, questRelated, skill)
    local category = nodeCategory or (isBobber and "bobber") or cursorCategory
    if (category == "herb" or category == "ore") and (skill == nil or skill > 0) then return category end
    if questRelated then return "quest" end
    return category
end

function Rules.UnitCategory(cursorCategory, isDead, hasLoot, canLoot)
    if isDead then
        if hasLoot == true and canLoot ~= false then return "corpse" end
        return nil
    end
    if cursorCategory == "quest" then return "giver" end
    return nil
end

function Rules.CursorFromName(name)
    if type(name) ~= "string" then return nil, false end
    name = name:lower()
    local unable = name:find("unable", 1, true) ~= nil
    for word, category in pairs(CURSOR_WORDS) do
        if name:find(word, 1, true) then return category, unable end
    end
    return nil, unable
end

function Rules.ObjectID(guid)
    if type(guid) ~= "string" then return nil end
    return tonumber(guid:match(GUID_OBJECT))
end

-- A corpse's plate shows an empty bar that says nothing, so it never shows while
-- lit. A giver's follows its switch.
function Rules.HidesBar(category, hideGiverBar)
    return category == "corpse" or (category == "giver" and hideGiverBar == true)
end

-- A profession listed with no rank is a failed read, not a missing profession.
function Rules.SkillFromRank(rank, modifier)
    if type(rank) ~= "number" then return nil end
    return rank + (type(modifier) == "number" and modifier or 0)
end

-- A nil skill is a profession read that failed, which locks nothing. The cursor
-- reads unable on anything out of reach, so it counts only within reach.
function Rules.IsLocked(category, tier, skill, unable, near)
    if unable == true and near == true then return true end
    if category == "herb" or category == "ore" then
        return tier == "red" or (skill ~= nil and skill <= 0)
    end
    return false
end

-- Moves what a lit object shows toward what was just read, and returns true when it
-- changes. The cursor and the range flag need not change in the same read, so a state
-- must read the same across its hold, and a new lock holds longest: a cursor still
-- unable just inside reach shows no gray, and a burst waits for the two to agree.
function Rules.HoldStep(state, ready, locked, waited)
    if ready == state.ready and locked == state.locked then
        state.heldFor = nil
        return false
    end
    if ready ~= state.wantReady or locked ~= state.wantLocked or not state.heldFor then
        state.wantReady, state.wantLocked, state.heldFor = ready, locked, 0
        return false
    end
    state.heldFor = state.heldFor + waited
    local hold = (locked and not state.locked) and LOCK_HOLD or REACH_HOLD
    if state.heldFor < hold then return false end
    state.ready, state.locked, state.heldFor = ready, locked, nil
    return true
end

-- log maps a GUID to the time of its last burst. A nil guid is an object the
-- client would not name, which counts as the same object as any recent burst.
function Rules.BurstDue(wasReady, ready, locked, now, log, guid)
    if locked or not ready or wasReady ~= false then return false end
    if guid == nil then
        for _, at in pairs(log) do
            if now - at < BURST_COOLDOWN then return false end
        end
        return true
    end
    local at = log[guid]
    if at and now - at < BURST_COOLDOWN then return false end
    at = log[UNREADABLE]
    return not (at and now - at < BURST_COOLDOWN)
end

function Rules.NoteBurst(log, now, guid)
    for key, at in pairs(log) do
        if now - at >= BURST_COOLDOWN then log[key] = nil end
    end
    log[guid or UNREADABLE] = now
end

---------------------------------------------------------------------------------
-- The skill line
---------------------------------------------------------------------------------

function Rules.Tier(skill, need)
    if skill < need then return "red" end
    local over = skill - need
    if over < SKILL_ORANGE then return "orange" end
    if over < SKILL_YELLOW then return "yellow" end
    if over < SKILL_GREEN then return "green" end
    return "gray"
end

function Rules.TierText(category, need, tier)
    if tier == "red" then
        return ("Requires %s %d"):format(PROFESSION_NAME[category] or "skill", need)
    end
    return TIER_TEXT[tier]
end

---------------------------------------------------------------------------------
-- Rivals
---------------------------------------------------------------------------------

-- A fishing session in another addon holds the soft-target range at its own value
-- and puts back the one before it when it ends. A write during it would save the
-- session's value as the player's, and a restore would read it as a player change.
function Rules.RivalHolds(eui)
    if type(eui) ~= "table" then return false end
    local fishing = eui.fishing
    if type(fishing) ~= "table" then return false end
    local held = fishing.held
    if type(held) ~= "table" then return false end
    return held.reel ~= nil
end

---------------------------------------------------------------------------------
-- Saved settings
---------------------------------------------------------------------------------

-- An imported profile is checked only by its block's type, so a value of the wrong
-- type, or a table that is not one, goes back to its default. The defaults nest one
-- level, and so does this.
function Rules.Repair(db, defaults)
    for key, default in pairs(defaults) do
        local value = db[key]
        if type(default) ~= "table" then
            if type(value) ~= type(default) then db[key] = default end
        elseif type(value) ~= "table" then
            local copy = {}
            for k, v in pairs(default) do copy[k] = v end
            db[key] = copy
        else
            for k, v in pairs(default) do
                if type(value[k]) ~= type(v) then value[k] = v end
            end
        end
    end
end
