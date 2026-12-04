-- ╔══════════════════════════════════════════════════════════╗
-- ║  RecipesTab.lua                                          ║
-- ║  Purpose: The Recipes page inside the Professions        ║
-- ║           window, its two tabs, and the profession       ║
-- ║           trainer read. Own child frames only.           ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local T = KE.Training or {}
KE.Training = T

local Rules = KE.RecipeRules

local C_Item, C_Reputation, C_Spell, C_Timer, C_TradeSkillUI = C_Item, C_Reputation, C_Spell, C_Timer, C_TradeSkillUI
local CreateFrame = CreateFrame
local EventRegistry = EventRegistry
local EventUtil = EventUtil
local GameTooltip = GameTooltip
local GetProfessionInfo, GetProfessions = GetProfessionInfo, GetProfessions
local GetTrainerServiceSkillReq = GetTrainerServiceSkillReq
local IsShiftKeyDown = IsShiftKeyDown
local MenuUtil = MenuUtil
local ceil, floor, max = math.ceil, math.floor, math.max
local ipairs, select, tonumber = ipairs, select, tonumber

local Recipes = {}
T.Recipes = Recipes

Recipes.SOURCE = Rules.SOURCE

local PROFESSION_IDS = {
    [129] = true, [164] = true, [165] = true, [171] = true, [182] = true, [185] = true,
    [186] = true, [197] = true, [202] = true, [333] = true, [356] = true, [393] = true,
}
local ROW_HEIGHT, ICON_SIZE, PAD = 28, 22, 8
local TOP_HEIGHT, CHIP_HEIGHT, FOOT_HEIGHT = 22, 22, 30
local CHIP_WIDTH, CHIP_GAP, SOURCE_WIDTH = 88, 4, 140
local NAME_WIDTH, SKILL_WIDTH = 210, 110
local TAB_WIDTH, TAB_HEIGHT = 42, 44
local LEVEL_BELOW_PORTRAIT, LEVEL_ABOVE_NATIVE, LEVEL_FALLBACK = 10, 1000, 100
local DATA_DELAY = 0.1
local FALLBACK_ICON = 134400
local TAB_ICON = "Interface\\Icons\\INV_Scroll_03"
local FOREIGN_CHECKS = { "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsTradeSkillLinked" }
local TEXT_ALL_SOURCES = "All sources"
local TEXT_FOOT = "Sources come from lists, not from the game. Shift-click to link. Right-click to ignore."
local TEXT_COMBAT = "Recipes load when combat ends"
local TEXT_FAILED = "Recipes could not load: "
local TEXT_NO_PROFESSION = "Learn a profession to see its recipes here."
local NONE = {}
local EMPTY_LIST = { items = {}, hidden = 0 }

local page, launcher, returnTab
local nativeTabs = {}
local pool = {}
local chips = {}
local installed, installing, watchingLists = false, false, false
local open = false
local selectedTab
local syncQueued, drawQueued, dataQueued = false, false, false
local data, failed = {}, {}
local requested, requestedItems = {}, {}
local list = EMPTY_LIST
local state = { skill = nil, rank = 0, query = "", source = nil }

-- The one test for recipe work. A hook cannot be removed, so each persistent callback
-- asks it, and the module asks it before a build that waited on combat.
local function TabOn()
    return Rules.TabOn(T.active, T.active and T.db.RecipesTab, T.gamepad)
end
Recipes.IsOn = TabOn

