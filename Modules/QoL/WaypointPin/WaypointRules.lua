-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/QoL/WaypointPin/WaypointRules.lua               ║
-- ║  Purpose: Waypoint Pin's pure rules and the helper's     ║
-- ║           refusals. No WoW API, no frames.               ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local abs, floor, min = math.abs, math.floor, math.min
local concat = table.concat
local format = string.format
local ipairs, pairs, tonumber, type = ipairs, pairs, tonumber, type

local Rules = {}
KE.WaypointRules = Rules

Rules.ARRIVAL_HOLD = 4
Rules.OBJECTIVE_MAX = 6
Rules.SAMPLE_TICKS = 10
Rules.TEXT_NO_MAP = "That map does not take waypoints."

local MIN_CLOSING, MAX_CLOSING, SMOOTH = 1, 60, 0.5
local STOPPED_BELOW, RUN_SPEED = 0.5, 7
local REACHED, LEAVE_MARGIN = 5, 2
local QUEST_NEAR, QUEST_LEAVE = 40, 55
local CLOSE_SHOW, CLOSE_HIDE = 200, 220
local SAME_WITHIN = 0.05
local PERCENT = 100
local TAN_30 = 0.5774

---------------------------------------------------------------------------------
-- Travel time
---------------------------------------------------------------------------------

function Rules.NewTravel()
    return { streak = 0 }
end

-- The first sample after a stop or a turn is only part speed, so a time waits
-- for two good samples in a row, and a stop reads the rate before the sample it
-- cut short.
function Rules.TravelSample(state, yards, dt)
    local before = state.yards
    state.yards = yards
    if not before or not dt or dt <= 0 then return "none" end

    local rate = (before - yards) / dt
    if rate >= MIN_CLOSING and rate <= MAX_CLOSING then
        state.prev = state.closing
        state.closing = state.closing and state.closing + (rate - state.closing) * SMOOTH or rate
        state.streak = state.streak + 1
        if state.streak >= 2 then return "closing", yards / state.closing end
        return "none"
    end

    state.lastGood = state.prev or state.closing or state.lastGood
    state.closing, state.prev, state.streak = nil, nil, 0
    if abs(rate) < STOPPED_BELOW then return "stopped", yards / (state.lastGood or RUN_SPEED) end
    return "away"
end

local function RoundTo(value, step)
    return floor(value / step + 0.5) * step
end

function Rules.FormatTravel(seconds)
    local rounded = seconds
    if seconds < 60 then
        rounded = RoundTo(seconds, 5)
        if rounded < 5 then rounded = 5 end
    elseif seconds < 600 then
        rounded = RoundTo(seconds, 10)
    end
    if rounded >= 600 then return format("~%d min", floor(rounded / 60 + 0.5)) end
    if rounded >= 60 then return format("~%d:%02d", floor(rounded / 60), rounded % 60) end
    return format("~%d s", rounded)
end

---------------------------------------------------------------------------------
-- Arrival and close range
---------------------------------------------------------------------------------

function Rules.NewArrival()
    return { seenAway = false, seenFar = false, done = false }
end

function Rules.ArrivalStep(state, yards, near)
    if yards > REACHED + LEAVE_MARGIN then state.seenAway = true end
    if yards > near + LEAVE_MARGIN then state.seenFar = true end
    if state.done or not state.seenAway then return false end
    if yards <= (state.seenFar and near or REACHED) then
        state.done = true
        return true
    end
    return false
end

function Rules.ReachedStep(reached, yards, near, isQuest, hasGround)
    if hasGround then return false end
    local inside, leave = near, near + LEAVE_MARGIN
    if isQuest then inside, leave = QUEST_NEAR, QUEST_LEAVE end
    if yards > leave then return false end
    if yards <= inside then return true end
    return reached
end

function Rules.CloseStep(wasClose, yards)
    if yards < CLOSE_SHOW then return true end
    if yards > CLOSE_HIDE then return false end
    return wasClose
end

