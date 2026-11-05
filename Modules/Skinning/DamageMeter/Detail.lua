-- ╔══════════════════════════════════════════════════════════╗
-- ║  DamageMeter/Detail.lua                                  ║
-- ║  Module: Damage Meter                                    ║
-- ║  Purpose: In-window detail panel -- per-source spell     ║
-- ║           breakdown + C_DeathRecap timeline.             ║
-- ║           Swaps in over the bar viewport on bar click.   ║
-- ║           spellID IS secret in combat, but C_Spell.*     ║
-- ║           accepts it and the sinks render the result,    ║
-- ║           so in-combat rows keep real names and icons.   ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@class DamageMeter: AceModule
local DM = KitnEssentials:GetModule("DamageMeter")

local CreateFrame = CreateFrame
local C_Spell = C_Spell
local C_DamageMeter = C_DamageMeter
local Enum = Enum
local issecretvalue = issecretvalue
local RAID_CLASS_COLORS = RAID_CLASS_COLORS
local math_min, math_max = math.min, math.max
local format = string.format
local tostring = tostring
local pairs, ipairs = pairs, ipairs
local table_sort = table.sort

-- Shown wherever a detail view is refused: another player's row in combat, a view
-- whose renderer cannot survive secret values, or an identity that could not be
-- legally substituted. One constant because three separate paths raise it and they
-- must not drift apart.
local REFUSAL_MSG = "Detailed information is\nsecret while in combat"

-- The recap exists but the client would not let us read it. Deliberately DISTINCT
-- from the no-recap message: they mean different things, and telling them apart in
-- game is the only way to answer whether the recap is reachable in combat at all.
local RECAP_UNREADABLE_MSG = "Death recap data is\nunreadable in combat"
local RECAP_ABSENT_MSG = "No death recap available"

-- A stored pull that kept totals only.
local DETAIL_NOT_KEPT_MSG = "Detail not kept\nfor this pull"

-- Same fixed pool ceiling as the main bars; the detail list never exceeds it.
local DETAIL_POOL_SIZE = DM.BAR_POOL_SIZE or 40

-- Spell-breakdown bar fill = neutral gray (standard meter convention). In a single-source
-- breakdown every row is the SAME player, so a class-colored fill carries no information;
-- a neutral fill defers to the text and keeps the spells(gray) / targets(red) two-tone
-- reading as "your damage vs the enemies you hit". The player's class color still tints the
-- TITLE (header name), matching standard meters -- only the bars go neutral. Tunable RGB.
local DETAIL_BAR_COLOR = { 0.40, 0.40, 0.44 }

-- Enemy Damage Taken breakdown: an enemy source's combatSpells carry the ATTACKING
-- player in spell.combatSpellDetails (unitName / unitClassFilename / specIconID) -- the
-- per-spell spellIDs don't resolve to player-spell names (and creatureName comes back
-- empty), so a generic per-spell render is blank. Aggregate by attacking player into a
-- descending { name, class, specIcon, total, dps } list so the drill-down reads "who
-- damaged this enemy" (mirrors BuildAllPlayerTargets' combatSpellDetails read).
-- Returns nil when no non-secret attacker is present. unitName is ConditionalSecret -> guard
-- before using it as a table key; sanitize the numeric reads (OOC plain here, but defend
-- against a stale secret read lingering one frame post-combat).
local function AggregateEnemyPlayers(src)
    if not src or not src.combatSpells or #src.combatSpells == 0 then return nil end
    local byName, list = {}, {}
    for _, spell in ipairs(src.combatSpells) do
        local det = spell.combatSpellDetails
        if det and det.unitName and not issecretvalue(det.unitName) then
            local amt = spell.totalAmount
            if issecretvalue(amt) or type(amt) ~= "number" then amt = 0 end
            -- Skip zero-damage attributions (parity with BuildAllPlayerTargets): a player who
            -- dealt 0 to this enemy isn't a "damaged it" row and would render a spurious empty bar.
            if amt > 0 then
                local pName = det.unitName
                local ps = spell.amountPerSecond
                if issecretvalue(ps) or type(ps) ~= "number" then ps = 0 end
                local p = byName[pName]
                if not p then
                    p = { name = pName, class = det.unitClassFilename, specIcon = det.specIconID, total = 0, dps = 0 }
                    byName[pName] = p
                    list[#list + 1] = p
                end
                p.total = p.total + amt
                p.dps = p.dps + ps
            end
        end
    end
    if #list == 0 then return nil end
    table_sort(list, function(a, b) return a.total > b.total end)
    return list
end

-- Display name for a breakdown player row: drop the "-Realm" suffix unless ShowRealm is on
-- (parity with the main bars). The names here are non-secret (AggregateEnemyPlayers guards
-- them), so the plain :match strip is safe -- a character name never contains a hyphen.
local function StripRealmName(db, name)
    if not name then return name end
    if db and db.ShowRealm and DM.realmNamesAdmitted then return name end
    return name:match("^[^-]+") or name
end

-- Generic melee glyph for the merged auto-attack row. The API's per-spell icon for an
-- auto-attack spellID is the player's EQUIPPED WEAPON, which reads as arbitrary art in the
-- breakdown; substitute a fixed sword icon instead (135349 = inv_sword_39). Auto-attack is
-- detected by NAME, resolved+cached once from spellID 6603 (the canonical Auto Attack) so the
-- match is locale-safe and catches every weapon-swing spellID variant the API hands back.
local MELEE_ICON = 135349
local _autoAttackName   -- nil until resolved (retried while the spell DB is cold), then cached
local function AutoAttackName()
    if not _autoAttackName then
        -- Cache only on SUCCESS -- a nil return (cold spell cache at session start) must retry
        -- on the next call, not latch off the override for the whole session.
        local ok, nm = pcall(C_Spell.GetSpellName, 6603)
        if ok and nm and not issecretvalue(nm) then _autoAttackName = nm end
    end
    return _autoAttackName
end

-- Collapse combatSpells that resolve to the SAME display name into one row (summing amount
-- + per-second), so the API's split melee entries -- many distinct spellIDs that all name to
-- "Auto Attack", plus dual-wield/enchant procs that share a name -- read as a single line.
-- The API returns one entry per spellID (no name-level merge); collapsing by name matches how mature
-- meters collapse melee. OOC-only callers (spellID + amounts are plain), but every read is
-- issecretvalue-guarded: an entry whose name can't be resolved (nil/secret) keys on its own
-- spellID so it never merges and never feeds a secret into a table key. combatSpells arrive
-- pre-sorted descending, so the first variant of each name supplies the merged row's spellID
-- (icon/label) and creatureName fallback; the merged list is re-sorted by the summed total.
local function MergeSpellsByName(spells)
    if not spells then return nil end
    local byKey, list = {}, {}
    for _, spell in ipairs(spells) do
        local spID = spell.spellID
        local nm
        if spID then
            local ok, sn = pcall(C_Spell.GetSpellName, spID)
            if ok and sn and not issecretvalue(sn) then nm = sn end
        end
        -- Key fallback stringifies the spellID -- guard it (OOC-plain by invariant, but defend
        -- the same way the amount reads do) so a secret ID can never taint via tostring; an
        -- unresolvable entry then keys on creatureName and simply stays on its own row.
        local idSafe = (not issecretvalue(spID) and type(spID) == "number") and spID or nil
        -- creatureName is the last-resort key; guard it like the other reads (latent -- under the
        -- OOC-only callers idSafe is always set so this fallback never runs, but stay consistent).
        local cnSafe = (spell.creatureName and not issecretvalue(spell.creatureName)) and spell.creatureName or nil
        local key = nm or (idSafe and ("#" .. tostring(idSafe))) or cnSafe or "?"
        local amt = spell.totalAmount
        if issecretvalue(amt) or type(amt) ~= "number" then amt = 0 end
        local ps = spell.amountPerSecond
        if issecretvalue(ps) or type(ps) ~= "number" then ps = 0 end
        local e = byKey[key]
        if not e then
            e = { spellID = spID, totalAmount = 0, amountPerSecond = 0, creatureName = spell.creatureName }
            -- Auto Attack: render the fixed melee glyph instead of the equipped-weapon icon
            -- the spellID would resolve to. Match by name (locale-safe via AutoAttackName).
            local aaName = AutoAttackName()
            if aaName and nm == aaName then e.iconOverride = MELEE_ICON end
            byKey[key] = e
            list[#list + 1] = e
        end
        e.totalAmount = e.totalAmount + amt
        e.amountPerSecond = e.amountPerSecond + ps
    end
    table_sort(list, function(a, b) return a.totalAmount > b.totalAmount end)
    return list
end

-- Pick the spell list AND its fill maximum together, for both breakdown
-- renderers. Returning them as one pair is the point: the two choices belong to
-- the same decision, and letting a caller take one branch's list with the
-- other's maximum would draw every bar at the wrong width.
--
-- IN COMBAT the merge is bypassed entirely. It cannot be made secret-safe --
-- it sanitizes each amount to 0 before summing, and it sorts by the summed
-- value, so the raw amounts never reach the render loop and the whole list
-- collapses onto one key once the names and IDs are unreadable. There is no
-- partial merge either: no combatSpell field is NeverSecret, so there is no
-- plain key to group on, and summing would be illegal whatever the key.
--
-- The cost is that same-named DIFFERENT spell IDs stop combining, which shows
-- up as melee on more than one row. It is bounded: the API already aggregates
-- per spell ID, so nothing is scattered that the game itself had joined.
--
-- The in-combat maximum comes from src.maxAmount, the API's own per-spell
-- figure, which is what Blizzard's own damage meter uses for exactly this
-- unmerged case. It needs no arithmetic and no sort, so it stays correct even
-- if the list arrives unordered -- and we may not sort it, because comparing
-- secret amounts is forbidden.
--
-- OUT OF COMBAT nothing changes: the merged list, and the top merged row's
-- total as the maximum (a merged melee line can exceed the API's per-spell
-- figure, which is why this branch cannot use src.maxAmount).
local function SelectSpellList(src)
    if not src then return nil, 0 end
    -- DM.DetailCombatActive, not InCombatLockdown: the latter drops to false the
    -- moment the player dies mid-pull, and the merge would then run on amounts that
    -- are still secret -- sanitizing every one of them to zero.
    if DM.DetailCombatActive and DM.DetailCombatActive() then
        return src.combatSpells, src.maxAmount
    end
    local merged = MergeSpellsByName(src.combatSpells)
    if not merged then return nil, 0 end
    return merged, (merged[1] and merged[1].totalAmount) or 0
end

-- Line 2 of a detail row (the numbers) is three sizes below the bar font, never
-- below 8. Window.lua's font re-apply uses the same rule through DM.
local function DetailSubFontSize(fontSize)
    return math_max(8, (fontSize or 12) - 3)
end
DM.DetailSubFontSize = DetailSubFontSize

local math_ceil = math.ceil

-- Rounds up to a whole pixel. The millionth absorbs float noise on an exact
-- multiple, which would otherwise add a pixel.
local function SnapUp(v, px)
    return math_ceil(v / px - 1e-6) * px
end

-- Two-line row geometry from the window's snapped bar height and spacing. The
-- row is never shorter than 1.25 x the two font sizes, and the snapped line
-- centers are pushed down by whole pixels where needed so line 1 starts inside
-- the row, the two lines do not overlap, and line 2 ends inside the row on any
-- pixel grid. One reused table: called once per render, never kept by a caller.
local _detailMetrics = {}
local function DetailRowMetrics(barH, spacing, fontSize)
    local m = _detailMetrics
    local F = fontSize or 12
    local sub = DetailSubFontSize(fontSize)
    local px = KE:GetPixelSize()
    local rowH = math_max(barH + KE:PixelSnap(sub * 0.8), KE:PixelSnap((F + sub) * 1.25))
    local line1Y = math_max(KE:PixelSnap(rowH * 0.32), SnapUp(F / 2, px))
    local line2Y = math_max(KE:PixelSnap(rowH * 0.74), line1Y + SnapUp((F + sub) / 2, px))
    m.barH = barH
    m.sub = sub
    m.rowH = math_max(rowH, line2Y + SnapUp(sub / 2, px))
    m.stride = m.rowH + spacing
    m.gap = KE:PixelSnap(3)
    m.line1Y = line1Y
    m.line2Y = line2Y
    return m
end

-- Line 2 is dimmed with region alpha, not text-color alpha, so a font re-apply
-- (which resets the tint) keeps it.
local DETAIL_SUB_ALPHA = 0.7

-- Places line 1 (row.label) and line 2 (row.value) in a two-line row. Both are
-- anchored at both ends, so their widths come from the row, never from the text,
-- which may be secret. Keyed on the four offsets themselves, so any input that
-- moves one (bar height, font size, pixel size, icon) re-anchors.
local function AnchorDetailLines(bar, iconShown, m)
    local x = iconShown and (m.barH + m.gap) or m.gap
    if bar._dlX == x and bar._dlGap == m.gap and bar._dlY1 == m.line1Y and bar._dlY2 == m.line2Y then return end
    bar._dlX = x
    bar._dlGap = m.gap
    bar._dlY1 = m.line1Y
    bar._dlY2 = m.line2Y
    local row = bar.row
    row.label:ClearAllPoints()
    row.label:SetPoint("LEFT", row, "TOPLEFT", x, -m.line1Y)
    row.label:SetPoint("RIGHT", row, "TOPRIGHT", -m.gap, -m.line1Y)
    row.value:ClearAllPoints()
    row.value:SetPoint("LEFT", row, "TOPLEFT", x, -m.line2Y)
    row.value:SetPoint("RIGHT", row, "TOPRIGHT", -m.gap, -m.line2Y)
end

-- The gray "(Name)" after a recap event: the enemy on damage rows, and the healer
-- on heal rows only on the panel's two-line rows (the hover tip keeps its one-line
-- rows without it). A secret or empty name is never shown.
local function RecapSourceSuffix(srcName, isHeal, twoLine)
    if srcName and not issecretvalue(srcName) and srcName ~= "" and (twoLine or not isHeal) then
        return "  |cff999999(" .. srcName .. ")|r"
    end
    return ""
end

-- One detail row: [icon] name on line 1, the numbers on line 2. Scripts wired ONCE (pool reuse).
-- Clicking any row closes the panel (the back gesture).
local function MakeDetailRow(parent)
    local db = DM.db
    local bar = {}
    local row = CreateFrame("Button", nil, parent)
    row:EnableMouse(true)
    row:RegisterForClicks("AnyUp")
    bar.row = row

    row.fill = CreateFrame("StatusBar", nil, row)
    row.fill:SetAllPoints(row)
    row.fill:SetMinMaxValues(0, 1)
    row.fill:SetValue(0)
    row.fill:SetStatusBarTexture(KE:GetStatusbarPath(db and db.StatusBarTexture or "KitnUI"))

    -- Parent the icon frame to the row (not row.fill) so it tracks the row's
    -- frame bounds, matching Window.lua:MakeBar. Anchored to row:LEFT keeps it
    -- left-flush regardless of the fill's proportional width (a low-share fill
    -- can be only a few pixels wide and would clip a fill-parented icon).
    row.iconFrame = CreateFrame("Frame", nil, row)
    row.iconFrame:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.icon = row.iconFrame:CreateTexture(nil, "OVERLAY")
    row.icon:SetAllPoints(row.iconFrame)
    KE:ApplyIconZoom(row.icon)
    KE:AddIconBorders(row.iconFrame)
    row.iconFrame:Hide()

    local face = db and db.FontFace
    local size = db and db.FontSize
    local outline = db and db.FontOutline
    row.label = row.fill:CreateFontString(nil, "OVERLAY")
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    KE:ApplyFontToText(row.label, face, size, outline)
    -- Line 2; AnchorDetailLines places it.
    row.value = row.fill:CreateFontString(nil, "OVERLAY")
    row.value:SetJustifyH("LEFT")
    row.value:SetWordWrap(false)
    row.value:SetAlpha(DETAIL_SUB_ALPHA)
    KE:ApplyFontToText(row.value, face, DetailSubFontSize(size), outline)

    row:SetScript("OnClick", function() DM:CloseDetail(bar.win) end)
    row:Hide()
    return bar
