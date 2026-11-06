-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/QoL/WaypointPin/WaypointPin.lua                 ║
-- ║  Module: Waypoint Pin                                    ║
-- ║  Purpose: Rides the game's tracked-target marker with a  ║
-- ║           name, yards and travel time, on and off screen.║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@class WaypointPin: AceModule, AceEvent-3.0
local WP = KitnEssentials:NewModule("WaypointPin", "AceEvent-3.0")

local Rules, W, V, Links = KE.WaypointRules, KE.Waypoint, KE.WaypointPinViews, KE.WaypointPinLinks

---------------------------------------------------------------------------------
-- Constants
---------------------------------------------------------------------------------
local C_Map, C_Navigation, C_QuestLog = C_Map, C_Navigation, C_QuestLog
local C_SuperTrack, C_Timer = C_SuperTrack, C_Timer
local Enum = Enum
local GetTime, InCombatLockdown, IsInInstance = GetTime, InCombatLockdown, IsInInstance
local IsSecureCmd, PlaySoundFile = IsSecureCmd, PlaySoundFile
local SlashCmdList, UIParent, WorldFrame = SlashCmdList, UIParent, WorldFrame
local format, ipairs, pairs, tostring, type, wipe = string.format, ipairs, pairs, tostring, type, wipe
local abs, atan2, floor, min = math.abs, math.atan2, math.floor, math.min

-- Whether the pin may run inside dungeons and raids on this client.
WP.INSTANCES_SUPPORTED = false
WP.previewState = "Off"

local TICK = 0.1
local COMBAT_FADE = 0.4
local FAR_YARDS, FAR_SHRINK = 400, 0.35
local FADE_FLOOR = 0.25
local GROUND_LIFT = 98
local HOLD_Y = 100
local NEAR_MARGIN = 20
local ANGLE_STEP = 0.02
local PIN_STRATA = "LOW"
local PARTS = { "Icon", "DistanceText", "IconBorder", "Arrow" }
local WAY_COMMAND, WAY_KEY = "/way", "/WAY"
local DOT = "\194\183"

local YARDS_TEXT = "%d yd"
local TEXT_QUEST, TEXT_MAP_PIN = "Quest", "Map Pin"
local TEXT_CORPSE, TEXT_OTHER = "Your Corpse", "Waypoint"
local TEXT_ARRIVED = "Arrived"
local TEXT_USAGE = "Usage: /way [#mapID] x y [label]"
local TEXT_NO_MAP = Rules.TEXT_NO_MAP
local TEXT_PLACED = "Waypoint placed: %s (%.1f, %.1f)"

local SAMPLE_NAME, SAMPLE_SUB = "Mage Trainer", "Stormwind City"
local SAMPLE_YARDS, SAMPLE_TIME = "312 yd", "~45 s"
local SAMPLE_TRIP, SAMPLE_ANGLE = 0.6, math.pi / 2

---------------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------------
local pin, bar, cue, strip
local look = {}
local target = {}
local targetKey
local ticker, ticks, lastSampleAt = nil, 0, nil
local partsFrame, attached, attachedParent, offsetFrame
local holding, holdGen, holdX, holdY, holdStale = false, 0, nil, nil, false
local holdScale
local inCombat = false
local travel, arrival, tripStart
local wasClose, reached, questSounded = false, false, false
local fadeNear, yardsText = 1, ""
local lastSide, lastDown, lastClamped, lastWhole, lastScale, lastLift, lastAngle, lastEdge
local lastPlace, lastBox, lastStrip, lastTime, lastDim
local redrawQueued, questEvent, trackOnClose, mapHooked, wayRegistered = false, false, false, false, false

---------------------------------------------------------------------------------
-- DB Helper
---------------------------------------------------------------------------------
function WP:UpdateDB()
    self.db = KE.db.profile.WaypointPin
end

function WP:OnInitialize()
    self:UpdateDB()
    self:SetEnabledState(false)
end

---------------------------------------------------------------------------------
-- What the pin is following
---------------------------------------------------------------------------------
local function IsPlain(value)
    return not issecretvalue(value)
end

local function ReadText(value)
    if issecretvalue(value) or type(value) ~= "string" or value == "" then return nil end
    return value
end

