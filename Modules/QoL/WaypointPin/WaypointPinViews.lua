-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/QoL/WaypointPin/WaypointPinViews.lua            ║
-- ║  Purpose: Builds and paints the Waypoint Pin's frames    ║
-- ║           from values it is given. Reads no navigation.  ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local CreateColor, CreateFrame = CreateColor, CreateFrame
local UIParent = UIParent
local format = string.format
local ipairs, max, min, type = ipairs, math.max, math.min, type
local cos, pi, sin = math.cos, math.pi, math.sin

local V = {}
KE.WaypointPinViews = V

local MEDIA = "Interface\\AddOns\\KitnEssentials\\Media\\Waypoint\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local CHEVRON, CHECK, CROSS = MEDIA .. "chevron", MEDIA .. "check", MEDIA .. "cross"
local DOT, DOT_RING = MEDIA .. "circle_mask", MEDIA .. "circle_ring"
local SHAPES = {
    hex = { fill = MEDIA .. "waypoint_hex", ring = MEDIA .. "waypoint_hex_ring" },
    diamond = { fill = MEDIA .. "waypoint_diamond", ring = MEDIA .. "waypoint_diamond_ring" },
    dot = { fill = DOT, ring = DOT_RING },
}
local TOMBSTONE = "Navigation-Tombstone-Icon"

local PIN, MARK, CHECK_SHARE, FILL_ALPHA = 36, 12, 0.6, 0.2
local EDGE_ARROW, EDGE_GAP = 12, 2
local EDGE_RADIUS = PIN / 2 + EDGE_GAP + EDGE_ARROW / 2
-- The pin's square holds the marker and room for the edge arrow, so its clamp to
-- the screen keeps both in view.
local PIN_ROOM = PIN + 2 * (EDGE_GAP + EDGE_ARROW)
local BEAM_W, BEAM_H, BEAM_ALPHA, GROUND_W, GROUND_H = 2, 80, 0.55, 44, 12
local NAME_SIZE, SUB_SIZE, DIST_SIZE, TIME_SIZE, LINES_SIZE = 14, 11, 18, 11, 12
local SUB_GAP, ROW_GAP, TIME_GAP, LINES_GAP, BOX_GAP = 2, 3, 8, 4, 8
local LINES_MAX_H, INLINE_SUB_MAX = 150, 12
local DOWN_COUNT, DOWN_SIZE, DOWN_GAP, DOWN = 3, 14, 2, -pi / 2
local DOWN_LIFT = DOWN_COUNT * (DOWN_SIZE + DOWN_GAP)
local CHASE_STEP, CHASE_UP, CHASE_DOWN, CHASE_REST = 0.25, 0.3, 0.6, 0.6
local CHASE_LOW = 0.35
local HAIRLINE, CORNER, CORNER_THICK = 1.5, 13, 2
local BG = 14 / 255
local BARE_ROWS = { 0.35, 0.75, 1, 0.75, 0.35 }
local NAV_W, NAV_H, NAV_PAD, NAV_RIBBON_PAD, NAV_ICON, NAV_ARROW = 320, 40, 10, 30, 20, 14
local NAV_NAME, NAV_SUB, NAV_DIST, NAV_CLEAR = 14, 11, 16, 16
local STRIP_W, STRIP_PAD = 320, 10
local CUE_W, CUE_H, CUE_Y, CUE_ARROW, CUE_TEXT = 320, 60, 60, 18, 13

local STYLES = {
    ribbon = { width = 216, padX = 34, padY = 7, stem = true, accentYards = true, tripHeight = 2, tripSpan = 0.56 },
    brackets = { width = 176, padX = 10, padY = 8, stem = true, tripHeight = HAIRLINE, tripInset = 16 },
    bare = { width = 200, padX = 6, padY = 6 },
}

local function Art(texture, path)
    texture:SetTexture(path, nil, nil, "TRILINEAR")
    return texture
end

local function Text(parent, justify)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetJustifyH(justify or "CENTER")
    text:SetWordWrap(false)
    return text
end

-- A size read from a region is secret when its anchoring is.
local function Measured(value)
    if issecretvalue(value) or type(value) ~= "number" then return 0 end
    return value
end

