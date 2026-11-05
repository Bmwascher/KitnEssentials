-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/DungeonTools/RunSummary/RunTimer.lua            ║
-- ║  Purpose: The optional timer: clock, pace against par,   ║
-- ║           boss list, deaths, coins and XP.               ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@type RunSummary
local RS = KitnEssentials:GetModule("RunSummary")
local Rules = KE.RunRules

local WIDTH, COLLAPSED_W, COLLAPSED_H, PAD = 260, 200, 46, 8
local BAR_W = WIDTH - PAD * 2
local ROW_H = 16
local GREEN, AMBER = { 0.247, 0.682, 0.369 }, { 0.851, 0.541, 0.169 }
local GREEN_HEX, AMBER_HEX, MUTED_HEX = "ff3fae5e", "ffd98a2b", "ff9d9d9d"
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t "

local function Hex(hex, text)
    return "|c" .. hex .. text .. "|r"
end

local function PaceText(pace)
    if not pace then return "" end
    if pace < 0 then return Hex(GREEN_HEX, "-" .. Rules.FormatTime(-pace)) end
    return Hex(AMBER_HEX, "+" .. Rules.FormatTime(pace))
end

local function MakeText(parent, size)
    local text = parent:CreateFontString(nil, "OVERLAY")
    KE:ApplyFontToText(text, nil, size, "OUTLINE")
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    return text
end

local function PaintTheme(frame)
    local theme = KE.Theme
    frame.bg:SetColorTexture(theme.bgDark[1], theme.bgDark[2], theme.bgDark[3], 0.9)
    frame.barBack:SetColorTexture(theme.bgMedium[1], theme.bgMedium[2], theme.bgMedium[3], 1)
    frame.title:SetTextColor(theme.accent[1], theme.accent[2], theme.accent[3], 1)
end

function RS:BuildTimer()
    if self.timerFrame then return self.timerFrame end
    local f = CreateFrame("Button", "KitnEssentialsRunSummaryTimer", UIParent)
    self.timerFrame = f
    f:SetSize(WIDTH, 220)
    f:SetClampedToScreen(true)
    f:Hide()
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    KE:AddBorders(f, { 0, 0, 0, 1 })
    f:SetScript("OnClick", function()
        if self.db.TimerCollapsed then
            self:SetTimerCollapsed(false)
        elseif self.OpenWindow then
            self:OpenWindow()
        end
    end)

    f.titleBar = CreateFrame("Button", nil, f)
    f.titleBar:SetPoint("TOPLEFT")
    f.titleBar:SetPoint("TOPRIGHT")
    f.titleBar:SetHeight(24)
    f.titleBar:SetScript("OnClick", function() self:SetTimerCollapsed(true) end)

    f.title = MakeText(f, 13)
    f.clock = MakeText(f, 26)
    f.pace = MakeText(f, 16)
    f.pace:SetJustifyH("RIGHT")
    f.note = MakeText(f, 11)
    f.more = MakeText(f, 11)
    f.message = MakeText(f, 11)
    f.party = MakeText(f, 11)
    f.deaths = MakeText(f, 11)
    f.gains = MakeText(f, 11)
    f.rows = {}

    f.bar = CreateFrame("StatusBar", nil, f)
    f.bar:SetSize(BAR_W, 12)
    f.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    f.bar:SetMinMaxValues(0, 1)
    f.bar:EnableMouse(false)
    f.barBack = f.bar:CreateTexture(nil, "BACKGROUND")
    f.barBack:SetAllPoints()
    -- The scale is 125% of par, so par sits at 80% of the bar.
    f.tick = f.bar:CreateTexture(nil, "OVERLAY")
    f.tick:SetColorTexture(1, 1, 1, 0.9)
    f.tick:SetSize(1, 12)
    f.tick:SetPoint("LEFT", f.bar, "LEFT", math.floor(BAR_W / Rules.BAR_SCALE), 0)

    PaintTheme(f)
    KE:ApplyFramePosition(f, self.db.Position, self.db)
    if KE.EditMode then
        KE.EditMode:RegisterElement({
            key = "RunSummary",
            displayName = "Run Summary",
            frame = f,
            module = self,
            getPosition = function() return self.db.Position end,
            setPosition = function(pos)
                self.db.Position = pos
                KE:ApplyFramePosition(f, self.db.Position, self.db)
            end,
            getParentFrame = function()
                return KE:ResolveAnchorFrame(self.db.anchorFrameType, self.db.ParentFrame)
            end,
            guiPath = "RunSummary",
        })
    end
    return f
