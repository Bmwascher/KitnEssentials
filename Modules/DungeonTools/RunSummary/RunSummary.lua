-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/DungeonTools/RunSummary/RunSummary.lua          ║
-- ║  Module: Run Summary                                     ║
-- ║  Purpose: Records each dungeon or raid visit and boss    ║
-- ║           kill on this character. Forever only.          ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@class RunSummary: AceModule, AceEvent-3.0
local RS = KitnEssentials:NewModule("RunSummary", "AceEvent-3.0")
local Rules = KE.RunRules

-- Registered only while a run is open.
local RUN_EVENTS = {
    PLAYER_DEAD = "OnPlayerDead",
    PLAYER_ALIVE = "OnAliveChanged",
    PLAYER_UNGHOST = "OnAliveChanged",
    PLAYER_XP_UPDATE = "OnXPUpdate",
    PLAYER_LEVEL_UP = "OnLevelUp",
    CHAT_MSG_MONEY = "OnMoney",
    CHAT_MSG_LOOT = "OnLoot",
    GROUP_ROSTER_UPDATE = "OnRosterChanged",
}

local function Safe(value)
    if KE:IsSecretValue(value) then return nil end
    return value
end

---------------------------------------------------------------------------------
-- Settings and store
---------------------------------------------------------------------------------

function RS:UpdateDB()
    self.db = KE.db.profile.Dungeons.RunSummary
end

function RS:OnInitialize()
    self:UpdateDB()
    self:SetEnabledState(false)
end

function RS:Store(create)
    local charStore = KE:GetCharStore(create)
    if not charStore then return nil end
    local store = charStore.RunSummary
    if not store and create then
        store = { runs = {}, kills = {}, dungeons = {}, live = {} }
        charStore.RunSummary = store
    end
    return store
end

function RS:Account(create)
    local global = KE.db and KE.db.global
    if not global then return nil end
    local account = global.RunSummary
    if not account and create then
        account = { hour = {}, board = {}, names = {} }
        global.RunSummary = account
    end
    return account
end

function RS:OpenRun()
    local store = self:Store()
    return store and store.open, store
end

function RS:Dungeon(store, open)
    local place = Rules.PlaceIndex(open.map, open.name)
    local record = store.dungeons[place]
    if not record then
        record = { name = open.name, runs = 0 }
        store.dungeons[place] = record
    end
    return record
end

---------------------------------------------------------------------------------
-- Where the player is
---------------------------------------------------------------------------------

-- Returns "in", "out" or "secret", then an instance's map, name and kind.
-- Difficulty is never read: a place is its map id, or its name with no map id.
function RS:CurrentInstance()
    local inside, kind = IsInInstance()
    if KE:IsSecretValue(inside) or KE:IsSecretValue(kind) then return "secret" end
    if not inside or (kind ~= "party" and kind ~= "raid") then return "out" end
    local name, _, _, _, _, _, _, map = GetInstanceInfo()
    if KE:IsSecretValue(name) or KE:IsSecretValue(map) then return "secret" end
    if type(name) ~= "string" or name == "" then return "secret" end
    return "in", type(map) == "number" and map or 0, name, kind
end

-- nil when the answer reads secret, which keeps the run open.
function RS:IsGhost()
    local ghost = UnitIsDeadOrGhost("player")
    if KE:IsSecretValue(ghost) then return nil end
    return ghost and true or false
end

---------------------------------------------------------------------------------
-- Run state
---------------------------------------------------------------------------------

-- how: "zone" is a real zone change, "login" a login, "load" a reload or turn-on,
-- "alive" coming back to life. Only "zone" prints an enter line or counts an entry.
function RS:SyncZone(how)
    local store = self:Store(true)
    if not store then return end
    local open = store.open
    local state, map, name, kind = self:CurrentInstance()
    local same = open ~= nil and state == "in" and Rules.SamePlace(open.map, open.name, map, name)
    local action = Rules.ZoneDecision(open ~= nil, state, same, self:IsGhost(), how == "login")
    local now = time()
    -- After a login or reload the run ended when the session did, and prints no line.
    -- Neither is a run that an earlier session left open and turn-on found.
    local quiet = how == "login" or how == "load" or (open ~= nil and open.id == self.staleRun)
    self.staleRun = nil
    if action == "begin" then
        self:EnterPlace(store, map, name, kind, how)
    elseif action == "replace" then
        self:CloseRun(not quiet, quiet and open.seen or nil)
        self:EnterPlace(store, map, name, kind, how)
    elseif action == "resume" then
        Rules.CloseGap(open, now)
        self:Attach(open)
    elseif action == "hold" then
        -- A reload's gap ends here, and the corpse run's starts.
        if not open.seenGhost then Rules.CloseGap(open, now) end
        Rules.OpenGap(open, now, true)
        self:Attach(open)
    elseif action == "close" then
        self:CloseRun(not quiet, quiet and open.seen or nil)
    end