end

-- Builds detail rows up to n, capped at the pool size; rows are never destroyed.
local function EnsureDetailRows(W, n)
    local rows = W.detail.rows
    if n > DETAIL_POOL_SIZE then n = DETAIL_POOL_SIZE end
    for i = #rows + 1, n do
        local bar = MakeDetailRow(W.detail.content)
        bar.win = W
        rows[i] = bar
    end
end

-- Lazily builds W.detail (ScrollFrame viewport + content child; rows are built
-- on demand) once, parented to W.frame and anchored over the same area as
-- W.body. Idempotent. Background click on the content closes the panel.
function DM:EnsureDetail(W)
    if W.detail then return W.detail end
    local d = CreateFrame("Frame", nil, W.frame)
    -- Cover the body area (header band stays visible; LayoutWindow owns _headerH).
    d:SetPoint("TOPLEFT", W.frame, "TOPLEFT", 0, -(W._headerH or 18))
    d:SetPoint("BOTTOMRIGHT", W.frame, "BOTTOMRIGHT", 0, 0)
    d:EnableMouse(true)
    d:SetScript("OnMouseDown", function() DM:CloseDetail(W) end)
    d:Hide()

    d.view = CreateFrame("ScrollFrame", nil, d)
    d.view:SetAllPoints(d)
    d.content = CreateFrame("Frame", nil, d.view)
    d.content:SetSize(1, 1)
    d.view:SetScrollChild(d.content)
    d.view:SetScript("OnSizeChanged", function(_, w) if w and w > 0 then d.content:SetWidth(w) end end)

    -- Mouse-wheel scroll for long breakdowns / recaps. Step two rows per
    -- notch, clamped to [0, contentH - viewportH] so the wheel can't overscroll past
    -- the last row or above the top. All plain numbers (heights/stride are never
    -- secret); no-op when the list fits (maxScroll <= 0).
    d.view:EnableMouseWheel(true)
    d.view:SetScript("OnMouseWheel", function(self, delta)
        local stride = d._stride or W._snapStride or 18
        local viewH = self:GetHeight() or 0
        local contentH = d.content:GetHeight() or 0
        local maxScroll = contentH - viewH
        if maxScroll <= 0 then
            self:SetVerticalScroll(0)
            return
        end
        local cur = self:GetVerticalScroll() or 0
        local newScroll = cur - delta * (2 * stride)
        if newScroll < 0 then newScroll = 0
        elseif newScroll > maxScroll then newScroll = maxScroll end
        self:SetVerticalScroll(newScroll)
    end)

    d.rows = {}
    W.detail = d
    return d
end

-- Left-click opens. Out of combat that is unconditional; in combat only the local
-- player's own row, and only on a view whose renderer survives secret values --
-- DM:DetailEligible owns that rule. Right-click on a bar is normally handled by
-- the window dispatcher (Selector.lua OnWindowRightClick) and doesn't reach here; the
-- RightButton guard below remains as a safe fallback. bar carries the source identity
-- stashed by Window.lua RenderBar.
function DM:OpenDetail(bar, button)
    local W = bar and bar.win
    if not W then return end
    -- A sample row from the settings preview has nothing to open.
    if bar._sample then return end
    -- The detail panel takes over the viewport; unconditionally clear the hover tip
    -- (and stop its poll) regardless of how we got here. ShowHoverTip early-returns
    -- on W._detailOpen, so without this the poll could spin idle if _detailOpen is
    -- set while a tip is still active via a non-OnLeave route.
    self:HideHoverTip()
    if button == "RightButton" then self:CloseDetail(W); return end

    -- Resolve the EFFECTIVE meter type here, before anything below reads it. A view
    -- override changes the view without touching cfg.MeterType and survives until a
    -- segment boundary, so the config value is not the view the user is looking at.
    local openCfg = self:ResolveWindowConfig(W.idx)
    local openType = openCfg and self:EffectiveMeterType(W.idx, openCfg)
    if openType == DM.THREAT_TYPE then return end
    -- Re-stash W._isDeaths from that value. RenderWindow normally sets it, but only
    -- on a repaint, and nothing repaints between a segment bump and the next tick --
    -- BumpSegment schedules nothing, OnEncounterStart calls it and schedules nothing,
    -- and the ticker period is user-configurable. Without this, for one tick after a
    -- boss pull the gate below could admit a click on the fresh type while the
    -- dispatch at the end of this function routed on the stale one, straight into the
    -- death recap mid-fight. The gate's input and the dispatch's input must be the
    -- same value.
    if openType ~= nil then
        W._isDeaths = (openType == Enum.DamageMeterType.Deaths)
    end

    local ownRow = DM.PlainOwnRow(bar._isLocalPlayer)
    -- Ally row: join the row's class and, when plain, its spec against the LIVE
    -- roster. Gated on both conditions so nothing that works today pays for it --
    -- the own row keeps its own substitution, and out of combat the gate below
    -- short-circuits to true before any of this matters. The memo is dropped
    -- first: a click must answer from the roster as it is now, not as the last
    -- tick found it.
    -- Deaths is admitted on its own and never consults the resolved guid, so
    -- resolving for it would buy a roster walk per tick and spend it on nothing.
    local resolvedGUID
    if not ownRow and openType ~= Enum.DamageMeterType.Deaths and DM.DetailCombatActive() then
        self:InvalidateRosterIndex()
        resolvedGUID = self:ResolveAllyGUID(W, bar._classFilename, bar._specIconID,
            W._classRowCounts and W._classRowCounts[bar._classFilename],
            W._classSpecRowCounts and W._classSpecRowCounts[bar._classFilename],
            openCfg ~= nil and self:IsLiveOverall(W, openCfg))
    end
    if not self:DetailEligible(bar._isLocalPlayer, openType, resolvedGUID) then
        self:ShowDetailMessage(W, REFUSAL_MSG)
        return
    end

    -- Deaths row with no usable recap: no-op rather than opening an empty
    -- "No death recap available" panel (a feign / no-recap death simply isn't
    -- clickable). Reachable IN combat as well -- DetailEligible admits the Deaths
    -- view now -- so nothing below may assume a plain recapID or plain contents.
    -- W._isDeaths was re-stashed above; bar._deathRecapID comes from RenderBar.
    -- Fetch ONCE per click. The renderer below takes the result rather than
    -- refetching: the fetch now tests indexability and reverses the whole event
    -- array, and doing that twice for one click is real work on a combat path.
    local preEvents, preSink, prePlain
    if W._isDeaths then
        preEvents, preSink, prePlain = self:GetDeathRecap(bar._deathRecapID)
        -- UNREADABLE still OPENS -- the panel is what carries the message -- but it
        -- goes STRAIGHT to the message rather than through the renderer, so a prefetch
        -- handed to the renderer can only ever be the success shape and no caller has
        -- to discriminate shapes on a possibly-secret maximum. Only a genuinely absent
        -- recap declines, which is today's behavior: a feign or a no-recap death
        -- simply is not clickable. Compare the second return only INSIDE this branch;
        -- on the success shape it holds the fill maximum, which can be secret, and
        -- comparing a secret throws.
        if not preEvents then
            if preSink == DM.RECAP_UNREADABLE then
                self:ShowDetailMessage(W, RECAP_UNREADABLE_MSG)
            end
            return
        end
    end

    self:EnsureDetail(W)
    W._detailSourceGUID = bar._sourceGUID
    W._detailSourceCID  = bar._sourceCreatureID
    W._detailRecapID    = bar._deathRecapID
    W._detailClass      = bar._classFilename
    -- Eligibility snapshot. The combat-start hook and the tick refresh both need to
    -- re-judge this panel and neither one receives the bar, so the answer is stored
    -- here: a PLAIN boolean (never the raw field -- nothing downstream should hold
    -- something it cannot compare) and the EFFECTIVE meter type, so a later tick can
    -- tell that the view has changed underneath the panel.
    W._detailOwnRow = ownRow
    -- The join's inputs and its answer, both stored for the tick re-judge, which
    -- does not receive the bar. The answer is re-derived there rather than
    -- trusted: the stored pair is compared against a fresh result, and is never
    -- used on its own to admit anything.
    W._detailResolvedGUID = resolvedGUID
    W._detailSpecIconID = bar._specIconID
    W._detailMeterType = openType
    -- Data panel, as opposed to the refusal message ShowDetailMessage puts up. The
    -- refresh path must not treat one as the other.
    W._detailKind = "data"
    W._detailOpen = true
    if self.SyncHeaderIconsToOverlayState then self:SyncHeaderIconsToOverlayState(W) end

    if W.body then W.body:Hide() end
    W.detail:Show()

    if W._isDeaths then
        self:RenderDeathRecap(W, preEvents, preSink, prePlain)
    else
        self:RenderBreakdown(W)
    end
end

-- One per-window tick step: paint the window, THEN re-judge and repaint any open
-- detail panel. Both of DM:Tick's render call sites go through this -- the immediate
-- loop and the deferred one for windows that blew the frame budget -- so a deferred
-- window's panel keeps updating too.
--
-- It runs AFTER RenderWindow on purpose. The detail fetch reads the window's session
-- through EffectiveSessionID, and ResolveRenderSession only settles the "Current
-- emptied, fall back to the newest stored" case during the window render; refreshing
-- first would read the previous tick's answer. And it must live out here rather than
-- at the tail of RenderWindow, which returns early when there is no session at all --
-- precisely the state a settling session passes through.
function DM:RenderWindowAndDetail(W)
    self:RenderWindow(W)
    if not W or not W._detailOpen then return end

    -- KIND FIRST. A refusal message must survive ticks; ShowDetailMessage deliberately
    -- clears the snapshots, so testing drift or eligibility before this would read
    -- those cleared values, conclude the panel had drifted, and close the refusal on
    -- the very next tick.
    if W._detailKind ~= "data" then return end

    -- The EFFECTIVE view, which is not cfg.MeterType while an override is active.
    local cfg = self:ResolveWindowConfig(W.idx)
    local nowType = cfg and self:EffectiveMeterType(W.idx, cfg)
    if nowType == nil then return end

    -- DRIFT: the view changed underneath the panel. Close rather than re-render -- the
    -- panel is keyed to a view that is no longer showing, which is a different thing
    -- from "you may not see this in combat", and closing returns the user to the bars
    -- for the view they now have. A segment bump (any boss pull) can invalidate a view
    -- override without repainting, which is how this happens without the user touching
    -- anything.
    if nowType ~= W._detailMeterType then
        self:CloseDetail(W)
        return
    end

    -- Eligibility against the CURRENT view and the snapshotted plain own-row answer.
    -- The snapshot detects drift; it never authorizes. Out of combat the predicate
    -- short-circuits to true, so nothing here restricts what already worked.
    -- Re-resolve and COMPARE. A fresh answer that DIFFERS closes the panel
    -- rather than replacing its subject. Overwriting instead would repoint an
    -- open panel at a replacement player (a leaver swapped for a same-class
    -- joiner between ticks) and render their damage under the clicked row, with
    -- no name on the panel to show it had changed. Both values are plain strings
    -- read from group unit tokens, so the comparison is legal.
    if W._detailResolvedGUID then
        local fresh = self:ResolveAllyGUID(W, W._detailClass, W._detailSpecIconID,
            W._classRowCounts and W._classRowCounts[W._detailClass],
            W._classSpecRowCounts and W._classSpecRowCounts[W._detailClass])
        if fresh ~= W._detailResolvedGUID then W._detailResolvedGUID = nil end
    end
    if not self:DetailEligible(W._detailOwnRow, nowType, W._detailResolvedGUID) then
        self:CloseDetail(W)
        return
    end

    -- Re-enter through the SAME dispatch OpenDetail uses. Calling RenderBreakdown
    -- directly would redraw an out-of-combat death recap as a spell breakdown, fetching
    -- per-spell data that does not exist for it.
    if W._isDeaths then
        -- A recap is immutable once the death has happened, so repainting the one
        -- already on screen costs a fetch and a full array reversal for no change.
        -- COMBAT only, and never the first paint: out of combat the settle repaints
        -- still run, because nothing documents a recap as final and freezing a partial
        -- one would be a regression against today's behavior.
        if DM.DetailCombatActive and DM.DetailCombatActive()
            and W._detailPaintedRecapID ~= nil and W._detailPaintedRecapID == W._detailRecapID then
            return
        end
        self:RenderDeathRecap(W)
    else
        self:RenderBreakdown(W)
    end
end

function DM:CloseDetail(W)
    -- Idempotent: act only when the panel is actually OPEN, not merely built. This is
    -- load-bearing -- SelectSegment calls CloseDetail on every segment pick, and once
    -- detail has been opened once W.detail exists forever. An existence-only guard would
    -- run the W.body:Show() below on a pick made while the view-selector grid is open,
    -- re-revealing the bars THROUGH the transparent grid (the grid coexists with the
    -- segment menu). Gating on _detailOpen keeps the body owned by whatever overlay is up.
    if not W or not W.detail or not W._detailOpen then return end
    W._detailOpen = false
    -- Clear the eligibility snapshot with the panel. A closed panel authorizes
    -- nothing, and leaving these set would let the next thing that opens here --
    -- including a refusal message -- inherit the last panel's permission.
    W._detailOwnRow = nil
    W._detailResolvedGUID = nil
    W._detailSpecIconID = nil
    W._detailMeterType = nil
    W._detailKind = nil
    W._detailPaintedRecapID = nil
    W.detail:Hide()
    if W.body then W.body:Show() end
    if self.SyncHeaderIconsToOverlayState then self:SyncHeaderIconsToOverlayState(W) end
end

