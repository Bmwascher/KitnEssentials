-- ╔══════════════════════════════════════════════════════════╗
-- ║  dev/spec/dm_threat_spec.lua                             ║
-- ║  Damage Meter Threat view: pure rules and refusals.      ║
-- ╚══════════════════════════════════════════════════════════╝
--
-- WHY THIS EARNS A SPEC: these rules branch and do arithmetic, and each breaks
-- silently: a wrong sort, a false warning, a Threat window leaking onto retail.
-- Layout, event timing and real secret values are in-game checks.
local L = require("dev.spec._ke_loader")

describe("Threat saved-type fallback", function()
    it("reads as Damage Done only where Threat is not offered, through config and override", function()
        local DM = L.loadDMCore()
        assert(DM.ResolveMeterType, "Core.lua did not expose DM.ResolveMeterType")
        local THREAT = DM.THREAT_TYPE
        local DONE = _G.Enum.DamageMeterType.DamageDone
        local HEAL = _G.Enum.DamageMeterType.HealingDone
        local cases = {
            { name = "Threat on retail", saved = THREAT, offered = false, want = DONE },
            { name = "Threat on Forever", saved = THREAT, offered = true, want = THREAT },
            { name = "another type on retail", saved = HEAL, offered = false, want = HEAL },
            { name = "another type on Forever", saved = HEAL, offered = true, want = HEAL },
            { name = "an unset type", saved = nil, offered = false, want = nil },
        }
        for _, c in ipairs(cases) do
            assert.equals(c.want, DM.ResolveMeterType(c.saved, c.offered), c.name)
            DM.threatOffered = c.offered

            local cfg = { MeterType = c.saved }
            DM.db = { _SegSerial = 3, Windows = { [1] = {} } }
            assert.equals(c.want, DM:EffectiveMeterType(1, cfg), c.name .. ": config")
            assert.equals(c.saved, cfg.MeterType, c.name .. ": the saved type is not rewritten")

            if c.saved ~= nil then
                local live = { ViewOverride = c.saved, ViewOverrideToken = 3 }
                DM.db.Windows[1] = live
                assert.equals(c.want, DM:EffectiveMeterType(1, { MeterType = HEAL }), c.name .. ": override")
                assert.equals(c.saved, live.ViewOverride, c.name .. ": the override is not rewritten")

                local stale = { ViewOverride = HEAL, ViewOverrideToken = 2 }
                DM.db.Windows[1] = stale
                assert.equals(c.want, DM:EffectiveMeterType(1, cfg), c.name .. ": stale override")
                assert.is_nil(stale.ViewOverride, c.name .. ": a stale override still clears")
            end
        end

        local session = _G.Enum.DamageMeterSessionType
        assert.equals("Threat", DM:FormatWindowLabel(THREAT, session.Overall), "no session prefix")
        assert.equals("Threat", DM:FormatWindowLabel(THREAT, session.Current), "current")
    end)
end)