end

function RS:EnterPlace(store, map, name, kind, how)
    if how ~= "zone" then
        self:BeginRun(store, map, name, kind)
        return
    end
    local now = time()
    local place = Rules.PlaceIndex(map, name)
    local live = store.live[place]
    -- This may be the same copy. It counts as new until a copy id proves otherwise, so
    -- nothing merges on a guess, and its enter line waits for that answer.
    store.reentry = nil
    if live and live.copy and Rules.CanResume(live.left, now, Rules.HOUR) then
        store.reentry = { place = place, copy = live.copy, run = live.run, counted = now }
    end
    local back = store.reentry
    store.live[place] = {}
    self:AddHourEntry(store, map, name, now)
    local open = self:BeginRun(store, map, name, kind)
    if not (back and back.run) then
        self:PrintEnter(store, open)
    elseif open.clockAt then
        -- Entering in combat started the clock, so no first pull will come to tell it.
        self:TellHeldEntry(store, open)
    end
end

function RS:BeginRun(store, map, name, kind)
    local _, class = UnitClass("player")
    local now = time()
    store.lastRunId = Rules.NextRunId(store.lastRunId, now)
    local open = {
        id = store.lastRunId,
        entered = now,
        map = map,
        name = name,
        kind = kind,
        class = Safe(class),
        level = Safe(UnitLevel("player")),
        bosses = 0,
        wipes = 0,
        deaths = {},
        rep = {},
        team = {},
        drops = {},
    }
    store.open = open
    Rules.AddXP(open, Safe(UnitXP("player")), Safe(UnitXPMax("player")), true)
    self:PickPar(store, open)
    self:Attach(open)
    return open
end

-- Everything an open run needs from this session, whether it is new or resumed.
function RS:Attach(open)
    self:SetRunEvents(true)
    self:RefreshRoster(open)
    self:ScanDeaths(true)
    if not open.clockAt and not open.seen and InCombatLockdown() then open.clockAt = time() end
    self:SyncOptionalEvents()
    self:Changed("open")
end

function RS:CloseRun(announce, at)
    local open, store = self:OpenRun()
    if not open then return end
    local now = at or time()
    open.inside = Rules.InsideTime(open, now)
    open.left = now
    Rules.CloseGap(open, now)
    open.levelEnd = open.levelEnd or Safe(UnitLevel("player"))
    store.open = nil
    self.fight, self.deathFlags = nil, nil
    self:RememberCopy(store, open)
    self:SetRunEvents(false)
    if Rules.IsWorthKeeping(open) then self:SaveRun(store, open, announce) end
    self:SyncOptionalEvents()
    self:Changed("close")
end

function RS:SaveRun(store, open, announce)
    local record = self:Dungeon(store, open)
    record.runs = record.runs + 1
    open.number = record.runs
    self:SettleBest(store, open, record, announce)
    table.insert(store.runs, 1, open)
    Rules.TrimRuns(store.runs, Rules.MAX_RUNS)
    if announce and self.PrintLeave then self:PrintLeave(store, open) end
end

-- Redraws whatever is showing. Neither exists until it is wanted.
function RS:Changed(kind)
    if self.UpdateTimer then self:UpdateTimer(kind) end
    if self.RefreshWindow then self:RefreshWindow(kind) end
end

---------------------------------------------------------------------------------
-- Events by state
---------------------------------------------------------------------------------

function RS:SetRunEvents(active)
    active = active and true or false
    if active == (self.runEventsOn or false) then return end
    self.runEventsOn = active
    for event, method in pairs(RUN_EVENTS) do
        if active then
            self:RegisterEvent(event, method)
        else
            self:UnregisterEvent(event)
        end
    end
end

local function SetEvent(self, event, method, wanted)
    if wanted then
        self:RegisterEvent(event, method)
    else
        self:UnregisterEvent(event)
    end
end

