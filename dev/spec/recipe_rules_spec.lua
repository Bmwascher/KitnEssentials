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
                { spell = 7, level = row.level, rep = row.rep, ability = row.ability }, row.skill,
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
            kinds = { "vendor" }, also = { "drop" }, cost = 5, favor = 45, listPrice = 90, vendorSide = "H", level = 6, ability = { 9 }, rep = { 7, 5 }, repMarked = { 7 },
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
            { key = "favor", value = "x" }, { key = "favor", value = 0 },
            { key = "listPrice", value = "x" }, { key = "listPrice", value = 0 },
            { key = "vendorSide", value = 1 }, { key = "vendorSide", value = "AH" },
            { key = "vendors", value = { { 1, 2, 3, "N", "Listed vendor", false, "A", "x" } } },
            { key = "vendors", value = { { 1, 2, 3, "N", "Listed vendor", false, "A", 0 } } },
            { key = "quests", value = { { "x", "A" } } }, { key = "quests", value = { { 8, 1 } } },
        }) do
            local row = { spell = 1, tier = "agree", [bad.key] = bad.value }
            assert.is_false(Rules.DataValid({ trainers = {}, rows = { row } }), bad.key)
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
