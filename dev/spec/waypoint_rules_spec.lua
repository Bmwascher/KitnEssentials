-- Modules/QoL/WaypointPin/WaypointRules.lua -- the rules a later edit breaks
-- silently: the travel-time states and rounding, arrival, the close edge,
-- which kinds the pin follows, the helper's refusals, route advance and end,
-- the /way parser and slash ownership. Constants get no case. Layout, event
-- timing and secret values are smoke.
local L = require("dev.spec._ke_loader")

describe("waypoint rules", function()
    local Rules

    before_each(function()
        Rules = L.loadWaypointRules().WaypointRules
    end)

    local function Feed(state, yards)
        local kind, seconds
        for _, y in ipairs(yards) do kind, seconds = Rules.TravelSample(state, y, 1) end
        return kind, seconds
    end

    it("shows no time before two good samples, then smooths at one half", function()
        local state = Rules.NewTravel()
        assert.equals("none", (Rules.TravelSample(state, 1000, 1)))
        assert.equals("none", (Rules.TravelSample(state, 993, 1)))
        local kind, seconds = Rules.TravelSample(state, 976, 1)
        assert.equals("closing", kind)
        assert.equals(976 / 12, seconds)
    end)

    it("keeps the rate before the sample a stop cut short, and needs two good samples again", function()
        local state = Rules.NewTravel()
        local kind, seconds = Feed(state, { 1000, 990, 980, 976, 976 })
        assert.equals("stopped", kind)
        assert.equals(976 / 10, seconds)
        kind, seconds = Feed(state, { 976 })
        assert.equals("stopped", kind)
        assert.equals(976 / 10, seconds)
        assert.equals("none", (Feed(state, { 966 })))
        assert.equals("closing", (Feed(state, { 956 })))
    end)

    it("uses 7 yards a second with no good rate, gives no time moving away, and a new state forgets", function()
        local kind, seconds = Feed(Rules.NewTravel(), { 700, 700 })
        assert.equals("stopped", kind)
        assert.equals(100, seconds)
        for _, row in ipairs({
            { 1000, 1010, "away" }, { 1000, 1000.4, "stopped" }, { 1000, 999.3, "away" }, { 1000, 939, "away" },
        }) do
            assert.equals(row[3], (Feed(Rules.NewTravel(), { row[1], row[2] })), row[2])
        end
        assert.equals("none", (Rules.TravelSample(Rules.NewTravel(), 500, 0)))
    end)

    it("formats by the tier the rounded value falls in", function()
        for _, row in ipairs({
            { 1, "~5 s" }, { 4, "~5 s" }, { 12, "~10 s" }, { 13, "~15 s" }, { 58, "~1:00" }, { 60, "~1:00" },
            { 64, "~1:00" }, { 66, "~1:10" }, { 597, "~10 min" }, { 600, "~10 min" }, { 630, "~11 min" },
        }) do
            assert.equals(row[2], Rules.FormatTravel(row[1]), row[1])
        end
    end)

    it("arrives once, at the distance only after the player was beyond it, otherwise at 5", function()
        for _, row in ipairs({
            { near = 5, steps = { { 3, false }, { 8, false }, { 5, true }, { 4, false } } },
            { near = 20, steps = { { 10, false }, { 6, false }, { 5, true } } },
            { near = 20, steps = { { 25, false }, { 20, true } } },
        }) do
            local state = Rules.NewArrival()
            for _, step in ipairs(row.steps) do
                assert.equals(step[2], Rules.ArrivalStep(state, step[1], row.near), step[1])
            end
        end
    end)

    it("latches a quest at 40 and 55, another kind at the distance, and never with a ground line", function()
        for _, row in ipairs({
            { false, 41, true, false, false }, { false, 40, true, false, true }, { true, 55, true, false, true },
            { true, 56, true, false, false }, { false, 5, false, false, true }, { true, 7, false, false, true },
            { true, 8, false, false, false }, { true, 1, false, true, false },
        }) do
            assert.equals(row[5], Rules.ReachedStep(row[1], row[2], 5, row[3], row[4]))
        end
    end)

    it("turns close on under 200 and off above 220, and holds between", function()
        for _, row in ipairs({
            { false, 199, true }, { false, 200, false }, { false, 210, false }, { true, 210, true },
            { true, 220, true }, { true, 221, false },
        }) do
            assert.equals(row[3], Rules.CloseStep(row[1], row[2]), row[2])
        end
    end)

    it("places objectives by mode, closeness and the quest latch", function()
        for _, row in ipairs({
            { "off", true, true, nil }, { "near", false, false, nil }, { "near", true, false, "box" },
            { "near", false, true, "bar" }, { "near", true, true, "bar" }, { "always", false, false, "box" },
            { "always", false, true, "bar" },
        }) do
            assert.equals(row[4], Rules.ObjectivePlace(row[1], row[2], row[3]))
        end
    end)

    it("follows each kind by its tick, a followed waypoint by its source tick, and stands down inside", function()
        local db = { FollowQuests = true, FollowMapPins = false, FollowCorpse = true, FollowOther = false,
            FollowRestedXP = true, FollowTomTom = false, ShowInInstances = true }
        for _, row in ipairs({
            { "quest", nil, true }, { "user", nil, false }, { "corpse", nil, true }, { "other", nil, false },
            { "user", "guide", true }, { "user", "tomtom", false }, { nil, nil, false },
        }) do
            assert.equals(row[3], Rules.ShouldRide({ category = row[1], source = row[2], db = db }))
        end
        assert.is_true(Rules.ShouldRide({ category = "quest", db = db, inside = true, supported = true }))
        assert.is_false(Rules.ShouldRide({ category = "quest", db = db, inside = true, supported = false }))
        db.ShowInInstances = false
        assert.is_false(Rules.ShouldRide({ category = "quest", db = db, inside = true, supported = true }))
    end)

    it("sends to TomTom only with the pin off, and refuses a map that takes no waypoint", function()
        for _, row in ipairs({
            { false, true, false, "tomtom" }, { false, false, true, "game" }, { true, true, true, "game" },
            { true, true, false, "refuse" }, { false, false, false, "refuse" },
        }) do
            assert.equals(row[4], Rules.PlanPlace(row[1], row[2], row[3]))
        end
    end)

    it("refuses bad arguments, and checks every stop of a route", function()
        for _, row in ipairs({
            { "A", 1, 50, 50, nil }, { "", 1, 50, 50, "args" }, { nil, 1, 50, 50, "args" }, { "A", "x", 50, 50, "args" },
            { "A", 0, 50, 50, "args" }, { "A", 1, 101, 50, "args" }, { "A", 1, 50, -1, "args" },
            { "A", 1, 0 / 0, 50, "args" }, { "A", 1, 50, 1 / 0, "args" },
            { "A", 0 / 0, 50, 50, "args" }, { "A", 1 / 0, 50, 50, "args" }, { "A", 1.5, 50, 50, "args" },
        }) do
            assert.equals(row[5], Rules.CheckPlace(row[1], row[2], row[3], row[4]))
        end
        for _, row in ipairs({
            { "note", "icon.tga", nil }, { "note", 134400, nil }, { {}, nil, "args" }, { "", nil, "args" },
            { 5, nil, "args" }, { nil, {}, "args" }, { nil, "", "args" }, { nil, 0 / 0, "args" }, { nil, -1, "args" },
        }) do
            assert.equals(row[3], Rules.CheckPlace("A", 1, 50, 50, row[1], row[2]))
        end
        local good, bad = { "A", 1, 5, 5 }, { "B", 2, 5, 5 }
        local function CanSet(map) return map == 1 end
        local function IsPlain(...)
            for i = 1, select("#", ...) do
                if select(i, ...) == "secret" then return false end
            end
            return true
        end
        assert.is_nil(Rules.CheckStops({ good, good }, CanSet, IsPlain))
        assert.equals("map", Rules.CheckStops({ good, bad }, CanSet, IsPlain))
        assert.equals("args", Rules.CheckStops({ good, { "B", 1, 500, 5 } }, CanSet, IsPlain))
        assert.equals("args", Rules.CheckStops({ good, { "secret", 1, 5, 5 } }, CanSet, IsPlain))
        assert.equals("args", Rules.CheckStops({ good, { "B", 1, 5, 5, {} } }, CanSet, IsPlain))
        assert.equals("args", Rules.CheckStops({}, CanSet, IsPlain))
        assert.equals("args", Rules.CheckStops("x", CanSet, IsPlain))
        assert.equals("args", Rules.CheckStops({ good, nil, good }, CanSet, IsPlain))
    end)

    it("copies a route's stops, and fails a saved record the place check refuses", function()
        local stops = { { "A", 1, 5, 5, "note", 7 } }
        local copy = Rules.CopyStops(stops)
        stops[1][3] = "changed"
        assert.same({ { "A", 1, 5, 5, "note", 7 } }, copy)
        assert.is_true(Rules.ValidPlaced({ title = "A", map = 1, x = 5, y = 5 }))
        for _, bad in ipairs({
            5, "x", { title = 5, map = 1, x = 5, y = 5 }, { title = "A", map = 1, x = "5", y = 5 },
            { title = "A", map = 1, x = 5 },
        }) do
            assert.is_false(Rules.ValidPlaced(bad))
        end
    end)

    it("matches a spot within 0.05, advances a route and ends it at the last stop", function()
        local spot = { map = 1, x = 45, y = 60 }
        assert.is_true(Rules.SameSpot(spot, 1, 0.4504, 0.6004))
        assert.is_false(Rules.SameSpot(spot, 1, 0.4506, 0.60))
        assert.is_false(Rules.SameSpot(spot, 2, 0.45, 0.60))
        assert.is_false(Rules.SameSpot(spot, nil))
        local route = { title = "R", at = 1, stops = { { "A", 1, 45, 60 }, { "B", 1, 10, 10 } } }
        assert.is_true(Rules.RouteOnStop(route, 1, 0.45, 0.60))
        assert.is_false(Rules.RouteOnStop(route, 1, 0.10, 0.10))
        assert.equals("next", Rules.RouteAfterHold(route))
        assert.equals(2, route.at)
        assert.is_true(Rules.RouteOnStop(route, 1, 0.10, 0.10))
        assert.equals("end", Rules.RouteAfterHold(route))
    end)

    it("counts an arrival for a route only when its waypoint was the target, whatever cleared first", function()
        for _, row in ipairs({
            { true, true, true, false }, { false, true, false, true }, { false, false, true, false },
            { false, nil, true, true }, { false, nil, false, false },
        }) do
            assert.equals(row[4], Rules.RouteStopReached(row[1], row[2], row[3]))
        end
    end)

    it("parses /way forms and refuses anything else", function()
        for _, row in ipairs({
            { "45.2 60.1", 45.2, 60.1, nil, nil },
            { "45.2, 60.1 Mage Trainer", 45.2, 60.1, nil, "Mage Trainer" },
            { "#1429 45.2 60.1 Mage Trainer", 45.2, 60.1, 1429, "Mage Trainer" },
            { "#1429 45.2,60.1", 45.2, 60.1, 1429, nil },
            { "  45 60  ", 45, 60, nil, nil },
        }) do
            local x, y, map, label = Rules.ParseWay(row[1])
            assert.same({ row[2], row[3], row[4], row[5] }, { x, y, map, label }, row[1])
        end
        for _, msg in ipairs({ "", "45", "abc 1 2", "101 5", "5 101", "#x 1 2", "#1429" }) do
            assert.is_nil(Rules.ParseWay(msg), msg)
        end
    end)

    it("counts a target as new by one rule, across every event order", function()
        local NO = Rules.NO_ID
        -- Each step: event, tracked category, identity, then the key and whether it is new.
        for name, order in pairs({
            ["the first target"] = {
                { "refresh", "quest", "q1", "q1", true },
            },
            ["an unchanged target through a tracking event, a lost frame and a loading screen"] = {
                { "refresh", "quest", "q1", "q1", true }, { "tracking", "quest", "q1", "q1", false },
                { "refresh", "quest", "q1", "q1", false }, { "refresh", "quest", "q1", "q1", false },
            },
            ["a different id"] = {
                { "refresh", "quest", "q1", "q1", true }, { "tracking", "quest", "q2", "q2", true },
            },
            ["the same id after tracking emptied, also cleared and retracked during a hold"] = {
                { "refresh", "other", "c1", "c1", true }, { "tracking", nil, nil, nil, false },
                { "tracking", "other", "c1", "c1", true },
            },
            ["tracking emptied first by the arrival handler: no reset, so the hold keeps its record"] = {
                { "refresh", "user", "u1", "u1", true }, { "tracking", nil, nil, nil, false },
                { "waypoint", nil, nil, nil, false }, { "refresh", nil, nil, nil, false },
            },
            ["a hold on a target that stays tracked ends with the target unchanged"] = {
                { "refresh", "corpse", "corpse", "corpse", true }, { "refresh", "corpse", "corpse", "corpse", false },
            },
            ["an untracked pin placed under a tracked quest"] = {
                { "refresh", "quest", "q1", "q1", true }, { "waypoint", "quest", "q1", "q1", false },
                { "refresh", "quest", "q1", "q1", false },
            },
            ["that pin tracked, then the quest tracked again"] = {
                { "refresh", "quest", "q1", "q1", true }, { "waypoint", "quest", "q1", "q1", false },
                { "tracking", "user", "u1", "u1", true }, { "tracking", "quest", "q1", "q1", true },
            },
            ["a tracked pin placed again on the same spot"] = {
                { "refresh", "user", "u1", "u1", true }, { "waypoint", "user", "u1", "u1", true },
                { "refresh", "user", "u1", "u1", false },
            },
            ["a tracked pin moved, then the game turning tracking off"] = {
                { "refresh", "user", "u1", "u1", true }, { "waypoint", "user", "u2", "u2", true },
                { "tracking", "quest", "q1", "q1", true },
            },
            ["a new pin placed while tracking stays on, then the tracking event for it"] = {
                { "refresh", "user", "u1", "u1", true }, { "waypoint", "user", "u2", "u2", true },
                { "tracking", "user", "u2", "u2", false },
            },
            ["a waypoint cleared before its tracking, then the same spot placed again"] = {
                { "refresh", "user", "u1", "u1", true }, { "waypoint", "user", nil, NO, true },
                { "tracking", nil, nil, nil, false }, { "waypoint", nil, nil, nil, false },
                { "tracking", "user", "u1", "u1", true },
            },
            ["a target with no id on each tracking change, and only then"] = {
                { "tracking", "other", nil, NO, true }, { "tracking", "other", nil, NO, true },
                { "refresh", "other", nil, NO, false }, { "waypoint", "other", nil, NO, false },
            },
            ["a change between a target with an id and one without"] = {
                { "tracking", "other", nil, NO, true }, { "refresh", "other", "o1", "o1", true },
                { "refresh", "other", nil, NO, true },
            },
        }) do
            local key, isNew
            for index, step in ipairs(order) do
                key, isNew = Rules.TargetStep(key, step[1], step[2], step[3])
                assert.equals(step[4], key, name .. " " .. index)
                assert.equals(step[5], isNew, name .. " " .. index)
            end
        end
    end)

    it("ends a hold on a new target whichever event brings it, and never on a cleared waypoint alone", function()
        -- Each step: event, tracked category, identity, then whether the hold is stale.
        for name, order in pairs({
            ["the arrival clear, waypoint first"] = {
                start = "u1",
                { "waypoint", "user", nil, false }, { "tracking", nil, nil, false }, { "refresh", nil, nil, false },
            },
            ["the arrival clear, tracking first"] = {
                start = "u1",
                { "tracking", nil, nil, false }, { "waypoint", nil, nil, false },
            },
            ["a new pin: the waypoint event brings it, and the tracking event cannot undo that"] = {
                start = "u1",
                { "waypoint", "user", "u2", true }, { "tracking", "user", "u2", true },
            },
            ["a new pin after the clear: only the tracking event brings it"] = {
                start = "u1",
                { "tracking", nil, nil, false }, { "waypoint", nil, nil, false }, { "tracking", "user", "u2", true },
            },
            ["the same id cleared and retracked"] = {
                start = "c1",
                { "tracking", nil, nil, false }, { "tracking", "other", "c1", true },
            },
            ["a lost frame reads the new target before the tracking event does"] = {
                start = "u1",
                { "refresh", "user", "u2", true }, { "tracking", "user", "u2", true },
            },
            ["a target that stays tracked, with an untracked pin placed beneath it"] = {
                start = "corpse",
                { "refresh", "corpse", "corpse", false }, { "tracking", "corpse", "corpse", false },
                { "waypoint", "corpse", "corpse", false },
            },
            ["a target with no id, on a tracking change"] = {
                start = Rules.NO_ID,
                { "refresh", "other", nil, false }, { "tracking", "other", nil, true },
            },
        }) do
            local key, stale = order.start, false
            for index, step in ipairs(order) do
                local isNew
                key, isNew = Rules.TargetStep(key, step[1], step[2], step[3])
                stale = Rules.HoldStale(stale, step[1], isNew, step[3])
                assert.equals(step[4], stale, name .. " " .. index)
            end
        end
    end)

    it("fills the trip line, names the side and finds behind", function()
        for _, row in ipairs({ { 1000, 500, 0.5 }, { 1000, 1200, 0 }, { 1000, 0, 1 }, { nil, 500, 0 }, { 0, 0, 0 } }) do
            assert.equals(row[3], Rules.TripFill(row[1], row[2]))
        end
        for _, row in ipairs({ { 5, 1, "right" }, { -5, 1, "left" }, { 1, 5, "top" }, { 1, -5, "bottom" } }) do
            assert.equals(row[3], Rules.EdgeSide(row[1], row[2]))
        end
        for _, row in ipairs({ { 0, -10, true }, { 5, -10, true }, { 6, -10, false }, { 0, 10, false } }) do
            assert.equals(row[3], Rules.IsBehind(row[1], row[2]))
        end
    end)

    it("drops finished, non-string and non-plain objective lines and holds the cap", function()
        local list = { { text = "a" }, { text = "b", finished = true }, { text = 5 }, { text = "" }, { text = "c" },
            { text = "secret" }, { text = "d" }, { text = "e" } }
        local function IsPlain(text) return text ~= "secret" end
        assert.equals("a\nc\nd", Rules.ObjectiveLines(list, 3, IsPlain))
        assert.is_nil(Rules.ObjectiveLines({ { text = "x", finished = true } }, 3, IsPlain))
        assert.is_nil(Rules.ObjectiveLines(nil, 3, IsPlain))
    end)

    it("finds a slash command in the hash or under any alias in the list", function()
        local fn = function() end
        assert.is_true(Rules.SlashOwned("/WAY", { ["/WAY"] = fn }, {}, {}))
        assert.is_true(Rules.SlashOwned("/WAY", {}, { TOM = fn },
            { SLASH_TOM1 = "/tway", SLASH_TOM2 = "/way" }))
        assert.is_false(Rules.SlashOwned("/WAY", {}, { TOM = fn }, { SLASH_TOM1 = "/tway" }))
        assert.is_false(Rules.SlashOwned("/WAY", nil, {}, {}))
    end)
end)