local function ForgetDrawn()
    lastSide, lastDown, lastClamped, lastWhole = false, nil, nil, nil
    lastScale, lastLift, lastAngle, lastEdge = nil, nil, nil, nil
    lastPlace, lastBox, lastStrip = false, false, false
    lastTime, lastDim = false, nil
end

local function ResetTarget()
    travel, arrival = Rules.NewTravel(), Rules.NewArrival()
    tripStart, lastSampleAt = nil, nil
    wasClose, reached, questSounded = false, false, false
    holdX, holdY, holdScale = nil, nil, nil
    fadeNear, yardsText = 1, ""
    ForgetDrawn()
end

local function CategoryOf(kind)
    if issecretvalue(kind) or kind == nil then return nil end
    local kinds = Enum.SuperTrackingType
    if kind == kinds.Quest then return "quest" end
    if kind == kinds.UserWaypoint then return "user" end
    if kind == kinds.Corpse then return "corpse" end
    return "other"
end

local function ReadCategory()
    return CategoryOf(C_SuperTrack.GetHighestPrioritySuperTrackingType())
end

local function ReadQuestID()
    local id = C_SuperTrack.GetSuperTrackedQuestID()
    if issecretvalue(id) or type(id) ~= "number" then return nil end
    return id
end

-- What identifies the tracked target, or nil when the game gives no id for it:
-- scenario steps, party members, a secret id.
local function ReadIdentity(category)
    if category == "quest" then
        local id = ReadQuestID()
        return id and ("quest:" .. id)
    end
    if category == "corpse" then return "corpse" end
    if category == "user" then
        local point = C_Map.GetUserWaypoint()
        local position = point and point.position
        if not position then return nil end
        return format("user:%s:%.4f:%.4f", tostring(point.uiMapID), position.x, position.y)
    end
    local kind = C_SuperTrack.GetHighestPrioritySuperTrackingType()
    local kinds = Enum.SuperTrackingType
    local first, second
    if kind == kinds.MapPin then
        first, second = C_SuperTrack.GetSuperTrackedMapPin()
    elseif kind == kinds.Content then
        first, second = C_SuperTrack.GetSuperTrackedContent()
    elseif kind == kinds.Vignette then
        first = C_SuperTrack.GetSuperTrackedVignette()
    end
    if issecretvalue(first) or issecretvalue(second) or first == nil then return nil end
    return format("other:%s:%s:%s", tostring(kind), tostring(first), tostring(second))
end

-- Every event that can change the target comes through here, and only the rule
-- decides. Nothing else touches the key.
local function StepTarget(event)
    local category = ReadCategory()
    local identity = category and ReadIdentity(category)
    local isNew
    targetKey, isNew = Rules.TargetStep(targetKey, event, category, identity)
    if holding then holdStale = Rules.HoldStale(holdStale, event, isNew, identity) end
    if isNew then ResetTarget() end
    return category
end

local function ReadUserTarget()
    local point = C_Map.GetUserWaypoint()
    local map = point and point.uiMapID
    local placed, details = W.GetPlaced()
    local routeTitle, at, count, nextTitle = W.GetRoute()

    target.name = placed and placed.title or TEXT_MAP_PIN
    target.map, target.details = map, details
    target.source = placed and placed.source
    target.icon = placed and placed.icon
    target.isRoute = routeTitle ~= nil
    target.stop = at
    target.mark = routeTitle and "stop" or "dot"

    if routeTitle then
        target.sub = format("Stop %d of %d", at, count)
        if nextTitle then target.sub = target.sub .. " " .. DOT .. " Next: " .. nextTitle end
    else
        local info = map and C_Map.GetMapInfo(map)
        local zone = info and ReadText(info.name)
        local note = placed and placed.note
        if note and zone then
            target.sub = note .. " " .. DOT .. " " .. zone
        else
            target.sub = note or zone
        end
    end
end

