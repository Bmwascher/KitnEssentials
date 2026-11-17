-- Lint: anchors of the Interrupt Tracker's nameplate rows.
--
-- When a frame under a row's head has no rect, the client resolves every
-- path under it, once per anchor point whose relative has no rect, and a
-- fill's four corner anchors repeat that four times at each fill on the
-- path, so a long chain of fills hangs the client.
-- A row hangs from the game's nameplate and each element sits at its own
-- slot on the row's head. Three rules over KickTrackerPlates.lua:
--   R1 every SetPoint and SetAllPoints call is listed in SETTERS, by receiver
--      and relative as the source names them, and every call of a helper
--      that places a frame on relatives its caller names is listed in CALLS,
--      by those arguments; each entry gives how many such calls the file
--      makes and the edges they stand for. A call with no relative reads
--      "(parent)". The head's relative comes from the nameplate lookup.
--   R2 on the graph of those edges, plus each fill texture's edge to its own
--      bar, an element root hangs only from its listed relatives, and no
--      path holds more than MAX_FILLS fills.
--   R3 every frame and texture the file makes gets a point unconditionally
--      in the block that makes it, before anything returns or breaks
--      (UNPLACED_OK names the exceptions), so one released before a
--      deferred callback places it is never pooled without points;
--      and the statement right after every ClearAllPoints sets a point on
--      the same receiver: a setter at the same indent, or an if chain with
--      an else whose every branch starts with one.
-- The lint reads names, not values: a local or parameter that holds another
-- frame under a listed name is outside its reach.
local FILE = "Modules/DungeonTools/KicksCasts/KickTrackerPlates.lua"
local MAX_FILLS = 2

-- A clip hung between its fill and its gate.
local function Clip(clip, fill, gate)
    return { { clip, fill }, { clip, gate } }
end

-- Direct calls: "receiver|relative" -> { n = calls in the file, edges = { { frame, relative } } }.
-- A setter inside a helper whose callers name the frames has no edges: that
-- helper's entries in CALLS carry them.
local SETTERS = {
    -- EnsureLift: the lift on UIParent.
    ["lift|(parent)"] = { n = 1, edges = { { "P.lift", "UIParent" } } },
    -- Seat: its callers name the frame and the head.
    ["frame|head"] = { n = 1, edges = {} },
    -- ParkAt: an element root, the rail or the head, parked on the lift.
    ["frame|P.lift"] = { n = 1, edges = {
        { "e", "P.lift" }, { "g", "P.lift" }, { "rail", "P.lift" }, { "row.head", "P.lift" },
    } },
    -- PlaceHead: the head on the unit's nameplate, one call per side (SOURCES).
    ["head|plate"] = { n = 4, edges = { { "row.head", "plate" } } },
    -- RowOf and SeatTail: the tail on its own row's head.
    ["tail|head"] = { n = 1, edges = { { "row.tail", "row.head" } } },
    ["tail|row.head"] = { n = 1, edges = { { "row.tail", "row.head" } } },
    -- SizeGate, HangWhole and HangShort: their callers name the frames.
    ["gate|about"] = { n = 1, edges = {} },
    ["clip|gate"] = { n = 4, edges = {} },
    ["clip|fill"] = { n = 4, edges = {} },
    -- BuildIcon and StyleIcon: an icon's parts on that icon.
    ["icon.border|icon"] = { n = 1, edges = {
        { "icon.border", "e.icon" }, { "icon.border", "cell.icon" }, { "icon.border", "lane.icon" },
    } },
    ["icon.art|icon"] = { n = 3, edges = {
        { "icon.art", "e.icon" }, { "icon.art", "cell.icon" }, { "icon.art", "lane.icon" },
    } },
    ["icon.cd|icon.art"] = { n = 1, edges = { { "icon.cd", "icon.art" } } },
    -- BuildLive and BuildCell: the icon over its element or ghost.
    ["e.icon|e"] = { n = 1, edges = { { "e.icon", "e" } } },
    ["cell.icon|g"] = { n = 1, edges = { { "cell.icon", "g" } } },
    -- ParkLane: its callers name the clip and the rail.
    ["clip|rail"] = { n = 1, edges = {} },
    -- A lane: its marker gate in the clip and its icon on the marker gate's
    -- fill, each from BuildLane on (StyleRail, FeedRail).
    ["lane.gate|lane.clip"] = { n = 2, edges = { { "lane.gate", "lane.clip" } } },
    ["lane.icon|lane.fill"] = { n = 2, edges = { { "lane.icon", "lane.fill" } } },
}