end

local function BossRow(f, index)
    local row = f.rows[index]
    if not row then
        row = { left = MakeText(f, 12), right = MakeText(f, 12) }
        row.right:SetJustifyH("RIGHT")
        f.rows[index] = row
    end
    return row
end

local function Place(f, region, y, height)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -y)
    region:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, -y)
    region:SetHeight(height)
    region:Show()
    return y + height
end

-- view: title, clock, pace, barValue, barColor, note, rows, extra, message, party, deaths,
-- gains, and compact, the collapsed form's second row.
function RS:DrawTimer(view)
    local f = self.timerFrame
    local collapsed = self.db.TimerCollapsed
    KE:ApplyFontToText(f.clock, nil, collapsed and 18 or 26, "OUTLINE")
    KE:ApplyFontToText(f.pace, nil, collapsed and 15 or 16, "OUTLINE")
    KE:ApplyFontToText(f.gains, nil, collapsed and 12 or 11, "OUTLINE")
    f.title:SetText(view.title)
    f.clock:SetText(view.clock)
    f.title:ClearAllPoints()
    f.clock:ClearAllPoints()
    f.pace:ClearAllPoints()

    local regions = { f.note, f.more, f.message, f.party, f.deaths, f.gains, f.bar }
    for _, region in ipairs(regions) do region:Hide() end
    for _, row in ipairs(f.rows) do
        row.left:Hide()
        row.right:Hide()
    end
    f.pace:SetText(view.pace or "")
    f.pace:Show()

    if collapsed then
        f:SetSize(COLLAPSED_W, COLLAPSED_H)
        f.titleBar:Hide()
        f.title:Hide()
        f.clock:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -4)
        f.pace:SetPoint("LEFT", f.clock, "RIGHT", 8, 0)
        Place(f, f.gains, 25, 16)
        f.gains:SetText(view.compact or "")
        return
    end

    f.titleBar:Show()
    f.title:Show()
    f.title:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -PAD)
    f.title:SetWidth(WIDTH - PAD * 2)
    f.clock:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -(PAD + 18))
    f.pace:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, -(PAD + 24))

    local y = PAD + 18 + 30
    if view.barValue then
        y = Place(f, f.bar, y, 12) + 4
        f.barPixel = nil
        self:SetBar(view.barValue, view.barColor)
    end
    y = Place(f, f.note, y, ROW_H)
    f.note:SetText(view.note or "")

    for i, boss in ipairs(view.rows or {}) do
        local row = BossRow(f, i)
        row.left:SetText(boss.left)
        row.right:SetText(boss.right)
        Place(f, row.left, y, ROW_H)
        y = Place(f, row.right, y, ROW_H)
    end
    if (view.extra or 0) > 0 then
        y = Place(f, f.more, y, ROW_H)
        f.more:SetText(Hex(MUTED_HEX, "+" .. view.extra .. " more"))
    end
    if view.message then
        y = Place(f, f.message, y, ROW_H)
        f.message:SetText(Hex(MUTED_HEX, view.message))
    end
    if view.party then
        y = Place(f, f.party, y, ROW_H)
        f.party:SetText(view.party)
    end
    y = Place(f, f.deaths, y, 14)
    f.deaths:SetText(view.deaths or "")
    y = Place(f, f.gains, y, 14)
    f.gains:SetText(view.gains or "")
    f:SetSize(WIDTH, y + PAD)
end

-- Moves one pixel about every 9 seconds, so SetValue runs only on a new pixel.
function RS:SetBar(value, color)
    local f = self.timerFrame
    -- Par can pass between two pixels, and the color turns at par.
    if color and color ~= f.barTint then
        f.barTint = color
        f.bar:SetStatusBarColor(color[1], color[2], color[3], 1)
    end
    local pixel = math.floor(value * BAR_W)
    if pixel == f.barPixel then return end
    f.barPixel = pixel
    f.bar:SetValue(value)
end

local function BarValue(par, elapsed)
    -- A best saved from a kill whose fight start was never seen has a clear of 0.
    if par.clear <= 0 then return 1 end
    local value = elapsed / (par.clear * Rules.BAR_SCALE)
    if value > 1 then return 1 end
    return value
