-- ╔══════════════════════════════════════════════════════════╗
-- ║  DamageMeter/Window.lua                                  ║
-- ║  Module: Damage Meter                                    ║
-- ║  Purpose: Per-window frame tree + create-once bar pool.  ║
-- ║           Frame construction ONLY -- the render/update   ║
-- ║           path (secret-safe SetValue + text gating) is   ║
-- ║           built in the next chunk. Each window is a      ║
-- ║           header + scroll viewport + content child, with ║
-- ║           up to its cap of bars built on demand, laid    ║
-- ║           out top-to-bottom on the pixel grid.           ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@class DamageMeter: AceModule
local DM = KitnEssentials:GetModule("DamageMeter")

-- File-level upvalues for globals used in construction.
local CreateFrame = CreateFrame
local UIParent = UIParent

-- File-level upvalues for globals used in the per-tick render path.
local issecretvalue = issecretvalue
local RAID_CLASS_COLORS = RAID_CLASS_COLORS
local Enum = Enum
local Ambiguate = Ambiguate
local UnitGroupRolesAssigned = UnitGroupRolesAssigned
local UnitFullName = UnitFullName
local GetNormalizedRealmName = GetNormalizedRealmName
local wipe = wipe
local math_min = math.min
local math_max = math.max
local math_floor = math.floor
local math_ceil = math.ceil

-- Sticky GUID -> display-name memo for the ShowRealm path. The C_DamageMeter source
-- name resolves to "Name-Realm" while the unit is fully known but intermittently
-- falls back to bare "Name" (observed across phase transitions), so rendering it
-- verbatim makes the realm suffix flicker. Keyed on the per-character-immutable
-- sourceGUID (issecretvalue-guarded at use, so a secret guid is simply skipped --
-- never indexed), this remembers the realm-bearing form and refuses to DOWNGRADE: once a
-- cross-realm member has shown its realm we keep it on the ticks the API drops it.
-- A same-realm name has no hyphen so it's never stored. Grows by at most one tiny
-- entry per distinct cross-realm player seen (bounded by group size; wiped on
-- /reload), so it needs no eviction. Some meters sidestep all this by always stripping
-- the realm (Ambiguate "short"); ShowRealm is a KE-only feature, hence a KE-only memo.
local realmNames = {}

-- Nickname memos (see the Nickname support section below).
-- nickLookup memoizes the resolved nickname per raw display name ("Bob" /
-- "Bob-Realm" -> nickname string, or false for a confirmed miss) so the
-- steady-state render does no per-tick key building or NSAPI call -- hit AND
-- miss are both remembered. nickByGUID keeps the last plain-tick nickname per
-- (plain) player GUID so it keeps rendering while the name field is secret in
-- combat (raids / active keystones) -- positive entries only, learned
-- exclusively from plain ticks. DM:OnNicknamesChanged wipes them so a change
-- repaints, nickByGUID only out of combat; bounded like realmNames
-- (distinct names/players seen; wiped on /reload).
local nickLookup = {}
local nickByGUID = {}

---------------------------------------------------------------------------------
-- Constants
--
-- BAR_POOL_SIZE is the most bar rows a window builds, and VisibleBars is clamped
-- against it. A Threat window may build up to THREAT_ROW_CAP. DM:EnsureBars builds
-- on demand up to the window's limit.
-- RANK_STRINGS caches the "N." rank labels so the render path never builds
-- them per tick.
---------------------------------------------------------------------------------

local BAR_POOL_SIZE = 40

local RANK_STRINGS = {}
for i = 1, BAR_POOL_SIZE do
    RANK_STRINGS[i] = i .. "."
end

-- Cross-file constants for the render chunk. Non-underscore names because
-- they are intentional public API on DM (underscore-prefix fields are private
-- by KE convention); the render layer reads these to clamp VisibleBars and
-- label ranks without rebuilding the strings per tick.
DM.RANK_STRINGS = RANK_STRINGS
DM.BAR_POOL_SIZE = BAR_POOL_SIZE
-- Forty players, forty pets and the pull row. A Threat sort can put the holder
-- anywhere, so the whole list stays reachable.
local THREAT_ROW_CAP = 81

