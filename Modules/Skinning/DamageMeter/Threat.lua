-- ╔══════════════════════════════════════════════════════════╗
-- ║  DamageMeter/Threat.lua                                  ║
-- ║  Module: Damage Meter                                    ║
-- ║  Purpose: The Threat view, on WoW Forever only: its      ║
-- ║           rules and its read of the group's threat,      ║
-- ║           served as a plain-table session.               ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@class DamageMeter: AceModule, AceEvent-3.0
local DM = KitnEssentials:GetModule("DamageMeter")

local math_floor = math.floor
local format = string.format
local table_sort = table.sort

local EDGE, PULL_ROW = "AggroEdge", "PullRow"
DM.THREAT_EDGE, DM.THREAT_PULL_ROW = EDGE, PULL_ROW

local RED_AT, AMBER_AT = 95, 80

function DM.ThreatPullRaw(raw, scaled)
    if not scaled or scaled <= 0 then return nil end
    return raw * 100 / scaled
end

function DM.ThreatPct(scaled)
    return math_floor(scaled + 0.5)
end

function DM.ThreatBlock(pct)
    if pct >= RED_AT then return "red" end
    if pct >= AMBER_AT then return "amber" end
    return nil
end

function DM.ThreatHolderLabel(role)
    if role == "TANK" then return "TANK" end
    return "AGGRO"
end

-- Returns the block behind the number. AGGRO warns the group, so solo it has none.
-- In Pull Aggro row AGGRO's is the only block.
function DM.ThreatDress(layout, isHolder, label, pct, inGroup)
    if isHolder then
        if label == "AGGRO" and inGroup then return "red" end
        return nil
    end
    if layout == PULL_ROW then return nil end
    return DM.ThreatBlock(pct)
end

-- Filled as percents are seen, so a steady list builds no percent strings.
local pctText = setmetatable({}, { __index = function(t, pct)
    local s = format("%d%%", pct)
    t[pct] = s
    return s
end })

function DM.ThreatRowText(layout, isHolder, label, pct, rawText, isPull)
    if isPull then return rawText end
    if layout == PULL_ROW then
        return rawText .. "  " .. (isHolder and label or pctText[pct])
    end
    if isHolder then return label end
    return pctText[pct]
end

local function ByHolderThenPercent(a, b)
    if a.holder ~= b.holder then return a.holder == true end
    if a.scaled ~= b.scaled then return a.scaled > b.scaled end
    return a.order < b.order
end

local function ByRaw(a, b)
    if a.raw ~= b.raw then return a.raw > b.raw end
    return a.order < b.order
end

function DM.ThreatSort(list, layout)
    table_sort(list, layout == PULL_ROW and ByRaw or ByHolderThenPercent)
end

-- guid is plain or nil; the caller tests secrecy. Returns whether the mob
-- changed and whether "the same mob" can be trusted, and remembers this read.
-- Only two plain GUIDs that differ prove a new mob. A moved generation or token
-- with a secret GUID can still be the same mob, and a new mob rearms the 80%
-- warning, so doubt counts as the same mob. With a secret GUID only an unmoved
-- `target` is trusted: the generation sees its every change, while a boss slot
-- or a derived token can point at another mob unseen.
function DM.ThreatMobChange(prev, guid, gen, token)
    -- No mob: nothing is evaluated, so the last plain GUID still names the mob
    -- the 80% latch belongs to. Nothing is trusted across it.
    if token == nil then
        prev.gen, prev.token = gen, nil
        return false, false
    end
    local bothPlain = guid ~= nil and prev.guid ~= nil
    local changed = bothPlain and guid ~= prev.guid
    local trusted
    if bothPlain then
        trusted = not changed
    else
        trusted = token == "target" and prev.token == "target" and gen == prev.gen
    end
    prev.guid, prev.gen, prev.token = guid, gen, token
    return changed, trusted
end

-- pct is nil when the player's own row did not read. Every doubt fails toward
-- a missed sound rather than a false one. Returns fire80, fireLost.
function DM.ThreatWarnStep(state, changed, trusted, pct, isHolder, tankSeat)
    if changed then state.armed, state.held = true, false end
    if state.armed == nil then state.armed = true end
    -- An unread row proves no new climb, so the latch stays as it was; the held
    -- state goes, so a later read cannot count as a loss.
    if pct == nil then
        state.held = false
        return false, false
    end
    local fire80, fireLost = false, false
    if pct < AMBER_AT then
        if not isHolder then state.armed = true end
    elseif state.armed and not isHolder and not tankSeat then
        state.armed = false
        fire80 = true
    end
    if isHolder then
        state.held = true
    elseif state.held then
        state.held = false
        fireLost = tankSeat == true and trusted == true
    end
    return fire80, fireLost
