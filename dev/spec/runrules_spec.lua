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

describe("run summary: best, records and items", function()
    local Rules

    before_each(function()
        Rules = L.loadRunRules()
    end)

    it("applies the best rule", function()
        local best = { bosses = 5, clear = 1000 }
        local cases = {
            { name = "no best yet", run = { bosses = 1, clear = 2000 }, best = nil, want = true },
            { name = "more bosses, slower", run = { bosses = 6, clear = 2000 }, best = best, want = true },
            { name = "fewer bosses, faster", run = { bosses = 4, clear = 500 }, best = best, want = false },
            { name = "same bosses, faster", run = { bosses = 5, clear = 999 }, best = best, want = true },
            { name = "same bosses, slower", run = { bosses = 5, clear = 1001 }, best = best, want = false },
            { name = "same bosses, equal", run = { bosses = 5, clear = 1000 }, best = best, want = false },
            { name = "no boss kill", run = { bosses = 0 }, best = nil, want = false },
        }
        for _, c in ipairs(cases) do
            assert.equals(c.want, Rules.IsBetter(c.run, c.best), c.name)
        end
    end)

    it("detects a first kill and a record", function()
        local cases = {
            { name = "first kill", count = 0, best = nil, took = 50, want = "first" },
            { name = "first kill with no length", count = 0, best = nil, took = nil, want = "first" },
            { name = "faster", count = 3, best = 60, took = 50, want = "record" },
            { name = "slower", count = 3, best = 60, took = 70, want = nil },
            { name = "no length", count = 3, best = 60, took = nil, want = nil },
            { name = "no earlier length", count = 3, best = nil, took = 50, want = nil },
        }
        for _, c in ipairs(cases) do
            assert.equals(c.want, Rules.KillResult(c.count, c.best, c.took), c.name)
        end
    end)

    it("merges two ids with one name in one map", function()
        local kills = {
            [1] = { name = "Cookie", map = 36, n = 2, best = 50, first = 100, at = { 100, 300 }, took = { 50, false }, run = { 9, 9 } },
            [2] = { name = "Cookie", map = 36, n = 1, best = 40, first = 200, at = { 200 }, took = { 40 }, run = { 8 } },
            [3] = { name = "Sneed", map = 36, n = 1, first = 400, at = { 400 }, took = { false }, run = { 7 } },
            [4] = { name = "Cookie", map = 99, n = 5, best = 1, first = 1, at = { 1 }, took = { 1 }, run = { 1 } },
        }
        local rows = Rules.MergeKills(kills, 36, 10)
        assert.equals(2, #rows)
        assert.equals("Cookie", rows[1].name)
        assert.equals(3, rows[1].n)
        assert.equals(40, rows[1].best)
        assert.equals(300, rows[1].kills[1].at)
        assert.equals(100, rows[1].kills[3].at)
        local count, best = Rules.KillTotals(kills, 36, "Cookie")
        assert.equals(3, count)
        assert.equals(40, best)
    end)

    it("picks the best item", function()
        local cases = {
            { name = "a won common", cur = nil, new = 1, won = true, want = true },
            { name = "a looted uncommon", cur = nil, new = 2, won = false, want = false },
            { name = "a looted rare", cur = nil, new = 3, won = false, want = true },
            { name = "higher replaces", cur = 2, new = 3, won = true, want = true },
            { name = "a tie keeps the first", cur = 3, new = 3, won = true, want = false },
            { name = "lower keeps", cur = 4, new = 3, won = true, want = false },
        }
        for _, c in ipairs(cases) do
            assert.equals(c.want, Rules.BetterItem(c.cur, c.new, c.won), c.name)
        end
    end)
end)

describe("run summary: pace, par and the boss list", function()
    local Rules

    before_each(function()
        Rules = L.loadRunRules()
    end)

    it("round-trips splits with and without pace", function()
        local text = Rules.AppendSplit(nil, 2747, 1872, -130, 62)
        text = Rules.AppendSplit(text, 12, 2000, nil, nil)
        local list = Rules.DecodeSplits(text)
        assert.equals(2, #list)
        assert.equals(2747, list[1].enc)
        assert.equals(1872, list[1].at)
        assert.equals(-130, list[1].pace)
        assert.equals(62, list[1].took)
        assert.is_nil(list[2].pace)
        assert.is_nil(list[2].took)
    end)

    it("measures pace against the same boss", function()
        local par = { { enc = 1, name = "A", at = 100 }, { enc = 2, name = "B", at = 200 } }
        assert.equals(-10, Rules.PaceAt(par, 1, "A", 90))
        assert.equals(15, Rules.PaceAt(par, 77, "B", 215), "a second id with the same name")
        assert.is_nil(Rules.PaceAt(par, 3, "C", 300), "a boss the par lacks")
        assert.is_nil(Rules.PaceAt(nil, 1, "A", 90), "no par")
    end)

    it("chooses a par in order, and a teammate only before the first kill", function()
        local race, best, mate = { id = "race" }, { id = "best" }, { id = "mate" }
        assert.equals(race, Rules.ChoosePar(race, best, mate, 3))
        assert.equals(best, Rules.ChoosePar(nil, best, mate, 3))
        assert.equals(mate, Rules.ChoosePar(nil, nil, mate, 0))
        assert.is_nil(Rules.ChoosePar(nil, nil, mate, 1))
    end)

    it("builds the list from par order and learned bosses, hiding nameless rows until they die", function()
        local par = { { enc = 1, name = "A", at = 100 }, { enc = 2, at = 200 }, { enc = 3, name = "C", at = 300 } }
        local learned = { { enc = 9, name = "Z" } }
        local run = { { enc = 1, name = "A", at = 90, pace = -10, took = 30 }, { enc = 7, name = "New", at = 150 } }
        local rows, known = Rules.BossRows(nil, par, learned, run)
        local names = {}
        for i, row in ipairs(rows) do names[i] = row.name end
        assert.same({ "A", "C", "Z", "New" }, names)
        assert.is_true(known)
        assert.equals(90, rows[1].done)
        assert.equals(100, rows[1].par)
        assert.is_true(rows[4].isNew)
        assert.is_falsy(rows[1].isNew)
    end)

    it("puts the journal first and joins a second id by name", function()
        local journal = { { enc = 1, name = "A" }, { enc = 2, name = "B" } }
        local run = { { enc = 11, name = "A", at = 50 } }
        local rows, known = Rules.BossRows(journal, nil, nil, run)
        assert.equals(2, #rows)
        assert.equals(50, rows[1].done)
        assert.is_true(known)
    end)

    it("reports an unknown list", function()
        local rows, known = Rules.BossRows(nil, nil, nil, {})
        assert.equals(0, #rows)
        assert.is_false(known)
    end)

    it("caps the rows and counts the rest", function()
        local rows = {}
        for i = 1, 15 do rows[i] = { name = "B" .. i } end
        local shown, extra = Rules.CapRows(rows, 12)
        assert.equals(12, #shown)
        assert.equals(3, extra)
        assert.equals(0, select(2, Rules.CapRows({ {} }, 12)))
    end)

    it("freezes on the last known boss, resumes on a new one, and never on an unknown list", function()
        local par = { { enc = 1, name = "A" }, { enc = 2, name = "Last" } }
        local last = Rules.LastKnown(nil, par)
        assert.equals("Last", last.name)
        assert.equals(9, Rules.LastKnown({ { enc = 9, name = "J" } }, par).enc, "the journal wins")
        assert.is_nil(Rules.LastKnown(nil, nil))
        assert.is_false(Rules.IsFrozen(last, { { enc = 1 } }))
        assert.is_true(Rules.IsFrozen(last, { { enc = 1 }, { enc = 2 } }))
        assert.is_false(Rules.IsFrozen(last, { { enc = 2 }, { enc = 50 } }), "a new boss resumes it")
        assert.is_false(Rules.IsFrozen(nil, { { enc = 1 } }))
    end)

    it("calls a run cleared when the last known boss died, or any kill on an unknown list", function()
        local last = { enc = 2, name = "Last" }
        assert.is_true(Rules.IsCleared(last, { { enc = 1 }, { enc = 2 } }))
        assert.is_true(Rules.IsCleared(last, { { enc = 22, name = "Last" } }), "a second id with the same name")
        assert.is_false(Rules.IsCleared(last, { { enc = 1 } }))
        assert.is_true(Rules.IsCleared(nil, { { enc = 1 } }))
        assert.is_false(Rules.IsCleared(nil, {}))
    end)

    it("names the outcome of a run", function()
        local best = { bosses = 7, clear = 2000 }
        local cases = {
            { name = "not cleared", run = { bosses = 3, clear = 500 }, best = best, cleared = false, kind = "left" },
            { name = "no bosses", run = { bosses = 0 }, best = nil, cleared = true, kind = "left" },
            { name = "first", run = { bosses = 8, clear = 3000 }, best = nil, cleared = true, kind = "first" },
            { name = "faster", run = { bosses = 7, clear = 1870 }, best = best, cleared = true, kind = "faster", gap = 130 },
            { name = "more", run = { bosses = 9, clear = 2500 }, best = best, cleared = true, kind = "more", more = 2 },
            { name = "slower", run = { bosses = 7, clear = 2100 }, best = best, cleared = true, kind = "slower", gap = 100 },
            { name = "equal", run = { bosses = 7, clear = 2000 }, best = best, cleared = true, kind = "slower", gap = 0 },
            { name = "fewer and faster", run = { bosses = 6, clear = 1800 }, best = best, cleared = true, kind = "cleared" },
            { name = "fewer and slower", run = { bosses = 6, clear = 2100 }, best = best, cleared = true, kind = "slower", gap = 100 },
        }
        for _, c in ipairs(cases) do
            local outcome = Rules.Outcome(c.run, c.best, c.cleared)
            assert.equals(c.kind, outcome.kind, c.name)
            assert.equals(c.gap, outcome.gap, c.name)
            assert.equals(c.more, outcome.more, c.name)
        end
    end)

    it("rolls up one place's kept runs", function()
        local runs = {
            { map = 36, name = "D", inside = 1800, xp = 1000, coins = 10000 },
            { map = 36, name = "D", inside = 1800, xp = 1000, coins = 10000 },
            { map = 36, name = "D", xp = 500, coins = 0 },
            { map = 43, name = "W", inside = 3600, xp = 9000, coins = 9000 },
        }
        local r = Rules.Rollup(runs, 36)
        assert.equals(3, r.count)
        assert.equals(2500, r.xpHour)
        assert.equals(20000, r.coinsHour)
        assert.equals(2500 / 3, r.xpRun)
        assert.equals(20000 / 3, r.coinsRun)
    end)
end)

describe("run summary: lines", function()
    local Rules
    local ALL = {
        LeaveTime = true, LeaveBest = true, LeaveBosses = true, LeaveWipes = true, LeaveDeaths = true,
        LeaveXP = true, LeaveLevel = true, LeaveCoins = true, LeaveItem = true, LeaveRep = true,
        LeaveRunsToLevel = true,
    }

    before_each(function()
        Rules = L.loadRunRules()
    end)

    it("writes each headline, and the posted form", function()
        local run = { clear = 1872, inside = 1385 }
        local cases = {
            { o = { kind = "faster", gap = 130 }, shown = "D cleared in 31:12, new best by 2:10!", posted = "D cleared in 31:12, new best by 2:10!" },
            { o = { kind = "more", more = 1 }, shown = "D cleared in 31:12, new best with 1 more boss!", posted = "D cleared in 31:12, new best with 1 more boss!" },
            { o = { kind = "more", more = 2 }, shown = "D cleared in 31:12, new best with 2 more bosses!", posted = "D cleared in 31:12, new best with 2 more bosses!" },
            { o = { kind = "first" }, shown = "D cleared in 31:12, your first time here.", posted = "D cleared in 31:12, first time here." },
            { o = { kind = "slower", gap = 166 }, shown = "D cleared in 31:12, 2:46 off your best.", posted = "D cleared in 31:12." },
            { o = { kind = "cleared" }, shown = "D cleared in 31:12.", posted = "D cleared in 31:12." },
            { o = { kind = "left" }, shown = "D, left after 23:05.", posted = "D, left after 23:05." },
        }
        for _, c in ipairs(cases) do
            assert.equals(c.shown, Rules.Headline(c.o, "D", run, ALL, false))
            assert.equals(c.posted, Rules.Headline(c.o, "D", run, ALL, true))
        end
    end)

    it("drops the time and the gap when their settings are off", function()
        local run = { clear = 1872, inside = 1385 }
        assert.equals("D cleared.", Rules.Headline({ kind = "faster", gap = 130 }, "D", run, {}, false))
        assert.equals("D, left early.", Rules.Headline({ kind = "left" }, "D", run, {}, false))
    end)

    it("writes the timer's result", function()
        assert.equals("New best by 2:10", Rules.ResultText({ kind = "faster", gap = 130 }, 1872))
        assert.equals("Cleared, 6:18 off your best", Rules.ResultText({ kind = "slower", gap = 378 }, 2380))
        assert.equals("New best by 2:10. Ashlin still leads by 2:32",
            Rules.ResultText({ kind = "faster", gap = 130 }, 1872, { who = "Ashlin", clear = 1720 }))
        assert.equals("Cleared, your first time here. Ashlin's best was 28:40",
            Rules.ResultText({ kind = "first" }, 1872, { who = "Ashlin", clear = 1720 }))
    end)

    it("writes deaths by name, own name when posted, and the fallback", function()
        local deaths = { Ashlin = 3, you = 2, Morrow = 2 }
        assert.equals("deaths: Ashlin 3, you 2, Morrow 2", Rules.DeathsText({ deaths = deaths }, false))
        assert.equals("deaths: Ashlin 3, Kitnwar 2, Morrow 2", Rules.DeathsText({ deaths = deaths }, true, "Kitnwar"))
        assert.equals("no deaths", Rules.DeathsText({ deaths = {} }, false))
        assert.equals("you died once", Rules.DeathsText({ deaths = { you = 1 }, deathFallback = true }, false))
        assert.equals("you died 2 times", Rules.DeathsText({ deaths = { you = 2 }, deathFallback = true }, false))
        assert.is_nil(Rules.DeathsText({ deaths = {}, deathFallback = true }, false), "the fallback cannot claim nobody died")
        assert.equals("Kitnwar died once", Rules.DeathsText({ deaths = { you = 1 }, deathFallback = true }, true, "Kitnwar"))
        assert.equals("Kitnwar died 2 times", Rules.DeathsText({ deaths = { you = 2 }, deathFallback = true }, true, "Kitnwar"))
        assert.is_nil(Rules.DeathsText({ deaths = {}, deathFallback = true }, true, "Kitnwar"))
        assert.is_nil(Rules.DeathsText({ deaths = { you = 1 }, deathFallback = true }, true, nil), "a post never says you")
        assert.equals("deaths: Dunni Rat 2, Ashlin 1", Rules.DeathsText({ deaths = { ["Dunni Rat"] = 2, you = 1, Ashlin = 1 } }, true, nil),
            "an own name that reads secret leaves your own row out of a post")
        assert.is_nil(Rules.DeathsText({ deaths = { you = 1 } }, true, nil), "and never claims nobody died")
        assert.equals("deaths: Dunni Rat 2, Kitnwar Skywolf 1", Rules.DeathsText({ deaths = { ["Dunni Rat"] = 2, you = 1 } }, true, "Kitnwar Skywolf"))
    end)

    it("totals a run's deaths, your own alone once a scan fell back", function()
        assert.equals(0, Rules.DeathTotal({}))
        assert.equals(4, Rules.DeathTotal({ deaths = { you = 1, Ashlin = 3 } }))
        assert.equals(1, Rules.DeathTotal({ deaths = { you = 1, Ashlin = 3 }, deathFallback = true }))
        assert.equals(0, Rules.DeathTotal({ deaths = { Ashlin = 3 }, deathFallback = true }))
    end)

    it("drops facts with nothing to report, and posts no reputation", function()
        local empty = { bosses = 0, wipes = 0, deaths = {}, xp = 0, coins = 0, level = 19, levelEnd = 19 }
        assert.same({ "no deaths" }, Rules.Facts(empty, ALL, {}))
        local full = {
            bosses = 7, wipes = 1, deaths = { you = 1 }, xp = 8412, coins = 142000, level = 18, levelEnd = 19,
            rep = { Dawn = 1250 }, item = "ITEM", lastXP = 100, lastMax = 8512,
        }
        assert.same({ "7 bosses", "1 wipe", "deaths: you 1", "8,412 XP", "level 19", "COINS", "Dawn +1,250",
            "about 1 more to the next level", "ITEM" }, Rules.Facts(full, ALL, { coinText = "COINS" }))
        assert.same({ "7 of 8", "1 wipe", "deaths: K 1", "8,412 XP", "level 19", "14g 20s", "ITEM" },
            Rules.Facts(full, ALL, { posted = true, ownName = "K", total = 8, coinText = "COINS" }))
    end)

    it("writes the run card's head", function()
        local run = { clear = 1872, inside = 2320 }
        local cases = {
            { o = { kind = "faster", gap = 130 }, want = "D, 31:12, new best by 2:10" },
            { o = { kind = "more", more = 1 }, want = "D, 31:12, new best with 1 more boss" },
            { o = { kind = "more", more = 2 }, want = "D, 31:12, new best with 2 more bosses" },
            { o = { kind = "first" }, want = "D, 31:12, your first time here" },
            { o = { kind = "slower", gap = 90 }, want = "D, 31:12, 1:30 off your best" },
            { o = { kind = "cleared" }, want = "D, 31:12" },
            { o = { kind = "left" }, want = "D, left after 38:40" },
        }
        for _, c in ipairs(cases) do
            assert.equals(c.want, Rules.CardHead(c.o, "D", run))
        end
    end)

    it("writes the run card's sub line, dropping what it does not know", function()
        local when = "Nov 4, 20:28"
        assert.equals("Nov 4, 20:28. Level 18 to 19. Inside 38:40. Run 10 here.",
            Rules.CardSub({ level = 18, levelEnd = 19, inside = 2320, number = 10 }, when))
        assert.equals("Nov 4, 20:28. Level 18. Inside 29:02. Run 6 here.",
            Rules.CardSub({ level = 18, levelEnd = 18, inside = 1742, number = 6 }, when))
        assert.equals("Nov 4, 20:28. Inside 0:00.", Rules.CardSub({}, when))
    end)

    it("writes the run card's rest", function()
        assert.equals("No deaths, no wipes. 8,412 XP. 14g 20s. 13.1k XP and 22g per hour.",
            Rules.CardRest({ deaths = {}, wipes = 0, xp = 8412, coins = 142000, inside = 2320 }, "14g 20s"))
        assert.equals("Deaths: you 1. 6,020 XP. 10g 8s. 12.4k XP and 21g per hour.",
            Rules.CardRest({ deaths = { you = 1 }, xp = 6020, coins = 100800, inside = 1742 }, "10g 8s"))
        assert.equals("1 wipe. Deaths: Ashlin 3, you 2, Morrow 2. 2,140 XP. 3g 12s.",
            Rules.CardRest({ deaths = { Ashlin = 3, you = 2, Morrow = 2 }, wipes = 1, xp = 2140, coins = 31200 }, "3g 12s"))
        assert.equals("No deaths, 2 wipes.", Rules.CardRest({ deaths = {}, wipes = 2 }))
        assert.equals("You died once.", Rules.CardRest({ deaths = { you = 1 }, deathFallback = true }))
        assert.equals("", Rules.CardRest({ deaths = {}, deathFallback = true }), "the fallback cannot claim nobody died")
        assert.equals("No deaths, no wipes. 4,000 XP. 4.0k XP per hour.", Rules.CardRest({ deaths = {}, xp = 4000, inside = 3600 }))
        assert.equals("No deaths, no wipes. 3g. 3g per hour.", Rules.CardRest({ deaths = {}, coins = 30000, inside = 3600 }, "3g"))
        assert.equals("No deaths, no wipes. 10c.", Rules.CardRest({ deaths = {}, coins = 10, inside = 3600 }, "10c"), "under a silver an hour shows no rate")
        assert.equals("No deaths, no wipes. Dawn +1,250. ITEM.", Rules.CardRest({ deaths = {}, rep = { Dawn = 1250 } }, nil, "ITEM"))
    end)

    it("posts one message up to the limit, else complete messages split between facts", function()
        local fits = string.rep("x", 251)
        local lines = Rules.PostLines("H.", { fits }, 255)
        assert.equals(1, #lines)
        assert.equals(255, #lines[1])
        local over = string.rep("x", 252)
        lines = Rules.PostLines("H.", { over }, 255)
        assert.same({ "H.", over .. "." }, lines)
        local a, b = string.rep("a", 100), string.rep("b", 200)
        lines = Rules.PostLines("H.", { a, b }, 255)
        assert.same({ "H. " .. a .. ".", b .. "." }, lines)
        assert.same({ "H." }, Rules.PostLines("H.", {}, 255))
    end)

    it("stays at two messages, listing deaths until they fit, then +N more", function()
        local function deaths(count)
            local parts = {}
            for i = 1, count do parts[i] = string.format("Player%02d 3", i) end
            return "deaths: " .. table.concat(parts, ", ")
        end
        local lines = Rules.PostLines("H.", { "7 of 8", deaths(40), "8,412 XP" }, 255)
        assert.equals(2, #lines)
        assert.equals("H. 7 of 8.", lines[1])
        assert.equals(255, #lines[2])
        assert.truthy(lines[2]:find("Player19 3, +21 more, 8,412 XP.", 1, true))
        assert.is_nil(lines[2]:find("Player20", 1, true))
        local alone = Rules.PostLines("H.", { deaths(25) }, 255)
        assert.equals(1, #alone)
        assert.truthy(alone[1]:find("Player19 3, +6 more.", 1, true), "one fact over the limit is cut too")
        local fits = Rules.PostLines("H.", { string.rep("x", 240), deaths(15) }, 255)
        assert.same({ "H. " .. string.rep("x", 240) .. ".", deaths(15) .. "." }, fits, "two messages keep every name")
        local none = Rules.PostLines("H.", { string.rep("x", 250), deaths(40), string.rep("y", 235) }, 255)
        assert.equals(2, #none)
        assert.equals("deaths: +40 more, " .. string.rep("y", 235) .. ".", none[2])
        local parts = {}
        for i = 1, 25 do parts[i] = "Dunni Rat" .. i .. " 3" end
        local spaced = Rules.PostLines("H.", { "deaths: " .. table.concat(parts, ", ") }, 255)
        assert.equals(1, #spaced)
        assert.truthy(spaced[1]:find(" more.", 1, true), "a space inside a name never splits it")
        assert.is_nil(spaced[1]:find("Dunni,", 1, true))
    end)

    it("picks the channel, and auto-post reaches group chat in a dungeon only", function()
        assert.equals("RAID", Rules.PostChannel(true, false, true))
        assert.equals("INSTANCE_CHAT", Rules.PostChannel(false, true, true))
        assert.equals("PARTY", Rules.PostChannel(false, false, true))
        assert.is_nil(Rules.PostChannel(false, false, false))
        assert.is_nil(Rules.AutoPostChannel("raid", false, false, true))
        assert.is_nil(Rules.AutoPostChannel("party", true, false, true))
        assert.equals("PARTY", Rules.AutoPostChannel("party", false, false, true))
        assert.is_nil(Rules.AutoPostChannel("party", false, false, false))
    end)
end)

describe("run summary: hour count", function()
    local Rules
    local NOW = 100000

    before_each(function()
        Rules = L.loadRunRules()
    end)

    it("counts entries under an hour old and says when the next frees", function()
        local list = { { at = NOW - 3599 }, { at = NOW - 3600 }, { at = NOW - 10 } }
        local count, frees = Rules.HourCount(list, NOW)
        assert.equals(2, count)
        assert.equals(1, frees)
        assert.equals(0, select(2, Rules.HourCount({}, NOW)))
        Rules.PruneHour(list, NOW)
        assert.equals(2, #list)
    end)

    it("resumes only a copy left under an hour ago", function()
        assert.is_true(Rules.CanResume(NOW - 50, NOW, 3600))
        assert.is_true(Rules.CanResume(NOW - 3599, NOW, 3600))
        assert.is_false(Rules.CanResume(NOW - 3600, NOW, 3600))
        assert.is_false(Rules.CanResume(nil, NOW, 3600))
        assert.is_false(Rules.CanResume(NOW + 5, NOW, 3600), "the clock moved back")
    end)

    it("reads the copy from a creature's guid and refuses the rest", function()
        assert.equals(1234, Rules.CopyFromGUID("Creature-0-3131-36-1234-1732-00001"))
        assert.equals(55, Rules.CopyFromGUID("Cast-3-3131-36-55-774-00002"))
        assert.is_nil(Rules.CopyFromGUID("Player-3131-00ABCDEF"))
        assert.is_nil(Rules.CopyFromGUID("Creature-0-3131-0-1234-1732-00001"), "outdoors")
        assert.is_nil(Rules.CopyFromGUID("Creature-0-3131-36-0-1732-00001"))
        assert.is_nil(Rules.CopyFromGUID(nil))
    end)

    it("takes an hour entry back by time and map", function()
        local list = { { at = 5, map = 36 }, { at = 6, map = 36 } }
        assert.is_true(Rules.TakeBackHour(list, 6, 36))
        assert.equals(1, #list)
        assert.is_false(Rules.TakeBackHour(list, 6, 36))
    end)

    it("warns once at 9, and re-arms when the count was below 9 before this entry", function()
        local cases = {
            { before = 7, count = 8, noted = nil, warn = false, after = nil },
            { before = 8, count = 9, noted = nil, warn = true, after = true },
            { before = 9, count = 10, noted = true, warn = false, after = true },
            { before = 9, count = 10, noted = nil, warn = true, after = true },
            { before = 7, count = 8, noted = true, warn = false, after = nil },
            { before = 8, count = 9, noted = true, warn = true, after = true, why = "aged from 9 to 8, then a new entry" },
        }
        for i, c in ipairs(cases) do
            local warned, after = Rules.HourWarning(c.before, c.count, c.noted)
            assert.equals(c.warn, warned, "case " .. i)
            assert.equals(c.after, after, "case " .. i)
        end
    end)
end)

describe("run summary: merging a re-entered copy", function()
    local Rules

    before_each(function()
        Rules = L.loadRunRules()
    end)

    local function earlier()
        return {
            id = 7, entered = 1000, clockAt = 1100, clockSkipped = 20, skipped = 30, left = 2000, inside = 900,
            bosses = 2, wipes = 0, clear = 800, splits = "10=300==,11=800==", xp = 100, coins = 5,
            deaths = { you = 1 }, rep = { A = 1 }, team = { Ann = "MAGE" }, drops = {}, killTimes = { [11] = 1900 },
            item = "old", itemQuality = 3,
        }
    end

    it("keeps the new visit's gaps on both clocks, and carries a kill onto the merged clock", function()
        local run = earlier()
        local open = {
            id = 8, entered = 2100, clockAt = 2150, skipped = 15, plainSkipped = 15, clockSkipped = 15,
            bosses = 1, wipes = 1, clear = 100, splits = "12=100==70", xp = 50, coins = 7,
            deaths = { you = 1, Bo = 2 }, rep = { A = 2 }, team = { Bo = "PRIEST" }, drops = { [12] = "d" },
            killTimes = { [12] = 2265 }, item = "new", itemQuality = 4, lastXP = 9, lastMax = 10,
        }
        local kills = { [12] = { name = "Cookie" } }
        Rules.MergeRun(run, open, kills, { { enc = 12, name = "Cookie", at = 1000 } })
        assert.equals(145, run.skipped)
        assert.equals(135, run.clockSkipped)
        assert.equals(1030, Rules.ClearTime(run, 2265))
        assert.equals(1120, Rules.InsideTime(run, 2265))
        assert.equals(1030, run.clear)
        assert.equals(3, run.bosses)
        assert.equals(1, run.wipes)
        local list = Rules.DecodeSplits(run.splits)
        assert.equals(3, #list)
        assert.equals(1030, list[3].at)
        assert.equals(30, list[3].pace)
        assert.equals(70, list[3].took)
        assert.equals(30, run.pace)
        assert.equals(150, run.xp)
        assert.equals(12, run.coins)
        assert.same({ you = 2, Bo = 2 }, run.deaths)
        assert.same({ A = 3 }, run.rep)
        assert.equals("PRIEST", run.team.Bo)
        assert.equals("d", run.drops[12])
        assert.equals(2265, run.killTimes[12])
        assert.equals("new", run.item)
        assert.equals(9, run.lastXP)
        assert.is_nil(run.left)
        assert.is_nil(run.inside)
    end)

    it("takes a reload before the new visit's first pull off the merged clock", function()
        local run = earlier()
        run.clockSkipped = 0
        local open = {
            id = 8, entered = 2100, clockAt = 2150, skipped = 10, plainSkipped = 10,
            bosses = 1, wipes = 0, clear = 50, splits = "12=50==", deaths = {}, rep = {}, team = {}, drops = {},
        }
        Rules.MergeRun(run, open, {}, nil)
        assert.equals(110, run.clockSkipped)
        assert.equals(990, run.clear)
        assert.equals(990, Rules.ClearTime(run, 2200))
    end)

    it("keeps a ghost's time on the merged clear clock", function()
        local run = earlier()
        run.clockSkipped = 0
        local open = {
            id = 8, entered = 2100, clockAt = 2150, skipped = 40, bosses = 0, wipes = 0,
            deaths = {}, rep = {}, team = {}, drops = {},
        }
        Rules.MergeRun(run, open, {}, nil)
        assert.equals(100, run.clockSkipped)
        assert.equals(170, run.skipped)
    end)

    it("starts the clock from the new visit when the earlier one never fought", function()
        local run = { id = 7, entered = 1000, left = 2000, inside = 900, bosses = 0, wipes = 0, deaths = {}, rep = {}, team = {}, drops = {} }
        local open = {
            id = 8, entered = 2100, clockAt = 2150, skipped = 5, plainSkipped = 5, clockSkipped = 5,
            bosses = 1, wipes = 0, clear = 50, splits = "12=50==", deaths = {}, rep = {}, team = {}, drops = {},
        }
        Rules.MergeRun(run, open, {}, nil)
        assert.equals(2150, run.clockAt)
        assert.equals(5, run.clockSkipped)
        assert.equals(50, run.clear)
        assert.equals(50, Rules.ClearTime(run, 2205))
    end)

    it("keeps the higher quality item, and the first on a tie", function()
        local run = earlier()
        local open = { id = 8, entered = 2100, bosses = 0, wipes = 0, deaths = {}, rep = {}, team = {}, drops = {}, item = "tie", itemQuality = 3 }
        Rules.MergeRun(run, open, {}, nil)
        assert.equals("old", run.item)
    end)

    it("points a kill at the merged run", function()
        local kills = { [12] = { run = { 7, 8, 8 } }, [13] = {} }
        Rules.RemapKillRuns(kills, 8, 7)
        assert.same({ 7, 7, 7 }, kills[12].run)
    end)
end)

describe("run summary: one death once", function()
    local Rules

    before_each(function()
        Rules = L.loadRunRules()
    end)

    local function sample(name, dead, extra)
        local s = { name = name, dead = dead }
        for k, v in pairs(extra or {}) do s[k] = v end
        return s
    end

    it("counts a death once, again only after a scan saw the member alive", function()
        local flags = {}
        assert.same({ "A" }, (Rules.ApplyDeathScan(flags, { sample("A", true) })))
        assert.same({}, (Rules.ApplyDeathScan(flags, { sample("A", true) })), "still dead")
        assert.same({}, (Rules.ApplyDeathScan(flags, { sample("A", false) })))
        assert.same({ "A" }, (Rules.ApplyDeathScan(flags, { sample("A", true) })))
    end)

    it("never counts a feign", function()
        local flags = {}
        assert.same({}, (Rules.ApplyDeathScan(flags, { sample("A", true, { feign = true }) })))
        assert.is_nil(flags.A)
    end)

    it("counts nobody on a secret read and asks for the fallback", function()
        local flags = {}
        local deaths, fallback = Rules.ApplyDeathScan(flags, { sample("A", true), sample("B", nil, { secret = true }) })
        assert.same({}, deaths)
        assert.is_true(fallback)
        assert.is_nil(flags.A)
    end)

    it("seeds flags with no count", function()
        local flags = {}
        assert.same({}, (Rules.ApplyDeathScan(flags, { sample("A", true) }, true)))
        assert.is_true(flags.A)
        assert.same({}, (Rules.ApplyDeathScan(flags, { sample("A", true) })))
    end)
end)

describe("run summary: messages", function()
    local Rules
    local GOOD = "R1:36:1872:2:0:19:WARRIOR:10=362=Rhahk'Zor,11=1872"

    before_each(function()
        Rules = L.loadRunRules()
    end)

    it("reads a valid message of each kind", function()
        local r = Rules.ParseMessage(GOOD)
        assert.equals("R1", r.kind)
        assert.equals(36, r.map)
        assert.equals(1872, r.clear)
        assert.equals(2, #r.splits)
        assert.equals("Rhahk'Zor", r.splits[1].name)
        assert.is_nil(r.splits[2].name)
        local k = Rules.ParseMessage("K1:36:2747:1872:-130")
        assert.equals(-130, k.pace)
        assert.is_nil(Rules.ParseMessage("K1:36:2747:1872:").pace)
        assert.equals(36, Rules.ParseMessage("Q1:36").map)
    end)

    it("refuses every malformed or implausible message", function()
        local function splitsTo1872(count)
            local parts = {}
            for i = 1, count do parts[i] = (9 + i) .. "=" .. (i == count and 1872 or i) end
            return table.concat(parts, ",")
        end
        assert.is_table(Rules.ParseMessage("R1:36:1872:30:0:19:WARRIOR:" .. splitsTo1872(30)), "30 bosses is the limit")
        assert.is_table(Rules.ParseMessage("R1:36:1872:3:0:19:WARRIOR:10=400,11=500,12=1872"), "rising splits")
        local cases = {
            "R1:36:1872:2:0:19:WARRIOR",
            "R1:36:1872:2:0:19:WARRIOR:10=362,11=1872:extra",
            "R1:0:1872:2:0:19:WARRIOR:10=362,11=1872",
            "R1:36:59:1:0:19:WARRIOR:10=59",
            "R1:36:21601:1:0:19:WARRIOR:10=21601",
            "R1:36:1872:0:0:19:WARRIOR:",
            "R1:36:1872:31:0:19:WARRIOR:" .. splitsTo1872(31),
            "R1:36:1872:1:1000:19:WARRIOR:10=1872",
            "R1:36:1872:1:0:0:WARRIOR:10=1872",
            "R1:36:1872:1:0:101:WARRIOR:10=1872",
            "R1:36:1872:1:0:19:warrior:10=1872",
            "R1:36:1872:3:0:19:WARRIOR:10=362,11=1872",
            "R1:36:1872:3:0:19:WARRIOR:10=500,11=400,12=1872",
            "R1:36:1872:2:0:19:WARRIOR:10=362,11=1800",
            "R1:36:1872:1:0:19:WARRIOR:0=1872",
            "R1:36:1872:1:0:19:WARRIOR:10=1872=a|cff",
            "R1:36:1872:1:0:19:WARRIOR:10=1872=" .. string.rep("n", 65),
            "R1:36:1872:1:0:19:WARRIOR:10=1872=a=b",
            "K1:0:2747:100:5",
            "K1:36:0:100:5",
            "K1:36:2747:21601:5",
            "K1:36:2747:100:21601",
            "K1:36:2747:100:-21601",
            "K1:36:2747:100:abc",
            "K1:36:2747:100",
            "Q1:0",
            "Q1:abc",
            "R2:36:1872:1:0:19:WARRIOR:10=1872",
            "hello",
        }
        for _, text in ipairs(cases) do
            assert.is_nil(Rules.ParseMessage(text), text)
        end
        assert.is_nil(Rules.ParseMessage(nil))
    end)

    it("routes each kind by channel", function()
        assert.equals("board", Rules.RouteMessage("R1", "GUILD"))
        assert.equals("live", Rules.RouteMessage("R1", "PARTY"))
        assert.equals("live", Rules.RouteMessage("R1", "INSTANCE_CHAT"))
        assert.equals("board", Rules.RouteMessage("Q1", "GUILD"))
        assert.equals("live", Rules.RouteMessage("K1", "PARTY"))
        assert.is_nil(Rules.RouteMessage("Q1", "PARTY"))
        assert.is_nil(Rules.RouteMessage("K1", "GUILD"))
        assert.is_nil(Rules.RouteMessage("R1", "RAID"))
    end)

    it("knows its own sender in each shape", function()
        local own = Rules.OwnSenders("Kitnwar Skywolf", true, " ", { "Stormrage" })
        for _, sender in ipairs({
            "Kitnwar", "Kitnwar Skywolf", "Kitnwar-Skywolf", "Kitnwar Skywolf-Stormrage", "Kitnwar-Skywolf-Stormrage",
        }) do
            assert.is_true(Rules.IsOwnSender(sender, own), sender)
        end
        assert.is_false(Rules.IsOwnSender("Ashlin", own))
        assert.is_false(Rules.IsOwnSender("Kitnwar Moon", own), "a shared first name is another player")
        assert.is_false(Rules.IsOwnSender("Kitnwar-Moon", own), "in either shape")
        assert.is_false(Rules.IsOwnSender("Kitnwar-Stormrage", own), "a surname that equals your realm is another player")
        assert.is_true(Rules.IsOwnSender("", own), "an empty sender is never another player")

        local plain = Rules.OwnSenders("Kitnwar", false, " ", { "Argent Dawn", "ArgentDawn" })
        for _, sender in ipairs({ "Kitnwar", "Kitnwar-Argent Dawn", "Kitnwar-ArgentDawn" }) do
            assert.is_true(Rules.IsOwnSender(sender, plain), sender)
        end
        assert.is_false(Rules.IsOwnSender("Kitnwar-Stormrage", plain), "another realm is another player")

        local noSurname = Rules.OwnSenders("Kitnwar", true, " ", { "Stormrage" })
        assert.is_true(Rules.IsOwnSender("Kitnwar-Stormrage", noSurname), "with no surname, a dash marks your realm")
    end)

    it("refuses every sender while your own name cannot be read", function()
        assert.is_true(Rules.IsOwnSender("Dunni Rat", nil))
    end)

    it("moves what a visit heard onto the run it merged into", function()
        local heard = { Merged = { run = 7 }, Earlier = { run = 3 }, Other = { run = 9 } }
        Rules.RemapHeardRuns(heard, 7, 3)
        assert.equals(3, heard.Merged.run)
        assert.equals(3, heard.Earlier.run)
        assert.equals(9, heard.Other.run)
    end)

    it("shows a sender's whole name, whatever its shape", function()
        local cases = {
            { sender = "Dunni Rat", surnames = true, want = "Dunni Rat" },
            { sender = "Dunni-Rat", surnames = true, want = "Dunni Rat" },
            { sender = "Dunni Rat-ArgentDawn", surnames = true, want = "Dunni Rat" },
            { sender = "Dunni-Rat-ArgentDawn", surnames = true, want = "Dunni Rat" },
            { sender = "Dunni Rat-Azjol-Nerub", surnames = true, want = "Dunni Rat" },
            { sender = "Dunni-Rat-Azjol-Nerub", surnames = true, want = "Dunni Rat" },
            { sender = "Dunni", surnames = true, want = "Dunni" },
            { sender = "You", surnames = true, want = "You" },
            { sender = "Dunni", surnames = false, want = "Dunni" },
            { sender = "Dunni-ArgentDawn", surnames = false, want = "Dunni" },
            { sender = "Dunni-Azjol-Nerub", surnames = false, want = "Dunni" },
        }
        for _, case in ipairs(cases) do
            assert.equals(case.want, Rules.SenderName(case.sender, case.surnames, " "), case.sender)
        end
    end)

    it("fits a row's parts and counts the rest", function()
        local dunni = { name = "Dunni Rat", tail = "-1:23" }
        local ashlin = { name = "Ashlin", tail = "+0:20" }
        local kitnwar = { name = "Kitnwar Skywolf", tail = "+0:20" }
        assert.equals("", Rules.FitParts({}, 34))
        assert.equals("Dunni Rat -1:23, Ashlin +0:20", Rules.FitParts({ dunni, ashlin }, 34))
        assert.equals("Dunni Rat -1:23 +2", Rules.FitParts({ dunni, kitnwar, ashlin }, 34))
        local long = { name = string.rep("x", 50), tail = "-1:23" }
        assert.equals(string.rep("x", 25) .. "... -1:23 +1", Rules.FitParts({ long, ashlin }, 34),
            "a first name too long is cut, so its tail and the count still fit")
        assert.equals(string.rep("x", 25) .. "... -1:23", Rules.FitParts({ long }, 34))
        local wide = { name = string.rep("\195\169", 30), tail = "-1:23" }
        assert.equals(string.rep("\195\169", 12) .. "... -1:23", Rules.FitParts({ wide }, 34), "a cut never splits a character")
    end)

    it("shrinks a row until its measured width fits, keeping the pace and the count", function()
        local dunni = { name = "Dunni Rat", tail = "-1:23" }
        local ashlin = { name = "Ashlin", tail = "+0:20" }
        local kitnwar = { name = "Kitnwar Skywolf", tail = "+0:20" }
        local long = { name = string.rep("x", 50), tail = "-1:23" }
        local function perByte(px)
            return function(text) return #text * px end
        end
        assert.equals("Dunni Rat -1:23, Kitnwar Skywolf +0:20 +1",
            Rules.FitRow({ dunni, kitnwar, ashlin }, 48, 12, 244, perByte(5)), "a narrow font keeps two names")
        assert.equals("Dunni Rat -1:23 +2",
            Rules.FitRow({ dunni, kitnwar, ashlin }, 48, 12, 244, perByte(10)), "wide glyphs move a name into the count")
        assert.equals(string.rep("x", 11) .. "... -1:23 +1",
            Rules.FitRow({ long, ashlin }, 48, 12, 244, perByte(10)), "wide glyphs cut a long first name")
        assert.equals("xxx... -1:23 +1",
            Rules.FitRow({ long, ashlin }, 48, 12, 244, function() return math.huge end), "it stops at the floor")
    end)

    it("encodes a best within the limit by dropping names from the last boss back", function()
        local best = { clear = 300, bosses = 2, deaths = 0, level = 19, class = "MAGE", splits = "10=100==,11=300==" }
        local kills = { [10] = { name = "First" }, [11] = { name = "Second" } }
        assert.equals("R1:36:300:2:0:19:MAGE:10=100=First,11=300=Second", Rules.EncodeBest(36, best, kills, nil, 255))
        assert.equals("R1:36:300:2:0:19:MAGE:10=100=First,11=300", Rules.EncodeBest(36, best, kills, nil, 42))
        assert.equals("R1:36:300:2:0:19:MAGE:10=100,11=300", Rules.EncodeBest(36, best, kills, nil, 36))
        assert.is_nil(Rules.EncodeBest(36, best, kills, nil, 20), "it cannot fit")
        assert.is_nil(Rules.EncodeBest(36, { clear = 30, bosses = 1, splits = "10=30==" }, kills, nil, 255), "too short to share")
    end)

    it("never encodes a name it would refuse", function()
        local best = { clear = 300, bosses = 1, level = 19, class = "MAGE", splits = "10=300==" }
        local msg = Rules.EncodeBest(36, best, { [10] = { name = "A:B" } }, nil, 255)
        assert.equals("R1:36:300:1:0:19:MAGE:10=300", msg)
    end)
end)

describe("run summary: board and send gates", function()
    local Rules

    before_each(function()
        Rules = L.loadRunRules()
    end)

    it("keeps the top 5, one row per sender", function()
        local board = {}
        for i = 1, 6 do
            Rules.BoardAdd(board, 36, "P" .. i, { bosses = 5, clear = 1000 + i }, i)
        end
        Rules.BoardAdd(board, 36, "P1", { bosses = 5, clear = 900 }, 7)
        local rows = Rules.BoardRows(board[36])
        assert.equals(5, #rows)
        assert.equals("P1", rows[1].sender)
        assert.equals(900, rows[1].clear)
        for _, row in ipairs(rows) do assert.is_not.equals("P6", row.sender) end
        assert.is_nil(board[36].rows.P1.sender, "a read leaves the saved row alone")
    end)

    it("drops the least recently updated map past the cap", function()
        local board = {}
        for map = 1, 101 do Rules.BoardAdd(board, map, "P", { bosses = 1, clear = 100 }, map) end
        assert.is_nil(board[1])
        assert.is_not_nil(board[2])
        assert.is_not_nil(board[101])
    end)

    it("never drops the map it just updated, and a missing entry is no error", function()
        assert.has_no.errors(function() Rules.BoardTold(nil, "Ashlin", { bosses = 1, clear = 90 }, 10) end)
        local tied = {}
        for map = 37, 136 do Rules.BoardAdd(tied, map, "P", { bosses = 1, clear = 100 }, 10) end
        Rules.BoardAdd(tied, 36, "Ashlin", { bosses = 1, clear = 90 }, 10)
        assert.is_not_nil(tied[36], "a tied clock")
        local earlier = {}
        for map = 37, 136 do Rules.BoardAdd(earlier, map, "P", { bosses = 1, clear = 100 }, 10) end
        Rules.BoardAdd(earlier, 36, "Ashlin", { bosses = 1, clear = 90 }, 5)
        assert.is_not_nil(earlier[36], "an earlier clock")
        local count = 0
        for _ in pairs(earlier) do count = count + 1 end
        assert.equals(100, count, "another map gave way")
    end)

    it("announces one value once, whatever the order of a sender's reports", function()
        local mine = { bosses = 7, clear = 2000 }
        local function hear(board, clear, now)
            local row = { bosses = 7, clear = clear }
            local takes = Rules.TakesRecord(row, Rules.BoardPrior(board[36], "Ashlin"), mine)
            Rules.BoardAdd(board, 36, "Ashlin", row, now)
            if takes then Rules.BoardTold(board[36], "Ashlin", row, now) end
            return takes
        end
        local orders = {
            { 1900, 1950, 1900, want = { true, false, false } },
            { 1900, 1800, 1900, want = { true, true, false } },
            { 2100, 1900, 1950, 1900, want = { false, true, false, false } },
            { 1900, 1900, want = { true, false } },
        }
        for n, order in ipairs(orders) do
            local board = {}
            for i, clear in ipairs(order) do
                assert.equals(order.want[i], hear(board, clear, i), "order " .. n .. ", report " .. i)
            end
        end
    end)

    it("stops adding names at the cap", function()
        local names = {}
        for i = 1, 501 do Rules.AddName(names, i, "N") end
        assert.equals("N", names[500])
        assert.is_nil(names[501])
        Rules.AddName(names, 1, "Other")
        assert.equals("Other", names[1], "a known id may update")
    end)

    it("stores a heard best's splits and learns the boss names it carries", function()
        local names = {}
        local splits = { { enc = 10, at = 400, name = "Rhahk'Zor" }, { enc = 11, at = 1872 } }
        local text = Rules.HeardSplits(splits, names)
        assert.equals(Rules.AppendSplit(Rules.AppendSplit(nil, 10, 400), 11, 1872), text)
        assert.same({ [10] = "Rhahk'Zor" }, names)
        assert.equals(text, Rules.HeardSplits(splits, nil), "with no name table it still stores the splits")
    end)

    it("keeps the open run's boss names when the name list is full", function()
        local names = {}
        for i = 1, 500 do names[i] = "N" end
        Rules.KeepNames(names, { { enc = 900, name = "Rhahk'Zor" }, { enc = 901 }, { enc = 3, name = "Sneed" } })
        assert.equals("Rhahk'Zor", names[900])
        assert.equals("Sneed", names[3], "a name already held is updated")
        assert.is_nil(names[901])
        local count = 0
        for _ in pairs(names) do count = count + 1 end
        assert.equals(500, count, "one name the run does not need gave way")
    end)

    it("says a record was taken once per improved value", function()
        local mine = { bosses = 7, clear = 2000 }
        assert.is_true(Rules.TakesRecord({ bosses = 7, clear = 1900 }, nil, mine))
        assert.is_false(Rules.TakesRecord({ bosses = 7, clear = 1900 }, { bosses = 7, clear = 1900 }, mine))
        assert.is_true(Rules.TakesRecord({ bosses = 7, clear = 1800 }, { bosses = 7, clear = 1900 }, mine))
        assert.is_false(Rules.TakesRecord({ bosses = 7, clear = 2100 }, nil, mine))
        assert.is_false(Rules.TakesRecord({ bosses = 7, clear = 1900 }, nil, nil))
    end)

    it("does not announce a sender twice for one value after the top 5 drops them", function()
        local board, mine = {}, { bosses = 7, clear = 2000 }
        for i = 1, 5 do Rules.BoardAdd(board, 36, "P" .. i, { bosses = 7, clear = 1000 + i }, i) end
        local row = { bosses = 7, clear = 1900 }
        assert.is_true(Rules.TakesRecord(row, Rules.BoardPrior(board[36], "Ashlin"), mine))
        Rules.BoardAdd(board, 36, "Ashlin", row, 6)
        Rules.BoardTold(board[36], "Ashlin", row, 6)
        assert.is_nil(board[36].rows.Ashlin, "the top 5 dropped the row")
        assert.is_false(Rules.TakesRecord({ bosses = 7, clear = 1900 }, Rules.BoardPrior(board[36], "Ashlin"), mine))
        assert.is_true(Rules.TakesRecord({ bosses = 7, clear = 1800 }, Rules.BoardPrior(board[36], "Ashlin"), mine),
            "a faster value is new")
        assert.is_nil(Rules.BoardPrior(nil, "Ashlin"))
        assert.is_nil(Rules.BoardPrior({ rows = {} }, "Ashlin"), "an older save has no told list")
        for i = 1, 21 do Rules.BoardTold(board[36], "T" .. i, row, 10 + i) end
        local count = 0
        for _ in pairs(board[36].told) do count = count + 1 end
        assert.equals(20, count, "the oldest gives way at 20")
    end)

    it("keeps one pending best per dungeon and reads an older single one", function()
        assert.same({}, Rules.PendingMaps(nil))
        assert.same({ 36 }, Rules.PendingMaps({ map = 36 }), "an older save")
        local pending = Rules.PendingAdd({ map = 36 }, 48)
        assert.same({ 36, 48 }, Rules.PendingMaps(pending))
        assert.same({ 36, 48 }, Rules.PendingMaps(Rules.PendingAdd(pending, 48)), "a dungeon waits once")
    end)

    it("takes a level within 3 as near", function()
        assert.is_true(Rules.NearLevel(22, 19))
        assert.is_true(Rules.NearLevel(16, 19))
        assert.is_false(Rules.NearLevel(23, 19))
        assert.is_false(Rules.NearLevel(nil, 19))
    end)

    it("gates a reply and an ask", function()
        assert.is_true(Rules.ReplyDecision(true, false, 100, 60))
        assert.is_true(Rules.ReplyDecision(true, false, 100, nil))
        assert.is_false(Rules.ReplyDecision(false, false, 100, 60), "no best")
        assert.is_false(Rules.ReplyDecision(true, true, 100, 60), "inside")
        assert.is_false(Rules.ReplyDecision(true, false, 100, 71), "under 30 seconds")
        assert.is_true(Rules.AskDecision(false, 100, 40))
        assert.is_true(Rules.AskDecision(false, 100, nil))
        assert.is_false(Rules.AskDecision(true, 100, 40), "inside")
        assert.is_false(Rules.AskDecision(false, 100, 41), "under a minute")
    end)

    it("holds or drops a board send", function()
        local cases = {
            { "hold", true, false, false, true },
            { "hold", false, true, false, true },
            { "hold", false, false, true, true },
            { "drop", false, false, false, false },
            { "send", false, false, false, true },
        }
        for i, c in ipairs(cases) do
            assert.equals(c[1], Rules.BoardSendDecision(c[2], c[3], c[4], c[5]), "case " .. i)
        end
        assert.equals("done", Rules.BoardResultDecision(true, 0))
        assert.equals("hold", Rules.BoardResultDecision(true, 11))
        assert.equals("hold", Rules.BoardResultDecision(true, 3))
        assert.equals("hold", Rules.BoardResultDecision(true, 8))
        assert.equals("drop", Rules.BoardResultDecision(true, 10))
        assert.equals("drop", Rules.BoardResultDecision(false))
    end)

    it("drops a pace message on a lock, and waits out combat", function()
        assert.equals("drop", Rules.PaceSendDecision(true, false))
        assert.equals("drop", Rules.PaceSendDecision(true, true))
        assert.equals("wait", Rules.PaceSendDecision(false, true))
        assert.equals("send", Rules.PaceSendDecision(false, false))
    end)

    it("allows a pace message only with the switch on, in a dungeon, for the run that made it", function()
        local dungeon = { id = 5, kind = "party", map = 36 }
        assert.is_true(Rules.PaceAllowed(true, dungeon))
        assert.is_true(Rules.PaceAllowed(true, dungeon, 5))
        assert.is_false(Rules.PaceAllowed(false, dungeon, 5), "switched off")
        assert.is_false(Rules.PaceAllowed(true, nil, 5), "the run is over")
        assert.is_false(Rules.PaceAllowed(true, { id = 5, kind = "raid", map = 36 }, 5), "a raid")
        assert.is_false(Rules.PaceAllowed(true, dungeon, 4), "another run in the same dungeon, or a visit merged into this one")
        assert.is_false(Rules.PaceAllowed(true, { id = 5, kind = "party", map = 0 }), "no map id")
    end)

    it("holds a fixed number of heard senders, dropping the longest unheard", function()
        local heard = {}
        for i = 1, 41 do Rules.HeardAdd(heard, "P" .. i, { map = i }, i, 40) end
        assert.is_nil(heard.P1)
        assert.is_not_nil(heard.P2)
        assert.is_not_nil(heard.P41)
        Rules.HeardAdd(heard, "P2", { map = 99 }, 100, 40)
        Rules.HeardAdd(heard, "P42", { map = 1 }, 101, 40)
        assert.equals(99, heard.P2.map, "a known sender replaces its own row")
        assert.is_nil(heard.P3)
    end)
end)