-- The game's own arrival handler can clear tracking before this module sees the
-- arrival event, so with nothing tracked the last target's fields stay for it.
local function Retitle()
    local category = StepTarget("refresh")
    if not category then return false end
    local rode = target.rode
    wipe(target)
    target.category, target.rode = category, rode

    if category == "quest" then
        local id = ReadQuestID()
        target.quest = id
        target.name = id and ReadText(C_QuestLog.GetTitleForQuestID(id)) or TEXT_QUEST
        local nextLeg = id and ReadText(C_QuestLog.GetNextWaypointText(id))
        target.sub = nextLeg and ("Next: " .. nextLeg)
        target.mark = "quest"
    elseif category == "user" then
        ReadUserTarget()
    elseif category == "corpse" then
        target.name, target.mark = TEXT_CORPSE, "corpse"
    else
        target.name = ReadText(C_SuperTrack.GetSuperTrackedItemName()) or TEXT_OTHER
        target.mark = "dot"
    end

    -- The switch draws the line; whether the kind steps aside does not depend on it.
    target.groundKind = category == "user" or category == "corpse"
    target.ground = target.groundKind and WP.db.GroundLine == true
    return true
end

---------------------------------------------------------------------------------
-- The game's marker
---------------------------------------------------------------------------------
local function CombatFactor()
    if not inCombat then return 1 end
    local mode = WP.db.InCombat
    if mode == "fade" then return COMBAT_FADE end
    if mode == "hide" then return 0 end
    return 1
end

local function RideFrame()
    if WP.forceNoRide then return nil end
    local frame = _G.SuperTrackedFrame
    if type(frame) == "table" and frame.Arrow then return frame end
    return nil
end

-- The game writes these parts' text, art, place and shown state, never their alpha,
-- so one write holds until it is restored.
local function HideGameMarker(frame)
    if partsFrame == frame then return end
    for _, key in ipairs(PARTS) do
        local part = frame[key]
        if part then part:SetAlpha(0) end
    end
    partsFrame = frame
end

local function RestoreGameMarker()
    if not partsFrame then return end
    for _, key in ipairs(PARTS) do
        local part = partsFrame[key]
        if part then part:SetAlpha(1) end
    end
    partsFrame = nil
end

---------------------------------------------------------------------------------
-- Frames and painting
---------------------------------------------------------------------------------
local function BuildLook()
    local db = WP.db
    local r, g, b = KE:GetAccentColor(db.ColorMode, db.Color)
    look.style, look.shape = db.BoxStyle, db.Shape
    look.face, look.outline = db.FontFace, db.FontOutline
    look.r, look.g, look.b = r, g, b
    look.cardAlpha, look.trip, look.card = db.CardAlpha, db.TripLine == true, db.ShowCard == true
end

local function Repaint()
    if not pin then return end
    BuildLook()
    pin:SetScale(WP.db.PinSize)
    V.ApplyLook(pin, look)
    V.ApplyBarLook(bar, look)
    V.ApplyCueLook(cue, look)
    ForgetDrawn()
end

local function OnClearClick()
    W.Clear()
end

local function EnsureFrames()
    if pin then return end
    pin = V.NewPin()
    bar = V.NewBar(OnClearClick)
    cue = V.NewCue()
    strip = V.NewStrip()
    Repaint()
    WP:ApplyPosition()
end

local function ApplyAlpha()
    if not pin then return end
    local combat = CombatFactor()
    local alpha = combat * fadeNear
    pin:SetAlpha(alpha)
    pin.box:SetAlpha(alpha)
    cue:SetAlpha(combat)
end

local function ApplyCombat()
    local combat = CombatFactor()
    if not pin or WP.isPreview then return end
    if holding then
        pin:SetAlpha(combat)
        pin.box:SetAlpha(combat)
        pin:SetShown(combat > 0)
        return
    end
    ApplyAlpha()
    if combat == 0 then
        pin:Hide()
        cue:Hide()
    end
end

local function PaintTarget()
    V.SetLabels(pin, target.name, target.sub)
    V.SetMark(pin, bar, target.mark, target.stop, target.icon)
    V.SetGround(pin, target.ground and lastClamped ~= true)
    V.SetBar(bar, target.name, target.sub, yardsText)
    if lastTime == false then
        lastTime = nil
        V.SetTime(pin, nil)
    end
end