-- Helpers that place a frame on relatives their caller names: the argument
-- that names the frame, and those that name its relatives.
local HELPERS = {
    ParkLane = { frame = 1, rels = { 2 } },
    Seat = { frame = 1, rels = { 2 } },
    SeatRail = { frame = 1, rels = { 2 } },
    SizeGate = { frame = 1, rels = { 2 } },
    SizeCell = { frame = 2, rels = { 1 } },
    HangWhole = { frame = 1, rels = { 2, 3 } },
    HangShort = { frame = 1, rels = { 2, 3 } },
    ResetWhole = { frame = 3, rels = { 2, 1 } },
    FeedWhole = { frame = 3, rels = { 2, 1 } },
}

-- Helper calls: "helper|frame|relatives" -> { n, edges }. A call inside
-- another helper that passes that helper's parameters on has no edges: the
-- outer helper's entry carries them.
local CALLS = {
    -- LayoutRow: each element of the row (a live icon, a sample or a ghost)
    -- and the rail with its lane clips, at slots on the row's head.
    ["Seat|e|row.head"] = { n = 1, edges = { { "e", "row.head" }, { "g", "row.head" } } },
    ["SeatRail|rail|row.head"] = { n = 1, edges = { { "rail", "row.head" }, { "lane.clip", "row.head" } } },
    -- SeatRail, passing its head on.
    ["Seat|rail|head"] = { n = 1, edges = {} },
    ["Seat|lane.clip|head"] = { n = 1, edges = {} },
    -- BuildLane and ReleaseRail: a lane's clip parked on its rail.
    ["ParkLane|lane.clip|rail"] = { n = 2, edges = { { "lane.clip", "rail" } } },
    -- Each gate about its own element, ghost or lane icon, from its builder
    -- on; SizeCell restyles a ghost's cells.
    ["SizeGate|e.gate|e"] = { n = 2, edges = { { "e.gate", "e" } } },
    ["SizeCell|cell|g"] = { n = 1, edges = { { "cell.gate", "g" }, { "cell.gateB", "g" } } },
    ["SizeGate|cell.gate|g"] = { n = 2, edges = { { "cell.gate", "g" } } },
    ["SizeGate|cell.gateB|g"] = { n = 2, edges = { { "cell.gateB", "g" } } },
    ["SizeGate|lane.gateB|lane.icon"] = { n = 2, edges = { { "lane.gateB", "lane.icon" } } },
    -- Each clip between its own fill and gate, from its builder on;
    -- ResetWhole and FeedWhole pass theirs on.
    ["HangWhole|clip|fill,gate"] = { n = 2, edges = {} },
    ["HangWhole|e.clip|e.fill,e.gate"] = { n = 1, edges = Clip("e.clip", "e.fill", "e.gate") },
    ["HangWhole|lane.clipB|lane.fillB,lane.gateB"] = { n = 2, edges = Clip("lane.clipB", "lane.fillB", "lane.gateB") },
    ["HangShort|cell.clip|cell.fill,cell.gate"] = { n = 3, edges = Clip("cell.clip", "cell.fill", "cell.gate") },
    ["ResetWhole|e.clip|e.fill,e.gate"] = { n = 1, edges = Clip("e.clip", "e.fill", "e.gate") },
    ["ResetWhole|cell.clipB|cell.fillB,cell.gateB"] = { n = 3, edges = Clip("cell.clipB", "cell.fillB", "cell.gateB") },
    ["ResetWhole|lane.clipB|lane.fillB,lane.gateB"] = { n = 3, edges = Clip("lane.clipB", "lane.fillB", "lane.gateB") },
    ["FeedWhole|e.clip|e.fill,e.gate"] = { n = 1, edges = Clip("e.clip", "e.fill", "e.gate") },
    ["FeedWhole|cell.clipB|cell.fillB,cell.gateB"] = { n = 1, edges = Clip("cell.clipB", "cell.fillB", "cell.gateB") },
    ["FeedWhole|lane.clipB|lane.fillB,lane.gateB"] = { n = 1, edges = Clip("lane.clipB", "lane.fillB", "lane.gateB") },
}