---------------------------------------------------------------------------------
-- Bands: a horizontal gradient in, a flat middle and a gradient out
---------------------------------------------------------------------------------

local function NewBand(parent, layer)
    local band = {}
    for i = 1, 3 do
        band[i] = parent:CreateTexture(nil, layer)
        band[i]:SetTexture(WHITE)
    end
    return band
end

local function PaintBand(band, r, g, b, a)
    local clear, solid = CreateColor(r, g, b, 0), CreateColor(r, g, b, a)
    band[1]:SetGradient("HORIZONTAL", clear, solid)
    band[2]:SetVertexColor(r, g, b, a)
    band[3]:SetGradient("HORIZONTAL", solid, clear)
end

local function LayoutBand(band, parent, width, top, height, share)
    local edge = width * share
    band[1]:ClearAllPoints()
    band[1]:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, top)
    band[1]:SetSize(edge, height)
    band[2]:ClearAllPoints()
    band[2]:SetPoint("TOPLEFT", band[1], "TOPRIGHT")
    band[2]:SetSize(width - edge * 2, height)
    band[3]:ClearAllPoints()
    band[3]:SetPoint("TOPLEFT", band[2], "TOPRIGHT")
    band[3]:SetSize(edge, height)
end

local function ShowBand(band, shown)
    band[1]:SetShown(shown)
    band[2]:SetShown(shown)
    band[3]:SetShown(shown)
end

---------------------------------------------------------------------------------
-- Pin
---------------------------------------------------------------------------------

function V.NewPin()
    local pin = CreateFrame("Frame", "KE_WaypointPin", UIParent)
    pin:SetSize(PIN_ROOM, PIN_ROOM)
    pin:SetClampedToScreen(true)
    pin:EnableMouse(false)
    pin:Hide()

    local marker = CreateFrame("Frame", nil, pin)
    marker:SetSize(PIN, PIN)
    marker:SetPoint("CENTER", pin, "CENTER")
    pin.marker = marker
    marker.fill = marker:CreateTexture(nil, "ARTWORK")
    marker.fill:SetAllPoints()
    marker.ring = marker:CreateTexture(nil, "ARTWORK", nil, 1)
    marker.ring:SetAllPoints()
    marker.mark = marker:CreateTexture(nil, "ARTWORK", nil, 2)
    marker.mark:SetSize(MARK, MARK)
    marker.mark:SetPoint("CENTER")
    marker.markText = Text(marker)
    marker.markText:SetPoint("CENTER")
    marker.check = Art(marker:CreateTexture(nil, "ARTWORK", nil, 2), CHECK)
    marker.check:SetSize(PIN * CHECK_SHARE, PIN * CHECK_SHARE)
    marker.check:SetPoint("CENTER")
    marker.check:SetVertexColor(BG, BG, BG)
    marker.check:Hide()
    marker.beam = marker:CreateTexture(nil, "BACKGROUND")
    marker.beam:SetTexture(WHITE)
    marker.beam:SetSize(BEAM_W, BEAM_H)
    marker.beam:SetPoint("TOP", marker, "BOTTOM")
    marker.ground = Art(marker:CreateTexture(nil, "BACKGROUND"), DOT_RING)
    marker.ground:SetSize(GROUND_W, GROUND_H)
    marker.ground:SetPoint("CENTER", marker.beam, "BOTTOM")
    marker.edge = Art(marker:CreateTexture(nil, "OVERLAY"), CHEVRON)
    marker.edge:SetSize(EDGE_ARROW, EDGE_ARROW)
    marker.edge:Hide()

    pin.stem = pin:CreateTexture(nil, "ARTWORK")
    pin.stem:SetTexture(WHITE)

    -- A dim marker must not dim the numbers.
    local box = CreateFrame("Frame", nil, pin)
    box:SetIgnoreParentAlpha(true)
    box:EnableMouse(false)
    pin.box = box
    box.name = Text(box)
    box.sub = Text(box)
    box.sub:SetTextColor(0.77, 0.79, 0.82)
    box.row = CreateFrame("Frame", nil, box)
    box.row:SetHeight(DIST_SIZE)
    box.dist = Text(box.row, "LEFT")
    box.dist:SetPoint("LEFT", box.row, "LEFT")
    box.time = Text(box.row, "LEFT")
    box.time:SetPoint("BOTTOMLEFT", box.dist, "BOTTOMRIGHT", TIME_GAP, 0)
    box.time:SetTextColor(0.83, 0.84, 0.87)
    box.linesClip = CreateFrame("Frame", nil, box)
    box.linesClip:SetClipsChildren(true)
    box.lines = Text(box.linesClip)
    box.lines:SetPoint("TOP", box.linesClip, "TOP")
    box.lines:SetWordWrap(true)
    box.lines:SetTextColor(0.9, 0.91, 0.93)
    box.tripBack = box:CreateTexture(nil, "ARTWORK")
    box.tripBack:SetTexture(WHITE)
    box.tripBack:SetVertexColor(1, 1, 1, 0.28)
    box.tripFill = box:CreateTexture(nil, "ARTWORK", nil, 1)
    box.tripFill:SetTexture(WHITE)
    return pin