local function RedrawLines()
    local db = WP.db
    local isQuest = target.category == "quest"
    local place = Rules.ObjectivePlace(db.Objectives, wasClose, isQuest and reached)
    lastPlace = place
    local text
    if place then
        if isQuest then
            if target.quest then
                text = Rules.ObjectiveLines(C_QuestLog.GetQuestObjectives(target.quest), Rules.OBJECTIVE_MAX, IsPlain)
            end
        elseif target.details then
            text = target.details.objectives
        end
        if text then text = V.ColorCounts(text, look.r, look.g, look.b) end
    end
    local boxText = place == "box" and look.card and text or nil
    local stripText = place == "bar" and text or nil
    if boxText ~= lastBox then
        lastBox = boxText
        V.SetLines(pin, boxText)
    end
    if stripText ~= lastStrip then
        lastStrip = stripText
        V.SetStrip(strip, stripText, bar, bar:IsShown(), look)
    end
end

local function PlayArrival()
    local key = WP.db.ArrivalSound
    if not key or key == "None" then return end
    local path = KE.LSM and KE.LSM:Fetch("sound", key, true)
    if path then PlaySoundFile(path, "Master") end
end

---------------------------------------------------------------------------------
-- Riding and the detached state
---------------------------------------------------------------------------------
-- The pin sits on the navigation frame's own point, raised by the ground lift, in
-- both states: on screen the game's frame sits there too, and off screen the engine
-- holds that point at the screen edge while the game's frame moves to its oval. The
-- game's frame stays the parent for its visibility and alpha.
local function Attach(nav)
    local frame = RideFrame()
    local parent = frame or UIParent
    offsetFrame = nav
    if attached ~= nav or attachedParent ~= parent then
        attached, attachedParent = nav, parent
        pin:SetParent(parent)
        pin:SetFrameStrata(PIN_STRATA)
        V.AnchorPin(pin, nav, lastLift or 0)
    end
    return frame
end

-- The game hides its marker frame when navigation ends, and a child goes with it.
local function Detach(x, y)
    attached, attachedParent = nil, nil
    pin:SetParent(UIParent)
    pin:SetFrameStrata(PIN_STRATA)
    pin:ClearAllPoints()
    if x then
        pin:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
    else
        pin:SetPoint("CENTER", UIParent, "CENTER", 0, HOLD_Y)
    end
end

local function StopTicker()
    if ticker then
        ticker:Cancel()
        ticker = nil
    end
end

local function SyncQuestEvent(on)
    if on == questEvent then return end
    questEvent = on
    if on then
        WP:RegisterEvent("QUEST_LOG_UPDATE")
    else
        WP:UnregisterEvent("QUEST_LOG_UPDATE")
    end
end

local function StandDown()
    StopTicker()
    SyncQuestEvent(false)
    RestoreGameMarker()
    if not pin then return end
    V.SetDown(pin, false)
    V.SetStrip(strip, nil)
    V.SetEdgeArrow(pin, nil)
    pin:Hide()
    cue:Hide()
    bar:Hide()
    ForgetDrawn()
end

local function EndHold()
    holding = false
    holdGen = holdGen + 1
    V.SetArrived(pin, false)
    pin:Hide()
    ForgetDrawn()
    WP:Refresh()
end

-- The change may have arrived before its navigation frame, so it waits for the next
-- event that finds one.
local function EndHoldIfStale()
    if holdStale and C_Navigation.GetFrame() then EndHold() end
end

local function BeginHold()
    if not pin or WP.isPreview then return end
    holdGen = holdGen + 1
    local generation = holdGen
    holding, holdStale = true, false
    StopTicker()
    Detach(holdX, holdY)

    local routeTitle, _, _, nextTitle = W.GetRoute()
    local sub
    if routeTitle then sub = nextTitle and ("Next: " .. nextTitle) or (routeTitle .. " done") end

    V.SetDown(pin, false)
    V.SetGround(pin, false)
    V.SetEdgeArrow(pin, nil)
    V.SetMarkerPose(pin, holdScale or 1, 0)
    V.SetArrived(pin, true)
    V.SetLabels(pin, target.name, sub)
    V.SetYards(pin, TEXT_ARRIVED)
    V.SetTime(pin, nil)
    V.PlaceBox(pin, nil, false)
    V.SetStrip(strip, nil)
    ApplyCombat()
    cue:Hide()
    V.SetBar(bar, target.name, sub, TEXT_ARRIVED)
    V.SetBarAngle(bar, nil)
    bar:SetShown(WP.db.NavBar == true)
    PlayArrival()
    C_Timer.After(Rules.ARRIVAL_HOLD, function()
        if generation == holdGen then EndHold() end
    end)