describe("Threat row rules", function()
    local DM
    before_each(function()
        DM = L.loadDMThreat()
    end)

    it("draws the pull line at raw x 100 / scaled, and nothing at 0", function()
        local cases = {
            { raw = 9700, scaled = 97, want = 10000 },
            { raw = 5000, scaled = 50, want = 10000 },
            { raw = 100, scaled = 0, want = nil },
            { raw = 100, scaled = nil, want = nil },
        }
        for _, c in ipairs(cases) do
            assert.equals(c.want, DM.ThreatPullRaw(c.raw, c.scaled))
        end
    end)

    local function names(list)
        local out = {}
        for i = 1, #list do out[i] = list[i].name end
        return table.concat(out, " ")
    end

    it("sorts Aggro edge holder first then by percent, Pull Aggro row by raw with the pull row among them, ties in read order", function()
        local cases = {
            {
                layout = DM.THREAT_EDGE,
                want = "tank a b c",
                list = {
                    { name = "b", holder = false, scaled = 91, raw = 900, order = 1 },
                    { name = "c", holder = false, scaled = 91, raw = 800, order = 2 },
                    { name = "tank", holder = true, scaled = 40, raw = 500, order = 3 },
                    { name = "a", holder = false, scaled = 97, raw = 100, order = 4 },
                },
            },
            {
                layout = DM.THREAT_PULL_ROW,
                want = "b c pull tank",
                list = {
                    { name = "tank", holder = true, scaled = 100, raw = 500, order = 1 },
                    { name = "b", holder = false, scaled = 70, raw = 900, order = 2 },
                    { name = "c", holder = false, scaled = 60, raw = 900, order = 3 },
                    { name = "pull", holder = false, scaled = 100, raw = 700, order = 0 },
                },
            },
        }
        for _, c in ipairs(cases) do
            DM.ThreatSort(c.list, c.layout)
            assert.equals(c.want, names(c.list), c.layout)
        end
    end)

    it("chooses the row's number by layout and role", function()
        local E, P = DM.THREAT_EDGE, DM.THREAT_PULL_ROW
        local cases = {
            { layout = E, holder = true, label = "TANK", pct = 100, raw = "9K", want = "TANK" },
            { layout = E, holder = false, pct = 97, raw = "9K", want = "97%" },
            { layout = P, holder = true, label = "AGGRO", pct = 100, raw = "9K", want = "9K  AGGRO" },
            { layout = P, holder = false, pct = 97, raw = "9K", want = "9K  97%" },
            { layout = P, holder = false, pct = 100, raw = "11K", pull = true, want = "11K" },
        }
        for _, c in ipairs(cases) do
            assert.equals(c.want, DM.ThreatRowText(c.layout, c.holder, c.label, c.pct, c.raw, c.pull))
        end
    end)

    it("rounds once, sets the block by layout, role and group, and labels the holder TANK only on the tank role", function()
        assert.equals(80, DM.ThreatPct(79.6))
        assert.equals(79, DM.ThreatPct(79.4))
        local tiers = { { 79, nil }, { 80, "amber" }, { 94, "amber" }, { 95, "red" }, { 112, "red" } }
        for _, t in ipairs(tiers) do
            assert.equals(t[2], DM.ThreatBlock(t[1]), "tier at " .. t[1])
        end
        local E, P = DM.THREAT_EDGE, DM.THREAT_PULL_ROW
        local cases = {
            { name = "edge, near pulling", layout = E, pct = 97, group = true, block = "red" },
            { name = "edge, far", layout = E, pct = 50, group = true, block = nil },
            { name = "edge, tank", layout = E, holder = true, label = "TANK", pct = 100, group = true, block = nil },
            { name = "edge, aggro in a group", layout = E, holder = true, label = "AGGRO", pct = 100, group = true, block = "red" },
            { name = "edge, aggro solo", layout = E, holder = true, label = "AGGRO", pct = 100, group = false, block = nil },
            { name = "row, near pulling", layout = P, pct = 97, group = true, block = nil },
            { name = "row, tank", layout = P, holder = true, label = "TANK", pct = 100, group = true, block = nil },
            { name = "row, aggro in a group", layout = P, holder = true, label = "AGGRO", pct = 100, group = true, block = "red" },
            { name = "row, aggro solo", layout = P, holder = true, label = "AGGRO", pct = 100, group = false, block = nil },
        }
        for _, c in ipairs(cases) do
            assert.equals(c.block, DM.ThreatDress(c.layout, c.holder == true, c.label, c.pct, c.group), c.name)
        end
        assert.equals("TANK", DM.ThreatHolderLabel("TANK"))
        assert.equals("AGGRO", DM.ThreatHolderLabel("NONE"))
        assert.equals("AGGRO", DM.ThreatHolderLabel(nil))
    end)
end)

