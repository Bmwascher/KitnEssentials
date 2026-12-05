-- Tier 1: the pure rules behind World Highlights. Frames, events, layout and
-- secret values are tested in game.
local helpers = require("dev.spec._helpers")

local RULES_FILE = "Modules/QoL/QualityOfLife/WorldHighlightsRules.lua"

-- Records what trySet was asked to write; accept = false refuses the write.
local function writer(accept)
    local calls = {}
    return calls, function(value)
        calls[#calls + 1] = value
        return accept ~= false
    end
end

describe("World Highlights rules", function()
    local Rules

    before_each(function()
        Rules = helpers.loadModule(RULES_FILE, {}).WorldHighlightsRules
    end)

    describe("RunCVar", function()
        it("saves own and wrote on the first write, and writes nothing when the value already matches", function()
            local calls, set = writer()
            local record, pending = Rules.RunCVar(nil, "0", "3", false, set)
            assert.same({ own = "0", wrote = "3" }, record)
            assert.is_false(pending)
            assert.same({ "3" }, calls)

            calls, set = writer()
            record = Rules.RunCVar(nil, "3", "3", false, set)
            assert.is_nil(record)
            assert.same({}, calls)
        end)

        it("drops the record after a player change, leaves that value on restore and saves it on a later write", function()
            local held = { own = "0", wrote = "3" }
            local calls, set = writer()
            local record = Rules.RunCVar(held, "5", nil, false, set)
            assert.is_nil(record)
            assert.same({}, calls)

            calls, set = writer()
            record = Rules.RunCVar(held, "5", "3", false, set)
            assert.same({ own = "5", wrote = "3" }, record)
            assert.same({ "3" }, calls)
        end)

        it("restores own, keeps the record when a restore is refused, and adds nothing when a write is refused", function()
            local held = { own = "0", wrote = "3" }
            local calls, set = writer()
            local record = Rules.RunCVar(held, "3", nil, false, set)
            assert.is_nil(record)
            assert.same({ "0" }, calls)

            calls, set = writer(false)
            record = Rules.RunCVar(held, "3", nil, false, set)
            assert.same(held, record)
            assert.same({ "0" }, calls)

            calls, set = writer(false)
            record = Rules.RunCVar(nil, "0", "3", false, set)
            assert.is_nil(record)
            assert.same({ "3" }, calls)
        end)

        it("defers while locked with no write and the record intact", function()
            local held = { own = "0", wrote = "3" }
            local calls, set = writer()
            local record, pending = Rules.RunCVar(held, "3", nil, true, set)
            assert.same(held, record)
            assert.is_true(pending)
            assert.same({}, calls)
        end)

        it("makes no write and keeps no record for a CVar this client does not have", function()
            for _, case in ipairs({
                { name = "no record going in", held = nil },
                { name = "a record going in",  held = { own = "0", wrote = "3" } },
            }) do
                local calls, set = writer()
                local record, pending = Rules.RunCVar(case.held, nil, "3", false, set)
                assert.is_nil(record, case.name)
                assert.is_false(pending, case.name)
                assert.same({}, calls, case.name)
            end
        end)

        it("does not take a read-back in another numeric form for a player change", function()
            local held = { own = "30", wrote = "15" }
            local calls, set = writer()
            local record = Rules.RunCVar(held, "15.000000", "15", false, set)
            assert.same(held, record)
            assert.same({}, calls)
        end)
    end)

    describe("Same", function()
        it("treats string-equal and numerically equal values as the same", function()
            for _, case in ipairs({
                { a = "15",  b = "15.000000", same = true },
                { a = "abc", b = "abc",       same = true },
                { a = "15",  b = "30",        same = false },
                { a = "abc", b = "abd",       same = false },
                { a = nil,   b = "1",         same = false },
            }) do
                assert.equals(case.same, Rules.Same(case.a, case.b), tostring(case.a) .. " " .. tostring(case.b))
            end
        end)
    end)

    local function wanted(list, cvar)
        for _, entry in ipairs(list) do
            if entry[1] == cvar then return true, entry[2] end
        end
        return false, nil
    end

    describe("QuestList", function()
        it("asks for the flag while the sparkle switch is on and for its restore while it is off", function()
            local present, value = wanted(Rules.QuestList(true), Rules.SPARKLE_FLAG)
            assert.is_true(present)
            assert.is_not_nil(value)
            present, value = wanted(Rules.QuestList(false), Rules.SPARKLE_FLAG)
            assert.is_true(present)
            assert.is_nil(value)
        end)
    end)

    describe("ApplyList", function()
        it("asks for the interact setting only once per enable", function()
            local present = wanted(Rules.ApplyList("2", true, false), Rules.INTERACT_CVAR)
            assert.is_true(present)
            present = wanted(Rules.ApplyList("2", true, true), Rules.INTERACT_CVAR)
            assert.is_false(present)
        end)

        it("carries the quest list", function()
            local present, value = wanted(Rules.ApplyList("2", false, true), Rules.SPARKLE_FLAG)
            assert.is_true(present)
            assert.is_nil(value)
        end)

        it("carries the player's Look For Objects choice", function()
            local _, value = wanted(Rules.ApplyList("1", true, true), "SoftTargetInteractArc")
            assert.equals("1", value)
        end)
    end)

    describe("InteractOff", function()
        it("reads the keyboard's interact as off at None or Gamepad, and on at keyboard or Any", function()
            for _, case in ipairs({
                { value = "0", off = true }, { value = "1", off = true }, { value = "2", off = false },
                { value = "3", off = false }, { value = "3.000000", off = false }, { value = nil, off = false },
            }) do
                assert.equals(case.off, Rules.InteractOff(case.value), tostring(case.value))
            end
        end)
    end)

    describe("a player's change to a kept setting", function()
        local KEPT = { "SoftTargetInteractOnlyInRange", "SoftTargetIconInteract", "SoftTargetIconGameObject",
            "SoftTargetLowPriorityIcons" }

        it("sets back the icon and in-range settings to the apply's value, never Range or the interact setting", function()
            for _, cvar in ipairs(KEPT) do
                assert.equals(cvar, Rules.KeptCVar(cvar:lower()), cvar)
                local present, value = wanted(Rules.KeepList({ [cvar] = true }), cvar)
                local _, applied = wanted(Rules.ApplyList("2", false, true), cvar)
                assert.is_true(present, cvar)
                assert.equals(applied, value, cvar)
            end
            for _, name in ipairs({ "SoftTargetInteractRange", Rules.INTERACT_CVAR, "SoftTargetInteractArc",
                Rules.PLATE_CVAR, Rules.SPARKLE_FLAG, 12 }) do
                assert.is_nil(Rules.KeptCVar(name), tostring(name))
            end
            assert.same({}, Rules.KeepList({ SoftTargetInteractRange = true }))
            assert.equals(1, #Rules.KeepList({ SoftTargetInteractRange = true, SoftTargetIconInteract = true }))
            assert.is_nil(Rules.NoteChange(nil, "SoftTargetInteractRange", "30"))
        end)

        it("sets back several changes once each", function()
            local list = Rules.KeepList({ SoftTargetIconGameObject = true, SoftTargetIconInteract = true })
            assert.equals(2, #list)
            assert.is_true((wanted(list, "SoftTargetIconGameObject")))
            assert.is_true((wanted(list, "SoftTargetIconInteract")))
        end)

        it("saves the player's value as own and puts it back at restore, with or without a record", function()
            for _, case in ipairs({
                { name = "a record going in",  held = { own = "2", wrote = "0" } },
                { name = "no record going in", held = nil },
            }) do
                local calls, set = writer()
                local record = Rules.RunCVar(case.held, "1", "0", false, set)
                assert.same({ own = "1", wrote = "0" }, record, case.name)
                assert.same({ "0" }, calls, case.name)
                calls, set = writer()
                record = Rules.RunCVar(record, "0", nil, false, set)
                assert.is_nil(record, case.name)
                assert.same({ "1" }, calls, case.name)
            end
        end)

        it("writes nothing for the echo of its own write or a rival's write of the same value", function()
            local held = { own = "1", wrote = "0" }
            local calls, set = writer()
            local record = Rules.RunCVar(held, "0", "0", false, set)
            assert.same(held, record)
            assert.same({}, calls)
        end)

        it("waits in combat with the record intact, then saves the player's value", function()
            local held = { own = "2", wrote = "0" }
            local calls, set = writer()
            local record, pending = Rules.RunCVar(held, "1", "0", true, set)
            assert.same(held, record)
            assert.is_true(pending)
            assert.same({}, calls)
            record = Rules.RunCVar(record, "1", "0", false, set)
            assert.same({ own = "1", wrote = "0" }, record)
            assert.same({ "0" }, calls)
        end)

        it("leaves the player's value when the module stops before setting it back", function()
            local calls, set = writer()
            local record = Rules.RunCVar({ own = "2", wrote = "0" }, "1", nil, false, set)
            assert.is_nil(record)
            assert.same({}, calls)
        end)

        local CVAR = "SoftTargetIconGameObject"
        local function applied()
            local _, value = wanted(Rules.ApplyList("2", false, true), CVAR)
            return value, value == "1" and "0" or "1"
        end

        it("notes a change at once, keeps the record through a rewrite of the same value, and owns nothing at the apply's value", function()
            local want, other = applied()
            local held = { own = other, wrote = want }
            assert.same(held, Rules.NoteChange(held, CVAR, want))
            assert.same({ own = other, wrote = want, moved = true }, Rules.NoteChange(held, CVAR, other))
            assert.is_nil(Rules.NoteChange(nil, CVAR, want))
            assert.same({ own = other, wrote = want, moved = true }, Rules.NoteChange(nil, CVAR, other))
            assert.same(held, Rules.NoteChange(held, CVAR, nil))
        end)

        it("restores the latest outside value when changes in combat end on the written value", function()
            local want, other = applied()
            local calls, set = writer()
            local record = { own = other, wrote = want }
            record = Rules.NoteChange(record, CVAR, other)
            record = Rules.RunCVar(record, other, want, true, set)
            record = Rules.NoteChange(record, CVAR, want)
            record = Rules.RunCVar(record, want, want, true, set)
            record = Rules.RunCVar(record, want, want, false, set)
            assert.is_nil(record)
            record = Rules.RunCVar(record, want, nil, false, set)
            assert.is_nil(record)
            assert.same({}, calls)
        end)

        it("restores the player's latest value after a writer answered a set-back inside its write", function()
            local want, other = applied()
            local calls, set = writer()
            local record = Rules.RunCVar(Rules.NoteChange(nil, CVAR, other), other, want, false, set)
            assert.same({ want }, calls)
            record = Rules.NoteChange(record, CVAR, other)
            assert.is_true(record.moved)
            record = Rules.NoteChange(record, CVAR, want)
            assert.is_nil(record)
            record = Rules.RunCVar(record, want, nil, false, set)
            assert.is_nil(record)
            assert.same({ want }, calls)
        end)

        it("takes only the setting being written, at the value written, as the module's own echo", function()
            local want, other = applied()
            assert.is_true(Rules.IsEcho(CVAR:lower(), want, CVAR, want))
            assert.is_false(Rules.IsEcho(CVAR, other, CVAR, want))
            assert.is_false(Rules.IsEcho("SoftTargetIconInteract", want, CVAR, want))
            assert.is_false(Rules.IsEcho(CVAR, want, nil, nil))
        end)

        it("restores the player's latest value after another kept setting changed inside a later write of the first apply", function()
            local interact = "SoftTargetIconInteract"
            local want = applied()
            local _, iwant = wanted(Rules.ApplyList("2", false, true), interact)
            local iother = iwant == "1" and "0" or "1"
            local calls, set = writer()
            local record = Rules.RunCVar(nil, iother, iwant, false, set)
            assert.same({ own = iother, wrote = iwant }, record)
            assert.is_false(Rules.IsEcho(interact, iother, CVAR, want))
            record = Rules.NoteChange(record, interact, iother)
            assert.is_true(record.moved)
            record = Rules.NoteChange(record, interact, iwant)
            assert.is_nil(record)
            record = Rules.RunCVar(record, iwant, nil, false, set)
            assert.is_nil(record)
            assert.same({ iwant }, calls)
        end)

        it("sets back every change up to the limit, a quick second one included, then leaves a writer that answers each", function()
            local want, other = applied()
            local value, writes, count = want, 0, 0
            local record = { own = other, wrote = want }
            local function set(v)
                value = v
                writes = writes + 1
                return true
            end
            for _ = 1, Rules.KEEP_LIMIT + 3 do
                value = other
                record = Rules.NoteChange(record, CVAR, value)
                if Rules.KeepDue(count) then
                    count = count + 1
                    record = Rules.RunCVar(record, value, want, false, set)
                    assert.equals(want, value)
                end
            end
            assert.equals(Rules.KEEP_LIMIT, writes)
            assert.equals(other, value)
            assert.same({ own = other, wrote = want, moved = true }, record)
            record = Rules.RunCVar(record, value, nil, false, set)
            assert.is_nil(record)
            assert.equals(other, value)
        end)

        it("spends a set-back only on a change that needs one", function()
            local want, other = applied()
            local value
            local writes, count = 0, 0
            local record = { own = other, wrote = want }
            local function set(v)
                value = v
                writes = writes + 1
                return true
            end
            assert.is_false(Rules.SetBackDue(record))
            assert.is_false(Rules.SetBackDue(nil))
            for i = 1, Rules.KEEP_LIMIT * 2 do
                value = i % 2 == 1 and other or want
                record = Rules.NoteChange(record, CVAR, value)
                if Rules.SetBackDue(record) and Rules.KeepDue(count) then
                    count = count + 1
                    record = Rules.RunCVar(record, value, want, false, set)
                end
                assert.equals(want, value, i)
            end
            assert.equals(Rules.KEEP_LIMIT, writes)
            assert.equals(Rules.KEEP_LIMIT, count)
        end)

        it("leaves a kept setting out of later applies once a set-back past the limit was refused", function()
            local list = Rules.ApplyList("2", true, true)
            local out = Rules.WithoutCapped(list, {
                SoftTargetIconInteract = Rules.KEEP_LIMIT + 1,
                SoftTargetIconGameObject = Rules.KEEP_LIMIT,
                SoftTargetInteractRange = Rules.KEEP_LIMIT + 1,
            })
            assert.is_false((wanted(out, "SoftTargetIconInteract")))
            assert.is_true((wanted(out, "SoftTargetIconGameObject")))
            assert.is_true((wanted(out, "SoftTargetInteractRange")))
            assert.equals(#list - 1, #out)
        end)
    end)

    describe("CategoryOpen", function()
        it("refuses by place", function()
            for _, case in ipairs({
                { name = "open world, herb",                 cat = "herb",   facts = {},                                                                 open = true },
                { name = "open world, corpse",               cat = "corpse", facts = {},                                                                 open = true },
                { name = "open world, giver",                cat = "giver",  facts = {},                                                                 open = true },
                { name = "combat",                           cat = "herb",   facts = { inCombat = true },                                                open = false },
                { name = "instance, object",                 cat = "chest",  facts = { inInstance = true },                                              open = false },
                { name = "instance, corpse",                 cat = "corpse", facts = { inInstance = true },                                              open = false },
                { name = "instance, giver",                  cat = "giver",  facts = { inInstance = true },                                              open = false },
                { name = "corpse under the tracker's plates", cat = "corpse", facts = { trackerPlates = true },                                          open = false },
                { name = "giver under the tracker's plates", cat = "giver",  facts = { trackerPlates = true },                                           open = false },
                { name = "object under the tracker's plates", cat = "chest", facts = { trackerPlates = true },                                           open = true },
            }) do
                assert.equals(case.open, Rules.CategoryOpen(case.cat, case.facts), case.name)
            end
        end)

        it("says where nothing can light, whatever the object", function()
            for _, case in ipairs({
                { name = "open world",               facts = {},                                                                 open = true },
                { name = "combat",                   facts = { inCombat = true },                                                open = false },
                { name = "instance",                 facts = { inInstance = true },                                              open = false },
            }) do
                assert.equals(case.open, Rules.PlaceOpen(case.facts), case.name)
            end
        end)
    end)

    describe("classification", function()
        it("names an object from its table entry, the bobber, the cursor or a quest relation", function()
            for _, case in ipairs({
                { name = "table entry beats the cursor", node = "chest", cursor = "herb",  want = "chest" },
                { name = "bobber",                       bobber = true,                    want = "bobber" },
                { name = "cursor word",                  cursor = "ore",                   want = "ore" },
                { name = "quest relation",               related = true,                   want = "quest" },
                { name = "a chest with a quest line",    node = "chest", related = true,   want = "quest" },
                { name = "a herb stays a herb",          node = "herb", related = true,    want = "herb" },
                { name = "with the profession",          node = "herb", related = true, skill = 50, want = "herb" },
                { name = "no profession, on the quest",  node = "herb", related = true, skill = 0,  want = "quest" },
                { name = "no profession, no quest",      node = "herb", skill = 0,                  want = "herb" },
                { name = "no profession, cursor only",   cursor = "ore", related = true, skill = 0, want = "quest" },
                { name = "a skill below zero",           node = "ore", related = true, skill = -1,  want = "quest" },
                { name = "nothing names it",                                               want = nil },
            }) do
                assert.equals(case.want,
                    Rules.ObjectCategory(case.node, case.bobber, case.cursor, case.related, case.skill) or nil, case.name)
            end
        end)

        it("names a unit as a corpse with loot or a quest giver", function()
            for _, case in ipairs({
                { name = "corpse with loot",     dead = true, hasLoot = true,                 want = "corpse" },
                { name = "corpse, may not loot", dead = true, hasLoot = true, canLoot = false, want = nil },
                { name = "corpse, no loot",      dead = true, hasLoot = false,                want = nil },
                { name = "quest giver",          cursor = "quest",                            want = "giver" },
                { name = "other NPC",            cursor = "ore",                              want = nil },
                { name = "dead, quest cursor",   dead = true, cursor = "quest",               want = nil },
            }) do
                assert.equals(case.want,
                    Rules.UnitCategory(case.cursor, case.dead, case.hasLoot, case.canLoot), case.name)
            end
        end)

        it("reads a category and the unable word from a cursor name", function()
            for _, case in ipairs({
                { name = "Cursor Crosshair_UnableGatherHerbs_64", cat = "herb",  unable = true },
                { name = "Cursor Crosshair_GatherHerbs_64",       cat = "herb",  unable = false },
                { name = "Cursor Crosshair_UnableQuest_64",       cat = "quest", unable = true },
                { name = "Cursor Crosshair_Recurring_64",         cat = "quest", unable = false },
                { name = "Cursor Crosshair_ImportantTurnIn_64",   cat = "quest", unable = false },
                { name = "Cursor Crosshair_Wrapper_64",           cat = "quest", unable = false },
                { name = "Cursor Crosshair_UnableInteract_64",    cat = nil,     unable = true },
                { name = "Cursor Crosshair_Interact_64",          cat = nil,     unable = false },
                { name = "UnableMine",                            cat = "ore",   unable = true },
                { name = 12345,                                   cat = nil,     unable = false },
            }) do
                local cat, unable = Rules.CursorFromName(case.name)
                assert.equals(case.cat, cat, tostring(case.name))
                assert.equals(case.unable, unable, tostring(case.name))
            end
        end)

        it("lights a giver or a quest object from a repeatable, important or meta quest cursor", function()
            for _, name in ipairs({
                "Cursor Crosshair_Recurring_64",
                "Cursor Crosshair_ImportantTurnIn_64",
                "Cursor Crosshair_Wrapper_64",
            }) do
                local cat = Rules.CursorFromName(name)
                assert.equals("giver", Rules.UnitCategory(cat, false), name)
                assert.equals("quest", Rules.ObjectCategory(nil, false, cat, false), name)
            end
        end)

        it("reads an object ID only from a game object's GUID", function()
            assert.equals(1617, Rules.ObjectID("GameObject-0-1-2-3-1617-0000ABCD"))
            assert.is_nil(Rules.ObjectID("Creature-0-1-2-3-1617-0000ABCD"))
            assert.is_nil(Rules.ObjectID(nil))
        end)
    end)

    describe("HidesBar", function()
        it("always hides a corpse's bar, a giver's by its switch, and no object's", function()
            for _, case in ipairs({
                { cat = "corpse", on = false, hides = true },
                { cat = "giver",  on = true,  hides = true },
                { cat = "giver",  on = false, hides = false },
                { cat = "herb",   on = true,  hides = false },
            }) do
                assert.equals(case.hides, Rules.HidesBar(case.cat, case.on), case.cat)
            end
        end)
    end)

    describe("SkillFromRank", function()
        it("adds the modifier, and reads a listed profession with no rank as a failed read", function()
            assert.equals(75, Rules.SkillFromRank(50, 25))
            assert.equals(50, Rules.SkillFromRank(50, nil))
            assert.is_nil(Rules.SkillFromRank(nil, 25))
        end)
    end)

    describe("IsLocked", function()
        it("locks a gathered object from the tier or rank 0 at any range, and anything from the cursor only in reach", function()
            for _, case in ipairs({
                { name = "red tier, out of reach",   cat = "herb",  tier = "red", skill = 10, near = false, locked = true },
                { name = "rank 0, out of reach",     cat = "ore",   skill = 0, near = false,                locked = true },
                { name = "unable in reach",          cat = "herb",  skill = 50, unable = true, near = true, locked = true },
                { name = "unable out of reach",      cat = "herb",  tier = "orange", skill = 50, unable = true, near = false, locked = false },
                { name = "gatherable",               cat = "herb",  tier = "orange", skill = 50, near = true, locked = false },
                { name = "skill unreadable",         cat = "herb",  near = true,                            locked = false },
                { name = "chest",                    cat = "chest", near = true,                            locked = false },
                { name = "chest, unable in reach",   cat = "chest", unable = true, near = true,             locked = true },
                { name = "chest, unable far off",    cat = "chest", unable = true, near = false,            locked = false },
                { name = "quest, unable in reach",   cat = "quest", unable = true, near = true,             locked = true },
            }) do
                assert.equals(case.locked,
                    Rules.IsLocked(case.cat, case.tier, case.skill, case.unable, case.near), case.name)
            end
        end)
    end)

    describe("HoldStep", function()
        -- Each row is one reach check: ready and locked as read, then as shown after it.
        local function walk(start, rows)
            local state = { ready = start[1], locked = start[2], wantReady = start[1], wantLocked = start[2] }
            for i, row in ipairs(rows) do
                Rules.HoldStep(state, row[1], row[2], 0.2)
                assert.equals(row[3], state.ready, "row " .. i .. " ready")
                assert.equals(row[4], state.locked, "row " .. i .. " locked")
            end
        end

        it("shows no gray when the cursor clears a read after the range flag", function()
            walk({ false, false }, {
                { true, true,  false, false },
                { true, false, false, false },
                { true, false, true,  false },
            })
        end)

        it("shows a real lock in reach only after its longer hold, and never as ready first", function()
            walk({ false, false }, {
                { true, true, false, false },
                { true, true, false, false },
                { true, true, false, false },
                { true, true, true,  true },
            })
        end)

        it("restarts the hold when two reads disagree", function()
            walk({ false, false }, {
                { true, false, false, false },
                { true, true,  false, false },
                { true, false, false, false },
                { true, false, true,  false },
            })
        end)

        it("keeps a table lock through a move into reach, on the short hold", function()
            walk({ false, true }, {
                { true, true, false, true },
                { true, true, true,  true },
            })
        end)

        it("drops a cursor's lock on leaving reach", function()
            walk({ true, true }, {
                { false, false, true,  true },
                { false, false, false, false },
            })
        end)
    end)

    describe("BurstDue and NoteBurst", function()
        it("fires only on an observed move into reach, and never on a locked object", function()
            for _, case in ipairs({
                { name = "move into reach",      was = false, ready = true,  due = true },
                { name = "first sight in reach", was = nil,   ready = true,  due = false },
                { name = "moving out of reach",  was = true,  ready = false, due = false },
                { name = "locked",               was = false, ready = true,  locked = true, due = false },
            }) do
                assert.equals(case.due, Rules.BurstDue(case.was, case.ready, case.locked, 100, {}, "a"), case.name)
            end
        end)

        -- Each row is one walk into reach, in order, so a row depends on those above it.
        local function walk(rows)
            local log = {}
            for i, row in ipairs(rows) do
                local due = Rules.BurstDue(false, true, false, row.now, log, row.guid)
                assert.equals(row.due, due, "row " .. i)
                if due then Rules.NoteBurst(log, row.now, row.guid) end
            end
        end

        it("holds each object to its own cooldown, including a return after another object", function()
            walk({
                { now = 0,   guid = "a", due = true },
                { now = 1,   guid = "a", due = false },
                { now = 1.5, guid = "b", due = true },
                { now = 2,   guid = "a", due = false },
                { now = 2.5, guid = "b", due = false },
                { now = 3.1, guid = "a", due = true },
            })
        end)

        it("counts an unreadable object as the same one, in both orders", function()
            walk({
                { now = 0,   guid = nil, due = true },
                { now = 1,   guid = nil, due = false },
                { now = 1.5, guid = "a", due = false },
                { now = 3.1, guid = "a", due = true },
                { now = 3.2, guid = nil, due = false },
                { now = 6.2, guid = nil, due = true },
            })
        end)

        it("drops entries past the cooldown", function()
            local log = {}
            Rules.NoteBurst(log, 0, "a")
            Rules.NoteBurst(log, 10, "b")
            assert.is_nil(log.a)
            assert.equals(10, log.b)
        end)
    end)

    describe("Tier and TierText", function()
        it("refuses below the need, naming the profession and the need", function()
            assert.equals("red", Rules.Tier(10, 50))
            local text = Rules.TierText("herb", 150, "red")
            assert.truthy(text:find("Herbalism", 1, true))
            assert.truthy(text:find("150", 1, true))
        end)
    end)

    describe("Repair", function()
        it("puts a value or a table of the wrong type back to its default, one level deep", function()
            local defaults = { Enabled = false, Brightness = 100, LookFor = "2", Show = { herb = true, ore = true } }
            local db = { Enabled = "yes", Brightness = "bright", LookFor = "1", Show = { herb = "x", ore = false } }
            Rules.Repair(db, defaults)
            assert.same({ Enabled = false, Brightness = 100, LookFor = "1", Show = { herb = true, ore = false } }, db)
            db = { Enabled = true, Brightness = 80, LookFor = "0", Show = "corrupt" }
            Rules.Repair(db, defaults)
            assert.same({ Enabled = true, Brightness = 80, LookFor = "0", Show = { herb = true, ore = true } }, db)
            assert.are_not.equal(defaults.Show, db.Show)
        end)
    end)

    describe("RivalHolds", function()
        it("reads the held session and tolerates a malformed saved variable", function()
            for _, case in ipairs({
                { name = "session held", eui = { fishing = { held = { reel = {} } } }, holds = true },
                { name = "not held",     eui = { fishing = { held = {} } },            holds = false },
                { name = "no held",      eui = { fishing = {} },                       holds = false },
                { name = "bad fishing",  eui = { fishing = "corrupt" },                holds = false },
                { name = "bad held",     eui = { fishing = { held = 1 } },             holds = false },
                { name = "no variable",  eui = nil,                                    holds = false },
            }) do
                assert.equals(case.holds, Rules.RivalHolds(case.eui), case.name)
            end
        end)
    end)
end)
