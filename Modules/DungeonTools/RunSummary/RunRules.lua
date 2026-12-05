-- ╔══════════════════════════════════════════════════════════╗
-- ║  Modules/DungeonTools/RunSummary/RunRules.lua            ║
-- ║  Purpose: Run Summary's pure rules. No WoW API, no       ║
-- ║           frames.                                        ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

local Rules = {}
KE.RunRules = Rules

Rules.MAX_RUNS = 80
Rules.MAX_KILLS = 10
Rules.HOUR = 3600
Rules.HOUR_CAP = 10
Rules.HOUR_WARN_AT = 9
Rules.CHAT_LIMIT = 255
Rules.ROW_CAP = 12
Rules.BAR_SCALE = 1.25
Rules.DROP_WINDOW = 900
Rules.RARE = 3

---------------------------------------------------------------------------------
-- Places and run state
---------------------------------------------------------------------------------

function Rules.SamePlace(mapA, nameA, mapB, nameB)
    if nameA ~= nameB then return false end
    local a, b = mapA or 0, mapB or 0
    return a == 0 or b == 0 or a == b
end

function Rules.PlaceIndex(map, name)
    if type(map) == "number" and map ~= 0 then return map end
    return "name:" .. (name or "")
end

-- ghost is nil when the answer read secret, which keeps the run open. A login
-- outside closes the run even as a ghost; a reload does not.
function Rules.ZoneDecision(hasOpen, state, samePlace, ghost, login)
    if state == "secret" then return "none" end
    if state == "in" then
        if not hasOpen then return "begin" end
        return samePlace and "resume" or "replace"
    end
    if not hasOpen then return "none" end
    if ghost ~= false and not login then return "hold" end
    return "close"
end

-- entered is a time and id is an identity: two runs can start in one second.
function Rules.NextRunId(last, now)
    if last and last >= now then return last + 1 end
    return now
end

function Rules.IsWorthKeeping(open)
    if open.clockAt or (open.xp or 0) > 0 or (open.coins or 0) > 0 then return true end
    if type(open.deaths) == "table" and next(open.deaths) ~= nil then return true end
    return type(open.rep) == "table" and next(open.rep) ~= nil
end

---------------------------------------------------------------------------------
-- Clocks
---------------------------------------------------------------------------------

function Rules.CloseGap(open, now)
    if open.seen then
        local away = now - open.seen
        if away > 0 then
            open.skipped = (open.skipped or 0) + away
            -- A corpse run costs clear time, so a ghost's gap leaves that clock alone.
            if not open.seenGhost then
                open.plainSkipped = (open.plainSkipped or 0) + away
                if open.clockAt then open.clockSkipped = (open.clockSkipped or 0) + away end
            end
        end
    end
    open.seen, open.seenGhost = nil, nil
end

function Rules.OpenGap(open, now, ghost)
    if open.seen and open.seenGhost and not ghost then Rules.CloseGap(open, now) end
    if not open.seen then
        open.seen = now
        open.seenGhost = ghost and true or nil
    end
end

function Rules.InsideTime(open, now)
    local skipped = open.skipped or 0
    if open.seen and open.seen < now then skipped = skipped + (now - open.seen) end
    local elapsed = now - (open.entered or now) - skipped
    if elapsed < 0 then return 0 end
    return elapsed
end

function Rules.ClearTime(open, now)
    if not open.clockAt then return nil end
    local skipped = open.clockSkipped or 0
    if open.seen and not open.seenGhost and open.seen < now then skipped = skipped + (now - open.seen) end
    local elapsed = now - open.clockAt - skipped
    if elapsed < 0 then return 0 end
    return elapsed
end

---------------------------------------------------------------------------------
-- XP and coins
---------------------------------------------------------------------------------

function Rules.AddXP(open, xp, xpMax, baseline)
    if type(xp) ~= "number" then return end
    if type(xpMax) ~= "number" then xpMax = 0 end
    if baseline or not open.lastXP then
        open.lastXP, open.lastMax = xp, xpMax
        return
    end
    if xp >= open.lastXP then
        open.xp = (open.xp or 0) + (xp - open.lastXP)
    else
        local span = (open.lastMax or 0) - open.lastXP
        if span < 0 then span = 0 end
        open.xp = (open.xp or 0) + span + xp
    end
    open.lastXP, open.lastMax = xp, xpMax
end

-- Turns one of the game's format strings into a pattern that captures its fields.
local function FormatPattern(phrase)
    local escaped = phrase:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    local pattern = escaped:gsub("%%%%d", "(%%d+)"):gsub("%%%%s", "(.-)")
    return pattern
end

function Rules.ParseCoins(text, goldFormat, silverFormat, copperFormat)
    if type(text) ~= "string" then return 0 end
    if type(goldFormat) ~= "string" or type(silverFormat) ~= "string" or type(copperFormat) ~= "string" then
        return 0
    end
    return (tonumber(text:match(FormatPattern(goldFormat))) or 0) * 10000
        + (tonumber(text:match(FormatPattern(silverFormat))) or 0) * 100
        + (tonumber(text:match(FormatPattern(copperFormat))) or 0)
end

-- Returns the faction and amount of one reputation gain line, or nil.
function Rules.ParseRep(text, gainFormat)
    if type(text) ~= "string" or type(gainFormat) ~= "string" then return nil end
    local faction, amount = text:match("^" .. FormatPattern(gainFormat) .. "$")
    amount = tonumber(amount)
    if not faction or faction == "" or not amount then return nil end
    return faction, amount
end

---------------------------------------------------------------------------------
-- Eviction
---------------------------------------------------------------------------------

-- Newest first: the tail is the oldest.
function Rules.TrimRuns(runs, cap)
    for i = #runs, cap + 1, -1 do runs[i] = nil end
end

