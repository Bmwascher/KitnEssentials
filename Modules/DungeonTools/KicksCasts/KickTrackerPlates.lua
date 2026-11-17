-- ╔══════════════════════════════════════════════════════════╗
-- ║  KickTrackerPlates.lua                                   ║
-- ║  Module: Interrupt Tracker                               ║
-- ║  Purpose: kick icons on enemy nameplates, in one row per ║
-- ║           plate beside the nameplate.                    ║
-- ╚══════════════════════════════════════════════════════════╝
-- Plain values drive every Lua decision. Meter totals and raid marker
-- indexes only ever reach SetMinMaxValues and SetValue on hidden status bars
-- (gates) whose fill edges move clips over the icons; nothing is read back
-- from a gate, clip, icon or plate (outside the DEBUG_KTP traces), and no
-- geometry is measured. A row's head hangs from the game's nameplate alone,
-- and each element sits at a fixed slot on the head that Lua computes from
-- plain values. No element hangs from another, so no frame of a row is
-- anchored through more than two status bar fills
-- (dev/spec/lint/kick_row_anchors_spec.lua).

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@type KickTracker
local KT = KitnEssentials:GetModule("KickTracker")

local CreateFrame = CreateFrame
local UIParent = UIParent
local C_NamePlate = C_NamePlate
local C_Timer = C_Timer
local C_Spell = C_Spell
local C_ClassColor = C_ClassColor
local C_CVar = C_CVar
local C_AddOns = C_AddOns
local tonumber = tonumber
local GetTime = GetTime
local UnitExists = UnitExists
local UnitIsUnit = UnitIsUnit
local UnitCanAttack = UnitCanAttack
local UnitClass = UnitClass
local GetSpecializationInfoForSpecID = GetSpecializationInfoForSpecID
local GetRaidTargetIndex = GetRaidTargetIndex
local issecretvalue = issecretvalue
local pcall = pcall
local pairs = pairs
local type = type
local wipe = wipe
local table_remove = table.remove
local table_sort = table.sort
local FA = KE.FocusAnnounce

local WHITE = "Interface\\Buttons\\WHITE8X8"
local ICON_CROP = 0.08
local LIFT_LEVEL = 10
local PLATE_TOP = 1000    -- frame levels above the nameplate in the off position
local GATE_SPAN = 100     -- counts up to this many move a gate's fill a whole span
local SAMPLE_CD = 30
local GHOST_CELLS = 4     -- a ghost's cells; the player is never one
local CELL_LEVELS = 4     -- frame levels one ghost cell takes
local BASE_SLACK = 0.1    -- a read this much before a kick still serves as its baseline
local RAIL_SPAN = 8       -- marker indexes of fill travel on either side of a lane's marker
local READY_SLACK = 0.05  -- a relayout this long after a cooldown's end finds it over
local MAX_PLATES = 40
local TICK = 0.2          -- seconds between the rail driver's passes

local PLATE_UNITS = {}
for i = 1, MAX_PLATES do PLATE_UNITS[i] = "nameplate" .. i end

-- Flip true to trace rails, teammate icon fates (KT:PlatesIconFate,
-- KT:FeedCounts) and lane holds (HoldLane).
local DEBUG_KTP = false

local function dbgval(v)
    return issecretvalue(v) and "<secret>" or tostring(v)
end

local function dbgguid(guid)
    return type(guid) == "string" and guid:sub(-8) or tostring(guid)
end

local P = {
    live = {},     -- [member GUID] = that kicker's live icon
    rows = {},     -- [nameplate token] = { head, tail, list, slots }
    waiting = {},  -- elements whose plate went, waiting for it to come back
    pending = {},  -- [member GUID] = the placement waiting its frame: { seq, open, unit, stamp, at, base, gen }
    epoch = {},    -- [nameplate token] = moved each time that plate goes
    dirty = {},    -- [nameplate token] = true while its row waits for the next layout pass
    free = { live = {}, row = {} },
    samples = {},
    gen = 0,       -- moved by every reset; one-frame callbacks check it
}
KT.plateState = P
P.ghosts = {}       -- live ghosts, oldest first
P.free.ghost = {}
P.packet = { units = {}, before = {}, after = {} }  -- the last update's gate totals, until the next read
P.packetT = -1
P.rails = {}        -- [nameplate token] = rail
P.kickers = {}      -- members with a kick row and a marker: { guid, unit, marker }
P.free.rail = {}
P.railCount = 0
P.laneOf = {}       -- [member GUID] = their index in P.kickers
P.liveHidden = {}   -- [member GUID] = true while their live icon sits on a plate, or a release holds their lane
P.holdSeq = {}      -- [member GUID] = moved by each lane hold and each placement; a hold's timer checks it
P.laneCounts = {}   -- KT.LaneSlots' scratch counts
P.stale = {}        -- teammates a read releases, collected while it feeds
P.styleGen = 0      -- moved by every restyle; a rail or lane icon stamped older restyles
P.kickGen = 0       -- moved by every kicker list rebuild
P.railAcc = 0       -- the rail driver's elapsed accumulator
KT.markerOf = {}    -- [member GUID] = their announced marker, 1 to 8

-- A plate's lifetime: a kick seen on it carries this, so a placement whose
-- plate went (and whose token may now be another mob's) takes nothing.
function KT:PlateStamp(unit)
    return P.epoch[unit] or 0
end

---------------------------------------------------------------------------------
-- Units and hosts
---------------------------------------------------------------------------------
-- Only an answer read plainly as friendly refuses (KT.RefusesInterruptUnit).
local function IsHostile(unit)
    local ok, attack = pcall(UnitCanAttack, "player", unit)
    return not KT.RefusesInterruptUnit(ok, attack, issecretvalue(attack))
end

-- Plain true only: a secret or failed answer is no match.
local function IsTarget(unit)
    local ok, same = pcall(UnitIsUnit, "target", unit)
    return ok and not issecretvalue(same) and same == true
end

local function TargetPlate()
    if not UnitExists("target") then return nil end
    for i = 1, MAX_PLATES do
        local unit = PLATE_UNITS[i]
        if C_NamePlate.GetNamePlateForUnit(unit) and IsTarget(unit) then return unit end
    end
    return nil
end

-- EllesmereUI's own plate frame, which its target arrows are keyed on: read
-- only while its side-guest hook is registered (RegisterGuest), and only from
-- the layout pass, which runs in a one-frame callback, never from an event's
-- own stack. The resolver tests other addons' frames' shown state and
-- parents, which the client may return secret; an error or a secret result
-- gives no frame, and the arrows then place as beside a plate with no row.
local function EuiPlateOf(plate)
    if not P.guestOn then return nil end
    local ok, _, euiPlate = pcall(KE.ResolvePlateAnchor, KE, plate)
    if not ok or issecretvalue(euiPlate) then return nil end
    return euiPlate
end

-- On, the lift draws over every nameplate. Off, the element joins the
-- nameplate itself, so a plate that covers it hides it; a nameplate whose
-- level or strata reads secret or fails (KT.PlateRead) leaves it on the lift.
local function HostOf(unit)
    if KT.db.PlateAboveOverlap ~= false then return P.lift, "HIGH", LIFT_LEVEL end
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then return nil end
    local okLevel, rawLevel = pcall(plate.GetFrameLevel, plate)
    local okStrata, rawStrata = pcall(plate.GetFrameStrata, plate)
    local level = KT.PlateRead(okLevel, rawLevel, issecretvalue(rawLevel), "number")
    local strata = KT.PlateRead(okStrata, rawStrata, issecretvalue(rawStrata), "string")
    if not level or not strata then return P.lift, "HIGH", LIFT_LEVEL end
    return plate, strata, level + PLATE_TOP
end

local function EnsureLift()
    if P.lift then return end
    local lift = CreateFrame("Frame", nil, UIParent)
    lift:SetSize(1, 1)
    lift:SetPoint("CENTER")
    lift:SetFrameStrata("HIGH")
    lift:SetFrameLevel(LIFT_LEVEL)
    lift:EnableMouse(false)
    P.lift = lift
end

-- Read on activation, settings and UI_SCALE_CHANGED, never in a nameplate or
-- combat event.
local function ReadScale()
    P.uiScale = UIParent:GetEffectiveScale()
end

-- Sizes and gaps in UIParent units on any plate. Set only when the scale
-- read last differs from the one the frame took.
local function Scaled(frame)
    local scale = P.uiScale or 1
    if frame.keScale == scale then return end
    frame.keScale = scale
    frame:SetIgnoreParentScale(true)
    frame:SetScale(scale)
end

local function Level(frame, strata, level)
    frame:SetFrameStrata(strata)
    frame:SetFrameLevel(level)
end

---------------------------------------------------------------------------------
-- Slots
---------------------------------------------------------------------------------
-- inner: an element's edge nearest the plate; out: the row's direction, -1
-- leftward on Side LEFT, else 1 (TOP and BOTTOM grow right).
local function RowSides()
    if KT.db.PlateSide == "LEFT" then return "RIGHT", -1 end
    return "LEFT", 1
end

local function Pitch()
    return KT.db.PlateIconSize + KT.db.PlateSpacing
end

-- Slot s (1-based) on a row's head: inner edge to the head's inner edge,
-- s - 1 pitches out. Placed again only when the slot, the head or the style
-- moved.
local function Seat(frame, head, s)
    if frame.seatSlot == s and frame.seatHead == head and frame.seatGen == P.styleGen then return end
    frame.seatSlot, frame.seatHead, frame.seatGen = s, head, P.styleGen
    local inner, out = RowSides()
    frame:ClearAllPoints()
    frame:SetPoint(inner, head, inner, out * (s - 1) * Pitch(), 0)
end

-- Off every row: on the lift's center, its seat forgotten.
local function ParkAt(frame)
    frame.seatSlot, frame.seatHead, frame.seatGen = nil, nil, nil
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", P.lift, "CENTER", 0, 0)
end

---------------------------------------------------------------------------------
-- Gates
---------------------------------------------------------------------------------
-- A status bar drawing nothing, its fill unsnapped so the edge sits exactly
-- where the values put it. hidden: alpha 0, for a gate no icon descends from.
local function NewGate(parent, hidden)
    local gate = CreateFrame("StatusBar", nil, parent)
    gate:EnableMouse(false)
    gate:SetStatusBarTexture(WHITE)
    local fill = gate:GetStatusBarTexture()
    fill:SetVertexColor(0, 0, 0, 0)
    if fill.SetSnapToPixelGrid then
        fill:SetSnapToPixelGrid(false)
        fill:SetTexelSnappingBias(0)
    end
    if hidden then gate:SetAlpha(0) end
    gate:SetMinMaxValues(0, 1)
    gate:SetValue(1)
    return gate, fill
end

local function NewClip(parent)
    local clip = CreateFrame("Frame", nil, parent)
    clip:SetClipsChildren(true)
    clip:EnableMouse(false)
    return clip
end

-- How far a gate reaches past its cell on every side: the countdown can
-- spill past the icon by about twice its font size.
local function Margin()
    return 2 * KT.db.PlateTimerSize + 4
end

-- GATE_SPAN cells, each with its margins, wide; its right end just past the
-- cell's margin, so a count short by one leaves the cell outside the clip.
local function SizeGate(gate, about, cw)
    local m = Margin()
    gate:SetSize(GATE_SPAN * (cw + 2 * m + 4), cw + 2 * m)
    gate:ClearAllPoints()
    gate:SetPoint("RIGHT", about, "RIGHT", m + 2, 0)
end

-- Open while the fill is whole: the gate's left edge to the fill's right
-- edge, hung again after every feed.
local function HangWhole(clip, fill, gate)
    clip:ClearAllPoints()
    clip:SetPoint("TOPLEFT", gate, "TOPLEFT", 0, 0)
    clip:SetPoint("BOTTOMLEFT", gate, "BOTTOMLEFT", 0, 0)
    clip:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
    clip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
end

local function ResetWhole(gate, fill, clip)
    gate:SetMinMaxValues(0, 1)
    gate:SetValue(1)
    HangWhole(clip, fill, gate)
end

-- Open where the fill falls short: the fill's right edge to the gate's right
-- end, so the clip opens only once the count rose.
local function HangShort(clip, fill, gate)
    clip:ClearAllPoints()
    clip:SetPoint("TOPLEFT", fill, "TOPRIGHT", 0, 0)
    clip:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT", 0, 0)
    clip:SetPoint("TOPRIGHT", gate, "TOPRIGHT", 0, 0)
    clip:SetPoint("BOTTOMRIGHT", gate, "BOTTOMRIGHT", 0, 0)
end

-- The count at placing as the value, the latest as the maximum: whole until
-- the count rose. The range starts at -1: a count of 0 at both ends would be
-- an empty range, which draws no fill and so closes the clip.
local function FeedWhole(gate, fill, clip, base, cur)
    gate:SetMinMaxValues(-1, cur)
    gate:SetValue(base)
    HangWhole(clip, fill, gate)
end

-- A baseline from an older fight counts as 0: the counts restarted since.
local function Base(base, gen)
    if gen == KT.meterFight then return base end
    return 0
end

---------------------------------------------------------------------------------
-- Icons
---------------------------------------------------------------------------------
-- A plain frame, not a BackdropTemplate: a backdrop does arithmetic on a
-- width that is secret over a nameplate.
local function BuildIcon(parent)
    local icon = CreateFrame("Frame", nil, parent)
    icon:EnableMouse(false)
    icon.border = icon:CreateTexture(nil, "BACKGROUND")
    icon.border:SetAllPoints(icon)
    icon.border:SetColorTexture(0, 0, 0, 1)
    icon.art = icon:CreateTexture(nil, "ARTWORK")
    icon.art:SetAllPoints(icon)
    icon.art:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
    icon.cd = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
    icon.cd:SetAllPoints(icon.art)
    icon.cd:SetDrawEdge(false)
    icon.cd:EnableMouse(false)
    return icon
end

-- The bar's numbers (KT.FormatRemaining): whole seconds rounded down above 6,
-- tenths below. The game's own countdown rounds up, one second off the bar.
local countdownFormatter
local function CountdownFormatter()
    if not countdownFormatter then
        local rounding = Enum.NumericRuleFormatRounding
        countdownFormatter = C_StringUtil.CreateNumericRuleFormatter()
        countdownFormatter:SetBreakpoints({
            { threshold = 6, step = 1, rounding = rounding.Down, format = "%d" },
            { threshold = 0, step = 0.1, rounding = rounding.Nearest, format = "%.1f" },
        })
    end
    return countdownFormatter
end

local function StyleIcon(icon)
    local db = KT.db
    local px = KE:GetPixelSize()
    icon.art:ClearAllPoints()
    icon.art:SetPoint("TOPLEFT", icon, "TOPLEFT", px, -px)
    icon.art:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -px, px)
    icon.cd:SetDrawSwipe(db.PlateSwipe ~= false)
    icon.cd:SetHideCountdownNumbers(db.PlateShowTimer == false)
    icon.cd:SetCountdownFormatter(CountdownFormatter())
    KE:ApplyFontToText(icon.cd:GetCountdownFontString(), db.PlateFontFace, db.PlateTimerSize, db.PlateFontOutline)
