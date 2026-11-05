-- ╔══════════════════════════════════════════════════════════╗
-- ║  GUI-RunSummary.lua                                      ║
-- ║  GUI: Run Summary                                        ║
-- ║  Purpose: Configuration panel for the RunSummary module. ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = KitnEssentials:GetNamespace()
local GUIFrame = KE.GUIFrame
local Theme    = KE.Theme

GUIFrame:RegisterContent("RunSummary", function(scrollChild, yOffset)
    local db = KE.db and KE.db.profile.Dungeons.RunSummary
    if not db then return yOffset end

    local manager = GUIFrame:CreateWidgetStateManager()

    local function GetModule()
        return KitnEssentials and KitnEssentials:GetModule("RunSummary", true)
    end

    local function ApplySettings()
        local mod = GetModule()
        if mod and mod.ApplySettings and mod:IsEnabled() then mod:ApplySettings() end
    end

    local function ApplyModuleState(enabled)
        if not KitnEssentials then return end
        local mod = GetModule()
        if not mod then return end
        mod.db.Enabled = enabled
        if enabled then
            KitnEssentials:EnableModule("RunSummary")
        else
            KitnEssentials:DisableModule("RunSummary")
        end
    end

    local function Pick(label, key, tooltip)
        return {
            label = label,
            config = {
                value = db[key] == true,
                tooltip = tooltip,
                callback = function(checked)
                    db[key] = checked
                    ApplySettings()
                end,
            },
        }
    end

    local function SwitchRow(card, label, value, callback)
        local row = GUIFrame:CreateRow(card.content, Theme.rowHeight)
        local box = GUIFrame:CreateCheckbox(row, label, { value = value, callback = callback })
        row:AddWidget(box, 1)
        card:AddRow(row, Theme.rowHeight, 0)
        return box
    end

    ----------------------------------------------------------------
    -- Card 1: Run Summary
    ----------------------------------------------------------------
    local card1 = GUIFrame:CreateCard(scrollChild, "Run Summary", yOffset)
    card1:AddHeaderToggle(db.Enabled == true, function(checked)
        db.Enabled = checked
        ApplyModuleState(checked)
    end)
    card1:AddLabel("Keeps a record of every dungeon or raid visit and boss kill on this character and compares " ..
        "each run with your earlier ones. Prints a line when you leave, with an optional timer and a window " ..
        "for looking things up later. Saved data stays when this is off.")
    if db.Enabled ~= true then return card1:GetNextOffset() end

    local openRow = GUIFrame:CreateRow(card1.content, 37)
    local openButton = GUIFrame:CreateButton(openRow, "Open Run Summary", {
        height = 28,
        callback = function()
            local mod = GetModule()
            if mod and mod:IsEnabled() then mod:OpenWindow() end
        end,
    })
    openRow:AddWidget(openButton, 0.5, nil, 0, -6)
    card1:AddRow(openRow, 37, 0)
    yOffset = card1:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 2: Leave Line
    ----------------------------------------------------------------
    local card2 = GUIFrame:CreateCard(scrollChild, "Leave Line", yOffset)
    manager:Register(card2, "all")
    manager:Register(SwitchRow(card2, "Leave Line", db.LeaveLine == true, function(checked)
        db.LeaveLine = checked
        manager:UpdateAll(true)
    end), "all")
    card2:AddSeparator()
    manager:RegisterGroup(card2:AddCheckboxGrid({
        Pick("Time", "LeaveTime"),
        Pick("Gap to Best", "LeaveBest"),
        Pick("Bosses", "LeaveBosses"),
        Pick("Wipes", "LeaveWipes"),
        Pick("Deaths", "LeaveDeaths"),
        Pick("XP", "LeaveXP"),
        Pick("Level", "LeaveLevel"),
        Pick("Coins", "LeaveCoins"),
        Pick("Reputation", "LeaveRep"),
        Pick("Runs to Next Level", "LeaveRunsToLevel"),
        Pick("Best Item", "LeaveItem"),
        Pick("Raids", "LeaveRaids", "Print the line when leaving a raid too. Kills in raids always record."),
        Pick("Auto-Post", "AutoPost", "Send the line to group chat when you leave a dungeon in a group. Never guild, never raid."),
    }, { isLast = true }), "leave")
    manager:SetCondition("leave", function() return db.LeaveLine == true end)
    yOffset = card2:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 3: Other Chat Lines
    ----------------------------------------------------------------
    local card3 = GUIFrame:CreateCard(scrollChild, "Other Chat Lines", yOffset)
    manager:Register(card3, "all")
    manager:RegisterGroup(card3:AddCheckboxGrid({
        Pick("Enter Line", "EnterLine"),
        Pick("First Kills", "FirstKillLine"),
        Pick("New Records", "RecordLine"),
        Pick("Every Kill", "EveryKillLine"),
        Pick("Hour Warning", "HourWarning", "Warns once at 9 of 10 new instances this hour."),
    }, { isLast = true }), "all")
    yOffset = card3:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 4: Run Timer
    ----------------------------------------------------------------
    local card4 = GUIFrame:CreateCard(scrollChild, "Run Timer", yOffset)
    manager:Register(card4, "all")
    manager:Register(SwitchRow(card4, "Show Timer", db.TimerEnabled == true, function(checked)
        local mod = GetModule()
        if mod then
            mod:SetTimerEnabled(checked)
        else
            db.TimerEnabled = checked
        end
        manager:UpdateAll(true)
    end), "all")
    card4:AddNote("Click its title to collapse it. Move it with " .. KE:Gold("/kes edit") .. ".")
    yOffset = card4:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 5: Sharing
    ----------------------------------------------------------------
    local mod = GetModule()
    if mod and (mod.SetShareBoard or mod.SetSharePace) then
        local card5 = GUIFrame:CreateCard(scrollChild, "Sharing", yOffset)
        manager:Register(card5, "all")
        if mod.SetShareBoard then
            manager:Register(SwitchRow(card5, "Guild Board", db.ShareBoard == true, function(checked)
                mod:SetShareBoard(checked)
            end), "all")
        end
        if mod.SetSharePace then
            manager:Register(SwitchRow(card5, "Live Pace", db.SharePace == true, function(checked)
                mod:SetSharePace(checked)
            end), "all")
        end
        card5:AddNote("Rows are what each player reported. Only your best, deaths, level and class, and boss names, times and pace are sent.")
        yOffset = card5:GetNextOffset()
    end

    ----------------------------------------------------------------
    -- Card 6: Saved Data
    ----------------------------------------------------------------
    local card6 = GUIFrame:CreateCard(scrollChild, "Saved Data", yOffset)
    manager:Register(card6, "all")
    card6:AddLabel("Keeps the latest 80 runs and 10 kills per boss on this character, about 85 KB. " ..
        "Clear History deletes this character's runs, kills and bests and the account's guild board. " ..
        "The hour count stays, and other characters keep theirs.")
    local clearRow = GUIFrame:CreateRow(card6.content, 37)
    local clearButton = GUIFrame:CreateButton(clearRow, "Clear History", {
        height = 28,
        callback = function()
            KE:CreatePrompt("Clear History", "Delete this character's runs, kills and bests, and the account's guild board?",
                false, nil, false, nil, nil, nil, nil,
                function()
                    local target = GetModule()
                    if target and target:IsEnabled() then target:ClearHistory() end
                end, nil, "Clear", "Cancel")
        end,
    })
    clearRow:AddWidget(clearButton, 0.5, nil, 0, -6)
    card6:AddRow(clearRow, 37, 0)
    manager:Register(clearButton, "all")
    yOffset = card6:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 7: Position Settings
    ----------------------------------------------------------------
    local cardPos, posOffset = GUIFrame:CreatePositionCard(scrollChild, yOffset, {
        db = db,
        dbKeys = {
            anchorFrameType = "anchorFrameType",
            anchorFrameFrame = "ParentFrame",
            selfPoint = "AnchorFrom",
            anchorPoint = "AnchorTo",
            xOffset = "XOffset",
            yOffset = "YOffset",
            strata = "Strata",
        },
        positionTable = db.Position,
        showStrata = true,
        onChangeCallback = ApplySettings,
    })
    if cardPos.positionWidgets then manager:RegisterGroup(cardPos.positionWidgets, "timer") end
    manager:Register(cardPos, "timer")
    manager:SetCondition("timer", function() return db.TimerEnabled == true end)
    yOffset = posOffset

    manager:UpdateAll(true)
    return yOffset
end)