end

-- A stretch with no evaluation: window hidden, ticker stopped, warnings off or
-- the module disabled. No sound played in it, so the latch and the last plain
-- GUID still hold; the held state and all trust go, since no target event may
-- have been heard.
function DM.ThreatWarnGap(state, prev)
    state.held = false
    prev.gen, prev.token = nil, nil
end

local BOSS_UNITS = { "boss1", "boss2", "boss3", "boss4", "boss5" }

function DM.ThreatPickMob(attackable, friendly)
    if attackable("target") then return "target" end
    if friendly("target") and attackable("targettarget") then return "targettarget" end
    for i = 1, #BOSS_UNITS do
        if attackable(BOSS_UNITS[i]) then return BOSS_UNITS[i] end
    end
    return nil
end

local SAMPLE_CLASSES = {
    { "WARRIOR", "Warrior" }, { "ROGUE", "Rogue" }, { "MAGE", "Mage" },
    { "PRIEST", "Priest" }, { "HUNTER", "Hunter" }, { "WARLOCK", "Warlock" },
    { "DRUID", "Druid" }, { "PALADIN", "Paladin" }, { "SHAMAN", "Shaman" },
}
local SAMPLE_PCTS = { 100, 97, 91, 84, 72, 60, 48, 36, 24 }
local SAMPLE_COUNT = 40
local SAMPLE_TOP_RAW = 12000
local SAMPLE_PULL_RAW = 11000
local sampleLists = {}