end

---------------------------------------------------------------------------------
-- The tick
---------------------------------------------------------------------------------
local function ReadOffset()
    local x, y = offsetFrame:GetCenter()
    if issecretvalue(x) or issecretvalue(y) or not x then return nil end
    local centerX, centerY = WorldFrame:GetCenter()
    if issecretvalue(centerX) or issecretvalue(centerY) or not centerX then return nil end
    local scale = UIParent:GetEffectiveScale()
    if issecretvalue(scale) or not scale then return nil end
    return x - centerX / scale, y - centerY / scale
end

local function OnPlayerMap(map)
    map = Rules.SameMap(map)
    local at = C_Map.GetBestMapForUnit("player")
    while at and at ~= 0 do
        if Rules.SameMap(at) == map then return true end
        local info = C_Map.GetMapInfo(at)
        at = info and info.parentMapID
    end
    return false
end

local function IsArrival(yards, near)
    if target.category ~= "user" or target.source or target.isRoute then return false end
    if not Rules.ArrivalStep(arrival, yards, near) then return false end
    if OnPlayerMap(target.map) then return true end
    arrival = Rules.NewArrival()
    return false
end

-- One pose on screen and off it, so reaching the screen edge moves nothing.
local function UpdateShape(whole)
    local scale = 1 - FAR_SHRINK * min(whole / FAR_YARDS, 1)
    local lift = target.ground and GROUND_LIFT * scale or 0
    if scale ~= lastScale then
        lastScale = scale
        V.SetMarkerPose(pin, scale, 0)
    end
    if lift ~= lastLift then
        lastLift = lift
        if attached then V.AnchorPin(pin, attached, lift) end
    end
    local near = WP.db.FadeNear or 0
    local fade = 1
    if near > 0 and whole < near then
        fade = FADE_FLOOR + (1 - FADE_FLOOR) * whole / near
    end
    if fade ~= fadeNear then
        fadeNear = fade
        ApplyAlpha()
    end
end

-- The gate is the tick count; the clock only measures the distance covered.
local function SampleTravel(yards)
    local now = GetTime()
    if WP.db.ShowTime then
        local status, seconds = Rules.TravelSample(travel, yards, lastSampleAt and now - lastSampleAt)
        local text = seconds and Rules.FormatTravel(seconds) or nil
        local dim = status == "stopped"
        if text ~= lastTime or dim ~= lastDim then
            lastTime, lastDim = text, dim
            V.SetTime(pin, text, dim)
        end
    end
    lastSampleAt = now
end

