-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/QoL/WaypointPin/Waypoint.lua                    ║
-- ║  Purpose: Places waypoints and routes for any module,    ║
-- ║           with the Waypoint Pin on, off or never used.   ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local Rules = KE.WaypointRules
local C_Map, C_SuperTrack, C_Timer = C_Map, C_SuperTrack, C_Timer
local CreateFrame = CreateFrame
local Enum = Enum
local GetTime, hooksecurefunc = GetTime, hooksecurefunc
local pcall, type, unpack = pcall, type, unpack

local W = {}
KE.Waypoint = W

local PLACE_FIELDS = 8
local FROM = "KitnEssentials"
local TEXT_NO_WAYPOINTS = Rules.TEXT_NO_MAP
local TEXT_LATER = " (placed when you close the map)"

-- Nothing is created until a route starts or a change waits on the open map.
local CLEAR = {}
local pinRunning = false
local route, routeGeneration = nil, 0
local pending, held, watch
local arrivalHooked, clearedKind, clearedAt
local tomtomUid
local placedDetails

local function MapOpen()
    return WorldMapFrame ~= nil and WorldMapFrame:IsVisible()
end

local function TomTomMethod(name)
    local tomtom = _G.TomTom
    if type(tomtom) ~= "table" or type(tomtom[name]) ~= "function" then return nil end
    return tomtom
end

local function RemoveOwnTomTom()
    local tomtom = TomTomMethod("RemoveWaypoint")
    if tomtom and tomtomUid then pcall(tomtom.RemoveWaypoint, tomtom, tomtomUid) end
    tomtomUid = nil
end

local function SendToTomTom(title, map, x, y, note)
    local tomtom = TomTomMethod("AddWaypoint")
    if not tomtom then return false end
    local ok, uid = pcall(tomtom.AddWaypoint, tomtom, map, x / 100, y / 100, {
        title = note and (title .. " " .. note) or title,
        from = FROM, persistent = false, crazy = true, silent = true,
    })
    if not ok then return false end
    RemoveOwnTomTom()
    tomtomUid = uid
    return true
end

local function ReadPoint()
    local point = C_Map.GetUserWaypoint()
    if not point or not point.position then return nil end
    return point.uiMapID, point.position.x, point.position.y
end

local function SetNow(title, map, x, y, note, icon, source, details)
    local store = KE:GetCharStore(true)
    local oldPlaced, oldDetails = store and store.WaypointPlaced, placedDetails
    local placed = { title = title, note = note, icon = icon, map = map, x = x, y = y, source = source }
    if store then store.WaypointPlaced = placed end
    placedDetails = details
    -- The game can refuse a write its own check allowed; unless its waypoint is
    -- already on this spot, nothing changes then.
    local wasSet = C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x / 100, y / 100))
    if not Rules.WriteTook(wasSet, placed, ReadPoint()) then
        if store then store.WaypointPlaced = oldPlaced end
        placedDetails = oldDetails
        return false
    end
    C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    return true
end

local function ForgetPlaced()
    local store = KE:GetCharStore()
    if store then store.WaypointPlaced = nil end
    placedDetails = nil
end

local function ClearNow()
    ForgetPlaced()
    C_Map.ClearUserWaypoint()
    C_SuperTrack.ClearAllSuperTracked()
end

local function EndRoute()
    route = nil
    if watch then watch:UnregisterAllEvents() end
end

local function DropPending()
    pending = nil
    if held then held:UnregisterAllEvents() end
end

local function Flush()
    local change = pending
    if not change then return end
    DropPending()
    if change == CLEAR then
        ClearNow()
    elseif not SetNow(unpack(change, 1, PLACE_FIELDS)) then
        KE:Print(TEXT_NO_WAYPOINTS)
        EndRoute()
    end
end

local function Hold(change)
    pending = change
    if not held then
        held = CreateFrame("Frame")
        held:SetScript("OnEvent", DropPending)
        WorldMapFrame:HookScript("OnHide", Flush)
    end
    held:RegisterEvent("USER_WAYPOINT_UPDATED")
end

local function SetOrHold(title, map, x, y, note, icon, source, details)
    if MapOpen() then
        Hold({ title, map, x, y, note, icon, source, details })
        return true
    end
    return false, SetNow(title, map, x, y, note, icon, source, details)
end