function Rules.ObjectivePlace(mode, close, questNear)
    if mode == "off" then return nil end
    if questNear then return "bar" end
    if mode == "always" or close then return "box" end
    return nil
end

---------------------------------------------------------------------------------
-- What the pin follows
---------------------------------------------------------------------------------

local KIND_TICKS = { quest = "FollowQuests", corpse = "FollowCorpse", other = "FollowOther" }
local SOURCE_TICKS = { guide = "FollowRestedXP", tomtom = "FollowTomTom" }

function Rules.ShouldRide(ctx)
    local db = ctx.db
    if ctx.inside and not (ctx.supported and db.ShowInInstances) then return false end
    local key
    if ctx.category == "user" then
        key = SOURCE_TICKS[ctx.source] or "FollowMapPins"
    else
        key = KIND_TICKS[ctx.category]
    end
    return key ~= nil and db[key] == true
end

-- The one place that decides when a target is new, which restarts its trip line,
-- travel time and arrival state. event is "tracking", "waypoint" or "refresh";
-- identity is nil when the game gives no id for the target. Repeating "refresh"
-- never makes a new target, so each caller can run it freely.
Rules.NO_ID = "no id"

function Rules.TargetStep(key, event, category, identity)
    if not category then return nil, false end
    local nextKey = identity or Rules.NO_ID
    if event == "tracking" and not identity then return nextKey, true end
    if event == "waypoint" and category == "user" then return nextKey, true end
    return nextKey, nextKey ~= key
end

-- Whether an arrival hold is out of date. A later step cannot undo it, because that
-- step finds the target already new. A cleared waypoint reads as a new target with
-- no id for a moment before its tracking goes, so that alone leaves the hold running.
function Rules.HoldStale(stale, event, isNew, identity)
    if stale then return true end
    return isNew and (event ~= "waypoint" or identity ~= nil)
end

---------------------------------------------------------------------------------
-- Geometry and the trip line
---------------------------------------------------------------------------------

function Rules.EdgeSide(dx, dy)
    if abs(dx) >= abs(dy) then return dx > 0 and "right" or "left" end
    return dy > 0 and "top" or "bottom"
end

function Rules.IsBehind(dx, dy)
    return dy < 0 and abs(dx) <= abs(dy) * TAN_30
end

function Rules.TripFill(startYards, yards)
    if not startYards or startYards <= 0 then return 0 end
    local fill = 1 - yards / startYards
    if fill < 0 then return 0 end
    return min(fill, 1)
end

---------------------------------------------------------------------------------
-- The helper's plan and refusals
---------------------------------------------------------------------------------

function Rules.PlanPlace(pinRunning, hasTomTom, canSetOnMap)
    if not pinRunning and hasTomTom then return "tomtom" end
    return canSetOnMap and "game" or "refuse"
end

function Rules.InRange(value)
    return type(value) == "number" and value >= 0 and value <= PERCENT
end

local InRange = Rules.InRange

-- NaN and infinity fail the whole-number test.
function Rules.ValidMap(map)
    return type(map) == "number" and map > 0 and map % 1 == 0
end

local function ValidIcon(icon)
    if type(icon) == "string" then return icon ~= "" end
    return Rules.ValidMap(icon)
end

function Rules.CheckPlace(title, map, x, y, note, icon)
    if type(title) ~= "string" or title == "" then return "args" end
    if not Rules.ValidMap(map) then return "args" end
    if not InRange(x) or not InRange(y) then return "args" end
    if note ~= nil and (type(note) ~= "string" or note == "") then return "args" end
    if icon ~= nil and not ValidIcon(icon) then return "args" end
    return nil
end

function Rules.CheckStops(stops, canSet, isPlain)
    if type(stops) ~= "table" or #stops == 0 then return "args" end
    -- By index, so a hole below the length is a refusal and not a skipped stop.
    for i = 1, #stops do
        local stop = stops[i]
        if type(stop) ~= "table" then return "args" end
        if not isPlain(stop[1], stop[2], stop[3], stop[4], stop[5], stop[6]) then return "args" end
        local reason = Rules.CheckPlace(stop[1], stop[2], stop[3], stop[4], stop[5], stop[6])
        if reason then return reason end
        if not canSet(stop[2]) then return "map" end
    end
    return nil
