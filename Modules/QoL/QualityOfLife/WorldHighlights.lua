-- ╔══════════════════════════════════════════════════════════╗
-- ║  WorldHighlights.lua                                     ║
-- ║  Module: World Highlights                                ║
-- ║  Purpose: Lights the one object the interact key would   ║
-- ║           take, and keeps the quest item sparkle on.     ║
-- ║           Saves each game setting it writes and puts it  ║
-- ║           back when it stops.                            ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@class WorldHighlights: AceModule, AceEvent-3.0
local WH = KitnEssentials:NewModule("WorldHighlights", "AceEvent-3.0")

local Rules = KE.WorldHighlightsRules
local Effects = KE.WorldHighlightsEffects

local C_AddOns = C_AddOns
local C_CVar = C_CVar
local C_Timer = C_Timer
local CanLootUnit = CanLootUnit
local CreateFrame = CreateFrame
local GetBindingKey = GetBindingKey
local GetNamePlateForUnit = C_NamePlate.GetNamePlateForUnit
local GetProfessionInfo = GetProfessionInfo
local GetProfessions = GetProfessions
local GetTime = GetTime
local GetTooltipUnit = C_TooltipInfo.GetUnit
local InCombatLockdown = InCombatLockdown
local IsInInstance = IsInInstance
local IsRelatedToQuest = C_QuestLog.UnitIsRelatedToActiveQuest
local PlaySoundFile = PlaySoundFile
local SetUnitCursorTexture = SetUnitCursorTexture
local UIParent = UIParent
local UnitExists = UnitExists
local UnitGUID = UnitGUID
local UnitIsDead = UnitIsDead
local UnitIsGameObject = UnitIsGameObject
local UnitIsInInteractRange = UnitIsInInteractRange
local UnitIsUnit = UnitIsUnit
local issecretvalue = issecretvalue
local ipairs = ipairs
local max = math.max
local next = next
local pairs = pairs
local pcall = pcall
local type = type
local wipe = wipe

---------------------------------------------------------------------------------
-- Constants
---------------------------------------------------------------------------------
local UNIT = "softinteract"
local PLATE_NAME = Rules.PLATE_CVAR:lower()
local BOBBER = 35591
local PROFESSION_OF = { ore = 186, herb = 182 }
local QUEST_LINE = Enum.TooltipDataLineType.QuestObjective

local REACH_CHECK = 0.15
local PLATE_TRIES = 3
local SPARKLE_AGAIN = 1
local COMBAT_AGAIN = 0.5
local SPARKLE_WATCH = { graphicsquality = true, raidgraphicsquality = true }
-- The game's interact icon over the soft target's plate, in UI units.
local ICON_SIZE = 16
local SOUND_CHANNEL = "Master"
local FISHING_ADDON = "EllesmereUIForeverEssentials"
local FISHING_RECHECK = 1

-- Below the plate's center. An object's plate floats, so its effect blends down
-- toward the object as it comes into reach; a unit's plate rides its head.
local OBJECT_Y_FAR, OBJECT_Y_NEAR, UNIT_Y = 35, 88, 40
local LINE_SIZE, LINE_Y = 12, -6
local BAR_PARTS = { "HealthBarsContainer", "LevelFrame", "PlayerLevelDiffFrame" }

local TIER_RGB = {
    orange = { 1, 0.5, 0.25 },
    yellow = { 1, 1, 0 },
    green = { 0.25, 0.75, 0.25 },
    gray = { 0.5, 0.5, 0.5 },
    red = { 1, 0.3, 0.3 },
}
local QUEST_LINE_RGB = { 1, 0.82, 0 }

WH.RESTART_TEXT = "Restart the game to take the quest item sparkle off. A reload is not enough."

---------------------------------------------------------------------------------
-- Module State
---------------------------------------------------------------------------------
WH.standingBy = nil
WH.restartNote = false
WH.fishingDeferred = false
WH.writesPending = false
WH.applyDue = false
-- Read by an in-game probe.
WH.burstCount = 0

local fx, line
local probe
local litPlate, barOwner
-- The bar parts' alpha before the hide, by their place in BAR_PARTS.
local barAlpha = {}
local objectAnchored, anchorY
-- What the effect shows, as Rules.HoldStep moves it.
local shown = {}
local stepPending, reachPending = 0, 0
local burstLog = {}
local plateOpen
local plateTries = 0
local waitingForPlate = false
local restoreGen, sparkleRun, combatRun = 0, 0, 0
local restoreWaiting, fishingWait = false, false
local read, facts = {}, {}
-- Set at the combat-start event, because lockdown has not begun inside it, and a
-- soft-target change in that gap must not open the plate again.
local fighting = false
-- CVAR_UPDATE runs inside SetCVar. The setting and value being written mark its
-- echo; any other change in that time is an outside one.
local writingName, writingValue
-- Whether CVAR_UPDATE is registered. A registration made inside another event's
-- dispatch waits until that dispatch returns.
local listening = false
-- Set-backs of each kept CVar since the module turned on; turning it off or a
-- reload clears them, an apply does not.
local keepPending, keepCount = {}, {}
local keepQueued = false
-- The interact icon frame this module sized, the plate it sits on, the number of
-- that hold, and the hold whose release the frame refused and is owed.
local icon, iconPlate
local iconHold, owedHold = 0, nil
-- Created only when a release is refused, and outlives the module for that one job.
local releaseWatch

