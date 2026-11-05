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