function RS:SyncOptionalEvents()
    local open = self:OpenRun()
    local sharing = self.ShareActive and self:ShareActive()
    SetEvent(self, "PLAYER_REGEN_ENABLED", "OnCombatEnded", open or sharing)
    SetEvent(self, "PLAYER_REGEN_DISABLED", "OnCombatStarted", open and not open.clockAt)
    SetEvent(self, "UNIT_DIED", "OnUnitDied", open and IsInGroup())
    SetEvent(self, "CHAT_MSG_COMBAT_FACTION_CHANGE", "OnFactionChange", open and self.db.LeaveRep)
    local wantCopy = open and not open.copy
    SetEvent(self, "PLAYER_TARGET_CHANGED", "OnCopyTarget", wantCopy)
    SetEvent(self, "UPDATE_MOUSEOVER_UNIT", "OnCopyMouseover", wantCopy)
    SetEvent(self, "NAME_PLATE_UNIT_ADDED", "OnCopyUnit", wantCopy)
    SetEvent(self, "UNIT_SPELLCAST_SENT", "OnCopyCastSent", wantCopy)
    SetEvent(self, "UNIT_SPELLCAST_START", "OnCopyCastStart", wantCopy)
    SetEvent(self, "UNIT_SPELLCAST_CHANNEL_START", "OnCopyCastStart", wantCopy)
end

---------------------------------------------------------------------------------
-- Lifecycle
---------------------------------------------------------------------------------

function RS:OnEnable()
    if not self.db.Enabled then return end
    self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnEnteringWorld")
    self:RegisterEvent("PLAYER_LOGOUT", "OnLogout")
    EventRegistry:RegisterCallback("SetItemRef", self.OnLinkClick, self)
    -- The frame exists with its switch on, so /kes edit can move it between runs.
    if self.db.TimerEnabled then self:BuildTimer() end
    local store = self:Store(true)
    -- At login the zone answer is not settled until PLAYER_ENTERING_WORLD, and
    -- a wrong "out" here would close a run that should resume. Turned on later, no
    -- such event follows, so a run still saved from an earlier session waits for the
    -- next zone change and closes there quietly.
    if store and store.open then
        self.staleRun = store.open.id
    elseif store then
        self:SyncZone("load")
    end
    if self.SyncShareEvents then self:SyncShareEvents() end
end

function RS:OnDisable()
    self:CloseRun(false)
    self:UnregisterAllEvents()
    EventRegistry:UnregisterCallback("SetItemRef", self)
    self.runEventsOn = false
    self.roster = nil
    if self.scanTimer then
        self.scanTimer:Cancel()
        self.scanTimer = nil
    end
    if self.StopShare then self:StopShare() end
    self:HidePreview()
    self:StopTicker()
    if self.timerFrame then self.timerFrame:Hide() end
    if self.window then self.window:Hide() end
end

function RS:OnEnteringWorld(_, isLogin, isReload)
    local how = isLogin and "login" or (isReload and "load" or "zone")
    self:SyncZone(how)
    if self.OnZoneSettled then self:OnZoneSettled(how) end
end

function RS:OnLogout()
    local open = self:OpenRun()
    if open then Rules.OpenGap(open, time(), false) end
end

function RS:OnAliveChanged()
    self:SyncZone("alive")
    -- Coming back to life outside closes the run, and its new best may be waiting to send.
    if self.BoardTry then self:BoardTry() end
end

function RS:OnCombatStarted()
    local open, store = self:OpenRun()
    if not open or open.clockAt or open.seen then return end
    self:TellHeldEntry(store, open)
    open.clockAt = time()
    self:SyncOptionalEvents()
    self:Changed("clock")
end

function RS:OnCombatEnded()
    self:ScanDeaths()
    if self.OnCombatEnd then self:OnCombatEnd() end
end

---------------------------------------------------------------------------------
-- Gains
---------------------------------------------------------------------------------

function RS:OnXPUpdate()
    local open = self:OpenRun()
    if not open then return end
    Rules.AddXP(open, Safe(UnitXP("player")), Safe(UnitXPMax("player")))
    self:Changed("foot")
end

function RS:OnLevelUp(_, level)
    local open = self:OpenRun()
    if open and type(Safe(level)) == "number" then open.levelEnd = level end
end

function RS:OnMoney(_, text)
    local open = self:OpenRun()
    if not open or KE:IsSecretValue(text) then return end
    local coins = Rules.ParseCoins(text, _G.GOLD_AMOUNT, _G.SILVER_AMOUNT, _G.COPPER_AMOUNT)
    if coins > 0 then
        open.coins = (open.coins or 0) + coins
        self:Changed("foot")
    end