end

-- The kick spell, or the spec or class icon; a spec or class not known
-- plainly falls back to the kick.
local function KickArt(member)
    local style = KT.db.PlateIconStyle
    if style == "spec" and type(member.specID) == "number" and member.specID > 0 then
        local ok, _, _, _, icon = pcall(GetSpecializationInfoForSpecID, member.specID)
        if ok and not issecretvalue(icon) and icon then return icon end
    elseif style == "class" and member.matchClass then
        return "Interface\\Icons\\ClassIcon_" .. member.matchClass
    end
    local data = member.interruptData
    local info = data and C_Spell.GetSpellInfo(data.id)
    return info and info.iconID or 134400
end

-- The class color only from a plain class; otherwise the border stays black.
local function PaintIcon(icon, member)
    icon.art:SetTexture(KickArt(member))
    local color = KT.db.PlateClassBorder ~= false and member.matchClass
        and C_ClassColor.GetClassColor(member.matchClass)
    if color then
        icon.border:SetColorTexture(color.r, color.g, color.b, 1)
    else
        icon.border:SetColorTexture(0, 0, 0, 1)
    end
end

local function PaintCooldown(icon, start, duration)
    if start and duration and duration > 0 then
        icon.cd:SetCooldown(start, duration)
    else
        icon.cd:Clear()
    end
end

---------------------------------------------------------------------------------
-- Live icons: one per kicker
---------------------------------------------------------------------------------
-- The icon fills the element, inside its count gate's clip. Every part has
-- its points from here on, so one released before its first layout goes
-- back to the pool placed.
local function BuildLive()
    local e = CreateFrame("Frame", nil, P.lift)
    e:EnableMouse(false)
    e:Hide()
    ParkAt(e)
    e.gate, e.fill = NewGate(e, true)
    SizeGate(e.gate, e, KT.db.PlateIconSize)
    e.clip = NewClip(e)
    HangWhole(e.clip, e.fill, e.gate)
    e.icon = BuildIcon(e.clip)
    e.icon:SetAllPoints(e)
    return e
end

local function StyleLive(e)
    local cw = KT.db.PlateIconSize
    e:SetSize(cw, cw)
    StyleIcon(e.icon)
    SizeGate(e.gate, e, cw)
    e.styleGen = P.styleGen
end

-- The count gate fed as it last was, or whole while never fed: then the icon
-- shows.
local function RefeedLive(e)
    if e.cCur ~= nil then
        FeedWhole(e.gate, e.fill, e.clip, Base(e.cBase, e.cGen), e.cCur)
    else
        ResetWhole(e.gate, e.fill, e.clip)
    end
end

local function LevelLive(e, strata, level)
    Level(e, strata, level)
    Level(e.gate, strata, level)
    Level(e.clip, strata, level + 1)
    Level(e.icon, strata, level + 2)
    Level(e.icon.cd, strata, level + 3)
end

local LEVEL = { live = LevelLive, sample = LevelLive }
local REFEED = { live = RefeedLive, sample = RefeedLive }

-- A kicker's live icon on a plate stands in for their lane on every rail.
-- Stamped with its host and the style: a move that changes neither attaches
-- nothing (KT:PutKickIcon). The row's layout shows it.
local function Attach(e, unit)
    local host, strata, level = HostOf(unit)
    if not host then return false end
    e:SetParent(host)
    Scaled(e)
    LEVEL[e.kind](e, strata, level)
    e.placedHost, e.placedGen, e.placedStrata, e.placedLevel = host, P.styleGen, strata, level
    e.unit = unit
    if e.kind == "live" then KT:RailsLiveHidden(e.guid, true) end
    return true
end

local function Park(e)
    e:Hide()
    e:SetParent(P.lift)
    ParkAt(e)
    e.unit = nil
    e.placedHost, e.placedGen, e.placedStrata, e.placedLevel = nil, nil, nil, nil
end

-- Kinds that wait for their mob's plate to come back, and how each is released.
local WAITS = { live = true }
local RELEASE = {
    live = function(e) KT:ReleaseLive(e.guid) end,
    sample = Park,
}

---------------------------------------------------------------------------------
-- Ghosts: the reveal on a plate for a kick nobody was named for
---------------------------------------------------------------------------------
-- One slot, and inside it one cell per teammate who could have kicked: their
-- icon inside two clips. The reveal clip hangs where its gate's fill (their
-- total before the update, of their total after it as the maximum) falls
-- short, so it opens only where the total rose. The count clip inside it
-- closes once they interrupted again. Later cells draw over earlier ones. A
-- ghost keeps its slot while it lasts, whatever its cells show.
local function BuildGhost()
    local g = CreateFrame("Frame", nil, P.lift)
    g:EnableMouse(false)
    g:Hide()
    ParkAt(g)
    g.kind = "ghost"
    g.cells = {}
    g.used = 0
    g.seq = 0
    return g
end

local function SizeCell(g, cell, cw)
    SizeGate(cell.gate, g, cw)
    SizeGate(cell.gateB, g, cw)
end

-- Sized and placed now: a ghost styled before this cell was built is not
-- styled again, and a ghost released before it is placed parks no cell
-- without points.
local function BuildCell(g)
    local cw = KT.db.PlateIconSize
    local cell = {}
    cell.gate, cell.fill = NewGate(g, true)
    SizeGate(cell.gate, g, cw)
    cell.clip = NewClip(g)
    cell.clip:Hide()
    HangShort(cell.clip, cell.fill, cell.gate)
    cell.gateB, cell.fillB = NewGate(g, true)
    SizeGate(cell.gateB, g, cw)
    cell.clipB = NewClip(cell.clip)
    ResetWhole(cell.gateB, cell.fillB, cell.clipB)
    cell.icon = BuildIcon(cell.clipB)
    cell.icon:SetAllPoints(g)
    return cell
end

local function StyleGhost(g)
    local cw = KT.db.PlateIconSize
    g:SetSize(cw, cw)
    for k = 1, #g.cells do
        local cell = g.cells[k]
        StyleIcon(cell.icon)
        cell.icon.styleGen = P.styleGen
        SizeCell(g, cell, cw)
    end
    g.styleGen = P.styleGen
end