---------------------------------------------------------------------------------
-- Professions and data
---------------------------------------------------------------------------------
local function AddProfession(found, index)
    local name, icon, rank, maxRank, _, _, skill = GetProfessionInfo(index)
    if name and skill and PROFESSION_IDS[skill] then
        found[#found + 1] = { skill = skill, name = name, icon = icon, rank = rank or 0, maxRank = maxRank or rank or 0 }
    end
end

local function Professions()
    local found = {}
    if not (GetProfessions and GetProfessionInfo) then return found end
    local function Collect(...)
        for i = 1, select("#", ...) do
            local index = select(i, ...)
            if index then AddProfession(found, index) end
        end
    end
    Collect(GetProfessions())
    return found
end

local function SourceName(skill)
    return Recipes.SOURCE .. skill
end

local function SkillOfSource(name)
    return tonumber(name:sub(#Recipes.SOURCE + 1))
end

-- In combat this returns nil and the load waits; the module's DataReady comes back.
local function Ensure(skill)
    if data[skill] or failed[skill] then return data[skill] end
    local built = T.module:LoadData(SourceName(skill))
    if built then data[skill] = built end
    return built
end

function Recipes.DataReady(name, built)
    local skill = SkillOfSource(name)
    if not skill then return end
    data[skill] = built
    failed[skill] = nil
    Recipes.QueueDraw()
end

function Recipes.DataFailed(name, text)
    local skill = SkillOfSource(name)
    if skill then failed[skill] = text end
    Recipes.QueueDraw()
end

function Recipes.ResetFailures()
    failed = {}
end

local function FactionInfo(faction)
    return C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(faction)
end

local function ReactionOf(faction)
    local info = FactionInfo(faction)
    return info and info.reaction
end

local function FactionName(faction)
    local info = FactionInfo(faction)
    return info and info.name
end

local function StandingWord(standing)
    return _G["FACTION_STANDING_LABEL" .. standing] or ("standing " .. standing)
end

local function RepMet(rep)
    return Rules.RepMet(rep, ReactionOf)
end

local function RepText(rep, marked)
    return Rules.RepText(rep, marked, FactionName, StandingWord)
end

local function NameOf(id)
    local name = T.NameOf(id)
    if not name and C_Spell.RequestLoadSpellData and not requested[id] then
        requested[id] = true
        C_Spell.RequestLoadSpellData(id)
    end
    return name
end

local function ItemName(id)
    if not (id and C_Item and C_Item.GetItemNameByID) then return nil end
    local name = C_Item.GetItemNameByID(id)
    if not name and C_Item.RequestLoadItemDataByID and not requestedItems[id] then
        requestedItems[id] = true
        C_Item.RequestLoadItemDataByID(id)
    end
    return name
end

local function RowIcon(row)
    local icon = row.creates and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(row.creates)
    return icon or (C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(row.spell)) or FALLBACK_ICON
end

---------------------------------------------------------------------------------
-- The rows
---------------------------------------------------------------------------------
local function OnRowClick(self, button)
    local item = self.item
    if not item or item.kind ~= "row" then return end
    local row = item.row
    if IsShiftKeyDown() then
        local insert = _G.ChatFrameUtil and _G.ChatFrameUtil.InsertLink
        local link = C_Spell.GetSpellLink(row.spell)
        if insert and link then insert(link) end
        return
    end
    if button == "RightButton" then
        local ignored = T.Store().recipeIgnored
        ignored[row.spell] = not ignored[row.spell] or nil
        Recipes.QueueDraw()
    end
end

-- A map the client cannot name drops the place only.
local function MapName(stop)
    local maps = _G.C_Map
    local info = maps and maps.GetMapInfo and maps.GetMapInfo(stop[1])
    return info and info.name
end

local function AddSourceLines(row)
    for _, line in ipairs(Rules.KindLines(row)) do GameTooltip:AddLine(line, 1, 1, 1) end
    local note = Rules.TrainerNote(row)
    if note then GameTooltip:AddLine(note, 0.61, 0.61, 0.61) end
    for _, stop in ipairs(row.teachers or NONE) do
        GameTooltip:AddLine(Rules.VendorLine(stop, T.Coins), 0.61, 0.61, 0.61)
    end
    for _, stop in ipairs(row.vendors or NONE) do
        GameTooltip:AddLine(Rules.VendorLine(stop, T.Coins, MapName(stop)), 0.61, 0.61, 0.61)
    end
    if row.favor then GameTooltip:AddLine(Rules.FavorLine(row.favor), 0.61, 0.61, 0.61) end
    for _, quest in ipairs(row.quests or NONE) do
        local title = _G.C_QuestLog and _G.C_QuestLog.GetTitleForQuestID and _G.C_QuestLog.GetTitleForQuestID(quest[1])
        -- The tooltip rebuilds on each hover, so the next one reads the loaded title.
        if not title and _G.C_QuestLog and _G.C_QuestLog.RequestLoadQuestByID then _G.C_QuestLog.RequestLoadQuestByID(quest[1]) end
        GameTooltip:AddLine((title or ("Quest " .. quest[1])) .. " (" .. quest[2] .. ")" .. Rules.ONE_SOURCE_TAG, 0.61, 0.61, 0.61)
    end
end

local function OnRowEnter(self)
    local item = self.item
    if not item or item.kind ~= "row" then return end
    self.hover:Show()
    local row = item.row
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(item.name ~= "" and item.name or ("Spell " .. row.spell), 1, 1, 1)
    local itemName = ItemName(row.item)
    if itemName then GameTooltip:AddLine(itemName, 1, 1, 1) end
    AddSourceLines(row)
    if row.listPrice and not item.cost then
        GameTooltip:AddLine(Rules.ListLine(row.listPrice, T.Coins), 0.61, 0.61, 0.61, true)
    end
    if row.ability then GameTooltip:AddLine(Rules.AbilityText(row.ability, NameOf, row.abilityMarked), 1, 0.82, 0) end
    if row.rep then GameTooltip:AddLine(RepText(row.rep, row.repMarked), 1, 0.82, 0) end
    if item.reason then GameTooltip:AddLine(item.reason, 1, 0.82, 0) end
    GameTooltip:AddLine(Rules.SourceText(row, T.side, itemName), 0.61, 0.61, 0.61, true)
    GameTooltip:Show()
end

local function OnRowLeave(self)
    self.hover:Hide()
    GameTooltip:Hide()
end

local function MakeRow(index)
    local make = T.Panel.MakeText
    local row = CreateFrame("Button", nil, page.content)
    row:SetHeight(ROW_HEIGHT)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.hover = row:CreateTexture(nil, "BACKGROUND")
    row.hover:SetAllPoints()
    row.hover:SetColorTexture(1, 1, 1, 0.06)
    row.hover:Hide()
    row.band = row:CreateTexture(nil, "BACKGROUND")
    row.band:SetAllPoints()
    row.band:SetColorTexture(1, 1, 1, 0.04)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON_SIZE, ICON_SIZE)
    row.icon:SetPoint("LEFT", row, "LEFT", 2, 0)
    row.name = make(row, "normal")
    row.name:SetPoint("LEFT", row, "LEFT", ICON_SIZE + 8, 0)
    row.name:SetWidth(NAME_WIDTH)
    row.skill = make(row, "small")
    row.skill:SetPoint("LEFT", row.name, "RIGHT", 6, 0)
    row.skill:SetWidth(SKILL_WIDTH)
    row.cost = make(row, "small")
    row.cost:SetJustifyH("RIGHT")
    row.cost:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    row.source = make(row, "small")
    row.source:SetPoint("LEFT", row.skill, "RIGHT", 6, 0)
    row.source:SetPoint("RIGHT", row.cost, "LEFT", -6, 0)
    row:SetScript("OnClick", OnRowClick)
    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", OnRowLeave)
    pool[index] = row
    return row
end

local function PaintBand(row, item)
    row.band:Show()
    row.icon:Hide()
    row.name:SetText(T.Paint("accent", item.title) .. " " .. T.Paint("muted", "(" .. item.count .. ")"))
    row.skill:SetText("")
    row.source:SetText(item.note and T.Paint("muted", item.note) or "")
    row.cost:SetText("")
end

local function PaintRecipe(row, item)
    local recipe = item.row
    row.band:Hide()
    row.icon:Show()
    row.icon:SetTexture(RowIcon(recipe))
    row.name:SetText(item.name ~= "" and item.name or T.Paint("muted", "Spell " .. recipe.spell))
    row.skill:SetText(Rules.SkillText(item.skill, item.skillMarked, state.rank, T.Paint))
    local source = T.Paint("muted", Rules.SourceText(recipe, T.side, ItemName(recipe.item)))
    if item.reason then source = T.Paint("amber", item.reason) .. " " .. source end
    row.source:SetText(source)
    row.cost:SetText(Rules.CostText(item.cost, item.costMarked, T.Coins, item.favor, item.listPrice))
end

-- Called on a draw and on each scroll step, and touches only the rows in view.
local function PaintRows()
    if not page then return end
    local first = floor((page.scroll:GetVerticalScroll() or 0) / ROW_HEIGHT)
    local count = ceil((page.scroll:GetHeight() or 0) / ROW_HEIGHT) + 1
    for index = 1, max(count, #pool) do
        local item = index <= count and list.items[first + index] or nil
        local row = pool[index]
        if item then
            row = row or MakeRow(index)
            local y = -(first + index - 1) * ROW_HEIGHT
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", page.content, "TOPLEFT", 0, y)
            row:SetPoint("TOPRIGHT", page.content, "TOPRIGHT", 0, y)
            row.item = item
            if item.kind == "band" then PaintBand(row, item) else PaintRecipe(row, item) end
            row:Show()
        elseif row then
            row.item = nil
            row:Hide()
        end
    end
end

local function ScrollToTop()
    if not page then return end
    if page.scrollbar then page.scrollbar:SetValue(0) else page.scroll:SetVerticalScroll(0) end
end

---------------------------------------------------------------------------------
-- The page's draw
---------------------------------------------------------------------------------
local function CurrentProfession(professions)
    for _, profession in ipairs(professions) do
        if profession.skill == state.skill then return profession end
    end
    state.skill = professions[1] and professions[1].skill
    return professions[1]
end

local function SelectProfession(skill)
    state.skill = skill
    ScrollToTop()
    Recipes.QueueDraw()
end

local function DrawChips(professions)
    for index, profession in ipairs(professions) do
        local chip = chips[index]
        if not chip then
            chip = T.Panel.MakeButton(page.view, "", CHIP_WIDTH, CHIP_HEIGHT, function(self)
                SelectProfession(self.skill)
            end)
            chip:SetPoint("TOPLEFT", page.view, "TOPLEFT", PAD + (index - 1) * (CHIP_WIDTH + CHIP_GAP), -(PAD + TOP_HEIGHT + 4))
            chips[index] = chip
        end
        chip.skill = profession.skill
        chip.text:SetText(profession.skill == state.skill and T.Paint("accent", profession.name) or profession.name)
        chip:Show()
    end
    for index = #professions + 1, #chips do chips[index]:Hide() end
end

local function ShowMessage(text)
    list = EMPTY_LIST
    page.message:SetText(text)
    page.message:Show()
end

local function Draw()
    if not page or not page:IsShown() then return end
    local professions = Professions()
    local profession = CurrentProfession(professions)
    DrawChips(professions)
    page.message:Hide()
    if not profession then
        ShowMessage(TEXT_NO_PROFESSION)
    else
        state.rank = profession.rank
        local built = Ensure(profession.skill)
        if built then
            local store = T.Store()
            list = Rules.List(built.rows, {
                rank = profession.rank, maxRank = profession.maxRank, level = T.level or 0,
                reads = store.recipeReads, ignored = store.recipeIgnored,
                showUnconfirmed = T.db.ShowUnconfirmed == true, query = state.query, source = state.source,
                side = T.side, isKnown = T.IsKnown, nameOf = NameOf, repMet = RepMet, repText = RepText,
            })
        elseif failed[profession.skill] then
            ShowMessage(TEXT_FAILED .. failed[profession.skill])
        else
            ShowMessage(TEXT_COMBAT)
        end
    end
    local hidden = list.hidden > 0 and (list.hidden .. " unconfirmed recipes hidden. ") or ""
    page.foot:SetText(T.Paint("muted", hidden .. TEXT_FOOT))
    local total = #list.items * ROW_HEIGHT
    page.content:SetSize(max((page.scroll:GetWidth() or 0) - 10, 1), max(total, 1))
    if page.scrollbar then page.scrollbar:UpdateVisibility(total, page.scroll:GetHeight() or 0) end
    PaintRows()
end

function Recipes.QueueDraw()
    if drawQueued or not page then return end
    drawQueued = true
    C_Timer.After(0, function()
        drawQueued = false
        Draw()
    end)
end

---------------------------------------------------------------------------------
-- Search and source filter
---------------------------------------------------------------------------------
local function SetSource(kind)
    state.source = kind
    page.sourceButton.text:SetText(kind and Rules.KindWord(kind) or TEXT_ALL_SOURCES)
    ScrollToTop()
    Recipes.QueueDraw()
end

local function OpenSourceMenu(owner)
    if not MenuUtil then return end
    local built = data[state.skill]
    local kinds = built and Rules.KindsIn(built.rows) or NONE
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateRadio(TEXT_ALL_SOURCES, function() return state.source == nil end, function() SetSource(nil) end)
        for _, kind in ipairs(kinds) do
            root:CreateRadio(Rules.KindWord(kind), function() return state.source == kind end, function() SetSource(kind) end)
        end
    end)
end

local function BuildTop(view)
    local Panel = T.Panel
    local search = CreateFrame("EditBox", nil, view, "BackdropTemplate")
    search:SetPoint("TOPLEFT", view, "TOPLEFT", PAD, -PAD)
    search:SetPoint("RIGHT", view, "RIGHT", -(PAD + SOURCE_WIDTH + CHIP_GAP), 0)
    search:SetHeight(TOP_HEIGHT)
    search:SetAutoFocus(false)
    search:SetTextInsets(6, 6, 0, 0)
    KE:ApplyThemeFont(search, "small")
    Panel.Backdrop(search, Panel.FIELD_COLOR)
    local placeholder = Panel.MakeText(search, "small")
    placeholder:SetPoint("LEFT", search, "LEFT", 6, 0)
    placeholder:SetText(T.Paint("muted", "Search recipes"))
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnEnterPressed", search.ClearFocus)
    search:SetScript("OnTextChanged", function(self)
        state.query = self:GetText() or ""
        placeholder:SetShown(state.query == "")
        ScrollToTop()
        Recipes.QueueDraw()
    end)
    page.sourceButton = Panel.MakeButton(view, TEXT_ALL_SOURCES, SOURCE_WIDTH, TOP_HEIGHT, function(self)
        OpenSourceMenu(self)
    end)
    page.sourceButton:SetPoint("TOPRIGHT", view, "TOPRIGHT", -PAD, -PAD)
end

---------------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------------
local function SelectedNativeTab()
    local selected
    for _, tab in ipairs(nativeTabs) do
        if tab:IsShown() and tab.SelectedTexture and tab.SelectedTexture:IsShown() then selected = tab end
    end
    return selected
end

local function IsForeignTradeSkill()
    if not C_TradeSkillUI then return false end
    for _, key in ipairs(FOREIGN_CHECKS) do
        local check = C_TradeSkillUI[key]
        if check and check() then return true end
    end
    return false
end

local function AddCover(bar)
    if not (bar and bar.Border) then return end
    local cover = CreateFrame("Frame", nil, page)
    cover:SetPoint("TOPLEFT", bar.Border, "TOPLEFT", -2, 2)
    cover:SetPoint("BOTTOMRIGHT", bar.Border, "BOTTOMRIGHT", 2, -2)
    cover:SetFrameStrata("HIGH")
    cover:SetFrameLevel(bar:GetFrameLevel() + 10)
    cover:EnableMouse(true)
    local fill = cover:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    local color = T.Panel.WINDOW_COLOR
    fill:SetColorTexture(color[1], color[2], color[3], 1)
end

-- The rank bars sit in HIGH strata, above any page at the window's own strata.
local function AddCovers(book)
    AddCover(book.CraftingPage and book.CraftingPage.RankBar)
    local content = book.BookPage and book.BookPage.ProfessionsContentFrame
    if not content then return end
    for _, key in ipairs({ "PrimaryProfession1", "PrimaryProfession2", "SecondaryProfession1",
        "SecondaryProfession2", "SecondaryProfession3" }) do
        AddCover(content[key] and content[key].StatusBar)
    end
end

local function PaintTab(tab, selected)
    local accent = KE.Theme.accent
    if selected then
        tab:SetBackdropBorderColor(accent[1], accent[2], accent[3], 1)
    else
        local color = T.Panel.FIELD_COLOR
        tab:SetBackdropBorderColor(color[1], color[2], color[3], 1)
    end
end

local function MakeTab(book, name)
    local tab = CreateFrame("Button", name, book, "BackdropTemplate")
    tab:SetSize(TAB_WIDTH, TAB_HEIGHT)
    tab:Hide()
    T.Panel.Backdrop(tab, T.Panel.WINDOW_COLOR)
    tab.icon = tab:CreateTexture(nil, "ARTWORK")
    tab.icon:SetPoint("TOPLEFT", tab, "TOPLEFT", 4, -4)
    tab.icon:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -4, 4)
    tab:SetScript("OnEnter", function(self)
        if not self.tooltipText then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tooltipText, 1, 1, 1)
        GameTooltip:Show()
    end)
    tab:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tab:SetScript("OnHide", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    return tab
end

local Sync

local function OnPageEvent(_, event, id)
    if event == "SPELL_DATA_LOAD_RESULT" or event == "ITEM_DATA_LOAD_RESULT" then
        local asked = event == "ITEM_DATA_LOAD_RESULT" and requestedItems or requested
        if not asked[id] or dataQueued then return end
        dataQueued = true
        C_Timer.After(DATA_DELAY, function()
            dataQueued = false
            Recipes.QueueDraw()
        end)
    else
        Recipes.QueueDraw()
    end
end

local function Build(book)
    local Panel = T.Panel
    page = CreateFrame("Frame", "KitnEssentialsRecipesPage", book)
    page:Hide()
    page:SetPoint("TOPLEFT", book, "TOPLEFT", 3, -24)
    page:SetPoint("BOTTOMRIGHT", book, "BOTTOMRIGHT", -3, 3)
    page:EnableMouse(true)
    page:EnableMouseWheel(true)
    page:SetScript("OnMouseWheel", function() end)
    local color = Panel.WINDOW_COLOR
    local fill = page:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(color[1], color[2], color[3], 1)

    -- The same strata as the bar covers, so its higher level keeps the controls above them.
    local view = CreateFrame("Frame", nil, page)
    view:SetFrameStrata("HIGH")
    view:SetAllPoints(page)
    page.view = view
    BuildTop(view)

    page.foot = Panel.MakeText(view, "small")
    page.foot:SetWordWrap(true)
    page.foot:SetPoint("BOTTOMLEFT", view, "BOTTOMLEFT", PAD, 4)
    page.foot:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -PAD, 4)
    page.foot:SetHeight(FOOT_HEIGHT)

    local scroll = CreateFrame("ScrollFrame", nil, view)
    scroll:SetPoint("TOPLEFT", view, "TOPLEFT", PAD, -(PAD + TOP_HEIGHT + 4 + CHIP_HEIGHT + 6))
    scroll:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -PAD, FOOT_HEIGHT + 8)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    page.scroll, page.content = scroll, content
    if KE.GUI and KE.GUI.CreateScrollbar then
        page.scrollbar = KE.GUI.CreateScrollbar(scroll, { width = 6, scrollStep = ROW_HEIGHT, anchorToScrollFrame = true })
        page.scrollbar.onValueChanged = PaintRows
    end

    page.message = Panel.MakeText(view, "normal")
    page.message:SetPoint("CENTER", scroll, "CENTER", 0, 0)
    page.message:Hide()

    AddCovers(book)

    launcher = MakeTab(book, "KitnEssentialsRecipesLauncher")
    launcher:SetPoint("BOTTOMLEFT", book, "BOTTOMRIGHT", 0, 10)
    launcher.icon:SetTexture(TAB_ICON)
    launcher.tooltipText = "Recipes"
    launcher:SetScript("OnClick", function()
        selectedTab = SelectedNativeTab()
        open = not open
        if open and book.selectedSkillLine and PROFESSION_IDS[book.selectedSkillLine] then
            state.skill = book.selectedSkillLine
        end
        Sync()
    end)
    launcher:SetScript("OnEvent", OnPageEvent)

    returnTab = MakeTab(book, "KitnEssentialsRecipesReturn")
    returnTab:SetScript("OnClick", function()
        open = false
        Sync()
    end)

    page:SetScript("OnShow", function()
        launcher:RegisterEvent("SKILL_LINES_CHANGED")
        launcher:RegisterEvent("UPDATE_FACTION")
        launcher:RegisterEvent("NEW_RECIPE_LEARNED")
        launcher:RegisterEvent("SPELLS_CHANGED")
        launcher:RegisterEvent("SPELL_DATA_LOAD_RESULT")
        launcher:RegisterEvent("ITEM_DATA_LOAD_RESULT")
        launcher:RegisterEvent("PLAYER_LEVEL_UP")
        Recipes.QueueDraw()
    end)
    page:SetScript("OnHide", function() launcher:UnregisterAllEvents() end)