-- Sample rows for the settings preview, filling what a window's real rows leave
-- empty. Plain numbers only and no identity fields, so the hover tip and the
-- detail panel have nothing to open.
local SAMPLE_CLASSES = {
    { "WARRIOR", "Warrior" }, { "PALADIN", "Paladin" }, { "HUNTER", "Hunter" },
    { "ROGUE", "Rogue" }, { "PRIEST", "Priest" }, { "DEATHKNIGHT", "Death Knight" },
    { "SHAMAN", "Shaman" }, { "MAGE", "Mage" }, { "WARLOCK", "Warlock" },
    { "MONK", "Monk" }, { "DRUID", "Druid" }, { "DEMONHUNTER", "Demon Hunter" },
    { "EVOKER", "Evoker" },
}
local SAMPLE_ROWS = {}
for i = 1, BAR_POOL_SIZE do
    local class = SAMPLE_CLASSES[(i - 1) % #SAMPLE_CLASSES + 1]
    local amount = math_floor(2400000 * 0.9 ^ (i - 1))
    SAMPLE_ROWS[i] = {
        name = class[2], classFilename = class[1], isSample = true, isLocalPlayer = false,
        totalAmount = amount, amountPerSecond = math_floor(amount / 180),
        deathTimeSeconds = 12 + (i - 1) * 23,
    }
end
local SAMPLE_MAX = SAMPLE_ROWS[1].totalAmount
-- The list a sampling window with no session starts from; never written.
local NO_SOURCES = {}

-- The n rows that fill a sampling window below its count real rows, and the
-- maximum they fill against. Under real rows they continue the last real bar,
-- each 0.9 of the one above, against the real maximum, so none is longer than a
-- real bar. The fill keeps the exact amount and the label rounds it, so a bar
-- under a count of 1 still draws, shorter each row. With no real rows, and in a
-- Deaths window (every bar full), the fixed list. nil when a real amount is
-- secret or not a positive number: no sample rows then.
function DM.SampleRows(W, n, count, isDeaths, last, maxAmount)
    if n <= 0 then return nil end
    if count <= 0 or isDeaths then return SAMPLE_ROWS, SAMPLE_MAX end
    if issecretvalue(last) or issecretvalue(maxAmount) then return nil end
    if type(last) ~= "number" or type(maxAmount) ~= "number" or last <= 0 or maxAmount <= 0 then
        return nil
    end
    local list = W._sampleRows
    if not list then
        list = {}
        W._sampleRows = list
    end
    local amount = last
    for k = 1, n do
        amount = amount * 0.9
        local row = list[k]
        if not row then
            row = { isSample = true, isLocalPlayer = false }
            list[k] = row
        end
        local base = SAMPLE_ROWS[k]
        row.name, row.classFilename = base.name, base.classFilename
        row.fillAmount = amount
        row.totalAmount = math_floor(amount + 0.5)
        row.amountPerSecond = math_floor(amount / 180 + 0.5)
        row.deathTimeSeconds = base.deathTimeSeconds
    end
    return list, maxAmount
end

-- AlwaysShowSelf role relevance: the pin only applies where the player's own row
-- is meaningful for their assigned role -- a DPS pinned at zero in the healing
-- meter (or a healer in the damage meter) is noise. Damage views pin DAMAGER and
-- TANK, healing views pin HEALER, and every view absent from this table NEVER
-- pins -- deliberately including the other RANKED player views (Absorbs, Damage
-- Taken, Avoidable Damage Taken, Interrupts, Dispels): the self pin is reserved
-- for the two core throughput views by design. An unassigned role ("NONE": solo /
-- world content) keeps the pin on the views listed here.
local PIN_ROLES = {
    [Enum.DamageMeterType.DamageDone]  = { DAMAGER = true, TANK = true },
    [Enum.DamageMeterType.Dps]         = { DAMAGER = true, TANK = true },
    [Enum.DamageMeterType.HealingDone] = { HEALER = true },
    [Enum.DamageMeterType.Hps]         = { HEALER = true },
}

-- Anchor a bar's StatusBar fill: the full row (normal) or a thin strip pinned to the
-- row's bottom edge (BarThinLine mode). Thin-line keeps the row's icon + text at full
-- size -- they anchor to the row, NOT the fill (see MakeBar / the RenderBar layout
-- block), so a thin fill leaves them untouched -- and shrinks only the colored fill into
-- a clean underline. snapHeight is the pixel-snapped row height; the strip is clamped to
-- [1, snapHeight]. Plain numbers / SetPoint only -- never a secret. Called from
-- DM:EnsureBars (once per row built) and ApplyWindowGeometry (user/structural).
local function ApplyFillGeometry(row, db, snapHeight)
    row.fill:ClearAllPoints()
    if db and db.BarThinLine then
        local thinH = KE:PixelSnap((db and db.BarThinLineHeight) or 2)
        if thinH < 1 then thinH = 1 end
        if snapHeight and thinH > snapHeight then thinH = snapHeight end
        row.fill:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
        row.fill:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
        row.fill:SetHeight(thinH)
    else
        row.fill:SetAllPoints(row)
    end
end

---------------------------------------------------------------------------------
-- Bar row factory
--
-- Builds one bar row. Scripts are wired ONCE here -- the pool reuses rows, so
-- nothing in this factory may be re-run per update. The render chunk fills in
-- icon/text/value and bar fill; this only constructs the widget tree.
--
-- Layout (left -> right inside the fill):
--   [icon] [rank] name .................................... value
-- icon and rank are optional (driven by ShowIcon / ShowRank at render time;
-- both start hidden). The icon sits flush at the row's left edge; the rank sits
-- between the icon and the name ("[icon] 1. Name"); the name is left-justified
-- after them and its right edge stops 3 units before the value's left edge, so a
-- wide value takes name room but never covers the name; the value is right-
-- justified. The icon lives in its own square frame (row.iconFrame) so the
-- standard KE 1px borders tightly bound the icon, not the whole row.
---------------------------------------------------------------------------------

-- db is passed in from DM:EnsureBars (which already nil-guards self.db) rather
-- than read as a bare DM.db here; every downstream read still uses the `db and`
-- guard, matching the nil-safety used elsewhere in this file.
local function MakeBar(parent, db)
    local bar = {}

    -- Root clickable row. Pool convention: kit.row is the root frame.
    local row = CreateFrame("Button", nil, parent)
    row:EnableMouse(true)
    row:RegisterForClicks("AnyUp")
    bar.row = row

    -- StatusBar fill covers the whole row; native widget interpolation drives
    -- the value in combat (SetValue accepts secret values; we never do Lua
    -- arithmetic on them). Set the KE bar texture here so the fill is visible on
    -- first show; the render layer re-applies it when StatusBarTexture changes.
    row.fill = CreateFrame("StatusBar", nil, row)
    row.fill:SetAllPoints(row)
    row.fill:SetMinMaxValues(0, 1)
    row.fill:SetValue(0)
    row.fill:SetStatusBarTexture(KE:GetStatusbarPath(db and db.StatusBarTexture or "KitnUI"))

    -- Icon: square frame anchored left, holding the class/spec texture. The
    -- frame (not the texture) carries the pixel borders, per the KE icon
    -- standard (matches HealerMana). Parented to the row
    -- (not the fill) so it tracks the row's frame level, like every other KE
    -- bar module.
    row.iconFrame = CreateFrame("Frame", nil, row)
    row.iconFrame:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.icon = row.iconFrame:CreateTexture(nil, "OVERLAY")
    row.icon:SetAllPoints(row.iconFrame)
    KE:ApplyIconZoom(row.icon)
    KE:AddIconBorders(row.iconFrame)
    -- Hide the whole icon FRAME (not just the texture) so the 1px borders don't
    -- linger as a black box in the top-left when ShowIcon is off. The icon texture
    -- stays shown within the frame; the render layer toggles the frame's visibility.
    row.iconFrame:Hide()

    -- Text overlays sit above the icon/borders (icon borders are OVERLAY
    -- sublevel 7; FontStrings on the fill render on top by frame order).
    local fontFace = db and db.FontFace
    local fontSize = db and db.FontSize
    local fontOutline = db and db.FontOutline

    -- Rank: between the icon and the name, left-justified and content-sized
    -- (shown only when ShowRank is set).
    row.rank = row.fill:CreateFontString(nil, "OVERLAY")
    row.rank:SetJustifyH("LEFT")
    KE:ApplyFontToText(row.rank, fontFace, fontSize, fontOutline)
    row.rank:Hide()

    -- Name: left-justified, fills the space between icon/rank and the value.
    row.name = row.fill:CreateFontString(nil, "OVERLAY")
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    KE:ApplyFontToText(row.name, fontFace, fontSize, fontOutline)

    -- Value: right-justified ("total | perSec" string built by the render
    -- layer; safe to concatenate even when secret). Anchored to the ROW (not row.fill)
    -- for vertical centering so it stays full-height-centered in BarThinLine mode (where
    -- the fill is only a bottom strip); identical to row.fill in normal mode (fill ==
    -- row), so this is a no-op for the default look.
    row.value = row.fill:CreateFontString(nil, "OVERLAY")
    row.value:SetPoint("RIGHT", row, "RIGHT", -3, 0)
    row.value:SetJustifyH("RIGHT")
    KE:ApplyFontToText(row.value, fontFace, fontSize, fontOutline)

    -- Per-attribute dirty caches. These are the exact fields the render path
    -- (RenderBar) reads/writes; declared here so the factory documents the live
    -- bar state and the fields exist on a fresh row before first paint.
    --   _cachedColorClass -- class driving the fill SetStatusBarColor (NEVER secret)
    --   _cachedIconID     -- plain spec icon or class token driving the icon;
    --                        keyed on the SPEC icon, not class, so two same-class
    --                        different-spec sources don't share a stale icon
    --   _cachedNameColorClass / _cachedNameColorOn -- name-tint dirty key
    --                        (classFilename + ClassColorName flag; both non-secret)
    --   _cachedName       -- last plain (non-secret) name string set; nil while secret
    --   _rawName          -- last plain (non-secret) name BEFORE the realm strip; nil
    --                        while secret. The Detail Targets sub-section keys its
    --                        per-player lookup on this unstripped name (the targets
    --                        map is keyed on the raw det.unitName, which carries the
    --                        "-Realm" suffix for cross-realm members) -- _cachedName
    --                        loses the suffix when ShowRealm is off and would miss.
    --   _cachedVal        -- last plain (non-secret) value string set; nil while secret
    --   _cachedSlot       -- last displayed rank whose "N." label was set (may be
    --                        a pinned player's real rank, not the pool slot index)
    --   _layoutKey        -- (hasIcon, ShowRank, no-value) combo driving the icon /
    --                        rank / name anchors; re-anchored only on change
    --                        (ReapplyBarVisuals nils it after a settings apply)
    --   _iconShown / _nameShown / _rankShown -- cached element visibility so a
    --                        stable toggle does no per-tick Show/Hide widget call
    --   _sourceGUID / _sourceCreatureID / _deathRecapID / _classFilename -- source
    --                        identity stashed by RenderBar for DM:OpenDetail (Detail.lua);
    --                        all NeverSecret so the writes are taint-safe
    bar._cachedColorClass = nil
    bar._cachedIconID = nil
    bar._cachedNameColorClass = nil
    bar._cachedNameColorOn = nil
    bar._cachedName = nil
    bar._rawName = nil
    bar._cachedVal = nil
    bar._cachedValColorTbl = nil   -- last db.BarTextColor table ref applied to row.value (value-color dirty key)
    bar._cachedSlot = nil
    bar._layoutKey = nil
    bar._iconShown = false
    bar._nameShown = nil
    bar._rankShown = nil
    bar._sourceGUID = nil
    bar._sourceCreatureID = nil
    bar._deathRecapID = nil
    bar._classFilename = nil
    bar._specIconID = nil

    -- Wire OnClick ONCE. Left-click opens the per-source detail panel; right-click
    -- routes to the window dispatcher (close detail / toggle the view selector,
    -- Selector.lua). Both DM methods resolve at runtime (Detail.lua / Selector.lua
    -- load after this file), so each call is guarded.
    row:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if DM.OnWindowRightClick then DM:OnWindowRightClick(bar.win) end
        elseif DM.OpenDetail then
            DM:OpenDetail(bar, button)
        end
    end)

    -- Hover quick-peek. Forward-resolved like OnClick above
    -- (Detail.lua defines ShowHoverTip / HideHoverTip and loads after Window.lua).
    -- bar.win is assigned where the row is built (DM:EnsureBars); the methods
    -- guard against a missing window themselves. The populate path is OOC-gated
    -- for secret reads and shows a "secret while in combat" message in combat.
    row:SetScript("OnEnter", function()
        if DM.ShowHoverTip then DM:ShowHoverTip(bar.win, bar, true) end  -- isInitial: anchor the tip once on hover
        if bar.win then DM:NoteWindowHover(bar.win, true) end
    end)
    row:SetScript("OnLeave", function()
        if DM.HideHoverTip then DM:HideHoverTip() end
        if bar.win then DM:NoteWindowHover(bar.win, false) end
    end)

    row:Hide()
    return bar
end

-- Builds bar rows up to n, capped at the window's limit; rows are never destroyed.
-- Geometry comes from the window's cached snap values, never a frame getter,
-- so a combat tick can call it.
function DM:EnsureBars(W, n)
    local cap = W._isThreat and THREAT_ROW_CAP or BAR_POOL_SIZE
    if n > cap then n = cap end
    local built = #W.bars
    if built >= n then return end
    local db = self.db
    local snapHeight = W._snapHeight
    local snapStride = W._snapStride
    for i = built + 1, n do
        local bar = MakeBar(W.content, db)
        local row = bar.row
        row:SetHeight(snapHeight)
        row:ClearAllPoints()
        local yOff = -(i - 1) * snapStride
        row:SetPoint("TOPLEFT", W.content, "TOPLEFT", 0, yOff)
        row:SetPoint("TOPRIGHT", W.content, "TOPRIGHT", 0, yOff)
        row.iconFrame:SetSize(snapHeight, snapHeight)
        ApplyFillGeometry(row, db, snapHeight)
        -- Default anchors until the first render re-anchors for the live
        -- view. Anchored to the row and icon frame, not the fill, so
        -- centering holds in BarThinLine mode.
        row.rank:ClearAllPoints()
        row.rank:SetPoint("LEFT", row.iconFrame, "RIGHT", 3, 0)
        row.name:ClearAllPoints()
        row.name:SetPoint("LEFT", row.iconFrame, "RIGHT", 3, 0)
        row.name:SetPoint("RIGHT", row.value, "LEFT", -KE:PixelSnap(3), 0)
        bar.win = W
        row:Hide()
        W.bars[i] = bar
    end
end

---------------------------------------------------------------------------------
-- Window factory
--
-- Builds a fully independent window frame tree (frame + header + scroll
-- viewport + content child). Bar rows are built on demand (DM:EnsureBars),
-- laid out top-to-bottom on the content child; the render chunk
-- shows/hides and positions the fill, never re-creating widgets.
---------------------------------------------------------------------------------

function DM:CreateWindow(winIdx)
    local W = { idx = winIdx, bars = {} }

    -- Parent every window to the shared dock. EnsureDock is idempotent
    -- and creates the dock on first call; resolved at runtime since Dock.lua
    -- loads after Window.lua. Fall back to UIParent only if the dock helper is
    -- somehow unavailable (defensive; should never happen at enable time).
    local parent = UIParent
    if self.EnsureDock then
        parent = self:EnsureDock() or UIParent
    end

    -- Root window frame.
    W.frame = CreateFrame("Frame", "KE_DamageMeter_Window" .. winIdx, parent)
    -- Removing or disabling one window hides its frame with the dock still shown.
    if self.threatOffered then
        W.frame:HookScript("OnShow", function() DM:OnThreatFrameShown() end)
        W.frame:HookScript("OnHide", function() DM:SyncThreatWatch() end)
    end
    if self.db and self.db.Strata then
        W.frame:SetFrameStrata(self.db.Strata)
    end

    -- Header meter-type glyph (left of the title). The render layer assigns its texture
    -- from the live MeterType (self.METER_TYPE_ICONS); its size tracks the header font in
    -- LayoutWindow. The title FontString anchors to its right so they read as one
    -- "[icon] Label" unit. Hidden until the first RenderWindow assigns a type.
    W.headerIcon = W.frame:CreateTexture(nil, "OVERLAY")
    W.headerIcon:SetPoint("TOPLEFT", W.frame, "TOPLEFT", 4, -2)
    W.headerIcon:Hide()

    -- Header title FontString. The render layer sets the live text. Sized by the
    -- HeaderFontSize override, which falls back to the shared FontSize when unset -- so an
    -- existing config keeps its current header size until the new Header Text Size slider
    -- is touched (the bar text stays on FontSize). The anchor is re-set authoritatively by
    -- RenderWindow (to the icon's right, or flush-left when the type has no glyph).
    W.header = W.frame:CreateFontString(nil, "OVERLAY")
    W.header:SetPoint("LEFT", W.headerIcon, "RIGHT", 3, 0)
    W.header:SetJustifyH("LEFT")
    KE:ApplyFontToText(
        W.header,
        self.db and self.db.FontFace,
        self.db and ((self.db.HeaderFontSize or self.db.FontSize) or 12),
        self.db and self.db.FontOutline
    )
    self:ApplyHeaderColor(W)

    -- Header hover region: a full-width strip over the whole header band (title -> icons).
    -- ApplyHeaderIcons wires its OnEnter/OnLeave to drive the mouseover-reveal, so hovering
    -- ANYWHERE on the header reveals/holds the icons as one consistent zone (the icons,
    -- being children, would otherwise each steal focus and flicker the reveal). It only
    -- needs motion, so clicks propagate through and it never blocks the EditMode mover or
    -- anything below. Height is kept in sync with the header band in LayoutWindow. Also the
    -- clean seam for a future header-bar coloring/backdrop. Mouse is enabled on demand by
    -- ApplyHeaderIcons (mouseover mode only) and released otherwise -- no capture leak.
    W.headerBar = CreateFrame("Frame", nil, W.frame)
    W.headerBar:SetPoint("TOPLEFT", W.frame, "TOPLEFT", 0, 0)
    W.headerBar:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", 0, 0)
    W.headerBar:SetHeight(18)
    W.headerBar:SetFrameLevel(W.frame:GetFrameLevel() + 1)
    W.headerBar:EnableMouse(false)
    if W.headerBar.SetPropagateMouseClicks then
        W.headerBar:SetPropagateMouseClicks(true)
    end

    -- Combat clock (ShowCombatClock): fight length "[M:SS]" at the right end of
    -- the header band, shown on the display-position-1 window only. Built on EVERY
    -- window (a cheap FontString) because display positions shift with dock edits;
    -- UpdateCombatClock gates visibility per tick. It SHARES the header's right-end
    -- slot with the mouseover-revealed action icons: revealing them hides the clock
    -- (SetHeaderIconAlpha sets _clockSuppressed), leaving re-shows it. Anchored by
    -- ApplyHeaderIcons (steps left of the strip only when the icons are ALWAYS
    -- visible); font tracks the header size (ReapplyBarVisuals). Bright while the
    -- fight runs, dimmed once the final time is frozen (UpdateCombatClock owns the
    -- tint -- this init just matches the live color for the first paint).
    W.clock = W.frame:CreateFontString(nil, "OVERLAY")
    W.clock:SetJustifyH("RIGHT")
    KE:ApplyFontToText(
        W.clock,
        self.db and self.db.FontFace,
        self.db and ((self.db.HeaderFontSize or self.db.FontSize) or 12),
        self.db and self.db.FontOutline
    )
    W.clock:SetTextColor(0.85, 0.85, 0.85)
    W.clock:Hide()

    -- Window number chip, shown only while the settings or /kes edit preview the
    -- meter, so it never covers bar data in play. It shows the display position,
    -- which LayoutDock writes from self._winDisplayPos on every structural pass.
    -- PaintIndexBadge sizes, places and colors it; it sits above the bars.
    W.indexBadge = CreateFrame("Frame", nil, W.frame, "BackdropTemplate")
    W.indexBadge:SetFrameLevel(W.frame:GetFrameLevel() + 6)
    W.indexBadge:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    W.indexBadge:SetBackdropBorderColor(0, 0, 0, 1)
    W.indexBadge.text = W.indexBadge:CreateFontString(nil, "OVERLAY")
    W.indexBadge.text:SetPoint("CENTER", W.indexBadge, "CENTER", 0, 0)
    -- SetText raises on a FontString with no font; PaintIndexBadge sets the size.
    KE:ApplyFontToText(W.indexBadge.text, self.db and self.db.FontFace, 13, "OUTLINE")
    W.indexBadge.text:SetText(tostring((self._winDisplayPos and self._winDisplayPos[winIdx]) or winIdx))
    if self._badgesShown then W.indexBadge:Show() else W.indexBadge:Hide() end

    -- Header icons: settings / reset / segment / report, right-aligned,
    -- stepping left from the frame's TOPRIGHT (report furthest left). Built once here
    -- (CreateWindow runs once per window); visibility is driven by db.ShowHeaderIcons.
    -- The frame level is bumped above the bars so the icons stay clickable over
    -- the body rows. The
    -- callbacks resolve DM methods at click time (Core.lua defines them), matching
    -- the runtime-resolve pattern used by the OnClick -> DM:OpenDetail hook above.
    local function MakeHeaderBtn(tex, tooltip, onClick, xStep, size)
        size = size or 15
        local b = CreateFrame("Button", nil, W.frame)
        b:SetSize(size, size)
        -- DM:AnchorHeaderButtons places it from these on every header layout.
        b._xStep, b._size = xStep, size
        b:SetFrameLevel(W.frame:GetFrameLevel() + 5)
        b.icon = b:CreateTexture(nil, "OVERLAY")
        b.icon:SetAllPoints(b)
        b.icon:SetTexture(tex)
        b.icon:SetVertexColor(0.8, 0.8, 0.8)
        b:SetScript("OnEnter", function(btn)
            btn.icon:SetVertexColor(1, 1, 1)
            GameTooltip:SetOwner(btn, "ANCHOR_TOP")
            GameTooltip:SetText(tooltip)
            GameTooltip:Show()
            DM:RevealHeaderIcons(W)
            DM:NoteWindowHover(W, true)
        end)
        b:SetScript("OnLeave", function(btn)
            btn.icon:SetVertexColor(0.8, 0.8, 0.8)
            GameTooltip:Hide()
            DM:HeaderIconLeave(W)
            DM:NoteWindowHover(W, false)
        end)
        b:SetScript("OnClick", onClick)
        return b
    end

    W.headerBtns = {}
    W.headerBtns.settings = MakeHeaderBtn("Interface\\AddOns\\KitnEssentials\\Media\\Icon\\dm_settings.tga",
        "Settings", function() DM:HeaderSettings(W) end, 0)
    W.headerBtns.reset = MakeHeaderBtn("Interface\\AddOns\\KitnEssentials\\Media\\Icon\\dm_reset.tga",
        "Reset", function() DM:HeaderReset(W) end, 18)
    W.headerBtns.segment = MakeHeaderBtn("Interface\\AddOns\\KitnEssentials\\Media\\Icon\\dm_segment.tga",
        "Segment", function() DM:ToggleSegmentMenu(W) end, 36)
    -- Report sits just left of segment, on the same 18px step as the rest.
    -- Clicking it opens a channel picker (DM:OpenReportMenu) that reports THIS
    -- window's view to the chosen chat channel.
    W.headerBtns.report = MakeHeaderBtn("Interface\\AddOns\\KitnEssentials\\Media\\Icon\\dm_report.tga",
        "Report", function() DM:OpenReportMenu(W) end, 54)

    -- The ⌚ segment button opens its picker on HOVER (quick adjust) rather than only on
    -- click -- the custom dropdown (SegmentMenu.lua) IS the content, so it replaces the
    -- generic "Segment" tooltip while keeping the icon brighten. Leaving the icon
    -- schedules a grace close so the cursor can travel up onto the panel. The OnClick
    -- toggle (set by MakeHeaderBtn) still works as a deliberate open/close affordance.
    do
        local seg = W.headerBtns.segment
        seg:SetScript("OnEnter", function(btn)
            btn.icon:SetVertexColor(1, 1, 1)
            DM:RevealHeaderIcons(W)
            if DM.OpenSegmentMenu then DM:OpenSegmentMenu(W) end
            DM:NoteWindowHover(W, true)
        end)
        seg:SetScript("OnLeave", function(btn)
            btn.icon:SetVertexColor(0.8, 0.8, 0.8)
            DM:HeaderIconLeave(W)
            if DM.ScheduleSegmentClose then DM:ScheduleSegmentClose(W) end
            DM:NoteWindowHover(W, false)
        end)
    end

    -- Apply the initial header-icon visibility / mouseover state from the DB
    -- ApplyHeaderIcons is idempotent and is also re-run from
    -- ReapplyBarVisuals so a live GUI toggle takes effect without a /reload.
    self:ApplyHeaderIcons(W)

    -- Scroll viewport + content child. The content child holds the bar rows;
    -- the render layer scrolls the viewport for virtualization. Sized to 1,1
    -- here; DM:LayoutWindow (below) owns the body's anchors and the real
    -- frame/content dimensions.
    --
    -- The body is anchored to the frame top with a FIXED header-band inset (not
    -- to the header FontString's BOTTOMLEFT) so layout is deterministic and does
    -- not depend on when the render layer first calls SetText -- the header's
    -- font-driven height is zero until then, which previously collapsed the
    -- body's TOPLEFT at construction time. LayoutWindow sets the inset.
    W.body = CreateFrame("ScrollFrame", nil, W.frame)

    W.content = CreateFrame("Frame", nil, W.body)
    W.content:SetSize(1, 1)
    W.body:SetScrollChild(W.content)
    W.body:SetScript("OnSizeChanged", function(_, width)
        -- Guard against a zero/nil width during initial layout (before the
        -- window is given a real size). SetWidth(0) would collapse the content
        -- child and pull every TOPRIGHT row anchor to the left edge.
        if width and width > 0 then
            W.content:SetWidth(width)
        end
    end)

    -- Right-click the bar box (the body) to open the view selector (Selector.lua).
    -- W.body IS the box where bars load; it is hidden whenever the detail/selector
    -- overlay is open, so it never conflicts with their own click handling. Bars sit
    -- above it and keep their own clicks; an empty-space right-click falls to here.
    -- SetPropagateMouseMotion is retained (harmless) but no longer drives the header
    -- reveal -- that moved to the dedicated W.headerBar region, scoped to the header
    -- strip. DM:OnWindowRightClick is resolved at runtime (Selector.lua loads later).
    W.body:EnableMouse(true)
    if W.body.SetPropagateMouseMotion then
        W.body:SetPropagateMouseMotion(true)
    end
    W.body:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" and DM.OnWindowRightClick then
            DM:OnWindowRightClick(W)
        end
    end)
    -- The empty body counts as the window for the settings hover link.
    W.body:SetScript("OnEnter", function() DM:NoteWindowHover(W, true) end)
    W.body:SetScript("OnLeave", function() DM:NoteWindowHover(W, false) end)

    -- Mouse-wheel scroll. A short pane (e.g. a 35%-height stacked window) shows fewer
    -- rows than the meter holds, so the wheel scrolls the bar list to reach the
    -- overflow. The native ScrollFrame clips the content child to the body rect, so a
    -- partially-visible bottom row is cut cleanly at the body edge (no bleed into the
    -- next stacked window). One bar (stride) per notch. The max is stashed on W by
    -- RenderWindow each tick (W._scrollMax = rendered height - viewport height) so it
    -- tracks the live bar count: 0 when everything fits, making the wheel a no-op.
    -- Same convention as the Selector overlay's wheel handler.
    W.body:EnableMouseWheel(true)
    W.body:SetScript("OnMouseWheel", function(self2, delta)
        local maxS = W._scrollMax or 0
        if maxS <= 0 then self2:SetVerticalScroll(0); return end
        local stride = W._snapStride or 1
        if stride <= 0 then stride = 1 end
        local new = (self2:GetVerticalScroll() or 0) - delta * stride
        if new < 0 then new = 0 elseif new > maxS then new = maxS end
        self2:SetVerticalScroll(new)
        -- Re-render this window so rows revealed by the scroll get filled. With viewport
        -- culling (RenderWindow) only the in-view rows are rendered each tick, so a row
        -- scrolled into view would be blank/stale without this. RenderWindow re-reads the
        -- new scroll offset to recompute which slots are visible; the session read it does
        -- is pcall'd + secret-safe, so calling it outside the ticker is fine.
        if DM.RenderWindow then DM:RenderWindow(W) end
    end)

    -- Pixel-snapped row geometry so bars sit on the physical pixel grid.
    -- stride is the per-row advance (height + spacing). snapHeight and
    -- snapSpacing are already on the grid, so their sum is too -- adding them
    -- avoids re-snapping (KE:PixelSnap(barHeight + barSpacing) could round to a
    -- different grid value and drift yOff by a pixel after row 1).
    local barHeight = (self.db and self.db.BarHeight) or 16
    -- 2 matches the Defaults.lua DB default and Dock.lua's stride math (`or 2`).
    -- A 0 fallback here would make the bars build with no inter-row gap while
    -- LayoutDock computed a 2px gap, drifting the physical row stride out of sync
    -- with the virtualization math by 2px per row.
    local barSpacing = (self.db and self.db.BarSpacing) or 2
    local snapHeight = KE:PixelSnap(barHeight)
    local snapSpacing = KE:PixelSnap(barSpacing)
    local snapStride = snapHeight + snapSpacing
    -- Rows are permanent and owned by the window, so KE.FramePool (released
    -- and re-acquired each tick) does not fit. LayoutWindow below builds the
    -- first rows through DM:EnsureBars, which reads this geometry.
    W._snapHeight = snapHeight
    W._snapSpacing = snapSpacing
    W._snapStride = snapStride

    -- Establish the window's internal vertical layout (header band, body anchor,
    -- content height) NOW. The dock owns the FRAME size + content WIDTH and assigns
    -- them in DM:LayoutDock (called by CreateAllWindows after every window is
    -- built), so the frame is briefly 0-wide here until that structural pass runs.
    self:LayoutWindow(W)
    self:PaintIndexBadge(W)

    self.windows_rt = self.windows_rt or {}
    self.windows_rt[winIdx] = W

    return W
end

---------------------------------------------------------------------------------
-- Window layout
--
-- The dock owns the window FRAME size and the content WIDTH (driven by
-- the column geometry in DM:LayoutDock). This pass owns only the window's
-- INTERNAL vertical layout: the fixed header band at the top, the body anchored
-- immediately below it, and the content child's HEIGHT (VisibleBars rows). The
-- body's BOTTOMRIGHT is anchored to the frame, so it always fills whatever frame
-- size the dock assigns -- LayoutWindow never needs the width. Idempotent +
-- dirty-gated, so RenderWindow can call it every tick to absorb GUI changes
-- (bar count / font size) at near-zero steady-state cost. The body's
-- OnSizeChanged handler remains the safety net that re-syncs content width when
-- the dock resizes the frame.
---------------------------------------------------------------------------------
-- The header action buttons step left from the frame's TOPRIGHT on an 18px
-- grid. By default a 15px icon sits at top -2, centered in an 18px band, and a
-- larger icon grows left and rises by half the size delta so every icon shares
-- one center line. A set Header Height centers each button on the band instead.
function DM:AnchorHeaderButtons(W, headerH, centerBtns)
    if not W.headerBtns then return end
    for _, b in pairs(W.headerBtns) do
        local xStep, size = b._xStep or 0, b._size or 15
        b:ClearAllPoints()
        if centerBtns then
            b:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", -2 - xStep, -math_floor((headerH - size) / 2))
        else
            b:SetPoint("TOPRIGHT", W.frame, "TOPRIGHT", -2 - xStep, -2 - ((15 - size) / 2))
        end
    end
end

function DM:LayoutWindow(W)
    local db = self.db
    -- The meter-type glyph tracks the HEADER font size (the per-header override,
    -- falling back to the shared FontSize when unset); the band is HeaderBandHeight.
    -- Bar TEXT size (FontSize) drives row layout via the snapped stride, not this band.
    local headerFontSize = (db and (db.HeaderFontSize or db.FontSize)) or 12
    local headerH = self:HeaderBandHeight()
    local centerBtns = type(db and db.HeaderHeight) == "number"
    local visibleDB = (db and db.VisibleBars) or 10
    local stride = W._snapStride or 1

    -- Input-identity short-circuit over plain numbers only. RenderWindow calls this
    -- every tick; when none of these changed the work below reproduces the identical
    -- result. ApplyWindowGeometry updates _snapStride before calling here, so keying on
    -- it keeps a bar-size change from being short-circuited away. Spacing is keyed too:
    -- a profile can keep the stride while the spacing changes.
    if W._lwHeaderFontSize == headerFontSize and W._lwHeaderH == headerH and W._lwCenterBtns == centerBtns
        and W._lwVisibleBars == visibleDB and W._lwStride == stride and W._lwSpacing == W._snapSpacing then
        return
    end
    W._lwHeaderFontSize, W._lwHeaderH, W._lwCenterBtns = headerFontSize, headerH, centerBtns
    W._lwVisibleBars, W._lwStride = visibleDB, stride
    W._lwSpacing = W._snapSpacing

    -- Body height fits VisibleBars rows (clamped to the pool). Guard a 0 stride.
    local visible = math_min(visibleDB, BAR_POOL_SIZE)
    if stride <= 0 then stride = 1 end
    local barsH = DM.RowSpan(visible, stride, W._snapSpacing)
    self:EnsureBars(W, visible)

    -- The meter-type glyph sits a bit larger than the header text and is vertically
    -- centered in the band -- anchored to the header strip (W.headerBar spans exactly
    -- the band), so it tracks the band height without any manual offset math.
    if W.headerIcon and W.headerBar then
        local iconSize = headerFontSize + 4
        W.headerIcon:SetSize(iconSize, iconSize)
    end
    self:AnchorHeaderButtons(W, headerH, centerBtns)

    -- Re-anchor the body only when the header band changes (first call always
    -- runs; SetPoint is idempotent so re-running is harmless either way).
    if W._headerH ~= headerH then
        W._headerH = headerH
        W.body:ClearAllPoints()
        W.body:SetPoint("TOPLEFT", W.frame, "TOPLEFT", 0, -headerH)
        W.body:SetPoint("BOTTOMRIGHT", W.frame, "BOTTOMRIGHT", 0, 0)
        -- Keep the header hover region spanning exactly the header band.
        if W.headerBar then W.headerBar:SetHeight(headerH) end
        self:AnchorHeaderStart(W)
        -- The detail panel covers the same area as the body; keep its top edge in
        -- sync with the header band. Its anchor was baked at EnsureDetail time, so a
        -- later font-size change would otherwise leave a gap/overlap on the next open.
        if W.detail then
            W.detail:ClearAllPoints()
            W.detail:SetPoint("TOPLEFT", W.frame, "TOPLEFT", 0, -headerH)
            W.detail:SetPoint("BOTTOMRIGHT", W.frame, "BOTTOMRIGHT", 0, 0)
        end
        -- The view-selector overlay (Selector.lua) covers the same body area; keep it
        -- in sync with the header band too (its anchor was baked at EnsureSelector time).
        if W.selector then
            W.selector:ClearAllPoints()
            W.selector:SetPoint("TOPLEFT", W.frame, "TOPLEFT", 0, -headerH)
            W.selector:SetPoint("BOTTOMRIGHT", W.frame, "BOTTOMRIGHT", 0, 0)
        end
    end

    -- Content HEIGHT only (the dock owns the width; the body's OnSizeChanged
    -- handler keeps the width synced). Set on actual change so the steady state
    -- does no per-tick SetHeight. This is the BASE height (VisibleBars rows);
    -- RenderWindow grows the scroll child over it when the rendered list
    -- overflows the viewport -- nil its cache so the next render re-applies
    -- against the new base instead of skipping on a stale match.
    if W._contentH ~= barsH then
        W._contentH = barsH
        W.content:SetHeight(barsH)
        W._renderContentH = nil
    end
end

---------------------------------------------------------------------------------
-- Live geometry re-apply
--
-- Recomputes the snapped per-row geometry from the current appearance DB and, if
-- it changed, re-applies it to every built row (height, top-anchored stride,
-- icon square). Built rows are reused — NO frames are rebuilt (rebuilding
-- would leak the old frame trees). Called by DM:ApplySettings when the user drags
-- BarHeight / BarSpacing / VisibleBars / Width in the GUI.
---------------------------------------------------------------------------------
function DM:ApplyWindowGeometry(W)
    local db = self.db
    local barHeight = (db and db.BarHeight) or 16
    local barSpacing = (db and db.BarSpacing) or 2
    local snapHeight = KE:PixelSnap(barHeight)
    local snapSpacing = KE:PixelSnap(barSpacing)
    local snapStride = snapHeight + snapSpacing

    if W._snapHeight ~= snapHeight or W._snapStride ~= snapStride then
        W._snapHeight = snapHeight
        W._snapSpacing = snapSpacing
        W._snapStride = snapStride
        for i = 1, #W.bars do
            local row = W.bars[i].row
            row:SetHeight(snapHeight)
            row:ClearAllPoints()
            local yOff = -(i - 1) * snapStride
            row:SetPoint("TOPLEFT", W.content, "TOPLEFT", 0, yOff)
            row:SetPoint("TOPRIGHT", W.content, "TOPRIGHT", 0, yOff)
            row.iconFrame:SetSize(snapHeight, snapHeight)
        end
    end

    -- Re-apply each bar's fill geometry (full row vs thin-line bottom strip) on every
    -- settings apply: BarThinLine / BarThinLineHeight can toggle without snapHeight
    -- changing, so this isn't covered by the dirty-gate above. Cheap (user-driven, not
    -- per tick); snapHeight is the live snapped row height clamp for the strip.
    for i = 1, #W.bars do
        ApplyFillGeometry(W.bars[i].row, db, snapHeight)
    end

    -- Header band + content height (VisibleBars) absorb font-size / bar-count
    -- changes; LayoutWindow is idempotent + dirty-gated.
    self:LayoutWindow(W)
