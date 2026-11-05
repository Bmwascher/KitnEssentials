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