end

local function ApplyLevels(book)
    local portrait = book.PortraitContainer
    local level = portrait and portrait:GetFrameLevel() - LEVEL_BELOW_PORTRAIT or book:GetFrameLevel() + LEVEL_FALLBACK
    page:SetFrameLevel(level)
    page.view:SetFrameLevel(level + LEVEL_ABOVE_NATIVE)
    launcher:SetFrameLevel(level + 1)
    returnTab:SetFrameLevel(level + 1)
end

local function HideAll()
    open = false
    if not launcher then return end
    page:Hide()
    launcher:Hide()
    returnTab:Hide()
end

Sync = function()
    syncQueued = false
    if not installed then return end
    local book = _G.ProfessionsFrame
    if not TabOn() or not (book and book:IsVisible()) or IsForeignTradeSkill() then
        HideAll()
        return
    end
    if not launcher then Build(book) end
    local selected = SelectedNativeTab()
    if selected ~= selectedTab then open = false end
    ApplyLevels(book)
    PaintTab(launcher, open)
    launcher:Show()
    page:SetShown(open)
    if open then Recipes.QueueDraw() end
    returnTab:SetShown(open and selected ~= nil)
    if open and selected then
        returnTab:ClearAllPoints()
        returnTab:SetPoint("CENTER", selected, "CENTER", 0, 0)
        returnTab.icon:SetTexture(selected.Icon and selected.Icon:GetTexture() or TAB_ICON)
        returnTab.tooltipText = selected.tooltipText
    end