---------------------------------------------------------------------------------
-- The CVar store
---------------------------------------------------------------------------------
local function Store()
    local global = KE.db and KE.db.global
    local store = global and global.WorldHighlights
    if type(store) ~= "table" then return nil end
    if type(store.records) ~= "table" then store.records = {} end
    return store
end

local function TrySet(name, value)
    local outerName, outerValue = writingName, writingValue
    writingName, writingValue = name, value
    local ok, set = pcall(C_CVar.SetCVar, name, value)
    writingName, writingValue = outerName, outerValue
    return ok and set == true
end

-- Returns whether the run must wait for combat to end, and whether the CVar now holds
-- the value asked for, so a caller retries a refused write. The record set here
-- replaces any note the CVAR_UPDATE handler made during SetCVar, so a kept CVar is
-- read back afterward and another writer's answer is noted and queued again.
local function RunOne(store, cvar, wanted)
    local record, pending = Rules.RunCVar(store.records[cvar], C_CVar.GetCVar(cvar), wanted, InCombatLockdown(),
        function(value) return TrySet(cvar, value) end)
    if record and not pending and Rules.KeptCVar(cvar) then
        local now = C_CVar.GetCVar(cvar)
        if type(now) == "string" and not Rules.Same(now, record.wrote) then
            record = Rules.NoteChange(record, cvar, now)
            WH:QueueKeep(cvar)
        end
    end
    store.records[cvar] = record
    return pending, not pending and Rules.Same(C_CVar.GetCVar(cvar), wanted)
end

-- The page reads its notes as it builds, so a note set later rebuilds it. A frame
-- later, because this can run inside one of the page's own callbacks.
local function RefreshPage()
    C_Timer.After(0, function()
        if KE.GUIFrame then KE.GUIFrame:RefreshContent() end
    end)
end

-- The game keeps drawing the sparkle after its flag goes off, until a restart.
function WH:NoteFlagDrop(before)
    if not Rules.Same(before, "1") or Rules.Same(C_CVar.GetCVar(Rules.SPARKLE_FLAG), "1") then return end
    if self.restartNote then return end
    self.restartNote = true
    KE:Print(self.RESTART_TEXT)
    RefreshPage()
end

function WH:RunList(list)
    local store = Store()
    if not store then return end
    local flagBefore = C_CVar.GetCVar(Rules.SPARKLE_FLAG)
    for i = 1, #list do
        local entry = list[i]
        local pending, done = RunOne(store, entry[1], entry[2])
        if pending then
            self.writesPending = true
        elseif done and entry[1] == Rules.INTERACT_CVAR then
            store.interactSet = true
        end
    end
    self:NoteFlagDrop(flagBefore)
end

function WH:WriteCVars()
    local store = Store()
    if not store then return end
    local list = Rules.ApplyList(self.db.LookFor, self.db.KeepQuestSparkle == true, store.interactSet == true)
    self:RunList(Rules.WithoutCapped(list, keepCount))
end

function WH:RestoreAll()
    local store = Store()
    if not store then return end
    local flagBefore = C_CVar.GetCVar(Rules.SPARKLE_FLAG)
    for cvar in pairs(store.records) do
        RunOne(store, cvar, nil)
    end
    store.interactSet = false
    plateOpen = nil
    self:NoteFlagDrop(flagBefore)
end

-- The session flag lives in a parent addon's saved table, so with the addon that
-- runs sessions not loaded, a leftover flag is not a session.
local function FishingHolds()
    if not C_AddOns.IsAddOnLoaded(FISHING_ADDON) then return false end
    return Rules.RivalHolds(_G.EllesmereUIDB)
end

-- A session ends on movement, combat, leaving the world or an options change,
-- and its handler may run after any of this module's, so this asks instead of
-- listening. It runs only while an apply or a restore is waiting.
local function CheckFishingEnd()
    -- A rival leaves a waiting restore for the first login after it is gone.
    if restoreWaiting and KE:GetRunningRival("WorldHighlights") then restoreWaiting = false end
    if WH.fishingDeferred then WH:HoldForRival() end
    if not (restoreWaiting or WH.fishingDeferred) then
        fishingWait = false
        return
    end
    if FishingHolds() then
        C_Timer.After(FISHING_RECHECK, CheckFishingEnd)
        return
    end
    fishingWait = false
    WH:OnFishingEnd()