describe("Threat warnings", function()
    local DM
    before_each(function()
        DM = L.loadDMThreat()
    end)

    -- Each step: changed, trusted, pct, holder, seat, then the expected fire80, fireLost.
    local function run(name, steps)
        local state = {}
        for i, s in ipairs(steps) do
            local fire80, fireLost = DM.ThreatWarnStep(state, s[1], s[2], s[3], s[4], s[5])
            assert.equals(s[6], fire80, name .. " step " .. i .. ": 80%")
            assert.equals(s[7], fireLost, name .. " step " .. i .. ": lost")
        end
    end

    it("fires the 80% warning once, and rearms below 80 and on a new mob", function()
        run("reaches, stays, falls, returns", {
            { true, false, 50, false, false, false, false },
            { false, true, 80, false, false, true, false },
            { false, true, 90, false, false, false, false },
            { false, true, 79, false, false, false, false },
            { false, true, 85, false, false, true, false },
        })
        run("a new mob rearms above 80", {
            { true, false, 85, false, false, true, false },
            { true, false, 85, false, false, true, false },
        })
        run("a row that stops reading keeps the latch", {
            { true, false, 85, false, false, true, false },
            { false, true, nil, false, false, false, false },
            { false, true, 85, false, false, false, false },
            { false, true, 70, false, false, false, false },
            { false, true, 85, false, false, true, false },
        })
        run("a tank seat skips it", {
            { true, false, 95, false, true, false, false },
        })
        run("holding aggro holds it back, and does not rearm it", {
            { true, false, 85, false, false, true, false },
            { false, true, 100, true, false, false, false },
            { false, true, 100, false, false, false, false },
        })
        run("falling below 80 while holding does not rearm", {
            { true, false, 85, false, false, true, false },
            { false, true, 70, true, false, false, false },
            { false, true, 85, false, false, false, false },
        })
        run("reaching 80 while holding fires when the hold ends", {
            { true, false, 100, true, false, false, false },
            { false, true, 100, false, false, true, false },
        })

        -- A gap, no mob or a secret read proves no new climb, so the latch holds.
        -- The last plain GUID outlives a gap and no mob; a secret read forgets it.
        local state, prev = {}, {}
        local seq = {
            { guid = "A", token = "boss1", pct = 85, fire = true },
            { gap = true, guid = "A", token = "boss1", pct = 85, fire = false },
            { gap = true, guid = "B", token = "boss1", pct = 85, fire = true },
            { fire = false },
            { guid = "B", token = "boss1", pct = 85, fire = false },
            { fire = false },
            { guid = "C", token = "boss1", pct = 85, fire = true },
            { token = "boss1", pct = 85, fire = false },
            { token = "boss1", pct = 70, fire = false },
            { token = "boss1", pct = 85, fire = true },
        }
        for i, s in ipairs(seq) do
            if s.gap then DM.ThreatWarnGap(state, prev) end
            local changed, trusted = DM.ThreatMobChange(prev, s.guid, 1, s.token)
            local fire80 = DM.ThreatWarnStep(state, changed, trusted, s.pct, false, false)
            assert.equals(s.fire, fire80, "latch through doubt, step " .. i)
        end
    end)

    it("fires the lost-aggro sound once, only for a tank seat, on the same trusted mob", function()
        run("held, then not", {
            { true, false, 100, true, true, false, false },
            { false, true, 90, false, true, false, true },
            { false, true, 90, false, true, false, false },
        })
        run("holding again rearms", {
            { true, false, 100, true, true, false, false },
            { false, true, 90, false, true, false, true },
            { false, true, 100, true, true, false, false },
            { false, true, 90, false, true, false, true },
        })
        run("not a tank seat", {
            { true, false, 100, true, false, false, false },
            { false, true, 60, false, false, false, false },
        })
        run("the row vanishes", {
            { true, false, 100, true, true, false, false },
            { false, true, nil, false, true, false, false },
            { false, true, 60, false, true, false, false },
        })
        run("a new mob", {
            { true, false, 100, true, true, false, false },
            { true, false, 60, false, true, false, false },
        })
        run("an untrusted token", {
            { true, false, 100, true, true, false, false },
            { false, false, 60, false, true, false, false },
            { false, true, 60, false, true, false, false },
        })

        local state, prev = {}, {}
        DM.ThreatWarnStep(state, false, true, 100, true, true)
        DM.ThreatWarnGap(state, prev)
        local _, lost = DM.ThreatWarnStep(state, false, true, 90, false, true)
        assert.is_false(lost, "a gap drops the held state")
    end)

    it("finds a new mob only by two plain GUIDs, and trusts a secret one only on an unmoved target", function()
        local cases = {
            { name = "first read", prev = {}, guid = "A", gen = 1, token = "target", changed = false, trusted = false },
            { name = "secret after plain, same target", prev = { guid = "A", gen = 1, token = "target" }, gen = 1, token = "target", changed = false, trusted = true },
            { name = "secret, boss slot kept, target moved", prev = { gen = 1, token = "boss1" }, gen = 2, token = "boss1", changed = false, trusted = false },
            { name = "secret, friendly target moved", prev = { gen = 1, token = "targettarget" }, gen = 2, token = "targettarget", changed = false, trusted = false },
            { name = "plain after secret, target moved", prev = { gen = 1, token = "target" }, guid = "A", gen = 2, token = "target", changed = false, trusted = false },
            { name = "same plain GUID, derived token", prev = { guid = "A", gen = 1, token = "targettarget" }, guid = "A", gen = 2, token = "targettarget", changed = false, trusted = true },
            { name = "new plain GUID", prev = { guid = "A", gen = 1, token = "target" }, guid = "B", gen = 1, token = "target", changed = true, trusted = false },
            { name = "secret, same target", prev = { gen = 1, token = "target" }, gen = 1, token = "target", changed = false, trusted = true },
            { name = "secret, same boss slot", prev = { gen = 1, token = "boss2" }, gen = 1, token = "boss2", changed = false, trusted = false },
            { name = "plain, same boss", prev = { guid = "A", gen = 1, token = "boss2" }, guid = "A", gen = 1, token = "boss2", changed = false, trusted = true },
            { name = "secret, target changed", prev = { gen = 1, token = "target" }, gen = 2, token = "target", changed = false, trusted = false },
            { name = "secret, token changed", prev = { gen = 1, token = "target" }, gen = 1, token = "boss1", changed = false, trusted = false },
            { name = "secret, derived token", prev = { gen = 1, token = "targettarget" }, gen = 1, token = "targettarget", changed = false, trusted = false },
            { name = "plain after secret", prev = { gen = 1, token = "target" }, guid = "A", gen = 1, token = "target", changed = false, trusted = true },
        }
        for _, c in ipairs(cases) do
            local changed, trusted = DM.ThreatMobChange(c.prev, c.guid, c.gen, c.token)
            assert.equals(c.changed, changed, c.name .. ": changed")
            assert.equals(c.trusted, trusted, c.name .. ": trusted")
            assert.equals(c.token, c.prev.token, c.name .. ": remembers the token")
        end

        -- Secret GUIDs at 85% throughout: the warning plays once, however the
        -- generation and the token move, together or apart.
        local prev, state = {}, {}
        local steps = {
            { token = "boss1", gen = 1, fire = true },
            { token = "boss1", gen = 2, fire = false },
            { token = "target", gen = 3, fire = false },
            { token = "target", gen = 4, fire = false },
            { token = "targettarget", gen = 4, fire = false },
            { token = "targettarget", gen = 5, fire = false },
            { token = "boss1", gen = 5, fire = false },
        }
        for i, s in ipairs(steps) do
            local changed, trusted = DM.ThreatMobChange(prev, nil, s.gen, s.token)
            local fire80 = DM.ThreatWarnStep(state, changed, trusted, 85, false, false)
            assert.equals(s.fire, fire80, "secret identity, step " .. i)
        end
    end)
end)