-- The count gate: all a later read can move.
local function FeedCellB(cell)
    if cell.cCur ~= nil then
        FeedWhole(cell.gateB, cell.fillB, cell.clipB, cell.after, cell.cCur)
    else
        ResetWhole(cell.gateB, cell.fillB, cell.clipB)
    end
end

-- The reveal gate too, whose values never change once the cell is made: at
-- placing, a frame after it, on the plate's return and at a restyle.
local function FeedCell(cell)
    cell.gate:SetMinMaxValues(-1, cell.after)
    cell.gate:SetValue(cell.before)
    HangShort(cell.clip, cell.fill, cell.gate)
    FeedCellB(cell)
end

local function FeedGhost(g)
    for k = 1, g.used do FeedCell(g.cells[k]) end
end

-- Each cell's art and border from its teammate as they are now: at placing,
-- and again on a roster change or a settings change.
local function PaintGhost(g)
    for k = 1, g.used do
        local cell = g.cells[k]
        local member = KT.partyMembers[cell.guid]
        if member then PaintIcon(cell.icon, member) end
    end
end

-- Out of use: closed from plain values, its totals and member dropped. Its
-- gates hide too, so the game stops laying out two span-wide bars per spare
-- cell; KT:PlaceGhost shows them again.
local function ParkCell(cell)
    cell.icon.cd:Clear()
    cell.gate:SetMinMaxValues(0, 1)
    cell.gate:SetValue(1)
    HangShort(cell.clip, cell.fill, cell.gate)
    ResetWhole(cell.gateB, cell.fillB, cell.clipB)
    cell.clip:Hide()
    cell.gate:Hide()
    cell.gateB:Hide()
    cell.guid, cell.before, cell.after, cell.cCur, cell.gen = nil, nil, nil, nil, nil
end

local function LevelGhost(g, strata, level)
    Level(g, strata, level)
    for k = 1, #g.cells do
        local cell = g.cells[k]
        local base = level + 1 + CELL_LEVELS * (k - 1)
        Level(cell.gate, strata, level)
        Level(cell.gateB, strata, level)
        Level(cell.clip, strata, base)
        Level(cell.clipB, strata, base)
        Level(cell.icon, strata, base + 1)
        Level(cell.icon.cd, strata, base + 2)
    end
end

-- A cell moved to index k takes that index's levels, so a later cell still
-- draws over an earlier one. Its gates keep the ghost's own level, which no
-- index changes. The base is the level Attach stamped, never a read-back; a
-- ghost on no host gets every cell's level when Attach places it.
local function LevelCell(g, cell, k)
    if not g.placedHost then return end
    local base = g.placedLevel + 1 + CELL_LEVELS * (k - 1)
    cell.clip:SetFrameLevel(base)
    cell.clipB:SetFrameLevel(base)
    cell.icon:SetFrameLevel(base + 1)
    cell.icon.cd:SetFrameLevel(base + 2)
end

LEVEL.ghost, REFEED.ghost = LevelGhost, FeedGhost
WAITS.ghost = true
RELEASE.ghost = function(g) KT:ReleaseGhost(g) end

---------------------------------------------------------------------------------
-- Rails: icons on the mobs teammates' announced markers sit on
---------------------------------------------------------------------------------
-- A marked hostile plate's rail holds a lane per kicker, one icon wide. In
-- each lane's clip a marker gate, 2 * RAIL_SPAN icons wide over the kicker's
-- marker plus or minus RAIL_SPAN, takes the plate's marker index; the icon
-- hangs from its fill edge and lands inside the clip only when the index is
-- the lane's marker. A count gate closes it once the member interrupted
-- again. The rail sits at the row's first slot and each lane at its own slot
-- after every element of the row (SeatRail, KT.LaneSlots).
local function BuildRail()
    local rail = CreateFrame("Frame", nil, P.lift)
    rail:EnableMouse(false)
    rail:Hide()
    ParkAt(rail)
    rail.kind = "rail"
    rail.lanes = {}
    return rail
end

-- A lane's clip on no row: on its rail's inner edge, its seat forgotten.
local function ParkLane(clip, rail)
    local inner = RowSides()
    clip.seatSlot, clip.seatHead, clip.seatGen = nil, nil, nil
    clip:ClearAllPoints()
    clip:SetPoint(inner, rail, inner, 0, 0)
end

-- The marker gate draws nothing at full alpha: the icon descends from it. A
-- cooldown running out moves the lane to its ready slot. Every part has its
-- points from here on (StyleRail sizes them and moves the marker gate), so a
-- rail released before its first layout pools no part without points.
local function BuildLane(rail)
    local cw = KT.db.PlateIconSize
    local lane = { rail = rail }
    lane.clip = NewClip(rail)
    ParkLane(lane.clip, rail)
    lane.gate, lane.fill = NewGate(lane.clip, false)
    lane.gate:SetPoint("LEFT", lane.clip, "LEFT", 0, 0)
    lane.gateB, lane.fillB = NewGate(lane.gate, true)
    lane.clipB = NewClip(lane.gate)
    lane.icon = BuildIcon(lane.clipB)
    lane.icon:SetPoint("LEFT", lane.fill, "RIGHT", 0, 0)
    SizeGate(lane.gateB, lane.icon, cw)
    HangWhole(lane.clipB, lane.fillB, lane.gateB)
    lane.icon.cd:SetScript("OnCooldownDone", function()
        if rail.plate then KT:LayoutPlate(rail.plate) end
    end)
    return lane
end

local function LevelRail(rail, strata, level)
    Level(rail, strata, level)
    for i = 1, #rail.lanes do
        local lane = rail.lanes[i]
        Level(lane.clip, strata, level + 1)
        Level(lane.gate, strata, level + 1)
        Level(lane.gateB, strata, level + 1)
        Level(lane.clipB, strata, level + 2)
        Level(lane.icon, strata, level + 3)
        Level(lane.icon.cd, strata, level + 4)
    end
end

-- Sizes for the style and the kicker list, run only when either moved since
-- the rail's stamps: one lane per kicker, each gate wide enough for every
-- index to land inside it. Lanes built on a placed rail take its levels.
local function StyleRail(rail)
    local cw = KT.db.PlateIconSize
    local built = false
    rail:SetSize(cw, cw)
    for i = 1, #P.kickers do
        local lane = rail.lanes[i]
        if not lane then
            lane = BuildLane(rail)
            rail.lanes[i] = lane
            built = true
        end
        lane.clip:SetSize(cw, cw)
        lane.gate:SetSize(2 * RAIL_SPAN * cw, cw)
        lane.gate:ClearAllPoints()
        lane.gate:SetPoint("LEFT", lane.clip, "LEFT", -RAIL_SPAN * cw, 0)
        lane.icon:SetSize(cw, cw)
        if lane.icon.styleGen ~= P.styleGen then
            StyleIcon(lane.icon)
            lane.icon.styleGen = P.styleGen
        end
        SizeGate(lane.gateB, lane.icon, cw)
        HangWhole(lane.clipB, lane.fillB, lane.gateB)
    end
    if built and rail.placedHost then LevelRail(rail, rail.placedStrata, rail.placedLevel) end
    rail.styleGen, rail.kickGen = P.styleGen, P.kickGen
end

local function RefeedLane(lane)
    if lane.cCur ~= nil then
        FeedWhole(lane.gateB, lane.fillB, lane.clipB, lane.cBase, lane.cCur)
    else
        ResetWhole(lane.gateB, lane.fillB, lane.clipB)
    end
end

local FeedLaneCount

-- Whether the lane's kicker is on cooldown now, by the engine's own clock.
local function LaneCooling(lane, now)
    local member = lane.guid and KT.partyMembers[lane.guid]
    if not member then return false end
    return KT.MainCooling(member, now)
end

-- The plate's marker index while it reads as a number, plain or secret.
local function MarkIndex(unit)
    local ok, index = pcall(GetRaidTargetIndex, unit)
    if ok and type(index) == "number" then return true, index end
    return false, nil
end

-- A member's count in the engine's latest read (opaque), or nil.
local function CountOf(member)
    local totals = KT.meterBase and KT.meterBase.a
    if not (member and totals) then return nil end
    return totals[KT:GateSlotOf(member)]
end

-- Each lane for its kicker: picture, cooldown, the gate's range about their
-- marker, and one count feed from the engine's latest read. A lane whose
-- kicker changed starts whole, never showing the last kicker's count. Spare
-- lanes hide. Which lanes show is the layout's (SeatRail).
local function DressRail(rail)
    local now = GetTime()
    for i = 1, #P.kickers do
        local k, lane = P.kickers[i], rail.lanes[i]
        local member = KT.partyMembers[k.guid]
        if lane.guid ~= k.guid then
            lane.cBase, lane.cCur, lane.ghostFed = nil, nil, nil
            ResetWhole(lane.gateB, lane.fillB, lane.clipB)
        end
        lane.guid = k.guid
        if member then
            PaintIcon(lane.icon, member)
            PaintCooldown(lane.icon, member.kickStart, member.kickDuration)
        end
        lane.floor = k.marker - RAIL_SPAN
        lane.gate:SetMinMaxValues(lane.floor, k.marker + RAIL_SPAN)
        if member then FeedLaneCount(lane, member, CountOf(member), now) end
        lane.icon:Show()
        lane.gate:Show()
    end
    for i = #P.kickers + 1, #rail.lanes do
        local lane = rail.lanes[i]
        lane.guid, lane.cBase, lane.cCur, lane.ghostFed = nil, nil, nil, nil
        lane.clip:Hide()
        lane.gate:Hide()
    end
end

-- The plate's marker index into every lane's gate, each icon hung from its
-- fill again, and the count gate that rides the icon fed again with it.
local function FeedRail(rail, index)
    for i = 1, #P.kickers do
        local lane = rail.lanes[i]
        lane.gate:SetValue(index)
        lane.icon:ClearAllPoints()
        lane.icon:SetPoint("LEFT", lane.fill, "RIGHT", 0, 0)
        RefeedLane(lane)
    end
end