-- Shows a centered message line (in-combat / no-recap states).
function DM:ShowDetailMessage(W, msg)
    -- Clear the hover tip before the detail message takes over (see OpenDetail):
    -- this sets W._detailOpen = true with no preceding OnLeave, so HideHoverTip
    -- here is what stops a still-active tip's poll.
    self:HideHoverTip()
    self:EnsureDetail(W)
    -- A message is not a data panel and must not inherit one's authorization. This
    -- sets _detailOpen without going through OpenDetail, so without clearing here the
    -- sequence "open a permitted panel, close it, click a refused row" would leave the
    -- old snapshot in place and let the next refresh overwrite the refusal with the
    -- previous breakdown.
    W._detailOwnRow = nil
    W._detailResolvedGUID = nil
    W._detailSpecIconID = nil
    W._detailMeterType = nil
    W._detailPaintedRecapID = nil
    W._detailKind = "message"
    W._detailOpen = true
    if self.SyncHeaderIconsToOverlayState then self:SyncHeaderIconsToOverlayState(W) end
    if W.body then W.body:Hide() end
    W.detail:Show()
    for i = 1, #W.detail.rows do W.detail.rows[i].row:Hide() end
    if not W.detail.msg then
        W.detail.msg = W.detail.content:CreateFontString(nil, "OVERLAY")
        W.detail.msg:SetPoint("TOP", W.detail.content, "TOP", 0, -8)
        W.detail.msg:SetJustifyH("CENTER")
        KE:ApplyFontToText(W.detail.msg, self.db and self.db.FontFace, self.db and self.db.FontSize, self.db and self.db.FontOutline)
        W.detail.msg:SetTextColor(0.7, 0.7, 0.7)
    end
    W.detail.msg:SetText(msg)
    W.detail.msg:Show()
end