end

function RS:OnFactionChange(_, text)
    local open = self:OpenRun()
    if not open or KE:IsSecretValue(text) then return end
    local faction, amount = Rules.ParseRep(text, _G.FACTION_STANDING_INCREASED)
    if faction then open.rep[faction] = (open.rep[faction] or 0) + amount end
end

local function ItemQuality(link)
    local quality = Rules.LinkQuality(link)
    if quality then return quality end
    local id = tonumber(link:match("|Hitem:(%d+)"))
    if id and C_Item and C_Item.GetItemQualityByID then return C_Item.GetItemQualityByID(id) end
    return nil
end

function RS:NoteItem(open, link, won)
    local quality = ItemQuality(link)
    if KE:IsSecretValue(quality) then return end
    if Rules.BetterItem(open.itemQuality, quality, won) then
        open.item, open.itemQuality = link, quality or 0
    end
end

function RS:OnLoot(_, text)
    local open = self:OpenRun()
    if not open or KE:IsSecretValue(text) then return end
    local link = Rules.OwnLootLink(text, _G.LOOT_ITEM_SELF)
    if link then self:NoteItem(open, link, false) end
end

---------------------------------------------------------------------------------
-- Team and deaths
---------------------------------------------------------------------------------

-- With surnames on, a character is "First Surname" and the second return is the
-- surname. A surname that reads secret counts as a secret name, so a post never
-- carries half a name.
function RS:FullName(unit)
    local name, second = UnitName(unit)
    if not KE:UsesSurnames() then return KE:JoinCharacterName(name, nil) end
    if KE:IsSecretValue(second) then return nil end
    return KE:JoinCharacterName(name, second)
end

-- Names are read here, out of the way of a fight, so a scan reads this cache and
-- not an identity-restricted call. false marks a member whose name read secret.
function RS:RefreshRoster(open)
    local roster = self.roster or {}
    self.roster = roster
    wipe(roster)
    local prefix, count
    if IsInRaid() then
        prefix, count = "raid", GetNumGroupMembers()
    elseif IsInGroup() then
        prefix, count = "party", GetNumGroupMembers() - 1
    else
        return
    end
    local own = self:FullName("player")
    for i = 1, count do
        local unit = prefix .. i
        if Safe(UnitExists(unit)) then
            local name = self:FullName(unit)
            if not name then
                roster[unit] = false
                if open then open.teamSecret = true end
            elseif name ~= own and name ~= _G.UNKNOWNOBJECT then
                roster[unit] = name
                if open then
                    local _, class = UnitClass(unit)
                    open.team[name] = Safe(class) or ""
                end
            end
        end
    end
end