end

-- A caller's later edit to its table cannot reach a running route.
function Rules.CopyStops(stops)
    local copy = {}
    for i = 1, #stops do
        local stop = stops[i]
        copy[i] = { stop[1], stop[2], stop[3], stop[4], stop[5], stop[6] }
    end
    return copy
end

-- A saved record can come from a hand-edited file or an older shape.
function Rules.ValidPlaced(placed)
    if type(placed) ~= "table" then return false end
    return Rules.CheckPlace(placed.title, placed.map, placed.x, placed.y, placed.note, placed.icon) == nil
end

-- Maps the game has under two ids.
local SAME_MAP = { [2665] = 2521 }

function Rules.SameMap(map)
    return SAME_MAP[map] or map
end

local function Near(position, spot)
    return abs(position * PERCENT - spot) < SAME_WITHIN
end

-- x and y are the game's 0 to 1 position; the spot holds percent.
local function OnSpot(spotMap, spotX, spotY, map, x, y)
    return map ~= nil and spotMap == map and Near(x, spotX) and Near(y, spotY)
end

function Rules.SameSpot(spot, map, x, y)
    return OnSpot(spot.map, spot.x, spot.y, map, x, y)
end

-- The game does not say what it returns for a write on the spot it already holds.
function Rules.WriteTook(wasSet, spot, map, x, y)
    return wasSet == true or Rules.SameSpot(spot, map, x, y)
end

-- tracked is whether the waypoint is the game's target, or nil with nothing tracked:
-- the game's own handler may already have cleared what was reached. last is that
-- answer from the last time something was tracked.
function Rules.RouteStopReached(isWaypoint, tracked, last)
    if isWaypoint then return false end
    if tracked == nil then return last end
    return tracked
end

function Rules.RouteOnStop(route, map, x, y)
    local stop = route.stops[route.at]
    return OnSpot(stop[2], stop[3], stop[4], map, x, y)
end

function Rules.RouteAfterHold(route)
    if route.at >= #route.stops then return "end" end
    route.at = route.at + 1
    return "next"
end

---------------------------------------------------------------------------------
-- /way and objectives
---------------------------------------------------------------------------------

function Rules.ParseWay(msg)
    if type(msg) ~= "string" then return nil end
    local text = msg:match("^%s*(.-)%s*$")
    local map
    local id, rest = text:match("^#(%d+)%s*(.*)$")
    if id then
        map = tonumber(id)
        text = rest
    end
    local xs, ys, label = text:match("^(%d+%.?%d*)[%s,]+(%d+%.?%d*)%s*(.*)$")
    if not xs then return nil end
    local x, y = tonumber(xs), tonumber(ys)
    if not InRange(x) or not InRange(y) then return nil end
    if label == "" then label = nil end
    return x, y, map, label
end

function Rules.ObjectiveLines(list, max, isPlain)
    if type(list) ~= "table" then return nil end
    local lines, count = {}, 0
    for _, objective in ipairs(list) do
        local text = objective.text
        if isPlain(text) and isPlain(objective.finished) and not objective.finished
            and type(text) == "string" and text ~= "" then
            count = count + 1
            lines[count] = text
            if count == max then break end
        end
    end
    if count == 0 then return nil end
    return concat(lines, "\n")
end

-- The chat engine moves entries from the list to the hash on each parse, so a
-- command sits in one table or the other.
function Rules.SlashOwned(command, hash, list, lookup)
    if hash and hash[command] then return true end
    for name in pairs(list) do
        if type(name) == "string" then
            local index = 1
            local tag = lookup["SLASH_" .. name .. index]
            while tag do
                if type(tag) == "string" and tag:upper() == command then return true end
                index = index + 1
                tag = lookup["SLASH_" .. name .. index]
            end
        end
    end
    return false
end