-- Per-source spell breakdown. Reachable IN COMBAT for the player's own row, so
-- nothing here may assume a plain spellID: the C_Spell lookups are pcall'd, the
-- amounts reach the formatter raw, and every percent is gated on canPercent.
-- combatSpells is OBSERVED to arrive descending -- it is not documented, and we
-- may not sort it, because comparing secret amounts is forbidden -- so the index
-- is the rank on trust. maxAmount drives the proportional fill.
function DM:RenderBreakdown(W)
    if W.detail and W.detail.msg then W.detail.msg:Hide() end
    local cfg = self:ResolveWindowConfig(W.idx)
    if not cfg then return end

    -- Pull this source out of the window's active session. GetSource pcall-wraps the API.
    -- EffectiveSessionID: the user's pin, else the Current-empty fallback the bars are
    -- showing (post-encounter finalize), else nil = live session.
    local sessionID = self:EffectiveSessionID(W)
    -- Honor a live in-world view override (Selector.lua) so the breakdown matches the
    -- bars; EffectiveMeterType falls back to cfg.MeterType when no override is active.
    local meterType = self:EffectiveMeterType(W.idx, cfg)
    if self.HistoryDetailDropped and self:HistoryDetailDropped(sessionID) then
        self:ShowDetailMessage(W, DETAIL_NOT_KEPT_MSG)
        -- An earlier long breakdown can leave the panel scrolled past the line.
        W.detail.view:SetVerticalScroll(0)
        return
    end
    -- The own-row answer comes from the snapshot OpenDetail took, not from a fresh
    -- read: the bar is not available here. A "refused" second return means the
    -- identity was secret and could not legally be substituted -- distinct from an
    -- ordinary empty result, which is why it is a second return rather than a marker
    -- in the first.
    local src, refused = self:GetSource(cfg.SessionType, meterType, W._detailSourceGUID, W._detailSourceCID, sessionID, W._detailOwnRow, W._detailResolvedGUID)
    if refused then
        self:ShowDetailMessage(W, REFUSAL_MSG)
        return
    end

    -- Enemy Damage Taken: the enemy's combatSpells don't resolve to player-spell names;
    -- render a per-player "who damaged this enemy" breakdown instead. See
    -- AggregateEnemyPlayers / DM:RenderEnemyBreakdown. Returns early -- the per-spell path
    -- below serves every other meter type.
    if meterType == Enum.DamageMeterType.EnemyDamageTaken then
        self:RenderEnemyBreakdown(W, src)
        return
    end

    -- List + fill max as one decision. Out of combat this merges same-named
    -- spells (the API splits melee into many "Auto Attack" spellIDs) and takes
    -- the top merged total; in combat it hands back the API list unmerged with
    -- the API's own per-spell max. Either list keeps the combatSpell shape, so
    -- the row loop below is unchanged. See SelectSpellList.
    local spells, maxAmount = SelectSpellList(src)
    local d = W.detail
    -- Length as well as nil: the API declares combatSpells non-nilable, so a
    -- source that exists with nothing recorded against it yet arrives as an EMPTY
    -- table, which `not spells` alone would wave through. # on the list is plain
    -- in combat.
    if not spells or #spells == 0 then
        -- A resolved ally row with no spell list is the one case the roster join
        -- cannot discriminate on its own: a player who left mid-pull, whose row is
        -- still on screen, matched against a same-class same-spec player who is
        -- still here but has no row this pull. An empty fetch is that signature,
        -- so refuse rather than render a blank panel under the leaver's name. If
        -- the survivor DOES have a row, two rows share the key and the join
        -- already refused as surplus, so both directions are covered.
        if W._detailResolvedGUID then
            self:ShowDetailMessage(W, REFUSAL_MSG)
            return
        end
        for i = 1, #d.rows do d.rows[i].row:Hide() end
        return
    end

    local barH = W._snapHeight or 16
    local m = DetailRowMetrics(barH, W._snapSpacing or 2, self.db and self.db.FontSize)
    local stride = m.stride
    d._stride = stride

    -- maxAmount came from SelectSpellList alongside the list itself. Percent basis
    -- is the source's whole total (unchanged by either branch); gate it on
    -- issecretvalue + type -- in combat it is secret, so no percent is shown.
    local canPercent = src.totalAmount and canaccessvalue(src.totalAmount) and type(src.totalAmount) == "number"
    local total = src.totalAmount
    if not canaccessvalue(total) or type(total) ~= "number" then total = 0 end

    -- DetailMaxRows (DB) caps the breakdown length; default 40 == pool size, so it is
    -- a no-op until a user lowers it. The recap timeline is deliberately NOT capped --
    -- a death recap should show every event leading to the death.
    local maxRows = (self.db and self.db.DetailMaxRows) or DETAIL_POOL_SIZE
    local count = math_min(#spells, DETAIL_POOL_SIZE, maxRows)
    EnsureDetailRows(W, count)
    for i = 1, #d.rows do
        local bar = d.rows[i]
        local row = bar.row
        if i <= count then
            local spell = spells[i]
            row:ClearAllPoints()
            local yOff = -(i - 1) * stride
            row:SetPoint("TOPLEFT", d.content, "TOPLEFT", 0, yOff)
            row:SetPoint("TOPRIGHT", d.content, "TOPRIGHT", 0, yOff)
            row:SetHeight(m.rowH)

            -- Icon: a merged-row override (auto-attack -> fixed melee glyph, not the equipped
            -- weapon) wins; else from spellID (safe OUT of combat -- spellID is secret IN
            -- combat). pcall the lookup (parity with RenderDeathRecap) so a throw on an
            -- unknown spellID can't abort the row loop. Hidden icon frame if nothing resolves.
            local iconShown = false
            local spID = spell.spellID
            local tex = spell.iconOverride
            if not tex and spID and C_Spell and C_Spell.GetSpellTexture then
                local okT, t = pcall(C_Spell.GetSpellTexture, spID)
                if okT then tex = t end
            end
            if tex then
                row.icon:SetTexture(tex)
                KE:ApplyIconZoom(row.icon)
                row.iconFrame:SetSize(barH, barH)
                row.iconFrame:Show()
                iconShown = true
            end
            if not iconShown then row.iconFrame:Hide() end

            AnchorDetailLines(bar, iconShown, m)

            -- Sanitize the per-spell amount before any Lua math/format. SetValue
            -- accepts secrets (raw amount feeds the fill), but the percent path and
            -- FormatBarValue's plain-string branch must run on a non-secret number.
            -- Sanitize each per-spell amount via issecretvalue into a plain local.
            local amt = spell.totalAmount
            local amtPlain = amt
            if issecretvalue(amt) or type(amt) ~= "number" then amtPlain = 0 end

            -- Fill: neutral gray (DETAIL_BAR_COLOR), width by amount. See the constant note.
            row.fill:SetMinMaxValues(0, maxAmount or 1)
            row.fill:SetValue(amt or 0)
            row.fill:SetStatusBarColor(DETAIL_BAR_COLOR[1], DETAIL_BAR_COLOR[2], DETAIL_BAR_COLOR[3])

            -- Name: GetSpellName, pcall'd because a secret spellID can make the
            -- lookup fail. A secret NAME is kept and displayed -- SetText accepts
            -- secrets, and discarding one would print "Unknown" beside a real
            -- number, which reads as a bug rather than as a restriction.
            local nm
            if spID then
                local ok, sn = pcall(C_Spell.GetSpellName, spID)
                if ok and sn then nm = sn end
            end
            row.label:SetText(nm or spell.creatureName or "Unknown")

            -- Value: abbreviated amount + percent (when computable). FormatBarValue
            -- uses AbbreviateNumbers (AllowedWhenTainted) for parity with the main
            -- bars, so it takes the RAW amount -- handing it the sanitized copy
            -- would print 0 for every in-combat row. The percent branch keeps the
            -- sanitized copy: its division and format are plain Lua, and canPercent
            -- is only true when the source total is plain anyway.
            local amtStr, amtSecret = "", false
            if self.FormatBarValue then amtStr, amtSecret = self.FormatBarValue(amt, nil, false) end
            -- The percent branch CONCATENATES amtStr through format, which a secret
            -- string cannot survive. canPercent should already be false whenever the
            -- amount is secret (both come from the same fetch), but the cost of being
            -- wrong here is a thrown error mid-render, so gate on the formatter's own
            -- secrecy flag as well and fall through to the bare amount.
            if canPercent and not amtSecret and total > 0 then
                row.value:SetText(format("%s  %.1f%%", amtStr, (amtPlain / total) * 100))
            else
                row.value:SetText(amtStr or "")
            end

            if not row:IsShown() then row:Show() end
        else
            if row:IsShown() then row:Hide() end
        end
    end

    -- Size the scroll child so the wheel can scroll long lists.
    d.content:SetHeight(math_max(10, DM.RowSpan(count, stride, W._snapSpacing)))
end

-- Per-enemy player breakdown (Enemy Damage Taken drill-down; OOC-gated via OpenDetail like
-- RenderBreakdown). Renders the attacking players (AggregateEnemyPlayers) as class-colored
-- rows: [spec icon] name on line 1, amount + share-of-this-enemy % on line 2. Replaces the (blank)
-- per-spell render for this meter type -- the enemy's combatSpells don't resolve to
-- player-spell names. Mirrors RenderBreakdown's row layout / pool handling.
function DM:RenderEnemyBreakdown(W, src)
    local d = W.detail
    local players = AggregateEnemyPlayers(src)
    if not players then
        for i = 1, #d.rows do d.rows[i].row:Hide() end
        return
    end

    local barH = W._snapHeight or 16
    local m = DetailRowMetrics(barH, W._snapSpacing or 2, self.db and self.db.FontSize)
    local stride = m.stride
    d._stride = stride

    -- % denominator: the enemy's whole damage-taken (sanitize defensively). Fill max is the
    -- top attacker's total so the leading bar reads full-width.
    local total = src and src.totalAmount
    if not canaccessvalue(total) or type(total) ~= "number" then total = 0 end
    local maxAmount = players[1].total
    if not (maxAmount and maxAmount > 0) then maxAmount = 1 end

    local maxRows = (self.db and self.db.DetailMaxRows) or DETAIL_POOL_SIZE
    local count = math_min(#players, DETAIL_POOL_SIZE, maxRows)
    EnsureDetailRows(W, count)
    for i = 1, #d.rows do
        local bar = d.rows[i]
        local row = bar.row
        if i <= count then
            local p = players[i]
            row:ClearAllPoints()
            local yOff = -(i - 1) * stride
            row:SetPoint("TOPLEFT", d.content, "TOPLEFT", 0, yOff)
            row:SetPoint("TOPRIGHT", d.content, "TOPRIGHT", 0, yOff)
            row:SetHeight(m.rowH)

            -- Spec icon (secret on Forever); hidden frame on absence.
            local iconShown = false
            local specIcon = p.specIcon
            if DM.KnownSpec(specIcon) then
                row.icon:SetTexture(specIcon)
                KE:ApplyIconZoom(row.icon)
                row.iconFrame:SetSize(barH, barH)
                row.iconFrame:Show()
                iconShown = true
            end
            if not iconShown then row.iconFrame:Hide() end

            AnchorDetailLines(bar, iconShown, m)

            -- Fill width by attacker total; class color when known, else neutral gray.
            row.fill:SetMinMaxValues(0, maxAmount)
            row.fill:SetValue(p.total)
            local cc = p.class and RAID_CLASS_COLORS[p.class]
            if cc then row.fill:SetStatusBarColor(cc.r, cc.g, cc.b)
            else row.fill:SetStatusBarColor(DETAIL_BAR_COLOR[1], DETAIL_BAR_COLOR[2], DETAIL_BAR_COLOR[3]) end

            -- Display-point nickname (parity with the main bars; Window.lua
            -- LookupNickname, runtime-resolved). p.name is plain by construction
            -- (AggregateEnemyPlayers guards it) -- the helper's contract.
            local shownName = (self.LookupNickname and self:LookupNickname(p.name))
                or StripRealmName(self.db, p.name)
            row.label:SetText(shownName or "Unknown")

            -- Value: abbreviated amount + share-of-this-enemy %. p.total is a plain number by
            -- construction (AggregateEnemyPlayers sanitizes each addend); total is guarded above.
            local amtStr = (self.FormatBarValue and select(1, self.FormatBarValue(p.total, nil, false))) or ""
            if total > 0 then
                row.value:SetText(format("%s  %.1f%%", amtStr, (p.total / total) * 100))
            else
                row.value:SetText(amtStr)
            end

            if not row:IsShown() then row:Show() end
        else
            if row:IsShown() then row:Hide() end
        end
    end
    d.content:SetHeight(math_max(10, DM.RowSpan(count, stride, W._snapSpacing)))
end

-- One recap row's CONTENT: icon, fill, label, value. Both recap surfaces -- the
-- click-inline panel and the hover tip -- called this body inline, near enough
-- line for line that a guard fixed in one could go unfixed in the other. That
-- shape has already produced one shipped defect in this module.
--
-- Anchoring stays with the callers: the two surfaces anchor to different parents,
-- and the tip re-anchors its value column between the label's two SetPoints. Only
-- the content is shared. The caller also picks the text split: with twoLine (the
-- panel) the gray name follows the numbers on line 2; without it (the tip) it
-- follows the spell on the label, on damage rows only.
--
-- EVERY DeathRecapEventInfo field is treated as possibly secret. The structure is
-- declared with an EMPTY field list, so there is no annotation to trust either way,
-- and each field below takes exactly one of three treatments: handed RAW to a sink
-- that accepts secrets, sanitized to a plain default first, or dropped from the
-- display entirely. Nothing reaches a comparison, tostring, format or arithmetic
-- without having been sanitized.
--
-- sinkMax and plainMax are the two maxima from DM:GetDeathRecap and are NOT
-- interchangeable: sinkMax drives the bar and may be secret, plainMax is the only
-- one the percentage may divide by and is nil when there is no usable maximum.
local function RenderRecapRow(self, row, ev, i, count, barH, sinkMax, plainMax, deathTime, twoLine)
    -- Icon: the lookup accepts a secret spell id (AllowedWhenTainted), so a secret one
    -- is still tried -- it just skips the > 0 test, whose only job is rejecting a plain
    -- zero or negative id and which would throw on a secret. pcall'd either way so a
    -- throw cannot abort the loop and leave the row pool half-drawn. Any failure falls
    -- back to the melee texture.
    local spID = ev.spellId
    local tex = 135274
    if C_Spell and C_Spell.GetSpellTexture and spID ~= nil then
        if issecretvalue(spID) or (type(spID) == "number" and spID > 0) then
            local okT, t = pcall(C_Spell.GetSpellTexture, spID)
            if okT and t then tex = t end
        end
    end
    row.icon:SetTexture(tex)
    KE:ApplyIconZoom(row.icon)
    row.iconFrame:SetSize(barH, barH)
    row.iconFrame:Show()

    -- Event type decides the fill color, the sign, the name fallback and the fatal
    -- marker, so it is sanitized ONCE here and every test below runs on the result.
    -- nil rather than "" because "" could match an empty-string branch by accident.
    -- The old `or ""` default is deliberately gone: a MISSING type and an UNREADABLE
    -- type are the same thing from the display's point of view, and both now take the
    -- neutral row below instead of one of them being guessed as damage.
    local evType = ev.event
    if issecretvalue(evType) or type(evType) ~= "string" then evType = nil end
    local typeKnown = (evType ~= nil)
    local isHeal = (evType == "SPELL_HEAL" or evType == "SPELL_PERIODIC_HEAL")
    -- A fatal marker is a claim about which event killed the player. Make it only from
    -- a readable type; its one visible effect is the overkill annotation, which a
    -- secret overkill already suppresses, so withholding it costs almost nothing.
    local isFatal = typeKnown and (i == count) and not isHeal

    -- Fill: hand the ENGINE both operands and let it compute the proportion, which
    -- addon code may not do. SetValue and SetMinMaxValues both accept secrets, so a
    -- secret current HP against a secret maximum still draws the real bar -- dividing
    -- them here would sanitize both to zero and empty every row in combat.
    local curHP = ev.currentHP
    local hpSecret = issecretvalue(curHP)
    -- Raw means raw when SECRET. A plain nil or non-number would throw at the sink.
    if not hpSecret and type(curHP) ~= "number" then curHP = 0 end
    local haveMax = issecretvalue(sinkMax) or sinkMax ~= nil
    if haveMax then
        row.fill:SetMinMaxValues(0, sinkMax)
        row.fill:SetValue(curHP)
    else
        -- No usable maximum: draw nothing rather than a full bar. A full bar would
        -- assert the player died at full health.
        row.fill:SetMinMaxValues(0, 1)
        row.fill:SetValue(0)
    end
    -- Color is picked AFTER the maximum test, not just on the event type. An empty
    -- bar left red still reads as a damage row at zero health; gray reads as no data,
    -- which is what an unusable maximum means. Same reasoning as the unknown type:
    -- red with a minus sign is a positive claim, not an absence of information.
    if not haveMax or not typeKnown then
        row.fill:SetStatusBarColor(DETAIL_BAR_COLOR[1], DETAIL_BAR_COLOR[2], DETAIL_BAR_COLOR[3])
    elseif isHeal then
        row.fill:SetStatusBarColor(0.10, 0.50, 0.10)
    else
        row.fill:SetStatusBarColor(0.60, 0.08, 0.08)
    end

    -- Percent suffix: real arithmetic on two plain numbers, or nothing at all. No 0%
    -- and no 100% placeholder -- a fabricated number reads as data.
    local pctSuffix = ""
    if plainMax and not hpSecret and type(curHP) == "number" then
        local hpPct = math_min(1, math_max(0, curHP / plainMax))
        pctSuffix = format(" (%.0f%%)", hpPct * 100)
    end

    -- Head: "-X.Xs SpellName"; the gray " (Source)" suffix is placed by the twoLine split below.
    -- A SECRET name is KEPT and displayed: a FontString renders one, and the label is
    -- assembled by concatenation, which is safe on a secret string. Falling back to
    -- "Unknown" would erase a name the engine was able to show, on most rows in
    -- combat. The literal fallbacks stay for a missing or empty name.
    local spellName = ev.spellName
    if not issecretvalue(spellName) then
        if type(spellName) ~= "string" or spellName == "" then spellName = nil end
        if spellName == nil then
            if isHeal then spellName = "Heal"
            elseif evType == "SWING_DAMAGE" then spellName = "Melee"
            else spellName = "Unknown" end
        end
    end
    local head = self.FormatRecapDelta(deathTime, ev.timestamp) .. " " .. spellName
    local suffix = RecapSourceSuffix(ev.sourceName, isHeal, twoLine)

    -- Value: the amount goes RAW to the formatter when it is secret. The formatter is
    -- AllowedWhenTainted end to end; math_max and tostring are not, and routing a
    -- secret through the sanitized copy would print 0 on every in-combat row.
    local amt = ev.amount
    local body
    if issecretvalue(amt) then
        -- No clamp is possible and none is needed: the sign is supplied separately.
        -- Empty string rather than tostring on the missing-formatter branch -- a blank
        -- cell beats a thrown conversion.
        body = (self.FormatBarValue and select(1, self.FormatBarValue(amt, nil, false))) or ""
    else
        local amtPlain = (type(amt) == "number") and amt or 0
        body = (self.FormatBarValue and select(1, self.FormatBarValue(math_max(0, amtPlain), nil, false))) or tostring(amtPlain)
    end
    -- No sign on an unreadable type: +/- is a direction we did not read.
    local sign = (not typeKnown) and "" or (isHeal and "+" or "-")
    -- A boolean-truthiness test on a secret BOOLEAN throws -- sanitize to a plain
    -- bool first (issecretvalue gate) so the marker test never touches a secret.
    local critFlag = (not issecretvalue(ev.critical)) and ev.critical or false
    local crit = critFlag and " |cffffd100*|r" or ""
    -- Overkill is a conditional annotation, not a column: the > 0 test is what decides
    -- whether to show it, and that test cannot run on a secret. Secret means absent.
    local numbers
    if isFatal and not issecretvalue(ev.overkill) and type(ev.overkill) == "number" and ev.overkill > 0 then
        local okStr = (self.FormatBarValue and select(1, self.FormatBarValue(ev.overkill, nil, false))) or tostring(ev.overkill)
        numbers = sign .. body .. crit .. " |cffff3333(" .. okStr .. " overkill)|r" .. pctSuffix
    else
        numbers = sign .. body .. crit .. pctSuffix
    end
    if twoLine then
        row.label:SetText(head)
        row.value:SetText(numbers .. suffix)
    else
        row.label:SetText(head .. suffix)
        row.value:SetText(numbers)
    end
end

-- Death-recap timeline, reachable IN COMBAT as well as out of it. Renders the
-- source's C_DeathRecap events oldest-first: each row is one combat-log event leading
-- to the death, with the HP-remaining fill, "-Xs SpellName" on line 1, and line 2 the
-- +heal / -damage value (crit marker, killing-blow overkill, HP% suffix) then the gray
-- source or healer when readable. Recap fields
-- use spellId (lowercase d) -- distinct from combatSpells' spellID.
--
-- NOTHING here may assume a readable field. Every per-row value goes through
-- RenderRecapRow, which treats each one as possibly secret; the parts that cannot
-- survive a secret (the percentage, the overkill note, the +/- sign) are omitted
-- rather than guessed. DM:GetDeathRecap has THREE return shapes and the message
-- below distinguishes the two that carry no events: absent, and unreadable.
function DM:RenderDeathRecap(W, preEvents, preSink, prePlain)
    if W.detail and W.detail.msg then W.detail.msg:Hide() end
    local d = W.detail
    -- The click path prefetches (OpenDetail) so one interaction is one fetch. The
    -- tick path does not, so the parameters are optional and a fetch here is the
    -- normal case. A prefetch can only ever carry the SUCCESS shape: OpenDetail
    -- declines on absent and goes straight to the message on unreadable, so neither
    -- of those reaches this function with a prefetch in hand.
    local events, sinkMax, plainMax = preEvents, preSink, prePlain
    if not events then
        events, sinkMax, plainMax = self:GetDeathRecap(W._detailRecapID)
    end
    if not events then
        self:ShowDetailMessage(W, sinkMax == DM.RECAP_UNREADABLE and RECAP_UNREADABLE_MSG or RECAP_ABSENT_MSG)
        return
    end

    local barH = W._snapHeight or 16
    local m = DetailRowMetrics(barH, W._snapSpacing or 2, self.db and self.db.FontSize)
    local stride = m.stride
    d._stride = stride
    local deathTime = events[#events] and events[#events].timestamp
    local first, count = DM.RecapWindow(#events, DETAIL_POOL_SIZE)
    EnsureDetailRows(W, count)

    for i = 1, #d.rows do
        local bar = d.rows[i]
        local row = bar.row
        if i <= count then
            row:ClearAllPoints()
            local yOff = -(i - 1) * stride
            row:SetPoint("TOPLEFT", d.content, "TOPLEFT", 0, yOff)
            row:SetPoint("TOPRIGHT", d.content, "TOPRIGHT", 0, yOff)
            row:SetHeight(m.rowH)
            AnchorDetailLines(bar, true, m)

            RenderRecapRow(self, row, events[first + i - 1], i, count, barH, sinkMax, plainMax, deathTime, true)

            if not row:IsShown() then row:Show() end
        else
            if row:IsShown() then row:Hide() end
        end
    end
    d.content:SetHeight(math_max(10, DM.RowSpan(count, stride, W._snapSpacing)))
    -- Painted, so the tick refresh can skip an unchanged repaint. Set only here, at
    -- the end of a successful paint; the message branch above deliberately does not.
    W._detailPaintedRecapID = W._detailRecapID
end

-- ╔══════════════════════════════════════════════════════════╗
-- ║  Damage-Done targets                                    ║
-- ║  Cross-references the EnemyDamageTaken session to build  ║
-- ║  a map of ALL players' damage per enemy in ONE pass --   ║
-- ║  the first hover triggers the build, every subsequent    ║
-- ║  hover (any player) is an instant cache lookup. Out-of-  ║
-- ║  combat only (PopulateHoverTip is OOC-gated before this  ║
-- ║  is reached); enemy.name is ConditionalSecret -> only    ║
-- ║  ever SetText, never compared; det.unitName guarded.     ║
-- ║  Cache keyed by session|sessionID, self-invalidating on  ║
-- ║  a session change + explicitly cleared on reset.         ║
-- ╚══════════════════════════════════════════════════════════╝

-- { key = "session|sessionID", map = { [playerName] = sorted {name,total} } }
local _targetsCache = {}

-- Drop the cached targets map so the next hover rebuilds it. Called from the
-- session-reset paths in Core.lua (DM:OnMeterReset / DM:HeaderReset) -- a stored
-- session that gets wiped would otherwise serve stale enemy totals until the
-- session|sessionID cache key happens to change. Public on DM (Core resolves it
-- at runtime, same as the render-chunk methods).
function DM:InvalidateTargetsCache()
    _targetsCache.key = nil
    _targetsCache.map = nil
    _targetsCache.trimmed = nil
end

-- One full pass over the EnemyDamageTaken session: for every enemy combatSource
-- walk its combatSpells and accumulate spell.totalAmount per (player, enemy),
-- keyed by the enemy's sourceCreatureID (carries no secrecy annotation and CAN
-- be secret in combat; falls back to the loop index when it is, so a secret
-- value never becomes a table key).
-- Builds, per player, a sorted descending {name=enemyName, total=amount} list.
-- Cached by session|sessionID -- the cache key self-invalidates whenever the
-- pinned/live session changes.
local function BuildAllPlayerTargets(session, sessionID)
    local cacheKey = tostring(session) .. "|" .. tostring(sessionID)
    if _targetsCache.key == cacheKey then return _targetsCache.map end

    if not C_DamageMeter then return nil end
    local enemyType = Enum.DamageMeterType.EnemyDamageTaken

    -- Pull the EnemyDamageTaken session through the module chokepoint: same
    -- FromID/FromType + pcall behavior as the old inline calls, PLUS the
    -- negative-id branch so the Targets tip serves key-history snapshots.
    local enemySession = DM:GetSession(session, enemyType, sessionID)
    if not enemySession or not enemySession.combatSources or #enemySession.combatSources == 0 then
        _targetsCache.key = cacheKey
        _targetsCache.map = nil
        _targetsCache.trimmed = nil
        return nil
    end

    local enemyNames = {}   -- enemyKey -> display name (ConditionalSecret; SetText only)
    local enemyTotals = {}  -- enemyKey -> total damage that enemy took from EVERYONE (enemy-share % denominator)
    local byPlayer = {}     -- playerName -> { [enemyKey] = { total = amount, dps = amountPerSecond } }
    for ei = 1, #enemySession.combatSources do
        local enemy = enemySession.combatSources[ei]
        local rawCID = enemy.sourceCreatureID
        -- Enemy key: the NeverSecret creatureID, or the loop index if it is secret --
        -- a secret value must never be used as a table key (taint).
        local eKey = (rawCID and not issecretvalue(rawCID)) and rawCID or ei
        enemyNames[eKey] = enemy.name
        -- enemy.totalAmount is the enemy's whole damage-taken; sanitize before storing as the
        -- %-denominator (OOC path, but guard defensively against a stale secret read).
        local etot = enemy.totalAmount
        if issecretvalue(etot) or type(etot) ~= "number" then etot = 0 end
        enemyTotals[eKey] = etot

        local srcData = DM:GetSource(session, enemyType,
            enemy.sourceGUID, enemy.sourceCreatureID, sessionID)

        if srcData and srcData.combatSpells then
            for _, spell in ipairs(srcData.combatSpells) do
                local det = spell.combatSpellDetails
                -- det.unitName (the attacking player) is the per-player key. Guard the
                -- secret read before using it as a key; sanitize the amount before > 0.
                if det and det.unitName and not issecretvalue(det.unitName) then
                    local pName = det.unitName
                    local amt = spell.totalAmount
                    if issecretvalue(amt) or type(amt) ~= "number" then amt = 0 end
                    -- amountPerSecond accumulates into the per-target DPS column. Summing each
                    -- spell's per-second over a target == that player's aggregate DPS to it
                    -- (every spell shares the same combat-duration denominator). Sanitized like amt.
                    local ps = spell.amountPerSecond
                    if issecretvalue(ps) or type(ps) ~= "number" then ps = 0 end
                    if amt > 0 then
                        local pt = byPlayer[pName]
                        if not pt then pt = {}; byPlayer[pName] = pt end
                        local e = pt[eKey]
                        if not e then e = { total = 0, dps = 0 }; pt[eKey] = e end
                        e.total = e.total + amt
                        e.dps = e.dps + ps
                    end
                end
            end
        end
    end

    -- Flatten each player's enemy map into a descending-sorted array. Each entry carries the
    -- raw amount + accumulated DPS (both plain numbers by construction) and an enemy-share
    -- percent: this player's damage / the enemy's whole damage-taken (nil when the denominator
    -- is unavailable). This is the "% of this target you accounted for".
    local map = {}
    for pName, enemies in pairs(byPlayer) do
        local list = {}
        for eKey, e in pairs(enemies) do
            local etot = enemyTotals[eKey] or 0
            local pct = (etot > 0) and (e.total / etot * 100) or nil
            list[#list + 1] = { name = enemyNames[eKey], total = e.total, dps = e.dps, pct = pct }
        end
        table_sort(list, function(a, b) return a.total > b.total end)
        map[pName] = list
    end

    _targetsCache.key = cacheKey
    _targetsCache.map = map
    _targetsCache.trimmed = nil   -- new generation: drop per-player trims (rebuilt lazily)
    return map
end

-- Top `maxTargets` enemies a single player hit, sorted descending, or nil. The
-- player name is the breakdown source's plain (non-secret) name; guard it before
-- the table lookup (a secret string can't be a key).
local function BuildPlayerTargets(playerName, session, sessionID, maxTargets)
    if not playerName or issecretvalue(playerName) or playerName == "" then return nil end

    local map = BuildAllPlayerTargets(session, sessionID)
    if not map then return nil end

    local list = map[playerName]
    if not list or #list == 0 then return nil end
    if #list <= maxTargets then return list end

    -- Cache the trimmed copy per player within the current cache generation
    -- (_targetsCache.trimmed is dropped whenever BuildAllPlayerTargets rebuilds the map, so
    -- it stays in sync with the session). maxTargets is the constant TIP_TGT_ROWS, so the
    -- cache needn't key on it. Avoids re-allocating the trim on repeated hovers of the same
    -- player; the 4 Hz hover poll is itself throttled to re-populate only on a dirty signal.
    local tcache = _targetsCache.trimmed
    if not tcache then tcache = {}; _targetsCache.trimmed = tcache end
    local t = tcache[playerName]
    if t then return t end
    t = {}
    for i = 1, maxTargets do t[i] = list[i] end
    tcache[playerName] = t
    return t
end

-- ╔══════════════════════════════════════════════════════════╗
-- ║  Hover quick-peek tooltip                                ║
-- ║  A single module-level tip (shared by every window)       ║
-- ║  shown on bar OnEnter: the top few breakdown spells       ║
-- ║  (or recap events for a Deaths window). Built lazily,     ║
-- ║  TOOLTIP strata, parented to UIParent, passive (never     ║
-- ║  intercepts the mouse). A detach-when-idle poll keeps the ║
-- ║  numbers live while a bar is hovered. UNLIKE the click-   ║
-- ║  inline panel a hover fires IN COMBAT, where it shows     ║
-- ║  the player's OWN breakdown and refuses every other row   ║
-- ║  and every view whose renderer cannot survive secrets.    ║
-- ╚══════════════════════════════════════════════════════════╝

local HOVER_TIP_ROWS = 15       -- top spells/events; the click-inline panel still shows the full list
local TIP_WIDTH = 340           -- holds the 3 numeric columns (Amount / DPS / %); the extra width over 300 is all name room (the columns anchor to the right edge, so the spell/enemy-name area grows) --
local TIP_PAD = 4               -- inner inset for header / rows

-- Column geometry: each numeric column is right-aligned at a fixed x-offset
-- from the tip's right edge. Content-sized (no SetWidth) + SetWordWrap(false) so the
-- text never truncates with an ellipsis at the user's font size; the label's RIGHT anchor
-- stops at the amount column's LEFT so the three columns line up across every row + header.
local TIP_PCT_X   = -6          -- % column right edge
local TIP_DPS_X   = -62         -- DPS column right edge (widened from -48 so content-sized columns don't collide)
local TIP_AMT_X   = -124        -- Amount column right edge (widened from -96)
local TIP_COL_HDR_H = 14        -- vertical space the column-header row occupies (breakdown path only)
local TIP_TGT_ROWS = 3          -- top enemies the source hit (DamageDone-only sub-section)
local TIP_TGT_GAP = 4           -- vertical gap above the Targets divider
local TIP_TGT_LABEL_H = 12      -- height the "Targets" label occupies before the target rows
local _tip                      -- module-level singleton (shared by all windows)
local _tipActiveBar             -- the bar currently hovered (nil = none); drives the poll
local _tipPoll                  -- detach-when-idle OnUpdate frame, made on first hover
local TipPollOnUpdate
local _tipPollAccum = 0
-- Which recap the tip is currently SHOWING. The stash is on the tip, not on the
-- hovered bar: the tip is a shared singleton, so a bar-keyed stash would let a
-- re-hover skip a repaint while the tip still held another row's recap. Cleared at
-- the top of every populate and re-set only by a successful recap paint, so any
-- non-recap content leaves it nil.
local _tipPaintedRecapID

-- Tooltip text renders one point below the configured bar font so the quick-peek packs
-- densely. Clamped to a readable floor. Every tip text element derives
-- its size from this; the column/section headers sit one notch below it (TipFontSize - 1).
local function TipFontSize(s) return math_max(8, (s or 12) - 1) end

-- One tip row: [icon] name .......... value, on one line (the panel's MakeDetailRow
-- rows are two-line), parented to the tip and laid out by index (fixed-width, no scroll).
-- Scripts are NOT wired here -- the tip is passive (EnableMouse(false)), so a row
-- never receives clicks; it is a pure display element.
local function MakeTipRow(parent, rowH)
    local db = DM.db
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(rowH)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", TIP_PAD, 0)   -- y set by PopulateHoverTip
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -TIP_PAD, 0)

    row.fill = CreateFrame("StatusBar", nil, row)
    row.fill:SetAllPoints(row)
    row.fill:SetMinMaxValues(0, 1)
    row.fill:SetValue(0)
    row.fill:SetStatusBarTexture(KE:GetStatusbarPath(db and db.StatusBarTexture or "KitnUI"))

    -- Icon frame parented to the row (not row.fill) so it tracks the row bounds
    -- regardless of the fill's proportional width -- same reasoning as MakeDetailRow.
    row.iconFrame = CreateFrame("Frame", nil, row)
    row.iconFrame:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.iconFrame:SetSize(rowH, rowH)
    row.icon = row.iconFrame:CreateTexture(nil, "OVERLAY")
    row.icon:SetAllPoints(row.iconFrame)
    KE:ApplyIconZoom(row.icon)
    KE:AddIconBorders(row.iconFrame)
    row.iconFrame:Hide()

    local face = db and db.FontFace
    local size = TipFontSize(db and db.FontSize)
    local outline = db and db.FontOutline
    row.label = row.fill:CreateFontString(nil, "OVERLAY")
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    KE:ApplyFontToText(row.label, face, size, outline)

    -- Three right-aligned numeric columns (Amount / DPS / %). row.value is the
    -- Amount column. For the Deaths recap path
    -- only row.value is used (dps/pct stay empty + hidden); the breakdown path fills all three.
    -- Content-sized (no SetWidth) + SetWordWrap(false): right-anchored, so each column
    -- sizes to its text and never truncates with an ellipsis at the user's font size.
    row.value = row.fill:CreateFontString(nil, "OVERLAY")   -- Amount column
    row.value:SetPoint("RIGHT", row.fill, "RIGHT", TIP_AMT_X, 0)
    row.value:SetWordWrap(false)
    row.value:SetJustifyH("RIGHT")
    KE:ApplyFontToText(row.value, face, size, outline)

    row.dps = row.fill:CreateFontString(nil, "OVERLAY")     -- DPS column
    row.dps:SetPoint("RIGHT", row.fill, "RIGHT", TIP_DPS_X, 0)
    row.dps:SetWordWrap(false)
    row.dps:SetJustifyH("RIGHT")
    KE:ApplyFontToText(row.dps, face, size, outline)

    row.pct = row.fill:CreateFontString(nil, "OVERLAY")     -- % column
    row.pct:SetPoint("RIGHT", row.fill, "RIGHT", TIP_PCT_X, 0)
    row.pct:SetWordWrap(false)
    row.pct:SetJustifyH("RIGHT")
    KE:ApplyFontToText(row.pct, face, size, outline)

    row:Hide()
    return { row = row }
end

-- One Targets-sub-section row: [icon] enemyName .... Amount  DPS  %. A dm_deaths glyph
-- leads each enemy name (a per-target icon); the three
-- numeric columns line up under the SAME fixed offsets as the spell rows (TIP_AMT_X / DPS / PCT)
-- so the breakdown and Targets share one column grid. Passive like the rest of the tip.
-- Content-sized columns (no SetWidth) + SetWordWrap(false) so nothing truncates.
local function MakeTargetRow(parent, rowH)
    local db = DM.db
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(rowH)

    row.fill = CreateFrame("StatusBar", nil, row)
    row.fill:SetAllPoints(row)
    row.fill:SetMinMaxValues(0, 1)
    row.fill:SetValue(0)
    row.fill:SetStatusBarTexture(KE:GetStatusbarPath(db and db.StatusBarTexture or "KitnUI"))

    -- Leading dm_deaths glyph, rendered as-is (no zoom/border, matching the header dm_* icons).
    -- Sized to the row height; the label anchors to its RIGHT so a resize keeps them aligned.
    row.icon = row.fill:CreateTexture(nil, "OVERLAY")
    row.icon:SetTexture("Interface\\AddOns\\KitnEssentials\\Media\\Icon\\dm_deaths.tga")
    row.icon:SetPoint("LEFT", row.fill, "LEFT", 1, 0)
    row.icon:SetSize(rowH, rowH)

    local face = db and db.FontFace
    local size = TipFontSize(db and db.FontSize)
    local outline = db and db.FontOutline
    row.label = row.fill:CreateFontString(nil, "OVERLAY")
    row.label:SetPoint("LEFT", row.icon, "RIGHT", 3, 0)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    KE:ApplyFontToText(row.label, face, size, outline)

    row.value = row.fill:CreateFontString(nil, "OVERLAY")   -- Amount column
    row.value:SetPoint("RIGHT", row.fill, "RIGHT", TIP_AMT_X, 0)
    row.value:SetWordWrap(false)
    row.value:SetJustifyH("RIGHT")
    KE:ApplyFontToText(row.value, face, size, outline)

    row.dps = row.fill:CreateFontString(nil, "OVERLAY")     -- DPS column
    row.dps:SetPoint("RIGHT", row.fill, "RIGHT", TIP_DPS_X, 0)
    row.dps:SetWordWrap(false)
    row.dps:SetJustifyH("RIGHT")
    KE:ApplyFontToText(row.dps, face, size, outline)

    row.pct = row.fill:CreateFontString(nil, "OVERLAY")     -- % column
    row.pct:SetPoint("RIGHT", row.fill, "RIGHT", TIP_PCT_X, 0)
    row.pct:SetWordWrap(false)
    row.pct:SetJustifyH("RIGHT")
    KE:ApplyFontToText(row.pct, face, size, outline)

    row.label:SetPoint("RIGHT", row.value, "LEFT", -3, 0)

    row:Hide()
    return { row = row }
end

-- Lazily build the shared tip frame. Matches the window/detail backdrop styling so
-- the peek reads as part of the meter. EnableMouse(false): it is a passive overlay
-- and must never steal the hover from the bar underneath (which is what keeps it open).
function DM:EnsureHoverTip()
    if _tip then return _tip end
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    f:SetFrameStrata("TOOLTIP")
    f:SetClampedToScreen(true)
    f:SetWidth(TIP_WIDTH)
    f:SetHeight(20)
    f:EnableMouse(false)
    f:Hide()

    -- Backdrop: reuse the meter's flat bg/border so the tip matches the window
    -- chrome. A fresh cfg table (cached on _tip) fed to KE:ApplyBackdrop.
    local db = self.db
    f._backdropCfg = {
        Enabled = true,
        BorderSize = 1,
        Color = (db and db.BackdropColor) or { 0.031, 0.031, 0.031, 0.95 },
        BorderColor = (db and db.BackdropBorderColor) or { 0, 0, 0, 1 },
    }
    KE:ApplyBackdrop(f, f._backdropCfg)

    local face = db and db.FontFace
    local size = TipFontSize(db and db.FontSize)
    local outline = db and db.FontOutline

    -- Source-name title: CENTERED + class-colored. The class tint
    -- is applied per-populate from bar._classFilename (PopulateHoverTip); centering makes
    -- the name read as a title so the column-category labels below can be the white headers.
    f.header = f:CreateFontString(nil, "OVERLAY")
    f.header:SetPoint("TOPLEFT", f, "TOPLEFT", TIP_PAD, -TIP_PAD)
    f.header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -TIP_PAD, -TIP_PAD)
    f.header:SetJustifyH("CENTER")
    f.header:SetWordWrap(false)
    KE:ApplyFontToText(f.header, face, size, outline)

    -- One-time column-header row (Spell · Amount · DPS · %) under the source
    -- name. The category labels are WHITE and one notch larger than the rows --
    -- the centered class-colored title frees them to be the prominent headers --
    -- right-aligned over the same fixed columns as the data rows. Shown for the breakdown
    -- path, hidden for the Deaths recap (which keeps a single value column). Anchored just
    -- below the source header; PopulateHoverTip toggles it and offsets the data rows by
    -- COL_HDR_H when visible.
    local colSize = math.max(8, size - 1)   -- white header, one notch below the (reduced) tip text
    f.colHdr = {}
    f.colHdr.spell = f:CreateFontString(nil, "OVERLAY")
    f.colHdr.spell:SetJustifyH("LEFT")
    f.colHdr.spell:SetWordWrap(false)
    f.colHdr.spell:SetPoint("TOPLEFT", f, "TOPLEFT", TIP_PAD, 0)   -- y set in PopulateHoverTip
    KE:ApplyFontToText(f.colHdr.spell, face, colSize, outline)
    f.colHdr.spell:SetTextColor(1, 1, 1)
    f.colHdr.spell:SetText("Spell")

    f.colHdr.amount = f:CreateFontString(nil, "OVERLAY")
    f.colHdr.amount:SetJustifyH("RIGHT")
    f.colHdr.amount:SetWordWrap(false)
    f.colHdr.amount:SetPoint("TOPRIGHT", f, "TOPRIGHT", TIP_AMT_X, 0)
    KE:ApplyFontToText(f.colHdr.amount, face, colSize, outline)
    f.colHdr.amount:SetTextColor(1, 1, 1)
    f.colHdr.amount:SetText("Amount")
    -- Cap the Spell label at the Amount column's left edge so it can't run into the
    -- numeric headers at large colSize / wide fonts (mirrors the row-label RIGHT stop).
    f.colHdr.spell:SetPoint("TOPRIGHT", f.colHdr.amount, "TOPLEFT", -3, 0)

    f.colHdr.dps = f:CreateFontString(nil, "OVERLAY")
    f.colHdr.dps:SetJustifyH("RIGHT")
    f.colHdr.dps:SetWordWrap(false)
    f.colHdr.dps:SetPoint("TOPRIGHT", f, "TOPRIGHT", TIP_DPS_X, 0)
    KE:ApplyFontToText(f.colHdr.dps, face, colSize, outline)
    f.colHdr.dps:SetTextColor(1, 1, 1)
    f.colHdr.dps:SetText("DPS")

    f.colHdr.pct = f:CreateFontString(nil, "OVERLAY")
    f.colHdr.pct:SetJustifyH("RIGHT")
    f.colHdr.pct:SetWordWrap(false)
    f.colHdr.pct:SetPoint("TOPRIGHT", f, "TOPRIGHT", TIP_PCT_X, 0)
    KE:ApplyFontToText(f.colHdr.pct, face, colSize, outline)
    f.colHdr.pct:SetTextColor(1, 1, 1)
    f.colHdr.pct:SetText("%")

    -- Centered gray message line (the in-combat "secret" state).
    f.msg = f:CreateFontString(nil, "OVERLAY")
    f.msg:SetPoint("TOP", f, "TOP", 0, -(TIP_PAD * 2 + (size or 12)))
    f.msg:SetJustifyH("CENTER")
    KE:ApplyFontToText(f.msg, face, size, outline)
    f.msg:SetTextColor(0.7, 0.7, 0.7)
    f.msg:Hide()

    f.rows = {}
    local rowH = (self.windows_rt and self.windows_rt[1] and self.windows_rt[1]._snapHeight) or 16
    for i = 1, HOVER_TIP_ROWS do
        f.rows[i] = MakeTipRow(f, rowH)
    end

    _tip = f
    return f
end

-- Hide every Targets-sub-section element. Cheap; called whenever the section is
-- not applicable (recap path, non-DamageDone meter, no targets, in combat).
local function HideTipTargets()
    if not (_tip and _tip.tgtDivider) then return end
    _tip.tgtDivider:Hide()
    _tip.tgtLabel:Hide()
    if _tip.tgtHdrAmount then _tip.tgtHdrAmount:Hide(); _tip.tgtHdrDps:Hide(); _tip.tgtHdrPct:Hide() end
    for ti = 1, TIP_TGT_ROWS do _tip.tgtRows[ti].row:Hide() end
end

-- Render the "Targets" sub-section (top enemies this source hit) below the spell
-- rows. `topY` is the y-offset (negative, from the tip TOPLEFT) of the first free
-- slot below the breakdown. Returns the extra height the section consumed (0 when
-- nothing is shown). Lazy-creates the divider/label/rows once. DamageDone-only +
-- breakdown-path-only; the caller gates that.
local function RenderTipTargets(self, bar, cfg, sessionID, topY, stride, barH)
    -- Key the per-player lookup on the RAW (unstripped) source name: BuildAllPlayerTargets
    -- keys byPlayer on the raw det.unitName, which carries the "-Realm" suffix for
    -- cross-realm members. bar._cachedName loses that suffix when ShowRealm is off
    -- (the default), so it would miss; bar._rawName preserves it. The lookup keys on
    -- the raw name (realm stripped for display only, never for the targets key).
    -- _rawName is nil while the source's name is SECRET (a member who left the
    -- group before the snapshot capture): fall back to the identity memo, whose
    -- realm-bearing form matches det.unitName — the attribution side stays
    -- plain, so the memo name restores the whole section.
    local playerName = bar._rawName
    if not playerName and self.PlainNameFor then
        playerName = self:PlainNameFor(bar._sourceGUID)
    end
    local targets = BuildPlayerTargets(playerName, cfg.SessionType, sessionID, TIP_TGT_ROWS)
    if not targets then
        HideTipTargets()
        return 0
    end

    -- Lazy-create the divider + section-header ("Targets" + repeated Amount/DPS/% column
    -- headers) + up to TIP_TGT_ROWS bars once. The repeated numeric headers make the Targets
    -- section mirror the spell section; the dm_deaths glyph leads each enemy row (a
    -- per-target icon), built into MakeTargetRow.
    if not _tip.tgtDivider then
        _tip.tgtDivider = _tip:CreateTexture(nil, "ARTWORK")
        _tip.tgtDivider:SetHeight(1)
        _tip.tgtDivider:SetColorTexture(1, 1, 1, 0.15)

        local db = DM.db
        local face, outline = db and db.FontFace, db and db.FontOutline
        local size = TipFontSize(db and db.FontSize)
        local lblSize = math_max(8, size - 1)   -- one notch below the (already-reduced) tip text

        _tip.tgtLabel = _tip:CreateFontString(nil, "OVERLAY")
        _tip.tgtLabel:SetJustifyH("LEFT")
        _tip.tgtLabel:SetWordWrap(false)
        KE:ApplyFontToText(_tip.tgtLabel, face, lblSize, outline)
        _tip.tgtLabel:SetTextColor(1, 1, 1)
        _tip.tgtLabel:SetText("Targets")

        -- Repeated numeric column headers over the same fixed columns as the spell headers.
        local function MakeTgtHdr(text, xOff)
            local fs = _tip:CreateFontString(nil, "OVERLAY")
            fs:SetJustifyH("RIGHT")
            fs:SetWordWrap(false)
            KE:ApplyFontToText(fs, face, lblSize, outline)
            fs:SetTextColor(1, 1, 1)
            fs:SetText(text)
            fs._xOff = xOff
            return fs
        end
        _tip.tgtHdrAmount = MakeTgtHdr("Amount", TIP_AMT_X)
        _tip.tgtHdrDps = MakeTgtHdr("DPS", TIP_DPS_X)
        _tip.tgtHdrPct = MakeTgtHdr("%", TIP_PCT_X)

        _tip.tgtRows = {}
        for ti = 1, TIP_TGT_ROWS do
            _tip.tgtRows[ti] = MakeTargetRow(_tip, barH)
        end
    end

    -- Divider just below the spell rows, then the label, then the target bars.
    local divY = topY - TIP_TGT_GAP
    _tip.tgtDivider:ClearAllPoints()
    _tip.tgtDivider:SetPoint("TOPLEFT", _tip, "TOPLEFT", TIP_PAD, divY)
    _tip.tgtDivider:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", -TIP_PAD, divY)
    _tip.tgtDivider:Show()

    local lblY = divY - 2
    -- "Targets" section label, flush left (the per-enemy dm_deaths icons live on the rows below).
    _tip.tgtLabel:ClearAllPoints()
    _tip.tgtLabel:SetPoint("TOPLEFT", _tip, "TOPLEFT", TIP_PAD, lblY)
    _tip.tgtLabel:Show()
    -- Repeated Amount/DPS/% headers over the shared columns (same offsets as the spell headers).
    _tip.tgtHdrAmount:ClearAllPoints(); _tip.tgtHdrAmount:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", _tip.tgtHdrAmount._xOff, lblY); _tip.tgtHdrAmount:Show()
    _tip.tgtHdrDps:ClearAllPoints();    _tip.tgtHdrDps:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", _tip.tgtHdrDps._xOff, lblY); _tip.tgtHdrDps:Show()
    _tip.tgtHdrPct:ClearAllPoints();    _tip.tgtHdrPct:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", _tip.tgtHdrPct._xOff, lblY); _tip.tgtHdrPct:Show()

    -- targets[1].total is a plain number (sanitized accumulation in BuildAllPlayerTargets),
    -- safe to feed SetMinMaxValues. enemy name is ConditionalSecret -> SetText only.
    local rowsTop = lblY - TIP_TGT_LABEL_H
    local tMax = targets[1].total
    if tMax <= 0 then tMax = 1 end
    local shownTargets = 0
    for ti = 1, TIP_TGT_ROWS do
        local tr = _tip.tgtRows[ti]
        local row = tr.row
        if ti <= #targets then
            local t = targets[ti]
            local yOff = rowsTop - (ti - 1) * stride
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", _tip, "TOPLEFT", TIP_PAD, yOff)
            row:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", -TIP_PAD, yOff)
            row:SetHeight(barH)
            row.icon:SetSize(barH, barH)   -- per-enemy dm_deaths glyph tracks the row height
            -- Texture is owned by the build-time set (MakeTargetRow) + ReapplyHoverTipVisuals
            -- (re-applied on any GUI texture change), exactly like the spell-row path -- so it is
            -- NOT re-set per populate here (avoids a redundant LSM Fetch per target row).
            row.fill:SetMinMaxValues(0, tMax)
            row.fill:SetValue(t.total)
            row.fill:SetStatusBarColor(0.55, 0.20, 0.20)
            row.label:SetTextColor(1, 1, 1)
            row.value:SetTextColor(1, 1, 1)
            row.dps:SetTextColor(1, 1, 1)
            row.pct:SetTextColor(1, 1, 1)
            row.label:SetText(t.name)
            -- Amount + DPS via FormatBarValue (AbbreviateNumbers, secret-safe); both are plain
            -- accumulations from BuildAllPlayerTargets. % is the enemy-share (nil when unknown).
            row.value:SetText((self.FormatBarValue and select(1, self.FormatBarValue(t.total, nil, false))) or "")
            row.dps:SetText((self.FormatBarValue and select(1, self.FormatBarValue(t.dps or 0, nil, false))) or "")
            row.pct:SetText(t.pct and format("%.1f%%", t.pct) or "")
            row:Show()
            shownTargets = shownTargets + 1
        else
            row:Hide()
        end
    end

    if shownTargets == 0 then
        HideTipTargets()
        return 0
    end
    -- Gap + divider(1) + label band + the target rows.
    return TIP_TGT_GAP + 1 + TIP_TGT_LABEL_H + shownTargets * stride
end

-- Tip title name: the last plain name RenderBar cached, else the identity memo
-- (History.lua PlainNameFor) by the bar's GUID, which restores a source frozen
-- with a secret name, else the memo by the GUID the roster matcher resolved.
-- Plain or nil: a secret name reaches the header only by SetTipHeader's
-- passthrough.
local function TipHeaderName(self, bar, resolvedGUID)
    local nm = bar._cachedName
    if not nm and self.PlainNameFor then
        nm = self:PlainNameFor(bar._sourceGUID)
        if not nm and resolvedGUID then
            nm = self:PlainNameFor(resolvedGUID)
        end
    end
    return nm
end

-- "<name> <view label>". With no plain name, the bar's own name text is passed
-- through: SetFormattedText accepts a secret argument, and the text is never
-- compared or measured here. No name at all leaves the label alone.
local function SetTipHeader(self, bar, label, resolvedGUID, face, size, outline)
    local nm = TipHeaderName(self, bar, resolvedGUID)
    if nm then
        _tip.header:SetFormattedText("%s %s", nm, label)
    else
        local shown = bar.row and bar.row.name and bar.row.name:GetText()
        if issecretvalue(shown) or (type(shown) == "string" and shown ~= "") then
            _tip.header:SetFormattedText("%s %s", shown, label)
        else
            _tip.header:SetText(label)
        end
    end
    -- Class-tint the title (bar._classFilename is NeverSecret). White fallback for
    -- an unknown/enemy class so the centered title is always legible.
    local chc = bar._classFilename and RAID_CLASS_COLORS[bar._classFilename]
    if chc then _tip.header:SetTextColor(chc.r, chc.g, chc.b) else _tip.header:SetTextColor(1, 1, 1) end
    -- Re-apply the live font: a hover before the first ReapplyBarVisuals still
    -- wants current fonts.
    KE:ApplyFontToText(_tip.header, face, size, outline)
end

-- Put the tip into a MESSAGE state and size it for the message alone. Four
-- separate paths raise one -- the eligibility gate at the top of PopulateHoverTip,
-- a stored pull that kept no detail, a fetch that could not legally substitute an
-- identity partway down, and a death recap the client would not let us read -- and
-- all four must leave the same tip behind. One of them used to only raise the message, so a tip already carrying
-- rows, column headers and a Targets block kept all of it under a three-line frame.
--
-- Everything a data render can turn on is turned off here. PopulateHoverTip set
-- the header before any branch.
--
-- msg defaults to the in-combat refusal, which is what two of the four callers want.
local function ShowTipRefusal(headerH, size, msg)
    for i = 1, HOVER_TIP_ROWS do _tip.rows[i].row:Hide() end
    if _tip.colHdr then
        _tip.colHdr.spell:Hide(); _tip.colHdr.amount:Hide(); _tip.colHdr.dps:Hide(); _tip.colHdr.pct:Hide()
    end
    HideTipTargets()
    _tip.msg:SetText(msg or REFUSAL_MSG)
    _tip.msg:Show()
    -- header + the two-line gray message; generous fixed height (no row math).
    _tip:SetHeight(headerH + TIP_PAD + (size or 12) * 3)
    return true
end

-- Fill the tip from a bar's stashed source identity (set by RenderBar). Returns
-- true if it has content to show, false if it should stay hidden. Mirrors the
-- secret contract of RenderBreakdown / RenderDeathRecap exactly -- which now
-- includes an in-combat case: the player's own row renders real data from raw
-- secret amounts, and every other row and view takes ShowTipRefusal.
-- isInitial: forwarded from DM:ShowHoverTip, true only on the enter handler. Used
-- by the recap skip below, which must never suppress a FIRST paint.
function DM:PopulateHoverTip(W, bar, isInitial)
    self:EnsureHoverTip()
    local prevPaintedRecapID = _tipPaintedRecapID
    _tipPaintedRecapID = nil
    local face = self.db and self.db.FontFace
    local size = TipFontSize(self.db and self.db.FontSize)
    local outline = self.db and self.db.FontOutline
    local headerH = TIP_PAD * 2 + (size or 12)

    -- The meter type is resolved HERE, above the refusal branch, because the branch
    -- now needs it: the eligibility rule depends on which view is showing, and the
    -- EFFECTIVE view is not cfg.MeterType while an override is active. This
    -- resolution used to sit below the branch; it moved rather than being duplicated.
    local cfg = self:ResolveWindowConfig(W.idx)
    if not cfg then return false end
    local meterType = self:EffectiveMeterType(W.idx, cfg)
    if meterType == DM.THREAT_TYPE then return false end
    local isDeaths = (meterType == Enum.DamageMeterType.Deaths)
    local isEnemyTaken = (meterType == Enum.DamageMeterType.EnemyDamageTaken)
    local ownRow = DM.PlainOwnRow(bar._isLocalPlayer)
    -- The tip widens with the click because they share one gate; admitting a
    -- click while refusing a hover on the same bar would be inconsistent.
    -- No InvalidateRosterIndex here: a hover opens nothing, so answering from
    -- this tick's walk is enough.
    local tipResolvedGUID
    if not ownRow and meterType ~= Enum.DamageMeterType.Deaths and DM.DetailCombatActive() then
        tipResolvedGUID = self:ResolveAllyGUID(W, bar._classFilename, bar._specIconID,
            W._classRowCounts and W._classRowCounts[bar._classFilename],
            W._classSpecRowCounts and W._classSpecRowCounts[bar._classFilename],
            self:IsLiveOverall(W, cfg))
    end

    -- Set before any branch so every message path carries it too: the tip is a
    -- shared singleton and would otherwise keep the previous bar's title.
    SetTipHeader(self, bar, self:FormatWindowLabel(meterType, cfg.SessionType), tipResolvedGUID,
        face, size, outline)

    -- REFUSED: another player's row in combat, or a view whose renderer cannot
    -- survive secret values.
    if not self:DetailEligible(bar._isLocalPlayer, meterType, tipResolvedGUID) then
        return ShowTipRefusal(headerH, size)
    end
    -- Deaths reads the recap by id and never needs per-source detail.
    if not isDeaths and self.HistoryDetailDropped
        and self:HistoryDetailDropped(self:EffectiveSessionID(W)) then
        return ShowTipRefusal(headerH, size, DETAIL_NOT_KEPT_MSG)
    end
    _tip.msg:Hide()

    -- Tip rows run ~2px shorter than the configured bar height so the quick-peek packs
    -- the now-15 rows (+ Targets) densely.
    -- Clamped to a sane floor; stride keeps the configured inter-row spacing.
    local barH = math_max(8, (W._snapHeight or 16) - 2)
    local stride = barH + (W._snapSpacing or 2)
    local shown = 0

    -- The column-header row (Spell · Amount · DPS · %) is shown only for the
    -- breakdown path; the Deaths recap keeps its single value column. bodyTop pushes the
    -- data rows down past the column header in the breakdown path (0 for recap).
    local bodyTop = 0
    -- Targets sub-section extra height (0 unless a DamageDone breakdown renders it).
    local tgtExtraH = 0

    if isDeaths then
        -- Recap path: no column header, no Targets sub-section; data rows start right
        -- under the source header.
        if _tip.colHdr then
            _tip.colHdr.spell:Hide(); _tip.colHdr.amount:Hide(); _tip.colHdr.dps:Hide(); _tip.colHdr.pct:Hide()
        end
        HideTipTargets()
        -- Top recap events (oldest-first) for this death; nil -> nothing to show.
        -- Each repopulate fetches and reverses the whole event array. The poll only
        -- repopulates on a data-change signal rather than every tick, so this is
        -- defense in depth rather than a per-tick saving -- but a recap is immutable
        -- once the death has happened, so a cursor held on one row never needs one.
        -- COMBAT only: out of combat the repaint still runs, because nothing documents
        -- a recap as final and freezing a partial one would be a regression. The recap
        -- id is NeverSecret, so comparing it is safe.
        -- NEVER on isInitial: an entering hover always paints, so the tip can never be
        -- shown carrying whatever the last hover left in the shared rows.
        if not isInitial and DM.DetailCombatActive and DM.DetailCombatActive()
            and prevPaintedRecapID ~= nil and prevPaintedRecapID == bar._deathRecapID then
            _tipPaintedRecapID = prevPaintedRecapID
            return true
        end
        local events, sinkMax, plainMax = self:GetDeathRecap(bar._deathRecapID)
        if not events then
            -- An UNREADABLE recap shows the message; a genuinely absent one keeps
            -- today's behavior of leaving the tip hidden. A hover that silently does
            -- nothing in combat reads as a broken feature, which is why the two are
            -- not treated alike here. Raising the message alone is NOT enough: this
            -- returns before the common tail, so the rows and header the previous
            -- hover left behind have to be cleared the same way every other message
            -- path clears them.
            if sinkMax == DM.RECAP_UNREADABLE then
                return ShowTipRefusal(headerH, size, RECAP_UNREADABLE_MSG)
            end
            return false
        end
        local deathTime = events[#events] and events[#events].timestamp
        local first, count = DM.RecapWindow(#events, HOVER_TIP_ROWS)
        for i = 1, HOVER_TIP_ROWS do
            local tr = _tip.rows[i]
            local row = tr.row
            if i <= count then
                local ev = events[first + i - 1]
                row:ClearAllPoints()
                local yOff = -(headerH + bodyTop + (i - 1) * stride)
                row:SetPoint("TOPLEFT", _tip, "TOPLEFT", TIP_PAD, yOff)
                row:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", -TIP_PAD, yOff)
                row:SetHeight(barH)

                row.label:ClearAllPoints()
                row.label:SetPoint("LEFT", row.iconFrame, "RIGHT", 3, 0)
                -- Recap value is verbose ("-75.0K (overkill) (53%)") and uses the FULL right
                -- edge (no Amount/DPS/% columns): pin row.value to -TIP_PAD, and stop the
                -- label at its LEFT so a long "(Source)" suffix ellipsizes rather than
                -- overlapping. This anchor is the tip's alone -- the panel has no columns
                -- to work around -- which is why anchoring stays out of the shared row body.
                row.value:ClearAllPoints()
                row.value:SetPoint("RIGHT", row.fill, "RIGHT", -TIP_PAD, 0)
                row.label:SetPoint("RIGHT", row.value, "LEFT", -3, 0)

                RenderRecapRow(self, row, ev, i, count, barH, sinkMax, plainMax, deathTime)

                -- Recap keeps a single value column: the breakdown's DPS/% columns are empty.
                if row.dps then row.dps:SetText("") end
                if row.pct then row.pct:SetText("") end

                if not row:IsShown() then row:Show() end
                shown = shown + 1
            else
                if row:IsShown() then row:Hide() end
            end
        end
        -- Painted, so the next poll tick can skip. Only a successful paint records;
        -- the refusal and no-recap returns above leave it nil deliberately, since a
        -- message is not a recap and re-asking is how it recovers.
        _tipPaintedRecapID = bar._deathRecapID
    elseif isEnemyTaken then
        -- Enemy Damage Taken: per-player "who damaged this enemy" breakdown -- the enemy's
        -- combatSpells don't resolve to player-spell names. Same column layout as the spell
        -- breakdown, but the Spell header reads "Player" and there is no Targets sub-section.
        -- See AggregateEnemyPlayers / DM:RenderEnemyBreakdown (the click-inline twin).
        HideTipTargets()
        local tipSessionID = self:EffectiveSessionID(W)
        local src = self:GetSource(cfg.SessionType, meterType, bar._sourceGUID, bar._sourceCreatureID, tipSessionID)
        local players = AggregateEnemyPlayers(src)
        if not players then return false end

        -- Column-header row (Player · Amount · DPS · %); same anchors as the spell breakdown.
        bodyTop = math_max(TIP_COL_HDR_H, (size or 12) + 2)
        if _tip.colHdr then
            local hdrY = -(headerH)
            _tip.colHdr.spell:ClearAllPoints()
            _tip.colHdr.spell:SetPoint("TOPLEFT", _tip, "TOPLEFT", TIP_PAD, hdrY)
            _tip.colHdr.amount:ClearAllPoints()
            _tip.colHdr.amount:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", TIP_AMT_X, hdrY)
            _tip.colHdr.spell:SetPoint("TOPRIGHT", _tip.colHdr.amount, "TOPLEFT", -3, 0)
            _tip.colHdr.dps:ClearAllPoints()
            _tip.colHdr.dps:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", TIP_DPS_X, hdrY)
            _tip.colHdr.pct:ClearAllPoints()
            _tip.colHdr.pct:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", TIP_PCT_X, hdrY)
            _tip.colHdr.spell:SetText("Player")
            _tip.colHdr.spell:Show(); _tip.colHdr.amount:Show(); _tip.colHdr.dps:Show(); _tip.colHdr.pct:Show()
        end

        -- % denominator: the enemy's whole damage-taken (guard defensively); fill max is the
        -- top attacker's total so the leading bar reads full-width.
        local total = src and src.totalAmount
        if not canaccessvalue(total) or type(total) ~= "number" then total = 0 end
        local maxAmount = players[1].total
        if not (maxAmount and maxAmount > 0) then maxAmount = 1 end
        local count = math_min(#players, HOVER_TIP_ROWS)

        for i = 1, HOVER_TIP_ROWS do
            local tr = _tip.rows[i]
            local row = tr.row
            if i <= count then
                local p = players[i]
                row:ClearAllPoints()
                local yOff = -(headerH + bodyTop + (i - 1) * stride)
                row:SetPoint("TOPLEFT", _tip, "TOPLEFT", TIP_PAD, yOff)
                row:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", -TIP_PAD, yOff)
                row:SetHeight(barH)

                -- Spec icon (secret on Forever); hidden frame on absence.
                local iconShown = false
                local specIcon = p.specIcon
                if DM.KnownSpec(specIcon) then
                    row.icon:SetTexture(specIcon)
                    KE:ApplyIconZoom(row.icon)
                    row.iconFrame:SetSize(barH, barH)
                    row.iconFrame:Show()
                    iconShown = true
                end
                if not iconShown then row.iconFrame:Hide() end

                -- Restore the aligned numeric columns (the recap branch re-anchors row.value
                -- to the full right edge) so an enemy tip after a recap tip lays out correctly.
                row.value:ClearAllPoints()
                row.value:SetPoint("RIGHT", row.fill, "RIGHT", TIP_AMT_X, 0)
                row.dps:ClearAllPoints()
                row.dps:SetPoint("RIGHT", row.fill, "RIGHT", TIP_DPS_X, 0)
                row.pct:ClearAllPoints()
                row.pct:SetPoint("RIGHT", row.fill, "RIGHT", TIP_PCT_X, 0)

                row.label:ClearAllPoints()
                if iconShown then
                    row.label:SetPoint("LEFT", row.iconFrame, "RIGHT", 3, 0)
                else
                    row.label:SetPoint("LEFT", row.fill, "LEFT", 3, 0)
                end
                row.label:SetPoint("RIGHT", row.value, "LEFT", -3, 0)

                row.fill:SetMinMaxValues(0, maxAmount)
                row.fill:SetValue(p.total)
                local cc = p.class and RAID_CLASS_COLORS[p.class]
                if cc then row.fill:SetStatusBarColor(cc.r, cc.g, cc.b)
                else row.fill:SetStatusBarColor(DETAIL_BAR_COLOR[1], DETAIL_BAR_COLOR[2], DETAIL_BAR_COLOR[3]) end

                -- Display-point nickname (parity with the main bars; Window.lua
                -- LookupNickname, runtime-resolved). p.name is plain by construction
                -- (AggregateEnemyPlayers guards it) -- the helper's contract.
                local shownName = (self.LookupNickname and self:LookupNickname(p.name))
                    or StripRealmName(self.db, p.name)
                row.label:SetText(shownName or "Unknown")

                -- Amount / DPS / % columns. p.total and p.dps are plain numbers by
                -- construction (AggregateEnemyPlayers sanitizes each addend); total guarded above.
                local amtStr = (self.FormatBarValue and select(1, self.FormatBarValue(p.total, nil, false))) or ""
                row.value:SetText(amtStr)
                local dpsStr = (self.FormatBarValue and select(1, self.FormatBarValue(p.dps, nil, false))) or ""
                row.dps:SetText(dpsStr)
                if total > 0 then
                    row.pct:SetText(format("%.1f%%", (p.total / total) * 100))
                else
                    row.pct:SetText("")
                end

                if not row:IsShown() then row:Show() end
                shown = shown + 1
            else
                if row:IsShown() then row:Hide() end
            end
        end
    else
        -- Top breakdown spells for this source (honor a pinned historical session and
        -- the Current-empty fallback -- the same segment the bars are rendering).
        local tipSessionID = self:EffectiveSessionID(W)
        local src, refused = self:GetSource(cfg.SessionType, meterType, bar._sourceGUID, bar._sourceCreatureID, tipSessionID, ownRow, tipResolvedGUID)
        -- A refused fetch is not an empty one: show the refusal rather than an
        -- empty tip, matching the click path.
        if refused then
            return ShowTipRefusal(headerH, size)
        end
        -- List + fill max together (parity with the click-inline breakdown, and
        -- the same function so the two can never diverge). See SelectSpellList.
        local spells, maxAmount = SelectSpellList(src)
        if not spells then return false end

        -- Breakdown path: show the column-header row and push the data rows down past it.
        -- Reserve scales with the now-larger (size-1) white headers so big fonts can't overlap row 1.
        bodyTop = math_max(TIP_COL_HDR_H, (size or 12) + 2)
        -- Fill max came from SelectSpellList with the list; percent basis stays
        -- the source's whole total, and is unavailable while it is secret.
        local canPercent = src.totalAmount and canaccessvalue(src.totalAmount) and type(src.totalAmount) == "number"
        -- The shown columns take the right-edge slots in order, so a dropped column
        -- closes up and the spell name gains the width. % shows only while the
        -- total can be read (in combat the own row's total is secret); DPS only on
        -- rate types, since a rate on a count (Interrupts / Dispels) is noise.
        local isRate = (self.RATE_METER_TYPES and self.RATE_METER_TYPES[meterType]) == true
        local dpsX = canPercent and TIP_DPS_X or TIP_PCT_X
        local amtX = dpsX
        if isRate then amtX = canPercent and TIP_AMT_X or TIP_DPS_X end
        if _tip.colHdr then
            local hdrY = -(headerH)
            _tip.colHdr.spell:ClearAllPoints()
            _tip.colHdr.spell:SetPoint("TOPLEFT", _tip, "TOPLEFT", TIP_PAD, hdrY)
            _tip.colHdr.amount:ClearAllPoints()
            _tip.colHdr.amount:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", amtX, hdrY)
            -- Re-apply the Spell label's right-stop (ClearAllPoints above dropped the
            -- build-time TOPRIGHT) so it stays bounded by the Amount column's left edge.
            _tip.colHdr.spell:SetPoint("TOPRIGHT", _tip.colHdr.amount, "TOPLEFT", -3, 0)
            _tip.colHdr.dps:ClearAllPoints()
            _tip.colHdr.dps:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", dpsX, hdrY)
            _tip.colHdr.pct:ClearAllPoints()
            _tip.colHdr.pct:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", TIP_PCT_X, hdrY)
            -- Reset the Spell label (the EnemyDamageTaken branch retitles it "Player").
            _tip.colHdr.spell:SetText("Spell")
            _tip.colHdr.spell:Show(); _tip.colHdr.amount:Show()
            if isRate then _tip.colHdr.dps:Show() else _tip.colHdr.dps:Hide() end
            if canPercent then _tip.colHdr.pct:Show() else _tip.colHdr.pct:Hide() end
        end

        local total = src.totalAmount
        if not canaccessvalue(total) or type(total) ~= "number" then total = 0 end
        local count = math_min(#spells, HOVER_TIP_ROWS)

        for i = 1, HOVER_TIP_ROWS do
            local tr = _tip.rows[i]
            local row = tr.row
            if i <= count then
                local spell = spells[i]
                row:ClearAllPoints()
                local yOff = -(headerH + bodyTop + (i - 1) * stride)
                row:SetPoint("TOPLEFT", _tip, "TOPLEFT", TIP_PAD, yOff)
                row:SetPoint("TOPRIGHT", _tip, "TOPRIGHT", -TIP_PAD, yOff)
                row:SetHeight(barH)

                -- Icon: merged-row override (auto-attack -> melee glyph, not the equipped
                -- weapon) wins; else from spellID (safe OOC). pcall; nothing -> hidden icon.
                local iconShown = false
                local spID = spell.spellID
                local tex = spell.iconOverride
                if not tex and spID and C_Spell and C_Spell.GetSpellTexture then
                    local okT, t = pcall(C_Spell.GetSpellTexture, spID)
                    if okT then tex = t end
                end
                if tex then
                    row.icon:SetTexture(tex)
                    KE:ApplyIconZoom(row.icon)
                    row.iconFrame:SetSize(barH, barH)
                    row.iconFrame:Show()
                    iconShown = true
                end
                if not iconShown then row.iconFrame:Hide() end

                -- Per-path column anchors. The row pool is shared with the recap branch,
                -- which re-anchors row.value to the full right edge (-TIP_PAD); re-pin the
                -- numeric columns here so a breakdown render after a recap render
                -- restores the aligned-column layout. The slots match the column header.
                row.value:ClearAllPoints()
                row.value:SetPoint("RIGHT", row.fill, "RIGHT", amtX, 0)
                row.dps:ClearAllPoints()
                row.dps:SetPoint("RIGHT", row.fill, "RIGHT", dpsX, 0)
                row.pct:ClearAllPoints()
                row.pct:SetPoint("RIGHT", row.fill, "RIGHT", TIP_PCT_X, 0)

                row.label:ClearAllPoints()
                if iconShown then
                    row.label:SetPoint("LEFT", row.iconFrame, "RIGHT", 3, 0)
                else
                    row.label:SetPoint("LEFT", row.fill, "LEFT", 3, 0)
                end
                row.label:SetPoint("RIGHT", row.value, "LEFT", -3, 0)

                -- Sanitize the per-spell amount before any Lua math/format (parity
                -- with RenderBreakdown); raw amount still feeds SetValue.
                local amt = spell.totalAmount
                local amtPlain = amt
                if issecretvalue(amt) or type(amt) ~= "number" then amtPlain = 0 end

                row.fill:SetMinMaxValues(0, maxAmount or 1)
                row.fill:SetValue(amt or 0)
                -- Fill: neutral gray (DETAIL_BAR_COLOR) -- see constant note.
                row.fill:SetStatusBarColor(DETAIL_BAR_COLOR[1], DETAIL_BAR_COLOR[2], DETAIL_BAR_COLOR[3])

                -- A secret name is kept and displayed, exactly as the click-inline
                -- breakdown does. Fixing one renderer and not the other would leave
                -- the tip and the panel naming the same spell differently.
                local nm
                if spID then
                    local ok, sn = pcall(C_Spell.GetSpellName, spID)
                    if ok and sn then nm = sn end
                end
                row.label:SetText(nm or spell.creatureName or "Unknown")

                -- Columns: Amount, DPS, %. The two value columns take the
                -- RAW figures -- FormatBarValue is AllowedWhenTainted end to end, and
                -- feeding either one the sanitized copy would print 0 in combat. Only
                -- the % column below runs plain-Lua arithmetic, on the sanitized copy.
                local amtStr = (self.FormatBarValue and select(1, self.FormatBarValue(amt, nil, false))) or ""
                row.value:SetText(amtStr)

                -- DPS column: raw per-second value, same treatment as the amount. A
                -- real damage figure beside a DPS of 0 reads as a bug, so the two
                -- columns have to agree about whether they can show the truth. Count
                -- types (isRate false) leave the column empty -- a rate on a count is
                -- noise.
                if isRate then
                    local dpsStr = (self.FormatBarValue and select(1, self.FormatBarValue(spell.amountPerSecond, nil, false))) or ""
                    row.dps:SetText(dpsStr)
                else
                    row.dps:SetText("")
                end

                -- % column: share of this source's total (gated on canPercent; arithmetic
                -- runs on the sanitized amtPlain / guarded total only).
                if canPercent and total > 0 then
                    row.pct:SetText(format("%.1f%%", (amtPlain / total) * 100))
                else
                    row.pct:SetText("")
                end

                if not row:IsShown() then row:Show() end
                shown = shown + 1
            else
                if row:IsShown() then row:Hide() end
            end
        end

        -- Targets sub-section: DamageDone only. Renders below the spell rows; returns the
        -- extra height it consumed (0 / hides itself when there are no targets). For any
        -- other breakdown meter type (HealingDone, etc.) the section stays hidden.
        -- Targets is refused in combat, and this guard is NEW. The section builds
        -- itself by cross-referencing and comparing amounts ACROSS sources, which
        -- secret values cannot survive. It was safe until now only because the whole
        -- hover path refused in combat; admitting the own row above removes that
        -- cover, so the combat test has to be here explicitly.
        if shown > 0 and not (DM.DetailCombatActive and DM.DetailCombatActive()) and meterType == Enum.DamageMeterType.DamageDone then
            local topY = -(headerH + bodyTop + shown * stride)
            tgtExtraH = RenderTipTargets(self, bar, cfg, tipSessionID, topY, stride, barH)
        else
            HideTipTargets()
        end
    end

    if shown == 0 then HideTipTargets(); return false end
    -- bodyTop reserves the column-header band (breakdown path; 0 for the recap path);
    -- tgtExtraH reserves the Targets sub-section (DamageDone breakdown only, else 0).
    _tip:SetHeight(headerH + bodyTop + TIP_PAD + shown * stride + tgtExtraH)
    return true
end

-- Show the tip for a hovered bar. Suppressed when the click-inline panel is open,
-- when disabled via DB, or for an empty/placeholder row. On success it pins the
-- active bar + starts the live poll; otherwise it hides.
-- isInitial: true only from the OnEnter handler. The anchor (ClearAllPoints/SetPoint)
-- is set ONCE on initial hover -- bar.row is stationary and HoverTooltipAnchor only
-- changes via the GUI, so the 4 Hz poll (isInitial nil/false) skips the anchor block
-- to avoid spurious layout invalidation for the whole hover duration.
function DM:ShowHoverTip(W, bar, isInitial)
    if not W or not bar then return end
    if self.db and self.db.HoverTooltip == false then return end       -- DB toggle
    if W._detailOpen then return end                                    -- click-inline open: suppress
    if not (bar._sourceGUID or bar._sourceCreatureID or bar._deathRecapID) then return end  -- empty/placeholder row

    if self:PopulateHoverTip(W, bar, isInitial) then
        if isInitial then
            -- Smart positioning. Modes: smart | bar | left | right | center.
            -- "smart" places the tip on the meter's OPEN side (away from the nearer screen
            -- edge), re-evaluated each initial hover so a moved/redocked meter picks the
            -- right side next time. SetClampedToScreen (set in EnsureHoverTip) is the
            -- backstop. left/right anchor to W.frame; bar anchors above the hovered bar.
            local mode = (self.db and self.db.HoverTooltipAnchor) or "smart"
            _tip:ClearAllPoints()
            if mode == "center" then
                _tip:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
            elseif mode == "bar" then
                _tip:SetPoint("BOTTOMLEFT", bar.row, "TOPLEFT", 0, 2)
            else
                local side = mode
                if mode == "smart" then
                    local cx = (W.frame:GetLeft() or 0) + (W.frame:GetWidth() or 0) / 2
                    side = (cx > (UIParent:GetWidth() or 0) / 2) and "left" or "right"
                end
                -- +1 y nudges the tip's top edge up 1px to line up flush with the
                -- window's top border.
                if side == "left" then
                    _tip:SetPoint("TOPRIGHT", W.frame, "TOPLEFT", -4, 1)
                else
                    _tip:SetPoint("TOPLEFT", W.frame, "TOPRIGHT", 4, 1)
                end
            end
        end
        _tip:Show()
        _tipActiveBar = bar
        if not _tipPoll then
            _tipPoll = CreateFrame("Frame")
            _tipPoll:Hide()
            _tipPoll:SetScript("OnUpdate", TipPollOnUpdate)
        end
        _tipPollAccum = 0
        _tipPoll:Show()
    else
        self:HideHoverTip()
    end
end

-- Hide the tip + stop the poll. Cheap; safe to call when nothing is shown.
function DM:HideHoverTip()
    _tipActiveBar = nil
    if _tipPoll then _tipPoll:Hide() end
    if _tip then _tip:Hide() end
end

-- Re-apply font + statusbar texture to the shared tip after a live GUI font/texture
-- change (called from ReapplyBarVisuals). No-op until the tip has been built. The tip
-- is a module-level singleton, so this is window-agnostic -- ReapplyBarVisuals runs
-- per window, but the tip only needs one pass; the redundant calls are cheap setters.
function DM:ReapplyHoverTipVisuals()
    if not _tip then return end
    local db = self.db
    local face = db and db.FontFace
    local size = TipFontSize(db and db.FontSize)
    local outline = db and db.FontOutline
    local texPath = KE:GetStatusbarPath(db and db.StatusBarTexture or "KitnUI")

    KE:ApplyFontToText(_tip.header, face, size, outline)
    if _tip.msg then KE:ApplyFontToText(_tip.msg, face, size, outline) end
    -- The column-header labels track the data font (white, one notch below data).
    if _tip.colHdr then
        local colSize = math.max(8, size - 1)
        KE:ApplyFontToText(_tip.colHdr.spell, face, colSize, outline)
        KE:ApplyFontToText(_tip.colHdr.amount, face, colSize, outline)
        KE:ApplyFontToText(_tip.colHdr.dps, face, colSize, outline)
        KE:ApplyFontToText(_tip.colHdr.pct, face, colSize, outline)
    end
    if _tip.rows then
        for i = 1, HOVER_TIP_ROWS do
            local tr = _tip.rows[i]
            if tr and tr.row then
                tr.row.fill:SetStatusBarTexture(texPath)
                KE:ApplyFontToText(tr.row.label, face, size, outline)
                KE:ApplyFontToText(tr.row.value, face, size, outline)
                -- Numeric columns (DPS / %).
                if tr.row.dps then KE:ApplyFontToText(tr.row.dps, face, size, outline) end
                if tr.row.pct then KE:ApplyFontToText(tr.row.pct, face, size, outline) end
            end
        end
    end
    -- Targets sub-section: label tracks the data font at the small size; rows
    -- track the data font + statusbar texture. Lazy-built, so guard on existence.
    if _tip.tgtLabel then
        local lblSize = math.max(8, size - 1)   -- match the white column headers
        KE:ApplyFontToText(_tip.tgtLabel, face, lblSize, outline)
        if _tip.tgtHdrAmount then
            KE:ApplyFontToText(_tip.tgtHdrAmount, face, lblSize, outline)
            KE:ApplyFontToText(_tip.tgtHdrDps, face, lblSize, outline)
            KE:ApplyFontToText(_tip.tgtHdrPct, face, lblSize, outline)
        end
    end
    if _tip.tgtRows then
        for ti = 1, TIP_TGT_ROWS do
            local tr = _tip.tgtRows[ti]
            if tr and tr.row then
                tr.row.fill:SetStatusBarTexture(texPath)
                KE:ApplyFontToText(tr.row.label, face, size, outline)
                KE:ApplyFontToText(tr.row.value, face, size, outline)
                if tr.row.dps then KE:ApplyFontToText(tr.row.dps, face, size, outline) end
                if tr.row.pct then KE:ApplyFontToText(tr.row.pct, face, size, outline) end
            end
        end
    end

    -- Re-sync the backdrop to the live DB color. The GUI backdrop callback replaces
    -- db.BackdropColor / db.BackdropBorderColor with fresh tables, so _backdropCfg's
    -- by-reference copies go stale; re-point them and re-apply so the tip chrome
    -- tracks GUI color changes without a /reload.
    if _tip._backdropCfg then
        _tip._backdropCfg.Color = (db and db.BackdropColor) or { 0.031, 0.031, 0.031, 0.95 }
        _tip._backdropCfg.BorderColor = (db and db.BackdropBorderColor) or { 0, 0, 0, 1 }
        KE:ApplyBackdrop(_tip, _tip._backdropCfg)
    end
end

-- Detach-when-idle live poll (KE OnUpdate detach-when-idle pattern). Only runs while
-- a bar is actively hovered; re-populates ~4 Hz so settling numbers stay live (OOC)
-- or the combat message stays put. Hides itself the instant the active bar is gone.
TipPollOnUpdate = function(self, elapsed)
    _tipPollAccum = _tipPollAccum + elapsed
    if _tipPollAccum < 0.25 then return end   -- ~4 Hz check is plenty for a hover peek
    _tipPollAccum = 0
    local bar = _tipActiveBar
    if not bar or not bar.win then self:Hide(); return end
    -- Throttle the EXPENSIVE re-populate (full GetSource rebuild + row fill) to genuine
    -- data-change signals: combat-state flips, post-combat session settles, and resets all
    -- set DM._hoverTipDirty (Core.lua). A static out-of-combat hover -- the common case --
    -- keeps the already-correct tip shown and skips the rebuild entirely (populate runs
    -- once per hover; the dirty flag adds back exactly the live refreshes that matter, e.g.
    -- numbers settling in the post-combat finalize window, or flipping to/from the in-combat
    -- "secret" message). The cheap hide-on-stale-bar check above still runs every tick.
    if not DM._hoverTipDirty then return end
    DM._hoverTipDirty = false
    DM:ShowHoverTip(bar.win, bar, false)      -- re-populate live / flip to/from the combat message; skip re-anchor
end

---------------------------------------------------------------------------------
-- Busted seam (dev/spec/dm_breakdown_spec.lua, dm_meter_names_spec.lua). The pure helpers
-- above are file-locals; expose them as statics on DM so the headless spec
-- tests the REAL bodies instead of a drifting mirror (same static-helper
-- pattern as MPT.FormatTime / MPT.ResolvePBFrom). Inert in-game: nothing in
-- the addon reads these keys — internal callers keep using the locals.
---------------------------------------------------------------------------------
DM.AggregateEnemyPlayers = AggregateEnemyPlayers
DM.AutoAttackName = AutoAttackName
DM.MergeSpellsByName = MergeSpellsByName
DM.TipHeaderName = TipHeaderName
DM.DetailRowMetrics = DetailRowMetrics
DM.RecapSourceSuffix = RecapSourceSuffix