local function DebugLanes(where, unit, rail)
    KE:Print("[KTP] " .. where .. " " .. tostring(unit) .. " lanes=" .. #rail.lanes .. " kickers=" .. #P.kickers ..
        " railShown=" .. dbgval(rail:IsShown()) .. " railVisible=" .. dbgval(rail:IsVisible()) ..
        " level=" .. dbgval(rail:GetFrameStrata()) .. "/" .. dbgval(rail:GetFrameLevel()))
    for i = 1, #rail.lanes do
        local lane, k = rail.lanes[i], P.kickers[i]
        local lo, hi = lane.gate:GetMinMaxValues()
        local okPoint, _, rel = pcall(lane.icon.GetPoint, lane.icon, 1)
        local onFill = not okPoint and "error" or issecretvalue(rel) and "<secret>" or tostring(rel == lane.fill)
        local okAlpha, alpha = pcall(lane.icon.GetEffectiveAlpha, lane.icon)
        local live = lane.guid and P.live[lane.guid]
        KE:Print("[KTP]   lane " .. i .. " guid=" .. dbgguid(lane.guid) .. " kicker=" .. dbgguid(k and k.guid) ..
            " slot=" .. dbgval(lane.slotNo) .. " marker=" .. dbgval(k and k.marker) ..
            " range=" .. dbgval(lo) .. ".." .. dbgval(hi) .. " value=" .. dbgval(lane.gate:GetValue()) ..
            " onFill=" .. onFill)
        local start, duration = lane.icon.cd:GetCooldownTimes()
        KE:Print("[KTP]   lane " .. i .. " clip=" .. dbgval(lane.clip:IsShown()) .. "/" .. dbgval(lane.clip:IsVisible()) ..
            " icon=" .. dbgval(lane.icon:IsShown()) .. "/" .. dbgval(lane.icon:IsVisible()) ..
            " alpha=" .. (okAlpha and dbgval(alpha) or "error") ..
            " levels=" .. dbgval(lane.clip:GetFrameLevel()) .. "," .. dbgval(lane.clipB:GetFrameLevel()) .. "," ..
            dbgval(lane.icon:GetFrameLevel()) ..
            " art=" .. dbgval(lane.icon.art:GetTexture()) .. " cd=" .. dbgval(start) .. "+" .. dbgval(duration) ..
            " count=" .. tostring(lane.cCur ~= nil) .. "/" .. tostring(lane.cBase ~= nil) ..
            " live=" .. tostring(live ~= nil) .. "/" .. tostring(live and live.unit))
    end
end

-- The rail at the row's first slot and each kicker's lane at its own after
-- the row's L elements (KT.LaneSlots); a lane not shown sits at the first
-- slot, hidden. A lane shows while its kicker's live icon is on no plate and
-- no release holds it (P.liveHidden), and its count gate was not last fed
-- against a ghost's baseline: that gate may hide the icon. Returns the most
-- lanes any one marker shows.
local function SeatRail(rail, head, L)
    local now = GetTime()
    local lanes = rail.lanes
    for i = 1, #lanes do
        local lane, k = lanes[i], P.kickers[i]
        if k then
            lane.marker = k.marker
            lane.shown = lane.guid ~= nil and not P.liveHidden[k.guid] and not lane.ghostFed
            lane.cooling = lane.shown and LaneCooling(lane, now)
        else
            lane.shown, lane.cooling = false, false
        end
    end
    local most = KT.LaneSlots(L, lanes, P.laneCounts)
    Seat(rail, head, 1)
    for i = 1, #lanes do
        local lane = lanes[i]
        if P.kickers[i] then
            Seat(lane.clip, head, lane.slotNo or 1)
            lane.clip:SetShown(lane.shown)
        end
    end
    return most
end

-- The one deferred feed of each rail a layout showed, once it is visible: a
-- rail back from the pool must not keep the fill its last plate gave it. The
-- driver runs only while some rail waits for that feed.
local function RailDriverUpdate(driver, elapsed)
    P.railAcc = P.railAcc + elapsed
    if P.railAcc < TICK then return end
    P.railAcc = 0
    local waiting = false
    for unit, rail in pairs(P.rails) do
        if rail.feed then
            local visible = rail:IsVisible()
            if not issecretvalue(visible) and visible then
                rail.feed = nil
                local marked, index = MarkIndex(unit)
                if marked then FeedRail(rail, index) end
                if DEBUG_KTP then DebugLanes("deferred feed", unit, rail) end
            else
                waiting = true
            end
        end
    end
    if not waiting then driver:Hide() end
end

local function WakeDriver()
    local driver = P.railDriver
    if not driver then
        driver = CreateFrame("Frame")
        driver:Hide()
        driver:SetScript("OnUpdate", RailDriverUpdate)
        P.railDriver = driver
    end
    if not driver:IsShown() then
        P.railAcc = 0
        driver:Show()
    end
end

LEVEL.rail = LevelRail

-- The baseline the oldest ghost still holding the member's cell gives.
local function LaneBase(guid)
    for i = 1, #P.ghosts do
        local g = P.ghosts[i]
        for k = 1, g.used do
            local cell = g.cells[k]
            if cell.guid == guid then return Base(cell.before, cell.gen) end
        end
    end
    return nil
end

-- A lane fed against a ghost's baseline, or no longer: its plate's row takes
-- or gives back the lane's slot. A read lays out the rows whose lanes moved
-- after its loop (RelinkMoved); KT:RailsPlate's own layout covers its call.
local function MarkGhostFed(lane, fed)
    fed = fed or nil
    if lane.ghostFed == fed then return end
    lane.ghostFed = fed
    local rail = lane.rail
    if rail.placedHost then
        rail.ghostMoved = true
        KT:LayoutPlate(rail.plate)
    end
end

-- Fed past the member's current cooldown: against the oldest ghost still
-- holding their cell, else whole at the count now. A read during the
-- cooldown is skipped; the first read after it feeds.
FeedLaneCount = function(lane, member, cur, T)
    if cur == nil then
        lane.cBase, lane.cCur = nil, nil
        RefeedLane(lane)
        MarkGhostFed(lane, false)
        return
    end
    if KT.MainCooling(member, T) then return end
    local base = LaneBase(lane.guid)
    MarkGhostFed(lane, base ~= nil)
    if base == nil then base = cur end
    lane.cBase, lane.cCur = base, cur
    RefeedLane(lane)
end

-- A rail's lanes fed from the latest read (opaque, the engine's own current
-- totals), at each read.
local function FeedRailCounts(rail, T)
    local totals = KT.meterBase and KT.meterBase.a
    if not totals then return end
    for i = 1, #P.kickers do
        local lane = rail.lanes[i]
        local member = lane and KT.partyMembers[lane.guid]
        if member then FeedLaneCount(lane, member, totals[KT:GateSlotOf(member)], T) end
    end
end

-- A row whose lane a feed hid or showed, laid out in the same call.
local function RelinkMoved(rail)
    if not rail.ghostMoved then return end
    rail.ghostMoved = nil
    KT:RelinkPlate(rail.plate)
end

-- By GUID, not unit token: a unit token names a different member on each
-- client, so lanes on the same marker would sit in a different order.
local function KickerOrder(a, b)
    return a.guid < b.guid
end

-- The player's own lane follows Focus Marker's marker while it is enabled.
local function OwnMarker()
    local FM = KitnEssentials:GetModule("FocusMarker", true)
    if not FM or not FM:IsEnabled() then return nil end
    return FA.NameIndex(FM:GetEffectiveMarker())
end

-- EllesmereUI Nameplates' target arrows hug a side guest: the outermost frame
-- another addon keeps beside its bars, asked of each provider in turn. KE
-- answers with its row's tail. Nothing here runs unless that addon is loaded.
local function NameplatesNS()
    local root = _G.EllesmereUI
    local registry = type(root) == "table" and root._ModuleNS
    return type(registry) == "table" and registry.EllesmereUINameplates or nil
end

-- Plate units per icon unit: the icons render at UIParent's scale, the plate
-- at the nameplate scale times its own eased scale.
local function PlateRatio(plate)
    local global = tonumber(C_CVar.GetCVar("nameplateGlobalScale")) or 1
    if global <= 0 then global = 1 end
    return (P.uiScale or 1) / (global * (plate._curScale or 1))
end

-- For one of that addon's plates and a side ("left" or "right"): the frame the
-- arrow hugs and its center's height over the bar's center in plate units,
-- or nil. Live rows answer, and the preview's samples, with the row's tail,
-- past the last slot the row reserves. A plate the addon has since handed to
-- another unit is not this row's.
local function SideGuest(plate, side, a0, a1)
    if not KT.GuestSide(side, KT.db.PlateSide) then return nil end
    if not (KT.platesOn or KT.isPreview) then return nil end
    local unit, row
    for u, r in pairs(P.rows) do
        if r.euiPlate == plate then
            unit, row = u, r
            break
        end
    end
    if not row or row.slots == 0 then return nil end
    local ns = NameplatesNS()
    if not (ns and type(ns.plates) == "table" and ns.plates[unit] == plate) then return nil end
    local ratio = PlateRatio(plate)
    local gy = KT.db.PlateOffsetY * ratio
    if not KT.GuestHugs(side, KT.db.PlateSide, gy, KT.db.PlateIconSize * ratio, a0, a1) then return nil end
    return row.tail, gy
end

local function RegisterGuest()
    if P.guestOn or not C_AddOns.IsAddOnLoaded("EllesmereUINameplates") then return end
    local ns = NameplatesNS()
    if not (ns and ns.NP_AddSideGuest) then return end
    P.guestOn = pcall(ns.NP_AddSideGuest, SideGuest)
end

-- The arrows placed again once the row on that plate changed; nothing unless
-- the plate shows them.
local function ArrowsFollow(plate)
    if not (plate and plate.leftArrow) then return end
    local ns = NameplatesNS()
    if ns and ns.PositionArrowsOutsideAuras then pcall(ns.PositionArrowsOutsideAuras, plate) end
end

---------------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------------
-- A row's head, parked until a pass finds its nameplate, and its tail, which
-- only ever sits on that head.
local function RowOf(unit)
    local row = P.rows[unit]
    if row then return row end
    row = table_remove(P.free.row)
    if not row then
        local head = CreateFrame("Frame", nil, P.lift)
        head:EnableMouse(false)
        head:Hide()
        ParkAt(head)
        local tail = CreateFrame("Frame", nil, head)
        tail:EnableMouse(false)
        tail:SetSize(1, 1)
        tail:SetPoint("CENTER", head, "CENTER", 0, 0)
        row = { head = head, tail = tail, list = {}, slots = 0 }
    end
    P.rows[unit] = row
    return row
end

-- No nameplate for the row: the head parks on the lift, and the layout hides
-- the row's elements until a pass finds one.
local function ParkHead(row)
    row.headPlate, row.headGen = nil, nil
    row.head:Hide()
    ParkAt(row.head)
end