local function PlaceStop()
    local stop = route.stops[route.at]
    if not C_Map.CanSetUserWaypointOnMap(stop[2]) then
        KE:Print(TEXT_NO_WAYPOINTS)
        EndRoute()
        return false
    end
    local later, set = SetOrHold(stop[1], stop[2], stop[3], stop[4], stop[5], stop[6])
    if not later and not set then
        KE:Print(TEXT_NO_WAYPOINTS)
        EndRoute()
        return false, "map"
    end
    if later then KE:Print(stop[1] .. TEXT_LATER) end
    return true, later
end

local function AfterHold(generation)
    if generation ~= routeGeneration or not route then return end
    if Rules.RouteAfterHold(route) == "end" then
        EndRoute()
    else
        PlaceStop()
    end
end

local function SyncRoute()
    if route and not Rules.RouteOnStop(route, ReadPoint()) then EndRoute() end
end

local function ReadKind()
    local kind = C_SuperTrack.GetHighestPrioritySuperTrackingType()
    if issecretvalue(kind) then return nil end
    return kind
end

-- The game's own arrival handler may run before any listener and clear what was
-- reached; its test runs before that clear, so a hook there reads the target first.
local function OnArrivalTest(_, isWaypoint)
    if isWaypoint or not (route or pinRunning) then return end
    clearedKind, clearedAt = ReadKind(), GetTime()
end

local function HookArrivalTest()
    local frame = _G.SuperTrackedFrame
    if arrivalHooked or type(frame) ~= "table"
        or type(frame.ShouldClearSuperTrackWhenDestinationReached) ~= "function" then
        return
    end
    arrivalHooked = true
    hooksecurefunc(frame, "ShouldClearSuperTrackWhenDestinationReached", OnArrivalTest)
end

-- The target an arrival event belongs to, in either order against the game's handler:
-- what is tracked now, or with nothing tracked, what that handler read this frame.
local function ReachedKind()
    local kind = ReadKind()
    if kind ~= nil then return kind end
    if clearedAt == GetTime() then return clearedKind end
    return nil
end

local function OnRouteEvent(_, event, isWaypoint)
    if not route then return end
    if event == "USER_WAYPOINT_UPDATED" then
        SyncRoute()
    elseif not isWaypoint and ReachedKind() == Enum.SuperTrackingType.UserWaypoint
        and Rules.RouteOnStop(route, ReadPoint()) then
        routeGeneration = routeGeneration + 1
        local generation = routeGeneration
        C_Timer.After(Rules.ARRIVAL_HOLD, function() AfterHold(generation) end)
    end
end

local function CanSet(map)
    return C_Map.CanSetUserWaypointOnMap(map) and true or false
end

local function Refuse(reason)
    if reason == "map" then KE:Print(TEXT_NO_WAYPOINTS) end
    return false, reason
end

local function Plain(...)
    for i = 1, select("#", ...) do
        if issecretvalue((select(i, ...))) then return false end
    end
    return true
end

local function CheckArgs(title, map, x, y, note, icon)
    if not Plain(title, map, x, y, note, icon) then return "args" end
    return Rules.CheckPlace(title, map, x, y, note, icon)
end

---------------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------------

---@return boolean placed
---@return boolean|string|nil laterOrReason true when held for the open map, or the refusal
function W.Place(title, map, x, y, note, icon)
    local reason = CheckArgs(title, map, x, y, note, icon)
    if reason then return Refuse(reason) end

    local canSet = CanSet(map)
    local plan = Rules.PlanPlace(pinRunning, TomTomMethod("AddWaypoint") ~= nil, canSet)
    if plan == "refuse" then return Refuse("map") end

    -- Older state outlives every refusal but one: it ends before the write, whose
    -- own event makes the pin read the route, so a write the game then refuses has
    -- already ended it. A held clear stays: TomTom's arrow does not replace the
    -- game's waypoint it was meant to remove.
    if plan == "tomtom" and SendToTomTom(title, map, x, y, note) then
        EndRoute()
        if pending ~= CLEAR then DropPending() end
        return true, false
    end
    if not canSet then return Refuse("map") end

    EndRoute()
    RemoveOwnTomTom()
    local later, set = SetOrHold(title, map, x, y, note, icon)
    if not later and not set then return Refuse("map") end
    if later then KE:Print(title .. TEXT_LATER) end
    return true, later