local function BuildSampleRows(layout)
    local rows = {}
    for i = 1, SAMPLE_COUNT do
        local class = SAMPLE_CLASSES[(i - 1) % #SAMPLE_CLASSES + 1]
        local pct = SAMPLE_PCTS[i] or math.max(2, 24 - (i - 9))
        local raw = math_floor(SAMPLE_TOP_RAW * pct / 100)
        local isHolder = i == 1
        local label = isHolder and "TANK" or nil
        rows[i] = {
            name = class[2], classFilename = class[1], isSample = true, isLocalPlayer = false,
            holder = isHolder, scaled = pct, raw = raw, order = i,
            fillAmount = layout == PULL_ROW and raw or pct,
            threatText = DM.ThreatRowText(layout, isHolder, label, pct, DM.FormatBarValue(raw, nil, "Amount"), false),
            threatBlock = DM.ThreatDress(layout, isHolder, label, pct, true),
        }
    end
    if layout == PULL_ROW then
        rows[#rows + 1] = {
            name = "Pull Aggro", classFilename = "", isSample = true, isLocalPlayer = false,
            holder = false, scaled = 100, raw = SAMPLE_PULL_RAW, order = 0,
            fillAmount = SAMPLE_PULL_RAW, threatPull = true,
            threatText = DM.ThreatRowText(layout, false, nil, 100, DM.FormatBarValue(SAMPLE_PULL_RAW, nil, "Amount"), true),
        }
    end
    DM.ThreatSort(rows, layout)
    local rank = 0
    for i = 1, #rows do
        if not rows[i].threatPull then
            rank = rank + 1
            rows[i].threatRank = rank
        end
    end
    return rows
end

-- Returns the list and the maximum its rows fill against.
function DM.ThreatSampleRows(layout)
    if layout ~= PULL_ROW then layout = EDGE end
    local rows = sampleLists[layout]
    if not rows then
        rows = BuildSampleRows(layout)
        sampleLists[layout] = rows
    end
    return rows, layout == PULL_ROW and rows[1].raw or 100
end

---------------------------------------------------------------------------------
-- The read
--
-- UnitDetailedThreatSituation is conditionally secret, and so are names, classes,
-- roles and GUIDs: each is tested before anything compares it. A row exists only
-- when its values read plain.
---------------------------------------------------------------------------------

local issecretvalue = issecretvalue
local wipe = wipe
local math_min = math.min
local UnitExists = UnitExists
local UnitCanAttack = UnitCanAttack
local UnitIsFriend = UnitIsFriend
local UnitIsDeadOrGhost = UnitIsDeadOrGhost
local UnitIsUnit = UnitIsUnit
local UnitName = UnitName
local UnitClass = UnitClass
local UnitGUID = UnitGUID
local UnitGroupRolesAssigned = UnitGroupRolesAssigned
local UnitDetailedThreatSituation = UnitDetailedThreatSituation
local IsInRaid = IsInRaid
local IsInGroup = IsInGroup
local GetNumGroupMembers = GetNumGroupMembers
local GetNumSubgroupMembers = GetNumSubgroupMembers
local GetShapeshiftFormID = GetShapeshiftFormID
local GetSpecializationInfoForClassID = GetSpecializationInfoForClassID
local pcall = pcall

local MAX_RAID, MAX_PARTY = 40, 4
local TANK_FORMS = { [5] = true, [8] = true, [18] = true }
local PET_ICON = 132161
local SOUND_GAP = 2

local raidPets, partyPets, petOwner

-- Built on the first read, so a client that never shows Threat builds none.
local function EnsureTokens()
    if raidPets then return end
    raidPets, partyPets = {}, {}
    petOwner = { pet = "player" }
    for i = 1, MAX_RAID do
        local pet = "raidpet" .. i
        raidPets[i] = pet
        petOwner[pet] = DM.RAID_UNITS[i]
    end
    for i = 1, MAX_PARTY do
        local pet = "partypet" .. i
        partyPets[i] = pet
        petOwner[pet] = DM.PARTY_UNITS[i]
    end
end

local classMemo, specIconMemo = {}, {}
local ownRaidToken

function DM:ThreatRosterChanged()
    wipe(classMemo)
    ownRaidToken = nil
end

-- Only a found token is kept: an early roster read tries again on the next read.
local function OwnToken(inRaid)
    if not inRaid then return "player" end
    if ownRaidToken then return ownRaidToken end
    local n = math_min(GetNumGroupMembers() or 0, MAX_RAID)
    for i = 1, n do
        local same = UnitIsUnit(DM.RAID_UNITS[i], "player")
        if not issecretvalue(same) and same then
            ownRaidToken = DM.RAID_UNITS[i]
            break
        end
    end
    return ownRaidToken
end

local function ClassOf(unit)
    local class = classMemo[unit]
    if class then return class end
    local _, file = UnitClass(unit)
    if issecretvalue(file) or type(file) ~= "string" or file == "" then return nil end
    classMemo[unit] = file
    return file
end

-- Forever has one spec per class. A failed read asks again next time, and the
-- row falls back to the class atlas meanwhile.
local function SpecIconOf(unit, class)
    local icon = specIconMemo[class]
    if icon then return icon end
    if not GetSpecializationInfoForClassID then return nil end
    local _, _, classID = UnitClass(unit)
    if issecretvalue(classID) or type(classID) ~= "number" then return nil end
    local _, _, _, fileID = GetSpecializationInfoForClassID(classID, 1)
    if issecretvalue(fileID) or type(fileID) ~= "number" then return nil end
    specIconMemo[class] = fileID
    return fileID
end

local function Attackable(unit)
    local exists = UnitExists(unit)
    if issecretvalue(exists) or not exists then return false end
    local can = UnitCanAttack("player", unit)
    if issecretvalue(can) or not can then return false end
    local dead = UnitIsDeadOrGhost(unit)
    if not issecretvalue(dead) and dead then return false end
    return true
end

local function Friendly(unit)
    local friend = UnitIsFriend("player", unit)
    if issecretvalue(friend) then return false end
    return friend and true or false
end

local rows = {}
local rowPool = {}
local pullRow = { name = "Pull Aggro", classFilename = "", isLocalPlayer = false, threatPull = true,
    holder = false, scaled = 100, order = 0 }
local session = { isThreat = true, combatSources = rows, maxAmount = 100, title = "Threat" }
local readCount, hiddenRead, holderRow, ownRow = 0, false, nil, nil
local titleName
local surnamesOn = false

-- With surnames on, the second return is the surname and the first can already
-- carry it. A row may show a half name, so a secret surname leaves the plain first
-- return; a secret first return stays as it came, for SetText.
local function RowName(unit, isPet, isOwn)
    local name, second = UnitName(unit)
    if isPet or not surnamesOn then return name end
    if isOwn and C_PlayerInfo and C_PlayerInfo.ShouldDisplaySurname then
        local display = C_PlayerInfo.ShouldDisplaySurname()
        if not issecretvalue(display) and display == false then return name end
    end
    return KE:JoinCharacterName(name, second) or name
end

local function ReadToken(unit, mob, isPet, ownUnit)
    local exists = UnitExists(unit)
    if issecretvalue(exists) or not exists then return end
    local tanking, _, scaled, _, raw = UnitDetailedThreatSituation(unit, mob)
    if issecretvalue(tanking) or issecretvalue(scaled) or issecretvalue(raw) then
        hiddenRead = true
        return
    end
    if tanking == nil or not scaled or not raw or raw <= 0 then return end
    readCount = readCount + 1
    local r = rowPool[readCount]
    if not r then
        r = {}
        rowPool[readCount] = r
    end
    local class = ClassOf(isPet and petOwner[unit] or unit)
    r.unit = unit
    r.name = RowName(unit, isPet, unit == ownUnit)
    r.classFilename = class
    if isPet then
        r.specIconID = PET_ICON
    else
        r.specIconID = class and SpecIconOf(unit, class) or nil
    end
    r.isLocalPlayer = unit == ownUnit
    r.threatPet = isPet
    r.raw, r.scaled, r.order = raw, scaled, readCount
    r.pct = DM.ThreatPct(scaled)
    r.tanking = tanking == true
    r.holder = r.tanking and not holderRow
    if r.holder then holderRow = r end
    if r.isLocalPlayer then ownRow = r end
    rows[#rows + 1] = r
end

local function ReadGroup(mob, pets, inRaid)
    local ownUnit = OwnToken(inRaid)
    if inRaid then
        local n = math_min(GetNumGroupMembers() or 0, MAX_RAID)
        for i = 1, n do
            ReadToken(DM.RAID_UNITS[i], mob, false, ownUnit)
            if pets then ReadToken(raidPets[i], mob, true, ownUnit) end
        end
    else
        ReadToken("player", mob, false, ownUnit)
        if pets then ReadToken("pet", mob, true, ownUnit) end
        local n = math_min(GetNumSubgroupMembers() or 0, MAX_PARTY)
        for i = 1, n do
            ReadToken(DM.PARTY_UNITS[i], mob, false, ownUnit)
            if pets then ReadToken(partyPets[i], mob, true, ownUnit) end
        end
    end
end

-- Formats only when this row's raw moved, whatever else changed on the row.
local function RawTextOf(r)
    if r.rawTextFor ~= r.raw then
        r.rawTextFor = r.raw
        local text = DM.FormatBarValue(r.raw, nil, "Amount")
        r.rawText = text
    end
    return r.rawText
end

local function DressRow(r, layout, inGroup)
    local label
    if r.holder then
        local role
        if not r.threatPet then
            role = UnitGroupRolesAssigned(r.unit)
            if issecretvalue(role) then role = nil end
        end
        label = DM.ThreatHolderLabel(role)
    end
    r.threatBlock = DM.ThreatDress(layout, r.holder, label, r.pct, inGroup)
    if layout == PULL_ROW then
        r.fillAmount = r.raw
    else
        r.fillAmount = math_min(r.scaled, 100)
    end
    if r.textLayout ~= layout or r.textPct ~= r.pct or r.textRaw ~= r.raw or r.textLabel ~= label then
        r.textLayout, r.textPct, r.textRaw, r.textLabel = layout, r.pct, r.raw, label
        local rawText = layout == PULL_ROW and RawTextOf(r) or nil
        r.threatText = DM.ThreatRowText(layout, r.holder, label, r.pct, rawText, false)
    end
end

local function AddPullRow()
    if not ownRow or ownRow.holder then return end
    local raw = DM.ThreatPullRaw(ownRow.raw, ownRow.scaled)
    if not raw then return end
    pullRow.raw, pullRow.fillAmount = raw, raw
    pullRow.threatText = DM.ThreatRowText(PULL_ROW, false, nil, 100, RawTextOf(pullRow), true)
    rows[#rows + 1] = pullRow
end

local function TankSeat()
    local role = UnitGroupRolesAssigned("player")
    if not issecretvalue(role) and role == "TANK" then return true end
    local form = GetShapeshiftFormID and GetShapeshiftFormID()
    if issecretvalue(form) or form == nil then return false end
    return TANK_FORMS[form] == true
end

local soundBlocked = {}

-- The gap keeps a target flipped between two mobs from stacking plays.
function DM:PlayThreatSound(key)
    if not key or key == "None" or soundBlocked[key] or not KE.LSM then return end
    local path = KE.LSM:Fetch("sound", key, true)
    if not path then return end
    pcall(PlaySoundFile, path, "Master")
    soundBlocked[key] = true
    C_Timer.After(SOUND_GAP, function() soundBlocked[key] = nil end)
end

local warnState, mobPrev = {}, {}

local function StepWarnings(self, db, mob)
    local guid
    if mob then
        local read = UnitGUID(mob)
        if not issecretvalue(read) then guid = read end
    end
    local changed, trusted = DM.ThreatMobChange(mobPrev, guid, self._threatTargetGen or 0, mob)
    local pct, isHolder
    if ownRow then pct, isHolder = ownRow.pct, ownRow.tanking end
    local fire80, fireLost = DM.ThreatWarnStep(warnState, changed, trusted, pct, isHolder == true, TankSeat())
    if fire80 and db.WarnEnabled then self:PlayThreatSound(db.WarnSound) end
    if fireLost and db.LostEnabled then self:PlayThreatSound(db.LostSound) end
end

local function SetTitle(mob)
    local name
    if mob then
        local read = UnitName(mob)
        if not issecretvalue(read) then name = read end
    end
    if not name or name == "" then
        titleName = nil
        session.title = "Threat"
    elseif name ~= titleName then
        titleName = name
        session.title = "Threat - " .. name
    end
end

-- The caller's cache makes this one build per Tick, whatever windows ask.
function DM:ThreatSession()
    -- OnDisable's final Tick still renders; a read then would refill the roster
    -- memos it just cleared, and no roster event would correct them.
    local db = self.enabled and self.db and self.db.Threat
    if not db then return nil end
    EnsureTokens()
    local layout = db.Bars == PULL_ROW and PULL_ROW or EDGE
    readCount, hiddenRead, holderRow, ownRow = 0, false, nil, nil
    wipe(rows)

    local mob = DM.ThreatPickMob(Attackable, Friendly)
    SetTitle(mob)
    if mob then
        surnamesOn = KE:UsesSurnames()
        ReadGroup(mob, db.ShowPets ~= false, IsInRaid())
        local inGroup = IsInGroup()
        for i = 1, #rows do DressRow(rows[i], layout, inGroup) end
        if layout == PULL_ROW then AddPullRow() end
        DM.ThreatSort(rows, layout)
        local rank = 0
        for i = 1, #rows do
            local r = rows[i]
            if r.threatPull then
                r.threatRank = nil
            else
                rank = rank + 1
                r.threatRank = rank
            end
        end
    end

    session.maxAmount = (layout == PULL_ROW and rows[1]) and rows[1].raw or 100
    if not mob then
        session.emptyText = "No target"
    elseif hiddenRead then
        session.emptyText = "Group hidden on this mob"
    elseif #rows == 0 then
        session.emptyText = "No threat yet"
    else
        session.emptyText = nil
    end

    if self._ticker and (db.WarnEnabled or db.LostEnabled) then
        StepWarnings(self, db, mob)
    else
        DM.ThreatWarnGap(warnState, mobPrev)
    end
    return session
end

---------------------------------------------------------------------------------
-- Target watch: the one event the view adds, held only while a Threat window is
-- on screen.
---------------------------------------------------------------------------------

local paintPending = false

-- Threat windows alone: a new target or a Threat setting must not repaint any
-- other view. The view is resolved now, not read from W._isThreat, because a boss
-- pull can end a picked Threat with no render behind it.
local function FlushThreatPaint()
    paintPending = false
    if not DM.enabled or not DM.windows_rt then return end
    if DM._sessionCache then DM._sessionCache[DM.THREAT_TYPE] = nil end
    for _, W in pairs(DM.windows_rt) do
        if W.frame and W.frame:IsVisible() then
            local cfg = DM:ResolveWindowConfig(W.idx)
            if cfg and DM:EffectiveMeterType(W.idx, cfg) == DM.THREAT_TYPE then
                DM:RenderWindowAndDetail(W)
            end
        end
    end
end

function DM:RequestThreatPaint()
    if paintPending then return end
    paintPending = true
    C_Timer.After(0, FlushThreatPaint)
end

function DM:OnThreatTargetChanged()
    self._threatTargetGen = (self._threatTargetGen or 0) + 1
    self:RequestThreatPaint()
end

-- No target event is heard from here on, so the warnings trust nothing they
-- remember. The roster memos go too: a disabled module hears no roster event, so
-- a raid slot could later name someone else as the player.
function DM:StopThreatWatch()
    self._threatWatching = false
    DM.ThreatWarnGap(warnState, mobPrev)
    self:ThreatRosterChanged()
end

function DM:SyncThreatWatch()
    if not self.threatOffered then return end
    local want = false
    if self.enabled and self.windows_rt then
        for _, W in pairs(self.windows_rt) do
            if W._isThreat and W.frame and W.frame:IsVisible() then
                want = true
                break
            end
        end
    end
    if want == (self._threatWatching == true) then return end
    if want then
        self._threatWatching = true
        self:RegisterEvent("PLAYER_TARGET_CHANGED", "OnThreatTargetChanged")
    else
        self:UnregisterEvent("PLAYER_TARGET_CHANGED")
        self:StopThreatWatch()
    end
end

-- A hidden window read nothing, so it needs a paint when it comes back.
function DM:OnThreatFrameShown()
    self:SyncThreatWatch()
    if self._threatWatching then self:RequestThreatPaint() end
end