end

function WH:WaitForFishingEnd()
    if fishingWait then return end
    fishingWait = true
    C_Timer.After(FISHING_RECHECK, CheckFishingEnd)
end

function WH:OnFishingEnd()
    if restoreWaiting then
        restoreWaiting = false
        self:RestoreSoon()
    end
    if self.fishingDeferred then
        self.fishingDeferred = false
        self:ApplySettings()
    end
end

-- A later enable moves the generation, which cancels a restore still waiting for
-- combat or a fishing session; a restore during a session would save the session's
-- value as the player's. While a rival runs, the records wait for the first login
-- after it is gone, because its backup may hold this module's value. The frame past
-- combat's end lets a rival switched off in combat restore first.
function WH:RestoreSoon()
    restoreGen = restoreGen + 1
    local gen = restoreGen
    if not self:HasRecords() then return end
    if KE:GetRunningRival("WorldHighlights") then return end
    KE:RunAfterCombat(function()
        C_Timer.After(0, function()
            if gen ~= restoreGen then return end
            if InCombatLockdown() then
                WH:RestoreSoon()
                return
            end
            if KE:GetRunningRival("WorldHighlights") then return end
            if FishingHolds() then
                restoreWaiting = true
                WH:WaitForFishingEnd()
                return
            end
            WH:RestoreAll()
        end)
    end)
end

-- Runs from UpdateDB, so it reaches every character with the module on or off.
-- Without a record it reads one field and stops.
function WH:CheckRestore()
    local store = Store()
    if not (store and next(store.records)) then return end
    local function restore()
        if not WH.db.Enabled then WH:RestoreSoon() end
    end
    -- The saved value is not readable until the client has loaded its CVars, and
    -- RestoreSoon's frame must be counted from the login event, past every handler
    -- of it, a rival's restore among them.
    EventUtil.ContinueOnVariablesLoaded(function() EventUtil.ContinueOnPlayerLogin(restore) end)
end

function WH:HasRecords()
    local store = Store()
    return store ~= nil and next(store.records) ~= nil
end

-- The rival whose running keeps saved settings from going back, or nil.
function WH:RecordsHeldBy()
    if not self:HasRecords() then return nil end
    return KE:GetRunningRival("WorldHighlights")
end

-- A module left on would write again at the next apply, so this turns it off.
function WH:PutBack()
    self.db.Enabled = false
    if self:IsEnabled() then
        KitnEssentials:DisableModule("WorldHighlights")
    else
        self:RestoreSoon()
    end
end

function WH:SetPlate(open)
    if open == plateOpen then return end
    -- A write that does not stick is tried PLATE_TRIES times per soft-target change,
    -- fight start or apply, so another writer and this never trade writes each read.
    if plateTries >= PLATE_TRIES then return end
    -- Past the cached state, so the rival test's table is spent only on a write.
    if self:HoldForRival() then return end
    local store = Store()
    if not store then return end
    -- A pending write is retried by the Evaluate at combat end, and a refused one by
    -- the next plate write.
    local pending, done = RunOne(store, Rules.PLATE_CVAR, open and "1" or "0")
    if pending then return end
    if not done then
        plateTries = plateTries + 1
        return
    end
    plateOpen = open
    if not open then self:StopWaiting() end
end

---------------------------------------------------------------------------------
-- Reading the target
---------------------------------------------------------------------------------
-- The client names the cursor, as in "Cursor Crosshair_UnableGatherHerbs_64". Anything
-- else gives no signal: no category and no lock.
local function ReadCursor(lowPriority)
    if not probe then
        local holder = CreateFrame("Frame")
        holder:Hide()
        probe = holder:CreateTexture()
    end
    local has = SetUnitCursorTexture(probe, UNIT, nil, lowPriority)
    if issecretvalue(has) or not has then return nil, false end
    local texture = probe:GetTexture()
    if issecretvalue(texture) then return nil, false end
    return Rules.CursorFromName(texture)
end

-- A corpse is named by its loot, so no cursor bears on it.
local function ReadUnable()
    if read.category == "corpse" then return false end
    local _, unable = ReadCursor(read.category == "giver")
    return unable
end

local function FirstQuestLine(unit)
    local data = GetTooltipUnit(unit)
    if issecretvalue(data) or type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
    for _, entry in ipairs(data.lines) do
        if not issecretvalue(entry.type) and entry.type == QUEST_LINE and not issecretvalue(entry.leftText) then
            return entry.leftText
        end
    end
    return nil
end

local function ReadQuestLine()
    local ok, text = pcall(FirstQuestLine, UNIT)
    if not ok then return nil end
    return text
end

local function ReadRelated()
    local related = IsRelatedToQuest(UNIT)
    if issecretvalue(related) then return false end
    return related == true
end

