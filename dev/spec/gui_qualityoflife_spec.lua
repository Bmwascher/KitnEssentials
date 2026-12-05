-- Two pages moved their contents behind tab strips. A strip
-- declares ids; a sibling file registers builders for them. Nothing else checks
-- that the two lists agree, and a mismatch renders a blank page in game rather
-- than failing anywhere.
local helpers = require("dev.spec._helpers")

describe("tabbed pages: declared ids resolve to builders", function()
    local KE, GUIFrame

    before_each(function()
        GUIFrame = {
            registeredContent = {},
            tabStrips = {},
            RegisterContent = function(self, id, fn) self.registeredContent[id] = fn end,
            RegisterTabbedContent = function(self, id, tabs) self.tabStrips[id] = tabs end,
        }

        KE = {
            GUIFrame = GUIFrame,
            Theme = {},
            db = { profile = {} },
        }

        helpers.loadModule("KitnEssentials_Options/QoL/QualityOfLife/GUI-SpellAlerts.lua", KE)
        helpers.loadModule("KitnEssentials_Options/QoL/QualityOfLife/GUI-MoveFrames.lua", KE)
        helpers.loadModule("KitnEssentials_Options/QoL/QualityOfLife/GUI-CopyAnything.lua", KE)
        helpers.loadModule("KitnEssentials_Options/QoL/QualityOfLife/GUI-SlashCommands.lua", KE)
        helpers.loadModule("KitnEssentials_Options/QoL/QualityOfLife/GUI-GreatVaultAlert.lua", KE)
        helpers.loadModule("KitnEssentials_Options/QoL/QualityOfLife/GUI-WorldHighlights.lua", KE)
        helpers.loadModule("KitnEssentials_Options/QoL/QualityOfLife/GUI-RareAlert.lua", KE)
        helpers.loadModule("KitnEssentials_Options/DungeonTools/KeystoneHelper/GUI-GroupFinderPanel.lua", KE)
        helpers.loadModule("KitnEssentials_Options/DungeonTools/KeystoneHelper/GUI-LFGQuickCreate.lua", KE)
        helpers.loadModule("KitnEssentials_Options/DungeonTools/KeystoneHelper/GUI-LFGReminder.lua", KE)
        helpers.loadModule("KitnEssentials_Options/DungeonTools/KeystoneHelper/GUI-KeystoneHelper.lua", KE)
        helpers.loadModule("KitnEssentials_Options/QoL/QualityOfLife/GUI-QualityOfLife.lua", KE)
    end)

    local function strip(id)
        local tabs = GUIFrame.tabStrips[id]
        assert.is_not_nil(tabs, "no tab strip registered for " .. id)
        return type(tabs) == "function" and tabs() or tabs
    end

    it("gives Keystone Helper three tabs, each with a builder", function()
        local tabs = strip("KeystoneHelper")
        assert.equals(3, #tabs)
        for _, tab in ipairs(tabs) do
            assert.is_function(GUIFrame.registeredContent[tab.id],
                "no builder registered for declared tab id " .. tab.id)
        end
    end)

    it("gives every Quality of Life tab a builder", function()
        local tabs = strip("QualityOfLife")
        for _, tab in ipairs(tabs) do
            assert.is_function(GUIFrame.registeredContent[tab.id],
                "no builder registered for declared tab id " .. tab.id)
        end
    end)
end)