end

local function Request()
    if syncQueued or not TabOn() then return end
    syncQueued = true
    C_Timer.After(0, Sync)
end

local function Deactivate()
    if not TabOn() then return end
    open = false
    Request()
end

local function ReturnToNative(_, button, upInside)
    if not TabOn() or button ~= "LeftButton" or not upInside then return end
    open = false
    Request()
end

-- Runs when the Professions window's addon loads, which can be after a disable,
-- so it tests the state first and the next enable installs what this skipped.
local function Install()
    installing = false
    if installed or not TabOn() then return end
    local book = _G.ProfessionsFrame
    if not (book and book.ProfessionsOverviewTab and EventRegistry) then return end
    installed = true
    nativeTabs = { book.ProfessionsOverviewTab }
    for _, tab in ipairs(book.rightProfessionTabs or NONE) do nativeTabs[#nativeTabs + 1] = tab end
    for _, tab in ipairs(nativeTabs) do tab:HookScript("OnMouseUp", ReturnToNative) end
    book:HookScript("OnSizeChanged", Request)
    EventRegistry:RegisterCallback("ProfessionsFrame.Show", Request, Recipes)
    EventRegistry:RegisterCallback("ProfessionsFrame.Hide", Deactivate, Recipes)
    EventRegistry:RegisterCallback("Professions.ProfessionSelected", Deactivate, Recipes)
    EventRegistry:RegisterCallback("Professions.ShowSelectedCraftingPage", Deactivate, Recipes)
    Request()
end

-- The window can change to another list while it stays open, and Blizzard announces a
-- selection only when the profession changes, so a same-profession list needs these.
local function WatchLists(on)
    if on == watchingLists then return end
    watchingLists = on
    if on then
        T.module:RegisterEvent("TRADE_SKILL_SHOW", Deactivate)
        T.module:RegisterEvent("TRADE_SKILL_DATA_SOURCE_CHANGED", Request)
    else
        T.module:UnregisterEvent("TRADE_SKILL_SHOW")
        T.module:UnregisterEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    end
end

function Recipes.Apply()
    WatchLists(TabOn())
    if not TabOn() then
        HideAll()
        return
    end
    if not installed and not installing and EventUtil and EventUtil.ContinueOnAddOnLoaded then
        installing = true
        EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", Install)
    end
    if installed then Request() end
    Recipes.QueueDraw()
end

function Recipes.Teardown()
    WatchLists(false)
    HideAll()
end

---------------------------------------------------------------------------------
-- The trainer read
---------------------------------------------------------------------------------
-- In combat with the table not built, Ensure waits, and the module queues another
-- read when it arrives. With the window closed by then, that read finds no trainer.
function Recipes.ReadTrainer(services)
    if not (TabOn() and GetTrainerServiceSkillReq) then return end
    local skillByName = {}
    for _, profession in ipairs(Professions()) do skillByName[profession.name] = profession.skill end
    local reqs = {}
    for index, service in ipairs(services) do
        local skill, rank = GetTrainerServiceSkillReq(service.index)
        reqs[index] = { skill = skill, rank = rank }
    end
    local skill = Rules.TrainerSkill(reqs, skillByName)
    if not skill then return end
    local built = Ensure(skill)
    if not built then return end
    if Rules.ApplyReads(services, reqs, built.rows, T.NameOf, T.Store().recipeReads) then Recipes.QueueDraw() end
end