-- nil means the read failed; 0 means this character lacks the profession.
local function ReadSkill(category)
    if not (GetProfessions and GetProfessionInfo) then return nil end
    local wanted = PROFESSION_OF[category]
    local unreadable = false
    for _, index in pairs({ GetProfessions() }) do
        local _, _, rank, _, _, _, skillLine, modifier = GetProfessionInfo(index)
        if issecretvalue(rank) or issecretvalue(skillLine) or issecretvalue(modifier) or skillLine == nil then
            unreadable = true
        elseif skillLine == wanted then
            return Rules.SkillFromRank(rank, modifier)
        end
    end
    if unreadable then return nil end
    return 0
end

local function ReadReach()
    local near = UnitIsInInteractRange(UNIT)
    if issecretvalue(near) then return false end
    return near and true or false
end

local function ReadObject(info)
    local rawGuid = UnitGUID(UNIT)
    local guid = nil
    if not issecretvalue(rawGuid) then guid = rawGuid end
    local id = Rules.ObjectID(guid)
    local node = id and KE.GetWorldHighlightsNodes()[id]
    local nodeCategory = node and node[1]
    local isBobber = id == BOBBER
    local cursor = ReadCursor(false)

    local category = Rules.ObjectCategory(nodeCategory, isBobber, cursor, false)
    local gathered = category == "herb" or category == "ore"
    local skill = gathered and ReadSkill(category) or nil
    if not gathered or (skill and skill <= 0) then
        local questLine = ReadQuestLine()
        category = Rules.ObjectCategory(nodeCategory, isBobber, cursor, questLine ~= nil or ReadRelated(), skill)
        info.line = questLine
    end
    if not category then return nil end

    if category == "herb" or category == "ore" then
        info.skill = skill
        info.need = node and node[2]
        if info.need and info.skill then info.tier = Rules.Tier(info.skill, info.need) end
    end
    info.category = category
    info.guid = guid
    info.locked = Rules.IsLocked(category, info.tier, info.skill, false, false)
    return info
end

local function ReadUnit(info)
    local dead = UnitIsDead(UNIT)
    if issecretvalue(dead) then return nil end
    local rawGuid = UnitGUID(UNIT)
    local guid = nil
    if not issecretvalue(rawGuid) then guid = rawGuid end
    local category
    if dead then
        -- A tainted caller cannot pass a secret GUID, so that corpse stays dark.
        if not guid then return nil end
        local ok, hasLoot, canLoot = pcall(CanLootUnit, guid)
        if not ok or issecretvalue(hasLoot) or issecretvalue(canLoot) then return nil end
        category = Rules.UnitCategory(nil, true, hasLoot, canLoot)
    else
        local cursor = ReadCursor(true)
        category = Rules.UnitCategory(cursor, false)
    end
    if not category then return nil end
    info.category = category
    info.guid = guid
    info.locked = false
    return info
end

local function ReadTarget(info)
    wipe(info)
    local object = UnitIsGameObject(UNIT)
    if issecretvalue(object) then return nil end
    if object then return ReadObject(info) end
    local exists = UnitExists(UNIT)
    if issecretvalue(exists) or not exists then return nil end
    return ReadUnit(info)
end

local function FillFacts()
    facts.inCombat = fighting or InCombatLockdown()
    facts.inInstance = IsInInstance()
    local tracker = KitnEssentials:GetModule("KickTracker", true)
    facts.trackerPlates = tracker ~= nil and tracker.platesOn == true
end

---------------------------------------------------------------------------------
-- The effect on the plate
---------------------------------------------------------------------------------
local function EnsureFx()
    if fx then return end
    -- Named so the profiler finds it: its OnUpdate is the module's driver.
    fx = Effects.New(UIParent, "KE_WorldHighlightsEffect")
    fx:Hide()
    line = fx:CreateFontString(nil, "OVERLAY")
    KE:ApplyThemeFont(line, LINE_SIZE)
    line:Hide()
end

local function ShowBar()
    if not barOwner then return end
    for i = 1, #BAR_PARTS do
        local part = barOwner[BAR_PARTS[i]]
        if part then part:SetAlpha(barAlpha[i] or 1) end
    end
    barOwner = nil
end

local function HideBar(plate)
    local unitFrame = plate.UnitFrame
    if not unitFrame then return end
    barOwner = unitFrame
    for i = 1, #BAR_PARTS do
        local part = unitFrame[BAR_PARTS[i]]
        if part then
            local alpha = part:GetAlpha()
            barAlpha[i] = not issecretvalue(alpha) and alpha or 1
            part:SetAlpha(0)
        end
    end
end

-- A giver that dies while lit keeps its plate and becomes a corpse, so this runs at
-- each read of a lit target, not only at light-up.
local function SyncBar(plate)
    if not Rules.HidesBar(read.category, WH.db.HideGiverBar) then
        ShowBar()
    elseif not barOwner then
        HideBar(plate)
    end
end

