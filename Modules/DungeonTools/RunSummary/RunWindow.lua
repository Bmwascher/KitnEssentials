-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/DungeonTools/RunSummary/RunWindow.lua           ║
-- ║  Purpose: The Run Summary window. Built on first open,   ║
-- ║           and it touches nothing protected, so it works  ║
-- ║           in combat.                                     ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@type RunSummary
local RS = KitnEssentials:GetModule("RunSummary")
local Rules = KE.RunRules

local WIDTH, HEIGHT, TITLE_H, TABS_H, LIST_W = 680, 470, 32, 28, 238
local BODY_H = HEIGHT - TITLE_H - TABS_H
local NOT_KEPT = "not kept for this run"

local function Muted(text)
    return "|cff9d9d9d" .. text .. "|r"
end
RS.MutedText = Muted

local function DateText(at)
    return at and date("%m/%d", at) or ""
end

local function Plural(count, word)
    return count .. " " .. word .. (count == 1 and "" or "s")
end

---------------------------------------------------------------------------------
-- A scrolling list of pooled rows
---------------------------------------------------------------------------------

local Pane = {}
Pane.__index = Pane

local function NewPane(parent, width)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetSize(width, BODY_H)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(width - 10, 1)
    scroll:SetScrollChild(child)
    local bar = KE.GUI.CreateScrollbar(scroll, {
        width = 6,
        padding = { top = 2, bottom = 2, right = 1 },
        scrollStep = 30,
        anchorToScrollFrame = true,
    })
    return setmetatable({ scroll = scroll, child = child, bar = bar, width = width - 10, rows = {}, used = 0, y = 0 }, Pane)
end

function Pane:Reset()
    for i = 1, self.used do self.rows[i]:Hide() end
    self.used, self.y = 0, 0
end

function Pane:SetShown(shown)
    self.scroll:SetShown(shown)
    if not shown then self.bar:Hide() end
end

local function NewRow(pane)
    local row = CreateFrame("Button", nil, pane.child)
    row.texts, row.pills = {}, {}
    row.shade = row:CreateTexture(nil, "BACKGROUND")
    row.shade:SetAllPoints()
    row.shade:SetColorTexture(1, 1, 1, 0.08)
    row.hover = row:CreateTexture(nil, "HIGHLIGHT")
    row.hover:SetAllPoints()
    row.hover:SetColorTexture(1, 1, 1, 0.05)
    return row
end

local function RowPill(row, index)
    local pill = row.pills[index]
    if not pill then
        pill = CreateFrame("Button", nil, row)
        pill:SetHeight(18)
        local back = pill:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints()
        back:SetColorTexture(1, 1, 1, 0.1)
        pill.label = pill:CreateFontString(nil, "OVERLAY")
        KE:ApplyFontToText(pill.label, nil, 11, "OUTLINE")
        pill.label:SetPoint("CENTER")
        row.pills[index] = pill
    end
    return pill
end

