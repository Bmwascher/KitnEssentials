-- ╔══════════════════════════════════════════════════════════╗
-- ║  WorldHighlightsEffects.lua                              ║
-- ║  Purpose: The four World Highlights effects on a frame,  ║
-- ║           the same over the world and on the page        ║
-- ║           previews.                                      ║
-- ║           Callers drive Effects.Step from one OnUpdate.  ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local CreateFrame = CreateFrame
local pairs = pairs
local sin, cos, sqrt, random = math.sin, math.cos, math.sqrt, math.random
local min, max, pi = math.min, math.max, math.pi

local MEDIA = "Interface\\AddOns\\KitnEssentials\\Media\\WorldHighlights\\"
local TWO_PI = pi * 2
local DEFAULT_STYLE = "sparkles"
local GOLD = { r = 1, g = 0.88, b = 0.52 }
local GRAY = { r = 0.62, g = 0.62, b = 0.62 }

local BASE = 48
local FAR_ALPHA, LOCKED_ALPHA, LOCKED_SPEED = 0.5, 0.55, 0.5
local FADE, BLEND, BURST_TIME, MAX_STEP = 0.3, 0.25, 0.5, 0.1
local GLINTS, COMETS, TAIL, RISERS = 10, 2, 6, 5

local GLINT_SPREAD_X, GLINT_SPREAD_Y = 0.9, 0.7
local GLINT_LIFE, GLINT_LIFE_MORE = 0.6, 0.8
local GLINT_SCALE, GLINT_SCALE_MORE = 0.5, 0.7
local GLINT_SIZE, GLINT_MIN, GLINT_GROW = 0.75, 0.35, 0.65
local GLINT_SPIN, GLINT_RISE, GLINT_WAIT = 2, 10, 0.6
local GLINT_HAZE, GLINT_HAZE_ALPHA = 2.2, 0.25

local RING_W, RING_H, GROUND_Y = 2.6, 0.95, -0.35
local COMET_RATE, COMET_GAP, COMET_SIZE, COMET_HAZE = 1.6, 0.09, 0.42, 1.8

local BEAM_W, BEAM_H, BEAM_ALPHA = 0.9, 3.6, 0.9
local RISER_RATE, RISER_HEIGHT, RISER_SIZE, RISER_SPREAD = 0.45, 3.2, 0.35, 0.5

local BRACKET_SIZE, BRACKET_FAR, BRACKET_NEAR = 0.8, 1.45, 0.95
local BRACKET_BREATH, BRACKET_RATE, BRACKET_SQUASH = 0.08, 2.5, 0.85
local CORNERS = {
    { -1, 1, 0, 1, 0, 1 }, { 1, 1, 1, 0, 0, 1 }, { 1, -1, 1, 0, 1, 0 }, { -1, -1, 0, 1, 1, 0 },
}

local BURST_FROM, BURST_GROW = 0.8, 3

local Effects = {}
KE.WorldHighlightsEffects = Effects

-- The longest a caller waits between two steps.
Effects.EFFECT_STEP = 1 / 60

local function Tex(fx, file, layer)
    local t = fx:CreateTexture(nil, layer or "ARTWORK")
    t:SetTexture(MEDIA .. file)
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
    t:SetBlendMode("ADD")
    t:Hide()
    return t
end

local function Respawn(glint, now)
    local angle, reach = random() * TWO_PI, sqrt(random())
    glint.x, glint.y = cos(angle) * reach * GLINT_SPREAD_X, sin(angle) * reach * GLINT_SPREAD_Y
    glint.life = GLINT_LIFE + GLINT_LIFE_MORE * random()
    glint.scale = GLINT_SCALE + GLINT_SCALE_MORE * random()
    glint.angle = random() * TWO_PI
    glint.spin = (random() - 0.5) * GLINT_SPIN
    glint.age = now and 0 or -GLINT_WAIT * random()
end

local function Approach(v, target, step)
    if v < target then return min(v + step, target) end
    return max(v - step, target)
end