local function Tick()
    -- The links' upkeep does not depend on the spot being drawable.
    ticks = ticks + 1
    local sampleDue = ticks >= Rules.SAMPLE_TICKS
    if sampleDue then
        ticks = 0
        Links.OnSample()
        if not ticker then return end
    end

    local valid = C_Navigation.HasValidScreenPosition()
    if issecretvalue(valid) or not valid then
        pin:Hide()
        cue:Hide()
        lastSampleAt = nil
        return
    end
    local yards = C_Navigation.GetDistance()
    if issecretvalue(yards) or type(yards) ~= "number" then return end
    local clamped = C_Navigation.WasClampedToScreen()
    clamped = not issecretvalue(clamped) and clamped == true

    local db = WP.db
    local barOn = bar:IsShown()
    local dx, dy
    if clamped or barOn then dx, dy = ReadOffset() end

    wasClose = Rules.CloseStep(wasClose, yards)
    reached = Rules.ReachedStep(reached, yards, db.ArrivalDistance, target.category == "quest", target.groundKind)

    if IsArrival(yards, db.ArrivalDistance) then
        BeginHold()
        W.Clear()
        return
    end
    if not tripStart then tripStart = yards end

    local combat = CombatFactor()
    local behind = clamped and dx ~= nil and Rules.IsBehind(dx, dy)
    local showPin = combat > 0 and not behind and not reached
    local showCue = combat > 0 and behind and not reached
    if pin:IsShown() ~= showPin then pin:SetShown(showPin) end
    if cue:IsShown() ~= showCue then cue:SetShown(showCue) end

    local side
    if clamped then
        if dx then side = Rules.EdgeSide(dx, dy) else side = lastSide or nil end
    end
    local down = db.DownArrows == true and not clamped and wasClose == true
    if side ~= lastSide or down ~= lastDown then
        if down ~= lastDown then V.SetDown(pin, down) end
        lastSide, lastDown = side, down
        V.PlaceBox(pin, side, down)
    end

    local clampChanged = clamped ~= lastClamped
    if clampChanged then
        lastClamped = clamped
        V.SetGround(pin, target.ground and not clamped)
        if not clamped then
            lastEdge = nil
            V.SetEdgeArrow(pin, nil)
        end
    end
    local whole = floor(yards + 0.5)
    local wholeChanged = whole ~= lastWhole
    if wholeChanged then
        lastWhole = whole
        yardsText = format(YARDS_TEXT, whole)
        V.SetYards(pin, yardsText)
        V.SetBarYards(bar, yardsText)
        V.SetCue(cue, yardsText)
        V.SetTrip(pin, Rules.TripFill(tripStart, yards))
    end
    if wholeChanged then UpdateShape(whole) end

    if not clamped and yards <= db.ArrivalDistance + NEAR_MARGIN then
        local x, y = pin:GetCenter()
        if not issecretvalue(x) and not issecretvalue(y) and x then
            holdX, holdY, holdScale = x, y, lastScale
        end
    end

    local angle = dx and atan2(dy, dx)
    if barOn and angle and (not lastAngle or abs(angle - lastAngle) > ANGLE_STEP) then
        lastAngle = angle
        V.SetBarAngle(bar, angle)
    end
    if clamped and angle and (not lastEdge or abs(angle - lastEdge) > ANGLE_STEP) then
        lastEdge = angle
        V.SetEdgeArrow(pin, angle)
    end

    local place = Rules.ObjectivePlace(db.Objectives, wasClose, target.category == "quest" and reached)
    if place ~= lastPlace then RedrawLines() end

    if sampleDue then SampleTravel(yards) end
end

local function StartTicker()
    if ticker then return end
    ticks, lastSampleAt = 0, nil
    ticker = C_Timer.NewTicker(TICK, Tick)
    Tick()
end

---------------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------------
function WP:Refresh()
    if not self.active or self.isPreview or holding then return end
    local db = self.db
    local nav = C_Navigation.GetFrame()
    local ride = false
    if not nav then
        StepTarget("refresh")
    elseif Retitle() then
        local _, instanceType = IsInInstance()
        ride = Rules.ShouldRide({
            category = target.category,
            source = target.source,
            db = db,
            inside = instanceType == "party" or instanceType == "raid",
            supported = WP.INSTANCES_SUPPORTED,
        })
        target.rode = ride
    end
    if not ride then
        StandDown()
        return
    end

    EnsureFrames()
    local frame = Attach(nav)
    if frame and db.HideGameMarker then
        HideGameMarker(frame)
    else
        RestoreGameMarker()
    end
    PaintTarget()
    ApplyCombat()
    SyncQuestEvent(target.category == "quest" and db.Objectives ~= "off")
    bar:SetShown(db.NavBar == true)
    RedrawLines()
    StartTicker()
end

---------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------
function WP:NAVIGATION_FRAME_CREATED()
    if holding then EndHold() else self:Refresh() end
end

-- The frame is gone, whatever the getter still reads during this event.
function WP:NAVIGATION_FRAME_DESTROYED()
    StepTarget("refresh")
    if not holding and not self.isPreview then StandDown() end
end

-- This may arrive before or after the game's own handler has cleared tracking, and
-- before the pin has seen a new target's tracking change: the helper says which
-- target arrived, and the rest reads what the pin last followed.
function WP:NAVIGATION_DESTINATION_REACHED(_, isWaypoint)
    if isWaypoint or holding or not target.rode then return end
    local reachedCategory = CategoryOf(W.ReachedKind())
    if reachedCategory and reachedCategory ~= target.category then return end
    if target.source == "guide" then return end
    if target.category == "quest" then
        if not questSounded and not self.isPreview then
            questSounded = true
            PlayArrival()
        end
        return
    end
    BeginHold()
    if target.category == "user" and not target.source and not target.isRoute then W.Clear() end