function Rules.PushKill(record, at, took, runId, keep)
    record.n = (record.n or 0) + 1
    record.first = record.first or at
    record.at = record.at or {}
    record.took = record.took or {}
    record.run = record.run or {}
    if #record.at >= keep then
        table.remove(record.at, 1)
        table.remove(record.took, 1)
        table.remove(record.run, 1)
    end
    record.at[#record.at + 1] = at
    record.took[#record.took + 1] = took or false
    record.run[#record.run + 1] = runId
end

function Rules.FindRun(runs, id)
    if type(runs) ~= "table" then return nil end
    for i = 1, #runs do
        if runs[i].id == id then return runs[i] end
    end
    return nil
end

---------------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------------

function Rules.FormatTime(seconds)
    seconds = math.floor(tonumber(seconds) or 0)
    if seconds < 0 then seconds = 0 end
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor(seconds % 3600 / 60)
    local secs = seconds % 60
    if hours > 0 then return string.format("%d:%02d:%02d", hours, minutes, secs) end
    return string.format("%d:%02d", minutes, secs)
end

function Rules.Commas(n)
    local text = tostring(math.floor(n or 0))
    local grouped = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (grouped:gsub("^,", ""))
end

function Rules.PlainCoins(copper)
    copper = math.floor(tonumber(copper) or 0)
    if copper < 0 then copper = 0 end
    local parts = {}
    local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if gold > 0 then parts[#parts + 1] = gold .. "g" end
    if silver > 0 then parts[#parts + 1] = silver .. "s" end
    if rest > 0 then parts[#parts + 1] = rest .. "c" end
    if #parts == 0 then return "0c" end
    return table.concat(parts, " ")
end

---------------------------------------------------------------------------------
-- Best and records
---------------------------------------------------------------------------------

function Rules.IsBetter(run, best)
    if not run or (run.bosses or 0) < 1 then return false end
    if not best then return true end
    if run.bosses ~= best.bosses then return run.bosses > (best.bosses or 0) end
    return run.clear ~= nil and (best.clear == nil or run.clear < best.clear)
end

function Rules.KillTotals(kills, map, name)
    local count, best = 0, nil
    for _, record in pairs(kills or {}) do
        if record.map == map and record.name == name then
            count = count + (record.n or 0)
            if record.best and (not best or record.best < best) then best = record.best end
        end
    end
    return count, best
end

-- count and best are from before this kill.
function Rules.KillResult(count, best, took)
    if count == 0 then return "first" end
    if took and best and took < best then return "record" end
    return nil
end

-- One boss can carry two encounter ids, so rows join by name within a map.
function Rules.MergeKills(kills, map, keep)
    local rows, byName = {}, {}
    for enc, record in pairs(kills or {}) do
        if record.map == map and record.name then
            local row = byName[record.name]
            if not row then
                row = { enc = enc, name = record.name, n = 0, first = record.first, kills = {} }
                byName[record.name] = row
                rows[#rows + 1] = row
            end
            row.n = row.n + (record.n or 0)
            if record.first and (not row.first or record.first < row.first) then row.first = record.first end
            if record.best and (not row.best or record.best < row.best) then row.best = record.best end
            for i = 1, #(record.at or {}) do
                row.kills[#row.kills + 1] = {
                    at = record.at[i],
                    took = record.took and record.took[i] or false,
                    run = record.run and record.run[i],
                }
            end
        end
    end
    for _, row in ipairs(rows) do
        table.sort(row.kills, function(a, b) return a.at > b.at end)
        for i = #row.kills, keep + 1, -1 do row.kills[i] = nil end
    end
    table.sort(rows, function(a, b) return (a.first or 0) < (b.first or 0) end)
    return rows
end

function Rules.BetterItem(current, quality, won)
    quality = quality or 0
    if not won and quality < Rules.RARE then return false end
    return not current or quality > current
end

local LOOT_LINK = "(|c[^|]*|Hitem:%d+.-|h|r)"

function Rules.OwnLootLink(text, lootSelfFormat)
    if type(text) ~= "string" or type(lootSelfFormat) ~= "string" then return nil end
    local start = lootSelfFormat:match("^(.-)%%s")
    if not start or start == "" or text:find(start, 1, true) ~= 1 then return nil end
    return text:match(LOOT_LINK)
end

function Rules.LinkQuality(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("^|cnIQ(%d)"))
end

---------------------------------------------------------------------------------
-- Splits and pace
---------------------------------------------------------------------------------

function Rules.EncodeSplit(enc, at, pace, took)
    return enc .. "=" .. at .. "=" .. (pace or "") .. "=" .. (took or "")
end

function Rules.AppendSplit(text, enc, at, pace, took)
    local entry = Rules.EncodeSplit(enc, at, pace, took)
    if text and text ~= "" then return text .. "," .. entry end
    return entry
end

function Rules.DecodeSplits(text)
    local list = {}
    if type(text) ~= "string" then return list end
    for entry in text:gmatch("[^,]+") do
        local enc, at, pace, took = entry:match("^(%d+)=(%d+)=?(%-?%d*)=?(%d*)$")
        if enc then
            list[#list + 1] = {
                enc = tonumber(enc), at = tonumber(at), pace = tonumber(pace), took = tonumber(took),
            }
        end
    end
    return list
end

function Rules.NameSplits(list, kills, names)
    for _, split in ipairs(list) do
        local record = kills and kills[split.enc]
        split.name = record and record.name or (names and names[split.enc]) or nil
    end
    return list
end

local function SameBoss(a, b)
    return a.enc == b.enc or (a.name ~= nil and a.name == b.name)
end

function Rules.PaceAt(par, enc, name, elapsed)
    if not par then return nil end
    for _, split in ipairs(par) do
        if SameBoss(split, { enc = enc, name = name }) then return elapsed - split.at end
    end
    return nil
end

function Rules.ChoosePar(race, best, teammate, killsDone)
    if race then return race end
    if best then return best end
    if teammate and (killsDone or 0) == 0 then return teammate end
    return nil
end

---------------------------------------------------------------------------------
-- The boss list
---------------------------------------------------------------------------------

function Rules.LastKnown(journal, par)
    if journal and #journal > 0 then return journal[#journal] end
    if par and #par > 0 then return par[#par] end
    return nil
end

function Rules.IsFrozen(last, runSplits)
    if not last or #runSplits == 0 then return false end
    return SameBoss(runSplits[#runSplits], last)
end

function Rules.IsCleared(last, runSplits)
    if not last then return #runSplits > 0 end
    for _, split in ipairs(runSplits) do
        if SameBoss(split, last) then return true end
    end
    return false
end

-- Returns the rows and whether a list was known before this run's kills. A row
-- with no name stays out until its boss dies: the list never says "boss N".
function Rules.BossRows(journal, par, learned, runSplits)
    local rows = {}
    local function find(boss)
        for _, row in ipairs(rows) do
            if SameBoss(row, boss) then return row end
        end
        return nil
    end
    local function add(boss)
        local row = find(boss)
        if not row then
            row = { enc = boss.enc, name = boss.name }
            rows[#rows + 1] = row
        end
        row.name = row.name or boss.name
        return row
    end
    for _, boss in ipairs(journal or {}) do add(boss) end
    for _, split in ipairs(par or {}) do add(split).par = split.at end
    for _, boss in ipairs(learned or {}) do add(boss) end
    local known = #rows > 0
    for _, split in ipairs(runSplits or {}) do
        local row = add(split)
        row.done, row.pace, row.took = split.at, split.pace, split.took
        row.isNew = par ~= nil and row.par == nil
    end
    local named = {}
    for _, row in ipairs(rows) do
        if row.name then named[#named + 1] = row end
    end
    return named, known
end

function Rules.CapRows(rows, cap)
    if #rows <= cap then return rows, 0 end
    local shown = {}
    for i = 1, cap do shown[i] = rows[i] end
    return shown, #rows - cap
end

---------------------------------------------------------------------------------
-- Outcome and rollup
---------------------------------------------------------------------------------

function Rules.Outcome(run, best, cleared)
    if (run.bosses or 0) == 0 or not cleared then return { kind = "left" } end
    if not best then return { kind = "first" } end
    if Rules.IsBetter(run, best) then
        if run.bosses > (best.bosses or 0) then
            return { kind = "more", more = run.bosses - (best.bosses or 0) }
        end
        return { kind = "faster", gap = (best.clear or 0) - (run.clear or 0) }
    end
    if (run.clear or 0) < (best.clear or 0) then return { kind = "cleared" } end
    return { kind = "slower", gap = (run.clear or 0) - (best.clear or 0) }
end

function Rules.Rollup(runs, place)
    local count, inside, xp, coins = 0, 0, 0, 0
    for _, run in ipairs(runs or {}) do
        if Rules.PlaceIndex(run.map, run.name) == place then
            count = count + 1
            inside = inside + (run.inside or 0)
            xp = xp + (run.xp or 0)
            coins = coins + (run.coins or 0)
        end
    end
    local hours = inside / 3600
    return {
        count = count,
        xpHour = hours > 0 and xp / hours or 0,
        coinsHour = hours > 0 and coins / hours or 0,
        xpRun = count > 0 and xp / count or 0,
        coinsRun = count > 0 and coins / count or 0,
    }
end

function Rules.Short(n)
    n = n or 0
    if n >= 1000 then return string.format("%.1fk", n / 1000) end
    return tostring(math.floor(n))
end

function Rules.DropInWindow(dropAt, killAt)
    if type(dropAt) ~= "number" or type(killAt) ~= "number" then return false end
    return math.abs(dropAt - killAt) <= Rules.DROP_WINDOW
end

---------------------------------------------------------------------------------
-- Lines
---------------------------------------------------------------------------------

local function BossWord(n)
    return n == 1 and " more boss" or " more bosses"
end

function Rules.Headline(outcome, place, run, db, posted)
    local kind = outcome.kind
    if kind == "left" then
        if db.LeaveTime then return place .. ", left after " .. Rules.FormatTime(run.inside) .. "." end
        return place .. ", left early."
    end
    local head = place .. " cleared"
    if db.LeaveTime then head = head .. " in " .. Rules.FormatTime(run.clear) end
    if db.LeaveBest then
        if kind == "faster" then return head .. ", new best by " .. Rules.FormatTime(outcome.gap) .. "!" end
        if kind == "more" then return head .. ", new best with " .. outcome.more .. BossWord(outcome.more) .. "!" end
        if kind == "first" then return head .. (posted and ", first time here." or ", your first time here.") end
        if kind == "slower" and not posted then return head .. ", " .. Rules.FormatTime(outcome.gap) .. " off your best." end
    end
    return head .. "."
end

-- race, when set, is { who = name, clear = seconds }.
function Rules.ResultText(outcome, clear, race)
    local text
    if outcome.kind == "faster" then
        text = "New best by " .. Rules.FormatTime(outcome.gap)
    elseif outcome.kind == "more" then
        text = "New best with " .. outcome.more .. BossWord(outcome.more)
    elseif outcome.kind == "first" then
        text = "Cleared, your first time here"
    elseif outcome.kind == "slower" then
        text = "Cleared, " .. Rules.FormatTime(outcome.gap) .. " off your best"
    else
        text = "Cleared"
    end
    if race and race.clear then
        if outcome.kind == "first" then
            text = text .. ". " .. race.who .. "'s best was " .. Rules.FormatTime(race.clear)
        elseif race.clear < clear then
            text = text .. ". " .. race.who .. " still leads by " .. Rules.FormatTime(clear - race.clear)
        end
    end
    return text
end

local DEATHS_HEAD = "deaths: "

-- Once a scan fell back, only your own deaths are known, so the total is yours alone,
-- as the timer and the posted line already say.
function Rules.DeathTotal(run)
    local deaths = run.deaths or {}
    if run.deathFallback then return deaths.you or 0 end
    local total = 0
    for _, count in pairs(deaths) do total = total + count end
    return total
end

function Rules.DeathsText(run, posted, ownName)
    local deaths = run.deaths or {}
    if run.deathFallback then
        local own = deaths.you or 0
        local who = posted and ownName or (not posted and "you") or nil
        if own == 0 or not who then return nil end
        return own == 1 and (who .. " died once") or (who .. " died " .. own .. " times")
    end
    local list = {}
    local leftOut = false
    for name, count in pairs(deaths) do
        local isYou = name == "you"
        -- A post never says you, so an own name that reads secret leaves your row out.
        if isYou and posted and not ownName then
            leftOut = true
        else
            list[#list + 1] = { label = (isYou and posted and ownName) or name, count = count, you = isYou and not posted }
        end
    end
    if #list == 0 then return not leftOut and "no deaths" or nil end
    table.sort(list, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        if a.you ~= b.you then return a.you end
        return a.label < b.label
    end)
    local parts = {}
    for i, entry in ipairs(list) do parts[i] = entry.label .. " " .. entry.count end
    return DEATHS_HEAD .. table.concat(parts, ", ")
end

local function RepText(rep)
    local parts = {}
    for faction, amount in pairs(rep or {}) do
        if amount > 0 then parts[#parts + 1] = faction .. " +" .. Rules.Commas(amount) end
    end
    if #parts == 0 then return nil end
    table.sort(parts)
    return table.concat(parts, ", ")
end

-- opts: posted, ownName, total (a journal's boss count), coinText (shown coins).
function Rules.Facts(run, db, opts)
    local facts = {}
    local function add(text)
        if text then facts[#facts + 1] = text end
    end
    local bosses = run.bosses or 0
    if db.LeaveBosses and bosses > 0 then
        if opts.total then
            add(bosses .. " of " .. opts.total)
        else
            add(bosses == 1 and "1 boss" or (bosses .. " bosses"))
        end
    end
    local wipes = run.wipes or 0
    if db.LeaveWipes and wipes > 0 then add(wipes == 1 and "1 wipe" or (wipes .. " wipes")) end
    if db.LeaveDeaths then add(Rules.DeathsText(run, opts.posted, opts.ownName)) end
    if db.LeaveXP and (run.xp or 0) > 0 then add(Rules.Commas(run.xp) .. " XP") end
    if db.LeaveLevel and run.levelEnd and run.level and run.levelEnd > run.level then
        add("level " .. run.levelEnd)
    end
    if db.LeaveCoins and (run.coins or 0) > 0 then
        add(opts.posted and Rules.PlainCoins(run.coins) or (opts.coinText or Rules.PlainCoins(run.coins)))
    end
    if not opts.posted then
        if db.LeaveRep then add(RepText(run.rep)) end
        if db.LeaveRunsToLevel and (run.xp or 0) > 0 and (run.lastMax or 0) > (run.lastXP or 0) then
            local more = math.ceil((run.lastMax - run.lastXP) / run.xp)
            if more > 0 then add("about " .. more .. " more to the next level") end
        end
    end
    if db.LeaveItem then add(run.item) end
    return facts
end

function Rules.CardHead(outcome, name, run)
    local clear = Rules.FormatTime(run.clear)
    local kind = outcome.kind
    if kind == "faster" then return name .. ", " .. clear .. ", new best by " .. Rules.FormatTime(outcome.gap) end
    if kind == "more" then
        return name .. ", " .. clear .. ", new best with " .. outcome.more .. (outcome.more == 1 and " more boss" or " more bosses")
    end
    if kind == "first" then return name .. ", " .. clear .. ", your first time here" end
    if kind == "slower" then return name .. ", " .. clear .. ", " .. Rules.FormatTime(outcome.gap) .. " off your best" end
    if kind == "cleared" then return name .. ", " .. clear end
    return name .. ", left after " .. Rules.FormatTime(run.inside)
end

function Rules.CardSub(run, when)
    local parts = { when }
    if run.level then
        local rose = run.levelEnd and run.levelEnd > run.level
        parts[#parts + 1] = "Level " .. run.level .. (rose and (" to " .. run.levelEnd) or "")
    end
    parts[#parts + 1] = "Inside " .. Rules.FormatTime(run.inside)
    if run.number then parts[#parts + 1] = "Run " .. run.number .. " here" end
    return table.concat(parts, ". ") .. "."
end

local function HourRate(run)
    local inside = run.inside or 0
    if inside <= 0 then return nil end
    local parts = {}
    local xp = (run.xp or 0) / inside * 3600
    if xp > 0 then parts[#parts + 1] = Rules.Short(xp) .. " XP" end
    local coins = (run.coins or 0) / inside * 3600
    if coins >= 10000 then
        parts[#parts + 1] = Rules.PlainCoins(math.floor(coins / 10000 + 0.5) * 10000)
    elseif coins >= 100 then
        parts[#parts + 1] = Rules.PlainCoins(math.floor(coins / 100) * 100)
    end
    if #parts == 0 then return nil end
    return table.concat(parts, " and ") .. " per hour"
end

-- item is left out by the caller when the card's drops already list it.
function Rules.CardRest(run, coinText, item)
    local parts = {}
    local function add(text)
        if text then parts[#parts + 1] = text end
    end
    local wipes = run.wipes or 0
    local wipeText = wipes == 1 and "1 wipe" or (wipes .. " wipes")
    local deaths = Rules.DeathsText(run, false)
    if deaths == "no deaths" then
        add("No deaths, " .. (wipes == 0 and "no wipes" or wipeText))
    else
        if wipes > 0 then add(wipeText) end
        if deaths then add(deaths:sub(1, 1):upper() .. deaths:sub(2)) end
    end
    if (run.xp or 0) > 0 then add(Rules.Commas(run.xp) .. " XP") end
    if (run.coins or 0) > 0 then add(coinText or Rules.PlainCoins(run.coins)) end
    add(HourRate(run))
    add(RepText(run.rep))
    add(item)
    if #parts == 0 then return "" end
    return table.concat(parts, ". ") .. "."
end

local POST_MESSAGES = 2

local function PackLines(headline, facts, limit)
    local lines = {}
    local current, hasFact = headline, false
    for _, fact in ipairs(facts) do
        local joined = current .. (hasFact and ", " or " ") .. fact
        if #joined + 1 > limit then
            lines[#lines + 1] = current .. (hasFact and "." or "")
            current, hasFact = fact, true
        else
            current, hasFact = joined, true
        end
    end
    lines[#lines + 1] = current .. (hasFact and "." or "")
    return lines
end

local function PostFits(lines, limit)
    if #lines > POST_MESSAGES then return false end
    for _, line in ipairs(lines) do
        if #line > limit then return false end
    end
    return true
end

-- Only the deaths fact has no upper length; the others cannot fill two messages.
-- It lists the most deaths first, so a big wipe loses the names with the fewest.
function Rules.PostLines(headline, facts, limit)
    local lines = PackLines(headline, facts, limit)
    if PostFits(lines, limit) then return lines end
    local short, at = {}, nil
    for i, fact in ipairs(facts) do
        short[i] = fact
        if fact:sub(1, #DEATHS_HEAD) == DEATHS_HEAD then at = i end
    end
    if not at then return lines end
    local names = {}
    for name in (facts[at]:sub(#DEATHS_HEAD + 1) .. ", "):gmatch("(.-), ") do
        names[#names + 1] = name
    end
    for keep = #names - 1, 0, -1 do
        local parts = {}
        for i = 1, keep do parts[i] = names[i] end
        parts[keep + 1] = "+" .. (#names - keep) .. " more"
        short[at] = DEATHS_HEAD .. table.concat(parts, ", ")
        lines = PackLines(headline, short, limit)
        if PostFits(lines, limit) then return lines end
    end
    return lines
end

function Rules.PostChannel(inRaid, inInstanceGroup, inGroup)
    if inRaid then return "RAID" end
    if inInstanceGroup then return "INSTANCE_CHAT" end
    if inGroup then return "PARTY" end
    return nil
end

function Rules.AutoPostChannel(kind, inRaid, inInstanceGroup, inGroup)
    if kind ~= "party" or inRaid then return nil end
    return Rules.PostChannel(false, inInstanceGroup, inGroup)
end

---------------------------------------------------------------------------------
-- Hour count
---------------------------------------------------------------------------------

-- Time since leaving is the only bound: it keeps a recycled zone uid from matching, and
-- a long run that left for a repair is still the same copy.
function Rules.CanResume(left, now, hour)
    if type(left) ~= "number" then return false end
    local away = now - left
    return away >= 0 and away < hour
end

local COPY_KINDS = { Creature = true, Pet = true, GameObject = true, Vehicle = true, Cast = true }

-- type-0-server-instanceID-zoneUID-id-spawn: the zone uid names the copy, and
-- an instance id of 0 means outdoors.
function Rules.CopyFromGUID(guid)
    if type(guid) ~= "string" then return nil end
    local kind, instance, zone = guid:match("^(%a+)%-[^%-]*%-[^%-]*%-([^%-]*)%-([^%-]*)%-")
    if not kind or not COPY_KINDS[kind] then return nil end
    instance, zone = tonumber(instance), tonumber(zone)
    if not instance or instance == 0 or not zone or zone == 0 then return nil end
    return zone
end

function Rules.HourCount(list, now)
    local count, oldest = 0, nil
    for _, entry in ipairs(list or {}) do
        if type(entry.at) == "number" and now - entry.at < Rules.HOUR then
            count = count + 1
            if not oldest or entry.at < oldest then oldest = entry.at end
        end
    end
    local frees = oldest and (oldest + Rules.HOUR - now) or 0
    return count, frees
end

function Rules.PruneHour(list, now)
    for i = #list, 1, -1 do
        if type(list[i].at) ~= "number" or now - list[i].at >= Rules.HOUR then table.remove(list, i) end
    end
end

function Rules.TakeBackHour(list, at, map)
    for i = #list, 1, -1 do
        if list[i].at == at and list[i].map == map then
            table.remove(list, i)
            return true
        end
    end
    return false
end

-- before and count are the entries without and with the new one. The flag is only
-- read at an entry, so an age-out or a take-back since the last one re-arms it here.
-- Returns whether to print and the new noted state.
function Rules.HourWarning(before, count, noted)
    if before < Rules.HOUR_WARN_AT then noted = nil end
    if count < Rules.HOUR_WARN_AT then return false, nil end
    if noted then return false, true end
    return true, true
end

---------------------------------------------------------------------------------
-- Merging a re-entered copy
---------------------------------------------------------------------------------

local function AddCounts(into, from)
    for key, value in pairs(from or {}) do
        into[key] = (into[key] or 0) + value
    end
end

-- Folds a visit into the earlier run of the same copy. Both clocks keep every gap,
-- and a kill's elapsed and pace move onto the merged clock. parList is the earlier
-- run's par with its names; that par stays.
function Rules.MergeRun(run, open, kills, parList)
    local gap = (open.entered or 0) - (run.left or open.entered or 0)
    if gap < 0 then gap = 0 end
    local plain, openClockSkip = open.plainSkipped or 0, open.clockSkipped or 0
    local offset = 0
    run.skipped = (run.skipped or 0) + gap + (open.skipped or 0)
    run.plainSkipped = (run.plainSkipped or 0) + gap + plain
    if run.clockAt then
        local oldSkip = run.clockSkipped or 0
        if open.clockAt then
            -- A plain gap before the new visit's first pull is on neither of its clocks.
            offset = open.clockAt - run.clockAt - oldSkip - gap - (plain - openClockSkip)
        end
        run.clockSkipped = oldSkip + gap + plain
    elseif open.clockAt then
        run.clockAt = open.clockAt
        run.clockSkipped = openClockSkip
    end
    for _, split in ipairs(Rules.NameSplits(Rules.DecodeSplits(open.splits), kills, nil)) do
        local at = split.at + offset
        local pace = Rules.PaceAt(parList, split.enc, split.name, at)
        run.splits = Rules.AppendSplit(run.splits, split.enc, at, pace, split.took)
        run.clear = at
        if pace then run.pace = pace end
    end
    run.bosses = (run.bosses or 0) + (open.bosses or 0)
    run.wipes = (run.wipes or 0) + (open.wipes or 0)
    run.xp = (run.xp or 0) + (open.xp or 0)
    run.coins = (run.coins or 0) + (open.coins or 0)
    AddCounts(run.deaths, open.deaths)
    AddCounts(run.rep, open.rep)
    for member, class in pairs(open.team or {}) do run.team[member] = class end
    for enc, text in pairs(open.drops or {}) do run.drops[enc] = text end
    for enc, at in pairs(open.killTimes or {}) do
        run.killTimes = run.killTimes or {}
        run.killTimes[enc] = at
    end
    if open.item and (not run.item or (open.itemQuality or 0) > (run.itemQuality or 0)) then
        run.item, run.itemQuality = open.item, open.itemQuality
    end
    run.deathFallback = run.deathFallback or open.deathFallback
    run.teamSecret = run.teamSecret or open.teamSecret
    run.lastXP, run.lastMax = open.lastXP, open.lastMax
    run.seen, run.seenGhost = open.seen, open.seenGhost
    run.levelEnd = open.levelEnd
    run.left, run.inside = nil, nil
end

function Rules.RemapKillRuns(kills, from, to)
    for _, record in pairs(kills or {}) do
        for i, id in ipairs(record.run or {}) do
            if id == from then record.run[i] = to end
        end
    end
end

---------------------------------------------------------------------------------
-- Group deaths
---------------------------------------------------------------------------------

-- samples: { name, dead, feign, secret }. A secret read counts nobody, because a
-- wrong name on a posted line is worse than a missing one. Returns the names
-- newly dead and whether the run falls back to your own deaths.
function Rules.ApplyDeathScan(flags, samples, seedOnly)
    local deaths = {}
    for _, s in ipairs(samples) do
        if s.secret then return deaths, true end
    end
    for _, s in ipairs(samples) do
        if s.dead and not s.feign then
            if not flags[s.name] then
                flags[s.name] = true
                if not seedOnly then deaths[#deaths + 1] = s.name end
            end
        else
            flags[s.name] = nil
        end
    end
    return deaths, false
end

---------------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------------

local MIN_CLEAR, MAX_CLEAR, MAX_BOSSES = 60, 21600, 30
local MAX_DEATHS, MAX_LEVEL, MAX_NAME = 999, 100, 64

local function NameFits(name)
    return type(name) == "string" and name ~= "" and #name <= MAX_NAME and not name:find("[|:,=]")
end

function Rules.IsShareable(best)
    local clear, bosses = best and best.clear, best and best.bosses
    return type(clear) == "number" and clear >= MIN_CLEAR and clear <= MAX_CLEAR
        and type(bosses) == "number" and bosses >= 1 and bosses <= MAX_BOSSES
end

-- Boss names drop from the last boss back until the message fits. A boss with no
-- known name then shows only once it dies.
function Rules.EncodeBest(map, best, kills, names, limit)
    if not Rules.IsShareable(best) then return nil end
    local list = Rules.NameSplits(Rules.DecodeSplits(best.splits), kills, names)
    if #list ~= best.bosses then return nil end
    local head = string.format("R1:%d:%d:%d:%d:%d:%s:", map, best.clear, best.bosses, best.deaths or 0,
        best.level or 1, best.class or "UNKNOWN")
    for namedUpTo = #list, 0, -1 do
        local parts = {}
        for i, split in ipairs(list) do
            local pair = split.enc .. "=" .. split.at
            if i <= namedUpTo and NameFits(split.name) then pair = pair .. "=" .. split.name end
            parts[i] = pair
        end
        local message = head .. table.concat(parts, ",")
        if #message <= limit then return message end
    end
    return nil
end

local function SplitFields(text)
    local fields, from = {}, 1
    while true do
        local at = text:find(":", from, true)
        if not at then
            fields[#fields + 1] = text:sub(from)
            return fields
        end
        fields[#fields + 1] = text:sub(from, at - 1)
        from = at + 1
    end
end

local function Whole(text, low, high)
    if type(text) ~= "string" or not text:match("^%d+$") then return nil end
    local n = tonumber(text)
    if n < low or n > high then return nil end
    return n
end

local function ParseSplits(text, clear, bosses)
    local splits, last = {}, -1
    for pair in text:gmatch("[^,]+") do
        local enc, at, name = pair:match("^(%d+)=(%d+)=(.+)$")
        if not enc then
            enc, at = pair:match("^(%d+)=(%d+)$")
        end
        enc, at = tonumber(enc), tonumber(at)
        if not enc or enc < 1 or not at or at > clear or at < last then return nil end
        if name and not NameFits(name) then return nil end
        last = at
        splits[#splits + 1] = { enc = enc, at = at, name = name }
    end
    if #splits ~= bosses or last ~= clear then return nil end
    return splits
end

local function ParseBest(f)
    if #f ~= 8 then return nil end
    local map = Whole(f[2], 1, 2147483647)
    local clear = Whole(f[3], MIN_CLEAR, MAX_CLEAR)
    local bosses = Whole(f[4], 1, MAX_BOSSES)
    local deaths = Whole(f[5], 0, MAX_DEATHS)
    local level = Whole(f[6], 1, MAX_LEVEL)
    local class = f[7]
    if not (map and clear and bosses and deaths and level) or not class:match("^%u+$") then return nil end
    local splits = ParseSplits(f[8], clear, bosses)
    if not splits then return nil end
    return { kind = "R1", map = map, clear = clear, bosses = bosses, deaths = deaths, level = level, class = class, splits = splits }
end

local function ParseKill(f)
    if #f ~= 5 then return nil end
    local map = Whole(f[2], 1, 2147483647)
    local enc = Whole(f[3], 1, 2147483647)
    local elapsed = Whole(f[4], 0, MAX_CLEAR)
    if not (map and enc and elapsed) then return nil end
    local pace
    if f[5] ~= "" then
        if not f[5]:match("^%-?%d+$") then return nil end
        pace = tonumber(f[5])
        if math.abs(pace) > MAX_CLEAR then return nil end
    end
    return { kind = "K1", map = map, enc = enc, elapsed = elapsed, pace = pace }
end

function Rules.ParseMessage(text)
    if type(text) ~= "string" then return nil end
    local f = SplitFields(text)
    if f[1] == "R1" then return ParseBest(f) end
    if f[1] == "K1" then return ParseKill(f) end
    if f[1] == "Q1" and #f == 2 then
        local map = Whole(f[2], 1, 2147483647)
        return map and { kind = "Q1", map = map } or nil
    end
    return nil
end

function Rules.RouteMessage(kind, channel)
    if channel == "GUILD" then
        if kind == "R1" or kind == "Q1" then return "board" end
        return nil
    end
    if channel == "PARTY" or channel == "INSTANCE_CHAT" then
        if kind == "R1" or kind == "K1" then return "live" end
    end
    return nil
end

-- Every exact string your own sender can be. With surnames on, a dash after a bare
-- first name marks a surname, so only a whole name takes a realm, and another player's
-- "First-Surname" is never yours because that surname equals your realm.
function Rules.OwnSenders(name, surnames, sep, realms)
    local own = { [name] = true }
    local at = surnames and name:find(sep, 1, true)
    local dashed
    if at then
        local first = name:sub(1, at - 1)
        dashed = first .. "-" .. name:sub(at + #sep)
        own[first] = true
        own[dashed] = true
    end
    for _, realm in ipairs(realms) do
        own[name .. "-" .. realm] = true
        if dashed then own[dashed .. "-" .. realm] = true end
    end
    return own
end

-- own is the set from OwnSenders. Nil means your own name cannot be read, which proves
-- nobody else, so the message counts as yours and is refused.
function Rules.IsOwnSender(sender, own)
    if type(sender) ~= "string" or sender == "" or not own then return true end
    return own[sender] == true
end

-- The name to show for a sender. With surnames on, a dash after a whole name marks a
-- realm, and a dash after a first name marks the surname, with any further dash marking
-- a realm. With surnames off, the first dash marks a realm.
function Rules.SenderName(sender, surnames, sep)
    local head, second = sender:match("^([^%-]+)%-([^%-]+)")
    if not head then return sender end
    if not surnames or head:find(sep, 1, true) then return head end
    return head .. sep .. second
end

local function PartText(part)
    return part.name .. " " .. part.tail
end

-- Cuts the name, never the tail, and backs off a cut that would split a character.
local function CutPart(part, limit)
    local text = PartText(part)
    if #text <= limit then return text end
    local name = part.name
    local cut = math.max(0, limit - #part.tail - 4)
    while cut > 0 do
        local nextByte = name:byte(cut + 1)
        if not nextByte or nextByte < 128 or nextByte >= 192 then break end
        cut = cut - 1
    end
    return name:sub(1, cut) .. "... " .. part.tail
end

-- Lists { name, tail } parts up to limit bytes and counts the rest as "+N", so a row
-- too narrow for long names still shows its count. The first part always shows, cut to
-- the limit, so a long first name cannot push the count out of the row.
function Rules.FitParts(parts, limit)
    local kept, used = {}, 0
    for i, part in ipairs(parts) do
        local text = i == 1 and CutPart(part, limit) or PartText(part)
        used = used + #text + (i > 1 and 2 or 0)
        if i > 1 and used > limit then
            return table.concat(kept, ", ") .. " +" .. (#parts - i + 1)
        end
        kept[i] = text
    end
    return table.concat(kept, ", ")
end

-- Bytes do not say how wide a row draws, so measure decides. The limit shrinks until the
-- whole row fits maxWidth, or reaches smallest: a cut name, one pace and the count.
function Rules.FitRow(parts, start, smallest, maxWidth, measure)
    local limit = start
    local text = Rules.FitParts(parts, limit)
    while limit > smallest and measure(text) > maxWidth do
        limit = math.max(smallest, limit - 4)
        text = Rules.FitParts(parts, limit)
    end
    return text
end

---------------------------------------------------------------------------------
-- Board
---------------------------------------------------------------------------------

local BOARD_TOP, BOARD_MAPS, NAMES_MAX = 5, 100, 500

function Rules.BoardRows(entry)
    local rows = {}
    for sender, row in pairs(entry and entry.rows or {}) do
        local copy = {}
        for key, value in pairs(row) do copy[key] = value end
        copy.sender = sender
        rows[#rows + 1] = copy
    end
    table.sort(rows, function(a, b)
        if Rules.IsBetter(a, b) then return true end
        if Rules.IsBetter(b, a) then return false end
        return a.sender < b.sender
    end)
    return rows
end

function Rules.BoardAdd(board, map, sender, row, now)
    local entry = board[map]
    if not entry then
        entry = { rows = {} }
        board[map] = entry
    end
    entry.at = now
    entry.rows[sender] = row
    local rows = Rules.BoardRows(entry)
    for i = BOARD_TOP + 1, #rows do entry.rows[rows[i].sender] = nil end
    -- The map just updated never gives way, even on a tied or earlier clock.
    local count, oldest, oldestAt = 0, nil, nil
    for key, other in pairs(board) do
        count = count + 1
        if key ~= map and (not oldestAt or (other.at or 0) < oldestAt) then oldest, oldestAt = key, other.at or 0 end
    end
    if count > BOARD_MAPS and oldest then board[oldest] = nil end
end

function Rules.AddName(names, enc, name)
    if names[enc] then
        names[enc] = name
        return
    end
    local count = 0
    for _ in pairs(names) do count = count + 1 end
    if count < NAMES_MAX then names[enc] = name end
end

-- A heard best's splits as stored text. The boss names it carries are learned into
-- names, when there is a table to learn them into.
function Rules.HeardSplits(splits, names)
    local text
    for _, split in ipairs(splits) do
        text = Rules.AppendSplit(text, split.enc, split.at)
        if split.name and names then Rules.AddName(names, split.enc, split.name) end
    end
    return text
end

function Rules.TakesRecord(row, prior, mine)
    if not mine or not Rules.IsBetter(row, mine) then return false end
    return not prior or Rules.IsBetter(row, prior)
end

-- The best of a sender's row and the value already announced for them, so a worse
-- report in between, or the top 5 dropping the row, cannot repeat an announcement.
-- An older save has no told list.
function Rules.BoardPrior(entry, sender)
    if not entry then return nil end
    local row, told = entry.rows[sender], entry.told and entry.told[sender]
    if row and told then return Rules.IsBetter(told, row) and told or row end
    return row or told
end

local TOLD_MAX = 20

-- Kept apart from the rows, so eviction from the top 5 cannot repeat an announcement.
function Rules.BoardTold(entry, sender, row, now)
    if not entry then return end
    entry.told = entry.told or {}
    entry.told[sender] = { bosses = row.bosses, clear = row.clear, at = now }
    local count, oldest, oldestAt = 0, nil, nil
    for key, told in pairs(entry.told) do
        count = count + 1
        if not oldestAt or (told.at or 0) < oldestAt then oldest, oldestAt = key, told.at or 0 end
    end
    if count > TOLD_MAX and oldest then entry.told[oldest] = nil end
end

-- Bests waiting to send, one per dungeon, as map id keys. An older save held a single
-- one as { map = id }, which reads the same.
function Rules.PendingMaps(pending)
    local maps = {}
    if type(pending) ~= "table" then return maps end
    for key, value in pairs(pending) do
        if key == "map" and type(value) == "number" then
            maps[#maps + 1] = value
        elseif type(key) == "number" and value == true then
            maps[#maps + 1] = key
        end
    end
    table.sort(maps)
    return maps
end

function Rules.PendingAdd(pending, map)
    local out = {}
    for _, other in ipairs(Rules.PendingMaps(pending)) do out[other] = true end
    out[map] = true
    return out
end

-- Clear History deletes the kills that held the open run's boss names, so those names
-- stay even at the cap: each one missing takes the place of a name the run does not need.
function Rules.KeepNames(names, splits)
    local wanted = {}
    for _, split in ipairs(splits) do
        if split.name then wanted[split.enc] = split.name end
    end
    for enc, name in pairs(wanted) do
        if not names[enc] then
            local count = 0
            for _ in pairs(names) do count = count + 1 end
            if count >= NAMES_MAX then
                for other in pairs(names) do
                    if not wanted[other] then
                        names[other] = nil
                        break
                    end
                end
            end
        end
        names[enc] = name
    end
end

function Rules.NearLevel(level, mine)
    if type(level) ~= "number" or type(mine) ~= "number" then return false end
    return math.abs(level - mine) <= 3
end

---------------------------------------------------------------------------------
-- Send gates
---------------------------------------------------------------------------------

local REPLY_GAP, ASK_GAP = 30, 60
local RESULT_SUCCESS, RESULT_THROTTLE, RESULT_CHANNEL_THROTTLE, RESULT_LOCKDOWN = 0, 3, 8, 11

function Rules.ReplyDecision(hasBest, inside, now, lastReply)
    if not hasBest or inside then return false end
    return not lastReply or now - lastReply >= REPLY_GAP
end

function Rules.AskDecision(inside, now, lastAsk)
    if inside then return false end
    return not lastAsk or now - lastAsk >= ASK_GAP
end

function Rules.BoardSendDecision(locked, inCombat, inside, inGuild)
    if locked or inCombat or inside then return "hold" end
    if not inGuild then return "drop" end
    return "send"
end

function Rules.BoardResultDecision(ok, result)
    if not ok then return "drop" end
    if result == RESULT_SUCCESS then return "done" end
    if result == RESULT_LOCKDOWN or result == RESULT_THROTTLE or result == RESULT_CHANNEL_THROTTLE then return "hold" end
    return "drop"
end

function Rules.PaceSendDecision(locked, inCombat)
    if locked then return "drop" end
    if inCombat then return "wait" end
    return "send"
end

-- runId is the run a queued message was made for. Never a raid, and nothing outlives
-- its run, even into a new run in the same dungeon or a merge into an earlier one.
function Rules.PaceAllowed(enabled, open, runId)
    if not enabled or not open or open.kind ~= "party" then return false end
    if type(open.map) ~= "number" or open.map == 0 then return false end
    return runId == nil or runId == open.id
end

-- Any valid message reaches this memory, so a sender's word cannot decide its size.
function Rules.HeardAdd(heard, sender, row, now, cap)
    row.heardAt = now
    heard[sender] = row
    local count, oldest, oldestAt = 0, nil, nil
    for key, other in pairs(heard) do
        count = count + 1
        if not oldestAt or other.heardAt < oldestAt then oldest, oldestAt = key, other.heardAt end
    end
    if count > cap then heard[oldest] = nil end
end

-- A merge makes the visit part of the earlier run, so what the visit heard moves too.
function Rules.RemapHeardRuns(heard, from, to)
    for _, row in pairs(heard) do
        if row.run == from then row.run = to end
    end
end