local function UpdateAnchor()
    local below = UNIT_Y
    if objectAnchored then below = OBJECT_Y_FAR + (OBJECT_Y_NEAR - OBJECT_Y_FAR) * fx.lock end
    local y = WH.db.EffectHeight - below
    if y == anchorY then return end
    anchorY = y
    fx:SetPoint("CENTER", litPlate, "CENTER", 0, y)
end

local function Drive(_, elapsed)
    stepPending = stepPending + elapsed
    if stepPending >= Effects.EFFECT_STEP then
        Effects.Step(fx, stepPending)
        stepPending = 0
        UpdateAnchor()
    end
    reachPending = reachPending + elapsed
    if reachPending >= REACH_CHECK then
        local waited = reachPending
        reachPending = 0
        WH:CheckReach(waited)
    end
end

function WH:PlayReachSound(key)
    if not key or key == "None" or not KE.LSM then return end
    local path = KE.LSM:Fetch("sound", key)
    if path then PlaySoundFile(path, SOUND_CHANNEL) end
end

function WH:Paint()
    local db = self.db
    Effects.Set(fx, db.Effect[read.category], db.Brightness / 100, db.Size / 100, shown.ready, shown.locked)
    local text, rgb
    if db.ShowLine then
        if read.category == "quest" then
            text, rgb = read.line, QUEST_LINE_RGB
        elseif read.tier then
            text, rgb = Rules.TierText(read.category, read.need, read.tier), TIER_RGB[read.tier]
        end
    end
    if text then
        line:SetText(text)
        line:SetTextColor(rgb[1], rgb[2], rgb[3])
        line:Show()
    else
        line:Hide()
    end
end

-- No event says that the Interrupt Tracker's plates started, and a giver can die
-- while lit, so a lit corpse or giver is evaluated again here. A change in reach
-- also changes what the cursor means, so every lit object reads it again here.
function WH:CheckReach(waited)
    if not objectAnchored then
        self:Evaluate(true)
        if not litPlate then return end
    end
    local ready = ReadReach()
    local locked = Rules.IsLocked(read.category, read.tier, read.skill, ReadUnable(), ready)
    local was = shown.ready
    if not Rules.HoldStep(shown, ready, locked, waited) then return end

    if locked and self.db.HideLocked then
        self:SetPlate(false)
        self:Release()
        return
    end
    self:Paint()
    local now = GetTime()
    if Rules.BurstDue(was, ready, locked, now, burstLog, read.guid) then
        Rules.NoteBurst(burstLog, now, read.guid)
        self.burstCount = self.burstCount + 1
        Effects.Burst(fx)
        if self.db.PlaySound then self:PlayReachSound(self.db.SoundFile) end
    end
end

function WH:Attach(plate)
    EnsureFx()
    litPlate = plate
    shown.ready, shown.locked = ReadReach(), read.locked
    shown.wantReady, shown.wantLocked, shown.heldFor = shown.ready, shown.locked, nil
    objectAnchored = Rules.IsGameObject(read.category)
    anchorY = nil
    stepPending, reachPending = 0, 0

    fx:SetParent(plate)
    local level = plate:GetFrameLevel()
    if not issecretvalue(level) then fx:SetFrameLevel(max(level - 1, 0)) end
    fx:SetIgnoreParentAlpha(true)
    fx:ClearAllPoints()
    line:ClearAllPoints()
    line:SetPoint("TOP", plate, "BOTTOM", 0, LINE_Y)

    self:Paint()
    Effects.Start(fx)
    SyncBar(plate)
    UpdateAnchor()
    fx:Show()
    fx:SetScript("OnUpdate", Drive)
    self:WatchPlates()
    self:SizeIcon()
end

function WH:Release()
    if not litPlate then return end
    ShowBar()
    fx:SetScript("OnUpdate", nil)
    fx:Hide()
    fx:ClearAllPoints()
    fx:SetParent(UIParent)
    litPlate = nil
    self:WatchPlates()
end

-- Plate removals matter only while a plate carries the effect or a sized icon.
function WH:WatchPlates()
    if litPlate or icon then
        self:RegisterEvent("NAME_PLATE_UNIT_REMOVED", "OnPlateRemoved")
    else
        self:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
    end
end

local function Usable(frame)
    if not frame then return false end
    local forbidden = frame:IsForbidden()
    return not issecretvalue(forbidden) and not forbidden
end

-- Both calls are protected functions, which a protected frame refuses in lockdown.
-- Only a frame that reads unprotected is ever held, so a held frame can be let go in
-- lockdown too.
local function Unprotected(frame)
    local protected = frame:IsProtected()
    return not issecretvalue(protected) and not protected
end