describe("Threat mob order", function()
    it("takes target, a friendly target's target, then the first boss", function()
        local DM = L.loadDMThreat()
        local cases = {
            { name = "attackable target", on = { target = true, boss1 = true }, want = "target" },
            { name = "a dead or unattackable target falls through", on = { boss2 = true }, want = "boss2" },
            { name = "friendly target's target", friendly = true, on = { targettarget = true, boss1 = true }, want = "targettarget" },
            { name = "a hostile target's target is not used", on = { targettarget = true }, want = nil },
            { name = "a friendly target with an unattackable target falls through", friendly = true, on = { boss1 = true }, want = "boss1" },
            { name = "first attackable boss", on = { boss3 = true, boss5 = true }, want = "boss3" },
            { name = "nothing attackable", on = {}, want = nil },
        }
        for _, c in ipairs(cases) do
            local mob = DM.ThreatPickMob(
                function(unit) return c.on[unit] == true end,
                function() return c.friendly == true end)
            assert.equals(c.want, mob, c.name)
        end
    end)
end)

describe("Threat sound gap", function()
    it("plays once per gap for each sound, again after the gap, and skips no key, None and an unknown sound", function()
        local timers = {}
        local DM, KE = L.loadDMThreat({ C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end } })
        local plays = 0
        local savedPlay = _G.PlaySoundFile
        finally(function() _G.PlaySoundFile = savedPlay end)
        _G.PlaySoundFile = function() plays = plays + 1 end
        KE.LSM = { Fetch = function(_, _, key) return key ~= "Missing" and ("path/" .. key) or nil end }
        local steps = {
            { name = "no key", plays = 0 },
            { name = "None", key = "None", plays = 0 },
            { name = "unknown sound", key = "Missing", plays = 0 },
            { name = "first play", key = "Aggro", plays = 1 },
            { name = "inside the gap", key = "Aggro", plays = 1 },
            { name = "another sound", key = "Other", plays = 2 },
            { name = "after the gap", key = "Aggro", expire = true, plays = 3 },
        }
        for _, s in ipairs(steps) do
            if s.expire then
                for i = #timers, 1, -1 do
                    timers[i]()
                    timers[i] = nil
                end
            end
            DM:PlayThreatSound(s.key)
            assert.equals(s.plays, plays, s.name)
        end
    end)
