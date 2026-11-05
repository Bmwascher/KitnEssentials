-- ╔══════════════════════════════════════════════════════════╗
-- ║  GUI-WaypointPin.lua                                     ║
-- ║  GUI: Waypoint Pin                                       ║
-- ║  Purpose: Configuration panel for the WaypointPin        ║
-- ║  module.                                                 ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = KitnEssentials:GetNamespace()
local GUIFrame = KE.GUIFrame
local Theme = KE.Theme

local function GetModule()
    return KitnEssentials:GetModule("WaypointPin", true)
end

GUIFrame:RegisterContent("WaypointPin", function(scrollChild, yOffset)
    local db = KE.db and KE.db.profile.WaypointPin
    if not db then
        local errorCard = GUIFrame:CreateCard(scrollChild, "Error", yOffset)
        errorCard:AddLabel("Database not available")
        return errorCard:GetNextOffset()
    end

    local mod = GetModule()
    local manager = GUIFrame:CreateWidgetStateManager()

    local function ApplySettings()
        if mod and mod.ApplySettings then mod:ApplySettings() end
    end

    local function ApplyPosition()
        if mod and mod.ApplyPosition then mod:ApplyPosition() end
    end

    local function ApplyModuleState(enabled)
        if not mod then return end
        mod.db.Enabled = enabled
        if enabled then
            KitnEssentials:EnableModule("WaypointPin")
        else
            KitnEssentials:DisableModule("WaypointPin")
        end
    end

    local function RefreshStates()
        manager:UpdateAll(db.Enabled ~= false)
    end

    local function Setter(key)
        return function(value)
            db[key] = value
            ApplySettings()
            RefreshStates()
        end
    end

    local function AddSeparator(card)
        local row = GUIFrame:CreateRow(card.content, Theme.rowHeightSeparator)
        local separator = GUIFrame:CreateSeparator(row)
        row:AddWidget(separator, 1)
        manager:Register(separator, "all")
        card:AddRow(row, Theme.rowHeightSeparator)
    end

    manager:SetCondition("locked", function() return false end)
    manager:SetCondition("rxpLoaded", function() return C_AddOns.IsAddOnLoaded("RXPGuides") end)
    manager:SetCondition("tomtomLoaded", function() return C_AddOns.IsAddOnLoaded("TomTom") end)
    manager:SetCondition("card", function() return db.ShowCard == true end)
    manager:SetCondition("trip", function() return db.ShowCard == true and db.BoxStyle ~= "bare" end)

    ----------------------------------------------------------------
    -- Card 1: Enable
    ----------------------------------------------------------------
    local card1 = GUIFrame:CreateCard(scrollChild, "Waypoint Pin", yOffset)
    card1:AddHeaderToggle(db.Enabled ~= false, function(checked)
        db.Enabled = checked
        ApplyModuleState(checked)
    end)

    card1:AddLabel("Marks the spot you are heading to in the world, with its name, its distance and about " ..
        "how long the trip will take. Off screen it keeps the distance and points the way.")
    card1:AddLabel("Follows what the game tracks: a quest, a map pin, your corpse. Clear it from the " ..
        "Navigator Bar or the world map.")
    local insideLine = mod and mod.INSTANCES_SUPPORTED
        and "Hides inside dungeons and raids unless you turn that on below. If "
        or "Hides inside dungeons and raids. If "
    card1:AddLabel(insideLine .. KE:Gold("WaypointUI") .. " is on, KitnEssentials asks which one to keep.")

    if db.Enabled == false then return card1:GetNextOffset() end

    local previewRow = GUIFrame:CreateRow(card1.content, Theme.rowHeightLast)
    local previewDrop = GUIFrame:CreateDropdown(previewRow, "Preview", {
        options = {
            { key = "Off", text = "Off" },
            { key = "On Screen", text = "On Screen" },
            { key = "Off Screen", text = "Off Screen" },
            { key = "Arrived", text = "Arrived" },
        },
        value = mod and mod.previewState or "Off",
        callback = function(key)
            if mod then mod:SetPreviewState(key) end
        end,
    })
    previewRow:AddWidget(previewDrop, 1)
    manager:Register(previewDrop, "all")
    card1:AddRow(previewRow, Theme.rowHeightLast, 0)
    yOffset = card1:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 2: Show In
    ----------------------------------------------------------------
    local showCard = GUIFrame:CreateCard(scrollChild, "Show In", yOffset)
    manager:Register(showCard, "all")

    local showCells = {
        { label = "Open World", config = { value = true, disabled = true } },
    }
    if mod and mod.INSTANCES_SUPPORTED then
        showCells[2] = {
            label = "Dungeons and Raids",
            config = { value = db.ShowInInstances == true, callback = Setter("ShowInInstances") },
        }
    end
    local showWidgets = showCard:AddCheckboxGrid(showCells)
    manager:Register(showWidgets[1], "locked")
    if showWidgets[2] then manager:Register(showWidgets[2], "all") end
    AddSeparator(showCard)

    local combatRow = GUIFrame:CreateRow(showCard.content, Theme.rowHeightLast)
    local combatDrop = GUIFrame:CreateDropdown(combatRow, "In Combat", {
        options = {
            { key = "fade", text = "Fade to 40%" },
            { key = "full", text = "Stay Full" },
            { key = "hide", text = "Hide" },
        },
        value = db.InCombat or "fade",
        callback = Setter("InCombat"),
    })
    combatRow:AddWidget(combatDrop, 1)
    manager:Register(combatDrop, "all")
    showCard:AddRow(combatRow, Theme.rowHeightLast, 0)
    yOffset = showCard:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 3: Follows
    ----------------------------------------------------------------
    local followCard = GUIFrame:CreateCard(scrollChild, "Follows", yOffset)
    manager:Register(followCard, "all")

    local function FollowCell(label, key)
        return { label = label, config = { value = db[key] == true, callback = Setter(key) } }
    end
    local followWidgets = followCard:AddCheckboxGrid({
        FollowCell("Quests", "FollowQuests"),
        FollowCell("Map Pins", "FollowMapPins"),
        FollowCell("Your Corpse", "FollowCorpse"),
        FollowCell("Other Waypoints", "FollowOther"),
        FollowCell(KE:Gold("RestedXP") .. " Guide", "FollowRestedXP"),
        FollowCell(KE:Gold("TomTom") .. " Arrow", "FollowTomTom"),
    })
    for i = 1, 4 do manager:Register(followWidgets[i], "all") end
    manager:Register(followWidgets[5], "rxpLoaded")
    manager:Register(followWidgets[6], "tomtomLoaded")
    AddSeparator(followCard)

    local followRow = GUIFrame:CreateRow(followCard.content, Theme.rowHeightLast)
    local trackCheck = GUIFrame:CreateCheckbox(followRow, "Track Map Pins When the Map Closes", {
        value = db.TrackOnMapClose == true,
        callback = Setter("TrackOnMapClose"),
        tooltip = "A map pin placed while the map is open and nothing tracks it is tracked when the map closes, taking tracking from a quest.",
    })
    followRow:AddWidget(trackCheck, 1 / 2)
    manager:Register(trackCheck, "all")
    local hideCheck = GUIFrame:CreateCheckbox(followRow, "Hide the Game's Marker", {
        value = db.HideGameMarker == true,
        callback = Setter("HideGameMarker"),
        tooltip = "While the pin shows, hides the game's own icon and distance and tints its off-screen arrow.",
    })
    followRow:AddWidget(hideCheck, 1 / 2)
    manager:Register(hideCheck, "all")
    followCard:AddRow(followRow, Theme.rowHeightLast, 0)
    yOffset = followCard:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 4: Navigator Bar
    ----------------------------------------------------------------
    local barCard = GUIFrame:CreateCard(scrollChild, "Navigator Bar", yOffset)
    manager:Register(barCard, "all")
    local barRow = GUIFrame:CreateRow(barCard.content, Theme.rowHeightLast)
    local barCheck = GUIFrame:CreateCheckbox(barRow, "Show the Navigator Bar", {
        value = db.NavBar == true,
        callback = Setter("NavBar"),
    })
    barRow:AddWidget(barCheck, 1)
    manager:Register(barCheck, "all")
    barCard:AddRow(barRow, Theme.rowHeightLast, 0)
    yOffset = barCard:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 5: Display Settings
    ----------------------------------------------------------------
    local displayCard = GUIFrame:CreateCard(scrollChild, "Display Settings", yOffset)
    manager:Register(displayCard, "all")

    local styleRow = GUIFrame:CreateRow(displayCard.content, Theme.rowHeight)
    local styleDrop = GUIFrame:CreateDropdown(styleRow, "Info Box Style", {
        options = {
            { key = "ribbon", text = "Ribbon" },
            { key = "brackets", text = "Brackets" },
            { key = "bare", text = "Bare" },
        },
        value = db.BoxStyle or "ribbon",
        callback = Setter("BoxStyle"),
    })
    styleRow:AddWidget(styleDrop, 1 / 2)
    manager:Register(styleDrop, "all")
    local objectivesDrop = GUIFrame:CreateDropdown(styleRow, "Quest Objectives", {
        options = {
            { key = "near", text = "Near the Spot" },
            { key = "always", text = "Always" },
            { key = "off", text = "Off" },
        },
        value = db.Objectives or "near",
        callback = Setter("Objectives"),
    })
    styleRow:AddWidget(objectivesDrop, 1 / 2)
    manager:Register(objectivesDrop, "all")
    displayCard:AddRow(styleRow, Theme.rowHeight)

    local shapeRow = GUIFrame:CreateRow(displayCard.content, Theme.rowHeight)
    local shapeDrop = GUIFrame:CreateDropdown(shapeRow, "Pin Shape", {
        options = {
            { key = "hex", text = "Hex" },
            { key = "diamond", text = "Diamond" },
            { key = "dot", text = "Dot" },
        },
        value = db.Shape or "hex",
        callback = Setter("Shape"),
    })
    shapeRow:AddWidget(shapeDrop, 1 / 2)
    manager:Register(shapeDrop, "all")
    local sizeSlider = GUIFrame:CreateSlider(shapeRow, "Pin Size", {
        min = 0.5, max = 2, step = 0.05, isPercent = true,
        value = db.PinSize or 1,
        callback = Setter("PinSize"),
    })
    shapeRow:AddWidget(sizeSlider, 1 / 2)
    manager:Register(sizeSlider, "all")
    displayCard:AddRow(shapeRow, Theme.rowHeight)
    AddSeparator(displayCard)

    local displayWidgets = displayCard:AddCheckboxGrid({
        FollowCell("Name and Distance", "ShowCard"),
        FollowCell("Travel Time", "ShowTime"),
        FollowCell("Line to the Ground", "GroundLine"),
        FollowCell("Trip Line", "TripLine"),
        FollowCell("Downward Arrows", "DownArrows"),
    })
    manager:Register(displayWidgets[1], "all")
    manager:Register(displayWidgets[2], "card")
    manager:Register(displayWidgets[3], "all")
    manager:Register(displayWidgets[4], "trip")
    manager:Register(displayWidgets[5], "all")
    AddSeparator(displayCard)

    local rangeRow = GUIFrame:CreateRow(displayCard.content, Theme.rowHeightLast)
    local fadeSlider = GUIFrame:CreateSlider(rangeRow, "Fade Up Close", {
        min = 0, max = 100, step = 5,
        value = db.FadeNear or 40,
        callback = Setter("FadeNear"),
    })
    rangeRow:AddWidget(fadeSlider, 1 / 2)
    manager:Register(fadeSlider, "all")
    local arrivalSlider = GUIFrame:CreateSlider(rangeRow, "Arrival Distance", {
        min = 5, max = 100, step = 5,
        value = db.ArrivalDistance or 5,
        callback = Setter("ArrivalDistance"),
    })
    rangeRow:AddWidget(arrivalSlider, 1 / 2)
    manager:Register(arrivalSlider, "all")
    displayCard:AddRow(rangeRow, Theme.rowHeightLast, 0)
    yOffset = displayCard:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 6: Position
    ----------------------------------------------------------------
    local posCard, posOffset = GUIFrame:CreatePositionCard(scrollChild, yOffset, {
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
        showAnchorFrameType = true,
        showStrata = true,
        onChangeCallback = ApplyPosition,
        title = "Navigator Bar Position",
    })
    if posCard.positionWidgets then
        manager:RegisterGroup(posCard.positionWidgets, "all")
    end
    manager:Register(posCard, "all")
    yOffset = posOffset

    ----------------------------------------------------------------
    -- Card 7: Font Settings
    ----------------------------------------------------------------
    local fontCard, fontOffset, fontWidgets = GUIFrame:CreateFontSettingsCard(scrollChild, yOffset, {
        db = db,
        dbKeys = {
            fontFace = "FontFace",
            fontOutline = "FontOutline",
        },
        showSize = false,
        onChangeCallback = ApplySettings,
    })
    manager:Register(fontCard, "all")
    if fontWidgets then
        manager:RegisterGroup(fontWidgets, "all")
    end
    yOffset = fontOffset

    ----------------------------------------------------------------
    -- Card 8: Colors
    ----------------------------------------------------------------
    manager:SetCondition("customColor", function() return db.ColorMode == "custom" end)
    yOffset = GUIFrame:CreateColorsCard(scrollChild, yOffset, {
        db = db,
        manager = manager,
        onChange = ApplySettings,
        colorMode = { key = "ColorMode", onChange = RefreshStates },
        colors = {
            { label = "Pin and Distance", key = "Color", default = { 1, 0, 0.549, 1 }, group = "customColor" },
        },
    })

    ----------------------------------------------------------------
    -- Card 9: Backdrop
    ----------------------------------------------------------------
    local backdropCard = GUIFrame:CreateCard(scrollChild, "Backdrop", yOffset)
    manager:Register(backdropCard, "all")
    local backdropRow = GUIFrame:CreateRow(backdropCard.content, Theme.rowHeightLast)
    local alphaSlider = GUIFrame:CreateSlider(backdropRow, "Card Background", {
        min = 0, max = 1, step = 0.05, isPercent = true,
        value = db.CardAlpha or 0.85,
        callback = Setter("CardAlpha"),
    })
    backdropRow:AddWidget(alphaSlider, 1)
    manager:Register(alphaSlider, "all")
    backdropCard:AddRow(backdropRow, Theme.rowHeightLast, 0)
    yOffset = backdropCard:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 10: Sound
    ----------------------------------------------------------------
    local soundCard = GUIFrame:CreateCard(scrollChild, "Sound", yOffset)
    manager:Register(soundCard, "all")
    local soundRow = GUIFrame:CreateRow(soundCard.content, Theme.rowHeightLast)
    local soundDrop = GUIFrame:CreateDropdown(soundRow, "Arrival Sound", {
        options = GUIFrame.BuildSoundOptions(),
        value = db.ArrivalSound or "None",
        searchable = true,
        callback = function(key)
            db.ArrivalSound = key
            local path = key ~= "None" and KE.LSM and KE.LSM:Fetch("sound", key, true)
            if path then PlaySoundFile(path, "Master") end
            ApplySettings()
        end,
    })
    soundRow:AddWidget(soundDrop, 1)
    manager:Register(soundDrop, "all")
    soundCard:AddRow(soundRow, Theme.rowHeightLast, 0)
    yOffset = soundCard:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 11: Reset
    ----------------------------------------------------------------
    local resetCard = GUIFrame:CreateCard(scrollChild, "Reset", yOffset)
    manager:Register(resetCard, "all")
    local resetRow = GUIFrame:CreateRow(resetCard.content, Theme.rowHeightLast)
    local resetBtn = GUIFrame:CreateButton(resetRow, "Reset to Defaults", {
        height = 26,
        callback = function()
            KE:CreatePrompt(
                "Reset Waypoint Pin",
                "Reset every Waypoint Pin setting to its default? This cannot be undone.",
                false, nil, false, nil, nil, nil, nil,
                function()
                    if mod and mod.ResetToDefaults then mod:ResetToDefaults() end
                    KE:Print("Waypoint Pin settings reset to defaults.")
                    GUIFrame:RefreshContent()
                end,
                nil, "Reset", "Cancel")
        end,
    })
    resetBtn.text:SetTextColor(0.9, 0.2, 0.2, 1)
    resetRow:AddWidget(resetBtn, 1)
    manager:Register(resetBtn, "all")
    resetCard:AddRow(resetRow, Theme.rowHeightLast, 0)
    yOffset = resetCard:GetNextOffset()

    RefreshStates()
    return yOffset
end)
