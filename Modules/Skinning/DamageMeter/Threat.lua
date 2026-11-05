-- ╔══════════════════════════════════════════════════════════╗
-- ║  DamageMeter/Threat.lua                                  ║
-- ║  Module: Damage Meter                                    ║
-- ║  Purpose: The Threat view, on WoW Forever only: its      ║
-- ║           rules and its read of the group's threat,      ║
-- ║           served as a plain-table session.               ║
-- ╚══════════════════════════════════════════════════════════╝

if not KitnEssentials then return end

---@class DamageMeter: AceModule, AceEvent-3.0
local DM = KitnEssentials:GetModule("DamageMeter")

local math_floor = math.floor
local format = string.format
local table_sort = table.sort

local EDGE, PULL_ROW = "AggroEdge", "PullRow"
DM.THREAT_EDGE, DM.THREAT_PULL_ROW = EDGE, PULL_ROW

local RED_AT, AMBER_AT = 95, 80

function DM.ThreatPullRaw(raw, scaled)
    if not scaled or scaled <= 0 then return nil end
    return raw * 100 / scaled
end

function DM.ThreatPct(scaled)
    return math_floor(scaled + 0.5)
end

function DM.ThreatBlock(pct)
    if pct >= RED_AT then return "red" end
    if pct >= AMBER_AT then return "amber" end
    return nil
end

function DM.ThreatHolderLabel(role)
    if role == "TANK" then return "TANK" end
    return "AGGRO"
end

-- Returns the block behind the number. AGGRO warns the group, so solo it has none.
-- In Pull Aggro row AGGRO's is the only block.
function DM.ThreatDress(layout, isHolder, label, pct, inGroup)
    if isHolder then
        if label == "AGGRO" and inGroup then return "red" end
        return nil
    end
    if layout == PULL_ROW then return nil end
    return DM.ThreatBlock(pct)
end

-- Filled as percents are seen, so a steady list builds no percent strings.
local pctText = setmetatable({}, { __index = function(t, pct)
    local s = format("%d%%", pct)
    t[pct] = s
    return s
end })

function DM.ThreatRowText(layout, isHolder, label, pct, rawText, isPull)
    if isPull then return rawText end
    if layout == PULL_ROW then
        return rawText .. "  " .. (isHolder and label or pctText[pct])
    end
    if isHolder then return label end
    return pctText[pct]
end

local function ByHolderThenPercent(a, b)
    if a.holder ~= b.holder then return a.holder == true end
    if a.scaled ~= b.scaled then return a.scaled > b.scaled end
    return a.order < b.order
end

local function ByRaw(a, b)
    if a.raw ~= b.raw then return a.raw > b.raw end
    return a.order < b.order
end

function DM.ThreatSort(list, layout)
    table_sort(list, layout == PULL_ROW and ByRaw or ByHolderThenPercent)
end

-- guid is plain or nil; the caller tests secrecy. Returns whether the mob
-- changed and whether "the same mob" can be trusted, and remembers this read.
-- With a secret GUID only `target` is trusted: the generation sees its every
-- change, while a boss slot or a derived token can point at another mob unseen.
function DM.ThreatMobChange(prev, guid, gen, token)
    local bothPlain = guid ~= nil and prev.guid ~= nil
    local changed
    if bothPlain then
        changed = guid ~= prev.guid
    else
        changed = gen ~= prev.gen or token ~= prev.token
    end
    local trusted = not changed and (bothPlain or token == "target")
    prev.guid, prev.gen, prev.token = guid, gen, token
    return changed, trusted
end

-- pct is nil when the player's own row did not read. Every doubt fails toward
-- a missed sound rather than a false one. Returns fire80, fireLost.
function DM.ThreatWarnStep(state, changed, trusted, pct, isHolder, tankSeat)
    if changed then state.armed, state.held = true, false end
    if state.armed == nil then state.armed = true end
    if pct == nil then
        state.armed, state.held = true, false
        return false, false
    end
    local fire80, fireLost = false, false
    if pct < AMBER_AT then
        if not isHolder then state.armed = true end
    elseif state.armed and not isHolder and not tankSeat then
        state.armed = false
        fire80 = true
    end
    if isHolder then
        state.held = true
    elseif state.held then
        state.held = false
        fireLost = tankSeat == true and trusted == true
    end
    return fire80, fireLost
end

local BOSS_UNITS = { "boss1", "boss2", "boss3", "boss4", "boss5" }

function DM.ThreatPickMob(attackable, friendly)
    if attackable("target") then return "target" end
    if friendly("target") and attackable("targettarget") then return "targettarget" end
    for i = 1, #BOSS_UNITS do
        if attackable(BOSS_UNITS[i]) then return BOSS_UNITS[i] end
    end
    return nil
end

local SAMPLE_CLASSES = {
    { "WARRIOR", "Warrior" }, { "ROGUE", "Rogue" }, { "MAGE", "Mage" },
    { "PRIEST", "Priest" }, { "HUNTER", "Hunter" }, { "WARLOCK", "Warlock" },
    { "DRUID", "Druid" }, { "PALADIN", "Paladin" }, { "SHAMAN", "Shaman" },
}
local SAMPLE_PCTS = { 100, 97, 91, 84, 72, 60, 48, 36, 24 }
local SAMPLE_COUNT = 40
local SAMPLE_TOP_RAW = 12000
local SAMPLE_PULL_RAW = 11000
local sampleLists = {}

local function BuildSampleRows(layout)
    local rows = {}
    for i = 1, SAMPLE_COUNT do
        local class = SAMPLE_CLASSES[(i - 1) % #SAMPLE_CLASSES + 1]
        local pct = SAMPLE_PCTS[i] or math.max(2, 24 - (i - 9))
        local raw = math_floor(SAMPLE_TOP_RAW * pct / 100)
        local isHolder = i == 1
        local label = isHolder and "TANK" or nil
        rows[i] = {
            name = class[2], classFilename = class[1], isSample = true, isLocalPlayer = false,
            holder = isHolder, scaled = pct, raw = raw, order = i,
            fillAmount = layout == PULL_ROW and raw or pct,
            threatText = DM.ThreatRowText(layout, isHolder, label, pct, DM.FormatBarValue(raw, nil, "Amount"), false),
            threatBlock = DM.ThreatDress(layout, isHolder, label, pct, true),
        }
    end
    if layout == PULL_ROW then
        rows[#rows + 1] = {
            name = "Pull Aggro", classFilename = "", isSample = true, isLocalPlayer = false,
            holder = false, scaled = 100, raw = SAMPLE_PULL_RAW, order = 0,
            fillAmount = SAMPLE_PULL_RAW, threatPull = true,
            threatText = DM.ThreatRowText(layout, false, nil, 100, DM.FormatBarValue(SAMPLE_PULL_RAW, nil, "Amount"), true),
        }
    end
    DM.ThreatSort(rows, layout)
    local rank = 0
    for i = 1, #rows do
        if not rows[i].threatPull then
            rank = rank + 1
            rows[i].threatRank = rank
        end
    end
    return rows
end

-- Returns the list and the maximum its rows fill against.
function DM.ThreatSampleRows(layout)
    if layout ~= PULL_ROW then layout = EDGE end
    local rows = sampleLists[layout]
    if not rows then
        rows = BuildSampleRows(layout)
        sampleLists[layout] = rows
    end
    return rows, layout == PULL_ROW and rows[1].raw or 100
end