end

local function ParWords(par, elapsed)
    local who = par.source ~= "best" and par.who or "your best"
    if elapsed <= par.clear then
        return Rules.FormatTime(par.clear - elapsed) .. " to beat " .. who, GREEN
    end
    return Rules.FormatTime(elapsed - par.clear) .. " past " .. who, AMBER
end

function RS:FootTexts(open)
    local deaths = Rules.DeathsText(open, false) or ""
    local gains = {}
    if (open.coins or 0) > 0 then gains[#gains + 1] = self:CoinText(open.coins) end
    if (open.xp or 0) > 0 then gains[#gains + 1] = Rules.Commas(open.xp) .. " XP" end
    return deaths, table.concat(gains, ", ")
end

function RS:CompactText(open)
    local bosses = open.bosses or 0
    local parts = { bosses == 1 and "1 boss" or (bosses .. " bosses") }
    if (open.coins or 0) > 0 then parts[#parts + 1] = self:CoinText(open.coins) end
    if (open.xp or 0) > 0 then parts[#parts + 1] = Rules.Commas(open.xp) .. " XP" end
    return Hex(MUTED_HEX, table.concat(parts, "  "))
end

function RS:TimerRows(store, open, runSplits, parSplits)
    local journal = self.JournalFor and self:JournalFor(store, open.map)
    local learned = Rules.MergeKills(store.kills, open.map, 0)
    local all = Rules.BossRows(journal, parSplits, learned, runSplits)
    local shown, extra = Rules.CapRows(all, Rules.ROW_CAP)
    local rows, nextDone = {}, false
    for i, boss in ipairs(shown) do
        local left, right
        if boss.done then
            left = CHECK .. Hex(MUTED_HEX, boss.name)
            right = Rules.FormatTime(boss.done)
            if boss.isNew then
                right = right .. " " .. Hex(MUTED_HEX, "new")
            elseif boss.pace then
                right = right .. " " .. PaceText(boss.pace)
            end
        elseif not nextDone then
            nextDone = true
            left, right = boss.name, boss.par and Rules.FormatTime(boss.par) or ""
        else
            left, right = Hex(MUTED_HEX, boss.name), Hex(MUTED_HEX, boss.par and Rules.FormatTime(boss.par) or "")
        end
        rows[i] = { left = left, right = right }
    end
    return rows, extra, #all == 0 and "Bosses appear here as they die." or nil
end

function RS:PaintTimer(store, open)
    local runSplits = self:RunSplits(store, open)
    local parSplits = self:ParSplits(store, open)
    local frozen = Rules.IsFrozen(self:LastKnownBoss(store, open), runSplits)
    self.timerFrozen = frozen
    local par = open.par
    local elapsed = frozen and open.clear or Rules.ClearTime(open, time()) or 0
    local view = { title = open.name, clock = Rules.FormatTime(elapsed), pace = PaceText(open.pace) }
    if frozen then
        local record = store.dungeons[Rules.PlaceIndex(open.map, open.name)]
        local race = par and par.source ~= "best" and { who = par.who, clear = par.clear } or nil
        view.note = Rules.ResultText(Rules.Outcome(open, record and record.best, true), open.clear, race)
    elseif not open.clockAt then
        view.note = "Starts on your first pull"
    elseif not par then
        view.note = "Setting the pace. No par until this run ends."
    end
    if par and par.clear then
        view.barValue = BarValue(par, elapsed)
        local words, color = ParWords(par, elapsed)
        view.barColor = color
        if open.clockAt and not frozen then view.note = words end
    end
    view.rows, view.extra, view.message = self:TimerRows(store, open, runSplits, parSplits)
    view.party = self.PartyRowText and self:PartyRowText(open, self.timerFrame.party, WIDTH - 2 * PAD) or nil
    view.deaths, view.gains = self:FootTexts(open)
    view.compact = self:CompactText(open)
    self:DrawTimer(view)
end

function RS:TickTimer()
    local open = self:OpenRun()
    local f = self.timerFrame
    if not open or not f or not open.clockAt then
        self:StopTicker()
        return
    end
    local elapsed = Rules.ClearTime(open, time()) or 0
    f.clock:SetText(Rules.FormatTime(elapsed))
    if self.db.TimerCollapsed or not open.par or not open.par.clear then return end
    local words, color = ParWords(open.par, elapsed)
    f.note:SetText(words)
    self:SetBar(BarValue(open.par, elapsed), color)
end

function RS:StopTicker()
    if self.ticker then
        self.ticker:Cancel()
        self.ticker = nil
    end
end

-- Two texts and one gated bar a second, whatever the group size. No OnUpdate.
function RS:SyncTicker(open)
    if open.clockAt and not self.timerFrozen then
        if not self.ticker then
            self.ticker = C_Timer.NewTicker(1, function() self:TickTimer() end)
        end
    else
        self:StopTicker()
    end
end

function RS:UpdateTimer(kind)
    if self.timerPreview then return end
    local open, store = self:OpenRun()
    if not open or not self.db.TimerEnabled then
        self:StopTicker()
        if self.timerFrame then self.timerFrame:Hide() end
        return
    end
    local f = self:BuildTimer()
    if kind == "foot" and f:IsShown() then
        if self.db.TimerCollapsed then
            f.gains:SetText(self:CompactText(open))
        else
            local deaths, gains = self:FootTexts(open)
            f.deaths:SetText(deaths)
            f.gains:SetText(gains)
        end
        return
    end
    self:PaintTimer(store, open)
    f:Show()
    self:SyncTicker(open)
end

function RS:SetTimerCollapsed(collapsed)
    self.db.TimerCollapsed = collapsed
    if self.timerPreview then
        self:ShowPreview()
    else
        self:UpdateTimer("open")
    end
end

function RS:SetTimerEnabled(enabled)
    self.db.TimerEnabled = enabled
    if enabled then
        self:BuildTimer()
    else
        self:HidePreview()
    end
    self:UpdateTimer("open")
    -- The manager pins its last show or hide, so with the page open it must decide again.
    if KE.PreviewManager then KE.PreviewManager:OnModuleEnableChanged("RunSummary") end
end

-- A profile change arrives here with no switch having been touched, so this brings
-- everything a setting decides into line: timer, ticker, events, sharing, window tabs.
function RS:ApplySettings()
    if self.db.TimerEnabled then self:BuildTimer() end
    if self.timerFrame then KE:ApplyFramePosition(self.timerFrame, self.db.Position, self.db) end
    if self.SyncShareEvents then
        self:SyncShareEvents()
    else
        self:SyncOptionalEvents()
    end
    self:UpdateTimer("open")
    if self.DrawWindowTab then self:DrawWindowTab() end
end

---------------------------------------------------------------------------------
-- Preview
---------------------------------------------------------------------------------

local function SampleView()
    return {
        title = "The Deadmines",
        clock = "24:36",
        pace = PaceText(-130),
        barValue = 0.63,
        barColor = GREEN,
        note = "8:24 to beat your best",
        rows = {
            { left = CHECK .. Hex(MUTED_HEX, "Rhahk'Zor"), right = "6:02 " .. PaceText(-40) },
            { left = CHECK .. Hex(MUTED_HEX, "Sneed"), right = "13:48 " .. PaceText(-75) },
            { left = CHECK .. Hex(MUTED_HEX, "Gilnid"), right = "19:20 " .. PaceText(-130) },
            { left = "Mr. Smite", right = "27:00" },
            { left = Hex(MUTED_HEX, "Cookie"), right = Hex(MUTED_HEX, "30:10") },
        },
        deaths = "deaths: you 1",
        gains = "16g, 6,240 XP",
        compact = Hex(MUTED_HEX, "3 bosses  16g  6,240 XP"),
    }
end

-- Sample rows only: a preview never starts the ticker.
function RS:ShowPreview()
    if not self.db.TimerEnabled then return end
    local f = self:BuildTimer()
    self.timerPreview = true
    self:StopTicker()
    self:DrawTimer(SampleView())
    f:Show()
end

function RS:HidePreview()
    if not self.timerPreview then return end
    self.timerPreview = nil
    if self:IsEnabled() then
        self:UpdateTimer("open")
    elseif self.timerFrame then
        self.timerFrame:Hide()
    end
end

function RS:OnThemeChanged()
    if self.timerFrame then PaintTheme(self.timerFrame) end
    if self.PaintWindowTheme then self:PaintWindowTheme() end
end