end

-- Header title color: the KitnUI theme accent when db.HeaderThemeColor is on,
-- else white. KE:ApplyFontToText resets the FontString tint, so this must run
-- AFTER any header font (re)apply -- both CreateWindow (first paint) and
-- ReapplyBarVisuals (live GUI change) call it.
function DM:ApplyHeaderColor(W)
    if not (W and W.header) then return end
    if self.db and self.db.HeaderThemeColor then
        W.header:SetTextColor(KE:GetAccentColor("theme"))
    else
        W.header:SetTextColor(1, 1, 1)
    end
end

local HEADER_INSET = 4

-- The chip's side tracks the header band: the band height minus 2, kept to
-- 12..18 px, so a small header font never pushes the chip out of the band.
local function BadgeSide(W)
    local side = (W._headerH or 20) - 2
    if side > 18 then side = 18 elseif side < 12 then side = 12 end
    return side
end

-- Sizes, places and colors the window number chip from DM:GetChipStyle.
function DM:PaintIndexBadge(W)
    local badge = W and W.indexBadge
    if not (badge and W.headerBar) then return end
    local side = BadgeSide(W)
    local r, g, b, ink, outline = self:GetChipStyle()
    badge:SetSize(side, side)
    badge:ClearAllPoints()
    badge:SetPoint("LEFT", W.headerBar, "LEFT", 1, 0)
    badge:SetBackdropColor(r, g, b, 1)
    KE:ApplyFontToText(badge.text, self.db and self.db.FontFace, side - 5, outline)
    badge.text:SetTextColor(ink, ink, ink, 1)
end

-- The header's left inset, past the chip while chips show. It holds the type
-- icon, or the title when the icon is hidden.
function DM:AnchorHeaderStart(W)
    if not (W and W.headerBar) then return end
    local inset = HEADER_INSET
    if self._badgesShown then inset = HEADER_INSET + BadgeSide(W) + HEADER_INSET end
    if W.headerIcon then
        W.headerIcon:ClearAllPoints()
        W.headerIcon:SetPoint("LEFT", W.headerBar, "LEFT", inset, 0)
    end
    if W.header and not (W.headerIcon and W.headerIcon:IsShown()) then
        W.header:ClearAllPoints()
        W.header:SetPoint("LEFT", W.headerBar, "LEFT", inset, 0)
        if W._isThreat then self:SyncThreatHeader(W) end
    end
end

