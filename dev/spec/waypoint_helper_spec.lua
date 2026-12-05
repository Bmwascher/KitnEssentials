-- Modules/QoL/WaypointPin/Waypoint.lua -- guards no in-game step can stage: a write
-- the game refuses after its own check passed, a bad saved record, a route another
-- addon's write outdated. The rest of the helper is thin calls to the game, and smoke.
local L = require("dev.spec._ke_loader")

describe("waypoint helper's guards", function()
    local W, store, printed, tracked, mapOpen, onHide, wasSet, point
    local OLD = { title = "Old", map = 1, x = 10, y = 10 }
    local REFUSED = "That map does not take waypoints."

    before_each(function()
        store, printed, tracked = { WaypointPlaced = OLD }, {}, 0
        mapOpen, onHide, wasSet, point = false, nil, false, nil
        _G.UiMapPoint = { CreateFromCoordinates = function() return {} end }
        _G.C_Map = {
            CanSetUserWaypointOnMap = function() return true end,
            SetUserWaypoint = function() return wasSet end,
            GetUserWaypoint = function() return point end,
        }
        _G.C_SuperTrack = { SetSuperTrackedUserWaypoint = function() tracked = tracked + 1 end }
        _G.SuperTrackedFrame = { ShouldClearSuperTrackWhenDestinationReached = function() end }
        _G.hooksecurefunc = function(owner, name, fn)
            local original = owner[name]
            owner[name] = function(...)
                local result = original(...)
                fn(...)
                return result
            end
        end
        _G.WorldMapFrame = {
            IsVisible = function() return mapOpen end,
            HookScript = function(_, _, fn) onHide = fn end,
        }
        W = L.loadWaypointHelper({
            GetCharStore = function() return store end,
            Print = function(_, text) printed[#printed + 1] = text end,
        }).Waypoint
    end)

    it("reports a Place as refused, with the old record kept and no tracking", function()
        local placed, reason = W.Place("Spot", 12, 50, 50)
        assert.is_false(placed)
        assert.equals("map", reason)
        assert.equals(OLD, store.WaypointPlaced)
        assert.equals(0, tracked)
        assert.same({ REFUSED }, printed)
    end)

    it("ends a route whose stop is refused", function()
        local placed, reason = W.PlaceRoute("Route", { { "One", 12, 50, 50 }, { "Two", 12, 60, 60 } })
        assert.is_false(placed)
        assert.equals("map", reason)
        assert.is_nil(W.GetRoute())
        assert.equals(0, tracked)
    end)

    it("keeps the old record when a held change is refused at the map's close", function()
        mapOpen = true
        local _, later = W.Place("Spot", 12, 50, 50)
        assert.is_true(later)
        mapOpen = false
        onHide()
        assert.equals(OLD, store.WaypointPlaced)
        assert.equals(0, tracked)
        assert.equals(REFUSED, printed[#printed])
        assert.is_nil(W.GetHeld())
    end)

    it("reports a followed target as refused", function()
        assert.is_false(W.SetFollowed("guide", "Spot", 12, 50, 50))
        assert.equals(OLD, store.WaypointPlaced)
    end)

    it("counts a refused write as placed when the waypoint is already on that spot", function()
        point = { uiMapID = 12, position = { x = 0.5, y = 0.5 } }
        local placed, later = W.Place("Spot", 12, 50, 50)
        assert.is_true(placed)
        assert.is_false(later)
        assert.equals("Spot", store.WaypointPlaced.title)
        assert.equals(1, tracked)
        assert.same({}, printed)
    end)

    it("ends a route the waypoint has left, and keeps one still on its stop", function()
        wasSet = true
        W.PlaceRoute("Route", { { "One", 12, 50, 50 }, { "Two", 12, 60, 60 } })
        point = { uiMapID = 12, position = { x = 0.5, y = 0.5 } }
        W.SyncRoute()
        assert.equals("Route", (W.GetRoute()))
        point = { uiMapID = 12, position = { x = 0.1, y = 0.1 } }
        W.SyncRoute()
        assert.is_nil(W.GetRoute())
    end)

    it("advances a route on its own stop's arrival in either order, and not on another target's", function()
        wasSet = true
        _G.Enum.SuperTrackingType = { UserWaypoint = 1, Vignette = 2 }
        local kind = 1
        _G.C_SuperTrack.GetHighestPrioritySuperTrackingType = function() return kind end
        W.PlaceRoute("Route", { { "One", 12, 50, 50 }, { "Two", 12, 60, 60 }, { "Three", 12, 70, 70 } })
        local watch = _G.frames[1]
        point = { uiMapID = 12, position = { x = 0.5, y = 0.5 } }
        local function Reach(gameFirst)
            if gameFirst then
                _G.SuperTrackedFrame:ShouldClearSuperTrackWhenDestinationReached(false)
                kind = nil
            end
            watch:Fire("NAVIGATION_DESTINATION_REACHED", false)
        end

        kind = 2
        Reach(true)
        assert.equals(1, select(2, W.GetRoute()))
        kind = 2
        Reach(false)
        assert.equals(1, select(2, W.GetRoute()))

        kind = 1
        Reach(true)
        assert.equals(2, select(2, W.GetRoute()))
        assert.equals(1, W.ReachedKind())

        kind = 1
        point = { uiMapID = 12, position = { x = 0.6, y = 0.6 } }
        Reach(false)
        assert.equals(3, select(2, W.GetRoute()))
    end)

    it("forgets a saved record with a bad field instead of raising an error", function()
        store.WaypointPlaced = { title = "Bad", map = 12, x = "far", y = 50 }
        point = { uiMapID = 12, position = { x = 0.5, y = 0.5 } }
        assert.is_nil(W.GetPlaced())
        assert.is_nil(store.WaypointPlaced)
    end)

    it("answers for another source's record without reading the game's waypoint", function()
        _G.C_SuperTrack.IsSuperTrackingUserWaypoint = function() return true end
        _G.C_Map.GetUserWaypoint = function() error("read the waypoint") end
        assert.is_false(W.IsFollowedCurrent("guide"))
    end)

    it("records and tracks a write the game takes", function()
        wasSet = true
        local placed, later = W.Place("Spot", 12, 50, 50)
        assert.is_true(placed)
        assert.is_false(later)
        assert.equals("Spot", store.WaypointPlaced.title)
        assert.equals(1, tracked)
    end)
end)