-- A relative that must come from one lookup: the nearest assignment of that
-- name above the call, in the same function.
local SOURCES = {
    ["head|plate"] = { name = "plate", from = "C_NamePlate%.GetNamePlateForUnit%(" },
}

-- Element roots and the only frames each may hang from.
local ROOT_RELATIVES = {
    ["e"] = { ["row.head"] = true, ["P.lift"] = true },
    ["g"] = { ["row.head"] = true, ["P.lift"] = true },
    ["rail"] = { ["row.head"] = true, ["P.lift"] = true },
    ["lane.clip"] = { ["row.head"] = true, ["rail"] = true },
    ["row.tail"] = { ["row.head"] = true },
    ["row.head"] = { ["plate"] = true, ["P.lift"] = true },
}

-- Each fill texture and the bar the client places it on.
local FILLS = {
    ["e.fill"] = "e.gate",
    ["cell.fill"] = "cell.gate",
    ["cell.fillB"] = "cell.gateB",
    ["lane.fill"] = "lane.gate",
    ["lane.fillB"] = "lane.gateB",
}

local function readFile(path)
    local f = assert(io.open(path, "r"))
    local text = f:read("*a")
    f:close()
    return text
end

-- The source with its line comments blanked, so a call named in a comment is
-- not read as one.
local function Code(path)
    return (readFile(path):gsub("%-%-[^\n]*", ""))
end

