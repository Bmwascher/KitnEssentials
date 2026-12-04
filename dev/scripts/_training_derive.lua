-- _training_derive.lua: the rules of derive-training-data.lua, apart from file
-- reading, so dev/spec/training_derive_spec.lua can run them on rows it builds.
--
--   Client(tables, num)    the client tables as lookups
--   ClassRows(id, inputs, client, lists)    one class's merged rows, sorted, the
--       count of level rows left out, and the sorted untrainable ids removed
--   Races(client, spellId, classId)    race ids from the client's masks, or nil
--   Weapons(id, inputs, client, lists)    one class's weapon rows, and the ids removed
--   Replaced(id, rows, client)    each row or outside needs rank with the spells the
--       client says replace it
--   ReplacedCheck(spellsA, rows, replaced)    lines where spellsA's
--       replacedBy and the client disagree
--   ClassSource, RouteSource    the source lines for a stored table
--   Check(files, read, matches)    the paths whose text is not their lines
--   RecipeClient(tables, num)    the client tables a recipe row needs, as lookups
--   RecipeRow(skill, spell, a, b, client, held, npcs)    one merged recipe row;
--       npcs holds the profession's trainer places and rank teachers
--   RecipeRows(skill, tableA, rowsB, client, holds)    one profession's rows, sorted,
--       and a report of tier counts, held ids no input holds and ids with no skill line
--   RecipeTrainers(tableA)    a profession's trainers as stops, and each input index's place
--   RecipeSource(trainers, rows, build)    the source lines for a profession's table
--
-- inputs holds spellsA[class] rows { level, id, cost, needs, quest, talent }, and
-- replacedBy, read only by ReplacedCheck,
-- levelsB[class] rows by level { id, cost, requiredIds, requiredTalentId },
-- questB[class] by spell id, and weaponsA[class] rows { level, id, cost, masters }.
-- lists holds untrainable. A refusal raises error(msg, 0).

local M = {}

local floor = math.floor
local concat, sort = table.concat, table.sort

local TWO_32 = 4294967296
local WEAPON_MASTER = "Weapon Master"
local PLAYABLE = {
    [1] = true, [2] = true, [3] = true, [4] = true, [5] = true,
    [6] = true, [7] = true, [8] = true, [95] = true, [96] = true,
}
local PLAYABLE_COUNT = 10

local function BitSet(mask, bit)
    if mask < 0 then mask = mask + TWO_32 end
    return floor(mask / 2 ^ bit) % 2 == 1
end

function M.Client(tables, num)
    local client = { names = {}, levels = {}, abilities = {}, raceBits = {} }
    for _, r in ipairs(tables.SpellName) do client.names[num(r.ID)] = r.Name_lang end
    for _, r in ipairs(tables.SpellLevels) do
        local id = num(r.SpellID)
        if client.levels[id] == nil or num(r.DifficultyID) == 0 then
            client.levels[id] = num(r.SpellLevel)
        end
    end
    for _, r in ipairs(tables.SkillLineAbility) do
        local id = num(r.Spell)
        local rows = client.abilities[id] or {}
        client.abilities[id] = rows
        rows[#rows + 1] = {
            classMask = num(r.ClassMask), mask0 = num(r.RaceMasks_0), mask1 = num(r.RaceMasks_1),
            supercedes = num(r.SupercedesSpell),
        }
    end
    for _, r in ipairs(tables.ChrRaces) do
        local bit = num(r.PlayableRaceBit)
        if r.PlayableRaceBit ~= "" and bit >= 0 then client.raceBits[bit] = num(r.ID) end
    end
    return client
end

local function AppliesTo(row, classId)
    return row.classMask == 0 or BitSet(row.classMask, classId - 1)
end