end

---@return boolean placed
---@return boolean|string|nil laterOrReason true when held for the open map, or the refusal
function W.PlaceRoute(title, stops)
    if not Plain(title) or type(title) ~= "string" or title == "" then return Refuse("args") end
    -- One stop is a Place, which may send it to TomTom on a map the game refuses.
    if type(stops) == "table" and #stops == 1 and type(stops[1]) == "table" then
        local stop = stops[1]
        return W.Place(stop[1], stop[2], stop[3], stop[4], stop[5], stop[6])
    end
    local reason = Rules.CheckStops(stops, CanSet, Plain)
    if reason then return Refuse(reason) end

    EndRoute()
    RemoveOwnTomTom()
    routeGeneration = routeGeneration + 1
    route = { title = title, stops = Rules.CopyStops(stops), at = 1 }
    if not watch then
        watch = CreateFrame("Frame")
        watch:SetScript("OnEvent", OnRouteEvent)
    end
    watch:RegisterEvent("USER_WAYPOINT_UPDATED")
    watch:RegisterEvent("NAVIGATION_DESTINATION_REACHED")
    HookArrivalTest()
    return PlaceStop()
end

function W.Clear()
    EndRoute()
    routeGeneration = routeGeneration + 1
    RemoveOwnTomTom()
    if MapOpen() then Hold(CLEAR) else ClearNow() end
end

---@return boolean
function W.CanPlace(map)
    if not Plain(map) or not Rules.ValidMap(map) then return false end
    return Rules.PlanPlace(pinRunning, TomTomMethod("AddWaypoint") ~= nil, CanSet(map)) ~= "refuse"
end

---@return string? title
---@return number? at
---@return number? count
---@return string? nextTitle
function W.GetRoute()
    if not route then return nil end
    local nextStop = route.stops[route.at + 1]
    return route.title, route.at, #route.stops, nextStop and nextStop[1]
end

---@return number? map
---@return number? x percent, as Place takes it
---@return number? y percent, as Place takes it
function W.GetHeld()
    if type(pending) ~= "table" or pending == CLEAR then return nil end
    return pending[2], pending[3], pending[4]
end

---------------------------------------------------------------------------------
-- For the pin and its links
---------------------------------------------------------------------------------

function W.SetPinRunning(on)
    pinRunning = on == true
    if pinRunning then HookArrivalTest() end
end

-- The pin and the route's watcher both take the waypoint event, in an order the
-- game does not state, so the pin ends an outdated route before it reads one.
W.SyncRoute = SyncRoute
W.ReachedKind = ReachedKind

-- The saved record only while the game's waypoint is still on that spot.
function W.GetPlaced()
    local store = KE:GetCharStore()
    local placed = store and store.WaypointPlaced
    if not placed then return nil end
    if Rules.ValidPlaced(placed) and Rules.SameSpot(placed, ReadPoint()) then return placed, placedDetails end
    ForgetPlaced()
    return nil
end

function W.IsFollowedCurrent(source)
    if type(pending) == "table" and pending ~= CLEAR then return pending[7] == source end
    if not C_SuperTrack.IsSuperTrackingUserWaypoint() then return false end
    -- Another source's record needs no read of the game's waypoint, which makes a table.
    local store = KE:GetCharStore()
    local saved = store and store.WaypointPlaced
    if type(saved) ~= "table" or saved.source ~= source then return false end
    return W.GetPlaced() ~= nil
end

function W.SetFollowed(source, title, map, x, y, details)
    if CheckArgs(title, map, x, y) or not CanSet(map) then return false end
    EndRoute()
    local later, set = SetOrHold(title, map, x, y, nil, nil, source, details)
    return later or set
end

-- While a change is held for the open map, the waypoint that exists is an older one.
function W.UpdateFollowed(source, title, details)
    if type(pending) == "table" and pending ~= CLEAR then
        if pending[7] == source then
            pending[1], pending[8] = title, details
        end
        return
    end
    local placed = W.GetPlaced()
    if placed and placed.source == source then
        placed.title = title
        placedDetails = details
    end
end

function W.ClearFollowed(source)
    if type(pending) == "table" and pending ~= CLEAR and pending[7] == source then DropPending() end
    if W.IsFollowedCurrent(source) then W.Clear() end
end
