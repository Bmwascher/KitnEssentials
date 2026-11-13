-- ╔══════════════════════════════════════════════════════════╗
-- ║  GUI-WorldHighlights.lua                                 ║
-- ║  GUI: World Highlights                                   ║
-- ║  Purpose: Configuration panel for the WorldHighlights    ║
-- ║           module.                                        ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = KitnEssentials:GetNamespace()
local GUIFrame = KE.GUIFrame
local Theme = KE.Theme
local Effects = KE.WorldHighlightsEffects
local CreateFrame = CreateFrame

local function GetModule()
    if KitnEssentials then
        return KitnEssentials:GetModule("WorldHighlights", true)
    end
    return nil
end

local OBJECTS = {
    { key = "herb",   name = "Herbs" },
    { key = "ore",    name = "Ore" },
    { key = "quest",  name = "Quest Objects" },
    { key = "chest",  name = "Chests" },
    { key = "corpse", name = "Corpses with Loot" },
    { key = "giver",  name = "Quest Givers" },
    { key = "bobber", name = "Fishing Bobber" },
}

local OBJECT_ICONS = {
    herb   = "Interface\\Cursor\\GatherHerbs",
    ore    = "Interface\\Cursor\\Mine",
    quest  = "Interface\\Icons\\INV_Misc_Note_02",
    chest  = "Interface\\Icons\\INV_Box_01",
    corpse = "Interface\\Cursor\\LootAll",
    giver  = "Interface\\GossipFrame\\AvailableQuestIcon",
    bobber = "Interface\\Icons\\Trade_Fishing",
}

-- A 16 px game icon before the object's name.
local function ObjectLabel(object)
    local icon = OBJECT_ICONS[object.key]
    if icon then return "|T" .. icon .. ":16:16|t " .. object.name end
    return object.name
end

local EFFECT_OPTIONS = {
    { key = "sparkles", text = "Sparkles" },
    { key = "ring",     text = "Ring" },
    { key = "beam",     text = "Beam" },
    { key = "brackets", text = "Brackets" },
}

local LOOK_OPTIONS = {
    { key = "0", text = "Straight Ahead" },
    { key = "1", text = "In Front" },
    { key = "2", text = "All Around" },
}

local EFFECTS_PER_ROW = 3

---------------------------------------------------------------------------------
-- The three-state preview
---------------------------------------------------------------------------------
local PREVIEW_HEIGHT = 150
local PREVIEW_CAPTION_Y = 6
local PREVIEW_EFFECT_Y = -70
local PREVIEW_STATES = {
    { label = "Out of Reach",  ready = false, locked = false },
    { label = "In Reach",      ready = true,  locked = false },
    { label = "Cannot Gather", ready = false, locked = true },
}

-- A page's frames are never collected, so one kit serves every rebuild.
local previewPool

local function DrivePreview(host, elapsed)
    host.pending = host.pending + elapsed
    if host.pending < Effects.EFFECT_STEP then return end
    local step = host.pending
    host.pending = 0
    for i = 1, #host.effects do Effects.Step(host.effects[i], step) end
end