end

function WP:SUPER_TRACKING_CHANGED()
    StepTarget("tracking")
    if holding then EndHoldIfStale() else self:Refresh() end
end

local function OnMapHide()
    if not WP.active or not trackOnClose then return end
    trackOnClose = false
    if WP.db.TrackOnMapClose and C_Map.HasUserWaypoint() and not C_SuperTrack.IsSuperTrackingUserWaypoint() then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
end

-- The game writes the waypoint first and turns tracking off after this event, so
-- tracking is read when the map closes, not here.
local function WatchPlaced()
    local map = _G.WorldMapFrame
    if not WP.db.TrackOnMapClose or not map or not map:IsVisible() then return end
    trackOnClose = C_Map.HasUserWaypoint()
    if trackOnClose and not mapHooked then
        mapHooked = true
        map:HookScript("OnHide", OnMapHide)
    end
end

function WP:USER_WAYPOINT_UPDATED()
    W.SyncRoute()
    StepTarget("waypoint")
    WatchPlaced()
    if holding then EndHoldIfStale() else self:Refresh() end
end

function WP:PLAYER_ENTERING_WORLD()
    inCombat = InCombatLockdown()
    ApplyCombat()
    if holding then EndHold() else self:Refresh() end
end

function WP:PLAYER_REGEN_DISABLED()
    inCombat = true
    ApplyCombat()
end

function WP:PLAYER_REGEN_ENABLED()
    inCombat = false
    ApplyCombat()
end

local function OnQueuedRedraw()
    redrawQueued = false
    if not WP.active or holding or WP.isPreview or not ticker then return end
    if not Rules.ObjectivePlace(WP.db.Objectives, wasClose, reached) then return end
    if not Retitle() then return end
    PaintTarget()
    RedrawLines()
end

function WP:QUEST_LOG_UPDATE()
    if redrawQueued then return end
    redrawQueued = true
    C_Timer.After(0, OnQueuedRedraw)
end

---------------------------------------------------------------------------------
-- /way
---------------------------------------------------------------------------------
local function WayHandler(msg)
    if not WP.active then return end
    local x, y, map, label = Rules.ParseWay(msg)
    if not x then
        KE:Print(TEXT_USAGE)
        return
    end
    map = map or C_Map.GetBestMapForUnit("player")
    if not map then
        KE:Print(TEXT_NO_MAP)
        return
    end
    local title = label or TEXT_OTHER
    if W.Place(title, map, x, y) then KE:Print(format(TEXT_PLACED, title, x, y)) end
end

local function RegisterWay()
    if wayRegistered or not WP.active then return end
    if IsSecureCmd(WAY_COMMAND) or Rules.SlashOwned(WAY_KEY, _G.hash_SlashCmdList, SlashCmdList, _G) then return end
    _G.SLASH_KE_WAY1 = WAY_COMMAND
    SlashCmdList.KE_WAY = WayHandler
    wayRegistered = true
end

local function UnregisterWay()
    if not wayRegistered then return end
    wayRegistered = false
    local hash = _G.hash_SlashCmdList
    if hash and hash[WAY_KEY] == WayHandler then
        hash[WAY_KEY] = nil
        local chat = _G.hash_ChatTypeInfoList
        if chat then chat[WAY_KEY] = nil end
    end
    _G.SLASH_KE_WAY1 = nil
    SlashCmdList.KE_WAY = nil
end

---------------------------------------------------------------------------------
-- Lifecycle
---------------------------------------------------------------------------------
function WP:OnEnable()
    if not self.db.Enabled then return end
    self.active = true
    inCombat = InCombatLockdown()
    W.SetPinRunning(true)
    self:RegisterEvent("NAVIGATION_FRAME_CREATED")
    self:RegisterEvent("NAVIGATION_FRAME_DESTROYED")
    self:RegisterEvent("NAVIGATION_DESTINATION_REACHED")
    self:RegisterEvent("SUPER_TRACKING_CHANGED")
    self:RegisterEvent("USER_WAYPOINT_UPDATED")
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    Links.Start(self)
    C_Timer.After(0, RegisterWay)
    self:Refresh()
