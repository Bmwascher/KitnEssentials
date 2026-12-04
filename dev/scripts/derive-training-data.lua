-- derive-training-data.lua: write KitnEssentials_Data/TrainingClass<id>.lua and
-- TrainingRoute.lua from game-data (DB2) tables saved by fetch-db2.ps1 and from
-- local Lua tables named on the command line, read only as plain text. The rules are in
-- _training_derive.lua, the text reader in _lua_text.lua, the stored form in
-- _data_source.lua.
--
-- Run from the repo root with the local Lua 5.1 interpreter:
--   lua dev/scripts/derive-training-data.lua --db2 <dir> --spells-a <file>
--       --weapons-a <file> --towns-a <file> --input-b <folder> --build <client build>
--       --out KitnEssentials_Data [--check]
-- Or, for the recipe tables alone, leaving the spell tables as they are:
--   lua dev/scripts/derive-training-data.lua --db2 <dir> --recipes-a <file>
--       --recipes-b <folder> --build <client build> --out KitnEssentials_Data [--check]
--
-- <dir> holds SpellName, SpellLevels, SkillLineAbility and ChrRaces as <Table>.csv.
-- <folder> holds one <Class>.lua per class and QuestSpells.lua. Every argument is
-- required and has no default. Each class's totals, each untrainable id an input
-- held, and each disagreement on which spells replace a rank, print for reading and
-- block nothing. --check writes nothing and exits 0 only when every file equals the
-- generated text. A refusal, a missing table or column, or an unreadable input
-- exits 1 naming its cause.
--
-- A recipes run's <dir> holds SpellEffect, Item, ItemSparse, ItemEffect,
-- ItemXItemEffect, Faction and SkillLineAbility, and its <folder> one <Profession>.lua
-- per profession. It prints tier counts, held ids no input holds and ids with no
-- skill line row, and blocks on none of them.

local _script = (arg[0] or ""):gsub("/", "\\")
local _dir = _script:match("^(.*\\)[^\\]+$") or ".\\dev\\scripts\\"
local CSV = dofile(_dir .. "_db2_csv.lua")
local Derive = dofile(_dir .. "_training_derive.lua")
local Text = dofile(_dir .. "_lua_text.lua")
local Source = dofile(_dir .. "_data_source.lua")
local Lists = dofile(_dir .. "_training_lists.lua")
local Holds = dofile(_dir .. "_recipe_holds.lua")
local FileMatches = dofile(_dir .. "_scout_spells_derive.lua").FileMatches

local GENERATED_BY = "dev/scripts/derive-training-data.lua"
local REQUIRED = { "--db2", "--spells-a", "--weapons-a", "--towns-a", "--input-b", "--build", "--out" }
local RECIPE_REQUIRED = { "--db2", "--recipes-a", "--recipes-b", "--build", "--out" }
local PROFESSIONS = {
    { 129, "FirstAid" }, { 164, "Blacksmithing" }, { 165, "Leatherworking" }, { 171, "Alchemy" },
    { 182, "Herbalism" }, { 185, "Cooking" }, { 186, "Mining" }, { 197, "Tailoring" },
    { 202, "Engineering" }, { 333, "Enchanting" }, { 356, "Fishing" }, { 393, "Skinning" },
}
local CLASSES = {
    { 1, "WARRIOR", "Warrior" }, { 2, "PALADIN", "Paladin" }, { 3, "HUNTER", "Hunter" },
    { 4, "ROGUE", "Rogue" }, { 5, "PRIEST", "Priest" }, { 7, "SHAMAN", "Shaman" },
    { 8, "MAGE", "Mage" }, { 9, "WARLOCK", "Warlock" }, { 11, "DRUID", "Druid" },
}

local function Fail(message)
    print("FAIL " .. message)
    os.exit(1)
end

local options, check = {}, false
for i, value in ipairs(arg) do
    if value == "--check" then
        check = true
    elseif value:sub(1, 2) == "--" then
        options[value] = arg[i + 1]
    end
end
for _, name in ipairs(options["--recipes-a"] and RECIPE_REQUIRED or REQUIRED) do
    if not options[name] then Fail("missing " .. name) end
end

