-- Tier 1: the Recipes tab's pure rules (Modules/QoL/WhatsTraining/RecipeRules.lua).
-- The generated tables are never pinned here: every row is built in the case.
local helpers = require("dev.spec._helpers")

local KE = helpers.loadModule("Modules/QoL/WhatsTraining/TrainingRules.lua")
helpers.loadModule("Modules/QoL/WhatsTraining/RecipeRules.lua", KE)
local Rules = KE.RecipeRules

local function paint(key, text)
    return "<" .. key .. ":" .. text .. ">"
end

local function contextFor(over)
    local context = {
        rank = 100, maxRank = 150, level = 30, reads = {}, ignored = {}, showUnconfirmed = false, query = "",
        isKnown = function() return false end,
        nameOf = function(id) return "Spell " .. id end,
        repMet = function() return true end,
        repText = function() return "Requires a faction" end,
    }
    for key, value in pairs(over or {}) do context[key] = value end
    return context
end

local function spellsOf(list)
    local spells = {}
    for _, item in ipairs(list.items) do
        if item.kind == "row" then spells[#spells + 1] = item.row.spell end
    end
    return spells
end

local LIST_ROWS = {
    { spell = 1, skill = 50, kinds = { "trainer" }, tier = "agree" },
    { spell = 2, skill = 60, kinds = { "vendor" }, also = { "drop" }, tier = "agree" },
    { spell = 3, skill = 70, tier = "duplicate" },
    { spell = 4, skill = 80, tier = "seasonal" },
    { spell = 5, skill = 90, tier = "absent" },
    { spell = 6, skill = 95, tier = "none" },
}

local STOP_A = { 1, 2, 3, "Ann", "Vendor", false, "A" }
local STOP_H = { 1, 2, 3, "Bo", "Vendor", false, "H" }

describe("Recipe rules", function()
    it("says how far each tier can be trusted, and names no row verified", function()
        for _, row in ipairs({
            { tier = "duplicate", want = "May be a duplicate entry" },
            { tier = "seasonal", want = "May not be available" },
            { tier = "agree", kinds = { "trainer", "vendor" }, want = "Trainer, Vendor" },
            { tier = "oneB", kinds = { "drop" }, want = "Drop, one source" },
            { tier = "oneA", kinds = { "quest" }, want = "Quest, one source" },
            { tier = "onlyA", kinds = { "vendor" }, want = "Vendor, one source" },
            { tier = "auto", want = "Probably learned automatically" },
            { tier = "item", itemName = "Pattern", want = "Learned from Pattern, where to find it is unknown" },
            { tier = "item", want = "Learned from an item, where to find it is unknown" },
            { tier = "absent", want = "May not be in the game" },
            { tier = "none", want = "Source unknown" },
            { tier = "conflict", kinds = { "drop", "vendor" }, want = "Sources disagree" },
            { tier = "agree", kinds = { "vendor" }, vendors = { STOP_H }, side = "A", want = "Vendor (other faction)" },
            { tier = "agree", kinds = { "vendor" }, vendors = { STOP_A, STOP_H }, side = "A", want = "Vendor" },
            { tier = "agree", kinds = { "vendor" }, vendorSide = "H", side = "A", want = "Vendor (other faction)" },
            { tier = "agree", kinds = { "vendor" }, vendorSide = "A", side = "A", want = "Vendor" },
            { tier = "agree", kinds = { "quest" }, quests = { { 9, "H" } }, side = "A", want = "Quest (other faction)" },
            { tier = "none", oneSkill = true, want = "Source unknown, skill from one source" },
            { tier = "item", several = true, want = "Learned from an item, where to find it is unknown, lowest of several items" },
        }) do
            local text = Rules.SourceText(row, row.side, row.itemName)
            assert.equals(row.want, text)
            assert.is_nil(text:lower():find("verified", 1, true))
        end
    end)

    it("puts a row in one band", function()
        for _, row in ipairs({
            { name = "skill met", skill = 100, want = "now" },
            { name = "level short", skill = 100, level = 31, want = "missing", reason = "Requires level 31" },
            { name = "level met", skill = 100, level = 30, want = "now" },
            { name = "reputation short", skill = 100, rep = { 1, 5 }, met = false, want = "missing", reason = "Requires a faction" },
            { name = "reputation met", skill = 100, rep = { 1, 5 }, met = true, want = "now" },
            { name = "a required spell not known", skill = 100, ability = { 17040 }, want = "missing",
                reason = "Requires Spell 17040, not learned" },
            { name = "a required spell known", skill = 100, ability = { 17040 }, known = true, want = "now" },
            { name = "a marked required spell not known", skill = 100, ability = { 17040 }, abilityMarked = true,
                want = "missing", reason = "Requires ~Spell 17040, not learned" },
            { name = "level short ahead of a required spell", skill = 100, level = 31, ability = { 17040 }, want = "missing",
                reason = "Requires level 31" },
            { name = "a required spell ahead of reputation", skill = 100, ability = { 17040 }, rep = { 1, 5 }, met = false,
                want = "missing", reason = "Requires Spell 17040, not learned" },
            { name = "a required spell does not move a row with more skill first", skill = 110, ability = { 17040 }, want = "soon" },
            { name = "a rank with an unknown requirement", want = "missing", reason = "Skill requirement unknown" },
            { name = "within ten", skill = 110, want = "soon" },
            { name = "within ten and over the cap", skill = 110, maxRank = 105, want = "later" },
            { name = "eleven over", skill = 111, want = "later" },
            { name = "ignored outranks every band", skill = 111, ignored = true, want = "ignored" },
            { name = "ignored with no number", ignored = true, want = "ignored" },
        }) do
            local band, reason = Rules.Band(
                { spell = 7, level = row.level, rep = row.rep, ability = row.ability, abilityMarked = row.abilityMarked }, row.skill,
                contextFor({
                    maxRank = row.maxRank or 150,
                    ignored = row.ignored and { [7] = true } or {},
                    repMet = function() return row.met end,
                    isKnown = function() return row.known == true end,
                })
            )
            assert.equals(row.want, band, row.name)
            assert.equals(row.reason, reason, row.name)
        end
    end)

    it("meets a required spell by any one listed, and names them all", function()
        local function isKnown(id) return id == 2 end
        assert.is_true(Rules.AbilityMet({ 1, 2 }, isKnown))
        assert.is_true(Rules.AbilityMet({ 2, 1 }, isKnown))
        assert.is_false(Rules.AbilityMet({ 1, 3 }, isKnown))
        local names = { [1] = "Armorsmith" }
        local function nameOf(id) return names[id] end
        assert.equals("Requires Armorsmith or Spell 2", Rules.AbilityText({ 1, 2 }, nameOf))
        assert.equals("Requires ~Armorsmith or ~Spell 2", Rules.AbilityText({ 1, 2 }, nameOf, true))
    end)

    it("meets a reputation at any listed faction's standing, and reads no standing as short", function()
        local reactions = { [1] = 4, [2] = 6 }
        local function reactionOf(id) return reactions[id] end
        for _, row in ipairs({
            { name = "below", rep = { 1, 5 }, want = false },
            { name = "at", rep = { 2, 6 }, want = true },
            { name = "one of two", rep = { 1, 5, 2, 5 }, want = true },
            { name = "no standing known", rep = { 3, 5 }, want = false },
        }) do
            assert.equals(row.want, Rules.RepMet(row.rep, reactionOf), row.name)
        end
        local text = Rules.RepText({ 1, 5, 2, 6 }, { 2 },
            function(id) return id == 1 and "Dawn" or nil end,
            function(standing) return "S" .. standing end)
        assert.equals("Requires Dawn - S5 or Faction 2 - ~S6", text)
    end)

    it("filters rows: unconfirmed, known, ignored, search and source", function()
        for _, row in ipairs({
            { name = "unconfirmed off", want = { 1, 2, 6 }, hidden = 3 },
            { name = "unconfirmed on", over = { showUnconfirmed = true }, want = { 1, 2, 3, 4, 5, 6 }, hidden = 0 },
            { name = "a known row never lists",
                over = { isKnown = function(id) return id == 1 end }, want = { 2, 6 }, hidden = 3 },
            { name = "a known held row is not counted hidden",
                over = { isKnown = function(id) return id == 3 end }, want = { 1, 2, 6 }, hidden = 2 },
            { name = "ignore moves a row last", over = { ignored = { [1] = true } }, want = { 2, 6, 1 }, hidden = 3 },
            { name = "search", over = { query = "SPELL 6" }, want = { 6 }, hidden = 3 },
            { name = "search with no client name",
                over = { query = "spell", nameOf = function() return nil end }, want = {}, hidden = 3 },
            { name = "source filter", over = { source = "trainer" }, want = { 1 }, hidden = 3 },
            { name = "source filter on a kind one source names", over = { source = "drop" }, want = { 2 }, hidden = 3 },
            { name = "source filter on a row with no kind", over = { source = "quest" }, want = {}, hidden = 3 },
        }) do
            local list = Rules.List(LIST_ROWS, contextFor(row.over))
            assert.same(row.want, spellsOf(list), row.name)
            assert.equals(row.hidden, list.hidden, row.name)
        end
    end)

    it("gives each band a heading, in order, and sorts with no number last", function()
        local list = Rules.List({
            { spell = 1, tier = "none" },
            { spell = 2, skill = 200, tier = "none" },
            { spell = 3, skill = 105, tier = "none" },
            { spell = 4, skill = 90, tier = "none" },
            { spell = 5, skill = 50, tier = "none" },
            { spell = 6, skill = 50, tier = "none" },
        }, contextFor({ nameOf = function(id) return id == 5 and "B" or "A" end }))
        local titles = {}
        for _, item in ipairs(list.items) do
            if item.kind == "band" then titles[#titles + 1] = item.title .. ":" .. item.count end
        end
        assert.same({ "Available now:3", "Missing requirements:1", "Coming soon:1", "Not yet available:1" }, titles)
        assert.same({ 6, 5, 4, 1, 3, 2 }, spellsOf(list))
    end)

    it("takes a vendor's lowest listed price for the player's faction, under a trainer's and a read's", function()
        local function stop(side, price) return { 1, 2, 3, "N", "Listed vendor", false, side, price } end
        for _, row in ipairs({
            { name = "the lowest of your faction", vendors = { stop("A", 300), stop("A", 200), stop("H", 100) }, side = "A", want = 200 },
            { name = "in another order", vendors = { stop("H", 100), stop("A", 200), stop("A", 300) }, side = "A", want = 200 },
            { name = "a stop for either faction counts", vendors = { stop("A", 200), stop("AH", 150) }, side = "H", want = 150 },
            { name = "a vendor with no listed price is not free", vendors = { stop("A"), stop("A", 200) }, side = "A", want = 200 },
            { name = "no listed price", vendors = { stop("A") }, side = "A" },
            { name = "only the other faction", vendors = { stop("H", 100) }, side = "A" },
            { name = "no side known takes them all", vendors = { stop("A", 200), stop("H", 100) }, want = 100 },
            { name = "no vendors", side = "A" },
        }) do
            assert.equals(row.want, Rules.VendorCost(row.vendors, row.side), row.name)
        end

        local vendors = { stop("A", 200) }
        for _, row in ipairs({
            { name = "a vendor's price is marked", row = { spell = 1, vendors = vendors }, cost = 200, marked = true },
            { name = "a trainer's table price holds the column", row = { spell = 1, cost = 500, vendors = vendors }, cost = 500, marked = true },
            { name = "a read outranks a vendor's price", row = { spell = 1, vendors = vendors }, read = { cost = 90 }, cost = 90, marked = false },
            { name = "a read outranks both", row = { spell = 1, cost = 500, vendors = vendors }, read = { cost = 90 }, cost = 90, marked = false },
            { name = "a rank read leaves a vendor's price marked", row = { spell = 1, vendors = vendors }, read = { rank = 5 }, cost = 200, marked = true },
            { name = "the other faction's price is no cost", row = { spell = 1, vendors = { stop("H", 100) } }, marked = false },
        }) do
            local _, _, cost, marked = Rules.Effective(row.row, row.read, "A")
            assert.equals(row.cost, cost, row.name)
            assert.equals(row.marked, marked, row.name)
        end

        for _, row in ipairs({
            { name = "no Favor", row = {} },
            { name = "no vendor stops", row = { favor = 45 }, side = "A", want = 45 },
            { name = "a vendor of your faction", row = { favor = 45, vendors = { stop("A") } }, side = "A", want = 45 },
            { name = "both factions", row = { favor = 45, vendors = { stop("H"), stop("A") } }, side = "A", want = 45 },
            { name = "only the other faction", row = { favor = 45, vendors = { stop("H") } }, side = "A" },
            { name = "no side known", row = { favor = 45, vendors = { stop("H") } }, want = 45 },
            { name = "the second table's vendors, the other faction", row = { favor = 45, vendorSide = "H" }, side = "A" },
            { name = "the second table's vendors, yours", row = { favor = 45, vendorSide = "A" }, side = "A", want = 45 },
        }) do
            assert.equals(row.want, Rules.VendorFavor(row.row, row.side), row.name)
        end

        for _, row in ipairs({
            { name = "nothing better", row = { listPrice = 90, vendors = { stop("A") } }, side = "A", want = 90 },
            { name = "no vendor stops", row = { listPrice = 90 }, side = "A", want = 90 },
            { name = "an empty stop list", row = { listPrice = 90, vendors = {} }, side = "A", want = 90 },
            { name = "no list price", row = { vendors = { stop("A") } }, side = "A" },
            { name = "a cost ahead of it", row = { listPrice = 90 }, cost = 80, side = "A" },
            { name = "Favor ahead of it", row = { listPrice = 90 }, favor = 45, side = "A" },
            { name = "only the other faction's stops", row = { listPrice = 90, vendors = { stop("H") } }, side = "A" },
            { name = "the second table's vendors, the other faction", row = { listPrice = 90, vendorSide = "H" }, side = "A" },
            { name = "the second table's vendors, yours", row = { listPrice = 90, vendorSide = "A" }, side = "A", want = 90 },
            { name = "a stop for both sides", row = { listPrice = 90, vendors = { stop("AH") } }, side = "H", want = 90 },
            { name = "no side known", row = { listPrice = 90, vendors = { stop("H") } }, want = 90 },
        }) do
            assert.equals(row.want, Rules.ListPrice(row.row, row.cost, row.favor, row.side), row.name)
        end
        assert.equals(
            "List ~90c, the client's price for this item. The vendor may charge differently or want another currency.",
            Rules.ListLine(90, function(copper) return copper .. "c" end))

        assert.is_true(Rules.OtherFactionOnly({ vendorSide = "H" }, "A"))
        assert.is_false(Rules.OtherFactionOnly({ vendorSide = "A" }, "A"))
        assert.is_false(Rules.OtherFactionOnly({}, "A"))

        local listRow = { spell = 1, skill = 1, tier = "agree", listPrice = 90, kinds = { "vendor" } }
        local pricedElsewhere = { spell = 1, skill = 1, tier = "agree", listPrice = 90, kinds = { "vendor" },
            vendors = { stop("A"), stop("H", 100) } }
        local pricedHere = { spell = 1, skill = 1, tier = "agree", listPrice = 90, kinds = { "vendor" }, vendors = { stop("A", 200) } }
        for _, row in ipairs({
            { name = "no read", row = listRow, reads = {}, listPrice = 90 },
            { name = "a read's cost takes its place", row = listRow, reads = { [1] = { cost = 70 } }, cost = 70, marked = false },
            { name = "a rank read leaves it", row = listRow, reads = { [1] = { rank = 5 } }, listPrice = 90 },
            { name = "a price the other faction's vendor lists", row = pricedElsewhere, reads = {}, listPrice = 90 },
            { name = "a price your faction's vendor lists", row = pricedHere, reads = {}, cost = 200, marked = true },
        }) do
            local out = Rules.List({ row.row }, contextFor({ side = "A", reads = row.reads })).items[2]
            assert.equals(row.listPrice, out.listPrice, row.name)
            assert.equals(row.cost, out.cost, row.name)
            if row.cost then assert.equals(row.marked, out.costMarked, row.name) end
        end
        local heldRow = { spell = 1, skill = 1, tier = "seasonal", listPrice = 90, kinds = { "vendor" } }
        assert.equals(0, #Rules.List({ heldRow }, contextFor({ side = "A" })).items)
        assert.equals(90, Rules.List({ heldRow }, contextFor({ side = "A", showUnconfirmed = true })).items[2].listPrice)

        local function coins(copper) return copper .. "c" end
        assert.equals("N (A), ~90c, one source", Rules.VendorLine(stop("A", 90), coins))
        assert.equals("N (H), one source", Rules.VendorLine(stop("H"), coins))
        assert.equals("N, P (A), ~90c, one source", Rules.VendorLine(stop("A", 90), coins, "P"))
        assert.equals("N, P (H), one source", Rules.VendorLine(stop("H"), coins, "P"))
        assert.equals("~45 Merchant's Favor, one source", Rules.FavorLine(45))

        local list = Rules.List({ { spell = 1, skill = 1, tier = "agree", favor = 45, vendors = { stop("A", 200), stop("H", 100) } } },
            contextFor({ side = "H" }))
        assert.equals(100, list.items[2].cost)
        assert.is_true(list.items[2].costMarked)
        assert.equals(45, list.items[2].favor)
    end)

    it("takes a read over the table's skill and cost, and drops the mark", function()
        local marked = { spell = 1, skill = 50, cost = 100, tier = "agree" }
        local exact = { spell = 1, skill = 50, exact = true, tier = "agree" }
        for _, row in ipairs({
            { name = "no read", row = marked, skill = 50, skillMarked = true, cost = 100, costMarked = true },
            { name = "a client skill has no mark", row = exact, skill = 50, skillMarked = false, costMarked = false },
            { name = "both read", row = marked, read = { rank = 65, cost = 90 },
                skill = 65, skillMarked = false, cost = 90, costMarked = false },
            { name = "rank read", row = marked, read = { rank = 65 },
                skill = 65, skillMarked = false, cost = 100, costMarked = true },
            { name = "cost read", row = marked, read = { cost = 90 },
                skill = 50, skillMarked = true, cost = 90, costMarked = false },
        }) do
            local skill, skillMarked, cost, costMarked = Rules.Effective(row.row, row.read)
            assert.equals(row.skill, skill, row.name)
            assert.equals(row.skillMarked, skillMarked, row.name)
            assert.equals(row.cost, cost, row.name)
            assert.equals(row.costMarked, costMarked, row.name)
        end
        assert.equals("Skill 65 <amber:(+5)>", Rules.SkillText(65, false, 60, paint))
        assert.equals("Skill ~65", Rules.SkillText(65, true, 65, paint))
        assert.equals("Skill unknown", Rules.SkillText(nil, true, 65, paint))
        local function coins(copper) return copper .. "c" end
        assert.equals("~90c", Rules.CostText(90, true, coins))
        assert.equals("90c", Rules.CostText(90, false, coins))
        assert.equals("~45 Merchant's Favor", Rules.CostText(nil, false, coins, 45))
        assert.equals("~90c, ~45 Merchant's Favor", Rules.CostText(90, true, coins, 45))
        assert.equals("90c, ~45 Merchant's Favor", Rules.CostText(90, false, coins, 45))
        assert.equals("List ~90c", Rules.CostText(nil, false, coins, nil, 90))
        assert.equals("80c", Rules.CostText(80, false, coins, nil, 90))
        assert.equals("~45 Merchant's Favor", Rules.CostText(nil, false, coins, 45, 90))
        assert.equals("", Rules.CostText(nil, false, coins))
    end)

    it("gives each listed source its tooltip words", function()
        for _, row in ipairs({
            { name = "an agreed kind and a lone one", row = { tier = "agree", kinds = { "vendor" }, also = { "drop" } },
                want = { "Vendor", "Drop, one source" } },
            { name = "a one-source tier", row = { tier = "oneB", kinds = { "drop" } }, want = { "Drop, one source" } },
            { name = "a conflict", row = { tier = "conflict", kinds = { "drop", "vendor" } },
                want = { "Drop, one source", "Vendor, one source" } },
            { name = "no kind", row = { tier = "none" }, want = {} },
        }) do
            assert.same(row.want, Rules.KindLines(row.row), row.name)
        end
        for _, row in ipairs({
            { name = "not a trainer row", row = { kinds = { "vendor" } } },
            { name = "no selection", row = { kinds = { "trainer" } }, want = "No source names its trainer" },
            { name = "one selected", row = { kinds = { "trainer" }, trainers = { 2 } }, want = "Listed at 1 trainer, one source" },
            { name = "three selected", row = { kinds = { "trainer" }, trainers = { 1, 2, 3 } },
                want = "Listed at 3 trainers, one source" },
            { name = "none with a position", row = { kinds = { "trainer" }, trainers = {} },
                want = "Its listed trainers have no position" },
            { name = "teachers", row = { kinds = { "trainer" }, teachers = { STOP_A, STOP_H } },
                want = "Listed at 2 trainers, one source" },
            { name = "no teacher with a position", row = { kinds = { "trainer" }, teachers = {} },
                want = "Its listed trainers have no position" },
        }) do
            assert.equals(row.want, Rules.TrainerNote(row.row), row.name)
        end
    end)

    it("accepts exactly the data the script writes", function()
        local whole = { spell = 1, tier = "agree" }
        local optional = {
            spell = 1, skill = 2, exact = true, several = true, oneSkill = true, creates = 3, item = 4,
            kinds = { "vendor" }, also = { "drop" }, cost = 5, favor = 45, listPrice = 90, vendorSide = "H", level = 6, ability = { 9 }, abilityMarked = true, rep = { 7, 5 }, repMarked = { 7 },
            trainers = {}, teachers = { STOP_A }, vendors = { STOP_A }, quests = { { 8, "A" } }, tier = "item",
        }
        for _, row in ipairs({
            { name = "whole", data = { trainers = { STOP_A }, rows = { whole } }, want = true },
            { name = "every optional field", data = { trainers = {}, rows = { optional } }, want = true },
            { name = "a trainer place in range",
                data = { trainers = { STOP_A }, rows = { { spell = 1, tier = "agree", trainers = { 1 } } } }, want = true },
            { name = "a vendor with a price", data = { trainers = {}, rows = { { spell = 1, tier = "agree",
                vendors = { { 1, 2, 3, "N", "Listed vendor", false, "A", 90 } } } } }, want = true },
            { name = "empty", data = { trainers = {}, rows = {} }, want = true },
            { name = "not a table", data = "x", want = false },
            { name = "no rows", data = { trainers = {} }, want = false },
            { name = "no trainers", data = { rows = {} }, want = false },
            { name = "a bad trainer", data = { trainers = { { 1 } }, rows = {} }, want = false },
            { name = "a trainer with a price that is no number",
                data = { trainers = { { 1, 2, 3, "N", "Listed trainer", false, "A", "x" } }, rows = {} }, want = false },
            { name = "a trainer and a teacher with a price",
                data = { trainers = { { 1, 2, 3, "N", "Listed trainer", false, "A", 90 } }, rows = { { spell = 1, tier = "agree",
                    teachers = { { 1, 2, 3, "N", "Listed teacher", false, "A", 90 } } } } }, want = true },
            { name = "no spell", data = { trainers = {}, rows = { { tier = "agree" } } }, want = false },
            { name = "no tier", data = { trainers = {}, rows = { { spell = 1 } } }, want = false },
            { name = "an unknown tier", data = { trainers = {}, rows = { { spell = 1, tier = "verified" } } }, want = false },
        }) do
            assert.equals(row.want, Rules.DataValid(row.data), row.name)
        end
        for _, bad in ipairs({
            { key = "skill", value = "x" }, { key = "exact", value = 1 }, { key = "several", value = 1 },
            { key = "oneSkill", value = 1 }, { key = "creates", value = "x" }, { key = "item", value = "x" },
            { key = "kinds", value = { 1 } }, { key = "kinds", value = "vendor" }, { key = "also", value = { 1 } },
            { key = "cost", value = "x" }, { key = "level", value = "x" }, { key = "rep", value = { "x" } },
            { key = "rep", value = { 7 } }, { key = "rep", value = { 7, 5, 8 } }, { key = "rep", value = {} },
            { key = "repMarked", value = { 7 } }, { key = "trainers", value = { 1 } }, { key = "trainers", value = { "x" } },
            { key = "vendors", value = { { 1 } } }, { key = "teachers", value = { { 1 } } },
            { key = "ability", value = 9 }, { key = "ability", value = { "x" } }, { key = "ability", value = {} },
            { key = "abilityMarked", value = true }, { key = "abilityMarked", value = 1 },
            { key = "favor", value = "x" }, { key = "favor", value = 0 },
            { key = "listPrice", value = "x" }, { key = "listPrice", value = 0 },
            { key = "vendorSide", value = 1 }, { key = "vendorSide", value = "AH" },
            { key = "vendors", value = { { 1, 2, 3, "N", "Listed vendor", false, "A", "x" } } },
            { key = "vendors", value = { { 1, 2, 3, "N", "Listed vendor", false, "A", 0 } } },
            { key = "teachers", value = { { 1, 2, 3, "N", "Listed teacher", false, "A", "x" } } },
            { key = "teachers", value = { { 1, 2, 3, "N", "Listed teacher", false, "A", 0 } } },
            { key = "quests", value = { { "x", "A" } } }, { key = "quests", value = { { 8, 1 } } },
        }) do
            local row = { spell = 1, tier = "agree", [bad.key] = bad.value }
            assert.is_false(Rules.DataValid({ trainers = {}, rows = { row } }), bad.key)
        end
        assert.is_false(Rules.DataValid({ trainers = {}, rows = { { spell = 1, tier = "agree", ability = { 9 }, abilityMarked = 1 } } }))
        for _, row in ipairs({
            { name = "a hole between reputation pairs", fields = { rep = { 7, nil, 8, 5 } } },
            { name = "a hole first in reputation", fields = { rep = { nil, 5, 7, 5 } } },
            { name = "a hole in the marked factions", fields = { rep = { 7, 5, 8, 5 }, repMarked = { 7, nil, 8 } } },
            { name = "a hole in the required spells", fields = { ability = { 9, nil, 10 } } },
            { name = "a hole in the kinds", fields = { kinds = { "vendor", nil, "drop" } } },
            { name = "a hole in the one-source kinds", fields = { also = { "vendor", nil, "drop" } } },
            { name = "a hole in the trainer places", fields = { trainers = { 1, nil, 1 } } },
            { name = "a hole in the teachers", fields = { teachers = { STOP_A, nil, STOP_A } } },
            { name = "a hole in the vendors", fields = { vendors = { STOP_A, nil, STOP_A } } },
            { name = "a hole in the quests", fields = { quests = { { 8, "A" }, nil, { 8, "A" } } } },
            { name = "a hole in the rows", data = { trainers = {}, rows = { whole, nil, whole } } },
            { name = "a hole first in the rows", data = { trainers = {}, rows = { nil, whole } } },
            { name = "a hole in the profession's trainers", data = { trainers = { STOP_A, nil, STOP_A }, rows = {} } },
        }) do
            local data = row.data
            if not data then
                local holed = { spell = 1, tier = "agree" }
                for key, value in pairs(row.fields) do holed[key] = value end
                data = { trainers = { STOP_A }, rows = { holed } }
            end
            assert.is_false(Rules.DataValid(data), row.name)
        end
    end)

    it("lets a table that waited on combat build only while the tab is on, and leaves other tables alone", function()
        for _, row in ipairs({
            { name = "all on", active = true, setting = true, want = true },
            { name = "setting off", active = true, setting = false, want = false },
            { name = "setting unread", active = true, want = false },
            { name = "module off", active = false, setting = true, want = false },
            { name = "gamepad interface", active = true, setting = true, gamepad = true, want = false },
        }) do
            assert.equals(row.want, Rules.TabOn(row.active, row.setting, row.gamepad), row.name)
        end
        for _, row in ipairs({
            { name = "a recipe table, tab on", source = "RecipesProf171", on = true, want = true },
            { name = "a recipe table, tab off", source = "RecipesProf171", on = false, want = false },
            { name = "the class table, tab off", source = "TrainingClass1", on = false, want = true },
            { name = "the route table, tab off", source = "TrainingRoute", on = false, want = true },
            { name = "the route table, tab on", source = "TrainingRoute", on = true, want = true },
            { name = "the prefix only counts at the start", source = "xRecipesProf171", on = false, want = true },
        }) do
            assert.equals(row.want, Rules.BuildAllowed(row.source, row.on), row.name)
        end
    end)

    it("reads a profession trainer in any service order, and refuses what is not a read", function()
        local rows = { { spell = 1 }, { spell = 2 }, { spell = 3 }, { spell = 4 } }
        local names = { "Twin", "Twin", "Solo" }
        local function nameOf(id) return names[id] end
        for _, row in ipairs({
            { name = "rank and cost", services = { { name = "Solo", kind = "available", cost = 90 } },
                reqs = { { rank = 65 } }, changed = true, want = { [3] = { rank = 65, cost = 90 } } },
            { name = "same-name rows all take it", services = { { name = "Twin", kind = "unavailable", cost = 10 } },
                reqs = { { rank = 5 } }, changed = true,
                want = { [1] = { rank = 5, cost = 10 }, [2] = { rank = 5, cost = 10 } } },
            { name = "any order", services = {
                    { name = "Other", kind = "available", cost = 1 },
                    { name = "Solo", kind = "available", cost = 90 },
                    { name = "Twin", kind = "available", cost = 10 },
                }, reqs = { {}, { rank = 65 }, { rank = 5 } }, changed = true,
                want = {
                    [1] = { rank = 5, cost = 10 }, [2] = { rank = 5, cost = 10 }, [3] = { rank = 65, cost = 90 },
                } },
            { name = "a used service", services = { { name = "Solo", kind = "used", cost = 90 } },
                reqs = { { rank = 65 } }, changed = false, want = {} },
            { name = "a header", services = { { name = "Solo", kind = "header" } },
                reqs = { {} }, changed = false, want = {} },
            { name = "a cost of 0 keeps the rank", services = { { name = "Solo", kind = "available", cost = 0 } },
                reqs = { { rank = 65 } }, changed = true, want = { [3] = { rank = 65 } } },
            { name = "no rank and no cost", services = { { name = "Solo", kind = "available" } },
                reqs = { {} }, changed = false, want = {} },
            { name = "a read of 0 keeps an earlier read", services = { { name = "Solo", kind = "available", cost = 0 } },
                reqs = { { rank = 0 } }, before = { [3] = { rank = 65, cost = 90 } }, changed = false,
                want = { [3] = { rank = 65, cost = 90 } } },
            { name = "a missing cost keeps the earlier cost", services = { { name = "Solo", kind = "available" } },
                reqs = { { rank = 70 } }, before = { [3] = { rank = 65, cost = 90 } }, changed = true,
                want = { [3] = { rank = 70, cost = 90 } } },
            { name = "unchanged", services = { { name = "Solo", kind = "available", cost = 90 } },
                reqs = { { rank = 65 } }, before = { [3] = { rank = 65, cost = 90 } }, changed = false,
                want = { [3] = { rank = 65, cost = 90 } } },
        }) do
            local reads = row.before or {}
            assert.equals(row.changed, Rules.ApplyReads(row.services, row.reqs, rows, nameOf, reads), row.name)
            assert.same(row.want, reads, row.name)
        end
        local byName = { Mining = 186 }
        assert.equals(186, Rules.TrainerSkill({ {}, { skill = "Other" }, { skill = "Mining" } }, byName))
        assert.equals(186, Rules.TrainerSkill({ { skill = "Mining" }, {} }, byName))
        assert.is_nil(Rules.TrainerSkill({ {}, { skill = "Other" } }, byName))
    end)
end)

describe("Recipe tab defaults", function()
    it("turns the tab on and the unconfirmed rows off, on a baseline load only", function()
        local retail = helpers.loadModule("Core/Defaults.lua")
        assert.is_nil(retail:GetDefaultDB().profile.WhatsTraining)
        local db = helpers.loadModule("Core/Defaults.lua", { BASELINE_LOAD = true }):GetDefaultDB().profile.WhatsTraining
        assert.is_true(db.RecipesTab)
        assert.is_false(db.ShowUnconfirmed)
    end)
end)

local Derive = dofile("dev/scripts/_training_derive.lua")
local CSV = dofile("dev/scripts/_db2_csv.lua")

local function recipeClient(spec)
    local effects, links, sparse, items, abilities, factions = {}, {}, {}, {}, {}, {}
    for index, teach in ipairs(spec.teach or {}) do
        effects[#effects + 1] = { ID = tostring(index), TriggerType = "6", SpellID = tostring(teach[1]) }
        links[#links + 1] = { ItemID = tostring(teach[2]), ItemEffectID = tostring(index) }
    end
    effects[#effects + 1] = { ID = "900", TriggerType = "0", SpellID = "5" }
    links[#links + 1] = { ItemID = "770", ItemEffectID = "900" }
    for _, item in ipairs(spec.sparse or {}) do
        sparse[#sparse + 1] = {
            ID = tostring(item.id), RequiredSkillRank = tostring(item.rank or 0), RequiredLevel = tostring(item.level or 0),
            MinFactionID = tostring(item.faction or 0), MinReputation = tostring(item.rep or 0),
            RequiredAbility = tostring(item.ability or 0), BuyPrice = tostring(item.price or 0),
        }
    end
    for _, id in ipairs(spec.items or {}) do items[#items + 1] = { ID = tostring(id) } end
    for _, row in ipairs(spec.abilities or {}) do
        abilities[#abilities + 1] = { Spell = tostring(row[1]), SkillLine = tostring(row[2]), AcquireMethod = tostring(row[3]) }
    end
    for _, id in ipairs(spec.factions or {}) do factions[#factions + 1] = { ID = tostring(id) } end
    return Derive.RecipeClient({
        SpellEffect = {
            { SpellID = "5", Effect = "24", EffectItemType = "55" },
            { SpellID = "5", Effect = "24", EffectItemType = "54" },
            { SpellID = "6", Effect = "3", EffectItemType = "66" },
        },
        ItemEffect = effects, ItemXItemEffect = links, ItemSparse = sparse, Item = items,
        SkillLineAbility = abilities, Faction = factions,
    }, CSV.num)
end

describe("Recipe data rules", function()
    it("gives each row its tier, first match first", function()
        local linked = { teach = { { 5, 50 } } }
        local listed = { teach = { { 5, 50 } }, sparse = { { id = 50 } } }
        for _, row in ipairs({
            { name = "a held duplicate over an agreement", held = "duplicate",
                a = { source = "vendor" }, b = { source = { "vendor" } }, tier = "duplicate", kinds = { "vendor" } },
            { name = "a held seasonal over an absent item", held = "seasonal", client = linked, tier = "seasonal" },
            { name = "no kind shared", a = { source = "vendor" }, b = { source = { "drop" } },
                tier = "conflict", kinds = { "drop", "vendor" } },
            { name = "a shared kind", a = { source = "vendor" }, b = { source = { "drop", "vendor" } },
                tier = "agree", kinds = { "vendor" }, also = { "drop" } },
            { name = "teacher reads as trainer", a = { source = "teacher" }, b = { source = { "trainer" } },
                tier = "agree", kinds = { "trainer" } },
            { name = "a void kind does not count", a = { source = "vendor", recipe = 99 }, b = { source = { "drop" } },
                tier = "oneB", kinds = { "drop" } },
            { name = "A blank", a = { source = "unknown" }, b = { source = { "drop" } }, tier = "oneB", kinds = { "drop" } },
            { name = "a B cost reads as trainer", b = { cost = 50 }, tier = "oneB", kinds = { "trainer" } },
            { name = "B auto-learned", b = { autoLearned = true }, tier = "oneB", kinds = { "auto" } },
            { name = "A with a B row", a = { source = "vendor" }, b = {}, tier = "oneA", kinds = { "vendor" } },
            { name = "A with no B row", a = { source = "vendor" }, tier = "onlyA", kinds = { "vendor" } },
            { name = "A's quests read as a quest", a = { source = "unknown", quests = { { id = 1 } } },
                tier = "onlyA", kinds = { "quest" } },
            { name = "method 1", client = { abilities = { { 5, 171, 1 } } }, tier = "auto" },
            { name = "method 3 over an item",
                client = { abilities = { { 5, 171, 3 } }, teach = { { 5, 50 } }, sparse = { { id = 50 } } }, tier = "auto" },
            { name = "method 2 is no hint", client = { abilities = { { 5, 171, 2 } } }, tier = "none" },
            { name = "method 1 on another profession", client = { abilities = { { 5, 164, 1 } } }, tier = "none" },
            { name = "an item in the client", client = listed, tier = "item", item = 50 },
            { name = "an item absent", client = linked, tier = "absent", item = 50 },
            { name = "nothing", tier = "none" },
        }) do
            local a, b = row.a, row.b
            if a then a.spell = 5 end
            if b then b.spell = 5 end
            local out = Derive.RecipeRow(171, 5, a, b, recipeClient(row.client or {}), row.held)
            assert.equals(row.tier, out.tier, row.name)
            assert.same(row.kinds, out.kinds, row.name)
            assert.same(row.also, out.also, row.name)
            if row.item then assert.equals(row.item, out.item, row.name) end
        end
    end)

    it("finds the required skill by the first path that holds", function()
        local oneItem = { teach = { { 5, 50 } }, sparse = { { id = 50, rank = 150 } } }
        local twoItems = { teach = { { 5, 50 }, { 5, 51 } }, sparse = { { id = 51, rank = 125 }, { id = 50, rank = 150 } } }
        local noRank = { teach = { { 5, 50 } }, sparse = { { id = 50 } } }
        for _, row in ipairs({
            { name = "an item's rank over both", client = oneItem, a = { skill = 175 }, b = { skill = 175 },
                skill = 150, exact = true },
            { name = "several items, the lowest, either order", client = twoItems, skill = 125, exact = true, several = true },
            { name = "a rank of 0 is no rank", client = noRank, a = { skill = 40 }, b = { skill = 40 }, skill = 40 },
            { name = "trainer path, B over A and over an item", client = oneItem,
                a = { skill = 90, source = "trainer" }, b = { skill = 65, source = { "trainer" } }, skill = 65 },
            { name = "trainer path, A alone", a = { skill = 90, source = "trainer" }, b = {}, skill = 90 },
            { name = "no path, agreeing", a = { skill = 40 }, b = { skill = 40 }, skill = 40 },
            { name = "no path, one source", a = { skill = 40 }, skill = 40, oneSkill = true },
            { name = "no path, the other source", b = { skill = 40 }, skill = 40, oneSkill = true },
            { name = "no path, differing", a = { skill = 40 }, b = { skill = 50 } },
            { name = "nothing" },
        }) do
            local a, b = row.a, row.b
            if a then a.spell = 5 end
            if b then b.spell = 5 end
            local out = Derive.RecipeRow(171, 5, a, b, recipeClient(row.client or {}))
            assert.equals(row.skill, out.skill, row.name)
            assert.equals(row.exact, out.exact, row.name)
            assert.equals(row.several, out.several, row.name)
            assert.equals(row.oneSkill, out.oneSkill, row.name)
        end
    end)

    it("takes cost, created item, level, reputation, stops and quests by source order", function()
        local client = recipeClient({
            teach = { { 5, 50 }, { 5, 51 } }, factions = { 7, 8 },
            sparse = { { id = 50, level = 20, faction = 7, rep = 4 }, { id = 51, level = 10, faction = 9, rep = 4 } },
        })
        for _, row in ipairs({
            { name = "B's cost first", a = { cost = 90 }, b = { cost = 50 }, cost = 50 },
            { name = "A's cost", a = { cost = 90 }, b = {}, cost = 90 },
            { name = "a cost of 0 is no cost", a = { cost = 0 }, b = { cost = 0 } },
            { name = "a void row's cost does not count", a = { cost = 90, recipe = 99 } },
        }) do
            row.a.spell = 5
            if row.b then row.b.spell = 5 end
            assert.equals(row.cost, Derive.RecipeRow(171, 5, row.a, row.b, client).cost, row.name)
        end

        local out = Derive.RecipeRow(171, 5, {
            spell = 5, source = "vendor", vendors = {
                { 1, "Ann", "A", 1457, 58.4, 14.4, 100 },
                { 2, "Bo", "-", 2482, 58.8, 41.8, 100 },
                { 3, "Cy", "H", nil, 1, 2, 100 },
            }, quests = { { id = 11, side = "H" } },
        }, { spell = 5, creates = 99, reputation = { 7, 6, "ns.L.FACTION_7", 8, 5, "ns.L.FACTION_8" },
            quests = { { id = 12, faction = "Alliance" }, { id = 13 } },
        }, client)
        assert.equals(54, out.creates)
        assert.equals(10, out.level)
        assert.same({ 7, 6, 8, 5 }, out.rep)
        assert.same({ 7, 8 }, out.repMarked)
        assert.same({
            { 1457, 58.4, 14.4, "Ann", "Listed vendor", false, "A", 100 },
            { 2482, 58.8, 41.8, "Bo", "Listed vendor", false, "AH", 100 },
        }, out.vendors)
        assert.is_nil(out.cost)

        local priced = Derive.RecipeRow(171, 5, {
            spell = 5, source = "vendor", vendors = {
                { 1, "None", "A", 1457, 1, 2 },
                { 2, "Zero", "A", 1457, 1, 2, 0 },
                { 3, "Word", "A", 1457, 1, 2, "x" },
            },
        }, nil, recipeClient({}))
        assert.same({
            { 1457, 1, 2, "None", "Listed vendor", false, "A" },
            { 1457, 1, 2, "Zero", "Listed vendor", false, "A" },
            { 1457, 1, 2, "Word", "Listed vendor", false, "A" },
        }, priced.vendors)

        for _, row in ipairs({
            { name = "B's Favor", b = { spell = 5, merchantFavor = 45 }, want = 45 },
            { name = "a Favor of 0 is none", b = { spell = 5, merchantFavor = 0 } },
            { name = "a Favor that is no number", b = { spell = 5, merchantFavor = "x" } },
            { name = "no B row" },
        }) do
            assert.equals(row.want, Derive.RecipeRow(171, 5, nil, row.b, recipeClient({})).favor, row.name)
        end

        local oneTeach, twoTeach = { { 5, 50 } }, { { 5, 50 }, { 5, 51 } }
        local vendorA = { spell = 5, source = "vendor" }
        for _, row in ipairs({
            { name = "one item", a = vendorA, teach = oneTeach, sparse = { { id = 50, price = 4000 } }, want = 4000 },
            { name = "the lowest of two", a = vendorA, teach = twoTeach,
                sparse = { { id = 50, price = 300 }, { id = 51, price = 200 } }, want = 200 },
            { name = "in the other order", a = vendorA, teach = twoTeach,
                sparse = { { id = 50, price = 200 }, { id = 51, price = 300 } }, want = 200 },
            { name = "a price of 0 beside a price", a = vendorA, teach = twoTeach,
                sparse = { { id = 50 }, { id = 51, price = 300 } }, want = 300 },
            { name = "a price of 0", a = vendorA, teach = oneTeach, sparse = { { id = 50 } } },
            { name = "the item absent from the table", a = vendorA, teach = oneTeach },
            { name = "no vendor kind", a = { spell = 5, source = "drop" }, teach = oneTeach, sparse = { { id = 50, price = 4000 } } },
            { name = "a void vendor kind", a = { spell = 5, source = "vendor", recipe = 99 }, teach = oneTeach,
                sparse = { { id = 50, price = 4000 } } },
            { name = "a vendor kind from the second table", b = { spell = 5, source = { "vendor" } }, teach = oneTeach,
                sparse = { { id = 50, price = 4000 } }, want = 4000 },
            { name = "a vendor kind one source names", a = { spell = 5, source = "trainer" },
                b = { spell = 5, source = { "trainer", "vendor" } }, teach = oneTeach, sparse = { { id = 50, price = 4000 } }, want = 4000 },
            { name = "Favor instead", b = { spell = 5, source = { "vendor" }, merchantFavor = 45 }, teach = oneTeach,
                sparse = { { id = 50, price = 1625 } } },
        }) do
            local priceOut = Derive.RecipeRow(171, 5, row.a, row.b, recipeClient({ teach = row.teach, sparse = row.sparse }))
            assert.equals(row.want, priceOut.listPrice, row.name)
        end

        for _, row in ipairs({
            { name = "one faction", b = { { faction = "Horde" }, { faction = "Horde" } }, want = "H" },
            { name = "the other faction", b = { { faction = "Alliance" } }, want = "A" },
            { name = "both, in either order", b = { { faction = "Horde" }, { faction = "Alliance" } } },
            { name = "both, the other order", b = { { faction = "Alliance" }, { faction = "Horde" } } },
            { name = "one with no faction", b = { { faction = "Horde" }, {} } },
            { name = "none listed", b = {} },
        }) do
            local sideOut = Derive.RecipeRow(171, 5, nil, { spell = 5, source = { "vendor" }, vendors = row.b }, recipeClient({}))
            assert.equals(row.want, sideOut.vendorSide, row.name)
        end
        local placed = Derive.RecipeRow(171, 5, { spell = 5, source = "vendor", vendors = { { 1, "Ann", "A", 1457, 1, 2 } } },
            { spell = 5, source = { "vendor" }, vendors = { { faction = "Horde" } } }, recipeClient({}))
        assert.is_nil(placed.vendorSide)
        local notSold = Derive.RecipeRow(171, 5, nil, { spell = 5, source = { "drop" }, vendors = { { faction = "Horde" } } }, recipeClient({}))
        assert.is_nil(notSold.vendorSide)
        assert.same({ { 12, "A" }, { 13, "AH" } }, out.quests)

        local aOnly = Derive.RecipeRow(171, 5, { spell = 5, item = 4, source = "quest", quests = { { id = 11, side = "H" } } }, nil,
            recipeClient({ teach = { { 6, 60 } } }))
        assert.same({ { 11, "H" } }, aOnly.quests)

        local clientRep = Derive.RecipeRow(171, 5, nil, nil, client)
        assert.same({ 7, 5 }, clientRep.rep)
        assert.is_nil(clientRep.repMarked)

        local clientAgrees = Derive.RecipeRow(171, 5, nil, { spell = 5, reputation = { 7, 5, "ns.L.FACTION_7" } }, client)
        assert.same({ 7, 5 }, clientAgrees.rep)
        assert.is_nil(clientAgrees.repMarked)

        for _, row in ipairs({
            { name = "one item", sparse = { { id = 50, ability = 9 } }, teach = { { 5, 50 } }, want = { 9 } },
            { name = "two items, either order", sparse = { { id = 50, ability = 9 }, { id = 51, ability = 8 } },
                teach = { { 5, 50 }, { 5, 51 } }, want = { 8, 9 } },
            { name = "two items, the other order", sparse = { { id = 50, ability = 8 }, { id = 51, ability = 9 } },
                teach = { { 5, 50 }, { 5, 51 } }, want = { 8, 9 } },
            { name = "the same spell twice", sparse = { { id = 50, ability = 9 }, { id = 51, ability = 9 } },
                teach = { { 5, 50 }, { 5, 51 } }, want = { 9 } },
            { name = "an item with none is a way without", sparse = { { id = 50, ability = 9 }, { id = 51 } },
                teach = { { 5, 50 }, { 5, 51 } } },
            { name = "that item first", sparse = { { id = 50 }, { id = 51, ability = 9 } }, teach = { { 5, 50 }, { 5, 51 } } },
            { name = "no item in the client", teach = { { 5, 50 } } },
            { name = "no item, the first table's specialization", a = { source = "trainer", spec = 20 }, want = { 20 },
                marked = true },
            { name = "the client's requirement over the first table's", a = { source = "trainer", spec = 20 },
                sparse = { { id = 50, ability = 9 } }, teach = { { 5, 50 } }, want = { 9 } },
            { name = "an item with none over the first table's", a = { source = "trainer", spec = 20 },
                sparse = { { id = 50 } }, teach = { { 5, 50 } } },
            { name = "a void row's specialization", a = { source = "trainer", spec = 20, recipe = 99 } },
        }) do
            if row.a then row.a.spell = 5 end
            local abilityClient = recipeClient({ teach = row.teach, sparse = row.sparse })
            local abilityOut = Derive.RecipeRow(171, 5, row.a, nil, abilityClient)
            assert.same(row.want, abilityOut.ability, row.name)
            assert.equals(row.marked, abilityOut.abilityMarked, row.name)
        end

        for _, row in ipairs({
            { name = "one item", teach = oneTeach, sparse = { { id = 50, level = 20 } }, want = 20 },
            { name = "the lower of two", teach = twoTeach,
                sparse = { { id = 50, level = 20 }, { id = 51, level = 10 } }, want = 10 },
            { name = "the lower of two, the other order", teach = twoTeach,
                sparse = { { id = 50, level = 10 }, { id = 51, level = 20 } }, want = 10 },
            { name = "an item with no level is a way without", teach = twoTeach,
                sparse = { { id = 50, level = 20 }, { id = 51 } } },
            { name = "that item first", teach = twoTeach, sparse = { { id = 50 }, { id = 51, level = 20 } } },
        }) do
            local levelClient = recipeClient({ teach = row.teach, sparse = row.sparse })
            assert.equals(row.want, Derive.RecipeRow(171, 5, nil, nil, levelClient).level, row.name)
        end

        local otherFaction = { spell = 5, reputation = { 8, 5, "ns.L.FACTION_8" } }
        local function wordFor7(standing) return { spell = 5, reputation = { 7, standing, "ns.L.FACTION_7" } } end
        for _, row in ipairs({
            { name = "the lower standing of two items",
                sparse = { { id = 50, faction = 7, rep = 5 }, { id = 51, faction = 7, rep = 3 } }, want = { 7, 4 } },
            { name = "the lower standing, the other order",
                sparse = { { id = 50, faction = 7, rep = 3 }, { id = 51, faction = 7, rep = 5 } }, want = { 7, 4 } },
            { name = "two factions are two ways",
                sparse = { { id = 50, faction = 8, rep = 3 }, { id = 51, faction = 7, rep = 3 } }, want = { 7, 4, 8, 4 } },
            { name = "an item with no faction is a way without",
                sparse = { { id = 50, faction = 7, rep = 5 }, { id = 51 } } },
            { name = "that item first, for a faction", sparse = { { id = 50 }, { id = 51, faction = 7, rep = 5 } } },
            { name = "a faction only the second table names still adds", b = otherFaction,
                sparse = { { id = 50, faction = 7, rep = 5 }, { id = 51 } }, want = { 8, 5 }, marked = { 8 } },
            { name = "the second table's word above the easiest item gives way", b = wordFor7(6),
                sparse = { { id = 50, faction = 7, rep = 5 }, { id = 51, faction = 7, rep = 3 } }, want = { 7, 4 } },
            { name = "that word, the other order", b = wordFor7(6),
                sparse = { { id = 50, faction = 7, rep = 3 }, { id = 51, faction = 7, rep = 5 } }, want = { 7, 4 } },
            { name = "a word below the easiest item stands", b = wordFor7(3),
                sparse = { { id = 50, faction = 7, rep = 5 }, { id = 51, faction = 7, rep = 3 } }, want = { 7, 3 }, marked = { 7 } },
            { name = "a word on items that agree stands", b = wordFor7(8),
                sparse = { { id = 50, faction = 7, rep = 5 }, { id = 51, faction = 7, rep = 5 } }, want = { 7, 8 }, marked = { 7 } },
        }) do
            local repClient = recipeClient({ teach = twoTeach, factions = { 7, 8 }, sparse = row.sparse })
            local repOut = Derive.RecipeRow(171, 5, nil, row.b, repClient)
            assert.same(row.want, repOut.rep, row.name)
            assert.same(row.marked, repOut.repMarked, row.name)
        end

        local void = Derive.RecipeRow(171, 5, {
            spell = 5, source = "vendor", recipe = 99, vendors = { { 1, "Ann", "A", 1457, 58.4, 14.4, 100 } },
            quests = { { id = 11 } },
        }, nil, recipeClient({}))
        assert.is_nil(void.vendors)
        assert.is_nil(void.quests)
        local voidSkill = Derive.RecipeRow(171, 5, { spell = 5, skill = 40, recipe = 99 }, nil, recipeClient({}))
        assert.equals(40, voidSkill.skill)
        assert.is_nil(voidSkill.exact)
    end)

    it("builds one profession's rows, reports what does not fit, and writes a source that passes the data check", function()
        local holds = {
            duplicate = { [171] = { 3, 500 } }, seasonal = { [171] = { 4 } }, notRecipe = { 6 },
        }
        local client = recipeClient({
            abilities = { { 1, 171, 0 }, { 3, 171, 0 }, { 4, 171, 0 }, { 5, 171, 0 } },
            teach = { { 2, 50 }, { 8, 80 } }, items = { 50 },
        })
        local rows, report = Derive.RecipeRows(171, {
            recipes = {
                { spell = 1, skill = 20, source = "trainer", cost = 5 },
                { spell = 3, skill = 10, source = "vendor" },
                { spell = 6, skill = 1, source = "trainer" },
            },
        }, {
            { spell = 5, skill = 90, source = { "drop" } },
            { spell = 4, skill = 40, source = { "drop" } },
            { spell = 2 },
            { spell = 7, skill = 50, rank = "Journeyman", source = { "trainer" } },
            { spell = 8, skill = 60 },
        }, client, holds)
        local ids = {}
        for index, row in ipairs(rows) do ids[index] = row.spell end
        assert.same({ 3, 1, 4, 8, 5, 2 }, ids)
        assert.same({ 500 }, report.heldMissing)
        assert.same({ 2, 8 }, report.noSkillLine)
        assert.equals(1, report.tiers.duplicate)
        assert.equals(1, report.tiers.seasonal)
        assert.equals(2, report.tiers.absent)
        assert.equals(1, report.absentInItem)

        assert.same({}, (Derive.RecipeRows(182, nil, nil, recipeClient({}), { duplicate = {}, seasonal = {} })))

        local trainers = Derive.RecipeTrainers({
            trainers = { { 1, "Ann", "AH", 1416, 17.2, 61 }, { 2, "Bo", "H", nil, 1, 2 } },
        })
        assert.same({ { 1416, 17.2, 61, "Ann", "Listed trainer", false, "AH" } }, trainers)
        assert.same({}, (Derive.RecipeTrainers(nil)))

        assert.same({}, (Derive.RecipeTrainers({ trainers = { { 4, "Di", "A", 0, 5, 6 } } })))

        local stops, place = Derive.RecipeTrainers({ trainers = {
            { 1, "Ann", "AH", 1416, 17.2, 61 }, { 2, "Bo", "H", nil, 1, 2 }, { 3, "Cy", "A", 1453, 5, 6 },
        } })
        for _, row in ipairs({
            { name = "a selection, renumbered past a stop with no position", a = { source = "trainer", t = { 3, 2, 9 } }, want = { 2 } },
            { name = "a selection with no position left", a = { source = "trainer", t = { 2 } }, want = {} },
            { name = "no selection", a = { source = "trainer" } },
            { name = "a selection on a row that is no trainer's", a = { source = "vendor", t = { 3 } } },
            { name = "a void row", a = { source = "trainer", t = { 3 }, recipe = 99 } },
        }) do
            row.a.spell = 5
            assert.same(row.want, Derive.RecipeRow(171, 5, row.a, nil, recipeClient({}), nil, { place = place }).trainers, row.name)
        end
        local picked = Derive.RecipeRow(171, 5, { spell = 5, source = "trainer", t = { 3 } }, nil, recipeClient({}), nil,
            { place = place })
        local pickedData = assert(loadstring(table.concat(Derive.RecipeSource(stops, { picked }, "1.2.3"), "\n")))()
        assert.same({ 2 }, pickedData.rows[1].trainers)
        assert.is_true(Rules.DataValid(pickedData))
        local tableRows = Derive.RecipeRows(171, {
            trainers = { { 1, "Ann", "AH", 1416, 17.2, 61 }, { 2, "Bo", "H", nil, 1, 2 }, { 3, "Cy", "A", 1453, 5, 6 } },
            recipes = { { spell = 5, source = "trainer", t = { 3 } } },
        }, nil, recipeClient({}), { duplicate = {}, seasonal = {} })
        assert.same({ 2 }, tableRows[1].trainers)

        local ED = { 7, "Ed", "H", 1454, 79.4, 23.4 }
        local inline = {
            trainers = { { 1, "Ann", "AH", 1416, 17.2, 61 } },
            recipes = {
                { spell = 5, source = "trainer", t = { { 1, "Ann", "AH", 1416, 17.2, 61 }, ED, { 8, "Fy", "A", nil, 1, 2 } } },
                { spell = 6, source = "trainer", t = { ED } },
                { spell = 9, source = "trainer", t = { 1, ED } },
            },
        }
        local inlineStops = Derive.RecipeTrainers(inline)
        assert.same({
            { 1416, 17.2, 61, "Ann", "Listed trainer", false, "AH" },
            { 1454, 79.4, 23.4, "Ed", "Listed trainer", false, "H" },
        }, inlineStops)
        local inlineRows = Derive.RecipeRows(171, inline, nil, recipeClient({}), { duplicate = {}, seasonal = {} })
        for index, want in ipairs({ { 1, 2 }, { 2 }, { 1, 2 } }) do
            assert.same(want, inlineRows[index].trainers, inlineRows[index].spell)
        end
        local inlineData = assert(loadstring(table.concat(Derive.RecipeSource(inlineStops, inlineRows, "1.2.3"), "\n")))()
        assert.is_true(Rules.DataValid(inlineData))

        local specRow = Derive.RecipeRow(171, 5, { spell = 5, source = "trainer", spec = 20 }, nil, recipeClient({}))
        local specData = assert(loadstring(table.concat(Derive.RecipeSource({}, { specRow }, "1.2.3"), "\n")))()
        assert.same({ 20 }, specData.rows[1].ability)
        assert.is_true(specData.rows[1].abilityMarked)
        assert.is_true(Rules.DataValid(specData))

        local taught = Derive.RecipeRows(171, {
            trainers = { { 1, "Ann", "AH", 1416, 17.2, 61 } },
            ranks = {
                { cap = 225, vendors = { { 2, "Deb", "A", 1417, 27, 58.8, 1 } } },
                { cap = 300, teachers = { { 3, "Gus", "A", 1445, 67.6, 48.8 }, { 4, "Greg", "H", 1417, 73.4, 36.4 }, { 5, "Noa", "A", nil, 1, 2 } } },
            },
            recipes = { { spell = 5, source = "teacher", cost = 0 }, { spell = 6, source = "trainer" } },
        }, nil, recipeClient({}), { duplicate = {}, seasonal = {} })
        assert.same({
            { 1445, 67.6, 48.8, "Gus", "Listed teacher", false, "A" },
            { 1417, 73.4, 36.4, "Greg", "Listed teacher", false, "H" },
        }, taught[1].teachers)
        assert.same({ "trainer" }, taught[1].kinds)
        assert.is_nil(taught[1].trainers)
        assert.is_nil(taught[1].cost)
        assert.is_nil(taught[2].teachers)
        local taughtData = assert(loadstring(table.concat(Derive.RecipeSource({}, taught, "1.2.3"), "\n")))()
        assert.equals("Greg", taughtData.rows[1].teachers[2][4])
        assert.is_true(Rules.DataValid(taughtData))

        local noTeacher = Derive.RecipeRows(171, { recipes = { { spell = 5, source = "teacher" } } }, nil, recipeClient({}),
            { duplicate = {}, seasonal = {} })
        assert.same({}, noTeacher[1].teachers)
        local voidTeacher = Derive.RecipeRow(171, 5, { spell = 5, source = "teacher", recipe = 99 }, nil, recipeClient({}), nil,
            { teachers = { { 1445, 67.6, 48.8, "Gus", "Listed teacher", false, "A" } } })
        assert.is_nil(voidTeacher.teachers)

        local row = Derive.RecipeRow(171, 5, {
            spell = 5, skill = 40, source = "vendor", vendors = { { 1, "O'Neil", "-", 1457, 58.4, 14.4, 100 } },
            quests = { { id = 11, side = "H" } },
        }, {
            spell = 5, skill = 50, source = { "drop", "vendor" }, reputation = { 7, 5, "ns.L.FACTION_7" },
        }, recipeClient({ teach = { { 5, 50 }, { 5, 51 } }, factions = { 7 },
            sparse = { { id = 50, rank = 30, level = 5 }, { id = 51, rank = 20 } } }))
        local data = assert(loadstring(table.concat(Derive.RecipeSource(trainers, { row }, "1.2.3"), "\n")))()
        assert.equals("1.2.3", data.build)
        assert.equals(61, data.trainers[1][3])
        assert.is_true(data.rows[1].exact)
        assert.is_true(data.rows[1].several)
        assert.equals("O'Neil", data.rows[1].vendors[1][4])
        assert.equals(100, data.rows[1].vendors[1][8])
        assert.same({ 7 }, data.rows[1].repMarked)
        assert.same({ "vendor" }, data.rows[1].kinds)
        assert.same({ "drop", "quest" }, data.rows[1].also)
        assert.is_true(Rules.DataValid(data))

        local required = Derive.RecipeRow(171, 5, nil, { spell = 5, merchantFavor = 45 },
            recipeClient({ teach = { { 5, 50 } }, sparse = { { id = 50, ability = 17040 } } }))
        local listed = Derive.RecipeRow(171, 6, nil, { spell = 6, source = { "vendor" }, vendors = { { faction = "Horde" } } },
            recipeClient({ teach = { { 6, 60 } }, sparse = { { id = 60, price = 4000 } } }))
        local requiredData = assert(loadstring(table.concat(Derive.RecipeSource({}, { required, listed }, "1.2.3"), "\n")))()
        assert.same({ 17040 }, requiredData.rows[1].ability)
        assert.equals(45, requiredData.rows[1].favor)
        assert.equals(4000, requiredData.rows[2].listPrice)
        assert.equals("H", requiredData.rows[2].vendorSide)
        assert.is_true(Rules.DataValid(requiredData))

        local plain = Derive.RecipeRow(171, 5, nil, nil, recipeClient({}))
        local plainData = assert(loadstring(table.concat(Derive.RecipeSource({}, { plain }, "1.2.3"), "\n")))()
        assert.equals("none", plainData.rows[1].tier)
        assert.is_true(Rules.DataValid(plainData))
    end)
end)