end)

describe("Threat refusals", function()
    it("refuses a click, a hover, a hidden window's read, a disabled module's read and a Threat paint of another view, and goes on otherwise", function()
        local helpers = require("dev.spec._helpers")
        for _, threat in ipairs({ true, false }) do
            local DM, KE = L.loadDMClock()
            helpers.loadModule("Modules/Skinning/DamageMeter/Detail.lua", KE)
            DM.HideHoverTip = function() end
            DM.EnsureHoverTip = function() end
            DM.ResolveWindowConfig = function() return {} end
            DM.EffectiveMeterType = function() return threat and DM.THREAT_TYPE or "other" end
            -- Both paths ask this right after the guard, ahead of any frame work.
            DM.DetailCombatActive = function() error("past the guard") end
            local clicked, clickResult = pcall(DM.OpenDetail, DM, { win = { idx = 1 } }, "LeftButton")
            assert.equals(threat, clicked, "click: only another view reaches the gate")
            local hovered, hoverResult = pcall(DM.PopulateHoverTip, DM, { idx = 1 }, {}, true)
            assert.equals(threat, hovered, "hover: only another view reaches the gate")
            if threat then
                assert.is_false(hoverResult, "hover: no tip")
            else
                assert.truthy(tostring(clickResult):find("past the guard", 1, true), "click: stopped by the gate, no other error")
                assert.truthy(tostring(hoverResult):find("past the guard", 1, true), "hover: stopped by the gate, no other error")
            end
        end

        local DM = L.loadDMClock()
        local builds, visible = 0, false
        DM.GetSession = function()
            builds = builds + 1
            return {}
        end
        local W = { frame = { IsVisible = function() return visible end } }
        assert.is_nil(DM:ResolveRenderSession(W, {}, DM.THREAT_TYPE), "hidden: no session")
        assert.equals(0, builds, "hidden: no read")
        visible = true
        assert.is_table(DM:ResolveRenderSession(W, {}, DM.THREAT_TYPE), "visible: a session")
        assert.equals(1, builds, "visible: one read")

        local queued = {}
        local TM = L.loadDMThreat({ C_Timer = { After = function(_, fn) queued[#queued + 1] = fn end } })
        local function window(idx, view, shown)
            return { idx = idx, view = view, _isThreat = true, frame = { IsVisible = function() return shown end } }
        end
        TM.enabled = true
        TM.windows_rt = {
            window(1, TM.THREAT_TYPE, true),
            window(2, "expired override", true),
            window(3, TM.THREAT_TYPE, false),
        }
        TM.ResolveWindowConfig = function() return {} end
        TM.EffectiveMeterType = function(_, idx) return TM.windows_rt[idx].view end
        local painted = {}
        TM.RenderWindowAndDetail = function(_, win) painted[#painted + 1] = win.idx end
        TM:OnThreatTargetChanged()
        TM:RequestThreatPaint()
        assert.equals(1, #queued, "paint: requests fold to one")
        queued[1]()
        assert.same({ 1 }, painted, "paint: only a visible window still on Threat")

        TM.enabled = false
        TM.db = { Threat = {} }
        assert.is_nil(TM:ThreatSession(), "disabled: no read")
    end)
end)