local function ReadFile(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local text = file:read("*a")
    file:close()
    return text
end

local function ReadInputTable(path, marker)
    local text = ReadFile(path)
    if not text then Fail("cannot read " .. path) end
    local ok, data = pcall(Text.ReadTable, text, marker)
    if not ok then Fail(path .. ": " .. tostring(data)) end
    return data
end

local function LoadCsv(name, columns)
    local ok, rows = pcall(CSV.read, options["--db2"] .. "/" .. name .. ".csv", columns)
    if not ok then Fail(tostring(rows)) end
    return rows
end

local function WrappedFile(name, sourceLines)
    local ok, lines = pcall(Source.Wrap, name, GENERATED_BY, sourceLines)
    if not ok then Fail(tostring(lines)) end
    return { path = options["--out"] .. "/" .. name .. ".lua", lines = lines }
end

local function Finish(files)
    if check then
        local failed = Derive.Check(files, ReadFile, FileMatches)
        for _, path in ipairs(failed) do print("DIFFERS " .. path) end
        if #failed > 0 then os.exit(1) end
        print(("OK %d files are the derived tables"):format(#files))
        os.exit(0)
    end
    for _, file in ipairs(files) do
        local out = io.open(file.path, "wb")
        if not out then Fail("cannot write " .. file.path) end
        out:write(table.concat(file.lines, "\n"), "\n")
        out:close()
    end
    print(("wrote %d files"):format(#files))
end

local function RunRecipes()
    local client = Derive.RecipeClient({
        SpellEffect = LoadCsv("SpellEffect", { "SpellID", "Effect", "EffectItemType" }),
        ItemEffect = LoadCsv("ItemEffect", { "ID", "TriggerType", "SpellID" }),
        ItemXItemEffect = LoadCsv("ItemXItemEffect", { "ItemID", "ItemEffectID" }),
        ItemSparse = LoadCsv("ItemSparse",
            { "ID", "RequiredSkillRank", "RequiredLevel", "RequiredAbility", "MinFactionID", "MinReputation", "BuyPrice" }),
        Item = LoadCsv("Item", { "ID" }),
        SkillLineAbility = LoadCsv("SkillLineAbility", { "Spell", "SkillLine", "AcquireMethod" }),
        Faction = LoadCsv("Faction", { "ID" }),
    }, CSV.num)
    local tableA = ReadInputTable(options["--recipes-a"], "ns.RecipeData")
    local files, totals, count, absentInItem = {}, {}, 0, 0
    for _, profession in ipairs(PROFESSIONS) do
        local id, name = profession[1], profession[2]
        local rowsB = ReadInputTable(options["--recipes-b"] .. "/" .. name .. ".lua", ("ns.Recipes[%d]"):format(id))
        local ok, rows, report = pcall(Derive.RecipeRows, id, tableA[id], rowsB, client, Holds)
        if not ok then Fail(name .. ": " .. tostring(rows)) end
        print(("%-15s rows %d"):format(name, #rows))
        for _, spell in ipairs(report.heldMissing) do
            print(("%-15s held id no input holds %d"):format(name, spell))
        end
        for _, spell in ipairs(report.noSkillLine) do
            print(("%-15s no skill line row %d"):format(name, spell))
        end
        for tier, n in pairs(report.tiers) do totals[tier] = (totals[tier] or 0) + n end
        count = count + #rows
        absentInItem = absentInItem + report.absentInItem
        files[#files + 1] = WrappedFile("RecipesProf" .. id,
            Derive.RecipeSource(Derive.RecipeTrainers(tableA[id]), rows, options["--build"]))
    end
    for _, tier in ipairs(Derive.RECIPE_TIERS) do
        print(("tier %-10s %d"):format(tier, totals[tier] or 0))
    end
    print(("rows in all: %d"):format(count))
    print(("item-absent rows whose item has an Item row: %d"):format(absentInItem))
    Finish(files)
    os.exit(0)
end

if options["--recipes-a"] then RunRecipes() end

local client = Derive.Client({
    SpellName = LoadCsv("SpellName", { "ID", "Name_lang" }),
    SpellLevels = LoadCsv("SpellLevels", { "SpellID", "DifficultyID", "SpellLevel" }),
    SkillLineAbility = LoadCsv("SkillLineAbility",
        { "Spell", "ClassMask", "RaceMasks_0", "RaceMasks_1", "SupercedesSpell" }),
    ChrRaces = LoadCsv("ChrRaces", { "ID", "PlayableRaceBit" }),
}, CSV.num)

local folder = options["--input-b"]
local allQuest = ReadInputTable(folder .. "/QuestSpells.lua", "local QuestSpells")
local inputs = {
    spellsA = ReadInputTable(options["--spells-a"], "ns.TrainingData"),
    weaponsA = ReadInputTable(options["--weapons-a"], "ns.TrainingWeapons"),
    levelsB = {},
    questB = {},
}
for _, class in ipairs(CLASSES) do
    inputs.levelsB[class[1]] = ReadInputTable(folder .. "/" .. class[3] .. ".lua", "class.spellsByLevel")
    inputs.questB[class[1]] = allQuest[class[2]] or {}
end
local townsPath = options["--towns-a"]
local towns = {
    capitals = ReadInputTable(townsPath, "ns.TownCapitals"),
    npcs = ReadInputTable(townsPath, "ns.TownNPCs"),
}

local build = options["--build"]
local files, leftOutTotal = {}, 0

local function AddFile(name, sourceLines)
    files[#files + 1] = WrappedFile(name, sourceLines)
end

for _, class in ipairs(CLASSES) do
    local id = class[1]
    local ok, rows, leftOut, removed = pcall(Derive.ClassRows, id, inputs, client, Lists)
    if not ok then Fail(class[3] .. ": " .. tostring(rows)) end
    local weaponsOk, weapons, weaponsRemoved = pcall(Derive.Weapons, id, inputs, client, Lists)
    if not weaponsOk then Fail(class[3] .. ": " .. tostring(weapons)) end
    leftOutTotal = leftOutTotal + leftOut
    for _, list in ipairs({ removed, weaponsRemoved }) do
        for _, spellId in ipairs(list) do
            print(("%-8s removed untrainable %d"):format(class[3], spellId))
        end
    end
    local replaced = Derive.Replaced(id, rows, client)
    local replacedCount = 0
    for _ in pairs(replaced) do replacedCount = replacedCount + 1 end
    for _, line in ipairs(Derive.ReplacedCheck(inputs.spellsA[id], rows, replaced)) do
        print(("%-8s replaced check: %s"):format(class[3], line))
    end
    local totals = Derive.Totals(rows)
    print(("%-8s rows %d, seed %.2fg, quest %d, talent %d, maybe %d, weapons %d, replaced %d"):format(class[3],
        totals.count, totals.copper / 10000, totals.quest, totals.talent, totals.maybe, #weapons, replacedCount))
    AddFile("TrainingClass" .. id, Derive.ClassSource(rows, weapons, build, replaced))
end
print(("level rows left out by the row set: %d"):format(leftOutTotal))
AddFile("TrainingRoute", Derive.RouteSource(towns, build))

Finish(files)