-- cols: { text, x, width, right, size, wrap }. opts: height, indent, selected,
-- onClick, link (an item link for the tooltip), pills ({ text, fn }).
function Pane:Add(cols, opts)
    opts = opts or {}
    local index = self.used + 1
    self.used = index
    local row = self.rows[index]
    if not row then
        row = NewRow(self)
        self.rows[index] = row
    end
    local indent = opts.indent or 0
    local rowWidth = self.width - indent
    local height = opts.height or 18
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", self.child, "TOPLEFT", indent, -self.y)
    row:SetWidth(rowWidth)
    for i, col in ipairs(cols) do
        local text = row.texts[i]
        if not text then
            text = row:CreateFontString(nil, "OVERLAY")
            row.texts[i] = text
        end
        KE:ApplyFontToText(text, nil, col.size or 12, "OUTLINE")
        local x = col.x or 4
        text:ClearAllPoints()
        text:SetPoint("TOPLEFT", row, "TOPLEFT", x, -(col.y or 2))
        text:SetWidth(col.width or (rowWidth - x - 4))
        text:SetJustifyH(col.right and "RIGHT" or "LEFT")
        text:SetWordWrap(col.wrap and true or false)
        text:SetText(col.text or "")
        text:Show()
        if col.wrap then
            local needed = text:GetStringHeight() + (col.y or 2) + 2
            if needed > height then height = needed end
        end
    end
    for i = #cols + 1, #row.texts do row.texts[i]:Hide() end

    local pills = opts.pills or {}
    local right = -4
    for i, spec in ipairs(pills) do
        local pill = RowPill(row, i)
        pill.label:SetText(spec.text)
        local pillWidth = pill.label:GetStringWidth() + 12
        pill:SetWidth(pillWidth)
        pill:ClearAllPoints()
        pill:SetPoint("TOPRIGHT", row, "TOPRIGHT", right, -1)
        pill:SetScript("OnClick", spec.fn)
        pill:Show()
        right = right - pillWidth - 4
    end
    for i = #pills + 1, #row.pills do row.pills[i]:Hide() end

    row:SetHeight(height)
    row.shade:SetShown(opts.selected and true or false)
    row:SetScript("OnClick", opts.onClick)
    local link = opts.link
    row:SetScript("OnEnter", link and function(frame)
        GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(link)
        GameTooltip:Show()
    end or nil)
    row:SetScript("OnLeave", link and function() GameTooltip:Hide() end or nil)
    row:EnableMouse(opts.onClick ~= nil or link ~= nil or #pills > 0)
    row:Show()
    self.y = self.y + height
end

function Pane:Gap(size)
    self.y = self.y + size
end

function Pane:Finish()
    self.child:SetHeight(math.max(self.y, 1))
    self.bar:UpdateVisibility(self.y, BODY_H)
end

---------------------------------------------------------------------------------
-- Shared texts
---------------------------------------------------------------------------------

function RS:ClassColored(name, class)
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color and color.colorStr then return "|c" .. color.colorStr .. name .. "|r" end
    return name
end

local function TeamText(run)
    if not run or run.teamSecret then return NOT_KEPT end
    local names = {}
    for name, class in pairs(run.team or {}) do
        names[#names + 1] = { sort = name, text = RS:ClassColored(name, class) }
    end
    table.sort(names, function(a, b) return a.sort < b.sort end)
    local parts = { "you" }
    for _, entry in ipairs(names) do parts[#parts + 1] = entry.text end
    return table.concat(parts, ", ")
end

function RS:DropRows(store, run, bossName)
    local rows = {}
    for enc, text in pairs(run.drops or {}) do
        local record = store.kills[enc]
        if not bossName or (record and record.name == bossName) then
            for _, drop in ipairs(self:DropList(text)) do rows[#rows + 1] = drop end
        end
    end
    return rows
end

---------------------------------------------------------------------------------
-- Dungeons tab
---------------------------------------------------------------------------------

function RS:SortedPlaces(store)
    local places = {}
    for place, record in pairs(store.dungeons) do
        places[#places + 1] = { place = place, record = record, rollup = Rules.Rollup(store.runs, place) }
    end
    table.sort(places, function(a, b) return (a.record.name or "") < (b.record.name or "") end)
    return places
end

local function PlaceRow(pane, entry, meta, selected, onClick)
    pane:Add({
        { text = entry.record.name or "", size = 13 },
        { text = Muted(meta), y = 18, size = 11 },
    }, { height = 36, selected = selected, onClick = onClick })
end

function RS:DrawKillRows(store, pane, boss)
    for _, kill in ipairs(boss.kills) do
        local run = store.open and store.open.id == kill.run and store.open or Rules.FindRun(store.runs, kill.run)
        local detail = TeamText(run)
        if run then
            local drops = self:DropRows(store, run, boss.name)
            for _, drop in ipairs(drops) do
                detail = detail .. "\n" .. drop.link .. " " .. Muted(drop.who)
            end
        end
        pane:Add({
            { text = Muted(DateText(kill.at)), x = 12, width = 60 },
            { text = kill.took and Rules.FormatTime(kill.took) or "", x = 76, width = 50 },
            { text = detail, x = 130, wrap = true, size = 11 },
        })
    end
    pane:Add({
        { text = Muted("The latest " .. #boss.kills .. " of " .. boss.n .. " kills (the last " .. Rules.MAX_KILLS .. " are kept)."), x = 12, size = 11 },
    })
end

function RS:DrawDungeons(store)
    local left, right = self.panes.left, self.panes.right
    local places = self:SortedPlaces(store)
    if #places == 0 then
        left:Add({ { text = Muted("No runs yet.") } })
        return
    end
    local selected = places[1]
    for _, entry in ipairs(places) do
        if entry.place == self.winPlace then selected = entry end
    end
    self.winPlace = selected.place
    for _, entry in ipairs(places) do
        local best = entry.record.best
        local meta = Plural(entry.record.runs, "run") .. (best and best.clear and (", best " .. Rules.FormatTime(best.clear)) or "")
            .. ", " .. Rules.Short(entry.rollup.xpHour) .. " XP per hour"
        PlaceRow(left, entry, meta, entry == selected, function()
            self.winPlace, self.winBoss = entry.place, nil
            self:DrawWindowTab()
        end)
    end

    local record, rollup = selected.record, selected.rollup
    local best = record.best
    right:Add({ { text = record.name or "", size = 17 } }, { height = 24 })
    local lastRun
    for _, run in ipairs(store.runs) do
        if Rules.PlaceIndex(run.map, run.name) == selected.place then
            lastRun = run
            break
        end
    end
    local sub = Plural(record.runs, "run") .. (lastRun and (", last " .. DateText(lastRun.left)) or "") .. "."
    if best then sub = sub .. " Best run killed " .. (best.bosses == 1 and "1 boss" or (best.bosses .. " bosses")) .. "." end
    right:Add({ { text = Muted(sub), size = 11 } })
    right:Gap(6)
    local stats = {
        { best and best.clear and KE:Gold(Rules.FormatTime(best.clear)) or "-", "Best clear" },
        { Rules.Short(rollup.xpHour), "XP per hour" },
        { Rules.PlainCoins(rollup.coinsHour), "Coins per hour" },
        { Rules.Short(rollup.xpRun), "XP per run" },
        { Rules.PlainCoins(rollup.coinsRun), "Coins per run" },
    }
    local cols = {}
    for i, stat in ipairs(stats) do
        local x = 4 + (i - 1) * 85
        cols[#cols + 1] = { text = stat[1], x = x, width = 82, size = 12 }
        cols[#cols + 1] = { text = Muted(stat[2]), x = x, y = 20, width = 82, size = 10 }
    end
    right:Add(cols, { height = 36 })
    right:Gap(6)
    right:Add({
        { text = Muted("Boss"), x = 4, width = 200 },
        { text = Muted("Kills"), x = 210, width = 50 },
        { text = Muted("Record"), x = 264, width = 70 },
        { text = Muted("Last"), x = 338, width = 70 },
    })
    local map = type(selected.place) == "number" and selected.place or 0
    for _, boss in ipairs(Rules.MergeKills(store.kills, map, Rules.MAX_KILLS)) do
        local isOpen = self.winBoss == boss.name
        right:Add({
            { text = boss.name, x = 4, width = 200 },
            { text = tostring(boss.n), x = 210, width = 50 },
            { text = boss.best and Rules.FormatTime(boss.best) or "-", x = 264, width = 70 },
            { text = Muted(DateText(boss.kills[1] and boss.kills[1].at)), x = 338, width = 70 },
        }, {
            selected = isOpen,
            onClick = function()
                self.winBoss = (not isOpen) and boss.name or nil
                self:DrawWindowTab()
            end,
        })
        if isOpen then self:DrawKillRows(store, right, boss) end
    end
end

---------------------------------------------------------------------------------
-- Runs tab
---------------------------------------------------------------------------------

local function SectionHead(pane, text)
    pane:Gap(4)
    pane:Add({ { text = Muted(text), size = 10 } }, { indent = 10, height = 16 })
end

function RS:DrawRunCard(store, pane, run)
    local outcome = run.outcome or { kind = "left" }
    local headline = Rules.CardHead(outcome, run.name, run)
    if outcome.kind == "faster" or outcome.kind == "more" or outcome.kind == "first" then headline = KE:Gold(headline) end
    pane:Add({ { text = headline, size = 13, width = 480 } }, {
        indent = 10,
        height = 22,
        pills = {
            { text = "Copy", fn = function() self:ShowCopyBox(run) end },
            { text = "Guild", fn = function() self:PostRun(run.id, "guild") end },
            { text = "Party", fn = function() self:PostRun(run.id, "party") end },
        },
    })
    local when = date("%b ", run.entered) .. tonumber(date("%d", run.entered)) .. date(", %H:%M", run.entered)
    pane:Add({ { text = Muted(Rules.CardSub(run, when)), size = 11 } }, { indent = 10 })

    SectionHead(pane, "SPLITS")
    pane:Add({
        { text = Muted("Boss"), x = 4, width = 260, size = 11 },
        { text = Muted("At"), x = 270, width = 70, right = true, size = 11 },
        { text = Muted(run.par and run.par.source ~= "best" and run.par.who and ("vs " .. run.par.who) or "vs best"), x = 345, width = 70, right = true, size = 11 },
        { text = Muted("Fight"), x = 420, width = 70, right = true, size = 11 },
    }, { indent = 10 })
    for _, split in ipairs(self:RunSplits(store, run)) do
        local pace = ""
        if split.pace then
            pace = (split.pace < 0 and "-" or "+") .. Rules.FormatTime(math.abs(split.pace))
        end
        pane:Add({
            { text = split.name or "", x = 4, width = 260 },
            { text = Rules.FormatTime(split.at), x = 270, width = 70, right = true },
            { text = pace, x = 345, width = 70, right = true },
            { text = split.took and Rules.FormatTime(split.took) or "", x = 420, width = 70, right = true },
        }, { indent = 10 })
    end

    SectionHead(pane, "TEAM")
    pane:Add({ { text = TeamText(run), wrap = true } }, { indent = 10 })

    SectionHead(pane, "DROPS AND WINNERS")
    local drops = self:DropRows(store, run)
    local item = run.item
    if #drops == 0 then
        pane:Add({ { text = Muted("Nothing rolled on.") } }, { indent = 10 })
    else
        for _, drop in ipairs(drops) do
            pane:Add({ { text = drop.link .. " " .. Muted(drop.who) } }, { indent = 10, link = drop.link })
            if drop.link == item then item = nil end
        end
    end

    SectionHead(pane, "THE REST")
    local coins = (run.coins or 0) > 0 and self:CoinText(run.coins) or nil
    pane:Add({ { text = Rules.CardRest(run, coins, item), wrap = true } }, { indent = 10 })
    pane:Gap(6)
end

function RS:DrawRuns(store)
    local pane = self.panes.full
    pane:Add({
        { text = Muted("Date"), x = 4, width = 58 },
        { text = Muted("Dungeon"), x = 66, width = 220 },
        { text = Muted("Time"), x = 290, width = 70, right = true },
        { text = Muted("Boss"), x = 365, width = 50, right = true },
        { text = Muted("Deaths"), x = 420, width = 55, right = true },
        { text = Muted("XP"), x = 480, width = 80, right = true },
        { text = Muted("Coins"), x = 565, width = 95, right = true },
    })
    for _, run in ipairs(store.runs) do
        local isOpen = self.winRun == run.id
        local deaths = 0
        for _, count in pairs(run.deaths or {}) do deaths = deaths + count end
        pane:Add({
            { text = Muted(DateText(run.left or run.entered)), x = 4, width = 58 },
            { text = run.name or "", x = 66, width = 220 },
            { text = Rules.FormatTime(run.clear or run.inside or 0), x = 290, width = 70, right = true },
            { text = tostring(run.bosses or 0), x = 365, width = 50, right = true },
            { text = tostring(deaths), x = 420, width = 55, right = true },
            { text = Rules.Short(run.xp), x = 480, width = 80, right = true },
            { text = Rules.PlainCoins(run.coins), x = 565, width = 95, right = true },
        }, {
            selected = isOpen,
            onClick = function()
                self.winRun = (not isOpen) and run.id or nil
                self:DrawWindowTab()
            end,
        })
        if isOpen then self:DrawRunCard(store, pane, run) end
    end
    pane:Add({ { text = Muted("The latest " .. Rules.MAX_RUNS .. " runs on this character are kept."), size = 11 } })
end

---------------------------------------------------------------------------------
-- This Hour tab
---------------------------------------------------------------------------------

local function HourBar(count)
    local parts = {}
    for i = 1, Rules.HOUR_CAP do
        local color = i <= count and "217:138:43" or "60:60:60"
        parts[i] = "|TInterface\\Buttons\\WHITE8x8:10:40:0:0:8:8:0:8:0:8:" .. color .. "|t"
    end
    return table.concat(parts, " ")
end

function RS:DrawHour()
    local pane = self.panes.full
    local account = self:Account()
    local list = account and account.hour or {}
    local now = time()
    Rules.PruneHour(list, now)
    local count, frees = Rules.HourCount(list, now)
    pane:Add({ { text = count .. " of " .. Rules.HOUR_CAP .. " new instances this hour", size = 17, x = 12 } }, { height = 24 })
    local note = count > 0 and ("The next one frees in " .. Rules.FormatTime(frees) .. ". ") or ""
    pane:Add({ { text = Muted(note .. "All your characters that have this module on are counted."), x = 12, size = 11 } })
    pane:Gap(4)
    pane:Add({ { text = HourBar(count), x = 12 } })
    pane:Add({ { text = Muted("The account can enter " .. Rules.HOUR_CAP .. " new instances an hour. You are warned at " .. Rules.HOUR_WARN_AT .. " of " .. Rules.HOUR_CAP .. "."), x = 12, size = 11 } })
    pane:Gap(6)
    pane:Add({
        { text = Muted("Dungeon"), x = 12, width = 380 },
        { text = Muted("Entered"), x = 400, width = 100 },
        { text = Muted("Frees in"), x = 505, width = 100 },
    })
    local own = self:FullName("player")
    for i = #list, 1, -1 do
        local entry = list[i]
        local name = entry.name or ""
        if entry.who and own and entry.who ~= own then name = name .. ", on an alt" end
        pane:Add({
            { text = name, x = 12, width = 380 },
            { text = Muted(math.floor((now - entry.at) / 60) .. "m ago"), x = 400, width = 100 },
            { text = Rules.FormatTime(entry.at + Rules.HOUR - now), x = 505, width = 100 },
        })
    end
    pane:Gap(8)
    pane:Add({ { text = Muted("Walking back into a copy you have not reset does not count, and neither does a /reload inside one."), x = 12, size = 11, wrap = true } })
end

---------------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------------

function RS:VisibleTabs()
    local tabs = { "Dungeons", "Runs" }
    if self.BuildGuildTab and self.db.ShareBoard then tabs[#tabs + 1] = "Guild" end
    tabs[#tabs + 1] = "This Hour"
    return tabs
end

function RS:DrawWindowTab()
    local f = self.window
    if not f or not f:IsShown() then return end
    local store = self:Store()
    if not store then return end
    local panes = self.panes
    panes.left:Reset()
    panes.right:Reset()
    panes.full:Reset()
    local visible, known = self:VisibleTabs(), false
    for _, name in ipairs(visible) do
        if name == self.winTab then known = true end
    end
    if not known then self.winTab = "Dungeons" end
    self:PaintTabs(visible)
    local split = self.winTab == "Dungeons" or self.winTab == "Guild"
    panes.left:SetShown(split)
    panes.right:SetShown(split)
    panes.full:SetShown(not split)
    if self.winTab == "Dungeons" then
        self:DrawDungeons(store)
    elseif self.winTab == "Runs" then
        self:DrawRuns(store)
    elseif self.winTab == "Guild" then
        self:BuildGuildTab(store, panes.left, panes.right)
    else
        self:DrawHour()
    end
    if split then
        panes.left:Finish()
        panes.right:Finish()
    else
        panes.full:Finish()
    end
end

function RS:PaintTabs(visible)
    local f = self.window
    local theme = KE.Theme
    local x = 8
    for i, tab in ipairs(f.tabs) do
        local name = visible[i]
        tab:SetShown(name ~= nil)
        if name then
            tab.tabName = name
            tab.label:SetText(name)
            local tabWidth = tab.label:GetStringWidth() + 20
            tab:SetWidth(tabWidth)
            tab:ClearAllPoints()
            tab:SetPoint("TOPLEFT", f, "TOPLEFT", x, -TITLE_H)
            x = x + tabWidth + 4
            local active = name == self.winTab
            tab.underline:SetShown(active)
            tab.underline:SetColorTexture(theme.accent[1], theme.accent[2], theme.accent[3], 1)
            local color = active and theme.textPrimary or theme.textSecondary
            tab.label:SetTextColor(color[1], color[2], color[3], 1)
        end
    end
end

function RS:PaintWindowTheme()
    local f = self.window
    if not f then return end
    local theme = KE.Theme
    f.bg:SetColorTexture(theme.bgDark[1], theme.bgDark[2], theme.bgDark[3], 0.97)
    f.titleBack:SetColorTexture(theme.bgMedium[1], theme.bgMedium[2], theme.bgMedium[3], 1)
    f.title:SetTextColor(theme.accent[1], theme.accent[2], theme.accent[3], 1)
    for _, pane in pairs(self.panes) do pane.bar:ApplyThemeColors() end
    if f:IsShown() then self:PaintTabs(self:VisibleTabs()) end
end

function RS:ShowCopyBox(run)
    local store = self:Store()
    if not store then return end
    local box = self.window.copyBox
    box:SetText(table.concat(self:PostLinesFor(store, run), "\n"))
    box:GetParent():Show()
    box:SetFocus()
    box:HighlightText()
end

function RS:BuildWindow()
    if self.window then return self.window end
    local f = CreateFrame("Frame", "KitnEssentialsRunSummaryWindow", UIParent)
    self.window = f
    f:SetSize(WIDTH, HEIGHT)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:Hide()
    local special = _G.UISpecialFrames
    if special then special[#special + 1] = f:GetName() end
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    KE:AddBorders(f, { 0, 0, 0, 1 })

    local titleBar = CreateFrame("Frame", nil, f)
    titleBar:SetPoint("TOPLEFT")
    titleBar:SetPoint("TOPRIGHT")
    titleBar:SetHeight(TITLE_H)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() f:StartMoving() end)
    titleBar:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    f.titleBack = titleBar:CreateTexture(nil, "BACKGROUND")
    f.titleBack:SetAllPoints()
    f.title = titleBar:CreateFontString(nil, "OVERLAY")
    KE:ApplyFontToText(f.title, nil, 15, "OUTLINE")
    f.title:SetPoint("LEFT", titleBar, "LEFT", 10, 0)
    f.title:SetText("Run Summary")

    local close = CreateFrame("Button", nil, titleBar)
    close:SetSize(TITLE_H, TITLE_H)
    close:SetPoint("RIGHT")
    close.label = close:CreateFontString(nil, "OVERLAY")
    KE:ApplyFontToText(close.label, nil, 13, "OUTLINE")
    close.label:SetPoint("CENTER")
    close.label:SetText("x")
    close:SetScript("OnClick", function() f:Hide() end)

    f.tabs = {}
    for i = 1, 4 do
        local tab = CreateFrame("Button", nil, f)
        tab:SetHeight(TABS_H)
        tab.label = tab:CreateFontString(nil, "OVERLAY")
        KE:ApplyFontToText(tab.label, nil, 12, "OUTLINE")
        tab.label:SetPoint("CENTER")
        tab.underline = tab:CreateTexture(nil, "OVERLAY")
        tab.underline:SetPoint("BOTTOMLEFT")
        tab.underline:SetPoint("BOTTOMRIGHT")
        tab.underline:SetHeight(2)
        tab:SetScript("OnClick", function(button)
            self.winTab = button.tabName
            self:DrawWindowTab()
        end)
        f.tabs[i] = tab
    end

    local top = TITLE_H + TABS_H
    self.panes = {
        left = NewPane(f, LIST_W),
        right = NewPane(f, WIDTH - LIST_W),
        full = NewPane(f, WIDTH),
    }
    self.panes.left.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -top)
    self.panes.right.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", LIST_W, -top)
    self.panes.full.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -top)

    local copy = CreateFrame("Frame", nil, f)
    copy:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 8, 8)
    copy:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 8)
    copy:SetHeight(70)
    copy:SetFrameLevel(f:GetFrameLevel() + 20)
    copy:Hide()
    local copyBack = copy:CreateTexture(nil, "BACKGROUND")
    copyBack:SetAllPoints()
    copyBack:SetColorTexture(0, 0, 0, 0.95)
    local box = CreateFrame("EditBox", nil, copy)
    box:SetPoint("TOPLEFT", copy, "TOPLEFT", 6, -6)
    box:SetPoint("BOTTOMRIGHT", copy, "BOTTOMRIGHT", -6, 6)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(_G.ChatFontNormal)
    box:SetScript("OnEscapePressed", function() copy:Hide() end)
    f.copyBox = box

    self:PaintWindowTheme()
    return f
end

function RS:OpenWindow(tab, runId)
    local f = self:BuildWindow()
    self.winTab = tab or self.winTab or "Dungeons"
    if runId then self.winRun = runId end
    f:Show()
    self:DrawWindowTab()
end

function RS:RefreshWindow(kind)
    if kind == "close" or kind == "kill" or kind == "open" then self:DrawWindowTab() end
end

---------------------------------------------------------------------------------
-- Clear History
---------------------------------------------------------------------------------

-- The hour list stays, since the game's count does not reset. An open run goes on, and
-- its rows need the boss names the kills held. A race is gone with the row that could
-- clear it.
function RS:ClearHistory()
    local store = self:Store(true)
    if not store then return end
    local open = store.open
    local account = self:Account(open ~= nil)
    if open and account then
        for _, list in ipairs({ self:RunSplits(store, open), self:ParSplits(store, open) or {} }) do
            for _, split in ipairs(list) do
                if split.name then Rules.AddName(account.names, split.enc, split.name) end
            end
        end
    end
    store.runs, store.kills, store.dungeons = {}, {}, {}
    store.pending, store.race = nil, nil
    if account then account.board = {} end
    self.winRun, self.winBoss, self.winPlace = nil, nil, nil
    self:Changed("open")
end