end

function WP:OnDisable()
    self.active = false
    self.isPreview = false
    self:UnregisterAllEvents()
    questEvent, trackOnClose, holding = false, false, false
    holdGen = holdGen + 1
    StopTicker()
    RestoreGameMarker()
    if pin then
        V.SetDown(pin, false)
        V.SetArrived(pin, false)
        V.SetStrip(strip, nil)
        pin:Hide()
        cue:Hide()
        bar:Hide()
        Detach()
    end
    UnregisterWay()
    W.SetPinRunning(false)
    Links.Stop()
    wipe(target)
    targetKey = nil
end

---------------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------------
function WP:ApplyPosition()
    if bar then KE:ApplyFramePosition(bar, self.db.Position, self.db, true) end
end

local function PaintPreview()
    local state = WP.previewState
    local ground = state == "On Screen" and WP.db.GroundLine == true
    V.SetLabels(pin, SAMPLE_NAME, SAMPLE_SUB)
    V.SetMark(pin, bar, "dot")
    V.SetArrived(pin, state == "Arrived")
    V.SetYards(pin, state == "Arrived" and TEXT_ARRIVED or SAMPLE_YARDS)
    V.SetTime(pin, state ~= "Arrived" and SAMPLE_TIME or nil)
    V.SetTrip(pin, SAMPLE_TRIP)
    V.SetLines(pin, nil)
    V.SetBar(bar, SAMPLE_NAME, SAMPLE_SUB, SAMPLE_YARDS)
    V.SetBarAngle(bar, SAMPLE_ANGLE)
    bar:Show()
    Detach()
    V.SetGround(pin, ground)
    V.SetMarkerPose(pin, 1, ground and GROUND_LIFT or 0)
    V.PlaceBox(pin, state == "Off Screen" and "right" or nil, false)
    V.SetEdgeArrow(pin, state == "Off Screen" and 0 or nil)
    pin:SetAlpha(1)
    pin.box:SetAlpha(1)
    pin:SetShown(state ~= "Off")
end

function WP:ApplySettings()
    if not self.active then return end
    Links.ApplySettings()
    Repaint()
    self:ApplyPosition()
    if self.isPreview then
        PaintPreview()
    else
        self:Refresh()
    end
end

function WP:OnThemeChanged()
    if not self.active then return end
    Repaint()
    if self.isPreview then
        PaintPreview()
    else
        self:Refresh()
    end
end

function WP:ResetToDefaults()
    local wasEnabled = self.db.Enabled
    local defaults = KE:GetDefaultDB().profile.WaypointPin
    wipe(self.db)
    for key, value in pairs(defaults) do
        self.db[key] = type(value) == "table" and CopyTable(value) or value
    end
    self.db.Enabled = wasEnabled
    self:ApplySettings()
end

---------------------------------------------------------------------------------
-- Edit Mode and preview
---------------------------------------------------------------------------------
function WP:RegWithEditMode()
    if KE.EditMode and not self.editModeRegistered then
        KE.EditMode:RegisterElement({
            key = "WaypointPin", displayName = "Navigator Bar", frame = bar,
            module = self,
            getPosition = function() return self.db.Position end,
            setPosition = function(pos) self.db.Position = pos; KE:ApplyFramePosition(bar, self.db.Position, self.db, true) end,
            getParentFrame = function() return KE:ResolveAnchorFrame(self.db.anchorFrameType, self.db.ParentFrame) end,
            guiPath = "WaypointPin",
        })
        self.editModeRegistered = true
    end
end

function WP:SetPreviewState(state)
    self.previewState = state
    if self.isPreview then PaintPreview() end
end

function WP:ShowPreview()
    if not self.active then return end
    EnsureFrames()
    self:RegWithEditMode()
    self.isPreview = true
    if holding then
        holding = false
        holdGen = holdGen + 1
    end
    StandDown()
    PaintPreview()
end

function WP:HidePreview()
    if not self:IsEnabled() or not self.isPreview then return end
    self.isPreview = false
    V.SetArrived(pin, false)
    V.SetGround(pin, false)
    pin:Hide()
    bar:Hide()
    ForgetDrawn()
    self:Refresh()
end
