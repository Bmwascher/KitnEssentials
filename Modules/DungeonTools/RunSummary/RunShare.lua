-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/DungeonTools/RunSummary/RunShare.lua            ║
-- ║  Purpose: The prefix, listener and routing both sharing  ║
-- ║           switches use.                                  ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)
if not KitnEssentials then return end

---@type RunSummary
local RS = KitnEssentials:GetModule("RunSummary")
local Rules = KE.RunRules

local PREFIX = "KERun"

function RS:ShareActive()
    return (self.SetShareBoard and self.db.ShareBoard) or (self.SetSharePace and self.db.SharePace)
end

-- The prefix cannot be unregistered, so it stays until a reload. With the
-- listener gone it costs nothing. A refused prefix is tried again at the next sync.
-- A switch and a profile change both land here, so a switch that is off drops its
-- waiting work either way.
function RS:SyncShareEvents()
    if not self.db.ShareBoard then
        self:StopBoardWork()
        local store = self:Store()
        if store then store.pending = nil end
    end
    if not self.db.SharePace then self.paceQueue = nil end
    if self:ShareActive() then
        if not self.prefixHeld then
            local ok, result = pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
            local versionCheck = KitnEssentials:GetModule("VersionCheck", true)
            self.prefixHeld = versionCheck and versionCheck.PrefixHeld(ok, result) or false
        end
    end
    if self:ShareActive() and self.prefixHeld then
        self:RegisterEvent("CHAT_MSG_ADDON", "OnAddonMessage")
    else
        self:UnregisterEvent("CHAT_MSG_ADDON")
    end
    self:SyncOptionalEvents()
end

function RS:StopBoardWork()
    if self.replyTimer then
        self.replyTimer:Cancel()
        self.replyTimer = nil
    end
end

function RS:StopShare()
    self:StopBoardWork()
    self.paceQueue = nil
end

-- With no prefix nobody can answer, so nothing is sent.
function RS:SendShare(text, channel)
    if not self.prefixHeld then return false end
    return pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, channel)
end

function RS:SenderName(sender)
    return Rules.SenderName(sender, KE:UsesSurnames(), KE:GetSurnameSeparator())
end

local function AddRealm(realms, value)
    if not KE:IsSecretValue(value) and type(value) == "string" and value ~= "" then
        realms[#realms + 1] = value
    end
end

-- The set of strings your own sender can be, or nil while your name cannot be read.
-- Nil is not cached, so a later plain read settles it. With surnames on, the second
-- return is the surname, and either unit API can be the one that carries it.
local function OwnIdentity(self)
    if self.ownSenders then return self.ownSenders end
    local first, surname = UnitName("player")
    local full, second = UnitFullName("player")
    if KE:IsSecretValue(first) or KE:IsSecretValue(surname) or KE:IsSecretValue(full) or KE:IsSecretValue(second) then
        return nil
    end
    local surnames = KE:UsesSurnames()
    local name = KE:JoinCharacterName(first, surnames and surname or nil)
    local fromFull = KE:JoinCharacterName(full, surnames and second or nil)
    if fromFull and (not name or #fromFull > #name) then name = fromFull end
    if not name then return nil end
    local realms = {}
    if not surnames then AddRealm(realms, second) end
    AddRealm(realms, GetRealmName())
    AddRealm(realms, GetNormalizedRealmName())
    self.ownSenders = Rules.OwnSenders(name, surnames, KE:GetSurnameSeparator(), realms)
    return self.ownSenders
end

function RS:OnAddonMessage(_, prefix, text, channel, sender)
    if KE:IsSecretValue(prefix) or KE:IsSecretValue(text) or KE:IsSecretValue(channel) or KE:IsSecretValue(sender) then
        return
    end
    if prefix ~= PREFIX then return end
    if Rules.IsOwnSender(sender, OwnIdentity(self)) then return end
    local message = Rules.ParseMessage(text)
    if not message then return end
    local route = Rules.RouteMessage(message.kind, channel)
    if route == "board" and self.HearBoard and self.db.ShareBoard then
        self:HearBoard(message, sender)
    elseif route == "live" and self.HearPace and self.db.SharePace then
        self:HearPace(message, sender)
    end
end

function RS:OnZoneSettled(how)
    -- Read now, so a message heard later in a restricted moment still has it.
    OwnIdentity(self)
    -- Nothing sends at login or on a reload.
    if how ~= "zone" then return end
    if self.BoardTry then self:BoardTry() end
    if self.PaceEntered then self:PaceEntered() end
end

function RS:OnCombatEnd()
    if self.BoardTry then self:BoardTry() end
    if self.PaceFlush then self:PaceFlush() end
end