function RS:ScanDeaths(seedOnly)
    local open = self:OpenRun()
    if not open or not self.roster then return end
    self.deathFlags = self.deathFlags or {}
    local samples = {}
    for unit, name in pairs(self.roster) do
        local dead, feign = UnitIsDead(unit), UnitIsFeignDeath(unit)
        if name == false or KE:IsSecretValue(dead) or KE:IsSecretValue(feign) then
            samples[#samples + 1] = { name = "", secret = true }
        else
            samples[#samples + 1] = { name = name, dead = dead, feign = feign }
        end
    end
    local newly, fallback = Rules.ApplyDeathScan(self.deathFlags, samples, seedOnly)
    local fellBack = fallback and not open.deathFallback
    if fallback then open.deathFallback = true end
    for _, name in ipairs(newly) do
        open.deaths[name] = (open.deaths[name] or 0) + 1
    end
    if #newly > 0 or fellBack then self:Changed("foot") end
end

function RS:OnPlayerDead()
    local open = self:OpenRun()
    if not open then return end
    open.deaths.you = (open.deaths.you or 0) + 1
    self:Changed("foot")
end

-- UNIT_DIED's GUID is restricted, so it is only a trigger for one scan a frame.
function RS:OnUnitDied()
    if self.scanTimer then return end
    self.scanTimer = C_Timer.NewTimer(0, function()
        self.scanTimer = nil
        self:ScanDeaths()
    end)
end

function RS:OnRosterChanged()
    local open = self:OpenRun()
    if not open then return end
    self:RefreshRoster(open)
    self:ScanDeaths(true)
    self:SyncOptionalEvents()
end

---------------------------------------------------------------------------------
-- Par and best
---------------------------------------------------------------------------------

RUN_EVENTS.ENCOUNTER_START = "OnEncounterStart"
RUN_EVENTS.ENCOUNTER_END = "OnEncounterEnd"
RUN_EVENTS.LOOT_HISTORY_UPDATE_DROP = "OnDropUpdate"

function RS:RunSplits(store, run)
    local account = self:Account()
    return Rules.NameSplits(Rules.DecodeSplits(run.splits), store.kills, account and account.names)
end

function RS:ParSplits(store, open)
    if not open.par then return nil end
    local account = self:Account()
    return Rules.NameSplits(Rules.DecodeSplits(open.par.splits), store.kills, account and account.names)
end

function RS:LastKnownBoss(store, open)
    local journal = self.JournalFor and self:JournalFor(store, open.map)
    return Rules.LastKnown(journal, self:ParSplits(store, open))
end

-- The par is copied onto the run, so a reload or a merged re-entry keeps it.
function RS:PickPar(store, open)
    local record = store.dungeons[Rules.PlaceIndex(open.map, open.name)]
    local best = record and record.best
    local own = best and { splits = best.splits, clear = best.clear, bosses = best.bosses, source = "best" }
    local race = self.RaceFor and self:RaceFor(store, open)
    local teammate = self.TeammateBest and self:TeammateBest(open)
    open.par = Rules.ChoosePar(race, own, teammate, open.bosses)
end

-- announce is false for a run closed by turning off or at login, which shares nothing.
function RS:SettleBest(store, open, record, announce)
    local best = record.best
    local cleared = Rules.IsCleared(self:LastKnownBoss(store, open), self:RunSplits(store, open))
    open.outcome = Rules.Outcome(open, best, cleared)
    if not Rules.IsBetter(open, best) then return end
    -- Kept so a merged re-entry can compare against the best before this run.
    open.priorBest, open.setBest = best, true
    record.best = {
        clear = open.clear,
        bosses = open.bosses,
        deaths = Rules.DeathTotal(open),
        level = open.levelEnd or open.level,
        class = open.class,
        splits = open.splits,
        at = open.left,
    }
    if announce and self.OnBestChanged then self:OnBestChanged(store, open) end
end

---------------------------------------------------------------------------------
-- Kills
---------------------------------------------------------------------------------

function RS:OnEncounterStart(_, encounterID)
    if KE:IsSecretValue(encounterID) then
        self.fight = nil
        return
    end
    self.fight = { enc = encounterID, at = GetTime() }
end

function RS:OnEncounterEnd(_, encounterID, encounterName, _, _, success)
    if KE:IsSecretValue(encounterID) or KE:IsSecretValue(encounterName) or KE:IsSecretValue(success) then
        self.fight = nil
        return
    end
    local open, store = self:OpenRun()
    if not open or open.seen or type(encounterID) ~= "number" or type(encounterName) ~= "string" then return end
    local fight = self.fight
    self.fight = nil
    if success ~= 1 then
        open.wipes = open.wipes + 1
        self:Changed("foot")
        return
    end
    local now = time()
    local took = fight and fight.enc == encounterID and math.floor(GetTime() - fight.at + 0.5) or nil
    -- A kill with no combat of your own before it starts the clock when the fight did,
    -- so its split is the fight's length and not 0:00.
    if not open.clockAt then
        open.clockAt = now - (took or 0)
        self:SyncOptionalEvents()
    end
    local elapsed = Rules.ClearTime(open, now)
    local count, oldBest = Rules.KillTotals(store.kills, open.map, encounterName)
    local result = Rules.KillResult(count, oldBest, took)
    local pace = Rules.PaceAt(self:ParSplits(store, open), encounterID, encounterName, elapsed)
    local record = store.kills[encounterID]
    if not record then
        record = { name = encounterName, map = open.map }
        store.kills[encounterID] = record
    end
    Rules.PushKill(record, now, took, open.id, Rules.MAX_KILLS)
    if took and (not record.best or took < record.best) then
        record.best, record.bestAt = took, now
    end
    -- Made here, not at save, so a first kill reads back during its own visit.
    self:Dungeon(store, open)
    open.bosses = open.bosses + 1
    open.clear = elapsed
    open.splits = Rules.AppendSplit(open.splits, encounterID, elapsed, pace, took)
    if pace then open.pace = pace end
    open.killTimes = open.killTimes or {}
    open.killTimes[encounterID] = now
    self:PrintKill(encounterName, took, elapsed, pace, result, oldBest, open.par)
    if self.OnKillShared then self:OnKillShared(store, open, encounterID, encounterName, elapsed) end
    self:Changed("kill")
end

---------------------------------------------------------------------------------
-- Drops
---------------------------------------------------------------------------------

-- A run's drops per boss are one string: link, tab, winner, newline.
function RS:DropList(text)
    local list = {}
    if type(text) ~= "string" then return list end
    for link, who in text:gmatch("([^\t\n]+)\t([^\n]+)") do
        list[#list + 1] = { link = link, who = who }
    end
    return list
end

function RS:OnDropUpdate(_, encounterID)
    if KE:IsSecretValue(encounterID) then return end
    local open = self:OpenRun()
    local killAt = open and open.killTimes and open.killTimes[encounterID]
    if not killAt or not C_LootHistory or not C_LootHistory.GetSortedDropsForEncounter then return end
    local drops = C_LootHistory.GetSortedDropsForEncounter(encounterID)
    if type(drops) ~= "table" then return end
    local offset = time() - GetTime()
    local parts = {}
    for _, drop in ipairs(drops) do
        local link, start = drop.itemHyperlink, drop.startTime
        if type(Safe(link)) == "string" and type(Safe(start)) == "number"
            and Rules.DropInWindow(start / 1000 + offset, killAt) then
            local winner = Safe(drop.winner)
            local name = winner and Safe(winner.playerName)
            local isSelf = winner and Safe(winner.isSelf) == true
            if Safe(drop.allPassed) == true then
                parts[#parts + 1] = link .. "\tall passed"
            elseif type(name) == "string" then
                parts[#parts + 1] = link .. "\t" .. (isSelf and "you" or name)
                if isSelf then self:NoteItem(open, link, true) end
            elseif winner then
                -- A winner whose name reads secret still shows the drop, marked unknown.
                parts[#parts + 1] = link .. "\tnot kept for this run"
            end
        end
    end
    open.drops[encounterID] = #parts > 0 and table.concat(parts, "\n") or nil
end

---------------------------------------------------------------------------------
-- Chat lines
---------------------------------------------------------------------------------

local LINK_PREFIX = "addon:KitnEssentials:runsummary:"
local GOLD_KINDS = { faster = true, more = true, first = true }

function RS:PrintEnter(store, open)
    if not self.db.EnterLine then return end
    local place = Rules.PlaceIndex(open.map, open.name)
    local record = store.dungeons[place]
    if not record or record.runs == 0 then
        KE:Print(open.name .. ", your first time here.")
        return
    end
    local parts = {}
    if record.best and record.best.clear then
        parts[#parts + 1] = "Best " .. Rules.FormatTime(record.best.clear)
    end
    for _, run in ipairs(store.runs) do
        if Rules.PlaceIndex(run.map, run.name) == place then
            local length = run.clear or run.inside
            if length then parts[#parts + 1] = "last run " .. Rules.FormatTime(length) end
            if (run.xp or 0) > 0 then parts[#parts + 1] = Rules.Commas(run.xp) .. " XP" end
            if (run.coins or 0) > 0 then parts[#parts + 1] = Rules.PlainCoins(run.coins) end
            break
        end
    end
    local text = open.name .. ", run " .. (record.runs + 1) .. "."
    if #parts > 0 then text = text .. " " .. table.concat(parts, ", ") .. "." end
    KE:Print(text)
end

local function PaceWords(pace)
    if pace < 0 then return Rules.FormatTime(-pace) .. " ahead of" end
    if pace > 0 then return Rules.FormatTime(pace) .. " behind" end
    return "level with"
end

local function ParName(par)
    if par and par.source ~= "best" and par.who then return par.who .. "'s best run" end
    return "your best run"
end

function RS:PrintKill(name, took, elapsed, pace, result, oldBest, par)
    local db = self.db
    local length = took and (Rules.FormatTime(took) .. ", ") or ""
    if result == "first" and db.FirstKillLine then
        KE:Print("First kill: " .. name .. ", " .. length .. "at " .. Rules.FormatTime(elapsed) .. ".")
    elseif result == "record" and db.RecordLine then
        local text = "New record on " .. name .. ": " .. Rules.FormatTime(took) .. ", was " .. Rules.FormatTime(oldBest) .. "."
        if pace then text = text .. " " .. PaceWords(pace) .. " " .. ParName(par) end
        KE:Print(text)
    elseif db.EveryKillLine then
        local text = name .. ", " .. length .. "at " .. Rules.FormatTime(elapsed)
        if pace then text = text .. ", " .. PaceWords(pace) .. " " .. ParName(par) end
        KE:Print(text .. ".")
    end
end

function RS:CoinText(copper)
    if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
        return C_CurrencyInfo.GetCoinTextureString(copper or 0)
    end
    return Rules.PlainCoins(copper)
end

function RS:RunFactsOpts(store, run, posted)
    local journal = self.JournalFor and self:JournalFor(store, run.map)
    return {
        posted = posted,
        ownName = self:FullName("player"),
        total = journal and #journal > 0 and #journal or nil,
        coinText = not posted and self:CoinText(run.coins) or nil,
    }
end

local function Link(action, id, label)
    return KE:ColorTextByTheme("|H" .. LINK_PREFIX .. action .. ":" .. id .. "|h[" .. label .. "]|h")
end

function RS:PrintLeave(store, run)
    local db = self.db
    if not db.LeaveLine or (run.kind == "raid" and not db.LeaveRaids) then return end
    local outcome = run.outcome or { kind = "left" }
    local headline = Rules.Headline(outcome, run.name, run, db, false)
    KE:Print(GOLD_KINDS[outcome.kind] and KE:Gold(headline) or headline)
    local facts = Rules.Facts(run, db, self:RunFactsOpts(store, run, false))
    local text = #facts > 0 and (table.concat(facts, ", ") .. ". ") or ""
    if IsInGroup() then text = text .. Link("party", run.id, "Party") .. " " end
    if IsInGuild() then text = text .. Link("guild", run.id, "Guild") .. " " end
    KE:Print(text .. Link("details", run.id, "Details"))
    if db.AutoPost then
        local channel = Rules.AutoPostChannel(run.kind, IsInRaid(), IsInGroup(LE_PARTY_CATEGORY_INSTANCE), IsInGroup())
        if channel then self:SendLines(self:PostLinesFor(store, run), channel) end
    end
end

---------------------------------------------------------------------------------
-- Posting
---------------------------------------------------------------------------------

function RS:PostLinesFor(store, run)
    local headline = Rules.Headline(run.outcome or { kind = "left" }, run.name, run, self.db, true)
    local facts = Rules.Facts(run, self.db, self:RunFactsOpts(store, run, true))
    return Rules.PostLines(headline, facts, Rules.CHAT_LIMIT)
end

-- The send returns nothing, so only a lock read first or a raised error can be seen.
function RS:SendLines(lines, channel)
    for _, line in ipairs(lines) do
        if KE:IsChatMessagingLocked() then
            KE:Print("Chat is locked right now, so the run was not posted.")
            return false
        end
        if not pcall(C_ChatInfo.SendChatMessage, line, channel) then
            KE:Print("The game refused the post, so the rest was not sent.")
            return false
        end
    end
    return true
end

-- Walking back into a copy reopens its earlier run, which leaves the list until it
-- closes again, so its links say so instead of calling it gone.
local REOPENED = "That run is open again, since you walked back into it. Post it after you leave."

local function IsReopened(store, runId)
    return store ~= nil and store.open ~= nil and store.open.id == runId
end

function RS:PostRun(runId, target)
    local store = self:Store()
    local run = store and Rules.FindRun(store.runs, runId)
    if not run then
        KE:Print(IsReopened(store, runId) and REOPENED or "That run is no longer kept.")
        return
    end
    local channel
    if target == "guild" then
        channel = IsInGuild() and "GUILD" or nil
        if not channel then
            KE:Print("You are not in a guild.")
            return
        end
    else
        channel = Rules.PostChannel(IsInRaid(), IsInGroup(LE_PARTY_CATEGORY_INSTANCE), IsInGroup())
        if not channel then
            KE:Print("You are not in a group.")
            return
        end
    end
    self:SendLines(self:PostLinesFor(store, run), channel)
end

function RS:OnLinkClick(link, _, button)
    if KE:IsSecretValue(link) or type(link) ~= "string" or button ~= "LeftButton" then return end
    if link:sub(1, #LINK_PREFIX) ~= LINK_PREFIX then return end
    local action, id = link:sub(#LINK_PREFIX + 1):match("^(%a+):(%d+)$")
    id = tonumber(id)
    if not id then return end
    if action == "party" or action == "guild" then
        self:PostRun(id, action)
    elseif action == "details" and self.OpenWindow then
        local store = self:Store()
        if IsReopened(store, id) then
            KE:Print(REOPENED)
            self:OpenWindow("Runs")
        elseif store and Rules.FindRun(store.runs, id) then
            self:OpenWindow("Runs", id)
        else
            KE:Print("That run is no longer kept.")
        end
    end
end

---------------------------------------------------------------------------------
-- Hour count and copy identity
---------------------------------------------------------------------------------

function RS:AddHourEntry(store, map, name, now)
    local account = self:Account(true)
    if not account then return end
    Rules.PruneHour(account.hour, now)
    account.hour[#account.hour + 1] = { at = now, map = map, name = name, who = self:FullName("player") }
    local count, frees = Rules.HourCount(account.hour, now)
    local warn, noted = Rules.HourWarning(count - 1, count, store.hourNoted)
    store.hourNoted = noted
    if warn and self.db.HourWarning then
        KE:Print(count .. " of " .. Rules.HOUR_CAP .. " new instances this hour. The next one frees in " .. Rules.FormatTime(frees) .. ".")
    end
end

-- The visit stays its own run, so its line still prints.
function RS:TellHeldEntry(store, open)
    local back = store.reentry
    if back and back.run and not back.told then
        back.told = true
        self:PrintEnter(store, open)
    end
end

function RS:RememberCopy(store, open)
    local now = time()
    for place, record in pairs(store.live) do
        if not Rules.CanResume(record.left, now, Rules.HOUR) then store.live[place] = nil end
    end
    local place = Rules.PlaceIndex(open.map, open.name)
    local live = store.live[place] or {}
    store.live[place] = live
    live.left = open.left
    live.copy = open.copy or live.copy
    live.run = Rules.IsWorthKeeping(open) and open.id or nil
    -- A visit whose copy never read stays counted as new.
    store.reentry = nil
end

-- Takes a saved run back out of the list and restores the best it may have set.
function RS:Unsave(store, run)
    for i, saved in ipairs(store.runs) do
        if saved == run then
            table.remove(store.runs, i)
            break
        end
    end
    local record = self:Dungeon(store, run)
    record.runs = math.max(0, record.runs - 1)
    if run.setBest then record.best = run.priorBest end
    run.setBest, run.priorBest, run.outcome = nil, nil, nil
end

-- The kills are already in store.kills, so they only change which run they point at.
function RS:MergeBack(store, open, runId)
    local run = runId and Rules.FindRun(store.runs, runId)
    if not run then return nil end
    self:Unsave(store, run)
    Rules.MergeRun(run, open, store.kills, self:ParSplits(store, run))
    Rules.RemapKillRuns(store.kills, open.id, run.id)
    if self.OnRunMerged then self:OnRunMerged(open.id, run.id) end
    store.open = run
    self:Changed("open")
    return run
end

function RS:ReadCopy(guid)
    local open, store = self:OpenRun()
    if not open or open.copy or open.seen or KE:IsSecretValue(guid) then return end
    local copy = Rules.CopyFromGUID(guid)
    if not copy then return end
    local place = Rules.PlaceIndex(open.map, open.name)
    local live = store.live[place]
    if not live then
        live = {}
        store.live[place] = live
    end
    live.copy = copy
    local back = store.reentry
    if back and back.place == place then
        if back.copy == copy then
            local account = self:Account()
            if account then Rules.TakeBackHour(account.hour, back.counted, open.map) end
            local merged = self:MergeBack(store, open, back.run)
            if merged then
                if self.db.EnterLine then KE:Print("Back in " .. merged.name .. ".") end
                open = merged
            else
                self:TellHeldEntry(store, open)
            end
        else
            -- It was reset, and the count stands.
            self:TellHeldEntry(store, open)
        end
    end
    store.reentry = nil
    open.copy = copy
    self:SyncOptionalEvents()
end

function RS:OnCopyTarget()
    self:ReadCopy(UnitGUID("target"))
end

function RS:OnCopyMouseover()
    self:ReadCopy(UnitGUID("mouseover"))
end

function RS:OnCopyUnit(_, unit)
    if type(Safe(unit)) == "string" then self:ReadCopy(UnitGUID(unit)) end
end

function RS:OnCopyCastSent(_, _, _, castGUID)
    self:ReadCopy(castGUID)
end

function RS:OnCopyCastStart(_, _, castGUID)
    self:ReadCopy(castGUID)
end