function M.Races(client, spellId, classId)
    local seen, count = {}, 0
    for _, row in ipairs(client.abilities[spellId] or {}) do
        if AppliesTo(row, classId) then
            if (row.mask0 == 0 and row.mask1 == 0) or (row.mask0 == -1 and row.mask1 == -1) then return nil end
            for bit, race in pairs(client.raceBits) do
                local set
                if bit < 32 then set = BitSet(row.mask0, bit) else set = BitSet(row.mask1, bit - 32) end
                if set and PLAYABLE[race] and not seen[race] then
                    seen[race] = true
                    count = count + 1
                end
            end
        end
    end
    if count == 0 or count == PLAYABLE_COUNT then return nil end
    local races = {}
    for race in pairs(seen) do races[#races + 1] = race end
    sort(races)
    return races
end

local function ClientChain(client, id, classId)
    for _, row in ipairs(client.abilities[id] or {}) do
        if AppliesTo(row, classId) and row.supercedes ~= 0 then return row.supercedes end
    end
    return nil
end

-- A source that holds no row for the spell says nothing, so the other's flag stands.
-- Only two sources that both hold the row and differ give maybe.
local function QuestFlag(a, b, inQuestB)
    if not a then return inQuestB or nil end
    local inA = a.quest == true
    if not b and not inQuestB then return inA or nil end
    if inA == inQuestB then return inA or nil end
    return "maybe"
end

-- A root the client has no name for cannot be learned, so that source says nothing.
local function TalentFlag(a, b, names)
    local rootA, rootB = a and a.talent or nil, b and b.requiredTalentId or nil
    local silentA, silentB = rootA and not names[rootA], rootB and not names[rootB]
    if silentA then rootA = nil end
    if silentB then rootB = nil end
    if a and b and not silentA and not silentB and rootA ~= rootB then return "maybe" end
    return rootA or rootB
end

-- A set of the untrainable ids, a function that notes each one an input holds,
-- and the sorted list it fills.
local function Remover(lists)
    local banned, noted, removed = {}, {}, {}
    for _, id in ipairs(lists and lists.untrainable or {}) do banned[id] = true end
    local function IsRemoved(id)
        if not banned[id] then return false end
        if not noted[id] then
            noted[id] = true
            removed[#removed + 1] = id
            sort(removed)
        end
        return true
    end
    return banned, IsRemoved, removed
end

function M.ClassRows(classId, inputs, client, lists)
    local aById, bById, ids, seen = {}, {}, {}, {}
    local banned, IsRemoved, removed = Remover(lists)
    local function Add(id)
        if not seen[id] and not IsRemoved(id) then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    for _, row in ipairs(inputs.spellsA[classId] or {}) do
        aById[row[2]] = row
        Add(row[2])
    end
    for _, rows in pairs(inputs.levelsB[classId] or {}) do
        for _, row in ipairs(rows) do
            if not IsRemoved(row.id) then bById[row.id] = row end
        end
    end
    local questB = inputs.questB[classId] or {}
    for id in pairs(questB) do
        if type(id) == "number" then Add(id) end
    end

    local out = {}
    for _, id in ipairs(ids) do
        local level = client.levels[id]
        if not client.names[id] or not level then
            error(("%d has no client name or level"):format(id), 0)
        end
        local a, b = aById[id], bById[id]
        local cost = 0
        if b then cost = b.cost or 0 elseif a then cost = a[3] or 0 end
        local needs
        if a then
            needs = a.needs
        elseif b then
            needs = b.requiredIds and b.requiredIds[1]
        else
            needs = ClientChain(client, id, classId)
        end
        if needs and banned[needs] then needs = nil end
        out[#out + 1] = {
            level, id, cost, needs = needs, races = M.Races(client, id, classId),
            quest = QuestFlag(a, b, questB[id] ~= nil), talent = TalentFlag(a, b, client.names),
        }
    end
    sort(out, function(x, y)
        if x[1] ~= y[1] then return x[1] < y[1] end
        return x[2] < y[2]
    end)

    local leftOut = 0
    for id in pairs(bById) do
        if not seen[id] then leftOut = leftOut + 1 end
    end
    return out, leftOut, removed
end

function M.Weapons(classId, inputs, client, lists)
    local out = {}
    local _, IsRemoved, removed = Remover(lists)
    for _, row in ipairs(inputs.weaponsA[classId] or {}) do
        if not IsRemoved(row[2]) then
            if not client.names[row[2]] then error(("weapon skill %d has no client name"):format(row[2]), 0) end
            out[#out + 1] = { row[1], row[2], masters = row.masters }
        end
    end
    return out, removed
end

-- A learned spell can replace a rank in the book, so the game no longer calls that
-- rank known. For each row, and each needs rank outside the rows, this lists the
-- spells that replace it, up a chain of spells outside the rows. A row whose needs
-- names it is the rank chain, which the known test already follows, so it is left out.
function M.Replaced(classId, rows, client)
    local byId, targets, over = {}, {}, {}
    for _, row in ipairs(rows) do byId[row[2]] = row end
    for _, row in ipairs(rows) do
        targets[row[2]] = true
        if row.needs and not byId[row.needs] then targets[row.needs] = true end
    end
    for spell, abilities in pairs(client.abilities) do
        for _, ability in ipairs(abilities) do
            if ability.supercedes ~= 0 and AppliesTo(ability, classId) then
                local list = over[ability.supercedes] or {}
                over[ability.supercedes] = list
                list[#list + 1] = spell
            end
        end
    end
    local replaced = {}
    for id in pairs(targets) do
        local found, seen, queue, i = {}, { [id] = true }, { id }, 1
        while queue[i] do
            local current = queue[i]
            for _, spell in ipairs(over[current] or {}) do
                if not seen[spell] then
                    seen[spell] = true
                    local row = byId[spell]
                    if not row then
                        found[#found + 1] = spell
                        queue[#queue + 1] = spell
                    elseif row.needs ~= current then
                        found[#found + 1] = spell
                    end
                end
            end
            i = i + 1
        end
        if #found > 0 then
            sort(found)
            replaced[id] = found
        end
    end
    return replaced
end

-- A replacement that is itself a row belongs to the rank chain, so only one outside
-- the rows is expected in spellsA's replacedBy.
function M.ReplacedCheck(spellsA, rows, replaced)
    local inRows = {}
    for _, row in ipairs(rows) do inRows[row[2]] = true end
    local lines = {}
    for _, a in ipairs(spellsA or {}) do
        local id = a[2]
        if inRows[id] then
            local outside, named = {}, false
            for _, other in ipairs(replaced[id] or {}) do
                if other == a.replacedBy then named = true end
                if not inRows[other] then outside[#outside + 1] = other end
            end
            if a.replacedBy and not named then
                lines[#lines + 1] = ("%d replaced by %d in the list, not in the client"):format(id, a.replacedBy)
            elseif not a.replacedBy and #outside > 0 then
                lines[#lines + 1] = ("%d replaced by %s in the client, not in the list"):format(id, concat(outside, ", "))
            end
        end
    end
    return lines
end

local function SortedKeys(map)
    local keys = {}
    for key in pairs(map) do keys[#keys + 1] = key end
    sort(keys)
    return keys
end

local function Quoted(value)
    return type(value) == "string" and ("%q"):format(value) or tostring(value)
end

local function SpellLine(row)
    local parts = { row[1], row[2], row[3] }
    if row.needs then parts[#parts + 1] = "needs = " .. row.needs end
    if row.races then parts[#parts + 1] = "races = { " .. concat(row.races, ", ") .. " }" end
    if row.quest then parts[#parts + 1] = "quest = " .. Quoted(row.quest) end
    if row.talent then parts[#parts + 1] = "talent = " .. Quoted(row.talent) end
    return "{ " .. concat(parts, ", ") .. " },"
end

local function WeaponLine(row)
    if not row.masters then return ("{ %d, %d },"):format(row[1], row[2]) end
    local names = {}
    for i, name in ipairs(row.masters) do names[i] = Quoted(name) end
    return ("{ %d, %d, masters = { %s } },"):format(row[1], row[2], concat(names, ", "))
end

function M.ClassSource(rows, weapons, build, replaced)
    local lines = { "return {", "build = " .. Quoted(build) .. ",", "spells = {" }
    for _, row in ipairs(rows) do lines[#lines + 1] = SpellLine(row) end
    lines[#lines + 1] = "},"
    lines[#lines + 1] = "weapons = {"
    for _, row in ipairs(weapons) do lines[#lines + 1] = WeaponLine(row) end
    lines[#lines + 1] = "},"
    if replaced and next(replaced) then
        lines[#lines + 1] = "replaced = {"
        for _, id in ipairs(SortedKeys(replaced)) do
            lines[#lines + 1] = ("[%d] = { %s },"):format(id, concat(replaced[id], ", "))
        end
        lines[#lines + 1] = "},"
    end
    lines[#lines + 1] = "}"
    return lines
end

function M.RouteSource(towns, build)
    local lines = { "return {", "build = " .. Quoted(build) .. ",", "capitals = {" }
    for _, map in ipairs(SortedKeys(towns.capitals)) do
        lines[#lines + 1] = ("[%d] = true,"):format(map)
    end
    lines[#lines + 1] = "},"
    lines[#lines + 1] = "npcs = {"
    for _, map in ipairs(SortedKeys(towns.npcs)) do
        for _, npc in ipairs(towns.npcs[map]) do
            if (npc[3] == "class" and npc[6]) or npc[5] == WEAPON_MASTER then
                lines[#lines + 1] = ("{ %d, %s, %s, %s, %s, %s, %s },"):format(map, tostring(npc[1]), tostring(npc[2]),
                    Quoted(npc[4]), Quoted(npc[5]), npc[6] and Quoted(npc[6]) or "false", Quoted(npc[7]))
            end
        end
    end
    lines[#lines + 1] = "},"
    lines[#lines + 1] = "}"
    return lines
end

function M.Totals(rows)
    local totals = { count = #rows, copper = 0, quest = 0, talent = 0, maybe = 0 }
    for _, row in ipairs(rows) do
        totals.copper = totals.copper + row[3]
        if row.quest == "maybe" or row.talent == "maybe" then totals.maybe = totals.maybe + 1 end
        if row.quest == true then totals.quest = totals.quest + 1 end
        if type(row.talent) == "number" then totals.talent = totals.talent + 1 end
    end
    return totals
end

function M.Check(files, read, matches)
    local failed = {}
    for _, file in ipairs(files) do
        local text = read(file.path)
        if not text or not matches(text, file.lines) then failed[#failed + 1] = file.path end
    end
    return failed
end

---------------------------------------------------------------------------------
-- Recipes
---------------------------------------------------------------------------------
M.RECIPE_TIERS = {
    "duplicate", "seasonal", "conflict", "agree", "oneB", "oneA", "onlyA", "auto", "item", "absent", "none",
}

local NONE = {}
local EFFECT_CREATE_ITEM = "24"
local TRIGGER_ON_LEARN = 6
local AUTO_METHODS = { [1] = true, [3] = true }
local STOP_SIDES = { A = "A", H = "H", AH = "AH", ["-"] = "AH" }
local FACTION_SIDES = { Alliance = "A", Horde = "H" }

function M.RecipeClient(tables, num)
    local client = {
        creates = {}, taughtBy = {}, teaches = {}, items = {}, inItem = {}, abilities = {}, factions = {},
    }
    for _, r in ipairs(tables.SpellEffect) do
        local item = num(r.EffectItemType)
        if r.Effect == EFFECT_CREATE_ITEM and item ~= 0 then
            local spell = num(r.SpellID)
            if not client.creates[spell] or item < client.creates[spell] then client.creates[spell] = item end
        end
    end
    local learned = {}
    for _, r in ipairs(tables.ItemEffect) do
        if num(r.TriggerType) == TRIGGER_ON_LEARN then learned[r.ID] = num(r.SpellID) end
    end
    for _, r in ipairs(tables.ItemXItemEffect) do
        local spell = learned[r.ItemEffectID]
        if spell then
            local item = num(r.ItemID)
            local list = client.taughtBy[spell] or {}
            client.taughtBy[spell] = list
            list[#list + 1] = item
            client.teaches[item] = client.teaches[item] or {}
            client.teaches[item][spell] = true
        end
    end
    for _, list in pairs(client.taughtBy) do sort(list) end
    for _, r in ipairs(tables.ItemSparse) do
        client.items[num(r.ID)] = {
            rank = num(r.RequiredSkillRank), level = num(r.RequiredLevel), ability = num(r.RequiredAbility),
            price = num(r.BuyPrice),
            faction = num(r.MinFactionID), reaction = num(r.MinReputation) + 1,
        }
    end
    for _, r in ipairs(tables.Item) do client.inItem[num(r.ID)] = true end
    for _, r in ipairs(tables.SkillLineAbility) do
        local spell, skill = num(r.Spell), num(r.SkillLine)
        local lines = client.abilities[spell] or {}
        client.abilities[spell] = lines
        lines[skill] = lines[skill] or AUTO_METHODS[num(r.AcquireMethod)] or false
    end
    for _, r in ipairs(tables.Faction) do client.factions[num(r.ID)] = true end
    return client
end

-- The kinds a row of the first table names, and whether the row is void: its recipe
-- item teaches some other spell, so what it says about getting the recipe cannot be
-- trusted. Its skill describes the spell, so RecipeRow keeps that, under its mark.
local function KindsA(row, spell, client)
    if not row then return {}, false end
    if row.recipe and not (client.teaches[row.recipe] and client.teaches[row.recipe][spell]) then return {}, true end
    local kinds = {}
    if row.source and row.source ~= "unknown" then kinds[row.source == "teacher" and "trainer" or row.source] = true end
    if row.quest or row.quests then kinds.quest = true end
    return kinds, false
end

local function KindsB(row)
    local kinds = {}
    if not row then return kinds end
    for _, kind in ipairs(row.source or NONE) do kinds[kind] = true end
    if row.autoLearned then kinds.auto = true end
    if (row.cost or 0) > 0 then kinds.trainer = true end
    return kinds
end

local function RecipeTier(skillId, spell, b, kindsA, kindsB, shared, taught, inClient, client, held)
    if held then return held end
    if next(kindsA) and next(kindsB) and not next(shared) then return "conflict" end
    if next(shared) then return "agree" end
    if next(kindsB) then return "oneB" end
    if next(kindsA) then return b and "oneA" or "onlyA" end
    local lines = client.abilities[spell]
    if lines and lines[skillId] then return "auto" end
    if #inClient > 0 then return "item" end
    if #taught > 0 then return "absent" end
    return "none"
end

-- skill, exact, several, oneSkill
local function RecipeSkill(a, b, inClient, client, onTrainer)
    local ranks, seen = {}, {}
    for _, item in ipairs(inClient) do
        local rank = client.items[item].rank
        if rank > 0 and not seen[rank] then
            seen[rank] = true
            ranks[#ranks + 1] = rank
        end
    end
    if #ranks > 0 and not onTrainer then
        sort(ranks)
        return ranks[1], true, #ranks > 1 or nil, nil
    end
    local fromA, fromB = a and a.skill, b and b.skill
    if onTrainer then return fromB or fromA, nil, nil, nil end
    if fromA and fromB then
        if fromA == fromB then return fromA, nil, nil, nil end
        return nil, nil, nil, nil
    end
    local one = fromA or fromB
    return one, nil, nil, one and true or nil
end

-- A trainer's price. A vendor's copper stays on its stop, since which vendor counts
-- depends on the player's faction.
local function RecipeCost(a, b)
    if b and (b.cost or 0) > 0 then return b.cost end
    if a and (a.cost or 0) > 0 then return a.cost end
    return nil
end

local function RecipeFavor(b)
    local favor = b and b.merchantFavor
    return type(favor) == "number" and favor > 0 and favor or nil
end

-- The one faction the second table's vendors share, for a row with no placed vendor.
local function RecipeVendorSide(b)
    local side
    for _, vendor in ipairs(b and b.vendors or NONE) do
        local this = FACTION_SIDES[vendor.faction]
        if not this or (side and side ~= this) then return nil end
        side = this
    end
    return side
end

-- Pairs of faction and standing, and the factions whose standing the client does
-- not state. Each teaching item is a way to learn the recipe, so the client's part
-- is the easiest item's: none when an item requires no faction, else each faction
-- at its lowest standing. The client names the faction and the second table the
-- standing word. Where the items state several standings for a faction, nothing
-- ties that word to one item, so it stands only at or below the easiest item's.
-- A faction only the second table names is another way to meet the same
-- requirement, as when each side has its own.
local function RecipeRep(b, inClient, client)
    local words, order, byFaction, clientSays, several = {}, {}, {}, {}, {}
    local listed = b and b.reputation or NONE
    for i = 1, #listed, 3 do words[listed[i]] = listed[i + 1] end
    local function Add(faction, reaction)
        if client.factions[faction] and not byFaction[faction] then
            byFaction[faction] = reaction
            order[#order + 1] = faction
        end
    end
    for _, item in ipairs(inClient) do
        local info = client.items[item]
        if info.faction == 0 then
            clientSays = {}
            break
        end
        local lowest = clientSays[info.faction]
        if lowest and info.reaction ~= lowest then several[info.faction] = true end
        if not lowest or info.reaction < lowest then clientSays[info.faction] = info.reaction end
    end
    for faction, reaction in pairs(clientSays) do
        local standing = words[faction] or reaction
        if several[faction] and standing > reaction then standing = reaction end
        Add(faction, standing)
    end
    for i = 1, #listed, 3 do Add(listed[i], listed[i + 1]) end
    if #order == 0 then return nil end
    sort(order)
    local rep, marked = {}, {}
    for _, faction in ipairs(order) do
        rep[#rep + 1] = faction
        rep[#rep + 1] = byFaction[faction]
        if byFaction[faction] ~= clientSays[faction] then marked[#marked + 1] = faction end
    end
    return rep, #marked > 0 and marked or nil
end

-- The level the easiest teaching item requires. An item that requires none is a way
-- to learn the recipe at any level, so the row requires none.
local function RecipeLevel(inClient, client)
    local lowest
    for _, item in ipairs(inClient) do
        local level = client.items[item].level
        if level <= 0 then return nil end
        if not lowest or level < lowest then lowest = level end
    end
    return lowest
end

-- The spells the client requires to use the row's items. An item that requires none
-- is a way to learn the recipe without one, so the row requires none.
local function RecipeAbility(inClient, client)
    local list, seen = {}, {}
    for _, item in ipairs(inClient) do
        local ability = client.items[item].ability
        if ability == 0 then return nil end
        if not seen[ability] then
            seen[ability] = true
            list[#list + 1] = ability
        end
    end
    if #list == 0 then return nil end
    sort(list)
    return list
end

-- The client's price on the row's teaching items, the lowest of several. Zero is none.
local function RecipeListPrice(inClient, client)
    local lowest
    for _, item in ipairs(inClient) do
        local price = client.items[item].price
        if price > 0 and (not lowest or price < lowest) then lowest = price end
    end
    return lowest
end

-- The stop shape of the route table, so the same nearest-stop rule reads both, with a
-- listed price last, and each input index's place among the stops, since one with no
-- position is left out.
local function RecipeStops(list, note)
    local stops, place = {}, {}
    for index, entry in ipairs(list or NONE) do
        if type(entry[2]) == "string" and type(entry[4]) == "number" and entry[4] > 0 and type(entry[5]) == "number"
            and type(entry[6]) == "number" then
            local price = type(entry[7]) == "number" and entry[7] > 0 and entry[7] or nil
            stops[#stops + 1] = { entry[4], entry[5], entry[6], entry[2], note, false, STOP_SIDES[entry[3]] or "AH", price }
            place[index] = #stops
        end
    end
    return stops, place
end

-- The teachers a table names under its ranks, separate from its ordinary trainers.
local function RecipeTeachers(tableA)
    local list = {}
    for _, rank in ipairs(tableA and tableA.ranks or NONE) do
        for _, entry in ipairs(rank.teachers or NONE) do list[#list + 1] = entry end
    end
    return (RecipeStops(list, "Listed teacher"))
end

-- The places of the trainers a row names, by index or by its own record. Nil means it
-- names none, and empty means none it names has a position.
local function TrainerPlaces(valid, npcs)
    if not (valid and valid.t and npcs) then return nil end
    local places = {}
    for _, entry in ipairs(valid.t) do
        local at = type(entry) == "table" and npcs.byNpc[entry[1]] or npcs.place[entry]
        if at then places[#places + 1] = at end
    end
    return places
end

local function RecipeQuests(a, b)
    local out = {}
    if b and b.quests then
        for _, quest in ipairs(b.quests) do
            if type(quest.id) == "number" then out[#out + 1] = { quest.id, FACTION_SIDES[quest.faction] or "AH" } end
        end
    elseif a and a.quests then
        for _, quest in ipairs(a.quests) do
            if type(quest.id) == "number" then out[#out + 1] = { quest.id, STOP_SIDES[quest.side] or "AH" } end
        end
    end
    return #out > 0 and out or nil
end

function M.RecipeRow(skillId, spell, a, b, client, held, npcs)
    local kindsA, void = KindsA(a, spell, client)
    local valid = not void and a or nil
    local kindsB = KindsB(b)
    local shared, union, extra = {}, {}, {}
    for kind in pairs(kindsA) do
        union[kind] = true
        if kindsB[kind] then shared[kind] = true end
    end
    for kind in pairs(kindsB) do union[kind] = true end
    for kind in pairs(union) do
        if not shared[kind] then extra[kind] = true end
    end
    local taught = client.taughtBy[spell] or NONE
    local inClient = {}
    for _, item in ipairs(taught) do
        if client.items[item] then inClient[#inClient + 1] = item end
    end
    local tier = RecipeTier(skillId, spell, b, kindsA, kindsB, shared, taught, inClient, client, held)
    local kinds, also
    if tier == "agree" then
        kinds = SortedKeys(shared)
        if next(extra) then also = SortedKeys(extra) end
    elseif next(union) then
        kinds = SortedKeys(union)
    end
    local vendors = valid and RecipeStops(valid.vendors, "Listed vendor") or NONE
    local isTeacher = valid and valid.source == "teacher"
    local favor = RecipeFavor(b)
    local row = {
        spell = spell, tier = tier, kinds = kinds, also = also,
        creates = client.creates[spell] or (b and b.creates) or (valid and valid.item),
        item = inClient[1] or taught[1],
        cost = RecipeCost(valid, b),
        favor = favor,
        listPrice = union.vendor and not favor and RecipeListPrice(inClient, client) or nil,
        vendorSide = union.vendor and #vendors == 0 and RecipeVendorSide(b) or nil,
        level = RecipeLevel(inClient, client),
        ability = RecipeAbility(inClient, client),
        trainers = union.trainer and TrainerPlaces(valid, npcs) or nil,
        teachers = isTeacher and (npcs and npcs.teachers or NONE) or nil,
        vendors = #vendors > 0 and vendors or nil,
        quests = RecipeQuests(valid, b),
    }
    if #inClient == 0 and valid and type(valid.spec) == "number" then
        row.ability, row.abilityMarked = { valid.spec }, true
    end
    row.rep, row.repMarked = RecipeRep(b, inClient, client)
    row.skill, row.exact, row.several, row.oneSkill = RecipeSkill(a, b, inClient, client, union.trainer == true)
    return row
end

local function RecipeRowLess(x, y)
    local xSkill, ySkill = x.skill or math.huge, y.skill or math.huge
    if xSkill ~= ySkill then return xSkill < ySkill end
    return x.spell < y.spell
end

function M.RecipeRows(skillId, tableA, rowsB, client, holds)
    local aById, bById, seen, ids, skip = {}, {}, {}, {}, {}
    for _, id in ipairs(holds.notRecipe or NONE) do skip[id] = true end
    local function Add(id)
        if not seen[id] and not skip[id] then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    for _, row in ipairs(tableA and tableA.recipes or NONE) do
        aById[row.spell] = row
        Add(row.spell)
    end
    for _, row in ipairs(rowsB or NONE) do
        if not row.rank then
            bById[row.spell] = row
            Add(row.spell)
        end
    end
    local report = { tiers = {}, heldMissing = {}, noSkillLine = {}, absentInItem = 0 }
    local held = {}
    for _, tier in ipairs({ "duplicate", "seasonal" }) do
        for _, id in ipairs(holds[tier][skillId] or NONE) do
            held[id] = tier
            if not seen[id] then report.heldMissing[#report.heldMissing + 1] = id end
        end
    end
    sort(report.heldMissing)
    sort(ids)
    local _, place, byNpc = M.RecipeTrainers(tableA)
    local npcs = { place = place, byNpc = byNpc, teachers = RecipeTeachers(tableA) }
    local rows = {}
    for _, id in ipairs(ids) do
        local row = M.RecipeRow(skillId, id, aById[id], bById[id], client, held[id], npcs)
        rows[#rows + 1] = row
        report.tiers[row.tier] = (report.tiers[row.tier] or 0) + 1
        if not client.abilities[id] then report.noSkillLine[#report.noSkillLine + 1] = id end
        if row.tier == "absent" and client.inItem[row.item] then report.absentInItem = report.absentInItem + 1 end
    end
    sort(rows, RecipeRowLess)
    return rows, report
end

-- A row may name a trainer by index or write its record inline; each inline record joins
-- the list once per npc, after the profession's own trainers.
function M.RecipeTrainers(tableA)
    local list = {}
    for _, entry in ipairs(tableA and tableA.trainers or NONE) do list[#list + 1] = entry end
    local listed = {}
    for _, entry in ipairs(list) do
        if type(entry[1]) == "number" then listed[entry[1]] = true end
    end
    for _, row in ipairs(tableA and tableA.recipes or NONE) do
        for _, entry in ipairs(row.t or NONE) do
            if type(entry) == "table" and type(entry[1]) == "number" and not listed[entry[1]] then
                listed[entry[1]] = true
                list[#list + 1] = entry
            end
        end
    end
    local stops, place = RecipeStops(list, "Listed trainer")
    local byNpc = {}
    for index, entry in ipairs(list) do
        if place[index] and type(entry[1]) == "number" and not byNpc[entry[1]] then byNpc[entry[1]] = place[index] end
    end
    return stops, place, byNpc
end

local function StopText(stop)
    return ("{ %d, %s, %s, %s, %s, false, %s%s }"):format(stop[1], tostring(stop[2]), tostring(stop[3]),
        Quoted(stop[4]), Quoted(stop[5]), Quoted(stop[7]), stop[8] and (", " .. stop[8]) or "")
end

local function QuotedList(list)
    local parts = {}
    for index, value in ipairs(list) do parts[index] = Quoted(value) end
    return "{ " .. concat(parts, ", ") .. " }"
end

local function RecipeLine(row)
    local parts = { "spell = " .. row.spell }
    local function Field(key, value)
        if value ~= nil then parts[#parts + 1] = key .. " = " .. tostring(value) end
    end
    Field("skill", row.skill)
    Field("exact", row.exact)
    Field("several", row.several)
    Field("oneSkill", row.oneSkill)
    Field("creates", row.creates)
    Field("item", row.item)
    if row.kinds then parts[#parts + 1] = "kinds = " .. QuotedList(row.kinds) end
    if row.also then parts[#parts + 1] = "also = " .. QuotedList(row.also) end
    Field("cost", row.cost)
    Field("favor", row.favor)
    Field("listPrice", row.listPrice)
    if row.vendorSide then parts[#parts + 1] = "vendorSide = " .. Quoted(row.vendorSide) end
    Field("level", row.level)
    if row.ability then parts[#parts + 1] = "ability = { " .. concat(row.ability, ", ") .. " }" end
    Field("abilityMarked", row.abilityMarked)
    if row.rep then parts[#parts + 1] = "rep = { " .. concat(row.rep, ", ") .. " }" end
    if row.repMarked then parts[#parts + 1] = "repMarked = { " .. concat(row.repMarked, ", ") .. " }" end
    if row.trainers then parts[#parts + 1] = "trainers = { " .. concat(row.trainers, ", ") .. " }" end
    for _, key in ipairs({ "teachers", "vendors" }) do
        if row[key] then
            local stops = {}
            for index, stop in ipairs(row[key]) do stops[index] = StopText(stop) end
            parts[#parts + 1] = key .. " = { " .. concat(stops, ", ") .. " }"
        end
    end
    if row.quests then
        local quests = {}
        for index, quest in ipairs(row.quests) do quests[index] = ("{ %d, %s }"):format(quest[1], Quoted(quest[2])) end
        parts[#parts + 1] = "quests = { " .. concat(quests, ", ") .. " }"
    end
    parts[#parts + 1] = "tier = " .. Quoted(row.tier)
    return "{ " .. concat(parts, ", ") .. " },"
end

function M.RecipeSource(trainers, rows, build)
    local lines = { "return {", "build = " .. Quoted(build) .. ",", "trainers = {" }
    for _, stop in ipairs(trainers) do lines[#lines + 1] = StopText(stop) .. "," end
    lines[#lines + 1] = "},"
    lines[#lines + 1] = "rows = {"
    for _, row in ipairs(rows) do lines[#lines + 1] = RecipeLine(row) end
    lines[#lines + 1] = "},"
    lines[#lines + 1] = "}"
    return lines
end

return M