local function DropRow(row)
    row.euiPlate, row.slots = nil, 0
    ParkHead(row)
    wipe(row.list)
    P.free.row[#P.free.row + 1] = row
end

local function FreeRow(unit)
    local row = P.rows[unit]
    if not row then return end
    P.rows[unit] = nil
    DropRow(row)
end

-- The row's start: PlateBarGap off the unit's nameplate's edge on PlateSide,
-- moved by the offsets. TOP and BOTTOM grow right from the nameplate's left
-- edge. Placed again only when the nameplate or the style moved; a UI scale
-- change moves the style, so it reaches the gap and offsets too. With no
-- nameplate the head parks. Returns the nameplate, or nil.
local function PlaceHead(row, unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then
        ParkHead(row)
        return nil
    end
    if row.headPlate == plate and row.headGen == P.styleGen then return plate end
    row.headPlate, row.headGen = plate, P.styleGen
    local db = KT.db
    local gap, ox, oy, side = db.PlateBarGap, db.PlateOffsetX, db.PlateOffsetY, db.PlateSide
    local head = row.head
    Scaled(head)
    head:SetSize(1, db.PlateIconSize)
    head:ClearAllPoints()
    if side == "RIGHT" then
        head:SetPoint("LEFT", plate, "RIGHT", gap + ox, oy)
    elseif side == "TOP" then
        head:SetPoint("BOTTOMLEFT", plate, "TOPLEFT", ox, gap + oy)
    elseif side == "BOTTOM" then
        head:SetPoint("TOPLEFT", plate, "BOTTOMLEFT", ox, -gap + oy)
    else
        head:SetPoint("RIGHT", plate, "LEFT", -gap + ox, oy)
    end
    head:Show()
    return plate
end

-- The tail, which EllesmereUI's target arrows hug: one spacing past the outer
-- edge of slot n, the last slot the row reserves.
local function SeatTail(row, n)
    local tail = row.tail
    if tail.seatSlot == n and tail.seatGen == P.styleGen then return end
    tail.seatSlot, tail.seatGen = n, P.styleGen
    local inner, out = RowSides()
    tail:SetSize(1, KT.db.PlateIconSize)
    tail:ClearAllPoints()
    tail:SetPoint(out < 0 and "LEFT" or "RIGHT", row.head, inner, out * n * Pitch(), 0)
end

local function AddToRow(e, unit)
    local list = RowOf(unit).list
    list[#list + 1] = e
end

-- Returns the unit whose row held it.
local function RemoveFromRow(e)
    local unit = e.unit
    local row = unit and P.rows[unit]
    if not row then return nil end
    local list = row.list
    for i = #list, 1, -1 do
        if list[i] == e then
            table_remove(list, i)
            break
        end
    end
    return unit
end

-- Every element of the row, and its rail, on the host HostOf names now, so
-- one the level guard left on the lift returns to the nameplate once its
-- level reads plainly. Only from a pass that reads the plate.
local function Rehost(list, rail, unit)
    local host = HostOf(unit)
    if not host then return end
    for i = 1, #list do
        if list[i].placedHost ~= host then Attach(list[i], unit) end
    end
    if rail and rail.placedHost ~= host then Attach(rail, unit) end
end

-- Each element at its slot in KT.RowBefore order, the rail's lanes after them
-- and the tail past the last slot the row reserves. Elements show only while
-- the head hangs from a nameplate. A rail its sync left waiting is fed, shown
-- and handed to the driver here, once the head is placed. keepHead: the head
-- stays where the last pass put it and the plate is not read
-- (KT:RelinkPlate).
local function LayoutRow(unit, keepHead)
    local row = P.rows[unit]
    if not row then return end
    local list = row.list
    local rail = P.rails[unit]
    if rail and not rail.placedHost then rail = nil end
    if #list == 0 and not rail then
        local plate = row.euiPlate
        FreeRow(unit)
        ArrowsFollow(plate)
        return
    end
    if not keepHead then
        local plate = PlaceHead(row, unit)
        local was = row.euiPlate
        row.euiPlate = plate and EuiPlateOf(plate) or nil
        -- EllesmereUI asks for a guest only when it places its arrows, so a
        -- plate frame this row no longer claims is told to place them again.
        if was and was ~= row.euiPlate then ArrowsFollow(was) end
        if plate then Rehost(list, rail, unit) end
    end
    if DEBUG_KTP then
        local kinds = ""
        for i = 1, #list do kinds = kinds .. list[i].kind .. " " end
        KE:Print("[KTP] LayoutRow " .. unit .. " list=" .. kinds .. "rail=" .. tostring(rail ~= nil) ..
            " placed=" .. tostring(row.headPlate ~= nil) .. " gap=" .. KT.db.PlateBarGap)
    end
    local now = GetTime()
    for i = 1, #list do
        local e = list[i]
        if e.kind == "live" then
            local member = KT.partyMembers[e.guid]
            e.ready = not (member and KT.MainCooling(member, now))
        end
    end
    local L = #list
    for i = 2, L do
        if KT.RowBefore(list[i], list[i - 1]) then
            table_sort(list, KT.RowBefore)
            break
        end
    end
    local placed = row.headPlate ~= nil
    for i = 1, L do
        local e = list[i]
        Seat(e, row.head, i)
        e:SetShown(placed)
    end
    local slots = L
    if rail then
        slots = L + SeatRail(rail, row.head, L)
        if not placed then
            rail:Hide()
            rail.feed, rail.syncPending = nil, true
        elseif rail.syncPending then
            rail.syncPending = nil
            local marked, index = MarkIndex(unit)
            if marked then FeedRail(rail, index) end
            rail.feed = true
            rail:Show()
            WakeDriver()
        end
    end
    row.slots = slots
    SeatTail(row, slots)
    ArrowsFollow(row.euiPlate)
end

-- Every row marked so far, laid out now. A caller already in a C_Timer
-- callback runs it at once; the armed pass then finds nothing left.
local function FlushLayouts()
    for unit in pairs(P.dirty) do
        P.dirty[unit] = nil
        LayoutRow(unit)
    end
end

-- The armed pass. Only it clears flushArmed, so at most one pass is ever
-- waiting, however many immediate flushes ran meanwhile.
local function LayoutPass()
    P.flushArmed = false
    FlushLayouts()
end

-- Marks the row for the next pass, so the plate and EllesmereUI's frame are
-- only ever read in a C_Timer callback, whatever stack asked.
function KT:LayoutPlate(unit)
    P.dirty[unit] = true
    if P.flushArmed then return end
    P.flushArmed = true
    C_Timer.After(0, LayoutPass)
end

-- One row laid out now, or every marked row without a unit. full: the head
-- placed again and every element, the rail, its lanes and the tail seated
-- again, as a restyle would. Like the pass itself, only from a C_Timer
-- callback: the plate must not be read on an event's own stack.
function KT:LayoutNow(unit, full)
    if not unit then
        FlushLayouts()
        return
    end
    local row = P.rows[unit]
    if full and row then
        row.headGen, row.tail.seatGen = nil, nil
        for i = 1, #row.list do row.list[i].seatGen = nil end
        local rail = P.rails[unit]
        if rail then
            rail.seatGen = nil
            for i = 1, #rail.lanes do rail.lanes[i].clip.seatGen = nil end
        end
    end
    P.dirty[unit] = nil
    LayoutRow(unit)
end

-- A row an element left or a lane changed, laid out now from any stack so it
-- closes up in the same frame; the head stays where the last pass put it.
-- The next pass reads the plate.
function KT:RelinkPlate(unit)
    if P.rows[unit] then LayoutRow(unit, true) end
    self:LayoutPlate(unit)
end

-- Out of its row or the waiting list, hidden and parked; returns the unit it
-- left. The frame keeps its parent, so a move to another plate attaches it
-- again only when its host or the style moved.
local function TakeOff(e)
    local old
    if e.waiting then
        local waiting = P.waiting
        for i = #waiting, 1, -1 do
            if waiting[i] == e then
                table_remove(waiting, i)
                break
            end
        end
        e.waiting, e.waitTarget = nil, nil
    else
        old = RemoveFromRow(e)
    end
    e:Hide()
    ParkAt(e)
    e.unit = nil
    return old
end

-- Out of its row or the waiting list, parked; returns the unit it left.
function KT:Unplace(e)
    local old = TakeOff(e)
    Park(e)
    return old
end

---------------------------------------------------------------------------------
-- Placing live icons
---------------------------------------------------------------------------------
-- One frame later, so the plate is read outside the event and a nameplate
-- addon's own plate is attached. stamp: the plate's lifetime when the kick
-- was seen (KT:PlateStamp), or nil for a plate read now; a plate that went
-- since takes nothing, and the kicker's icon is handed to KT:PlatesIconFate.
-- A later call for the same kicker replaces an earlier one still waiting.
function KT:PlaceKickIcon(guid, unit, stamp, counted)
    if not guid or issecretvalue(unit) or type(unit) ~= "string" then return end
    local now = P.epoch[unit] or 0
    if stamp ~= nil and stamp ~= now then
        self:PlatesIconFate(guid, "unplaced")
        return
    end
    local pend = P.pending[guid]
    if not pend then
        pend = { seq = 0 }
        P.pending[guid] = pend
    end
    pend.seq, pend.open = pend.seq + 1, true
    pend.unit, pend.stamp, pend.at, pend.base, pend.gen = unit, now, GetTime(), nil, nil
    -- counted: a meter-named kick is in the read that named it, so that read
    -- is its baseline. Any other takes the first read at or after it, which
    -- KT:PlatesCounts gives the waiting placement.
    local member = self.partyMembers[guid]
    if counted and member and member.unit ~= "player" then
        pend.base, pend.gen = self.meterBase.a[self:GateSlotOf(member)], KT.meterFight
    end
    local seq, activation, gen = pend.seq, self.activationID, P.gen
    C_Timer.After(0, function()
        if self.activationID ~= activation or P.gen ~= gen or not self.platesOn or pend.seq ~= seq then return end
        pend.open = false
        if pend.stamp ~= (P.epoch[unit] or 0) then
            self:PlatesIconFate(guid, "unplaced")
            return
        end
        self:PutKickIcon(guid, unit, pend)
    end)
end

-- The player's icon goes to the target's plate at the cast: a missed kick
-- stops nothing, so nothing else would place it.
function KT:PlaceOwnCast(guid)
    local unit = TargetPlate()
    if unit then self:PlaceKickIcon(guid, unit) end
end

-- The kicker's single icon moves to the plate, or is made there; pend is the
-- placement that waited its frame. A kick again on the same mob leaves the
-- icon in its row; a move takes it off the old row and attaches it again only
-- when its host or the style moved. A refused placement hands the icon to
-- KT:PlatesIconFate; a placement ends any lane hold and any release waiting
-- for a feed.
function KT:PutKickIcon(guid, unit, pend)
    local member = self.partyMembers[guid]
    if not member or not member.interruptData then
        self:PlatesIconFate(guid, "unplaced")
        return
    end
    if not C_NamePlate.GetNamePlateForUnit(unit) or not IsHostile(unit) then
        self:PlatesIconFate(guid, "unplaced")
        return
    end
    P.holdSeq[guid] = (P.holdSeq[guid] or 0) + 1
    local e = P.live[guid]
    if not e then
        e = table_remove(P.free.live) or BuildLive()
        e.kind, e.guid = "live", guid
        P.live[guid] = e
    end
    e.releaseAtFeed = nil
    local old
    local joins = e.unit ~= unit
    if joins then
        old = TakeOff(e)
        if old then self:RelinkPlate(old) end
        if e.placedHost ~= HostOf(unit) or e.placedGen ~= P.styleGen then
            if not Attach(e, unit) then
                self:ReleaseLive(guid)
                return
            end
        else
            e.unit = unit
            self:RailsLiveHidden(guid, true)
        end
    end
    e.mobGuid = KE:GetSafeUnitGUID(unit)
    e.start, e.kickAt = pend.at, pend.at
    e.cGen, e.cBase, e.cCur = pend.gen, pend.base, nil
    e.needBase = member.unit ~= "player" and pend.gen == nil
    if e.styleGen ~= P.styleGen then StyleLive(e) end
    RefeedLive(e)
    PaintIcon(e.icon, member)
    PaintCooldown(e.icon, member.kickStart, member.kickDuration)
    if joins then AddToRow(e, unit) end
    self:LayoutPlate(unit)
    FlushLayouts()
    self:WatchReady(e, member)
    self:RailsKicker(guid)
end

-- A cooling icon moves to the ready end of its row when the cooldown ends:
-- one timer per placed or repainted kick.
function KT:WatchReady(e, member)
    local now = GetTime()
    if not KT.MainCooling(member, now) then return end
    e.readySeq = (e.readySeq or 0) + 1
    local seq, gen, activation = e.readySeq, P.gen, self.activationID
    C_Timer.After(member.kickStart + member.kickDuration - now + READY_SLACK, function()
        if self.activationID ~= activation or P.gen ~= gen or e.readySeq ~= seq or not e.unit then return end
        self:LayoutPlate(e.unit)
        FlushLayouts()
    end)
end

-- A released teammate's lane stays hidden for the pairing window, so a late
-- plate batch that places their icon again never flashes their marker icon.
-- A placement meanwhile ends the hold: KT:PutKickIcon moves the sequence
-- before it makes or moves an icon, so a timer that still matches finds the
-- kicker with no live icon.
local function HoldLane(guid)
    local seq = (P.holdSeq[guid] or 0) + 1
    P.holdSeq[guid] = seq
    local activation, gen = KT.activationID, P.gen
    C_Timer.After(KT.PAIR_WINDOW, function()
        if KT.activationID ~= activation or P.gen ~= gen or P.holdSeq[guid] ~= seq then return end
        if DEBUG_KTP then KE:Print("[KTP] hold end " .. dbgguid(guid)) end
        KT:RailsLiveHidden(guid, false)
    end)
end

-- hold: a release KT:PlatesIconFate made; the kicker's lane waits (HoldLane).
function KT:ReleaseLive(guid, hold)
    local e = P.live[guid]
    if not e then return end
    P.live[guid] = nil
    local old = self:Unplace(e)
    if old then self:RelinkPlate(old) end
    e.icon.cd:Clear()
    e.guid, e.mobGuid, e.cBase, e.cCur, e.releaseAtFeed = nil, nil, nil, nil, nil
    P.free.live[#P.free.live + 1] = e
    if hold then
        HoldLane(guid)
    else
        self:RailsLiveHidden(guid, false)
    end
end

-- A teammate's icon whose count gate a read closed, or will close, leaves its
-- mob instead of holding an empty slot (KT.IconFate). event: "unplaced", a
-- credit of theirs that does not move their icon; "mass" or "grip", a growth
-- of theirs that is no kick. Nothing without a live icon.
function KT:PlatesIconFate(guid, event)
    local e = guid and P.live[guid]
    if not e then return end
    local member = self.partyMembers[guid]
    local isPlayer = member ~= nil and member.unit == "player"
    local cooling = member ~= nil and KT.MainCooling(member, GetTime())
    local fate = KT.IconFate(isPlayer, event, cooling)
    if DEBUG_KTP then KE:Print("[KTP] fate " .. dbgguid(guid) .. " " .. tostring(event) .. " -> " .. fate) end
    if fate == "now" then
        self:ReleaseLive(guid, true)
    elseif fate == "feed" then
        e.releaseAtFeed = true
    end
end

---------------------------------------------------------------------------------
-- Count gates and ghosts
---------------------------------------------------------------------------------
function KT:GateSlotOf(member)
    return KT.GateSlot(member, member.unit, self.meterBase.n)
end

-- A live icon's baseline is the first read at or after its kick, so it holds
-- that kick's own growth. It is fed only past its own cooldown, so a grip
-- during a cooldown never cuts a running swipe; a read during the cooldown
-- is skipped, and the first read after it feeds, on a plate or off. Returns
-- true instead of feeding when the icon is marked to leave at this feed.
local function FeedLiveCount(e, member, cur, T)
    if e.needBase then
        if T < e.kickAt - BASE_SLACK then return false end
        e.needBase, e.cBase, e.cGen = false, cur, KT.meterFight
        return false
    end
    if e.cGen == nil or cur == nil then return false end
    if e.cBase == nil and e.cGen == KT.meterFight then return false end
    if KT.MainCooling(member, T) then return false end
    if e.releaseAtFeed then return true end
    e.cCur = cur
    RefeedLive(e)
    return false
end

-- A cell closes again once its teammate interrupted again, fed only past the
-- cell's own cooldown; a read during it is skipped, and the first read after
-- it feeds. A cell from an older fight keeps its last feed until its ghost
-- ends: its totals and the new fight's cannot be compared.
local function FeedCellCount(cell, cur, T)
    if cur == nil or cell.gen ~= KT.meterFight then return end
    if T < cell.cdStart + cell.cdDur then return end
    cell.cCur = cur
    FeedCellB(cell)
end

-- Each update's gate-slot totals as read (opaque). The cached packet lives
-- only until this next read. A placement still waiting its frame takes this
-- read as its baseline when it is the first at or after its kick.
function KT:PlatesCounts(T, totals)
    local pk = P.packet
    P.packetT = -1
    wipe(pk.units)
    wipe(pk.before)
    wipe(pk.after)
    for guid, pend in pairs(P.pending) do
        local member = pend.open and pend.gen == nil and self.partyMembers[guid]
        if member and member.unit ~= "player" and T >= pend.at - BASE_SLACK then
            pend.base, pend.gen = totals[self:GateSlotOf(member)], KT.meterFight
        end
    end
    self:FeedCounts(T, totals)
end

-- Every live icon, ghost cell and lane fed once from a read's totals, on a
-- plate or off; a cell only its count gate. A teammate's icon marked to
-- leave at its feed leaves here instead of closing.
function KT:FeedCounts(T, totals)
    local stale = P.stale
    for guid, e in pairs(P.live) do
        local member = self.partyMembers[guid]
        if member and member.unit ~= "player" and FeedLiveCount(e, member, totals[self:GateSlotOf(member)], T) then
            stale[#stale + 1] = guid
        end
    end
    for i = #stale, 1, -1 do
        local guid = stale[i]
        stale[i] = nil
        if DEBUG_KTP then KE:Print("[KTP] fate " .. dbgguid(guid) .. " feed -> released") end
        self:ReleaseLive(guid, true)
    end
    for i = 1, #P.ghosts do
        local g = P.ghosts[i]
        for k = 1, g.used do
            local cell = g.cells[k]
            local member = self.partyMembers[cell.guid]
            if member then FeedCellCount(cell, totals[self:GateSlotOf(member)], T) end
        end
    end
    self:FeedLanes(T)
end

-- One update's packet: the teammates KT.AdmitGate took and their gate-slot
-- totals before and after it. plates: the update's hidden plates when nobody
-- was named; each gets a ghost.
function KT:PlatesGate(T, admitted, before, after, plates)
    local pk = P.packet
    wipe(pk.units)
    wipe(pk.before)
    wipe(pk.after)
    for i = 1, #admitted do
        local unit = admitted[i]
        local member = self.meterByUnit[unit]
        if member then
            local slot = self:GateSlotOf(member)
            pk.units[#pk.units + 1] = unit
            pk.before[unit], pk.after[unit] = before[slot], after[slot]
        end
    end
    P.packetT = T
    if not plates then return end
    for i = 1, #plates do
        local plate = plates[i]
        if plate.unit then self:MakeGhost(T, plate.unit, plate.stamp) end
    end
end

-- Plates that joined after their update take its cached packet.
function KT:PlatesLatePlates(T0, plates)
    if P.packetT ~= T0 then return end
    for i = 1, #plates do
        local plate = plates[i]
        if plate.unit then self:MakeGhost(T0, plate.unit, plate.stamp) end
    end
end

-- One ghost per update and plate, its cells from the packet, each cooling
-- from the update's time for that teammate's longest duration. It goes when
-- the longest cell's cooldown ends. stamp: the plate's lifetime when the kick
-- was seen; a plate that went since gets none.
function KT:MakeGhost(T, unit, stamp)
    local now = P.epoch[unit] or 0
    if stamp ~= nil and stamp ~= now then return end
    for i = 1, #P.ghosts do
        local g = P.ghosts[i]
        if g.t == T and g.plate == unit then return end
    end
    local pk = P.packet
    local g = table_remove(P.free.ghost) or BuildGhost()
    local n, longest = 0, 0
    for i = 1, #pk.units do
        local u = pk.units[i]
        local guid = self.meterGuidOf[u]
        local member = guid and self.partyMembers[guid]
        local duration = member and self:ClockDuration(member, false)
        if duration and duration > 0 and n < GHOST_CELLS and pk.before[u] ~= nil and pk.after[u] ~= nil then
            n = n + 1
            local cell = g.cells[n] or BuildCell(g)
            g.cells[n] = cell
            cell.guid, cell.before, cell.after, cell.gen = guid, pk.before[u], pk.after[u], self.meterFight
            cell.cdStart, cell.cdDur = T, duration
            if duration > longest then longest = duration end
        end
    end
    local left = T + longest - GetTime()
    if n == 0 or left <= 0 then
        for k = 1, n do ParkCell(g.cells[k]) end
        P.free.ghost[#P.free.ghost + 1] = g
        return
    end
    -- Plain, fixed at making: a sure kick that takes the longest cell out
    -- does not move the ghost's end.
    g.endAt = T + longest
    g.used, g.t, g.start, g.plate, g.stamp = n, T, T, unit, now
    g.seq = g.seq + 1
    P.ghosts[#P.ghosts + 1] = g
    for k = 1, n do
        local cell = g.cells[k]
        if cell.after ~= nil then self:RailsCounts(cell.guid, cell.after, T) end
    end
    local seq, gen, activation = g.seq, P.gen, self.activationID
    C_Timer.After(0, function()
        if self.activationID ~= activation or P.gen ~= gen or g.seq ~= seq then return end
        if g.stamp ~= (P.epoch[unit] or 0) then
            self:ReleaseGhost(g)
            return
        end
        self:PlaceGhost(g, unit)
    end)
    C_Timer.After(left, function()
        if self.activationID ~= activation or P.gen ~= gen or g.seq ~= seq then return end
        self:ReleaseGhost(g)
    end)
end

-- A frame after its update, on its plate while that is still a hostile one;
-- fed once more a frame after it shows.
function KT:PlaceGhost(g, unit)
    if not C_NamePlate.GetNamePlateForUnit(unit) or not IsHostile(unit) or not Attach(g, unit) then
        self:ReleaseGhost(g)
        return
    end
    g.mobGuid = KE:GetSafeUnitGUID(unit)
    if g.styleGen ~= P.styleGen then StyleGhost(g) end
    PaintGhost(g)
    for k = 1, g.used do
        local cell = g.cells[k]
        if cell.icon.styleGen ~= P.styleGen then
            StyleIcon(cell.icon)
            cell.icon.styleGen = P.styleGen
        end
        PaintCooldown(cell.icon, cell.cdStart, cell.cdDur)
        cell.gate:Show()
        cell.gateB:Show()
        cell.clip:Show()
    end
    FeedGhost(g)
    AddToRow(g, unit)
    self:LayoutPlate(unit)
    FlushLayouts()
    local seq, gen, activation = g.seq, P.gen, self.activationID
    C_Timer.After(0, function()
        if self.activationID ~= activation or P.gen ~= gen or g.seq ~= seq or not g.unit then return end
        FeedGhost(g)
    end)
end

-- A ghost leaving, out of P.ghosts by now: its members' lanes take their
-- baselines from the ghosts left, with the counts of the latest read.
local function LanesAfter(g)
    if P.railCount == 0 then return end
    local now = GetTime()
    for k = 1, g.used do
        local guid = g.cells[k].guid
        local cur = CountOf(KT.partyMembers[guid])
        if cur ~= nil then KT:RailsCounts(guid, cur, now) end
    end
end

function KT:ReleaseGhost(g)
    if not g.t then return end
    local ghosts = P.ghosts
    for i = #ghosts, 1, -1 do
        if ghosts[i] == g then
            table_remove(ghosts, i)
            break
        end
    end
    local old = self:Unplace(g)
    if old then self:RelinkPlate(old) end
    LanesAfter(g)
    for k = 1, g.used do ParkCell(g.cells[k]) end
    g.used, g.t, g.plate, g.mobGuid, g.stamp, g.endAt = 0, nil, nil, nil, nil, nil
    g.seq = g.seq + 1
    P.free.ghost[#P.free.ghost + 1] = g
end

-- A sure kick of the member takes their cells out of every ghost that started
-- at or before it; a ghost left with none goes, and one left with some keeps
-- its slot. Returns whether any cell went.
function KT:PlatesSupersede(guid, upto)
    local changed = false
    for i = #P.ghosts, 1, -1 do
        local g = P.ghosts[i]
        if g.t <= upto then
            local kept = 0
            for k = 1, g.used do
                local cell = g.cells[k]
                if cell.guid == guid then
                    ParkCell(cell)
                else
                    kept = kept + 1
                    if kept ~= k then
                        g.cells[k], g.cells[kept] = g.cells[kept], cell
                        LevelCell(g, cell, kept)
                    end
                end
            end
            if kept ~= g.used then
                changed = true
                g.used = kept
                if kept == 0 then self:ReleaseGhost(g) end
            end
        end
    end
    return changed
end

---------------------------------------------------------------------------------
-- Rails: engine calls
---------------------------------------------------------------------------------
-- Members with a kick row and a marker, in GUID order.
function KT:SyncKickers()
    local list = P.kickers
    wipe(list)
    wipe(P.laneOf)
    P.kickGen = P.kickGen + 1
    if self.db.PlatePremark == false then return end
    for guid, member in pairs(self.partyMembers) do
        local marker
        if member.unit == "player" then marker = OwnMarker() else marker = self.markerOf[guid] end
        if marker and member.interruptData and member.unit then
            list[#list + 1] = { guid = guid, unit = member.unit, marker = marker }
        end
    end
    table_sort(list, KickerOrder)
    for i = 1, #list do
        local k = list[i]
        P.laneOf[k.guid] = i
        if DEBUG_KTP then
            KE:Print("[KTP] SyncKickers " .. i .. " guid=" .. dbgguid(k.guid) .. " unit=" .. k.unit ..
                " marker=" .. k.marker)
        end
    end
end

-- Rails run while some member has a marker, and never during the settings
-- preview, whose samples never mix with live elements; RAID_TARGET_UPDATE is
-- heard only then. A marker change, the roster, settings and the preview's
-- end come here.
function KT:RailsResync()
    if not self.platesOn then return end
    self:SyncKickers()
    local run = #P.kickers > 0 and not self.isPreview
    if DEBUG_KTP then
        KE:Print("[KTP] RailsResync kickers=" .. #P.kickers .. " preview=" .. tostring(self.isPreview) ..
            " railsOn=" .. tostring(P.railsOn) .. " run=" .. tostring(run))
    end
    if run ~= (P.railsOn == true) then
        P.railsOn = run
        if run then
            self:RegisterEvent("RAID_TARGET_UPDATE", "RailsAll")
        else
            self:UnregisterEvent("RAID_TARGET_UPDATE")
        end
    end
    self:RailsAll()
end

-- Every plate on screen: a marker moved, the kicker list or the settings
-- changed.
function KT:RailsAll()
    if not P.railsOn or #P.kickers == 0 then
        for _, rail in pairs(P.rails) do self:ReleaseRail(rail) end
        return
    end
    for i = 1, MAX_PLATES do
        local unit = PLATE_UNITS[i]
        if UnitExists(unit) then
            self:RailsPlate(unit)
        elseif P.rails[unit] then
            self:ReleaseRail(P.rails[unit])
        end
    end
end

-- A plate's rail: up while its marker index reads as a number on a hostile
-- plate and some kicker has a marker. Styled only when its stamps are old,
-- attached only when its host or style moved; the plate's next layout pass
-- seats it, feeds it, shows it and hands it to the driver.
function KT:RailsPlate(unit)
    local rail = P.rails[unit]
    local ok, index, refused = false, nil, false
    if P.railsOn and C_NamePlate.GetNamePlateForUnit(unit) then
        ok, index = pcall(GetRaidTargetIndex, unit)
        refused = not IsHostile(unit)
    end
    if not KT.RailAdmits(#P.kickers, ok, type(index), refused) then
        if DEBUG_KTP and rail then KE:Print("[KTP] RailsPlate " .. unit .. " refused: release") end
        if rail then self:ReleaseRail(rail) end
        return
    end
    local made = not rail
    if made then
        rail = table_remove(P.free.rail) or BuildRail()
        rail.plate = unit
        P.rails[unit] = rail
        P.railCount = P.railCount + 1
        RowOf(unit)
    end
    if rail.styleGen ~= P.styleGen or rail.kickGen ~= P.kickGen then StyleRail(rail) end
    DressRail(rail)
    rail.ghostMoved = nil
    local host = HostOf(unit)
    if rail.placedHost ~= host or rail.placedGen ~= P.styleGen then
        if not Attach(rail, unit) then
            if DEBUG_KTP then KE:Print("[KTP] RailsPlate " .. unit .. " attach FAILED") end
            self:ReleaseRail(rail)
            return
        end
    end
    rail.syncPending = true
    if DEBUG_KTP then DebugLanes(made and "RailsPlate new" or "RailsPlate again", unit, rail) end
    self:LayoutPlate(unit)
end

-- A kicker's live icon came onto a plate (hidden) or left every plate: their
-- lane on every rail follows, and each rail's plate is laid out again. A lane
-- back is fed their count against the ghosts that may hold their kick
-- meanwhile.
function KT:RailsLiveHidden(guid, hidden)
    hidden = hidden == true
    if (P.liveHidden[guid] == true) == hidden then return end
    P.liveHidden[guid] = hidden or nil
    if not P.laneOf[guid] then return end
    for unit, rail in pairs(P.rails) do
        if rail.placedHost then self:LayoutPlate(unit) end
    end
    if not hidden then
        local cur = CountOf(self.partyMembers[guid])
        if cur ~= nil then self:RailsCounts(guid, cur, GetTime()) end
    end
end

-- One kicker's lane on every rail: their cooldown changed or their kick was
-- placed. Art too: the player's own kick can change just before. The lane may
-- change slot, so each rail's plate is laid out again.
function KT:RailsKicker(guid)
    local i, member = P.laneOf[guid], self.partyMembers[guid]
    if not i or not member then return end
    for unit, rail in pairs(P.rails) do
        local lane = rail.lanes[i]
        if lane and lane.guid == guid then
            PaintIcon(lane.icon, member)
            PaintCooldown(lane.icon, member.kickStart, member.kickDuration)
            if rail.placedHost then self:LayoutPlate(unit) end
        end
    end
end

-- One member's lane on every rail fed their count as read at T: their live
-- icon left every plate, or a ghost holding their cell came or went. Rows
-- whose lanes moved close up in the same call.
function KT:RailsCounts(guid, cur, T)
    local i, member = P.laneOf[guid], self.partyMembers[guid]
    if not i or not member then return end
    for _, rail in pairs(P.rails) do
        local lane = rail.lanes[i]
        if lane and lane.guid == guid then FeedLaneCount(lane, member, cur, T) end
    end
    for _, rail in pairs(P.rails) do RelinkMoved(rail) end
end

-- Every lane's count gate fed again: a read. Rows whose lanes moved close up
-- in the same call.
function KT:FeedLanes(T)
    for _, rail in pairs(P.rails) do FeedRailCounts(rail, T) end
    for _, rail in pairs(P.rails) do RelinkMoved(rail) end
end

-- Each dressed lane's gate drops to its floor, a plain value, so the rail
-- draws no lane until its next plate's index is fed; its count gates are
-- whole again and its clips park on the rail. The plate's row is laid out
-- again without it, and the driver stops with the last rail.
function KT:ReleaseRail(rail)
    local unit = rail.plate
    if not unit then return end
    if DEBUG_KTP then KE:Print("[KTP] ReleaseRail " .. unit .. " lanes=" .. #rail.lanes) end
    P.rails[unit] = nil
    P.railCount = P.railCount - 1
    if P.railCount == 0 and P.railDriver then P.railDriver:Hide() end
    rail.plate, rail.feed, rail.syncPending, rail.ghostMoved = nil, nil, nil, nil
    rail.placedHost, rail.placedGen, rail.placedStrata, rail.placedLevel = nil, nil, nil, nil
    if P.rows[unit] then self:RelinkPlate(unit) end
    for i = 1, #rail.lanes do
        local lane = rail.lanes[i]
        if lane.floor then lane.gate:SetValue(lane.floor) end
        lane.icon.cd:Clear()
        lane.guid, lane.cBase, lane.cCur, lane.ghostFed = nil, nil, nil, nil
        ResetWhole(lane.gateB, lane.fillB, lane.clipB)
        ParkLane(lane.clip, rail)
    end
    Park(rail)
    P.free.rail[#P.free.rail + 1] = rail
end

---------------------------------------------------------------------------------
-- Plates going and coming back
---------------------------------------------------------------------------------
-- A plate that went again within the frame is left to its own next add.
function KT:OnPlateAdded(_, unit)
    if issecretvalue(unit) or type(unit) ~= "string" then return end
    local activation, gen, stamp = self.activationID, P.gen, P.epoch[unit] or 0
    C_Timer.After(0, function()
        if self.activationID ~= activation or P.gen ~= gen or not self.platesOn then return end
        if stamp ~= (P.epoch[unit] or 0) then return end
        self:PlateArrived(unit)
    end)
end

-- A waiting element comes back when KT.PlateReturns says the new plate is
-- its mob's.
function KT:PlateArrived(unit)
    if not C_NamePlate.GetNamePlateForUnit(unit) then return end
    local waiting, back = P.waiting, false
    if #waiting > 0 then
        local plateGuid, isTarget = KE:GetSafeUnitGUID(unit), IsTarget(unit)
        for i = #waiting, 1, -1 do
            local e = waiting[i]
            if KT.PlateReturns(e.mobGuid, plateGuid, e.waitTarget, isTarget) and Attach(e, unit) then
                table_remove(waiting, i)
                e.waiting, e.waitTarget = nil, nil
                REFEED[e.kind](e)
                AddToRow(e, unit)
                back = true
            end
        end
    end
    if back then self:LayoutPlate(unit) end
    if P.railsOn then self:RailsPlate(unit) end
    FlushLayouts()
end

-- An element waits when its mob's GUID read plain at placing, or its mob is
-- the target; any other goes. The plate's lifetime moves first, so every
-- placement still waiting for this token is dropped.
function KT:OnPlateRemoved(_, unit)
    if issecretvalue(unit) or type(unit) ~= "string" then return end
    P.epoch[unit] = (P.epoch[unit] or 0) + 1
    local row = P.rows[unit]
    if row then
        P.rows[unit] = nil
        local isTarget = IsTarget(unit)
        local list = row.list
        for i = #list, 1, -1 do
            local e = list[i]
            list[i] = nil
            if WAITS[e.kind] and (e.mobGuid or isTarget) then
                Park(e)
                e.waiting, e.waitTarget = true, isTarget
                P.waiting[#P.waiting + 1] = e
                if e.kind == "live" then self:RailsLiveHidden(e.guid, false) end
            else
                RELEASE[e.kind](e)
            end
        end
        ArrowsFollow(row.euiPlate)
        DropRow(row)
    end
    local rail = P.rails[unit]
    if rail then self:ReleaseRail(rail) end
end

-- A new target ends every wait that counted on the old one.
function KT:OnPlatesTarget()
    local waiting = P.waiting
    for i = #waiting, 1, -1 do
        local e = waiting[i]
        if e.waitTarget then
            e.waitTarget = nil
            if not e.mobGuid then
                table_remove(waiting, i)
                e.waiting = nil
                RELEASE[e.kind](e)
            end
        end
    end
end

---------------------------------------------------------------------------------
-- Engine calls
---------------------------------------------------------------------------------
-- The member's kickStart or kickDuration changed.
function KT:PlatesCooldown(guid)
    local e, member = P.live[guid], self.partyMembers[guid]
    self:RailsKicker(guid)
    if not e or not member then return end
    PaintCooldown(e.icon, member.kickStart, member.kickDuration)
    if e.unit then self:LayoutPlate(e.unit) end
    self:WatchReady(e, member)
end

-- A kick, spec or class changed, or a member left.
function KT:PlatesRoster()
    for guid, e in pairs(P.live) do
        local member = self.partyMembers[guid]
        if not member or not member.interruptData then
            self:ReleaseLive(guid)
        else
            PaintIcon(e.icon, member)
        end
    end
    for i = 1, #P.ghosts do PaintGhost(P.ghosts[i]) end
    self:RailsResync()
end

function KT:PlatesReset()
    if DEBUG_KTP then KE:Print("[KTP] PlatesReset gen=" .. P.gen) end
    P.gen = P.gen + 1
    wipe(P.pending)
    P.packetT = -1
    wipe(P.packet.units)
    wipe(P.packet.before)
    wipe(P.packet.after)
    for guid in pairs(P.live) do self:ReleaseLive(guid) end
    for i = #P.ghosts, 1, -1 do self:ReleaseGhost(P.ghosts[i]) end
    for _, rail in pairs(P.rails) do self:ReleaseRail(rail) end
    if P.railsOn then
        P.railsOn = false
        self:UnregisterEvent("RAID_TARGET_UPDATE")
    end
    self:ReleaseSamples()
    for i = #P.waiting, 1, -1 do
        local e = P.waiting[i]
        RELEASE[e.kind](e)
    end
    for unit, row in pairs(P.rows) do
        local plate = row.euiPlate
        FreeRow(unit)
        ArrowsFollow(plate)
    end
    wipe(P.dirty)
    wipe(P.liveHidden)
    wipe(P.holdSeq)
    if P.railDriver then P.railDriver:Hide() end
end

function KT:PlatesRestyle()
    if not P.lift then return end
    if DEBUG_KTP then KE:Print("[KTP] PlatesRestyle preview=" .. tostring(self.isPreview)) end
    ReadScale()
    P.styleGen = P.styleGen + 1
    for guid, e in pairs(P.live) do
        if e.unit then Attach(e, e.unit) else Scaled(e) end
        StyleLive(e)
        RefeedLive(e)
        local member = self.partyMembers[guid]
        if member then PaintIcon(e.icon, member) end
    end
    for i = 1, #P.ghosts do
        local g = P.ghosts[i]
        if g.unit then Attach(g, g.unit) else Scaled(g) end
        StyleGhost(g)
        PaintGhost(g)
        FeedGhost(g)
    end
    if self.isPreview then self:PlaceSamples() end
    for unit in pairs(P.rows) do self:LayoutPlate(unit) end
    self:RailsResync()
end

function KT:PlatesActivate()
    EnsureLift()
    ReadScale()
    RegisterGuest()
    self.platesOn = true
    self:RegisterEvent("NAME_PLATE_UNIT_ADDED", "OnPlateAdded")
    self:RegisterEvent("NAME_PLATE_UNIT_REMOVED", "OnPlateRemoved")
    self:RegisterEvent("PLAYER_TARGET_CHANGED", "OnPlatesTarget")
    self:RegisterEvent("UI_SCALE_CHANGED", "PlatesRestyle")
end

function KT:PlatesDeactivate()
    self.platesOn = false
    self:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
    self:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
    self:UnregisterEvent("PLAYER_TARGET_CHANGED")
    self:UnregisterEvent("UI_SCALE_CHANGED")
    self:PlatesReset()
end

-- Plates run while the tracker is active and Nameplate Icons is on; the
-- marker intake while Icons on Marked Mobs is on too.
function KT:SyncPlates()
    local want = self.isActive and self.db.PlateIcons == true
    if want and not self.platesOn then
        self:PlatesActivate()
    elseif not want and self.platesOn then
        self:PlatesDeactivate()
    end
    local markers = want and self.db.PlatePremark ~= false
    if markers and not self.markersOn then
        self:MarkersActivate()
    elseif not markers and self.markersOn then
        self:MarkersDeactivate()
    end
end

---------------------------------------------------------------------------------
-- Preview: two samples on the hostile target's plate
---------------------------------------------------------------------------------
function KT:PlatesPreview()
    if self.db.PlateIcons ~= true then
        self:PlatesPreviewEnd()
        return
    end
    EnsureLift()
    ReadScale()
    -- With the nameplate icons off, a settings write reaches no restyle.
    P.styleGen = P.styleGen + 1
    RegisterGuest()
    if not P.previewFrame then
        local frame = CreateFrame("Frame")
        P.placeSamples = function() KT:PlaceSamples() end
        frame:SetScript("OnEvent", function(_, event, unit)
            if event == "NAME_PLATE_UNIT_REMOVED" then
                if not issecretvalue(unit) and unit == P.sampleUnit then KT:ReleaseSamples() end
            elseif event == "NAME_PLATE_UNIT_ADDED" then
                if not P.sampleUnit then C_Timer.After(0, P.placeSamples) end
            else
                KT:PlaceSamples()
            end
        end)
        P.previewFrame = frame
    end
    local frame = P.previewFrame
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    frame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    self:PlaceSamples()
end

function KT:PutSample(i, member, unit, start, duration)
    local e = P.samples[i]
    if not e then
        e = BuildLive()
        e.kind = "sample"
        P.samples[i] = e
    end
    if not Attach(e, unit) then return end
    e.start, e.ready = i, start == nil
    StyleLive(e)
    RefeedLive(e)
    PaintIcon(e.icon, member)
    PaintCooldown(e.icon, start, duration)
    AddToRow(e, unit)
end

-- The player's own kick, ready, and a Mage's on a 30-second swipe.
function KT:PlaceSamples()
    self:ReleaseSamples()
    if not self.isPreview or self.db.PlateIcons ~= true then return end
    local unit = TargetPlate()
    if not unit or not IsHostile(unit) then return end
    local _, classToken = UnitClass("player")
    local specID = KE:GetPlayerSpecId()
    local kick = specID and KE:GetTrackedKickForSpec(specID)
    self:PutSample(1, { matchClass = classToken, specID = specID, interruptData = { id = kick and kick.id or 1766 } },
        unit)
    self:PutSample(2, { matchClass = "MAGE", specID = 62, interruptData = { id = 2139 } }, unit, GetTime(), SAMPLE_CD)
    P.sampleUnit = unit
    self:LayoutPlate(unit)
end

function KT:ReleaseSamples()
    local unit = P.sampleUnit
    P.sampleUnit = nil
    for i = 1, #P.samples do
        local e = P.samples[i]
        RemoveFromRow(e)
        Park(e)
        e.icon.cd:Clear()
    end
    if unit then self:RelinkPlate(unit) end
end

-- The Rails held off for the preview come back with it gone.
function KT:PlatesPreviewEnd()
    if P.previewFrame then P.previewFrame:UnregisterAllEvents() end
    self:ReleaseSamples()
    if self.platesOn then self:RailsResync() end
end