-- An owed release is tried again at each soft-target change, plate removal and
-- combat end, with the module on or off, until the frame takes it. Only the owed
-- hold is tried: a newer hold is made only after the owed one is let go.
local function WatchRelease(owed)
    if owed then
        owedHold = iconHold
        if not releaseWatch then
            releaseWatch = CreateFrame("Frame")
            releaseWatch:SetScript("OnEvent", function()
                if owedHold and owedHold == iconHold then WH:FreeIcon() end
            end)
        end
        releaseWatch:RegisterEvent("PLAYER_SOFT_INTERACT_CHANGED")
        releaseWatch:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
        releaseWatch:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        owedHold = nil
        if releaseWatch then releaseWatch:UnregisterAllEvents() end
    end
end

-- A held frame that reads protected in lockdown, or whose security reads secret,
-- keeps the hold and is owed its release. One that reads forbidden takes no call and
-- is dropped.
function WH:FreeIcon()
    if not icon then return end
    local forbidden = icon:IsForbidden()
    if issecretvalue(forbidden) then
        WatchRelease(true)
        return
    end
    if not forbidden then
        local protected = icon:IsProtected()
        if issecretvalue(protected) or (protected and InCombatLockdown()) then
            WatchRelease(true)
            return
        end
        icon:SetIgnoreParentScale(false)
        icon:SetScale(1)
    end
    icon, iconPlate = nil, nil
    WatchRelease(false)
    self:WatchPlates()
end

-- The game draws its interact icon at the plate's scale, so it changes size with
-- distance. This holds it at one size on whatever the soft target is, lit or not,
-- in combat too, outside instances.
function WH:SizeIcon()
    if self.standingBy or IsInInstance() then
        self:FreeIcon()
        return
    end
    local plate = GetNamePlateForUnit(UNIT)
    if issecretvalue(plate) then plate = nil end
    if plate and plate == iconPlate then return end
    self:FreeIcon()
    if icon or not Usable(plate) then return end
    local unitFrame = plate.UnitFrame
    local frame = unitFrame and unitFrame.SoftTargetFrame
    if not (Usable(frame) and Unprotected(frame)) then return end
    local width, scale = frame:GetWidth(), UIParent:GetEffectiveScale()
    if issecretvalue(width) or issecretvalue(scale) or not (width > 0 and scale > 0) then return end
    frame:SetIgnoreParentScale(true)
    frame:SetScale(scale * ICON_SIZE / width)
    icon, iconPlate = frame, plate
    iconHold = iconHold + 1
    self:WatchPlates()
end

function WH:WaitForPlate()
    if waitingForPlate then return end
    waitingForPlate = true
    self:RegisterEvent("NAME_PLATE_UNIT_ADDED", "OnPlateAdded")
end

function WH:StopWaiting()
    if not waitingForPlate then return end
    waitingForPlate = false
    self:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
end

-- A rival's values must not be saved as the player's, and it may still be writing,
-- so nothing here writes or restores while one runs. A rival's own switch can
-- start it at any time, and it may then write the plate setting too. Returns true
-- while one runs.
function WH:HoldForRival()
    local rival = KE:GetRunningRival("WorldHighlights")
    if not rival then return false end
    if self.standingBy ~= rival then RefreshPage() end
    self.standingBy = rival
    self:Release()
    self:FreeIcon()
    self:StopWaiting()
    self:UnregisterAllEvents()
    listening = false
    plateOpen = nil
    self.fishingDeferred = false
    return true
end

-- skipRival is the driver's call: the rival test allocates, and that path repeats.
-- A plate write on that path still tests, in SetPlate.
function WH:Evaluate(skipRival)
    if self.standingBy then return end
    if not skipRival and self:HoldForRival() then return end
    local db = self.db
    FillFacts()
    -- Nothing about the target is read in combat, or where nothing can light.
    if not Rules.PlaceOpen(facts) then
        self:SetPlate(false)
        self:Release()
        return
    end

    local target = ReadTarget(read)
    local wanted = target and db.Show[target.category] == true
        and Rules.CategoryOpen(target.category, facts)
        and not (target.locked and db.HideLocked)
    if not wanted then
        self:SetPlate(false)
        self:Release()
        return
    end

    self:SetPlate(true)
    if self.standingBy then return end
    local plate = GetNamePlateForUnit(UNIT)
    if issecretvalue(plate) or not plate then
        self:Release()
        self:WaitForPlate()
        return
    end
    self:StopWaiting()
    -- An object and a unit anchor differently, so a change of kind lights again.
    if plate ~= litPlate or Rules.IsGameObject(target.category) ~= objectAnchored then self:Release() end
    if litPlate then
        self:Paint()
        SyncBar(litPlate)
    else
        self:Attach(plate)
    end
end

---------------------------------------------------------------------------------
-- Event Handlers
---------------------------------------------------------------------------------
function WH:OnSoftChanged()
    plateTries = 0
    self:Release()
    self:Evaluate()
    self:SizeIcon()
end

