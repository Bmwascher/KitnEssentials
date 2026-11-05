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
