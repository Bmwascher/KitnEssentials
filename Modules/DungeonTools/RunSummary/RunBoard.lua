-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/DungeonTools/RunSummary/RunBoard.lua            ║
-- ║  Purpose: The guild board: each player's best as they    ║
-- ║           reported it, and racing a guildmate's splits.  ║
-- ║           It sends nothing from inside an instance.      ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@type RunSummary
local RS = KitnEssentials:GetModule("RunSummary")
local Rules = KE.RunRules

local REPLY_MIN, REPLY_SPREAD = 2, 6
local Muted = RS.MutedText
local lastReply, asks = nil, {}
-- Your own row's key. An empty sender is refused as your own, so no heard row has it.
local MINE = ""

function RS:SetShareBoard(enabled)
    self.db.ShareBoard = enabled
    self:SyncShareEvents()
    self:DrawWindowTab()
end

function RS:OnBestChanged(store, open)
    if not self.db.ShareBoard or type(open.map) ~= "number" or open.map == 0 then return end
    store.pending = Rules.PendingAdd(store.pending, open.map)
end

-- Any instance counts, a battleground or arena included, and so does a secret answer.
local function Inside()
    local inside = IsInInstance()
    return KE:IsSecretValue(inside) or inside == true
end

local function SendAllowed()
    return Rules.BoardSendDecision(KE:IsChatMessagingLocked(), InCombatLockdown(), Inside(), IsInGuild())
end

-- Each dungeon's best sends once. A hold keeps it and every later one for the next chance.
function RS:BoardTry()
    local store = self:Store()
    local maps = store and Rules.PendingMaps(store.pending)
    if not maps or #maps == 0 or not self.db.ShareBoard then return end
    local decision = SendAllowed()
    if decision == "hold" then return end
    if decision == "drop" then
        store.pending = nil
        return
    end
    local account = self:Account(true)
    local left = {}
    for i, map in ipairs(maps) do
        local record = store.dungeons[map]
        local message = record and account and Rules.EncodeBest(map, record.best, store.kills, account.names, Rules.CHAT_LIMIT)
        if message then
            local ok, result = self:SendShare(message, "GUILD")
            local outcome = Rules.BoardResultDecision(ok, result)
            if outcome == "hold" then
                for j = i, #maps do left[maps[j]] = true end
                break
            elseif outcome == "drop" then
                store.pending = nil
                return
            end
        end
    end
    store.pending = next(left) and left or nil
end

local function Reply(self, map)
    if not self.db.ShareBoard then return end
    local store = self:Store()
    local record = store and store.dungeons[map]
    local account = self:Account(true)
    if not record or not account or SendAllowed() ~= "send" then return end
    local message = Rules.EncodeBest(map, record.best, store.kills, account.names, Rules.CHAT_LIMIT)
    if message then
        -- The gap counts from a reply sent, so the random delay cannot shorten it.
        lastReply = GetTime()
        self:SendShare(message, "GUILD")
    end
end

function RS:HearBoard(message, sender)
    local store = self:Store()
    if not store then return end
    if message.kind == "Q1" then
        local record = store.dungeons[message.map]
        local now = GetTime()
        if self.replyTimer or not Rules.ReplyDecision(record and record.best ~= nil, Inside(), now, lastReply) then return end
        -- Every online player hears one ask, so the replies spread out.
        self.replyTimer = C_Timer.NewTimer(REPLY_MIN + math.random() * REPLY_SPREAD, function()
            self.replyTimer = nil
            if self:IsEnabled() then Reply(self, message.map) end
        end)
        return
    end
    local account = self:Account(true)
    if not account then return end
    local splits = Rules.HeardSplits(message.splits, account.names)
    local row = {
        clear = message.clear,
        bosses = message.bosses,
        deaths = message.deaths,
        level = message.level,
        class = message.class,
        splits = splits,
        at = time(),
    }
    local prior = Rules.BoardPrior(account.board[message.map], sender)
    local record = store.dungeons[message.map]
    local takes = Rules.TakesRecord(row, prior, record and record.best)
    if takes then
        KE:Print(self:SenderName(sender) .. " took your " .. (record.name or "") .. " record: " .. Rules.FormatTime(row.clear))
    end
    Rules.BoardAdd(account.board, message.map, sender, row, row.at)
    if takes then Rules.BoardTold(account.board[message.map], sender, row, row.at) end
    if self.winTab == "Guild" then self:DrawWindowTab() end
end

function RS:RaceFor(store, open)
    if not self.db.ShareBoard then return nil end
    local race = store.race and store.race[open.map]
    if not race then return nil end
    return { splits = race.splits, clear = race.clear, bosses = race.bosses, source = "race", who = race.who }
end

function RS:SetRace(store, map, row, who)
    store.race = store.race or {}
    if row then
        store.race[map] = { sender = row.sender, splits = row.splits, clear = row.clear, bosses = row.bosses, who = who }
    else
        store.race[map] = nil
    end
    self:DrawWindowTab()
end