-- Re-applies font (header + every bar's rank/name/value) and the status-bar
-- texture to every built row. The cached value/name strings are NOT secret out
-- of combat; a font swap doesn't change the string, so the next Tick repaints
-- naturally. Called by DM:ApplySettings.
function DM:ReapplyBarVisuals(W)
    local db = self.db
    local face = db and db.FontFace
    local size = db and db.FontSize
    -- Header text has its own size (falls back to the bar FontSize when the override is
    -- unset); bars/detail/selector keep `size`. LayoutWindow re-sizes the header glyph.
    local headerSize = db and ((db.HeaderFontSize or db.FontSize) or 12)
    local outline = db and db.FontOutline
    local texPath = KE:GetStatusbarPath(db and db.StatusBarTexture or "KitnUI")

    KE:ApplyFontToText(W.header, face, headerSize, outline)
    -- Title color is (re)applied in RenderWindow's header block, which the
    -- W._headerType = nil below forces to rebuild next tick -- the render path is
    -- where the live recolor actually sticks (matching how the bar colors
    -- live-update); a one-shot set here did not. See DM:ApplyHeaderColor.
    -- Combat clock tracks the header font; the re-apply resets the FontString
    -- tint, so nil the frozen dirty key. The re-tint lands on the next render --
    -- the ApplyHeaderIcons call at the end of this function only re-gates
    -- visibility, and during a settings apply the clock cache has just been
    -- cleared, so that call hides rather than re-tints.
    if W.clock then
        KE:ApplyFontToText(W.clock, face, headerSize, outline)
        W._clockFrozen = nil
    end
    -- Force RenderWindow's header block to rebuild next tick so a live GUI change to
    -- ShowTypeIcon (or the header font) re-evaluates the meter-type glyph + title anchor --
    -- that block is otherwise dirty-gated on meter/session type, which a toggle doesn't move.
    W._headerType = nil
    if W.threatMsg then
        KE:ApplyFontToText(W.threatMsg, face, size, outline)
        W.threatMsg:SetTextColor(0.6, 0.6, 0.6)
    end
    for i = 1, #W.bars do
        local bar = W.bars[i]
        local row = bar.row
        row.fill:SetStatusBarTexture(texPath)
        KE:ApplyFontToText(row.rank, face, size, outline)
        KE:ApplyFontToText(row.name, face, size, outline)
        KE:ApplyFontToText(row.value, face, size, outline)
        -- Drop the per-bar color dirty caches so the next Tick repaints fill / name / value
        -- color with the live BarColorMode / BarColor / BarColorAlpha / BarTextColor (all
        -- GUI-only -- the per-attribute caches in RenderBar wouldn't otherwise notice). The
        -- value-color nil also matters because ApplyFontToText above resets the FontString
        -- color, so RenderBar must re-apply BarTextColor on the next tick.
        bar._cachedColorClass = nil
        bar._cachedNameColorClass = nil
        bar._cachedNameColorOn = nil
        bar._cachedValColorTbl = nil
        -- The name gap is pixel-snapped and the layout key does not carry the pixel
        -- size, so a settings apply is what re-snaps it.
        bar._layoutKey = nil
        bar._threatValKey = nil
        bar._threatOutlineSet = nil
    end

    -- The detail panel (Detail.lua) is lazily built once on first bar click, so it
    -- only exists after EnsureDetail has run. When present, its rows + message line
    -- must absorb the same live font/texture change as the main bars -- same
    -- pattern as the W.bars loop above (detail rows store the bar table, so the
    -- widget tree is on entry.row). Otherwise the detail panel is the lone widget
    -- set that keeps the old appearance after a GUI font/texture change.
    if W.detail then
        if W.detail.rows then
            for _, entry in ipairs(W.detail.rows) do
                local row = entry.row
                row.fill:SetStatusBarTexture(texPath)
                KE:ApplyFontToText(row.label, face, size, outline)
                KE:ApplyFontToText(row.value, face, self.DetailSubFontSize(size), outline)
            end
        end
        if W.detail.msg then
            KE:ApplyFontToText(W.detail.msg, face, size, outline)
        end
    end

    -- Selector cards (Selector.lua) absorb the same live font change. Lazy-built, so
    -- this is a no-op until the user first opens the selector for this window.
    if W.selector and W.selector.cards then
        local cardSize = math_max(8, (size or 12) - 2)
        for _, card in ipairs(W.selector.cards) do
            KE:ApplyFontToText(card.label, face, cardSize, outline)
        end
    end

    -- Segment-menu rows (SegmentMenu.lua) likewise. Pooled + lazy-built, so this is a
    -- no-op until the ⌚ picker has been opened once for this window. The pinned
    -- Current/Overall footer rows live OUTSIDE the scroll content (s.footRows) --
    -- any new text element added to the menu must join one of these loops or it
    -- keeps a stale font after a live GUI change.
    if W.segMenu then
        local rowSize = math_max(8, (size or 12) - 1)
        if W.segMenu.rows then
            for _, row in ipairs(W.segMenu.rows) do
                KE:ApplyFontToText(row.text, face, rowSize, outline)
            end
        end
        if W.segMenu.footRows then
            for _, row in ipairs(W.segMenu.footRows) do
                KE:ApplyFontToText(row.text, face, rowSize, outline)
            end
        end
    end

    -- Per-key flyout rows (SegmentMenu.lua EnsureSegmentFlyout/OpenSegmentFlyout)
    -- are a separate pooled row set from W.segMenu above and must join the same
    -- live-refresh pass or they keep a stale font after a GUI font change.
    if W.segFlyout and W.segFlyout.rows then
        local rowSize = math_max(8, (size or 12) - 1)
        for _, row in ipairs(W.segFlyout.rows) do
            KE:ApplyFontToText(row.text, face, rowSize, outline)
        end
    end

    -- The hover quick-peek tip (Detail.lua) is a module-level singleton shared by
    -- every window and lives in Detail.lua's file scope, so it can't be reached
    -- through W here. Route the same font/texture reapply through a DM method;
    -- it is a no-op until the tip is first built and is window-agnostic.
    if self.ReapplyHoverTipVisuals then
        self:ReapplyHoverTipVisuals()
    end

    -- Header icons (segment / reset / settings) follow ShowHeaderIcons /
    -- HeaderIconsMouseover. Re-applied here so a live GUI toggle takes effect
    -- without a /reload (CreateWindow does the first apply).
    self:ApplyHeaderIcons(W)
end

---------------------------------------------------------------------------------
-- Header-icon visibility
--
-- ShowHeaderIcons=false hides all three header buttons outright. When shown,
-- HeaderIconsMouseover=true keeps them at alpha 0 until the window frame is
-- hovered (revealed on OnEnter, hidden again on OnLeave); false leaves them
-- fully visible. Built once in CreateWindow, so this only flips alpha/Show and
-- (re)wires the frame's hover scripts -- safe to call every ApplySettings.
--
-- ALL windows follow the single global HeaderIconsMouseover toggle. (The earlier
-- per-window rule that force-revealed-on-hover every non-#1 window was reverted: the
-- "Only on mouseover" toggle now covers that intent for the whole dock, so a stacked
-- secondary window shows its icons at rest exactly like #1 when the toggle is off.)
---------------------------------------------------------------------------------
-- True when any body-covering overlay (view-selector grid / detail breakdown /
-- segment-menu popup) is open for W. The header icons are children of W.frame, so
-- when one of these mouse-enabled overlays steals W.frame's mouse focus the normal
-- OnLeave path collapses them to alpha 0 and (since the cursor never re-enters
-- W.frame) leaves the controls unreachable -- this predicate keeps them visible while
-- an overlay is up. Single source of truth for the flag set (extend here if a 4th
-- body overlay is ever added).
local function _AnyOverlayOpen(W)
    return W._selectorOpen or W._detailOpen or W._segMenuOpen
end

-- Settings and Reset are the two rightmost buttons, so hiding the other two moves nothing.
local THREAT_STRIP_ROOM = 38
local THREAT_CLOCK_ROOM = 50

-- The buttons a Threat window keeps, and how far its title may run.
function DM:SyncThreatHeader(W)
    if not self.threatOffered then return end
    local db = self.db
    local show = not db or db.ShowHeaderIcons ~= false
    local btns = W.headerBtns
    if btns and show then
        btns.segment:SetShown(not W._isThreat)
        btns.report:SetShown(not W._isThreat)
    end
    if not W._isThreat then return end
    if W._segMenuOpen and self.CloseSegmentMenu then self:CloseSegmentMenu(W) end
    local room = (show and not (db and db.HeaderIconsMouseover)) and THREAT_STRIP_ROOM or 4
    if db and db.ShowCombatClock and self._winDisplayPos and self._winDisplayPos[W.idx] == 1 then
        -- The clock's own anchor in ApplyHeaderIcons, which stays where it is.
        room = ((show and not db.HeaderIconsMouseover) and 74 or 4) + THREAT_CLOCK_ROOM
    end
    W.header:SetPoint("RIGHT", W.headerBar, "RIGHT", -room, 0)
    W.header:SetWordWrap(false)
end

function DM:ApplyHeaderIcons(W)
    if not W or not W.headerBtns then return end
    local db = self.db
    local show = not db or db.ShowHeaderIcons ~= false
    local mouseover = db and db.HeaderIconsMouseover

    -- Combat clock anchor: the clock lives IN the icon strip's slot (flush right)
    -- and yields it while the icons are revealed -- mouseover mode hides the clock
    -- during the reveal (SetHeaderIconAlpha drives _clockSuppressed), so the two
    -- never overlap. Only the ALWAYS-visible icon mode pushes the clock left past
    -- the strip (the report button's left edge sits ~70px in on MakeHeaderBtn's
    -- step grid). Anchored to the headerBar strip so vertical centering tracks the
    -- band height. Any mode change re-lands here, so drop a stale suppression
    -- (e.g. mouseover turned off while revealed) before re-gating.
    if W.clock and W.headerBar then
        W._clockSuppressed = false
        W.clock:ClearAllPoints()
        -- +1 y: the FontString reads a touch low when dead-centered in the band
        -- (descender space), so it rides one pixel high of center. Eyeball knob.
        W.clock:SetPoint("RIGHT", W.headerBar, "RIGHT", (show and not mouseover) and -74 or -4, 1)
        -- Re-gate the clock's visibility too: LayoutDock re-runs this per placed
        -- window on every structural pass with a FRESH _winDisplayPos, so a dock
        -- rearrangement that moves display position 1 migrates the clock to the
        -- new #1 window immediately instead of leaving a stale one until the next
        -- Tick (Remove/Move/arrangement paths don't Tick on their own -- only
        -- AddWindow sets _needsRenderAfterLayout). Visibility ONLY -- the text is
        -- not recomputed here, so nothing is lost by re-gating.
        self:RefreshClockVisibility(W)
    end

    if not show then
        -- Hidden entirely; drop any hover scripts so a stale mouseover handler
        -- can't re-reveal them after the toggle is turned off.
        for _, b in pairs(W.headerBtns) do
            b:Hide()
        end
        self:SyncThreatHeader(W)
        if W._headerIconHover then
            self:_UnwireHeaderHover(W)
        end
        return
    end

    -- Shown. Make sure each button frame is visible; the mouseover branch uses
    -- alpha (not Show/Hide) so the frames keep receiving the window's OnEnter.
    for _, b in pairs(W.headerBtns) do
        b:Show()
    end
    self:SyncThreatHeader(W)

    if mouseover then
        for _, b in pairs(W.headerBtns) do
            b:SetAlpha(0)
        end
        if not W._headerIconHover and W.headerBar then
            -- Drive the reveal off the dedicated header-bar region (the whole strip,
            -- title -> icons) rather than the window frame, so hovering ANYWHERE on the
            -- header reveals/holds the icons. RevealHeaderIcons shows them; HeaderIconLeave
            -- hides them only on a genuine exit from the strip (it re-checks
            -- headerBar:IsMouseOver, which is geometric over the icons too -- no flicker)
            -- and keeps them up while an overlay is open. The icons' own OnEnter/OnLeave
            -- call the same pair, so entering/leaving directly on an icon is covered too.
            W.headerBar:EnableMouse(true)
            W.headerBar:SetScript("OnEnter", function()
                DM:RevealHeaderIcons(W)
                DM:NoteWindowHover(W, true)
            end)
            W.headerBar:SetScript("OnLeave", function()
                DM:HeaderIconLeave(W)
                DM:NoteWindowHover(W, false)
            end)
            W._headerIconHover = true
        end
        -- Re-derive the reveal from the LIVE overlay/hover state: the alpha-0 loop
        -- above is only the at-rest baseline. A mid-overlay re-apply (ApplySettings
        -- while the segment menu is open) or one with the cursor already on the
        -- strip would otherwise collapse the icons under the open overlay -- and,
        -- with the clock sharing the slot, pop the clock in beneath it.
        self:SyncHeaderIconsToOverlayState(W)
    else
        for _, b in pairs(W.headerBtns) do
            b:SetAlpha(1)
        end
        if W._headerIconHover then
            self:_UnwireHeaderHover(W)
        end
    end
end

-- Hover helper for the mouseover-reveal mode; pulls the icon set to alpha a.
-- Every reveal/hide (hover, icon-leave, overlay sync) funnels through here, so
-- this is also where the combat clock yields/reclaims the shared header slot:
-- revealed icons suppress the clock, hiding them hands the slot back.
function DM:SetHeaderIconAlpha(W, a)
    if not W or not W.headerBtns then return end
    for _, b in pairs(W.headerBtns) do
        b:SetAlpha(a)
    end
    W._clockSuppressed = (a or 0) > 0
    -- Visibility ONLY: suppression is temporary and does not change which fight
    -- the window is showing, so the clock comes back intact when it lifts.
    self:RefreshClockVisibility(W)
end

-- Force the header icons visible while any overlay is open, restore the at-rest alpha
-- (0) once they all close. Called from every overlay open/close (Selector / Detail /
-- SegmentMenu) so the icons snap to the right state immediately rather than waiting for
-- a W.frame:OnEnter that never comes while a child overlay owns the mouse. An overlay
-- closing with the cursor still on the header strip keeps the reveal (IsMouseOver --
-- same geometric test HeaderIconLeave uses): no OnEnter re-fires without a boundary
-- crossing, so dropping to 0 here would collapse the icons (and swap the clock in)
-- under an actively hovering cursor. No-op unless mouseover-reveal is active for this
-- window (_headerIconHover is false in the always-visible and hide-entirely modes,
-- where the alpha is owned elsewhere).
function DM:SyncHeaderIconsToOverlayState(W)
    if not W or not W.headerBtns or not W._headerIconHover then return end
    local up = _AnyOverlayOpen(W) or (W.headerBar and W.headerBar:IsMouseOver())
    self:SetHeaderIconAlpha(W, up and 1 or 0)
end

-- Reveal the header icons (mouseover-reveal mode only -- no-op otherwise). Called from
-- W.headerBar:OnEnter (the whole header strip is the hover zone) and from each icon's
-- own OnEnter. The latter covers entering the strip directly onto an icon (icons sit at
-- frame level +5, above the headerBar region, so headerBar:OnEnter wouldn't fire there).
-- Paired with HeaderIconLeave, which owns the hide side.
function DM:RevealHeaderIcons(W)
    if not W or not W._headerIconHover then return end
    self:SetHeaderIconAlpha(W, 1)
end

-- The OnLeave counterpart: hide only on a genuine exit from the header strip.
-- icon->icon and icon->strip moves keep the icons up; leaving the strip (or, while
-- an overlay holds them open, never) hides them. The icons' own OnLeave calls this
-- too, which catches the icon->outside case. No-op outside mouseover-reveal mode.
function DM:HeaderIconLeave(W)
    if not W or not W._headerIconHover then return end
    if _AnyOverlayOpen(W) then return end
    -- headerBar:IsMouseOver() is geometric and spans the whole header strip (title ->
    -- icons), so it's true while the cursor is on any icon or any bare header area --
    -- only a true exit from the strip hides the icons.
    if W.headerBar and W.headerBar:IsMouseOver() then return end
    self:SetHeaderIconAlpha(W, 0)
end

-- Dock splitters overlap the header strips and take mouse focus, so leaving a
-- header through one runs HeaderIconLeave while the cursor is still over the
-- strip, and no later leave of ours follows. The splitter's OnLeave calls this to
-- re-run that check for every window.
function DM:RecheckHeaderIcons()
    if not self.windows_rt then return end
    for _, W in pairs(self.windows_rt) do
        self:HeaderIconLeave(W)
    end
end

-- Tear down the header-bar hover wiring and release its mouse capture (so it stops
-- intercepting clicks once mouseover-reveal is off / the icons are hidden entirely).
-- Mirrors the old W.frame teardown the reveal used before it moved to W.headerBar.
function DM:_UnwireHeaderHover(W)
    if W.headerBar then
        W.headerBar:SetScript("OnEnter", nil)
        W.headerBar:SetScript("OnLeave", nil)
        W.headerBar:EnableMouse(false)
    end
    W._headerIconHover = false
end

---------------------------------------------------------------------------------
-- Combat clock (header)
--
-- Fight length "[M:SS]" at the right end of the display-position-1 window's
-- header band (db.ShowCombatClock, default off). Painted from KE.CombatState's
-- OnClockTick; it renders the FIGHT and restarts at a boss pull with the bars
-- below it.
--
-- TWO SOURCES, chosen by what the window is showing. A window on a STORED
-- session -- pinned from the segment menu, or fallen back to the newest stored
-- session out of combat -- reads that session's own durationSeconds, off the
-- same object the bars render from, so the two cannot describe different fights.
-- A window on a LIVE or FROZEN machine reads KE.CombatState:GetDuration(), a
-- pure accessor that takes no reading of its own.
--
-- A stored session's duration MAY BE SECRET, and DM.ClockText is what handles
-- it: a secret renders as whole seconds and skips the dirty check, because
-- comparing a secret throws.
--
-- The frozen time renders DIMMED so a settled fight reads at a glance as over;
-- the live tick is bright. _clockSuppressed (SetHeaderIconAlpha) yields the
-- shared slot while the mouseover icons are revealed.
---------------------------------------------------------------------------------

-- May the clock be on screen at all? Shared so the two entry points below cannot
-- disagree.
--
-- It does NOT test liveness, and that is deliberate. A window on a stored
-- session, or the reload fallback (reached only when the machine has no fight
-- at all), can both produce a valid duration with the machine idle. Having TEXT
-- is the proof, and both callers establish that before they get here -- the
-- render path by computing it, the visibility path via _clockHasText.
-- Re-testing liveness here would compute the reload fallback and then hide it
-- on the same paint.
local function ClockGateOpen(self, W)
    local db = self.db
    if not (db and db.ShowCombatClock) then return false end
    if W._clockSuppressed then return false end
    if not (self._winDisplayPos and self._winDisplayPos[W.idx] == 1) then return false end
    return true
end

-- Frozen = dimmed, live = bright. ReapplyBarVisuals nils _clockFrozen after a
-- font re-apply (which resets the FontString color) so this re-tints then too.
local function ApplyClockTint(self, W, clock)
    local frozen = KE.CombatState:IsFrozen()
    if W._clockFrozen ~= frozen then
        W._clockFrozen = frozen
        if frozen then
            clock:SetTextColor(0.45, 0.45, 0.45)
        else
            clock:SetTextColor(0.85, 0.85, 0.85)
        end
    end
end

local function ShowClock(W, clock)
    if W._clockShown ~= true then W._clockShown = true; clock:Show() end
end

local function HideClock(W, clock)
    if W._clockShown then W._clockShown = false; clock:Hide() end
end

-- Drop every window's cached clock text. Called where the module RE-SCOPES what
-- a window shows, never where it merely MOVES frames: a splitter drag reaches
-- LayoutDock without re-scoping anything and without a render following, so
-- clearing there would blank a valid clock until some unrelated repaint.
function DM:ClearClockCache()
    if not self.windows_rt then return end
    for _, W in pairs(self.windows_rt) do
        W._clockText = nil
        W._clockHasText = false
    end
end

-- Re-gate visibility ONLY. No duration is read and no text is written, so a
-- suppressed clock comes back intact when the suppression lifts. _clockHasText
-- is what says there is something to come back to -- _clockText cannot answer
-- that, because it is also nil while a SECRET string is on screen.
function DM:RefreshClockVisibility(W)
    local clock = W and W.clock
    if not clock then return end
    if not W._clockHasText or not ClockGateOpen(self, W) then
        HideClock(W, clock)
        return
    end
    ApplyClockTint(self, W, clock)
    ShowClock(W, clock)
end

-- The render path, and its only caller.
--
-- ORDER IS MANDATORY: COMPUTE, WRITE, THEN GATE. DM:SelectSegment re-scopes a
-- window and repaints it WHILE the segment menu is still open, so that render
-- runs suppressed and the gate fails. Testing the gate first would compute
-- nothing, leave the new session's duration unwritten, and put the previous
-- pin's number back on screen the moment the menu closed. Computing first is
-- also what lets SelectSegment stay out of ClearClockCache's call sites.
-- authoritative is true only for the service's own clock broadcast. Ordinary
-- bar repaints pass nothing, and they may not blank a live clock during the
-- warm-up gap; the broadcast may, because it carries the reading itself.
function DM:UpdateCombatClock(W, session, authoritative)
    local clock = W and W.clock
    if not clock then return end

    -- Stored or live. EffectiveSessionID is the module's own predicate for "this
    -- window is showing a stored session" and covers BOTH the pin and the
    -- out-of-combat fallback -- splitting on the pin alone would miss the case
    -- where a key-completing kill makes the bars fall back to a run-level
    -- session the live clock never timed. Both fields are plain.
    -- Threat has no stored fight, so a pin cannot hide the live clock.
    local storedID = not (session and session.isThreat) and self.EffectiveSessionID and self:EffectiveSessionID(W)
    local duration
    if storedID then
        duration = session and session.durationSeconds
    elseif not self._clockCleared and (KE.CombatState:IsLive() or KE.CombatState:IsFrozen()) then
        -- Warm-up hold: a new fight resets the pin, so an ordinary bar repaint
        -- landing in the gap before the first reading would blank this clock.
        -- BlankCombatClock clears the text at a genuine start, so the hold
        -- cannot carry a finished fight into a new one.
        if not authoritative and KE.CombatState:GetDuration() == nil and W._clockHasText then return end
        -- The branch condition is LIVENESS, not a non-nil duration: splitting on
        -- the duration would drop into the fallback below before the pin is
        -- warm and paint a raw session read, possibly secret, in place of the
        -- machine's own reading.
        duration = KE.CombatState:GetDuration()
    else
        -- No live or frozen fight at all, which after a /reload mid-session is the normal
        -- state. Ask for the WINDOW'S OWN session type rather than assuming
        -- Current. The raw result goes to ClockText: unlike the anchor, which
        -- feeds a subtraction, this feeds a formatter that accepts secrets, so
        -- rejecting a secret here would blank the clock after every in-combat
        -- reload.
        local cfg = self.ResolveWindowConfig and self:ResolveWindowConfig(W.idx)
        local sType = cfg and cfg.SessionType
        if sType and C_DamageMeter and C_DamageMeter.GetSessionDurationSeconds then
            local ok, dur = pcall(C_DamageMeter.GetSessionDurationSeconds, sType)
            if ok then duration = dur end
        end
    end

    -- Two returns, so the call cannot hide behind an `and`: `x and f()` keeps
    -- only the first value, which would leave isSecret nil on every paint and
    -- send a secret string into the comparison below.
    local text, isSecret
    if self.ClockText then text, isSecret = self.ClockText(duration) end

    -- isSecret FIRST: text may be a SECRET string on the stored branch, and
    -- testing it for nil would compare against a secret. One chain, not three
    -- statements -- separate ifs put the nil test back on the secret path.
    if isSecret then
        clock:SetText(text)
        W._clockText = nil          -- never cache a value that cannot be compared
        W._clockHasText = true
    elseif text then
        if W._clockText ~= text then
            W._clockText = text
            clock:SetText(text)
        end
        W._clockHasText = true
    else
        -- COMPUTED hide: there is no duration, so the cache is stale by definition.
        W._clockText = nil
        W._clockHasText = false
        HideClock(W, clock)
        return
    end

    -- GATE hide, which clears NOTHING. The text above was just computed and is
    -- correct; it is simply not on screen right now.
    if not ClockGateOpen(self, W) then
        HideClock(W, clock)
        return
    end
    ApplyClockTint(self, W, clock)
    ShowClock(W, clock)
end

-- Drops the clock's text and hides it. Called at a genuine combat start so the
-- warm-up hold in UpdateCombatClock has nothing stale to hold on to.
function DM:BlankCombatClock()
    if not self.windows_rt then return end
    for _, W in pairs(self.windows_rt) do
        if W.clock then
            W._clockText = nil
            W._clockHasText = false
            HideClock(W, W.clock)
        end
    end
end

-- Stands in for a Threat session, so a clock tick never reads threat.
local THREAT_CLOCK_SESSION = { isThreat = true }

-- The clock, and nothing else. Calling Tick here would repaint every bar and
-- total on every clock tick; the split also lets the totals keep a kill's
-- finalize delay while the clock lands at once.
-- _winDisplayPos holds at most db.MaxWindows entries, so the scan is cheap.
function DM:RepaintCombatClock(authoritative)
    -- The same gate ClockGateOpen tests first, hoisted ahead of the resolve
    -- chain: the clock is off by default, and this runs on every clock tick.
    if not (self.db and self.db.ShowCombatClock) then return end
    if not (self.windows_rt and self._winDisplayPos) then return end
    for idx, W in pairs(self.windows_rt) do
        if self._winDisplayPos[idx] == 1 then
            local cfg = self:ResolveWindowConfig(idx)
            if cfg and cfg.Enabled then
                local meterType = self:EffectiveMeterType(idx, cfg)
                local session = THREAT_CLOCK_SESSION
                if meterType ~= self.THREAT_TYPE then
                    session = self:ResolveRenderSession(W, cfg, meterType)
                end
                self:UpdateCombatClock(W, session, authoritative)
            end
            return
        end
    end
end

---------------------------------------------------------------------------------
-- Nickname support
--
-- Substitutes nicknames for player names on the bars at DISPLAY time only:
-- chat reports and the Detail targets keying (bar._rawName) keep real names.
-- The source is the external provider, filtered by
-- KE:ResolveNicknamePrecedence (Core/Nicknames.lua). Always on; the only
-- switch is NSAPI's own.
-- Resolution never touches a secret name -- the self row keys off isLocalPlayer
-- (NeverSecret), plain names are memoized in nickLookup once KE:BuildNicknameKey
-- resolves, and a secret-in-combat name falls back to the nickByGUID memo
-- learned while it was plain. A player never seen plain this session keeps
-- their real name until combat drops.
---------------------------------------------------------------------------------

-- The player's own nickname, resolved once and cached on the module (false =
-- confirmed none set) so the isLocalPlayer render path does no per-tick
-- provider call. OnNicknamesChanged nils the cache so a change re-resolves.
-- Caches ONLY once the identity actually resolved: at the login-time first
-- paint UnitFullName / GetNormalizedRealmName can still be nil, and caching
-- `false` then would stick "no nickname" for the session (the render path only
-- calls back in while _selfNick is nil) -- returning nil un-cached lets the
-- next tick retry, which settles within moments of login.
function DM:ResolveSelfNickname()
    local name, realm = UnitFullName("player")
    if not name or name == "" then return nil end
    if not realm or realm == "" then realm = GetNormalizedRealmName() end
    if not realm or realm == "" then return nil end
    local nick = KE:ResolveNicknamePrecedence(KE:GetNSRTNickname("player"), name) or false
    self._selfNick = nick
    return nick
end

-- Display-point nickname resolution shared by the bar render path and the
-- module's other player-name surfaces (the hover-tip / detail-panel enemy
-- breakdowns in Detail.lua): plain raw name in ("Name" or "Name-Realm" -- the
-- CALLER guarantees it is non-secret), nickname string or nil out. One
-- nickLookup memo index in the steady state; a miss asks the provider once
-- and remembers hit AND miss.
-- Memoizes only a REAL resolution: KE:BuildNicknameKey is nil while the realm
-- is still unresolved (login-time first paint), and caching that false would
-- kill nicknames for the whole session.
function DM:LookupNickname(rawName)
    if not rawName or rawName == "" then return nil end
    local c = nickLookup[rawName]
    if c == nil then
        local key = KE:BuildNicknameKey(rawName, GetNormalizedRealmName())
        c = KE:ResolveNicknamePrecedence(KE:GetNSRTNickname(rawName), rawName) or false
        if key then nickLookup[rawName] = c end
    end
    return c or nil
end

-- Nickname-change hook, called from KE:RefreshNicknameTags (NSAPI's own change
-- callback). Drops the memos so the next
-- paint re-resolves, with the in-combat exception below; the trailing Tick
-- repaints immediately, because a change usually lands out of combat where
-- no ticker runs to pick it up --
-- Tick is safe from an arbitrary context, see the wheel handler.
function DM:OnNicknamesChanged()
    wipe(nickLookup)
    -- nickByGUID is the only nickname source while names are secret, and it
    -- relearns on a plain tick, which does not come until combat ends. Wiping
    -- it mid-pull blanks every nickname on the meter for the rest of the fight.
    -- DetailCombatActive rather than InCombatLockdown: that flag drops when the
    -- viewer dies, while the names stay secret.
    if not DM.DetailCombatActive() then wipe(nickByGUID) end
    self._selfNick = nil
    if self.enabled and self.Tick then self:Tick() end
end

---------------------------------------------------------------------------------
-- Render path
--
-- RenderWindow repaints one window from its current session; RenderBar fills a
-- single row. Both run on every Tick (combat-gated), so they are written to the
-- secret-value contract:
--   * width is driven by native StatusBar interpolation (SetValue accepts secret
--     values) -- NEVER any Lua arithmetic / lerp on an amount.
--   * sources are PRE-SORTED descending by the API; the loop index IS the rank.
--     Never table.sort or compare amounts.
--   * secret-aware text: SetText(secret) is fine, but == / ~= on a secret string
--     throws. So a secret string is set unconditionally and its dirty cache set
--     nil; a plain string is dirty-checked (skip SetText when unchanged).
-- Per-attribute dirty caches: only touch a widget when its value actually changed.
---------------------------------------------------------------------------------

-- The gray line under a Threat window's rows, made on first need. top is the
-- height of the rows above it, so a bar height change moves it too.
function DM:PaintThreatLine(W, text, top)
    local line = W.threatMsg
    local db = self.db
    if not line then
        line = W.content:CreateFontString(nil, "OVERLAY")
        line:SetJustifyH("LEFT")
        line:SetWordWrap(false)
        KE:ApplyFontToText(line, db and db.FontFace, db and db.FontSize, db and db.FontOutline)
        line:SetTextColor(0.6, 0.6, 0.6)
        W.threatMsg = line
    end
    if W._threatLineText ~= text or W._threatLineTop ~= top then
        W._threatLineText, W._threatLineTop = text, top
        local y = -top - 3
        line:ClearAllPoints()
        line:SetPoint("TOPLEFT", W.content, "TOPLEFT", 3, y)
        line:SetPoint("TOPRIGHT", W.content, "TOPRIGHT", -3, y)
        line:SetText(text)
    end
    line:Show()
end

-- Repaints one window. Resolves the live per-context config, sets the header to
-- a readable "<Session> <Type>" label, pulls the cached session (memoized per
-- Tick by Core), and renders up to VisibleBars (hard-clamped to the pool size)
-- bars onto the scrollable content child. The body ScrollFrame clips to the
-- viewport, so a short pane shows the rows that fit and the mouse wheel reaches
-- any overflow; bars beyond the source count are hidden.
function DM:RenderWindow(W)
    local cfg = self:ResolveWindowConfig(W.idx)
    if not cfg or not cfg.Enabled then
        W.frame:Hide()
        return
    end
    W.frame:Show()

    -- Effective meter type: the configured per-context type, or a live in-world view
    -- override (right-click selector, Selector.lua) when one is active for this
    -- segment. Resolved via EffectiveMeterType so the override never mutates the
    -- persisted cfg table (cfg is a live db reference SelectSegment writes to).
    local meterType = self:EffectiveMeterType(W.idx, cfg)

    -- Deaths renders differently: the value shows the death time (M:SS) and the
    -- bar carries no damage-proportional fill. Overall deaths show no time.
    -- Both are plain enum comparisons (cfg.* are config values, never secret),
    -- stashed on W for RenderBar to read without re-resolving the config per bar.
    local isDeaths = (meterType == Enum.DamageMeterType.Deaths)
    W._isDeaths = isDeaths
    W._isOverall = (cfg.SessionType == Enum.DamageMeterSessionType.Overall)
    -- Count-based types (Interrupts / Dispels) have no meaningful per-second:
    -- RenderBar reads this to drop the rate half of the value string, so those
    -- windows show just the count ("3", not "3 | 0"). Plain enum lookup into the
    -- Core.lua whitelist (DM.RATE_METER_TYPES) -- never secret.
    W._isRateType = (self.RATE_METER_TYPES and self.RATE_METER_TYPES[meterType]) == true
    -- Enemy Damage Taken: the sources are enemy mobs (no class), so RenderBar tints their
    -- bars red instead of the classless gray fallback -- it reads as the
    -- "enemy" view at a glance. Plain enum compare; stashed for the per-bar color block.
    W._isEnemyTaken = (meterType == Enum.DamageMeterType.EnemyDamageTaken)
    local isThreat = meterType == self.THREAT_TYPE
    -- Here, not in Tick: a deferred render is the first to learn of a new view.
    if isThreat ~= (W._isThreat == true) then
        W._isThreat = isThreat
        self:SyncThreatWatch()
    end

    -- Keep the frame/viewport sized to the live appearance DB (dirty-gated, so a
    -- steady config is free). Without a size the body collapses and bars vanish.
    self:LayoutWindow(W)

    -- Header label from the enum config (nil-guarded -> sane defaults; never
    -- concatenate a nil from a missing enum key). SessionType prefixes the type
    -- name, e.g. "Overall Damage Done"; Current is the unprefixed default.
    --
    -- The label depends only on (MeterType, SessionType); both are plain enum
    -- values. Short-circuit on that identity BEFORE the concatenation so the
    -- steady state (config unchanged) allocates zero header strings per tick --
    -- only rebuild + SetText when the resolved config actually changes.
    if meterType ~= W._headerType or cfg.SessionType ~= W._headerSession then
        W._headerType = meterType
        W._headerSession = cfg.SessionType
        W.header:SetText(self:FormatWindowLabel(meterType, cfg.SessionType))
        -- Meter-type glyph leads the title. Show + anchor the title to its right when the
        -- type maps to an icon (every selectable type does); otherwise hide it and pull the
        -- title flush-left so no gap is left. Size is owned by LayoutWindow (header font).
        local iconPath = self.METER_TYPE_ICONS and self.METER_TYPE_ICONS[meterType]
        -- Honor the GUI toggle: ShowTypeIcon=false suppresses the glyph and the title
        -- falls flush-left (the no-icon branch below). Default-on when the key is unset.
        if self.db and self.db.ShowTypeIcon == false then iconPath = nil end
        if W.headerIcon then
            W.header:ClearAllPoints()
            if iconPath then
                W.headerIcon:SetTexture(iconPath)
                W.headerIcon:Show()
                -- LEFT->RIGHT so the title centers vertically on the (larger) glyph.
                W.header:SetPoint("LEFT", W.headerIcon, "RIGHT", 3, 0)
            else
                W.headerIcon:Hide()
                self:AnchorHeaderStart(W)
            end
        end
        -- Recolor the title on every header rebuild. ReapplyBarVisuals nils
        -- W._headerType so a live "Theme Color Header" toggle (or a theme change)
        -- re-enters this block and repaints; a meter-type switch keeps it correct too.
        self:ApplyHeaderColor(W)
        W._threatTitle = nil
        self:SyncThreatHeader(W)
    end

    -- Segment/history: W._curSessionID pins a specific stored session
    -- (set by the ⌚ menu, ToggleSegmentMenu). nil = live cfg.SessionType.
    -- ResolveRenderSession wraps CachedSession (per-Tick memo) and adds the
    -- "Current = last fight" fallback: out of combat, an unpinned Current window
    -- whose live session emptied (post-encounter finalize) shows the newest
    -- stored session instead of blanking out.
    local session = self:ResolveRenderSession(W, cfg, meterType)

    if isThreat and session and session.title ~= W._threatTitle then
        W._threatTitle = session.title
        W.header:SetText(session.title)
    end

    -- Combat clock (display-position-1 window only; see UpdateCombatClock).
    -- Placed AFTER the session resolution, and that is load-bearing twice over:
    -- a window on a stored session reads its duration off this very object, and
    -- ResolveRenderSession is what sets _fallbackSessionID, which the stored/live
    -- branch test depends on. A nil session here is real (no data this segment)
    -- and takes the computed-hide path.
    self:UpdateCombatClock(W, session)

    local sources = session and session.combatSources
    W._deathLiveView = (isDeaths and self:IsLiveCurrent(W, cfg)) or nil
    -- While the settings are open out of combat, sample rows fill whatever the
    -- real rows leave of the viewport; the real rows keep all their behavior.
    local sampling = self._guiPreview and not InCombatLockdown() and not self._ticker
    -- Threat has no amounts to continue below, so its samples fill from the top.
    local threatSampling = isThreat and sampling
    local threatSampleMax
    if threatSampling then
        sources, threatSampleMax = self.ThreatSampleRows(self.db and self.db.Threat and self.db.Threat.Bars)
    end
    if not sources and sampling then sources = NO_SOURCES end
    local threatLine = isThreat and not threatSampling and session and session.emptyText or nil
    if not threatLine and W.threatMsg then W.threatMsg:Hide() end
    -- Sources per class in the session, excluding the player's own. The roster
    -- side excludes the player too; counting one population against the other is
    -- what made a player and an ally of the same class refuse each other.
    W._classRowCounts = W._classRowCounts or {}
    wipe(W._classRowCounts)
    -- Per class, spec -> row count (key 0: unknown spec). The inner tables are
    -- kept and emptied, so a steady render allocates nothing.
    W._classSpecRowCounts = W._classSpecRowCounts or {}
    for _, bySpec in pairs(W._classSpecRowCounts) do wipe(bySpec) end
    if not sources then
        W._sampleShown = nil
        -- No session/data this segment: hide every built row so stale bars from
        -- a prior segment don't linger. Gate on IsShown so already-hidden rows
        -- skip the redundant widget call.
        for i = 1, #W.bars do
            local row = W.bars[i].row
            if row:IsShown() then row:Hide() end
        end
        return
    end

    -- Deaths: the API returns death sources most-recent-first. Reverse to
    -- chronological into a reused per-window scratch table (no per-tick garbage),
    -- and drop two kinds of row.
    --
    -- A missing or unusable recap id: that row has nothing to open. deathRecapID
    -- is NeverSecret; still issecretvalue-guarded defensively.
    --
    -- A tagged Feign Death, but only inside feignScope. All four terms are
    -- load-bearing. A pinned segment and an Overall window can show own-rows from
    -- two different fights together, where an id -- the only identity a tag has --
    -- stops identifying one death. A fallback session is a fight the tags never
    -- watched. And a Current list keeps its rows after combat drops without
    -- selecting a fallback, so without the combat term the filter would outlive
    -- the fight it belongs to. Anything the scope excludes simply shows the feign,
    -- which is the direction every refusal in this feature takes.
    if isDeaths then
        local feignScope = self:IsLiveCurrent(W, cfg) and self:GroupInCombat()
        -- Must run before the loop: FeignTagged consults the result per row.
        if feignScope and self.ScanFeignAmbiguity then
            self.ScanFeignAmbiguity(sources, self._feignTags, self._feignAmbig)
        end
        W._deathScratch = W._deathScratch or {}
        local rev = W._deathScratch
        for k = #rev, 1, -1 do rev[k] = nil end
        for ri = #sources, 1, -1 do
            local s = sources[ri]
            local rid = s and s.deathRecapID
            if rid and not issecretvalue(rid) and rid > 0
                and not (feignScope and self:FeignTagged(rid, s.isLocalPlayer)) then
                rev[#rev + 1] = s
            end
        end
        sources = rev
    end

    -- Render the FULL source list, clamped only by the window's limit (40, or
    -- THREAT_ROW_CAP in a Threat window). VisibleBars
    -- sizes the window (LayoutWindow); rows beyond the viewport land in the scroll
    -- overflow so a raid's whole roster is reachable by wheel -- previously the count
    -- was also clamped to VisibleBars, which left a standalone window with zero
    -- scroll range and the rest of the raid unreachable. #sources is a plain length
    -- (combatSources is a normal array; only the amount FIELDS are secret).
    local count = math_min(#sources, isThreat and THREAT_ROW_CAP or self.BAR_POOL_SIZE)

    -- The FULL source list: not the viewport, and not the bar pool either.
    -- isLocalPlayer and classFilename are both NeverSecret, so this reads nothing
    -- secret. The question this count answers is whether the group can account
    -- for every class-bearing entity in the session, which is not a question
    -- about which rows happen to be drawable -- a member ranked past the pool
    -- still exists, still deals damage, and still has to be accounted for.
    -- Out of combat, on the live Current session only, the walk also records
    -- specs for the roster: pins, Overall, history and the fallback may predate
    -- a respec.
    local harvest = self._specHarvestOpen and self:IsLiveCurrent(W, cfg)
        and not self.DetailCombatActive() and not KE.CombatState:IsLive() and IsInGroup()
    for i = 1, #sources do
        local s = sources[i]
        local cf = s and s.classFilename
        if type(cf) == "string" and cf ~= "" and not DM.PlainOwnRow(s.isLocalPlayer) then
            W._classRowCounts[cf] = (W._classRowCounts[cf] or 0) + 1
            local bySpec = W._classSpecRowCounts[cf]
            if not bySpec then
                bySpec = {}
                W._classSpecRowCounts[cf] = bySpec
            end
            -- Key 0 counts rows of unknown spec; the matcher refuses the class on it.
            local spec = s.specIconID
            if not DM.KnownSpec(spec) then spec = 0 end
            bySpec[spec] = (bySpec[spec] or 0) + 1
            if harvest then
                self.HarvestMeterSpec(self.meterSpecByGUID, self._meterSpecBlocked,
                    self._specHarvestSet, s)
            end
        end
    end

    -- Scroll model. All `count` rows are rendered onto the content child at their
    -- fixed slots; the body ScrollFrame clips to the viewport and the wheel scrolls
    -- through them, so a short pane (e.g. a 35%-height stacked window) shows the rows
    -- that fit and the user wheels to the rest -- no bar is unreachable. _scrollMax
    -- (rendered height minus viewport) drives the wheel clamp wired in CreateWindow;
    -- re-clamp the live scroll here so shrinking the bar count snaps a now-out-of-range
    -- offset back into view. ScrollFrame clipping cuts a partial bottom row cleanly at
    -- the body edge (no bleed into the next stacked window).
    local stride = W._snapStride or 1
    if stride <= 0 then stride = 1 end
    local viewH = (W.body and W.body:GetHeight()) or 0
    -- The empty line takes a row slot, so the wheel reaches it below a full window.
    -- Under two rows of room it takes none: the own-row pin stops at the last data
    -- row, so scrolling onto the line would take the own row off screen.
    local lineSlot = threatLine and viewH >= DM.RowSpan(2, stride, W._snapSpacing)
    local span = DM.RowSpan(lineSlot and count + 1 or count, stride, W._snapSpacing)
    if threatLine then self:PaintThreatLine(W, threatLine, count * stride) end
    W._scrollMax = math_max(0, span - viewH)
    if W.body then
        local cur = W.body:GetVerticalScroll() or 0
        if cur > W._scrollMax then W.body:SetVerticalScroll(W._scrollMax) end
    end

    -- Grow the scroll child to span every rendered row: the native ScrollFrame
    -- clamps SetVerticalScroll to (content - viewport), so leaving it at the
    -- LayoutWindow base height (VisibleBars rows) would pin the scroll range at 0
    -- and make the overflow unreachable. Never shrink below the base height (a
    -- short list keeps the body's full hit area for the right-click catcher).
    -- Dirty-gated; LayoutWindow nils the cache when it re-sets the base height.
    local contentH = span
    if contentH < (W._contentH or 0) then contentH = W._contentH or 0 end
    if W._renderContentH ~= contentH then
        W._renderContentH = contentH
        W.content:SetHeight(contentH)
    end

    -- Viewport culling. Only rows whose slot intersects the visible scroll window are
    -- RENDERED (RenderBar = SetValue interpolation re-arm + secret-aware SetText); rows
    -- scrolled out of view are just hidden, skipping their per-tick render work. This is
    -- the steady-state win in a dock pane SHORTER than the bar list (a raid with many
    -- sources, stacked into a short pane). When every row fits -- a standalone window or a
    -- tall pane self-sizes so the rows' span <= viewH -- the range is the full 1..count, so
    -- this is identical to rendering all (no behavior change for the common case). A 1-row
    -- margin each side keeps a partially scrolled row painted. The mouse-wheel handler
    -- (CreateWindow) re-renders this window on scroll so a row revealed by scrolling is
    -- filled before it shows. stride/viewH/scroll/count are all plain numbers -- never a
    -- secret (only the amount FIELDS are secret, and those go through RenderBar's setters).
    local scroll = 0
    local firstVis, lastVis = 1, count
    if viewH > 0 and span > viewH + 0.5 then
        scroll = (W.body and W.body:GetVerticalScroll()) or 0
        firstVis = math_max(1, math_floor(scroll / stride))
        lastVis = math_min(count, math_ceil((scroll + viewH) / stride) + 1)
    end

    -- Always-show-self: when enabled and the player is NOT within the rows the
    -- viewport currently shows, pin their source into the last fully-visible slot
    -- at their REAL rank -- so self stays on screen at any scroll offset (and in a
    -- raid whose roster overflows the viewport). isLocalPlayer is NeverSecret; a
    -- source's index in the pre-sorted combatSources IS its rank (a plain integer).
    -- No arithmetic/compare on any secret amount anywhere -- the only reads are
    -- isLocalPlayer (boolean, NeverSecret) and plain layout numbers.
    -- Skip Deaths: that view is a chronological event LOG, not a ranked list, so
    -- there is no "self rank" to keep on screen -- pinning the player's death into
    -- a fixed slot just displaces a real death and breaks the time order.
    -- Role relevance (PIN_ROLES, top of file): the pin only applies where the
    -- player's own row is meaningful for their role -- Damage views pin
    -- DAMAGER/TANK, Healing views pin HEALER, every other view never pins.
    local pinSource, pinRank, pinSlot
    if self.db and (self.db.AlwaysShowSelf or isThreat) and count >= 1 and not isDeaths then
        local pinRoles = PIN_ROLES[meterType]
        local allowPin = false
        if isThreat then
            allowPin = true
        elseif pinRoles then
            -- The player's OWN assigned role: a plain string ("TANK" / "HEALER" /
            -- "DAMAGER" / "NONE"), read fresh each tick so a role swap applies on
            -- the next paint. "NONE" (solo / world content, no assigned role)
            -- keeps the pin -- the pre-gate behavior.
            local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")
            allowPin = (not role) or role == "NONE" or pinRoles[role] == true
        end
        if allowPin then
            local inView = false
            local viewFirst, viewLast = firstVis, lastVis
            -- firstVis and lastVis carry a culling margin past the viewport; a Threat
            -- own row must be wholly on screen.
            if isThreat and viewH > 0 and span > viewH + 0.5 then
                viewFirst = math_ceil(scroll / stride) + 1
                viewLast = math_min(count, math_floor((scroll + viewH - DM.RowSpan(0, stride, W._snapSpacing)) / stride))
            end
            for i = viewFirst, viewLast do
                local s = sources[i]
                if s and s.isLocalPlayer then inView = true; break end
            end
            if not inView then
                for i = 1, #sources do
                    local s = sources[i]
                    if s and s.isLocalPlayer then
                        pinSource = s
                        pinRank = i
                        break
                    end
                end
                if pinSource then
                    -- Last slot whose whole row fits inside the viewport. Slot i's bottom
                    -- is at most i*stride plus the overhang a negative spacing adds
                    -- (DM.RowSpan), so that overhang comes off the view first.
                    local overhang = DM.RowSpan(0, stride, W._snapSpacing)
                    pinSlot = math_min(count, math_max(firstVis, math_floor((scroll + viewH - overhang) / stride)))
                end
            end
        end
    end

    -- maxAmount may be secret in combat; SetMinMaxValues accepts it, and the
    -- per-bar `or 1` fallback in RenderBar hardens against a malformed session
    -- that omits it. Read once here and pass down. Rows in [firstVis, lastVis] are
    -- filled + shown; sample rows take the slots after the real ones while
    -- sampling; everything else is hidden (no stale bar lingers).
    local maxAmount = session and session.maxAmount
    if threatSampling then maxAmount = threatSampleMax end
    -- The scroll range above follows the real rows only, so they never scroll.
    -- Every bar-pool slot below the real rows gets a sample row; the body
    -- ScrollFrame clips those past the window's bottom.
    local nSamples, samples, sampleMax = 0, nil, nil
    if sampling and not isThreat then
        nSamples = DM.SampleCount(BAR_POOL_SIZE, count)
        local real = sources[count]
        samples, sampleMax = DM.SampleRows(W, nSamples, count, isDeaths, real and real.totalAmount, maxAmount)
        if not samples then nSamples = 0 end
    end
    -- Read by DM.SamplesInView, which decides at click time whether any of them
    -- is on screen.
    W._sampleShown = nSamples > 0 or nil
    W._realCount = count
    if threatSampling then
        W._sampleShown = true
        W._realCount = 0
    end
    local lastRow = math_max(lastVis, count + nSamples)
    -- A list longer than the viewport, or a scroll, needs rows not built yet.
    if lastRow > #W.bars then self:EnsureBars(W, lastRow) end
    for i = 1, #W.bars do
        local bar = W.bars[i]
        local row = bar.row
        if i >= firstVis and i <= lastVis then
            bar._sample = nil
            -- The pin slot (last fully-visible row) shows the pinned player at their
            -- real rank when AlwaysShowSelf pinned one; otherwise the slot's own
            -- source. RenderBar's `rank` arg is the displayed rank; the wheel handler
            -- re-renders on scroll, so the pin tracks the moving viewport.
            local src, rank = sources[i], i
            if pinSource and i == pinSlot then
                src, rank = pinSource, pinRank
            end
            self:RenderBar(W, bar, rank, src, maxAmount)
            -- Show only if not already shown.
            if not row:IsShown() then row:Show() end
        elseif i > count and i <= count + nSamples then
            bar._sample = true
            self:RenderBar(W, bar, i, samples[i - count], sampleMax)
            if not row:IsShown() then row:Show() end
        else
            -- Hide only if currently shown.
            if row:IsShown() then row:Hide() end
        end
    end
end

local THREAT_BLOCK_COLORS = {
    amber = { 0xB4 / 255, 0x79 / 255, 0x0A / 255 },
    red = { 0xC8 / 255, 0x23 / 255, 0x1C / 255 },
}
-- The value sits 3 from the row's right edge; the same gap on its left centers it.
local THREAT_BLOCK_PAD = 3

-- The number's color, the block behind it and the own-row outline. The block gets
-- its left edge from an anchor, as the name gets its right edge, and never measures
-- the value: bars are pooled, so this string may have held another view's secret
-- text, and its measured width can stay secret after a plain SetText.
function DM:PaintThreatValue(bar, src, db)
    local row = bar.row
    bar._threatDressed = true
    local tier = src.threatBlock

    local tcol = db.BarTextColor
    local colorKey = (tier and "white") or tcol
    if bar._threatValKey ~= colorKey then
        bar._threatValKey = colorKey
        -- The next non-Threat paint sets the bar text color again.
        bar._cachedValColorTbl = nil
        if tier then
            row.value:SetTextColor(1, 1, 1)
        else
            row.value:SetTextColor((tcol and tcol[1]) or 1, (tcol and tcol[2]) or 1, (tcol and tcol[3]) or 1)
        end
    end

    local block = bar.threatBlock
    if tier then
        if not block then
            block = row.fill:CreateTexture(nil, "OVERLAY", nil, -1)
            block:SetTexture("Interface\\Buttons\\WHITE8X8")
            block:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
            block:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
            block:SetPoint("LEFT", row.value, "LEFT", -THREAT_BLOCK_PAD, 0)
            bar.threatBlock = block
        end
        if bar._threatBlockTier ~= tier then
            bar._threatBlockTier = tier
            local c = THREAT_BLOCK_COLORS[tier]
            block:SetVertexColor(c[1], c[2], c[3], 1)
        end
        block:Show()
    elseif block then
        block:Hide()
    end

    local outline = bar.threatOutline
    if src.isLocalPlayer == true then
        if not outline then
            outline = CreateFrame("Frame", nil, row, "BackdropTemplate")
            outline:SetAllPoints(row)
            outline:SetFrameLevel(row:GetFrameLevel() + 3)
            bar.threatOutline = outline
        end
        if not bar._threatOutlineSet then
            bar._threatOutlineSet = true
            outline:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = KE:GetPixelSize() })
            local r, g, b = KE:GetAccentColor("theme")
            outline:SetBackdropBorderColor(r, g, b, 1)
        end
        outline:Show()
    elseif outline then
        outline:Hide()
    end
end

function DM:ClearThreatDress(bar)
    bar._threatDressed = nil
    bar._threatValKey = nil
    bar._cachedValColorTbl = nil
    if bar.threatBlock then bar.threatBlock:Hide() end
    if bar.threatOutline then bar.threatOutline:Hide() end
end

-- Fills one bar row from a single (pre-sorted) source. `i` is the source's rank
-- (the API already sorted descending by amount -- never re-sort). Every field
-- that can be secret in combat (totalAmount, amountPerSecond, maxAmount, the
-- formatted value string, the name) is handled on the secret contract; the
-- non-secret fields (classFilename, a plain specIconID) drive the dirty caches.
-- W carries the per-window render state RenderWindow stashed this tick
-- (W._isDeaths / W._isOverall), read below to switch the bar fill + value to the
-- deaths treatment; a later phase (detail breakdown / sticky-player row) reads it too.
function DM:RenderBar(W, bar, i, src, maxAmount)
    if not src then return end
    local row = bar.row

    -- Stash the source identity onto the bar for DM:OpenDetail (Detail.lua).
    -- classFilename, deathRecapID and isLocalPlayer are NeverSecret; sourceGUID
    -- and sourceCreatureID carry NO secrecy annotation and can be secret in
    -- combat. All five assignments are still safe, but for a different reason
    -- than the field annotations: a table-field write never compares the value.
    -- Any later read that COMPARES one of the unannotated two must guard first.
    -- deathRecapID is only meaningful in the Deaths window (nil/<=0 elsewhere);
    -- the detail renderers pick the right one off W._isDeaths.
    bar._sourceGUID = src.sourceGUID
    bar._sourceCreatureID = src.sourceCreatureID
    bar._deathRecapID = src.deathRecapID
    bar._classFilename = src.classFilename
    -- specIconID is the tie-break for the in-combat ally-row join, stored raw
    -- because it is secret on Forever; DM.KnownSpec tests it before any compare.
    -- bar._cachedIconID cannot serve: it is a repaint SIGNATURE that holds
    -- the class token whenever the spec is unresolved, so it is a string in the
    -- one case the tie-break needs a spec.
    bar._specIconID = src.specIconID
    -- isLocalPlayer drives the in-combat detail gate: it is the only identity
    -- the API guarantees readable mid-fight, so it is what decides whether a
    -- breakdown may open at all. Stored raw; the eligibility predicate resolves
    -- it to a plain boolean before anything compares it.
    bar._isLocalPlayer = src.isLocalPlayer

    -- self.db is stable for the lifetime of a Tick (it is the AceDB profile
    -- table, never swapped mid-Tick), so read it once and reuse the local rather
    -- than re-guarding `self.db and self.db.X` for every appearance setting.
    local db = self.db
    if not db then return end

    -- Width: native StatusBar interpolation. SetMinMaxValues + SetValue both
    -- accept secret values; ExponentialEaseOut animates the fill on the widget
    -- side so NO Lua arithmetic ever touches the secret amount. The `or` fallback
    -- is taint-safe: a secret number is truthy (never nil), so the fallback only
    -- triggers for a genuinely absent field (a malformed source) -- SetValue(0) /
    -- SetMinMaxValues(0, 1) is a far better failure mode than passing nil to a
    -- plain-Lua arithmetic widget call.
    if W._isDeaths then
        -- Deaths: no damage-proportional fill, but the bar is FULL (SetValue 1)
        -- so the class color set below paints the whole row behind the name +
        -- M:SS time. A 0-width fill would hide the color
        -- entirely -- the bar would be invisible. No interpolation arg: deaths
        -- bars are static, so the fill snaps full immediately.
        row.fill:SetMinMaxValues(0, 1)
        row.fill:SetValue(1)
    else
        row.fill:SetMinMaxValues(0, maxAmount or 1)
        -- A sample row fills by its exact amount; its label shows the rounded one.
        -- No real row has fillAmount, and the test is truthiness only.
        row.fill:SetValue(src.fillAmount or src.totalAmount or 0, Enum.StatusBarInterpolation.ExponentialEaseOut)
    end

    -- Fill color. BarColorMode: Class (per-source class color), Custom (db.BarColor),
    -- Theme (the theme accent color). Dirty-keyed so a steady config does NO per-tick
    -- SetStatusBarColor: for Custom/Theme the color is class-independent, so the key is a
    -- mode sentinel ("\1"/"\2", which can't collide with a class filename); for Class it's
    -- the (NEVER-secret) class filename. The Custom color, Theme accent, and BarColorAlpha
    -- all change only via the GUI, where ReapplyBarVisuals nils _cachedColorClass so the next
    -- tick repaints. Falls back to neutral gray for an unknown/absent class. classFilename
    -- is never secret -> taint-safe key + lookup. NOTE: the theme accent MUST be fetched via
    -- KE:GetAccentColor("theme") -- the no-arg call defaults to "custom" mode and returns
    -- white (Core/Colors.lua), which is the bug that made Theme mode paint white bars.
    local classFile = src.classFilename
    local colorMode = db.BarColorMode or "Class"
    -- Resolved class color: nil in Custom/Theme modes, or for a class-less/unknown source.
    -- Enemy mobs report classFilename == "" (NeverSecret, never nil), so test the actual
    -- RAID_CLASS_COLORS lookup -- a bare `not classFile` is wrong (an empty string is truthy).
    local classColor = (colorMode ~= "Custom" and colorMode ~= "Theme") and RAID_CLASS_COLORS[classFile] or nil
    -- Enemy Damage Taken view tints class-less bars red -- Class color mode only;
    -- Custom/Theme keep the user's chosen color. The "\3" sentinel folds this into the dirty
    -- key so a bar reused across a view switch (or once a source resolves a class) repaints.
    -- The pull row marks a line, not a person, so it stays red in every mode.
    local enemyTint = src.threatPull or (W._isEnemyTaken and not classColor and colorMode ~= "Custom" and colorMode ~= "Theme")
    local colorKey = (enemyTint and "\3") or (colorMode == "Custom" and "\1") or (colorMode == "Theme" and "\2")
        or classFile or "?"
    if bar._cachedColorClass ~= colorKey then
        bar._cachedColorClass = colorKey
        local r, g, b
        if enemyTint then
            -- Class-less source in the Enemy Damage Taken view, or the pull row: red (0xDD/0x31/0x31).
            r, g, b = 0xDD / 255, 0x31 / 255, 0x31 / 255
        elseif colorMode == "Custom" then
            local bc = db.BarColor
            r, g, b = (bc and bc[1]) or 0.6, (bc and bc[2]) or 0.6, (bc and bc[3]) or 0.6
        elseif colorMode == "Theme" then
            r, g, b = KE:GetAccentColor("theme")
        else
            r, g, b = (classColor and classColor.r) or 0.6, (classColor and classColor.g) or 0.6, (classColor and classColor.b) or 0.6
        end
        row.fill:SetStatusBarColor(r, g, b, db.BarColorAlpha or 1)
    end

    -- Name color, dirty-cached on (classFilename, ClassColorName) -- both non-secret.
    -- Keying on the flag as well as the class means toggling ClassColorName off
    -- still repaints on the next tick even when the class is unchanged, while the
    -- steady state does no per-tick SetTextColor. Kept as its own cache (separate
    -- from the fill-color _cachedColorClass) so the two can't mask each other.
    local nameColorOn = db.ClassColorName
    if bar._cachedNameColorClass ~= classFile or bar._cachedNameColorOn ~= nameColorOn then
        bar._cachedNameColorClass = classFile
        bar._cachedNameColorOn = nameColorOn
        local nc = nameColorOn and classFile and RAID_CLASS_COLORS[classFile]
        if nc then
            row.name:SetTextColor(nc.r, nc.g, nc.b)
        else
            -- Not class-tinted (toggle off, or an unknown/enemy class with no entry):
            -- use the configured bar text color (db.BarTextColor; white default). Changing
            -- BarTextColor in the GUI nils this cache via ReapplyBarVisuals so it repaints.
            local t = db.BarTextColor
            row.name:SetTextColor((t and t[1]) or 1, (t and t[2]) or 1, (t and t[3]) or 1)
        end
    end

    -- Spec icon, resolved in tiers with a class-icon FALLBACK:
    --   1. src.specIconID -- the API's own spec icon: plain on retail, always secret on
    --      Forever, so Forever skips this tier. The client leaves it nil (the doc claims
    --      non-nilable, but it lies) for any player whose spec it hasn't resolved --
    --      usually EVERYONE in a pug / cross-realm raid.
    --   2. DM.specIconByGUID[sourceGUID] -- a spec icon shared over addon comms by
    --      LibSpecialization (Core.lua's Spec icon resolution section). A player's
    --      sourceGUID is plain at runtime; the read is issecretvalue-guarded so a creature
    --      row (secret GUID in instances) simply skips to the class fallback.
    --   3. the high-res square "classicon-<class>" atlas (KE's standard class-icon source).
    -- A resolved spec (tier 1 or 2) renders the art cropped via ApplyIconZoom; the class
    -- atlas fills the frame edge-to-edge so the shared 1px iconFrame border reads crisp. A
    -- class-less source (enemy mob reports classFilename "") shows NO icon and the layout
    -- drops the gutter -- this generalizes the old _isEnemyTaken special-case (enemy mobs are
    -- exactly the classFilename-empty sources). classFilename is NeverSecret, so no guard
    -- there (matching the bar-color block above). Dirty-cached on a signature so a stable
    -- icon does NO per-tick texture call; bar._iconShown gates Show/Hide.
    local showIcon = db.ShowIcon
    local iconID = src.specIconID
    -- classFile (src.classFilename) is already resolved above in the bar-color block.
    local validSpec = DM.KnownSpec(iconID)
    -- Tier 2: when the API didn't resolve the spec, try the LibSpec GUID cache before the
    -- class fallback. Only unresolved bars pay this lookup; a tier-1 spec skips it. When the
    -- comms land mid-fight the signature below flips class-token -> spec fileID and repaints.
    if not validSpec then
        local g = src.sourceGUID
        if g and not issecretvalue(g) then
            local libIcon = self.specIconByGUID[g]
            if libIcon then
                iconID = libIcon
                validSpec = true
            end
        end
    end
    local classOK = classFile and classFile ~= ""
    local hasIcon = showIcon and (validSpec or classOK)
    if hasIcon then
        -- Signature: the spec fileID (a number) when valid, else the class token (a string).
        -- A number and a string never compare equal, so the two forms can't collide in the
        -- cache; the signature repaints when a spec resolves (API fills specIconID, or the
        -- LibSpec comms land and tier 2 upgrades class->spec) or a slot is reused by a
        -- different class. Keying spec on the fileID keeps two same-class different-spec sources
        -- correct. (validSpec guarantees iconID is a truthy number, so the and/or is safe; the
        -- class token avoids a per-tick string alloc on the fallback path.)
        local sig = validSpec and iconID or classFile
        if bar._cachedIconID ~= sig then
            bar._cachedIconID = sig
            if validSpec then
                row.icon:SetTexture(iconID)
                KE:ApplyIconZoom(row.icon)
            else
                -- Class fallback: the "classicon-<class>" atlas. SetAtlas re-sets the texcoords
                -- to the atlas region, cleanly overriding the spec path's ApplyIconZoom crop, and
                -- the atlas is a full square (no transparent corners) so it fills the frame and the
                -- iconFrame border stays crisp. classFile is a non-empty NeverSecret token here.
                row.icon:SetAtlas("classicon-" .. classFile:lower())
            end
        end
        if bar._iconShown ~= true then
            bar._iconShown = true
            row.iconFrame:Show()
        end
    elseif bar._iconShown ~= false then
        bar._iconShown = false
        bar._cachedIconID = nil
        row.iconFrame:Hide()
    end

    -- Re-anchored only when (hasIcon, ShowRank, no-value) changes. hasIcon, not
    -- ShowIcon, so an icon-less enemy row drops the gutter. The name stops 3 units
    -- before the value; the client re-flows it, so Lua never reads the (possibly
    -- secret) value width.
    local showRank = db.ShowRank
    -- Overall Deaths renders an always-empty value (the "" branch below), so the
    -- name ends at the edge pad instead of 3 units before an empty string.
    local noValue = W._isDeaths and W._isOverall
    local layoutKey = (hasIcon and 1 or 0) + (showRank and 2 or 0) + (noValue and 4 or 0)
    if bar._layoutKey ~= layoutKey then
        bar._layoutKey = layoutKey

        -- Rank: content-sized (SetWidth 0 = natural width) so the name hugs the
        -- number -- the old fixed alignment slot (sized for "40.") left a dead gap
        -- after 1-digit ranks. Names on 1- vs 2-digit rank rows start a few px
        -- apart; the tight read wins over column alignment. The name's LEFT
        -- anchor tracks the FontString's live rect, so a rank width change
        -- (9. -> 10.) reflows without a re-anchor.
        row.rank:ClearAllPoints()
        -- Anchor to the icon frame / ROW (not row.fill) so vertical centering
        -- survives BarThinLine mode (thin fill = bottom strip); identical to
        -- row.fill in normal mode (fill == row).
        if hasIcon then
            row.rank:SetPoint("LEFT", row.iconFrame, "RIGHT", 3, 0)
        else
            row.rank:SetPoint("LEFT", row, "LEFT", 3, 0)
        end
        row.rank:SetWidth(0)

        -- Name: after the rank gutter when rank is shown, else after the icon,
        -- else flush at the row's left edge.
        row.name:ClearAllPoints()
        if showRank then
            row.name:SetPoint("LEFT", row.rank, "RIGHT", 2, 0)
        elseif hasIcon then
            row.name:SetPoint("LEFT", row.iconFrame, "RIGHT", 3, 0)
        else
            -- Flush at the row's left edge (anchored to the ROW, not row.fill, so it stays
            -- centered in BarThinLine mode; equal to row.fill in normal mode).
            row.name:SetPoint("LEFT", row, "LEFT", 3, 0)
        end
        local gap = KE:PixelSnap(3)
        if noValue then
            row.name:SetPoint("RIGHT", row, "RIGHT", -gap, 0)
        else
            row.name:SetPoint("RIGHT", row.value, "LEFT", -gap, 0)
        end
    end

    -- Name (secret-aware). In combat src.name may be secret: SetText accepts it,
    -- but == / ~= on a secret string throws, so set it unconditionally and null
    -- the cache. Out of combat it's a plain string and dirty-checked. Visibility
    -- tracks ShowName every tick so the GUI toggle takes effect on the next paint.
    local nm = src.name
    local nmSecret = issecretvalue(nm)

    -- Nickname substitution (see the Nickname support section above), resolved
    -- BEFORE the secret/plain branches so a nicknamed row always renders the
    -- plain nickname string (dirty-checkable) -- even while the underlying name
    -- is secret. `nick` stays nil when no nickname applies, and the branches
    -- below then behave exactly as before.
    local nick
    if src.isLocalPlayer then
        -- Own row: isLocalPlayer is NeverSecret, so this works mid-combat
        -- without ever reading the (possibly secret) name.
        local sn = self._selfNick
        if sn == nil then sn = self:ResolveSelfNickname() end
        if sn then nick = sn end
    elseif not src.isSample and not src.threatPet then
        local guid = bar._sourceGUID
        -- Truthiness FIRST, never ==/~= -- the GUID itself can be SECRET
        -- (creature rows in instances), and an equality compare on a secret
        -- throws before issecretvalue ever sees it. A secret is always
        -- truthy, so issecretvalue stays first contact -- the same idiom as
        -- the spec-icon and realmNames guards in this function.
        local guidPlain = guid and not issecretvalue(guid)
        -- classFile "" is the documented enemy-mob marker (see the icon
        -- tiers above): creatures can't have nicknames, so skip the lookup
        -- work entirely and keep creature names out of the memos.
        if not nmSecret and nm and classFile ~= "" then
            -- Learn the realm-bearing form REGARDLESS of ShowRealm (the
            -- ShowRealm branch's own write below only feeds its display
            -- upgrade): cross-realm names intermittently drop their suffix,
            -- and without this memo a bare cross-realm name keys onto OUR
            -- realm -- at worst matching a same-named local player's
            -- nickname on those flicker ticks.
            if guidPlain and nm:find("-", 1, true) then
                realmNames[guid] = nm
            end
            local full = (guidPlain and realmNames[guid]) or nm
            local c = self:LookupNickname(full)
            if guidPlain then
                -- The LATEST plain resolution is authoritative: a miss
                -- clears a stale entry (e.g. a flicker tick's wrong-realm
                -- hit), so the secret-name fallback below can never carry
                -- a wrong nickname into combat. Players' GUIDs stay plain
                -- even in combat, so the memo survives where the name doesn't.
                nickByGUID[guid] = c
            end
            if c then nick = c end
        elseif guidPlain then
            -- Secret name this tick: use the last plain-tick resolution.
            nick = nickByGUID[guid]
        end
    end
    if nick then
        -- Plain nickname display. _rawName keeps the UNSTRIPPED real name when
        -- we have one (the Detail Targets lookup keys on it); a secret tick
        -- clears it exactly like the secret branch below.
        local raw = (not nmSecret) and nm or nil
        -- Identity memo (History.lua): learn on a CHANGED raw name only, so the
        -- steady state adds one plain compare per tick. Backs the Detail tip's
        -- secret-name fallback once this member leaves the group.
        if raw and raw ~= bar._rawName and self.NotePlainName then
            self:NotePlainName(bar._sourceGUID, raw)
        end
        bar._rawName = raw
        if nick ~= bar._cachedName then
            bar._cachedName = nick
            row.name:SetText(nick)
        end
    elseif nmSecret then
        -- Secret name (identity-restricted unit -- group members inside a raid or an active
        -- keystone; source.name is ConditionalSecret in DamageMeterDocumentation). Ambiguate
        -- is SecretArguments=AllowedWhenTainted (PlayerScriptDocumentation) -- it accepts the
        -- secret name WITHOUT throwing and returns the realm-stripped form (itself secret;
        -- SetText accepts that). Ambiguate(name, "short") is the strip used on both the
        -- secret and plain paths.
        -- (The old strip was UnitName(source.name): UnitName wants a UNIT token, not a name
        -- string, so it returned nil and the "-Realm" suffix leaked through in raids.)
        -- Honor ShowRealm: only strip when off; when on, keep the full secret "Name-Realm".
        -- Cache nulled (can't dirty-check a maybe-secret string), so it re-resolves each tick.
        local shown = nm
        if not (db.ShowRealm and DM.realmNamesAdmitted) then
            shown = Ambiguate(nm, "short") or nm
        end
        row.name:SetText(shown)
        bar._cachedName = nil
        bar._rawName = nil
    else
        -- Plain string. Stash the UNSTRIPPED name first: the Detail Targets sub-section
        -- keys its per-player lookup on the raw det.unitName (which carries the
        -- "-Realm" suffix for cross-realm members), so it must match against the raw
        -- name, never the realm-stripped display name.
        -- Identity memo (History.lua): changed-name gate as in the nickname
        -- branch above; both operands are plain here (non-secret branch).
        if nm and nm ~= bar._rawName and self.NotePlainName then
            self:NotePlainName(bar._sourceGUID, nm)
        end
        bar._rawName = nm
        if nm then
            if db.ShowRealm and DM.realmNamesAdmitted then
                -- Stabilize the realm suffix. The source name resolves to "Name-Realm"
                -- while the unit is fully known but intermittently drops to bare "Name"
                -- (e.g. across a phase transition), so rendering it verbatim flickers.
                -- sourceGUID is immutable per character and issecretvalue-guarded below
                -- (a secret guid is skipped): memoize the realm-bearing form keyed on it
                -- and never DOWNGRADE -- once a cross-realm member has
                -- shown its realm, keep it on the ticks the API drops it. A same-realm name
                -- has no hyphen so it's never stored and just passes through.
                local guid = bar._sourceGUID
                if guid and not issecretvalue(guid) then
                    if nm:find("-", 1, true) then
                        realmNames[guid] = nm
                    elseif realmNames[guid] then
                        nm = realmNames[guid]
                    end
                end
            else
                -- ShowRealm off (default): drop the "-Realm" suffix for DISPLAY only. A
                -- character name never contains a hyphen -- the only hyphen is the realm
                -- separator -- so matching up to the first hyphen is exact and UTF-8 safe
                -- (no multibyte sequence contains the 0x2D byte). The stripped string is
                -- what gets dirty-cached, so toggling ShowRealm repaints on the next tick.
                nm = nm:match("^[^-]+") or nm
            end
        end
        if nm ~= bar._cachedName then
            bar._cachedName = nm
            row.name:SetText(nm)
        end
    end
    -- Visibility, transition-gated (Show/Hide only on a real flip) so a stable
    -- ShowName does no per-tick widget call -- mirrors the bar._iconShown idiom.
    if db.ShowName then
        if bar._nameShown ~= true then bar._nameShown = true; row.name:Show() end
    elseif bar._nameShown ~= false then
        bar._nameShown = false
        row.name:Hide()
    end

    -- Value (secret-aware). FormatBarValue returns (string, isSecret); the string
    -- is secret in combat (built from secret amounts). Same set-unconditionally /
    -- null-cache contract as the name. NumberFormat (read once) gates the per-second
    -- half: only the Both / PerSec modes pass the perSec arg, so an Amount-only config
    -- never touches the secret amountPerSecond.
    -- Deaths show the death time (M:SS) instead of amount|perSec, and Overall
    -- deaths show nothing (cumulative time across segments isn't meaningful).
    -- DeathTimeText / FormatBarValue both return
    -- (string, isSecret): a secret string is set unconditionally with the cache
    -- nulled; a plain one is dirty-checked.
    local v, vIsSecret
    if W._isThreat then
        v, vIsSecret = src.threatText or "", false
    elseif W._isDeaths then
        if W._isOverall then
            v, vIsSecret = "", false
        else
            v, vIsSecret = self.DeathTimeText(src.deathTimeSeconds, src.deathRecapID,
                W._deathLiveView and self._deathStamps or nil)
        end
    else
        -- Number Format: "Both" -> amount | dps, "PerSec" -> dps only, else amount only.
        -- Only read the (secret-in-combat) amountPerSecond when the mode actually shows it,
        -- so an Amount-only config never touches it. FormatBarValue is secret-safe.
        -- Count types (W._isRateType false: Interrupts / Dispels) never pass a rate --
        -- the count alone renders, and the "PerSec" mode falls back to it inside
        -- FormatBarValue (the value is never blank).
        local mode = db.NumberFormat or "Both"
        local needPerSec = (mode == "Both" or mode == "PerSec") and W._isRateType
        v, vIsSecret = self.FormatBarValue(
            src.totalAmount,
            needPerSec and src.amountPerSecond or nil,
            mode
        )
    end
    if vIsSecret then
        row.value:SetText(v)
        bar._cachedVal = nil
    elseif v ~= bar._cachedVal then
        bar._cachedVal = v
        row.value:SetText(v)
    end

    -- Value text color (db.BarTextColor; the value column is never class-tinted). Set HERE
    -- per tick -- not only in ReapplyBarVisuals -- so a saved non-white color is correct on
    -- the FIRST paint (ReapplyBarVisuals isn't called at enable; CreateAllWindows -> Tick is).
    -- Dirty-cached on the table reference: the GUI replaces db.BarTextColor with a fresh
    -- table on edit, and ReapplyBarVisuals nils this cache after re-applying the font (which
    -- resets the FontString color), so both a color change and a font change repaint next tick.
    if W._isThreat then
        self:PaintThreatValue(bar, src, db)
    else
        if bar._threatDressed then self:ClearThreatDress(bar) end
        local tcol = db.BarTextColor
        if bar._cachedValColorTbl ~= tcol then
            bar._cachedValColorTbl = tcol
            row.value:SetTextColor((tcol and tcol[1]) or 1, (tcol and tcol[2]) or 1, (tcol and tcol[3]) or 1)
        end
    end

    -- Rank: "N." label, dirty-cached on the displayed rank (i, passed from the
    -- render loop). Visibility tracks ShowRank every tick.
    if db.ShowRank then
        -- Threat ranks count people, so the pull row takes 0 (blank) and shifts no one.
        local shownRank = i
        if W._isThreat then shownRank = src.threatRank or 0 end
        if bar._cachedSlot ~= shownRank then
            bar._cachedSlot = shownRank
            -- The displayed rank (a plain integer — never secret). A pinned
            -- player can rank beyond the 40-entry RANK_STRINGS cache, so fall back
            -- to building the label; tostring on a plain int is taint-safe.
            row.rank:SetText(shownRank > 0 and (self.RANK_STRINGS[shownRank] or (shownRank .. ".")) or "")
        end
        -- Visibility transition-gated (see ShowName above).
        if bar._rankShown ~= true then bar._rankShown = true; row.rank:Show() end
    elseif bar._rankShown ~= false then
        bar._rankShown = false
        row.rank:Hide()
    end

    -- Percent: secret in combat; left hidden (ShowPercent defaults
    -- false). Do NOT compute an out-of-combat percent
    -- here (would require arithmetic on amounts that are secret in combat).
end