local function LayOutPreview(host)
    local width = host:GetWidth()
    if not width or width <= 0 then return end
    for i = 1, #host.effects do
        local x = width * (2 * i - 1) / (2 * #host.effects)
        host.effects[i]:ClearAllPoints()
        host.effects[i]:SetPoint("CENTER", host, "TOPLEFT", x, PREVIEW_EFFECT_Y + host.effectHeight)
        host.captions[i]:ClearAllPoints()
        host.captions[i]:SetPoint("BOTTOM", host, "BOTTOMLEFT", x, PREVIEW_CAPTION_Y)
    end
end

local function NewPreviewKit(holder)
    local host = CreateFrame("Frame", nil, holder)
    host:SetClipsChildren(true)
    host.pending = 0
    host.effectHeight = 0
    host.effects = {}
    host.captions = {}
    for i, state in ipairs(PREVIEW_STATES) do
        host.effects[i] = Effects.New(host)
        local caption = host:CreateFontString(nil, "OVERLAY")
        KE:ApplyThemeFont(caption, "normal")
        caption:SetText(state.label)
        host.captions[i] = caption
    end
    host:SetScript("OnSizeChanged", LayOutPreview)
    -- Runs only while the player is reading this tab.
    host:SetScript("OnShow", function()
        host.pending = 0
        host:SetScript("OnUpdate", DrivePreview)
    end)
    host:SetScript("OnHide", function()
        host:SetScript("OnUpdate", nil)
    end)
    host:Hide()
    -- Read by an in-game probe: whether the preview's OnUpdate is attached.
    KE.WorldHighlightsPreviewHost = host
    return { frame = host }
end

local function ApplyPreview(host, db)
    host.effectHeight = db.EffectHeight
    for i, state in ipairs(PREVIEW_STATES) do
        Effects.Set(host.effects[i], db.Effect.herb, db.Brightness / 100, db.Size / 100, state.ready, state.locked)
    end
    LayOutPreview(host)
end

local function AcquirePreview(row, db)
    if not Effects then return nil end
    if not previewPool then
        previewPool = KE.FramePool:New(NewPreviewKit)
        -- Back on its holder before the page teardown orphans the row's children.
        GUIFrame:RegisterContentRebuildCallback("__WorldHighlightsPreviewPool", function()
            previewPool:ReleaseAll()
        end)
    end
    local host = previewPool:Acquire(row).frame
    host:ClearAllPoints()
    host:SetAllPoints(row)
    ApplyPreview(host, db)
    for i = 1, #host.effects do Effects.Start(host.effects[i]) end
    return host
end

---------------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------------
GUIFrame:RegisterContent("WorldHighlights", function(scrollChild, yOffset)
    local db = KE.db and KE.db.profile.WorldHighlights
    if not db then return yOffset end

    local WH = GetModule()
    local manager = GUIFrame:CreateWidgetStateManager()
    local previewHost

    local function ApplySettings()
        if WH then WH:ApplySettings() end
    end

    local function RefreshStates()
        manager:UpdateAll(db.Enabled ~= false and not (WH and WH.standingBy))
    end

    local function RefreshLook()
        if previewHost then ApplyPreview(previewHost, db) end
        if WH then WH:RefreshLit() end
    end

    local function ConfirmReset()
        if not (WH and WH:HasRecords()) then
            KE:Print("Nothing to put back.")
            return
        end
        KE:CreatePrompt("Put My Game Settings Back",
            "This puts back every game setting World Highlights changed and turns the module off.",
            false, nil, false, nil, nil, nil, nil,
            function()
                WH:PutBack()
                GUIFrame:RefreshContent()
            end,
            nil, "Put Back", "Cancel")
    end

    ----------------------------------------------------------------
    -- Card 1: Enable
    ----------------------------------------------------------------
    local card1 = GUIFrame:CreateCard(scrollChild, "World Highlights", yOffset)
    card1:AddHeaderToggle(db.Enabled ~= false, function(checked)
        db.Enabled = checked
        if checked then
            KitnEssentials:EnableModule("WorldHighlights")
            ApplySettings()
        else
            KitnEssentials:DisableModule("WorldHighlights")
        end
    end)

    card1:AddLabel("Herbs, ore, chests and quest objects light up as you walk up to them: dim out of " ..
        "reach, a burst of gold when you can press your interact key, gray if you cannot gather it." ..
        "\n\nOnly the one object your interact key would use lights up, within about 15 yards. It " ..
        "rests in combat.")

    if WH and WH.standingBy then
        card1:AddNote(KE:Gold(KE:GetConflictAddonLabel(WH.standingBy)) .. " changes the same game settings, " ..
            "so this module is standing by. Turn that addon off to use this one.")
    elseif db.Enabled == false then
        if WH and WH.restartNote then card1:AddNote(WH.RESTART_TEXT) end
        local heldBy = WH and WH:RecordsHeldBy()
        if heldBy then
            card1:AddNote(KE:Gold(KE:GetConflictAddonLabel(heldBy)) .. " changes the same game settings, so the " ..
                "ones this module changed go back at the first login after it is gone.")
        end
    elseif WH then
        card1:AddNote(WH:InteractNote())
    end

    yOffset = card1:GetNextOffset()

    -- A disabled module shows only this card: its switch and description.
    if db.Enabled == false then return yOffset end

    ----------------------------------------------------------------
    -- Card 2: Show On
    ----------------------------------------------------------------
    local card2 = GUIFrame:CreateCard(scrollChild, "Show On", yOffset)
    manager:Register(card2, "all")

    local picks = {}
    for i, object in ipairs(OBJECTS) do
        picks[i] = {
            label = ObjectLabel(object),
            config = {
                value = db.Show[object.key] ~= false,
                callback = function(checked)
                    db.Show[object.key] = checked
                    RefreshStates()
                    ApplySettings()
                end,
            },
        }
    end
    manager:RegisterGroup(card2:AddCheckboxGrid(picks), "all")

    local row2sep = GUIFrame:CreateRow(card2.content, Theme.rowHeightSeparator)
    local sep2 = GUIFrame:CreateSeparator(row2sep)
    row2sep:AddWidget(sep2, 1)
    manager:Register(sep2, "all")
    card2:AddRow(row2sep, Theme.rowHeightSeparator)

    local row2 = GUIFrame:CreateRow(card2.content, Theme.rowHeightLast)
    local hideBarCheck = GUIFrame:CreateCheckbox(row2, "Hide Health Bar and Level on Quest Givers", {
        value = db.HideGiverBar == true,
        callback = function(checked)
            db.HideGiverBar = checked
            ApplySettings()
        end,
    })
    row2:AddWidget(hideBarCheck, 1)
    manager:Register(hideBarCheck, "all")
    card2:AddRow(row2, Theme.rowHeightLast, 0)

    yOffset = card2:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 3: Effects
    ----------------------------------------------------------------
    local card3 = GUIFrame:CreateCard(scrollChild, "Effects", yOffset)
    manager:Register(card3, "all")

    for i = 1, #OBJECTS, EFFECTS_PER_ROW do
        local lastRow = i + EFFECTS_PER_ROW > #OBJECTS
        local height = lastRow and Theme.rowHeightLast or Theme.rowHeight
        local row = GUIFrame:CreateRow(card3.content, height)
        for j = i, math.min(i + EFFECTS_PER_ROW - 1, #OBJECTS) do
            local object = OBJECTS[j]
            local group = "effect_" .. object.key
            manager:SetCondition(group, function() return db.Show[object.key] ~= false end)
            local dropdown = GUIFrame:CreateDropdown(row, ObjectLabel(object), {
                options = EFFECT_OPTIONS,
                value = db.Effect[object.key] or "sparkles",
                callback = function(key)
                    db.Effect[object.key] = key
                    RefreshLook()
                end,
            })
            row:AddWidget(dropdown, 1 / EFFECTS_PER_ROW)
            manager:Register(dropdown, group)
        end
        card3:AddRow(row, height, lastRow and 0 or nil)
    end

    yOffset = card3:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 4: Quest Items
    ----------------------------------------------------------------
    local card4 = GUIFrame:CreateCard(scrollChild, "Quest Items", yOffset)
    manager:Register(card4, "all")

    local restartNote = WH and WH.restartNote and WH.RESTART_TEXT
    local row4Height = restartNote and Theme.rowHeight or Theme.rowHeightLast
    local row4 = GUIFrame:CreateRow(card4.content, row4Height)
    local keepCheck = GUIFrame:CreateCheckbox(row4, "Keep the Quest Item Sparkle On", {
        value = db.KeepQuestSparkle ~= false,
        tooltip = "Keeps the game's own sparkle on quest items, including through graphics presets.",
        callback = function(checked)
            db.KeepQuestSparkle = checked
            ApplySettings()
            GUIFrame:RefreshContent()
        end,
    })
    row4:AddWidget(keepCheck, 1)
    manager:Register(keepCheck, "all")
    card4:AddRow(row4, row4Height, (not restartNote) and 0 or nil)
    if restartNote then card4:AddNote(restartNote) end

    yOffset = card4:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 5: Display Settings
    ----------------------------------------------------------------
    local card5 = GUIFrame:CreateCard(scrollChild, "Display Settings", yOffset)
    manager:Register(card5, "all")

    local rowPreview = GUIFrame:CreateRow(card5.content, PREVIEW_HEIGHT)
    previewHost = AcquirePreview(rowPreview, db)
    card5:AddRow(rowPreview, PREVIEW_HEIGHT)

    local row5a = GUIFrame:CreateRow(card5.content, Theme.rowHeight)
    local sizeSlider = GUIFrame:CreateSlider(row5a, "Size", {
        min = 60, max = 160, step = 5,
        value = db.Size,
        callback = function(val)
            db.Size = val
            RefreshLook()
        end,
    })
    row5a:AddWidget(sizeSlider, 0.5)
    manager:Register(sizeSlider, "all")

    local brightnessSlider = GUIFrame:CreateSlider(row5a, "Brightness", {
        min = 30, max = 150, step = 5,
        value = db.Brightness,
        callback = function(val)
            db.Brightness = val
            RefreshLook()
        end,
    })
    row5a:AddWidget(brightnessSlider, 0.5)
    manager:Register(brightnessSlider, "all")
    card5:AddRow(row5a, Theme.rowHeight)

    local row5b = GUIFrame:CreateRow(card5.content, Theme.rowHeight)
    local lineCheck = GUIFrame:CreateCheckbox(row5b, "Show Skill and Quest Line", {
        value = db.ShowLine ~= false,
        callback = function(checked)
            db.ShowLine = checked
            RefreshLook()
        end,
    })
    row5b:AddWidget(lineCheck, 0.5)
    manager:Register(lineCheck, "all")

    local hideLockedCheck = GUIFrame:CreateCheckbox(row5b, "Hide Nodes You Cannot Gather", {
        value = db.HideLocked == true,
        callback = function(checked)
            db.HideLocked = checked
            ApplySettings()
        end,
    })
    row5b:AddWidget(hideLockedCheck, 0.5)
    manager:Register(hideLockedCheck, "all")
    card5:AddRow(row5b, Theme.rowHeight)

    local row5c = GUIFrame:CreateRow(card5.content, Theme.rowHeightLast)
    local lookDropdown = GUIFrame:CreateDropdown(row5c, "Look For Objects", {
        options = LOOK_OPTIONS,
        value = db.LookFor or "2",
        callback = function(key)
            db.LookFor = key
            ApplySettings()
        end,
    })
    row5c:AddWidget(lookDropdown, 0.5)
    manager:Register(lookDropdown, "all")

    local heightSlider = GUIFrame:CreateSlider(row5c, "Effect Height", {
        min = -40, max = 40, step = 5,
        value = db.EffectHeight,
        callback = function(val)
            db.EffectHeight = val
            RefreshLook()
        end,
    })
    row5c:AddWidget(heightSlider, 0.5)
    manager:Register(heightSlider, "all")
    card5:AddRow(row5c, Theme.rowHeightLast, 0)

    yOffset = card5:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 6: Sound
    ----------------------------------------------------------------
    local card6 = GUIFrame:CreateCard(scrollChild, "Sound", yOffset)
    manager:Register(card6, "all")
    manager:SetCondition("sound", function() return db.PlaySound == true end)

    local row6 = GUIFrame:CreateRow(card6.content, Theme.rowHeightLast)
    local soundCheck = GUIFrame:CreateCheckbox(row6, "Play a Sound When In Reach", {
        value = db.PlaySound == true,
        callback = function(checked)
            db.PlaySound = checked
            RefreshStates()
        end,
    })
    row6:AddWidget(soundCheck, 0.5)
    manager:Register(soundCheck, "all")

    local soundDropdown = GUIFrame:CreateDropdown(row6, "Sound", {
        options = GUIFrame.BuildSoundOptions(),
        searchable = true,
        value = db.SoundFile or "None",
        callback = function(key)
            db.SoundFile = key
            if WH then WH:PlayReachSound(key) end
        end,
    })
    row6:AddWidget(soundDropdown, 0.5)
    manager:Register(soundDropdown, "sound")
    card6:AddRow(row6, Theme.rowHeightLast, 0)

    yOffset = card6:GetNextOffset()

    ----------------------------------------------------------------
    -- Card 7: Reset
    ----------------------------------------------------------------
    local card7 = GUIFrame:CreateCard(scrollChild, "Reset", yOffset)
    manager:Register(card7, "all")

    card7:AddLabel("This module saves the game settings it changes and puts them back when it is " ..
        "turned off. A setting you changed yourself stays as you left it.")

    local row7 = GUIFrame:CreateRow(card7.content, Theme.rowHeightLast)
    local resetButton = GUIFrame:CreateButton(row7, "Put My Game Settings Back", {
        width = 220,
        height = 28,
        tooltip = "Puts back every game setting this module changed, and turns the module off.",
        callback = ConfirmReset,
    })
    row7:AddWidget(resetButton, 0.5)
    manager:Register(resetButton, "all")
    card7:AddRow(row7, Theme.rowHeightLast, 0)

    yOffset = card7:GetNextOffset()

    RefreshStates()
    return yOffset
end)
