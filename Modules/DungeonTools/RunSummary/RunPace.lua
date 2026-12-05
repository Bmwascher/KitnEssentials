-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/DungeonTools/RunSummary/RunPace.lua             ║
-- ║  Purpose: Live pace between KE teammates in a dungeon.   ║
-- ║           One best on entering and one line per kill,    ║
-- ║           sent out of combat. A refused send is dropped. ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@type RunSummary
local RS = KitnEssentials:GetModule("RunSummary")
local Rules = KE.RunRules

-- The party row's byte limit starts here and shrinks against its measured width. The
-- floor is a cut name, one pace and the count, which fits the row at font size 11.
local PARTY_ROW_START, PARTY_ROW_FLOOR = 48, 12
local MAX_HEARD = 40
-- Kept until a reload, so a best heard before you enter still counts. One best per
-- sender, its latest: a player reports one dungeon at a time.
local heardBests, heardPace = {}, {}

function RS:SetSharePace(enabled)
    self.db.SharePace = enabled
    self:SyncShareEvents()
    self:Changed("party")
end

-- The run may have ended or the switch gone off while a message waited out combat. A
-- merge ends a visit's run too, so its waiting text never goes out with a moved time.
local function Queue(self, entry)
    if not Rules.PaceAllowed(self.db.SharePace, (self:OpenRun()), entry.run) then return end
    local channel = Rules.PostChannel(false, IsInGroup(LE_PARTY_CATEGORY_INSTANCE), IsInGroup())
    if not channel then return end
    local decision = Rules.PaceSendDecision(KE:IsChatMessagingLocked(), InCombatLockdown())
    if decision == "send" then
        self:SendShare(entry.text, channel)
    elseif decision == "wait" then
        self.paceQueue = self.paceQueue or {}
        self.paceQueue[#self.paceQueue + 1] = entry
    end
end

function RS:PaceFlush()
    local queue = self.paceQueue
    self.paceQueue = nil
    for _, entry in ipairs(queue or {}) do Queue(self, entry) end
end

function RS:PaceEntered()
    local open, store = self:OpenRun()
    if not Rules.PaceAllowed(self.db.SharePace, open) then return end
    -- A corpse run keeps its run open outside, and leaving is not entering. A secret
    -- answer still sends, as it did.
    if self:CurrentInstance() == "out" then return end
    local record = store.dungeons[open.map]
    local account = self:Account(true)
    local message = record and account and Rules.EncodeBest(open.map, record.best, store.kills, account.names, Rules.CHAT_LIMIT)
    if message then Queue(self, { run = open.id, text = message }) end
end

-- A teammate's row reads against their own best, whatever this run is racing.
function RS:OnKillShared(store, open, encounterID, encounterName, elapsed)
    if not Rules.PaceAllowed(self.db.SharePace, open) then return end
    local record = store.dungeons[open.map]
    local best = record and record.best
    local account = self:Account()
    local ownSplits = best and Rules.NameSplits(Rules.DecodeSplits(best.splits), store.kills, account and account.names)
    local pace = Rules.PaceAt(ownSplits, encounterID, encounterName, elapsed)
    local text = "K1:" .. open.map .. ":" .. encounterID .. ":" .. elapsed .. ":" .. (pace or "")
    Queue(self, { run = open.id, text = text })
end

-- Nothing is resent or corrected: the paces stay as they were heard.
function RS:OnRunMerged(from, to)
    Rules.RemapHeardRuns(heardPace, from, to)
end

function RS:TeammateBest(open)
    if not self.db.SharePace then return nil end
    local top
    for _, heard in pairs(heardBests) do
        if heard.map == open.map and (not top or Rules.IsBetter(heard, top)) then top = heard end
    end
    if not top then return nil end
    return { splits = top.splits, clear = top.clear, bosses = top.bosses, source = "mate", who = top.who }
end

function RS:HearPace(message, sender)
    local open, store = self:OpenRun()
    local now = GetTime()
    if message.kind == "K1" then
        if not open or message.map ~= open.map then return end
        Rules.HeardAdd(heardPace, sender, { run = open.id, who = self:SenderName(sender), pace = message.pace }, now, MAX_HEARD)
        self:Changed("party")
        return
    end
    local account = self:Account(true)
    local splits = Rules.HeardSplits(message.splits, account and account.names)
    Rules.HeardAdd(heardBests, sender, {
        map = message.map,
        who = self:SenderName(sender),
        clear = message.clear,
        bosses = message.bosses,
        splits = splits,
    }, now, MAX_HEARD)
    if open and message.map == open.map and not open.par and open.bosses == 0 then
        self:PickPar(store, open)
        self:Changed("open")
    end
end

-- Runs per timer paint, on a change and never per tick, with at most ten measures.
function RS:PartyRowText(open, row, maxWidth)
    if not self.db.SharePace then return nil end
    -- Everyone who sent a pace this run. A sender's shape need not match a unit name,
    -- so this compares no names with the roster.
    local parts = {}
    for _, heard in pairs(heardPace) do
        if heard.run == open.id and heard.pace then
            local sign = heard.pace < 0 and "-" or "+"
            parts[#parts + 1] = { name = heard.who, tail = sign .. Rules.FormatTime(math.abs(heard.pace)) }
        end
    end
    if #parts == 0 then return nil end
    return Rules.FitRow(parts, PARTY_ROW_START, PARTY_ROW_FLOOR, maxWidth, function(text)
        local width = row:GetUnboundedStringWidthForText(text)
        return KE:IsSecretValue(width) and math.huge or width
    end)
end
