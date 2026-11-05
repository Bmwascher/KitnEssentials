-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/DungeonTools/RunSummary/RunRules.lua            ║
-- ║  Purpose: Run Summary's pure rules. No WoW API, no       ║
-- ║           frames.                                        ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local Rules = {}
KE.RunRules = Rules

Rules.MAX_RUNS = 80
Rules.MAX_KILLS = 10
Rules.HOUR = 3600
Rules.HOUR_CAP = 10
Rules.HOUR_WARN_AT = 9
Rules.CHAT_LIMIT = 255
Rules.ROW_CAP = 12
Rules.BAR_SCALE = 1.25
Rules.DROP_WINDOW = 900
Rules.RARE = 3

---------------------------------------------------------------------------------
-- Places and run state
---------------------------------------------------------------------------------

function Rules.SamePlace(mapA, nameA, mapB, nameB)
    if nameA ~= nameB then return false end
    local a, b = mapA or 0, mapB or 0
    return a == 0 or b == 0 or a == b
end

function Rules.PlaceIndex(map, name)
    if type(map) == "number" and map ~= 0 then return map end
    return "name:" .. (name or "")
end

-- ghost is nil when the answer read secret, which keeps the run open. A login
-- outside closes the run even as a ghost; a reload does not.
function Rules.ZoneDecision(hasOpen, state, samePlace, ghost, login)
    if state == "secret" then return "none" end
    if state == "in" then
        if not hasOpen then return "begin" end
        return samePlace and "resume" or "replace"
    end
    if not hasOpen then return "none" end
    if ghost ~= false and not login then return "hold" end
    return "close"
end

-- entered is a time and id is an identity: two runs can start in one second.
function Rules.NextRunId(last, now)
    if last and last >= now then return last + 1 end
    return now
end

function Rules.IsWorthKeeping(open)
    if open.clockAt or (open.xp or 0) > 0 or (open.coins or 0) > 0 then return true end
    if type(open.deaths) == "table" and next(open.deaths) ~= nil then return true end
    return type(open.rep) == "table" and next(open.rep) ~= nil
end

---------------------------------------------------------------------------------
-- Clocks
---------------------------------------------------------------------------------

function Rules.CloseGap(open, now)
    if open.seen then
        local away = now - open.seen
        if away > 0 then
            open.skipped = (open.skipped or 0) + away
            -- A corpse run costs clear time, so a ghost's gap leaves that clock alone.
            if not open.seenGhost then
                open.plainSkipped = (open.plainSkipped or 0) + away
                if open.clockAt then open.clockSkipped = (open.clockSkipped or 0) + away end
            end
        end
    end
    open.seen, open.seenGhost = nil, nil
end

function Rules.OpenGap(open, now, ghost)
    if open.seen and open.seenGhost and not ghost then Rules.CloseGap(open, now) end
    if not open.seen then
        open.seen = now
        open.seenGhost = ghost and true or nil
    end
end

function Rules.InsideTime(open, now)
    local skipped = open.skipped or 0
    if open.seen and open.seen < now then skipped = skipped + (now - open.seen) end
    local elapsed = now - (open.entered or now) - skipped
    if elapsed < 0 then return 0 end
    return elapsed
end

function Rules.ClearTime(open, now)
    if not open.clockAt then return nil end
    local skipped = open.clockSkipped or 0
    if open.seen and not open.seenGhost and open.seen < now then skipped = skipped + (now - open.seen) end
    local elapsed = now - open.clockAt - skipped
    if elapsed < 0 then return 0 end
    return elapsed
end

---------------------------------------------------------------------------------
-- XP and coins
---------------------------------------------------------------------------------

function Rules.AddXP(open, xp, xpMax, baseline)
    if type(xp) ~= "number" then return end
    if type(xpMax) ~= "number" then xpMax = 0 end
    if baseline or not open.lastXP then
        open.lastXP, open.lastMax = xp, xpMax
        return
    end
    if xp >= open.lastXP then
        open.xp = (open.xp or 0) + (xp - open.lastXP)
    else
        local span = (open.lastMax or 0) - open.lastXP
        if span < 0 then span = 0 end
        open.xp = (open.xp or 0) + span + xp
    end
    open.lastXP, open.lastMax = xp, xpMax
end

-- Turns one of the game's format strings into a pattern that captures its fields.
local function FormatPattern(phrase)
    local escaped = phrase:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    local pattern = escaped:gsub("%%%%d", "(%%d+)"):gsub("%%%%s", "(.-)")
    return pattern
end

function Rules.ParseCoins(text, goldFormat, silverFormat, copperFormat)
    if type(text) ~= "string" then return 0 end
    if type(goldFormat) ~= "string" or type(silverFormat) ~= "string" or type(copperFormat) ~= "string" then
        return 0
    end
    return (tonumber(text:match(FormatPattern(goldFormat))) or 0) * 10000
        + (tonumber(text:match(FormatPattern(silverFormat))) or 0) * 100
        + (tonumber(text:match(FormatPattern(copperFormat))) or 0)
end

-- Returns the faction and amount of one reputation gain line, or nil.
function Rules.ParseRep(text, gainFormat)
    if type(text) ~= "string" or type(gainFormat) ~= "string" then return nil end
    local faction, amount = text:match("^" .. FormatPattern(gainFormat) .. "$")
    amount = tonumber(amount)
    if not faction or faction == "" or not amount then return nil end
    return faction, amount
end

---------------------------------------------------------------------------------
-- Eviction
---------------------------------------------------------------------------------

-- Newest first: the tail is the oldest.
function Rules.TrimRuns(runs, cap)
    for i = #runs, cap + 1, -1 do runs[i] = nil end
end

function Rules.PushKill(record, at, took, runId, keep)
    record.n = (record.n or 0) + 1
    record.first = record.first or at
    record.at = record.at or {}
    record.took = record.took or {}
    record.run = record.run or {}
    if #record.at >= keep then
        table.remove(record.at, 1)
        table.remove(record.took, 1)
        table.remove(record.run, 1)
    end
    record.at[#record.at + 1] = at
    record.took[#record.took + 1] = took or false
    record.run[#record.run + 1] = runId
end

function Rules.FindRun(runs, id)
    if type(runs) ~= "table" then return nil end
    for i = 1, #runs do
        if runs[i].id == id then return runs[i] end
    end
    return nil
end

---------------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------------

function Rules.FormatTime(seconds)
    seconds = math.floor(tonumber(seconds) or 0)
    if seconds < 0 then seconds = 0 end
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor(seconds % 3600 / 60)
    local secs = seconds % 60
    if hours > 0 then return string.format("%d:%02d:%02d", hours, minutes, secs) end
    return string.format("%d:%02d", minutes, secs)
end

function Rules.Commas(n)
    local text = tostring(math.floor(n or 0))
    local grouped = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (grouped:gsub("^,", ""))
end

function Rules.PlainCoins(copper)
    copper = math.floor(tonumber(copper) or 0)
    if copper < 0 then copper = 0 end
    local parts = {}
    local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if gold > 0 then parts[#parts + 1] = gold .. "g" end
    if silver > 0 then parts[#parts + 1] = silver .. "s" end
    if rest > 0 then parts[#parts + 1] = rest .. "c" end
    if #parts == 0 then return "0c" end
    return table.concat(parts, " ")
end