-- The arguments of the call whose "(" is at open, split at its top-level
-- commas and trimmed; a quoted string is skipped whole.
local function Args(text, open)
    local args, depth, from, i = {}, 0, open + 1, open + 1
    while i <= #text do
        local c = text:sub(i, i)
        if c == '"' or c == "'" then
            i = text:find(c, i + 1, true) or #text
        elseif c == "(" or c == "{" or c == "[" then
            depth = depth + 1
        elseif c == ")" or c == "}" or c == "]" then
            if depth == 0 then
                args[#args + 1] = text:sub(from, i - 1)
                break
            end
            depth = depth - 1
        elseif c == "," and depth == 0 then
            args[#args + 1] = text:sub(from, i - 1)
            from = i + 1
        end
        i = i + 1
    end
    for k = 1, #args do args[k] = args[k]:match("^%s*(.-)%s*$") end
    return args
end

-- Where the function holding pos starts: the last function line above it.
local function FunctionStart(text, pos)
    local start = 1
    for _, mark in ipairs({ "\nlocal function ", "\nfunction " }) do
        local from = 1
        while true do
            local at = text:find(mark, from, true)
            if not at or at >= pos then break end
            if at > start then start = at end
            from = at + 1
        end
    end
    return start
end

-- Whether source.name is assigned above pos in the same function, and every
-- such assignment, on any branch, takes its value from source.from.
local function FromSource(text, pos, source)
    local body = text:sub(FunctionStart(text, pos), pos)
    local seen = false
    for rhs in body:gmatch("%f[%w_%.]" .. source.name .. "%s*=%s*([^=\n][^\n]*)") do
        if not rhs:find("^" .. source.from) then return false end
        seen = true
    end
    return seen
end

-- "receiver|relative" -> how many such setter calls text makes, and each
-- key whose relative does not come from its listed source.
local function SetterCalls(text)
    local found, wrong = {}, {}
    for _, method in ipairs({ "SetPoint", "SetAllPoints" }) do
        for receiver, open in text:gmatch("([%w_%.]+)%s*:%s*" .. method .. "%s*()%(") do
            local args = Args(text, open)
            local rel
            if method == "SetPoint" then rel = args[2] else rel = args[1] end
            if rel == nil or rel == "" or rel:match("^%-?[%d%.]+$") then rel = "(parent)" end
            local key = receiver .. "|" .. rel
            found[key] = (found[key] or 0) + 1
            local source = SOURCES[key]
            if source and not FromSource(text, open, source) then wrong[#wrong + 1] = key end
        end
    end
    return found, wrong
end

-- "helper|frame|relatives" -> how many such helper calls text makes.
local function HelperCalls(text)
    local found = {}
    for name, h in pairs(HELPERS) do
        for at, open in text:gmatch("()%f[%w_]" .. name .. "%s*()%(") do
            if not text:sub(1, at - 1):match("function%s+$") then
                local args = Args(text, open)
                local rels = {}
                for k, i in ipairs(h.rels) do rels[k] = args[i] or "?" end
                local key = name .. "|" .. (args[h.frame] or "?") .. "|" .. table.concat(rels, ",")
                found[key] = (found[key] or 0) + 1
            end
        end
    end
    return found
end

local function Counts(list)
    local want = {}
    for key, entry in pairs(list) do want[key] = entry.n end
    return want
end

-- The edges of both lists and of every fill, plus extra ones.
local function Graph(extra)
    local graph = {}
    local function add(from, to)
        local list = graph[from]
        if not list then
            list = {}
            graph[from] = list
        end
        list[#list + 1] = to
    end
    for _, list in ipairs({ SETTERS, CALLS }) do
        for _, entry in pairs(list) do
            for _, edge in ipairs(entry.edges) do add(edge[1], edge[2]) end
        end
    end
    for fill, bar in pairs(FILLS) do add(fill, bar) end
    for _, edge in ipairs(extra or {}) do add(edge[1], edge[2]) end
    return graph
end

-- Each "root|relative" edge from an element root to a frame it may not hang
-- from, sorted.
local function Misplaced(graph)
    local out = {}
    for root, allowed in pairs(ROOT_RELATIVES) do
        for _, rel in ipairs(graph[root] or {}) do
            if not allowed[rel] then out[#out + 1] = root .. "|" .. rel end
        end
    end
    table.sort(out)
    return out
end

-- The most fills on any path from node, the node itself counted.
local function Fills(graph, node, memo, onPath)
    if memo[node] then return memo[node] end
    assert(not onPath[node], "an anchor cycle through " .. node)
    onPath[node] = true
    local most = 0
    for _, rel in ipairs(graph[node] or {}) do
        local n = Fills(graph, rel, memo, onPath)
        if n > most then most = n end
    end
    onPath[node] = nil
    memo[node] = most + (FILLS[node] and 1 or 0)
    return memo[node]
end

-- The text's lines that hold anything but spaces.
local function Lines(text)
    local lines = {}
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        if line:match("%S") then lines[#lines + 1] = line end
    end
    return lines
end

-- Whether line is a SetPoint or SetAllPoints on receiver at exactly indent.
local function IsSetter(line, indent, receiver)
    local escaped = receiver:gsub("%p", "%%%0")
    local method = line:match("^" .. indent .. escaped .. "%s*:%s*Set(%a+)%s*%(")
    return method == "Point" or method == "AllPoints"
end

-- Whether the statement at lines[j] sets a point on receiver: a setter at
-- indent, or an if chain at indent with an else whose every branch starts
-- with a setter one level in.
local function SetsNext(lines, j, indent, receiver)
    local line = lines[j]
    if not line then return false end
    if IsSetter(line, indent, receiver) then return true end
    if not line:match("^" .. indent .. "if%s") then return false end
    local inner = indent .. "    "
    local k, hasElse = j, false
    while true do
        if not IsSetter(lines[k + 1] or "", inner, receiver) then return false end
        k = k + 1
        repeat k = k + 1 until not lines[k] or lines[k]:match("^" .. indent .. "%S")
        local branch = lines[k]
        if not branch then return false end
        if branch:match("^" .. indent .. "else%s*$") then
            hasElse = true
        elseif branch:match("^" .. indent .. "end") then
            return hasElse
        elseif not branch:match("^" .. indent .. "elseif%s") then
            return false
        end
    end
end

-- Each ClearAllPoints receiver whose next statement sets no point on it, and
-- how many calls were checked.
local function Unanchored(text)
    local lines = Lines(text)
    local missing, checked = {}, 0
    for i = 1, #lines do
        local indent, receiver = lines[i]:match("^(%s*)([%w_%.]+)%s*:%s*ClearAllPoints%s*%(%s*%)%s*$")
        if receiver then
            checked = checked + 1
            if not SetsNext(lines, i + 1, indent, receiver) then missing[#missing + 1] = receiver end
        end
    end
    return missing, checked
end

-- Frames and textures the file makes, by the name each is assigned to: a
-- frame or cooldown, a texture, and the bars and clips the gate helpers and
-- the icon builder hand back.
local MADE = {
    "([%w_%.]+)%s*=%s*CreateFrame%s*%(",
    "([%w_%.]+)%s*=%s*[%w_%.]+%s*:%s*CreateTexture%s*%(",
    "([%w_%.]+)%s*=%s*NewClip%s*%(",
    "([%w_%.]+)%s*=%s*BuildIcon%s*%(",
    "([%w_%.]+)%s*,%s*[%w_%.]+%s*=%s*NewGate%s*%(",
}

-- function -> the one frame it may make without points. NewGate, NewClip
-- and BuildIcon hand theirs back, and every caller places it (MADE). The
-- rail driver and the preview's event frame have no parent, draw nothing
-- and nothing hangs from them.
local UNPLACED_OK = {
    NewGate = "gate",
    NewClip = "clip",
    BuildIcon = "icon",
    WakeDriver = "driver",
    PlatesPreview = "frame",
}

-- Functions that give a frame points, and the argument that names it.
local PLACERS = { ParkAt = 1 }
for name, h in pairs(HELPERS) do PLACERS[name] = h.frame end

-- The text cut at every function line: { name, text } each, the text before
-- the first function included with no name.
local function Functions(text)
    local starts = { 1 }
    for _, mark in ipairs({ "\nlocal function ", "\nfunction " }) do
        local from = 1
        while true do
            local at = text:find(mark, from, true)
            if not at then break end
            if at > 1 then starts[#starts + 1] = at end
            from = at + 1
        end
    end
    table.sort(starts)
    local out = {}
    for i = 1, #starts do
        local body = text:sub(starts[i], (starts[i + 1] or #text + 1) - 1)
        local full = body:match("^\n[%a ]-function%s+([%w_%.:]+)")
        out[#out + 1] = { name = full and full:match("([%w_]+)$") or "", text = body }
    end
    return out
end

-- Whether line starts, at exactly indent, a statement that gives name a
-- point: a setter on it, or a placer called with it as the frame.
local function PlacesAt(line, indent, name)
    if IsSetter(line, indent, name) then return true end
    local placer, open = line:match("^" .. indent .. "([%w_]+)%s*()%(")
    local index = placer and PLACERS[placer]
    return index ~= nil and Args(line, open)[index] == name
end

-- Whether a statement of the made line's own block places name before that
-- block ends, or anything returns or breaks. A placement one level in, behind
-- a condition, in a loop or in a callback, does not count: it may not run.
local function PlacedInBlock(lines, i, indent, name)
    for k = i + 1, #lines do
        local line = lines[k]
        local lead = #line:match("^(%s*)")
        if lead < #indent then return false end
        if line:find("%f[%w_]return%f[^%w_]") or line:find("%f[%w_]break%f[^%w_]") then return false end
        if lead == #indent and PlacesAt(line, indent, name) then return true end
    end
    return false
end

-- Each "function:name" that makes a frame or texture and does not place it
-- unconditionally in the block that makes it, and how many were made.
local function Unplaced(text)
    local out, made = {}, 0
    for _, fn in ipairs(Functions(text)) do
        local lines = Lines(fn.text)
        for i = 1, #lines do
            for _, pattern in ipairs(MADE) do
                local name = lines[i]:match(pattern)
                if name then
                    made = made + 1
                    local indent = lines[i]:match("^(%s*)")
                    if UNPLACED_OK[fn.name] ~= name and not PlacedInBlock(lines, i, indent, name) then
                        out[#out + 1] = fn.name .. ":" .. name
                    end
                end
            end
        end
    end
    table.sort(out)
    return out, made
end

describe("Interrupt Tracker nameplate row anchors", function()
    it("R1: places frames only on the listed relatives, as often as listed, the head only on the nameplate", function()
        local text = Code(FILE)
        local setters, wrong = SetterCalls(text)
        assert.same(Counts(SETTERS), setters)
        assert.same(Counts(CALLS), HelperCalls(text))
        assert.same({}, wrong)
        -- Negative controls: a setter with no relative reads as its parent,
        -- an element seated on another element's fill is read by its
        -- arguments, and a head on a frame not from the nameplate lookup is
        -- reported, also when only one branch takes the lookup's frame.
        local sample = table.concat({
            'lift:SetPoint("CENTER")',
            "Seat(e, prev.fill, i)",
            "local function PlaceHead(row, unit)",
            "    local plate = KE:ResolvePlateAnchor(unit)",
            '    head:SetPoint("LEFT", plate, "RIGHT", 0, 0)',
            "end",
            "local function PlaceHeadEither(row, unit)",
            "    local plate = KE:ResolvePlateAnchor(unit)",
            "    if row then plate = C_NamePlate.GetNamePlateForUnit(unit) end",
            '    head:SetPoint("LEFT", plate, "RIGHT", 0, 0)',
            "end",
        }, "\n")
        local sampleSetters, sampleWrong = SetterCalls(sample)
        assert.same({ ["lift|(parent)"] = 1, ["head|plate"] = 2 }, sampleSetters)
        assert.same({ "head|plate", "head|plate" }, sampleWrong)
        assert.same({ ["Seat|e|prev.fill"] = 1 }, HelperCalls(sample))
    end)

    it("R2: hangs element roots only from their listed relatives, with at most two fills on any path", function()
        -- The graph comes from the lists, so it is the file's only while they
        -- match the file's calls.
        local text = Code(FILE)
        assert.same(Counts(SETTERS), (SetterCalls(text)))
        assert.same(Counts(CALLS), HelperCalls(text))
        local graph, memo = Graph(), {}
        assert.equals(2, Fills(graph, "lane.clipB", memo, {}), "positive control: a lane's count clip")
        assert.equals(1, Fills(graph, "e.clip", memo, {}), "positive control: a live icon's clip")
        for node in pairs(graph) do
            assert.is_true(Fills(graph, node, memo, {}) <= MAX_FILLS, node)
        end
        assert.same({}, Misplaced(graph))
        -- Negative controls: a live icon on another live icon's fill is a
        -- misplaced root and a cycle through the live icon's node; a lane
        -- clip on a live icon's fill puts three fills on the lane's path.
        local chained = Graph({ { "e", "e.fill" } })
        assert.same({ "e|e.fill" }, Misplaced(chained))
        assert.has_error(function() Fills(chained, "e", {}, {}) end)
        local deep = Graph({ { "lane.clip", "e.fill" } })
        assert.same({ "lane.clip|e.fill" }, Misplaced(deep))
        assert.equals(3, Fills(deep, "lane.clipB", {}, {}))
    end)

    it("R3: places every frame it makes where it makes it, and right after every ClearAllPoints", function()
        local text = Code(FILE)
        local unplaced, made = Unplaced(text)
        assert.is_true(made >= 20, "positive control: the file makes frames, textures, bars and clips")
        assert.same({}, unplaced)
        local missing, checked = Unanchored(text)
        assert.is_true(checked >= 8, "positive control: the file clears points, PlaceHead's if chain among them")
        assert.same({}, missing)
        -- Negative controls: a lane icon left for a later feed to place, one
        -- placed only behind a condition, one placed only in a callback, and
        -- a texture made with no point.
        local buildSample = table.concat({
            "",
            "local function BuildLane(rail)",
            "    local lane = { rail = rail }",
            "    lane.clip = NewClip(rail)",
            "    ParkLane(lane.clip, rail)",
            "    lane.icon = BuildIcon(lane.clip)",
            "    return lane",
            "end",
            "local function BuildHeld(rail)",
            "    local lane = { rail = rail }",
            "    lane.icon = BuildIcon(rail)",
            "    if rail.placedHost then",
            '        lane.icon:SetPoint("LEFT", lane.fill, "RIGHT", 0, 0)',
            "    end",
            "    return lane",
            "end",
            "local function BuildLater(rail)",
            "    local lane = { rail = rail }",
            "    lane.icon = BuildIcon(rail)",
            '    C_Timer.After(0, function() lane.icon:SetPoint("LEFT", lane.fill, "RIGHT", 0, 0) end)',
            "    return lane",
            "end",
            "local function Paint(icon)",
            '    local t = icon:CreateTexture(nil, "ARTWORK")',
            "    return t",
            "end",
        }, "\n")
        local sampleUnplaced = Unplaced(buildSample)
        assert.same({ "BuildHeld:lane.icon", "BuildLane:lane.icon", "BuildLater:lane.icon", "Paint:t" }, sampleUnplaced)
        -- Negative controls: a setter behind a condition with no else, and
        -- one after another statement.
        local sample = table.concat({
            "local function F(x)",
            "    f:ClearAllPoints()",
            "    if x then",
            '        f:SetPoint("CENTER")',
            "    end",
            "end",
            "local function G()",
            "    g:ClearAllPoints()",
            "    g:Hide()",
            '    g:SetPoint("CENTER")',
            "end",
        }, "\n")
        local sampleMissing = Unanchored(sample)
        assert.same({ "f", "g" }, sampleMissing)
    end)
end)