function WH:OnPlateAdded(_, unit)
    if issecretvalue(unit) or type(unit) ~= "string" then return end
    if litPlate then return end
    local same = UnitIsUnit(unit, UNIT)
    if not issecretvalue(same) and not same then return end
    self:Evaluate()
end

-- Plates are recycled, so the effect, any hidden bar and a sized icon must not ride
-- along.
function WH:OnPlateRemoved(_, unit)
    if issecretvalue(unit) or type(unit) ~= "string" then return end
    local plate = GetNamePlateForUnit(unit)
    if issecretvalue(plate) or not plate then return end
    if plate == iconPlate then self:FreeIcon() end
    if plate ~= litPlate then return end
    self:Release()
    self:WaitForPlate()
end

function WH:OnCombatStart()
    fighting = true
    combatRun = combatRun + 1
    plateTries = 0
    if self:HoldForRival() then return end
    self:SetPlate(false)
    self:Release()
end

-- A corpse's loot can read empty at combat's end; its loot event covers a later change,
-- and this one more read covers none coming. A new fight or a module turned off moves
-- the run. Evaluate tests for a rival before it writes.
function WH:ReadAgainSoon()
    combatRun = combatRun + 1
    local run = combatRun
    C_Timer.After(COMBAT_AGAIN, function()
        if run == combatRun and not litPlate then WH:Evaluate() end
    end)
end

-- A waiting write goes back through ApplySettings, which tests for a rival and a
-- fishing session and then evaluates. It waits a frame, past a rival's own restore
-- from this same event.
function WH:OnCombatEnd()
    fighting = false
    if self:HoldForRival() then
        self.writesPending = false
        return
    end
    self:ReadAgainSoon()
    if self.writesPending then
        self.writesPending = false
        C_Timer.After(0, function() WH:ApplySettings() end)
        return
    end
    self:Evaluate()
    self:SizeIcon()
end

-- A corpse's loot can arrive after every read, so the soft target's own loot change
-- reads it again. The place test comes first, as in Evaluate, and any other unit's
-- loot returns at the compare.
function WH:OnUnitLoot(_, guid)
    FillFacts()
    if not Rules.PlaceOpen(facts) then return end
    if issecretvalue(guid) or type(guid) ~= "string" then return end
    local soft = UnitGUID(UNIT)
    if issecretvalue(soft) or soft ~= guid then return end
    self:Evaluate()
end

-- One run per frame for every kept change. Each CVar is set back at most KEEP_LIMIT
-- times per session or enable: a count reset by each apply would let a writer that
-- answers every apply keep going. The change was noted when it came, so a run that
-- defers in lockdown or passes the limit still leaves the latest value to restore.
local function KeepFlush()
    keepQueued = false
    if not (WH:IsEnabled() and WH.db.Enabled) or WH.standingBy or WH:HoldForRival() or IsInInstance() then
        wipe(keepPending)
        return
    end
    -- In lockdown the set-back waits for the write at combat's end, which spends no
    -- count, so a fight cannot use the limit up with no write.
    if InCombatLockdown() then
        wipe(keepPending)
        WH.writesPending = true
        return
    end
    local store = Store()
    for cvar in pairs(keepPending) do
        if not Rules.SetBackDue(store and store.records[cvar]) then
            keepPending[cvar] = nil
        else
            local count = keepCount[cvar] or 0
            keepCount[cvar] = count + 1
            if not Rules.KeepDue(count) then
                keepPending[cvar] = nil
                if count == Rules.KEEP_LIMIT then
                    KE:Print(cvar .. " keeps changing, so World Highlights leaves it as it is until a reload.")
                end
            end
        end
    end
    local list = Rules.KeepList(keepPending)
    wipe(keepPending)
    WH:RunList(list)
end

function WH:QueueKeep(cvar)
    keepPending[cvar] = true
    if keepQueued then return end
    keepQueued = true
    C_Timer.After(0, KeepFlush)
end

-- A change to a kept setting is noted at once and set back a frame later, after a
-- rival test: a rival may set the same setting back from this event, and its value
-- must not be noted as the player's. A graphics preset turns the sparkle flag off,
-- and takes a moment to finish.
function WH:OnCVarUpdate(_, name)
    if issecretvalue(name) or type(name) ~= "string" then return end
    -- Another writer's change to the plate setting leaves the cached state wrong, so
    -- the next plate write reads the setting again.
    if name:lower() == PLATE_NAME then
        plateOpen = nil
        return
    end
    local kept = Rules.KeptCVar(name)
    if kept and writingName and Rules.IsEcho(kept, C_CVar.GetCVar(kept), writingName, writingValue) then return end
    if kept then
        if self:HoldForRival() then return end
        local store = Store()
        if not store then return end
        local record = Rules.NoteChange(store.records[kept], kept, C_CVar.GetCVar(kept))
        store.records[kept] = record
        if Rules.SetBackDue(record) then self:QueueKeep(kept) end
        return
    end
    if not self.db.KeepQuestSparkle then return end
    if not SPARKLE_WATCH[name:lower()] then return end
    if self:HoldForRival() then return end
    sparkleRun = sparkleRun + 1
    local run = sparkleRun
    C_Timer.After(SPARKLE_AGAIN, function()
        if run ~= sparkleRun or not WH:IsEnabled() or WH.standingBy or WH:HoldForRival() then return end
        WH:RunList(Rules.QuestList(WH.db.KeepQuestSparkle == true))
    end)