local function Ask(self, map)
    local now = GetTime()
    if not Rules.AskDecision(Inside(), now, asks[map]) or SendAllowed() ~= "send" then return end
    asks[map] = now
    self:SendShare("Q1:" .. map, "GUILD")
end

local function ClearRaceRow(self, store, right, map, racing)
    right:Add({ { text = Muted("Racing " .. (racing.who or "a guildmate") .. ", who is not listed here."), width = 240 } }, {
        pills = { { text = "Clear Race", fn = function() self:SetRace(store, map, nil, nil) end } },
    })
end

local function DrawBoardRows(self, store, right, map, record)
    local account = self:Account()
    local merged = { rows = {} }
    local entry = account and account.board[map]
    for sender, row in pairs(entry and entry.rows or {}) do merged.rows[sender] = row end
    local best = record and record.best
    if best then merged.rows[MINE] = best end
    local rows = Rules.BoardRows(merged)
    local mine = UnitLevel("player")
    if KE:IsSecretValue(mine) then mine = nil end
    local shown = {}
    local racing = store.race and store.race[map]
    local raceShown = false
    for _, row in ipairs(rows) do
        if not self.db.BoardNearLevel or Rules.NearLevel(row.level, mine) then
            shown[#shown + 1] = row
            if racing and racing.sender == row.sender then raceShown = true end
        end
    end
    -- The race outlives its row, which the top 5 or the level filter can hide.
    if racing and not raceShown then ClearRaceRow(self, store, right, map, racing) end
    if #shown == 0 then
        local empty = #rows > 0 and "Nobody near your level has shared this one yet. Show All lists everyone."
            or "Nobody in your guild has shared this one yet."
        right:Add({ { text = Muted(empty), wrap = true } })
        return
    end
    right:Add({
        { text = Muted("#"), x = 4, width = 16, size = 11 },
        { text = Muted("Player"), x = 22, width = 110, size = 11 },
        { text = Muted("Level"), x = 134, width = 36, size = 11 },
        { text = Muted("Clear"), x = 172, width = 50, size = 11 },
        { text = Muted("Bosses"), x = 224, width = 42, size = 11 },
        { text = Muted("Deaths"), x = 268, width = 42, size = 11 },
        { text = Muted("Date"), x = 312, width = 40, size = 11 },
    })
    for i, row in ipairs(shown) do
        local isMine = row.sender == MINE
        local who = isMine and "You" or self:SenderName(row.sender)
        local pills
        if not isMine then
            local active = racing and racing.sender == row.sender
            pills = { {
                text = active and "Clear Race" or "Race",
                fn = function() self:SetRace(store, map, not active and row or nil, who) end,
            } }
        end
        local clear = Rules.FormatTime(row.clear)
        right:Add({
            { text = Muted(tostring(i)), x = 4, width = 16 },
            { text = self:ClassColored(who, row.class), x = 22, width = 110 },
            { text = tostring(row.level or ""), x = 134, width = 36 },
            { text = i == 1 and KE:Gold(clear) or clear, x = 172, width = 50 },
            { text = tostring(row.bosses or ""), x = 224, width = 42 },
            { text = tostring(row.deaths or 0), x = 268, width = 42 },
            { text = Muted(row.at and date("%m/%d", row.at) or ""), x = 312, width = 40 },
        }, { selected = isMine, pills = pills })
    end
end

function RS:BuildGuildTab(store, left, right)
    local account = self:Account()
    local places = self:SortedPlaces(store)
    if #places == 0 then
        left:Add({ { text = Muted("No runs yet.") } })
        return
    end
    local selected = places[1]
    for _, entry in ipairs(places) do
        if entry.place == self.winPlace then selected = entry end
    end
    self.winPlace = selected.place
    for _, entry in ipairs(places) do
        local shared = 0
        local board = account and account.board[entry.place]
        for _ in pairs(board and board.rows or {}) do shared = shared + 1 end
        left:Add({
            { text = entry.record.name or "", size = 13 },
            { text = Muted(shared .. " guildmates shared"), y = 18, size = 11 },
        }, {
            height = 36,
            selected = entry == selected,
            onClick = function()
                self.winPlace = entry.place
                if type(entry.place) == "number" then Ask(self, entry.place) end
                self:DrawWindowTab()
            end,
        })
    end
    right:Add({ { text = selected.record.name or "", size = 17, width = 240 } }, {
        height = 24,
        pills = {
            {
                text = self.db.BoardNearLevel and "Show All" or "Near My Level",
                fn = function()
                    self.db.BoardNearLevel = not self.db.BoardNearLevel
                    self:DrawWindowTab()
                end,
            },
        },
    })
    right:Add({ { text = Muted("Each player's best, as they reported it. More bosses rank first, then the faster clear."), size = 11, wrap = true } })
    right:Gap(6)
    DrawBoardRows(self, store, right, selected.place, selected.record)
    right:Gap(8)
    right:Add({ { text = Muted("Selecting a dungeon asks online guildmates for their best here, once. Race makes the timer use that player's splits."), size = 11, wrap = true } })
end
