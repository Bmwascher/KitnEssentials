-- ╔══════════════════════════════════════════════════════════╗
-- ║  RecipeRules.lua                                         ║
-- ║  Purpose: The Recipes tab's pure rules: the data check,  ║
-- ║           bands, filters, the words on a row and the     ║
-- ║           trainer read. No WoW API.                      ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local Rules = {}
KE.RecipeRules = Rules

local Shape = KE.TrainingRules

local ipairs, pairs, type = ipairs, pairs, type
local concat, sort = table.concat, table.sort
local huge = math.huge

local SOON = 10
local NONE = {}
local TEXT_UNKNOWN_SKILL = "Skill requirement unknown"

local TIERS = {
    duplicate = true, seasonal = true, conflict = true, agree = true, oneB = true, oneA = true,
    onlyA = true, auto = true, item = true, absent = true, none = true,
}
local TIER_WORDS = {
    duplicate = "May be a duplicate entry",
    seasonal = "May not be available",
    conflict = "Sources disagree",
    auto = "Probably learned automatically",
    absent = "May not be in the game",
    none = "Source unknown",
}
local ONE_SOURCE = { oneB = true, oneA = true, onlyA = true }
Rules.ONE_SOURCE_TAG = ", one source"
local HIDDEN = { duplicate = true, seasonal = true, absent = true }

local KIND_WORDS = {
    trainer = "Trainer", vendor = "Vendor", drop = "Drop", quest = "Quest", crafted = "Crafted",
    world_object = "World object", discovery = "Discovery", auto = "Learned automatically",
}

local BAND_ORDER = { "now", "missing", "soon", "later", "ignored" }
local BAND_TITLE = {
    now = "Available now", missing = "Missing requirements", soon = "Coming soon",
    later = "Not yet available", ignored = "Ignored",
}
local BAND_NOTE = { now = "Skill met", soon = "Within 10 skill", later = "More skill first" }
local NOT_LEARNED = ", not learned"

local NUMBER_FIELDS = { "skill", "creates", "item", "cost", "favor", "listPrice", "level" }
local POSITIVE_FIELDS = { "favor", "listPrice" }
local ONE_SIDE = { A = true, H = true }
local FLAG_FIELDS = { "exact", "several", "oneSkill", "abilityMarked" }

---------------------------------------------------------------------------------
-- Data check
---------------------------------------------------------------------------------
local function QuestValid(quest)
    return type(quest) == "table" and type(quest[1]) == "number" and type(quest[2]) == "string"
end

local function OptionalList(value, kind)
    return value == nil or Shape.ListOf(value, kind)
end

local function OptionalRows(value, isValid)
    return value == nil or Shape.AllRows(value, isValid)
end

-- Whole pairs of faction and standing, because every reader takes them in twos.
local function RepValid(row)
    local rep = row.rep
    if rep == nil then return row.repMarked == nil end
    if not Shape.ListOf(rep, "number") or #rep == 0 or #rep % 2 ~= 0 then return false end
    return OptionalList(row.repMarked, "number")
end

local function AbilityValid(row)
    local ability = row.ability
    if ability == nil then return row.abilityMarked == nil end
    return Shape.ListOf(ability, "number") and #ability > 0
end

-- The generator may write a listed price last on any stop: a vendor's, a teacher's
-- or a trainer's.
local function StopValid(stop)
    if not Shape.NpcValid(stop) then return false end
    return stop[8] == nil or (type(stop[8]) == "number" and stop[8] > 0)
end

local function RowValid(row)
    if type(row) ~= "table" or type(row.spell) ~= "number" or not TIERS[row.tier] then return false end
    for _, key in ipairs(NUMBER_FIELDS) do
        if row[key] ~= nil and type(row[key]) ~= "number" then return false end
    end
    for _, key in ipairs(FLAG_FIELDS) do
        if row[key] ~= nil and row[key] ~= true then return false end
    end
    for _, key in ipairs(POSITIVE_FIELDS) do
        if row[key] and row[key] <= 0 then return false end
    end
    if row.vendorSide ~= nil and not ONE_SIDE[row.vendorSide] then return false end
    return OptionalList(row.kinds, "string") and OptionalList(row.also, "string") and RepValid(row)
        and AbilityValid(row) and OptionalList(row.trainers, "number") and OptionalRows(row.teachers, StopValid)
        and OptionalRows(row.vendors, StopValid) and OptionalRows(row.quests, QuestValid)