end

local function BuildRibbon(box)
    if box.ribbonFill then return end
    box.ribbonFill = NewBand(box, "BACKGROUND")
    box.ribbonTop = NewBand(box, "BORDER")
    box.ribbonBottom = NewBand(box, "BORDER")
end

local function BuildBrackets(box)
    if box.bracketFill then return end
    box.bracketFill = box:CreateTexture(nil, "BACKGROUND")
    box.bracketFill:SetTexture(WHITE)
    box.bracketFill:SetAllPoints()
    box.corners = {}
    for _, point in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
        local across = box:CreateTexture(nil, "BORDER")
        across:SetTexture(WHITE)
        across:SetPoint(point)
        across:SetSize(CORNER, CORNER_THICK)
        local along = box:CreateTexture(nil, "BORDER")
        along:SetTexture(WHITE)
        along:SetPoint(point)
        along:SetSize(CORNER_THICK, CORNER)
        box.corners[#box.corners + 1] = across
        box.corners[#box.corners + 1] = along
    end
end

-- SetGradient is linear, so a soft oval is stacked rows of horizontal bands.
local function BuildBare(box)
    if box.bareRows then return end
    box.bareRows = {}
    for i = 1, #BARE_ROWS do box.bareRows[i] = NewBand(box, "BACKGROUND") end
end

local function ShowStyleParts(box, style)
    if box.ribbonFill then
        ShowBand(box.ribbonFill, style == "ribbon")
        ShowBand(box.ribbonTop, style == "ribbon")
    end
    if box.bracketFill then
        box.bracketFill:SetShown(style == "brackets")
        for _, corner in ipairs(box.corners) do corner:SetShown(style == "brackets") end
    end
    if box.bareRows then
        for _, row in ipairs(box.bareRows) do ShowBand(row, style == "bare") end
    end
end

local function UpdateTripParts(pin)
    local box, look = pin.box, pin.look
    local st = STYLES[look.style]
    local shown = look.trip and st.tripHeight ~= nil and pin.tripValue ~= nil and not pin.arrived
    box.tripBack:SetShown(shown)
    if look.style == "ribbon" and box.ribbonBottom then
        ShowBand(box.ribbonBottom, not look.trip)
    end
    if not shown then
        box.tripFill:Hide()
        return
    end
    local span = st.tripSpan and st.width * st.tripSpan or st.width - st.tripInset * 2
    box.tripBack:ClearAllPoints()
    box.tripBack:SetPoint("BOTTOM", box, "BOTTOM")
    box.tripBack:SetSize(span, st.tripHeight)
    box.tripFill:ClearAllPoints()
    box.tripFill:SetPoint("BOTTOMLEFT", box.tripBack, "BOTTOMLEFT")
    box.tripFill:SetHeight(st.tripHeight)
    local width = span * pin.tripValue
    box.tripFill:SetWidth(max(width, 0.001))
    box.tripFill:SetShown(width > 0)
end

local function FitBox(pin)
    local box, look = pin.box, pin.look
    local st = STYLES[look.style]
    local inner = st.width - st.padX * 2
    local height = st.padY * 2 + NAME_SIZE + ROW_GAP + DIST_SIZE

    box.name:ClearAllPoints()
    box.name:SetPoint("TOP", box, "TOP", 0, -st.padY)
    box.name:SetWidth(inner)
    box.sub:ClearAllPoints()
    box.sub:SetPoint("TOP", box.name, "BOTTOM", 0, -SUB_GAP)
    box.sub:SetWidth(inner)
    box.row:ClearAllPoints()
    if box.sub:IsShown() then
        height = height + SUB_SIZE + SUB_GAP
        box.row:SetPoint("TOP", box.sub, "BOTTOM", 0, -ROW_GAP)
    else
        box.row:SetPoint("TOP", box.name, "BOTTOM", 0, -ROW_GAP)
    end
    box.linesClip:ClearAllPoints()
    box.linesClip:SetPoint("TOP", box.row, "BOTTOM", 0, -LINES_GAP)
    box.lines:SetWidth(inner)
    local linesHeight = box.lines:IsShown() and min(Measured(box.lines:GetStringHeight()), LINES_MAX_H) or 0
    box.linesClip:SetSize(inner, max(linesHeight, 1))
    if linesHeight > 0 then height = height + LINES_GAP + linesHeight end
    box:SetSize(st.width, height)

    if look.style == "ribbon" then
        LayoutBand(box.ribbonFill, box, st.width, 0, height, 0.22)
        LayoutBand(box.ribbonTop, box, st.width, 0, HAIRLINE, 0.3)
        LayoutBand(box.ribbonBottom, box, st.width, HAIRLINE - height, HAIRLINE, 0.3)
    elseif look.style == "bare" then
        local rowHeight = height / #BARE_ROWS
        for i, row in ipairs(box.bareRows) do
            LayoutBand(row, box, st.width, -(i - 1) * rowHeight, rowHeight, 0.3)
        end
    end
    UpdateTripParts(pin)
end

local function UpdateRow(box)
    local width = Measured(box.dist:GetStringWidth())
    local timeText = box.time:GetText()
    if timeText and timeText ~= "" then width = width + TIME_GAP + Measured(box.time:GetStringWidth()) end
    box.row:SetWidth(max(width, 1))
end

-- look = { style, shape, face, outline, r, g, b, cardAlpha, trip, card }
function V.ApplyLook(pin, look)
    pin.look = look
    local box, marker = pin.box, pin.marker
    local r, g, b = look.r, look.g, look.b
    local shape = SHAPES[look.shape] or SHAPES.hex
    local st = STYLES[look.style]

    Art(marker.fill, shape.fill):SetVertexColor(r, g, b, pin.arrived and 1 or FILL_ALPHA)
    Art(marker.ring, shape.ring):SetVertexColor(r, g, b, 1)
    marker.beam:SetVertexColor(r, g, b, BEAM_ALPHA)
    marker.ground:SetVertexColor(r, g, b, 1)
    marker.edge:SetVertexColor(r, g, b, 1)
    pin.stem:SetVertexColor(r, g, b, 1)
    box.tripFill:SetVertexColor(r, g, b, 1)
    KE:ApplyFontToText(marker.markText, look.face, MARK + 2, look.outline)
    marker.markText:SetTextColor(r, g, b, 1)
    if marker.markKind == "corpse" then marker.mark:SetVertexColor(r, g, b, 1) end
    if marker.markKind == "dot" then marker.mark:SetVertexColor(r, g, b, 1) end

    KE:ApplyFontToText(box.name, look.face, NAME_SIZE, look.outline)
    KE:ApplyFontToText(box.sub, look.face, SUB_SIZE, look.outline)
    KE:ApplyFontToText(box.dist, look.face, DIST_SIZE, look.outline)
    KE:ApplyFontToText(box.time, look.face, TIME_SIZE, look.outline)
    KE:ApplyFontToText(box.lines, look.face, LINES_SIZE, look.outline)
    if st.accentYards then
        box.dist:SetTextColor(r, g, b, 1)
    else
        box.dist:SetTextColor(1, 1, 1, 1)
    end

    if look.style == "ribbon" then
        BuildRibbon(box)
        PaintBand(box.ribbonFill, BG, BG, BG, look.cardAlpha * 0.94)
        PaintBand(box.ribbonTop, r, g, b, 1)
        PaintBand(box.ribbonBottom, r, g, b, 1)
    elseif look.style == "brackets" then
        BuildBrackets(box)
        box.bracketFill:SetVertexColor(BG, BG, BG, look.cardAlpha * 0.68)
        for _, corner in ipairs(box.corners) do corner:SetVertexColor(r, g, b, 1) end
    else
        BuildBare(box)
        for i, row in ipairs(box.bareRows) do
            PaintBand(row, 0, 0, 0, look.cardAlpha * 0.53 * BARE_ROWS[i])
        end
    end
    if box.ribbonBottom and look.style ~= "ribbon" then ShowBand(box.ribbonBottom, false) end
    ShowStyleParts(box, look.style)
    box:SetShown(look.card)
    FitBox(pin)
    UpdateRow(box)
end

function V.SetLabels(pin, name, sub)
    local box = pin.box
    if sub and #sub <= INLINE_SUB_MAX then
        box.name:SetText(name .. "  |cffc4c9d2\194\183 " .. sub .. "|r")
        box.sub:Hide()
    else
        box.name:SetText(name)
        box.sub:SetText(sub or "")
        box.sub:SetShown(sub ~= nil)
    end
    FitBox(pin)
end

-- kind is "quest", "corpse", "dot" or "stop"; icon, when given, replaces it.
local function PaintMark(holder, kind, value, icon, r, g, b)
    holder.markKind = kind
    holder.markText:SetShown(not icon and (kind == "quest" or kind == "stop"))
    holder.mark:SetShown(icon ~= nil or kind == "corpse" or kind == "dot")
    if icon then
        holder.mark:SetTexture(icon)
        holder.mark:SetDesaturated(false)
        holder.mark:SetVertexColor(1, 1, 1, 1)
    elseif kind == "corpse" then
        holder.mark:SetAtlas(TOMBSTONE)
        holder.mark:SetDesaturated(true)
        holder.mark:SetVertexColor(r, g, b, 1)
    elseif kind == "dot" then
        Art(holder.mark, DOT)
        holder.mark:SetDesaturated(false)
        holder.mark:SetVertexColor(r, g, b, 1)
    else
        holder.markText:SetText(kind == "quest" and "!" or value)
    end
end

function V.SetMark(pin, bar, kind, value, icon)
    local look = pin.look
    PaintMark(pin.marker, kind, value, icon, look.r, look.g, look.b)
    PaintMark(bar, kind, value, icon, look.r, look.g, look.b)
end

function V.SetYards(pin, text)
    pin.box.dist:SetText(text)
    UpdateRow(pin.box)
end

function V.SetTime(pin, text, dim)
    pin.box.time:SetText(text or "")
    pin.box.time:SetAlpha(dim and 0.5 or 1)
    UpdateRow(pin.box)
end

function V.SetTrip(pin, fill)
    pin.tripValue = fill
    UpdateTripParts(pin)
end

function V.SetLines(pin, text)
    local box = pin.box
    box.lines:SetText(text or "")
    box.lines:SetShown(text ~= nil)
    FitBox(pin)
end

function V.SetArrived(pin, on)
    local marker, look = pin.marker, pin.look
    pin.arrived = on
    marker.check:SetShown(on)
    if on then
        marker.mark:Hide()
        marker.markText:Hide()
        pin.box.lines:Hide()
    end
    marker.fill:SetVertexColor(look.r, look.g, look.b, on and 1 or FILL_ALPHA)
    FitBox(pin)
end

function V.SetGround(pin, on)
    pin.marker.beam:SetShown(on)
    pin.marker.ground:SetShown(on)
end

function V.SetMarkerPose(pin, scale, lift)
    local marker = pin.marker
    marker:SetScale(scale)
    marker:ClearAllPoints()
    marker:SetPoint("CENTER", pin, "CENTER", 0, lift)
end

-- The ground lift moves the pin itself, so its clamp to the screen covers the marker.
function V.AnchorPin(pin, frame, lift)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", frame, "CENTER", 0, lift)
end

-- angle points from the screen's center toward the spot off screen; nil hides it.
function V.SetEdgeArrow(pin, angle)
    local edge = pin.marker.edge
    edge:SetShown(angle ~= nil)
    if not angle then return end
    edge:SetRotation(angle)
    edge:ClearAllPoints()
    edge:SetPoint("CENTER", pin.marker, "CENTER", cos(angle) * EDGE_RADIUS, sin(angle) * EDGE_RADIUS)
end

-- side is where the spot lies off screen, or nil on screen; the box sits inward.
function V.PlaceBox(pin, side, down)
    local box, marker = pin.box, pin.marker
    local st = STYLES[pin.look.style]
    -- Off screen the engine pushes the box back inside at a corner.
    box:SetClampedToScreen(side ~= nil)
    box:ClearAllPoints()
    if side == "right" then
        box:SetPoint("RIGHT", marker, "LEFT", -BOX_GAP, 0)
    elseif side == "left" then
        box:SetPoint("LEFT", marker, "RIGHT", BOX_GAP, 0)
    elseif side == "top" then
        box:SetPoint("TOP", marker, "BOTTOM", 0, -BOX_GAP)
    elseif side == "bottom" then
        box:SetPoint("BOTTOM", marker, "TOP", 0, BOX_GAP)
    else
        box:SetPoint("BOTTOM", marker, "TOP", 0, BOX_GAP + (down and DOWN_LIFT or 0))
    end
    local stem = not side and not down and st.stem and pin.look.card
    pin.stem:SetShown(stem == true)
    if stem then
        pin.stem:ClearAllPoints()
        pin.stem:SetPoint("BOTTOM", marker, "TOP")
        pin.stem:SetPoint("TOP", box, "BOTTOM")
        pin.stem:SetWidth(KE:PixelSnap(HAIRLINE))
    end
end

---------------------------------------------------------------------------------
-- Downward Arrows
---------------------------------------------------------------------------------

local function AddChaseStep(group, order, from, to, duration)
    local step = group:CreateAnimation("Alpha")
    step:SetOrder(order)
    step:SetFromAlpha(from)
    step:SetToAlpha(to)
    step:SetDuration(duration)
end

-- Each loop lasts the same time on every arrow, so the chase never drifts.
local function NewDownArrows(pin)
    pin.down = {}
    for i = 1, DOWN_COUNT do
        local arrow = Art(pin:CreateTexture(nil, "ARTWORK"), CHEVRON)
        arrow:SetSize(DOWN_SIZE, DOWN_SIZE)
        arrow:SetPoint("BOTTOM", pin.marker, "TOP", 0, BOX_GAP + (i - 1) * (DOWN_SIZE + DOWN_GAP))
        arrow:SetRotation(DOWN)
        local delay = (DOWN_COUNT - i) * CHASE_STEP
        local group = arrow:CreateAnimationGroup()
        group:SetLooping("REPEAT")
        if delay > 0 then AddChaseStep(group, 1, CHASE_LOW, CHASE_LOW, delay) end
        AddChaseStep(group, 2, CHASE_LOW, 1, CHASE_UP)
        AddChaseStep(group, 3, 1, CHASE_LOW, CHASE_DOWN)
        AddChaseStep(group, 4, CHASE_LOW, CHASE_LOW, CHASE_REST - delay)
        arrow.chase = group
        pin.down[i] = arrow
    end
end

function V.SetDown(pin, on)
    if not on and not pin.down then return end
    if not pin.down then NewDownArrows(pin) end
    local look = pin.look
    for _, arrow in ipairs(pin.down) do
        arrow:SetVertexColor(look.r, look.g, look.b, 1)
        arrow:SetShown(on)
        if on then arrow.chase:Play() else arrow.chase:Stop() end
    end
end

---------------------------------------------------------------------------------
-- Navigator Bar
---------------------------------------------------------------------------------

function V.NewBar(onClear)
    local bar = CreateFrame("Frame", "KE_WaypointPinBar", UIParent)
    bar:SetSize(NAV_W, NAV_H)
    bar:SetClampedToScreen(true)
    bar:EnableMouse(false)
    bar:Hide()
    bar.band = NewBand(bar, "BACKGROUND")
    bar.hairline = NewBand(bar, "BORDER")
    LayoutBand(bar.band, bar, NAV_W, 0, NAV_H, 0.14)
    LayoutBand(bar.hairline, bar, NAV_W, 0, HAIRLINE, 0.22)
    bar.flat = bar:CreateTexture(nil, "BACKGROUND")
    bar.flat:SetTexture(WHITE)
    bar.flat:SetAllPoints()
    bar.edges = {}
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local edge = bar:CreateTexture(nil, "BORDER")
        edge:SetTexture(WHITE)
        edge:SetPoint(side[1])
        edge:SetPoint(side[2])
        bar.edges[#bar.edges + 1] = edge
    end
    bar.edges[1]:SetHeight(1)
    bar.edges[2]:SetHeight(1)
    bar.edges[3]:SetWidth(1)
    bar.edges[4]:SetWidth(1)

    bar.iconHolder = CreateFrame("Frame", nil, bar)
    bar.iconHolder:SetSize(NAV_ICON, NAV_ICON)
    bar.fill = bar.iconHolder:CreateTexture(nil, "ARTWORK")
    bar.fill:SetAllPoints()
    bar.ring = bar.iconHolder:CreateTexture(nil, "ARTWORK", nil, 1)
    bar.ring:SetAllPoints()
    bar.mark = bar.iconHolder:CreateTexture(nil, "ARTWORK", nil, 2)
    bar.mark:SetSize(NAV_ICON / 2, NAV_ICON / 2)
    bar.mark:SetPoint("CENTER")
    bar.markText = Text(bar.iconHolder)
    bar.markText:SetPoint("CENTER")

    local clear = CreateFrame("Button", nil, bar)
    clear:SetSize(NAV_CLEAR, NAV_CLEAR)
    clear:EnableMouse(true)
    clear:SetScript("OnClick", onClear)
    clear.icon = Art(clear:CreateTexture(nil, "ARTWORK"), CROSS)
    clear.icon:SetAllPoints()
    clear.icon:SetVertexColor(0.78, 0.8, 0.83)
    clear:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Clear the waypoint")
        GameTooltip:Show()
    end)
    clear:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bar.clear = clear

    bar.dist = Text(bar, "RIGHT")
    bar.chevron = Art(bar:CreateTexture(nil, "ARTWORK"), CHEVRON)
    bar.chevron:SetSize(NAV_ARROW, NAV_ARROW)
    bar.name = Text(bar, "LEFT")
    bar.sub = Text(bar, "LEFT")
    bar.sub:SetTextColor(0.77, 0.79, 0.82)
    return bar
end

function V.ApplyBarLook(bar, look)
    local r, g, b = look.r, look.g, look.b
    local shape = SHAPES[look.shape] or SHAPES.hex
    local style = look.style
    local pad = style == "ribbon" and NAV_RIBBON_PAD or NAV_PAD

    PaintBand(bar.band, BG, BG, BG, 0.8)
    PaintBand(bar.hairline, r, g, b, 1)
    ShowBand(bar.band, style == "ribbon")
    ShowBand(bar.hairline, style == "ribbon")
    bar.flat:SetVertexColor(BG, BG, BG, 0.58)
    bar.flat:SetShown(style == "brackets")
    for _, edge in ipairs(bar.edges) do
        edge:SetVertexColor(r, g, b, 1)
        edge:SetShown(style == "brackets")
    end

    Art(bar.fill, shape.fill):SetVertexColor(r, g, b, FILL_ALPHA)
    Art(bar.ring, shape.ring):SetVertexColor(r, g, b, 1)
    bar.markText:SetTextColor(r, g, b, 1)
    if bar.markKind == "corpse" or bar.markKind == "dot" then bar.mark:SetVertexColor(r, g, b, 1) end
    bar.chevron:SetVertexColor(r, g, b, 1)
    KE:ApplyFontToText(bar.markText, look.face, NAV_SUB + 1, look.outline)
    KE:ApplyFontToText(bar.name, look.face, NAV_NAME, look.outline)
    KE:ApplyFontToText(bar.sub, look.face, NAV_SUB, look.outline)
    KE:ApplyFontToText(bar.dist, look.face, NAV_DIST, look.outline)
    bar.dist:SetTextColor(r, g, b, 1)

    bar.iconHolder:ClearAllPoints()
    bar.iconHolder:SetPoint("LEFT", bar, "LEFT", pad, 0)
    bar.clear:ClearAllPoints()
    bar.clear:SetPoint("RIGHT", bar, "RIGHT", -pad / 2, 0)
    bar.dist:ClearAllPoints()
    bar.dist:SetPoint("RIGHT", bar.clear, "LEFT", -NAV_PAD / 2, 0)
    bar.chevron:ClearAllPoints()
    bar.chevron:SetPoint("RIGHT", bar.dist, "LEFT", -NAV_PAD / 2, 0)
    bar.name:ClearAllPoints()
    bar.name:SetPoint("TOPLEFT", bar.iconHolder, "TOPRIGHT", NAV_PAD, 2)
    bar.name:SetPoint("RIGHT", bar.chevron, "LEFT", -NAV_PAD / 2, 0)
    bar.sub:ClearAllPoints()
    bar.sub:SetPoint("TOPLEFT", bar.name, "BOTTOMLEFT", 0, -1)
    bar.sub:SetPoint("RIGHT", bar.name, "RIGHT")
end

function V.SetBar(bar, name, sub, yardsText)
    bar.name:SetText(name)
    bar.sub:SetText(sub or "")
    bar.dist:SetText(yardsText)
end

function V.SetBarYards(bar, yardsText)
    bar.dist:SetText(yardsText)
end

-- A nil angle hides the chevron, as on arrival.
function V.SetBarAngle(bar, angle)
    bar.chevron:SetShown(angle ~= nil)
    if angle then bar.chevron:SetRotation(angle) end
end

---------------------------------------------------------------------------------
-- Objectives strip and Behind You cue
---------------------------------------------------------------------------------

function V.NewStrip()
    local strip = CreateFrame("Frame", nil, UIParent)
    strip:SetSize(STRIP_W, 1)
    strip:EnableMouse(false)
    strip:SetClipsChildren(true)
    strip:Hide()
    strip.text = Text(strip, "LEFT")
    strip.text:SetWordWrap(true)
    strip.text:SetPoint("TOPLEFT", strip, "TOPLEFT", STRIP_PAD, -4)
    strip.text:SetWidth(STRIP_W - STRIP_PAD * 2)
    return strip
end

-- With the bar off the strip takes the bar's position.
function V.SetStrip(strip, text, bar, barShown, look)
    strip:SetShown(text ~= nil)
    if not text then return end
    KE:ApplyFontToText(strip.text, look.face, LINES_SIZE, look.outline)
    strip.text:SetText(text)
    strip:SetHeight(min(Measured(strip.text:GetStringHeight()) + 8, LINES_MAX_H))
    strip:ClearAllPoints()
    if barShown then
        strip:SetPoint("TOP", bar, "BOTTOM", 0, -2)
    else
        strip:SetPoint("TOP", bar, "TOP")
    end
end

function V.NewCue()
    local cue = CreateFrame("Frame", nil, UIParent)
    cue:SetSize(CUE_W, CUE_H)
    cue:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, CUE_Y)
    cue:EnableMouse(false)
    cue:Hide()
    cue.arrow = Art(cue:CreateTexture(nil, "ARTWORK"), CHEVRON)
    cue.arrow:SetSize(CUE_ARROW, CUE_ARROW)
    cue.arrow:SetPoint("TOP")
    cue.arrow:SetRotation(DOWN)
    cue.text = Text(cue)
    cue.text:SetPoint("TOP", cue.arrow, "BOTTOM", 0, -2)
    cue.yards = Text(cue)
    cue.yards:SetPoint("TOP", cue.text, "BOTTOM", 0, -2)
    return cue
end

function V.ApplyCueLook(cue, look)
    cue.arrow:SetVertexColor(look.r, look.g, look.b, 1)
    KE:ApplyFontToText(cue.text, look.face, CUE_TEXT, look.outline)
    cue.text:SetText("Behind you")
    KE:ApplyFontToText(cue.yards, look.face, CUE_TEXT, look.outline)
    cue.yards:SetTextColor(look.r, look.g, look.b, 1)
end

function V.SetCue(cue, yardsText)
    cue.yards:SetText(yardsText)
end

function V.ColorCounts(text, r, g, b)
    local hex = format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
    return (text:gsub("(%d+/%d+)", hex .. "%1|r"))
end