end

---------------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------------
function WH:StartWorld()
    fighting = InCombatLockdown()
    self:RegisterEvent("PLAYER_SOFT_INTERACT_CHANGED", "OnSoftChanged")
    self:RegisterEvent("PLAYER_REGEN_DISABLED", "OnCombatStart")
    self:RegisterEvent("PLAYER_REGEN_ENABLED", "OnCombatEnd")
    self:RegisterEvent("QUEST_LOG_UPDATE", "RefreshLit")
    self:RegisterEvent("SKILL_LINES_CHANGED", "RefreshLit")
    if self.db.Show.corpse == true then
        self:RegisterEvent("UNIT_LOOT", "OnUnitLoot")
    else
        self:UnregisterEvent("UNIT_LOOT")
    end
end

-- Runs at every PLAYER_ENTERING_WORLD for an enabled module, and from the page.
function WH:ApplySettings()
    if not (self:IsEnabled() and self.db.Enabled) then return end
    self.applyDue = false

    if self:HoldForRival() then return end
    self.standingBy = nil
    -- Before the first write, so another addon's answer to it is noted. Core calls this
    -- inside its own event, where the registration waits, so the writes wait a frame.
    if not listening then
        listening = true
        self:RegisterEvent("CVAR_UPDATE", "OnCVarUpdate")
        C_Timer.After(0, function() WH:ApplySettings() end)
        return
    end

    -- A session holds neither the plate nor the sparkle flag, so only the rest waits.
    if FishingHolds() then
        self.fishingDeferred = true
        self:WaitForFishingEnd()
        self:RunList(Rules.QuestList(self.db.KeepQuestSparkle == true))
    else
        self.fishingDeferred = false
        self:WriteCVars()
    end
    self:StartWorld()
    plateTries = 0
    self:Release()
    self:Evaluate()
    self:SizeIcon()
end

function WH:RefreshLit()
    if litPlate then self:Evaluate() end
end

function WH:InteractNote()
    if Rules.InteractOff(C_CVar.GetCVar(Rules.INTERACT_CVAR)) then
        return KE:Gold("Enable Interact Key") .. " is off in the game's settings, so nothing lights."
    end
    local key = GetBindingKey("INTERACTTARGET")
    if issecretvalue(key) or not key then
        return KE:Gold("Interact Key") .. " is not bound. Set it in the game's key bindings to use the lit object."
    end
    return KE:Gold("Interact Key") .. " is " .. key .. ". It gathers, loots or uses the lit object."
end

-- Read by an in-game probe: whether an effect is lit, and whether its OnUpdate
-- is attached.
function WH:IsLit()
    return litPlate ~= nil, fx ~= nil and fx:GetScript("OnUpdate") ~= nil
end

-- Read by an in-game probe: the reach and the gray the effect shows.
function WH:LitState()
    return shown.ready, shown.locked
end

---------------------------------------------------------------------------------
-- Lifecycle
---------------------------------------------------------------------------------
function WH:UpdateDB()
    self.db = KE.db.profile.WorldHighlights
    -- An imported profile can carry a value of the wrong type, which the effect and the
    -- page would both do arithmetic on.
    Rules.Repair(self.db, KE:GetDefaultDB().profile.WorldHighlights)
    self:CheckRestore()
end

function WH:OnInitialize()
    self:UpdateDB()
    self:SetEnabledState(false)
end

-- Writes nothing itself. Core's call at PLAYER_ENTERING_WORLD and the page's call for
-- a late enable each clear the flag; a profile switch that turns the module on makes
-- neither, so the apply runs a frame later.
function WH:OnEnable()
    restoreGen = restoreGen + 1
    restoreWaiting = false
    self.applyDue = true
    C_Timer.After(0, function()
        if WH.applyDue then WH:ApplySettings() end
    end)
end

function WH:OnDisable()
    self:Release()
    self:FreeIcon()
    self:UnregisterAllEvents()
    listening = false
    wipe(keepPending)
    wipe(keepCount)
    waitingForPlate = false
    plateOpen = nil
    sparkleRun = sparkleRun + 1
    combatRun = combatRun + 1
    self.fishingDeferred = false
    self.writesPending = false
    self.standingBy = nil
    -- Here as well as in the restore: an enable can cancel that restore, and it is
    -- still a new enable.
    local store = Store()
    if store then store.interactSet = false end
    self:RestoreSoon()
end
