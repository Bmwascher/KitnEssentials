-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/QoL/WaypointPin/WaypointPinLinks.lua            ║
-- ║  Purpose: Feeds the Waypoint Pin from a RestedXP guide   ║
-- ║           and from TomTom's arrow.                       ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local C_AddOns, C_QuestLog = C_AddOns, C_QuestLog
local CreateFrame = CreateFrame
local hooksecurefunc = hooksecurefunc
local ipairs, pcall, type = ipairs, pcall, type
local concat = table.concat

local Links = {}
KE.WaypointPinLinks = Links

local W = KE.Waypoint
local GUIDE_ADDON = "RXPGuides"
local MAX_LINES = 6
local PERCENT = 100
local TEXT_GUIDE = "Guide destination"
local TEXT_ARROW = "TomTom Arrow"

local mod
local guideHooked, guideDead, guideTextDue, guideEvents, guideWanted
local lastMap, lastX, lastY, lastTitle, lastGuide, lastStep, details
local tomtomHooked, tomtomDead, following
local lines = {}

local function GuideOn()
    return mod and mod.active and mod.db.FollowRestedXP and not guideDead
end

local function Plain(text)
    if issecretvalue(text) or type(text) ~= "string" then return nil end
    text = text:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    text = text:match("^%s*(.-)%s*$")
    if text ~= "" then return text end
    return nil
end

local function Tbl(value)
    if type(value) == "table" then return value end
    return nil
end

local function ElementText(element)
    local frame = Tbl(element.frame)
    local text = frame and Tbl(frame.text)
    local shown = text and type(text.GetText) == "function" and text:GetText()
    return Plain(shown) or Plain(element.text)
        or Plain(element.tooltipText) or Plain(element.rawtext)
end

local function ReadDetails(element)
    local count = 0
    local parent = Tbl(element.parent)
    local quest = element.questId or (parent and parent.questId)
    local step = Tbl(element.step)
    local list = step and Tbl(step.elements)
    if list then
        for _, other in ipairs(list) do
            if type(other) == "table" and other.tag == "complete" and not (other.completed or other.skip) then
                quest = quest or other.questId
                local text = ElementText(other)
                if text then
                    count = count + 1
                    lines[count] = text
                end
                if count == MAX_LINES then break end
            end
        end
    end
    if type(quest) ~= "number" or quest <= 0 then quest = nil end
    local title = quest and Plain(C_QuestLog.GetTitleForQuestID(quest))
    title = title or Plain(element.title) or (step and Plain(step.title)) or TEXT_GUIDE
    local objectives
    if count > 0 then
        objectives = concat(lines, "\n", 1, count)
    else
        objectives = ElementText(parent or element)
    end
    return title, quest, objectives
end

local function StopGuide()
    W.ClearFollowed("guide")
    lastMap, lastX, lastY, lastTitle, details = nil, nil, nil, nil, nil
    lastGuide, lastStep = nil, nil
end

local function InRange(value)
    return type(value) == "number" and value == value and value >= 0 and value <= PERCENT
end

local function ReadProfile(rxp)
    local settings = rxp and Tbl(rxp.settings)
    return settings and Tbl(settings.profile)
end

local function Sync(force)
    if not GuideOn() then return end
    local rxp = Tbl(_G.RXP)
    local arrow = rxp and Tbl(rxp.arrowFrame)
    local profile = ReadProfile(rxp)
    local element = arrow and Tbl(arrow.element)
    local waypoints = rxp and Tbl(rxp.activeWaypoints)
    if not (profile and element and waypoints and #waypoints > 0 and rxp.currentGuide
        and profile.showEnabled ~= false and (not rxp.hideArrow or profile.disableArrow == true)) then
        StopGuide()
        return
    end

    local map, x, y = element.zone, element.x, element.y
    local parent, step = Tbl(element.parent), Tbl(element.step)
    if type(map) ~= "number" or not InRange(x) or not InRange(y) or element.completed
        or (parent and (parent.completed or parent.skip))
        or (step and step.active == false) then
        StopGuide()
        return
    end
    if element.skip then
        if profile.disableArrow and rxp.currentGuide == lastGuide and step == lastStep
            and step and step.active and step.loop then
            return
        end
        StopGuide()
        return
    end

    -- This runs on the guide addon's own ticker: compare first, and read text at
    -- most once per pin sample while nothing moved.
    local changed = map ~= lastMap or x ~= lastX or y ~= lastY
    if not force and not changed then
        if not guideTextDue or not W.IsFollowedCurrent("guide") then return end
    end
    guideTextDue = false

    -- Stopping resets the compare above, so a refused map comes back every call.
    if (force or changed) and not W.CanPlace(map) then
        StopGuide()
        return
    end

    local title, quest, objectives = ReadDetails(element)
    if force or changed then
        details = { guide = true, quest = quest, objectives = objectives, title = title }
        if not W.SetFollowed("guide", title, map, x, y, details) then
            StopGuide()
            return
        end
        lastMap, lastX, lastY, lastTitle = map, x, y, title
    elseif details and (details.quest ~= quest or details.objectives ~= objectives or lastTitle ~= title) then
        details.quest, details.objectives, details.title = quest, objectives, title
        lastTitle = title
        W.UpdateFollowed("guide", title, details)
        mod:Refresh()
    end
    lastGuide, lastStep = rxp.currentGuide, step
