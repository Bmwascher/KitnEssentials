-- Modules/DungeonTools/RunSummary/RunRules.lua: the rules a later edit breaks silently.
-- Layout, event timing and real secret values are in-game checks.
local L = require("dev.spec._ke_loader")

describe("run summary: run state and clocks", function()
    local Rules

    before_each(function()
        Rules = L.loadRunRules()
    end)

    it("decides what a zone change does to the run", function()
        local cases = {
            { open = false, state = "in", same = false, ghost = false, want = "begin" },
            { open = true, state = "in", same = true, ghost = false, want = "resume" },
            { open = true, state = "in", same = false, ghost = false, want = "replace" },
            { open = true, state = "out", same = false, ghost = false, want = "close" },
            { open = true, state = "out", same = false, ghost = true, want = "hold" },
            { open = true, state = "out", same = false, ghost = nil, want = "hold" },
            { open = false, state = "out", same = false, ghost = false, want = "none" },
            { open = true, state = "secret", same = false, ghost = false, want = "none" },
            { open = true, state = "out", same = false, ghost = true, login = true, want = "close" },
            { open = true, state = "out", same = false, ghost = nil, login = true, want = "close" },
            { open = true, state = "in", same = true, ghost = true, login = true, want = "resume" },
            { open = true, state = "secret", same = false, ghost = true, login = true, want = "none" },
        }
        for i, c in ipairs(cases) do
            assert.equals(c.want, Rules.ZoneDecision(c.open, c.state, c.same, c.ghost, c.login), "case " .. i)
        end
    end)

    it("gives two runs in one second different ids", function()
        assert.equals(500, Rules.NextRunId(nil, 500))
        assert.equals(500, Rules.NextRunId(499, 500))
        assert.equals(501, Rules.NextRunId(500, 500))
        assert.equals(502, Rules.NextRunId(501, 500))
    end)

    it("takes a place by name and a nonzero map", function()
        assert.is_true(Rules.SamePlace(36, "Deadmines", 36, "Deadmines"))
        assert.is_true(Rules.SamePlace(0, "Deadmines", 36, "Deadmines"))
        assert.is_false(Rules.SamePlace(36, "Deadmines", 43, "Deadmines"))
        assert.is_false(Rules.SamePlace(36, "Deadmines", 36, "Wailing Caverns"))
    end)

    it("keeps a visit only with combat, gains or a death", function()
        assert.is_false(Rules.IsWorthKeeping({ deaths = {}, rep = {} }))
        local cases = {
            { clockAt = 5 }, { xp = 1 }, { coins = 1 }, { deaths = { you = 1 } }, { rep = { A = 1 } },
        }
        for i, c in ipairs(cases) do
            assert.is_true(Rules.IsWorthKeeping(c), "case " .. i)
        end
    end)

    it("takes a reload gap off both clocks", function()
        local open = { entered = 1000, clockAt = 1100 }
        Rules.OpenGap(open, 1200, false)
        assert.equals(200, Rules.InsideTime(open, 1300))
        assert.equals(100, Rules.ClearTime(open, 1300))
        Rules.CloseGap(open, 1300)
        assert.equals(300, Rules.InsideTime(open, 1400))
        assert.equals(200, Rules.ClearTime(open, 1400))
    end)

    it("takes a ghost's time outside off inside time only", function()
        local open = { entered = 1000, clockAt = 1100 }
        Rules.OpenGap(open, 1200, true)
        assert.equals(200, Rules.InsideTime(open, 1300))
        assert.equals(200, Rules.ClearTime(open, 1300))
        Rules.CloseGap(open, 1300)
        assert.equals(300, Rules.InsideTime(open, 1400))
        assert.equals(300, Rules.ClearTime(open, 1400))
    end)

    it("ends a ghost gap when a logout starts a plain one", function()
        local open = { entered = 1000, clockAt = 1100 }
        Rules.OpenGap(open, 1200, true)
        Rules.OpenGap(open, 1250, false)
        Rules.CloseGap(open, 1300)
        assert.equals(100, open.skipped)
        assert.equals(50, open.clockSkipped)
    end)

    it("never reads negative, and has no clear time before combat", function()
        assert.equals(0, Rules.InsideTime({ entered = 500 }, 100))
        assert.is_nil(Rules.ClearTime({ entered = 500 }, 600))
    end)

    it("counts every plain gap apart, whether or not the clock has started", function()
        local open = { entered = 1000 }
        Rules.OpenGap(open, 1010, false)
        Rules.CloseGap(open, 1020)
        assert.equals(10, open.plainSkipped)
        assert.is_nil(open.clockSkipped)
        Rules.OpenGap(open, 1030, true)
        Rules.CloseGap(open, 1040)
        assert.equals(20, open.skipped)
        assert.equals(10, open.plainSkipped)
    end)
end)

describe("run summary: XP, coins and eviction", function()
    local Rules

    before_each(function()
        Rules = L.loadRunRules()
    end)

    it("adds XP deltas and wraps a level", function()
        local open = {}
        Rules.AddXP(open, 100, 1000, true)
        assert.is_nil(open.xp)
        Rules.AddXP(open, 150, 1000)
        assert.equals(50, open.xp)
        Rules.AddXP(open, 20, 1200)
        assert.equals(920, open.xp)
        assert.equals(20, open.lastXP)
        assert.equals(1200, open.lastMax)
    end)

    it("parses coins from the game's formats", function()
        local cases = {
            { "You loot 14 Gold, 20 Silver, 5 Copper", 142005 },
            { "You loot 20 Silver", 2000 },
            { "You loot 7 Copper", 7 },
            { "Your share of the loot is 1 Gold.", 10000 },
            { "You receive nothing", 0 },
        }
        for _, c in ipairs(cases) do
            assert.equals(c[2], Rules.ParseCoins(c[1], "%d Gold", "%d Silver", "%d Copper"), c[1])
        end
    end)

    it("reads a reputation gain and refuses other lines", function()
        local faction, amount = Rules.ParseRep("Reputation with Argent Dawn increased by 250.", "Reputation with %s increased by %d.")
        assert.equals("Argent Dawn", faction)
        assert.equals(250, amount)
        assert.is_nil(Rules.ParseRep("You feel rested.", "Reputation with %s increased by %d."))
        assert.is_nil(Rules.ParseRep(nil, "Reputation with %s increased by %d."))
    end)

    it("drops only the oldest run past the cap", function()
        local runs = {}
        for i = 1, 81 do runs[i] = { entered = i } end
        Rules.TrimRuns(runs, 80)
        assert.equals(80, #runs)
        assert.equals(1, runs[1].entered)
        assert.equals(80, runs[80].entered)
    end)

    it("drops the oldest kill past the cap and keeps count, first seen and best", function()
        local record = { best = 40 }
        for i = 1, 11 do Rules.PushKill(record, i, i == 11 and 50 or nil, i * 100, 10) end
        assert.equals(11, record.n)
        assert.equals(1, record.first)
        assert.equals(40, record.best)
        assert.equals(10, #record.at)
        assert.equals(2, record.at[1])
        assert.equals(false, record.took[1])
        assert.equals(50, record.took[10])
        assert.equals(1100, record.run[10])
    end)

    it("finds a kill's run, and nothing once it is evicted", function()
        local runs = { { id = 300 }, { id = 200 } }
        assert.equals(runs[2], Rules.FindRun(runs, 200))
        assert.is_nil(Rules.FindRun(runs, 100))
    end)
end)