end

local function PlacesInRange(rows, count)
    for _, row in ipairs(rows) do
        for _, place in ipairs(row.trainers or NONE) do
            if place < 1 or place > count or place % 1 ~= 0 then return false end
        end
    end
    return true
end

-- A source that builds can still hold a field no later rule can read, an optional
-- one included, so this accepts exactly what the generator writes.
function Rules.DataValid(data)
    return type(data) == "table" and Shape.AllRows(data.rows, RowValid) and Shape.AllRows(data.trainers, StopValid)
        and PlacesInRange(data.rows, #data.trainers)
end

---------------------------------------------------------------------------------
-- A row's values
---------------------------------------------------------------------------------
local STOP_SIDE, QUEST_SIDE = 7, 2

-- Whether a list names entries and none is for the player's side; sideAt is the index
-- of an entry's side. No side known never reads as the other faction.
local function NoneForSide(list, sideAt, side)
    if not side or not list or #list == 0 then return false end
    for _, entry in ipairs(list) do
        if entry[sideAt]:find(side, 1, true) then return false end
    end
    return true
end

-- The lowest copper listed by a vendor the player's faction can use. A vendor with
-- no listed price is not free, so it does not count.
function Rules.VendorCost(vendors, side)
    local lowest
    for _, stop in ipairs(vendors or NONE) do
        local price = stop[8]
        if price and Shape.ForFaction(stop, side) and (not lowest or price < lowest) then lowest = price end
    end
    return lowest
end

-- Whether every vendor the row names is the other faction's. Placed stops decide; a
-- row with none has only the one side its other list may give.
local function OtherFactionOnly(row, side)
    local vendors = row.vendors
    if vendors and #vendors > 0 then return NoneForSide(vendors, STOP_SIDE, side) end
    return side ~= nil and row.vendorSide ~= nil and row.vendorSide ~= side
end
Rules.OtherFactionOnly = OtherFactionOnly

function Rules.VendorFavor(row, side)
    if not row.favor or OtherFactionOnly(row, side) then return nil end
    return row.favor
end

-- The client's list price, shown only when nothing better prices the row, and never
-- where the player's faction cannot buy it.
function Rules.ListPrice(row, cost, favor, side)
    if cost or favor or not row.listPrice or OtherFactionOnly(row, side) then return nil end
    return row.listPrice
end

-- Skill, whether it carries a mark, cost, whether it carries a mark. A cost is one
-- copper value: a read, then a trainer's table price, then the lowest vendor price.
function Rules.Effective(row, read, side)
    local skill, skillMarked = row.skill, row.exact ~= true
    local cost = row.cost or Rules.VendorCost(row.vendors, side)
    local costMarked = cost ~= nil
    if read and read.rank then skill, skillMarked = read.rank, false end
    if read and read.cost then cost, costMarked = read.cost, false end
    return skill, skillMarked, cost, costMarked
end

function Rules.RepMet(rep, reactionOf)
    for i = 1, #rep, 2 do
        local reaction = reactionOf(rep[i])
        if reaction and reaction >= rep[i + 1] then return true end
    end
    return false
end

-- marked lists the factions whose standing the client does not state.
function Rules.RepText(rep, marked, factionName, standingWord)
    local isMarked = {}
    for _, faction in ipairs(marked or NONE) do isMarked[faction] = true end
    local parts = {}
    for i = 1, #rep, 2 do
        parts[#parts + 1] = (factionName(rep[i]) or ("Faction " .. rep[i])) .. " - "
            .. (isMarked[rep[i]] and "~" or "") .. standingWord(rep[i + 1])
    end
    return "Requires " .. concat(parts, " or ")
end

-- ability lists the spells the client requires on the row's items; any one will do.
function Rules.AbilityMet(ability, isKnown)
    for _, id in ipairs(ability) do
        if isKnown(id) then return true end
    end
    return false
end

-- marked means only the first source states the requirement.
function Rules.AbilityText(ability, nameOf, marked)
    local parts = {}
    for index, id in ipairs(ability) do parts[index] = (marked and "~" or "") .. (nameOf(id) or ("Spell " .. id)) end
    return "Requires " .. concat(parts, " or ")
end

function Rules.Band(row, skill, context)
    if context.ignored[row.spell] then return "ignored" end
    if not skill then return "missing", TEXT_UNKNOWN_SKILL end
    if skill <= context.rank then
        if row.level and context.level < row.level then
            return "missing", "Requires level " .. row.level
        end
        if row.ability and not Rules.AbilityMet(row.ability, context.isKnown) then
            return "missing", Rules.AbilityText(row.ability, context.nameOf, row.abilityMarked) .. NOT_LEARNED
        end
        if row.rep and not context.repMet(row.rep) then return "missing", context.repText(row.rep, row.repMarked) end
        return "now"
    end
    if skill <= context.rank + SOON and skill <= context.maxRank then return "soon" end
    return "later"
end

---------------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------------
function Rules.HasKind(row, kind)
    for _, value in ipairs(row.kinds or NONE) do
        if value == kind then return true end
    end
    for _, value in ipairs(row.also or NONE) do
        if value == kind then return true end
    end
    return false
end

function Rules.Matches(row, name, query, source)
    if query and query ~= "" and not (name and name:lower():find(query:lower(), 1, true)) then return false end
    return not source or Rules.HasKind(row, source)
end

local function ItemLess(a, b)
    local aSkill, bSkill = a.skill or huge, b.skill or huge
    if aSkill ~= bSkill then return aSkill < bSkill end
    if a.name ~= b.name then return a.name < b.name end
    return a.row.spell < b.row.spell
end

-- The rows to draw, as band and row items in order, and the count the unconfirmed
-- filter holds back. The count ignores search and source, so typing does not move it.
function Rules.List(rows, context)
    local bands, hidden = {}, 0
    for _, key in ipairs(BAND_ORDER) do bands[key] = {} end
    for _, row in ipairs(rows) do
        if not context.isKnown(row.spell) then
            if HIDDEN[row.tier] and not context.showUnconfirmed then
                hidden = hidden + 1
            else
                local name = context.nameOf(row.spell)
                if Rules.Matches(row, name, context.query, context.source) then
                    local skill, skillMarked, cost, costMarked = Rules.Effective(row, context.reads[row.spell], context.side)
                    local band, reason = Rules.Band(row, skill, context)
                    local favor = Rules.VendorFavor(row, context.side)
                    local list = bands[band]
                    list[#list + 1] = {
                        kind = "row", row = row, name = name or "", skill = skill, skillMarked = skillMarked,
                        cost = cost, costMarked = costMarked, favor = favor,
                        listPrice = Rules.ListPrice(row, cost, favor, context.side), reason = reason,
                    }
                end
            end
        end
    end
    local items = {}
    for _, key in ipairs(BAND_ORDER) do
        local list = bands[key]
        if #list > 0 then
            sort(list, ItemLess)
            items[#items + 1] = { kind = "band", title = BAND_TITLE[key], note = BAND_NOTE[key], count = #list }
            for _, item in ipairs(list) do items[#items + 1] = item end
        end
    end
    return { items = items, hidden = hidden }
end

---------------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------------
function Rules.KindWord(kind)
    return KIND_WORDS[kind] or kind
end

function Rules.KindsIn(rows)
    local seen, kinds = {}, {}
    for _, row in ipairs(rows) do
        for _, list in ipairs({ row.kinds or NONE, row.also or NONE }) do
            for _, kind in ipairs(list) do seen[kind] = true end
        end
    end
    for kind in pairs(seen) do kinds[#kinds + 1] = kind end
    sort(kinds)
    return kinds
end

-- Every listed source for the tooltip, each with the words a lone source carries.
function Rules.KindLines(row)
    local lone = ONE_SOURCE[row.tier] or row.tier == "conflict"
    local lines = {}
    for _, kind in ipairs(row.kinds or NONE) do
        lines[#lines + 1] = Rules.KindWord(kind) .. (lone and Rules.ONE_SOURCE_TAG or "")
    end
    for _, kind in ipairs(row.also or NONE) do
        lines[#lines + 1] = Rules.KindWord(kind) .. Rules.ONE_SOURCE_TAG
    end
    return lines
end

function Rules.TrainerNote(row)
    if not Rules.HasKind(row, "trainer") then return nil end
    local listed = row.teachers or row.trainers
    if not listed then return "No source names its trainer" end
    local count = #listed
    if count == 0 then return "Its listed trainers have no position" end
    return "Listed at " .. count .. (count == 1 and " trainer" or " trainers") .. Rules.ONE_SOURCE_TAG
end

local function KindsText(row, side)
    local parts = {}
    for _, kind in ipairs(row.kinds or NONE) do
        local word = Rules.KindWord(kind)
        if (kind == "vendor" and OtherFactionOnly(row, side))
            or (kind == "quest" and NoneForSide(row.quests, QUEST_SIDE, side)) then
            word = word .. " (other faction)"
        end
        parts[#parts + 1] = word
    end
    if ONE_SOURCE[row.tier] then parts[#parts + 1] = "one source" end
    return concat(parts, ", ")
end

function Rules.SourceText(row, side, itemName)
    local text
    if row.tier == "item" then
        text = "Learned from " .. (itemName or "an item") .. ", where to find it is unknown"
    else
        text = TIER_WORDS[row.tier] or KindsText(row, side)
    end
    if row.oneSkill then text = text .. ", skill from one source" end
    if row.several then text = text .. ", lowest of several items" end
    return text
end

function Rules.SkillText(skill, marked, rank, paint)
    if not skill then return "Skill unknown" end
    local text = "Skill " .. (marked and "~" or "") .. skill
    if skill > rank then text = text .. " " .. paint("amber", "(+" .. (skill - rank) .. ")") end
    return text
end

-- Copper and Merchant's Favor are different currencies, so they stand side by side
-- and nothing adds them. A list price shows alone, under its label.
function Rules.CostText(cost, marked, coins, favor, listPrice)
    local copper = cost and ((marked and "~" or "") .. coins(cost)) or ""
    if favor then
        local text = "~" .. favor .. " Merchant's Favor"
        return copper == "" and text or (copper .. ", " .. text)
    end
    if copper == "" and listPrice then return "List ~" .. coins(listPrice) end
    return copper
end

function Rules.ListLine(listPrice, coins)
    return "List ~" .. coins(listPrice)
        .. ", the client's price for this item. The vendor may charge differently or want another currency."
end

function Rules.VendorLine(stop, coins, place)
    local where = place and (", " .. place) or ""
    local price = stop[8] and (", ~" .. coins(stop[8])) or ""
    return stop[4] .. where .. " (" .. stop[7] .. ")" .. price .. Rules.ONE_SOURCE_TAG
end

function Rules.FavorLine(favor)
    return "~" .. favor .. " Merchant's Favor" .. Rules.ONE_SOURCE_TAG
end

---------------------------------------------------------------------------------
-- The tab's gates
---------------------------------------------------------------------------------
Rules.SOURCE = "RecipesProf"

function Rules.TabOn(active, setting, gamepad)
    return active == true and setting == true and not gamepad
end

-- A recipe table that waited on combat is refused if the tab went off meanwhile.
-- Tables the tab does not own build either way.
function Rules.BuildAllowed(name, tabOn)
    return name:find(Rules.SOURCE, 1, true) ~= 1 or tabOn
end

---------------------------------------------------------------------------------
-- The trainer read
---------------------------------------------------------------------------------
-- reqs holds one entry per service, in the services' order, each with the skill
-- name and rank the trainer requires. Any service naming a known profession decides.
function Rules.TrainerSkill(reqs, skillByName)
    for _, req in ipairs(reqs) do
        local skill = req.skill and skillByName[req.skill]
        if skill then return skill end
    end
    return nil
end

local function Positive(value)
    return type(value) == "number" and value > 0 and value or nil
end

-- A service marked used shows no money, and a 0 or missing value is no read, so
-- neither writes, and either leaves what an earlier read saved.
function Rules.ApplyReads(services, reqs, rows, nameOf, reads)
    local byName = {}
    for _, row in ipairs(rows) do
        local name = nameOf(row.spell)
        if name then
            local list = byName[name] or {}
            byName[name] = list
            list[#list + 1] = row
        end
    end
    local changed = false
    for index, service in ipairs(services) do
        local targets = service.kind ~= "used" and service.kind ~= "header" and byName[service.name]
        if targets then
            local req = reqs[index] or NONE
            local rank, cost = Positive(req.rank), Positive(service.cost)
            if rank or cost then
                for _, row in ipairs(targets) do
                    local old = reads[row.spell] or NONE
                    local newRank, newCost = rank or old.rank, cost or old.cost
                    if newRank ~= old.rank or newCost ~= old.cost then
                        reads[row.spell] = { rank = newRank, cost = newCost }
                        changed = true
                    end
                end
            end
        end
    end
    return changed
end