end

-- Another addon's private tables can change shape: an error stops this link.
local function SafeSync(force)
    if guideDead then return end
    if not pcall(Sync, force) then guideDead = true end
end

local function OnGuideUpdate()
    if GuideOn() then SafeSync(false) end
end

local function SyncAfterMap()
    local profile = ReadProfile(Tbl(_G.RXP))
    if profile and profile.disableArrow then return end
    Sync(false)
end

local function OnMapUpdate()
    if not GuideOn() then return end
    if not pcall(SyncAfterMap) then guideDead = true end
end

local function HookGuide()
    local rxp = _G.RXP
    if guideHooked or type(rxp) ~= "table" then return end
    if type(rxp.UpdateMap) ~= "function" or type(rxp.UpdateGotoSteps) ~= "function" then return end
    guideHooked = true
    hooksecurefunc(rxp, "UpdateMap", OnMapUpdate)
    hooksecurefunc(rxp, "UpdateGotoSteps", OnGuideUpdate)
end

local function GuideStillComing()
    if C_AddOns.IsAddOnLoaded(GUIDE_ADDON) then return false end
    return (C_AddOns.GetAddOnEnableState(GUIDE_ADDON) or 0) > 0
end

local function OnGuideEvent(_, _, name)
    if name ~= GUIDE_ADDON then return end
    guideEvents:UnregisterAllEvents()
    HookGuide()
    if GuideOn() then SafeSync(true) end
end

local function StartGuide()
    HookGuide()
    if guideHooked then
        SafeSync(true)
    elseif GuideStillComing() then
        if not guideEvents then
            guideEvents = CreateFrame("Frame")
            guideEvents:SetScript("OnEvent", OnGuideEvent)
        end
        guideEvents:RegisterEvent("ADDON_LOADED")
    end
end

-- Only turning the link on takes the target. Any other settings change leaves
-- whatever target changed last in place.
local function SetGuideLink(on)
    if on == guideWanted then return end
    guideWanted = on
    if on then
        StartGuide()
    else
        if guideEvents then guideEvents:UnregisterAllEvents() end
        StopGuide()
    end
end

local function TomTomOn()
    return mod and mod.active and mod.db.FollowTomTom and not tomtomDead
end

local function FollowArrow(uid, title)
    if type(uid) ~= "table" then return end
    local map, x, y = uid[1], uid[2], uid[3]
    if type(map) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then return end
    title = (type(title) == "string" and title ~= "" and title)
        or (type(uid.title) == "string" and uid.title ~= "" and uid.title) or TEXT_ARROW
    if W.SetFollowed("tomtom", title, map, x * PERCENT, y * PERCENT) then following = true end
end

local function OnCrazyArrow(_, uid, _, title)
    if not TomTomOn() then return end
    if not pcall(FollowArrow, uid, title) then tomtomDead = true end
end

local function HookTomTom()
    local tomtom = _G.TomTom
    if tomtomHooked or type(tomtom) ~= "table" or type(tomtom.SetCrazyArrow) ~= "function" then return end
    tomtomHooked = true
    hooksecurefunc(tomtom, "SetCrazyArrow", OnCrazyArrow)
end

---------------------------------------------------------------------------------
-- Called by the module
---------------------------------------------------------------------------------

function Links.Start(owner)
    mod = owner
    SetGuideLink(mod.db.FollowRestedXP == true)
    if mod.db.FollowTomTom then HookTomTom() end
end

-- Hooks stay installed and test the active flag first: they cannot be removed.
function Links.Stop()
    SetGuideLink(false)
    StopGuide()
    W.ClearFollowed("tomtom")
    following = false
end

function Links.ApplySettings()
    if not mod then return end
    SetGuideLink(mod.db.FollowRestedXP == true)
    if mod.db.FollowTomTom then
        HookTomTom()
    else
        W.ClearFollowed("tomtom")
        following = false
    end
end

-- The arrow also clears itself in ways no hook can see.
function Links.OnSample()
    guideTextDue = true
    if not following or not TomTomOn() then return end
    if not W.IsFollowedCurrent("tomtom") then
        following = false
        return
    end
    local tomtom = _G.TomTom
    if type(tomtom) ~= "table" or type(tomtom.IsCrazyArrowEmpty) ~= "function" then return end
    local ok, empty = pcall(tomtom.IsCrazyArrowEmpty, tomtom)
    if ok and empty then
        W.ClearFollowed("tomtom")
        following = false
    end
end