local function Paint(t, fx, alpha)
    alpha = max(0, min(1, alpha))
    local r, g, b = fx.r, fx.g, fx.b
    if t._a == alpha and t._r == r and t._g == g and t._b == b then return end
    t._a, t._r, t._g, t._b = alpha, r, g, b
    t:SetVertexColor(r, g, b, alpha)
end

local function Place(t, fx, x, y, w, h)
    if t._x ~= x or t._y ~= y then
        t._x, t._y = x, y
        t:SetPoint("CENTER", fx, "CENTER", x, y)
    end
    w = max(w, 0.01)
    h = h and max(h, 0.01) or w
    if t._w ~= w or t._h ~= h then
        t._w, t._h = w, h
        t:SetSize(w, h)
    end
end

---------------------------------------------------------------------------------
-- Each style's textures, made the first time that style is used
---------------------------------------------------------------------------------
local BUILD = {}

function BUILD.sparkles(fx)
    fx.glow = Tex(fx, "glow", "BACKGROUND")
    local parts = { fx.glow }
    fx.glints = {}
    for i = 1, GLINTS do
        local glint = { tex = Tex(fx, "flare", "OVERLAY") }
        Respawn(glint)
        fx.glints[i] = glint
        parts[#parts + 1] = glint.tex
    end
    return parts
end

function BUILD.ring(fx)
    fx.ring = Tex(fx, "ring", "BORDER")
    local parts = { fx.ring }
    fx.comets = {}
    for c = 1, COMETS do
        local tail = {}
        for j = 1, TAIL do
            local t = Tex(fx, "glow", "ARTWORK")
            tail[j] = t
            parts[#parts + 1] = t
        end
        fx.comets[c] = tail
    end
    return parts
end

function BUILD.beam(fx)
    fx.beam = Tex(fx, "beam", "BORDER")
    local parts = { fx.beam }
    fx.risers = {}
    for i = 1, RISERS do
        local t = Tex(fx, "flare", "OVERLAY")
        t.lane = i / (RISERS + 1)
        fx.risers[i] = t
        parts[#parts + 1] = t
    end
    return parts
end

function BUILD.brackets(fx)
    fx.brackets = {}
    for i = 1, #CORNERS do
        local c = CORNERS[i]
        local t = Tex(fx, "bracket", "ARTWORK")
        t:SetTexCoord(c[3], c[4], c[5], c[6])
        fx.brackets[i] = t
    end
    return fx.brackets
end

---------------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------------
local DRAW = {}

function DRAW.sparkles(fx, a, B, step)
    Place(fx.glow, fx, 0, 0, B * GLINT_HAZE)
    Paint(fx.glow, fx, a * GLINT_HAZE_ALPHA)
    local glints = fx.glints
    for i = 1, GLINTS do
        local glint = glints[i]
        glint.age = glint.age + step
        if glint.age >= glint.life then Respawn(glint) end
        local age = max(glint.age, 0)
        local shine = glint.age > 0 and sin(pi * glint.age / glint.life) or 0
        local t = glint.tex
        Place(t, fx, glint.x * B, glint.y * B + GLINT_RISE * age,
            B * GLINT_SIZE * glint.scale * (GLINT_MIN + GLINT_GROW * shine))
        t:SetRotation(glint.angle + glint.spin * age)
        Paint(t, fx, a * shine)
    end
end

function DRAW.ring(fx, a, B)
    local gy = B * GROUND_Y
    Place(fx.ring, fx, 0, gy, B * RING_W, B * RING_H)
    Paint(fx.ring, fx, a)
    local rx, ry = B * RING_W / 2, B * RING_H / 2
    for c = 1, COMETS do
        local tail = fx.comets[c]
        local head = fx.time * COMET_RATE + (c - 1) * TWO_PI / COMETS
        for j = 1, TAIL do
            local an, fade = head - (j - 1) * COMET_GAP, 1 - (j - 1) / TAIL
            local t = tail[j]
            Place(t, fx, cos(an) * rx, gy + sin(an) * ry, B * COMET_SIZE * fade * COMET_HAZE)
            Paint(t, fx, a * fade)
        end
    end
end

function DRAW.beam(fx, a, B)
    local base = B * GROUND_Y
    local beam = fx.beam
    if beam._base ~= base then
        beam._base = base
        beam:SetPoint("BOTTOM", fx, "CENTER", 0, base)
    end
    local w, h = B * BEAM_W, B * BEAM_H
    if beam._w ~= w or beam._h ~= h then
        beam._w, beam._h = w, h
        beam:SetSize(w, h)
    end
    Paint(beam, fx, a * BEAM_ALPHA)
    for i = 1, RISERS do
        local t = fx.risers[i]
        local phase = (fx.time * RISER_RATE + i / RISERS) % 1
        local rise = sin(pi * phase)
        Place(t, fx, (t.lane - 0.5) * B * RISER_SPREAD, base + phase * B * RISER_HEIGHT, B * RISER_SIZE * rise)
        Paint(t, fx, a * rise)
    end
end

function DRAW.brackets(fx, a, B)
    local far = 1 - fx.lock
    local h = B * (BRACKET_NEAR + (BRACKET_FAR - BRACKET_NEAR) * far
        + far * BRACKET_BREATH * sin(fx.time * BRACKET_RATE))
    for i = 1, #CORNERS do
        local c = CORNERS[i]
        local t = fx.brackets[i]
        Place(t, fx, c[1] * h, c[2] * h * BRACKET_SQUASH, B * BRACKET_SIZE)
        Paint(t, fx, a)
    end
end

local function ShowParts(fx, style)
    if not fx.parts[style] then fx.parts[style] = BUILD[style](fx) end
    for key, list in pairs(fx.parts) do
        local show = key == style
        for i = 1, #list do list[i]:SetShown(show) end
    end
end

---------------------------------------------------------------------------------
-- API
---------------------------------------------------------------------------------
function Effects.Step(fx, elapsed)
    elapsed = min(elapsed, MAX_STEP)
    local slow = fx.locked and LOCKED_SPEED or 1
    fx.time = fx.time + elapsed * slow
    fx.appear = Approach(fx.appear, 1, elapsed / FADE)
    fx.lock = Approach(fx.lock, fx.ready and 1 or 0, elapsed / BLEND)
    local a = fx.appear * fx.alpha * (FAR_ALPHA + (1 - FAR_ALPHA) * fx.lock)
    if fx.locked then a = a * LOCKED_ALPHA end
    local B = BASE * fx.size
    DRAW[fx.style](fx, a, B, elapsed * slow)
    if fx.burstAge then
        fx.burstAge = fx.burstAge + elapsed
        local k = fx.burstAge / BURST_TIME
        if k >= 1 then
            fx.burstAge = nil
            fx.burst:Hide()
        else
            Place(fx.burst, fx, 0, 0, B * (BURST_FROM + k * BURST_GROW))
            fx.burst:SetVertexColor(1, 1, 1, min(1, (1 - k) * fx.alpha))
        end
    end
end

function Effects.New(parent, name)
    local fx = CreateFrame("Frame", name, parent)
    fx:SetSize(1, 1)
    fx.time, fx.appear, fx.lock, fx.alpha, fx.size = 0, 0, 0, 1, 1
    fx.r, fx.g, fx.b = GOLD.r, GOLD.g, GOLD.b
    fx.parts = {}
    fx.burst = Tex(fx, "ring", "OVERLAY")
    return fx
end

function Effects.Set(fx, style, alpha, size, ready, locked)
    if not BUILD[style] then style = DEFAULT_STYLE end
    if fx.style ~= style then
        fx.style = style
        ShowParts(fx, style)
    end
    local color = locked and GRAY or GOLD
    fx.r, fx.g, fx.b = color.r, color.g, color.b
    fx.alpha, fx.size = alpha, size
    fx.ready, fx.locked = ready and true or false, locked and true or false
end

function Effects.Start(fx)
    fx.appear, fx.burstAge = 0, nil
    fx.lock = fx.ready and 1 or 0
    fx.burst:Hide()
    local glints = fx.glints
    if glints then
        for i = 1, GLINTS do Respawn(glints[i]) end
    end
end

function Effects.Burst(fx)
    fx.burstAge = 0
    fx.burst:Show()
    local glints = fx.glints
    if glints then
        for i = 1, GLINTS do Respawn(glints[i], true) end
    end
end
