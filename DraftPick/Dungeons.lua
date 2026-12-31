-- Draft Pick: the board's dungeon selector. The Group Finder search can cover several
-- dungeons (or a whole category), and players list for several at once. Picking one
-- dungeon or more keeps only listings that include one of them (optionally: only listings
-- for nothing else), and ranks for them alone: kill XP, distance from their entrances.
local _, ns = ...

local function DB() DraftPickCharDB = DraftPickCharDB or {}; return DraftPickCharDB end

-- A listing's activity ids (readable ones only), or an empty list.
function ns.ReadActivities(info)
    local out, ids = {}, type(info) == "table" and ns.Readable(info) and info.activityIDs
    if type(ids) ~= "table" or not ns.Readable(ids) then return out end
    for _, id in ipairs(ids) do
        if ns.Readable(id) and type(id) == "number" then out[#out + 1] = id end
    end
    return out
end

local function Name(id)
    local n = C_LFGList.GetActivityFullName and C_LFGList.GetActivityFullName(id)
    return (ns.Readable(n) and type(n) == "string" and n ~= "") and n or ("Dungeon " .. id)
end

-- How many listings in the current results include each dungeon: { [id] = count }.
-- Kept for the rest of the frame while it is the same results table: ranking asks for every player.
local counted, countedOf, countedAt
function ns.ForgetDungeons() counted = nil end
local function Counts()
    local n = {}
    local demo = ns.IsDemo and ns.IsDemo() and ns.DemoDungeon()
    if demo then n[demo] = ns.DemoListings(); return n end
    for _, id in ipairs(ns.WindowActivities and ns.WindowActivities() or {}) do n[id] = 0 end -- 2.0's window: pick before you search
    local results = LFGBrowseFrame and LFGBrowseFrame.results
    if type(results) ~= "table" or not ns.Readable(results) then return n end
    if counted and countedOf == results and countedAt == GetTime() then return counted end
    for _, rid in ipairs(results) do
        local info = ns.Readable(rid) and C_LFGList.GetSearchResultInfo(rid)
        for _, id in ipairs(ns.ReadActivities(info)) do n[id] = (n[id] or 0) + 1 end
    end
    for id, k in pairs(ns.DraftCounts and ns.DraftCounts() or {}) do n[id] = (n[id] or 0) + k end
    counted, countedOf, countedAt = n, results, GetTime()
    return n
end

-- Your picks: { [activity id] = true }. Up to 1.5.0 there was one, in .dungeon.
local function Picks()
    local db = DB()
    if db.dungeon then db.dungeons, db.dungeon = { [db.dungeon] = true }, nil end
    return db.dungeons or {}
end
function ns.DungeonPicked(id) return Picks()[id] == true end

local function AllText() return ns.WindowAllText and ns.WindowAllText() or "All dungeons" end

-- The picked dungeons' activity ids that are in the current results, by name; none: all dungeons.
function ns.PickedDungeons()
    local out = {}
    if next(Picks()) == nil then return out end
    local counts = Counts()
    for id in pairs(Picks()) do if counts[id] then out[#out + 1] = id end end
    if #out > 1 then table.sort(out, function(a, b) return Name(a) < Name(b) end) end
    return out
end
-- The picked dungeon when it's just one, else nil.
function ns.PickedDungeon()
    local ids = ns.PickedDungeons()
    return #ids == 1 and ids[1] or nil
end

-- Ticks a dungeon in the list, or unticks it. 0: all dungeons (no picks).
function ns.TogglePickedDungeon(id)
    local picks = Picks()
    if id == 0 then picks = {} else picks[id] = not picks[id] or nil end
    DB().dungeons = next(picks) and picks or nil
end

-- "Only dungeons for my level" (on unless unticked; the board's Dungeon list and the
-- Group goals window's): leave out dungeons whose last boss (else top level) is gray for you and ones you're
-- more than 2 levels under. A dungeon with no known range always counts.
function ns.OnlyMyLevel() return not (DraftPickDB and DraftPickDB.allDungeons) end
function ns.LevelFits(min, max, top)
    if type(min) ~= "number" or min <= 0 then return true end
    local level = UnitLevel("player") or 1
    if level < min - 2 then return false end
    return ns.GrayLevel(level) < (top or max or min)
end
function ns.SetOnlyMyLevel(on)
    DraftPickDB.allDungeons = (not on) or nil
    if ns.RefreshSettings then ns.RefreshSettings() end
    if ns.RefreshBoard then ns.RefreshBoard() end
end

-- The dungeons with goals, for the Group goals window's list: only those for your level when that's
-- ticked, and keep (the one shown).
function ns.GoalDungeonChoices(keep)
    local list = {}
    for _, d in ipairs(ns.GoalDungeons()) do
        if d.key == keep or not ns.OnlyMyLevel() or ns.LevelFits(d.min, d.max, ns.GoalTopBossLevel(d.key)) then
            local range = d.min and (d.max and d.max ~= d.min and (" (%d-%d)"):format(d.min, d.max) or (" (%d)"):format(d.min)) or ""
            list[#list + 1] = { value = d.key, text = d.key .. range }
        end
    end
    return list
end

local function Fits(id)
    local info = C_LFGList.GetActivityInfoTable and C_LFGList.GetActivityInfoTable(id)
    if type(info) ~= "table" or not ns.Readable(info) then return true end
    local top = ns.GoalTopBossLevel and ns.GoalKey and ns.GoalTopBossLevel(ns.GoalKey(Name(id)))
    return ns.LevelFits(info.minLevelSuggestion, info.maxLevelSuggestion, top)
end
function ns.OnlyThisDungeon() return DB().onlyDungeon and true or false end
function ns.SetOnlyThisDungeon(on) DB().onlyDungeon = on and true or nil end

local NO_CATEGORY = "|cffff9020Pick Dungeons first|r"
local NO_CATEGORY_TIP = "Nothing in the Group Finder's search is listed for a dungeon. In the Group Finder, set Category to Dungeons; the dungeons listed then show here."

-- The dropdown's choices: all, then each dungeon in the results with how many listed for it.
function ns.DungeonChoices()
    ns.ForgetDungeons() -- opening the list counts again
    local counts, ids = Counts(), {}
    if not next(counts) and not (ns.IsDemo and ns.IsDemo()) then -- nothing listed for a dungeon: usually no category yet
        return { { value = 0, text = NO_CATEGORY, tip = NO_CATEGORY_TIP } }
    end
    local list = { { value = 0, text = AllText(), tip = "Everyone in your Group Finder search." } }
    local only = ns.OnlyMyLevel()
    for id in pairs(counts) do
        if not only or ns.DungeonPicked(id) or Fits(id) then ids[#ids + 1] = id end
    end
    table.sort(ids, function(a, b) return Name(a) < Name(b) end)
    for _, id in ipairs(ids) do
        list[#list + 1] = { value = id, text = ("%s (%d)"):format(Name(id), counts[id]),
            tip = "Only players and groups listed for " .. Name(id) .. ", or another dungeon you tick. Ranked for those: kill XP, distance from the entrance." }
    end
    return list
end

function ns.PickedDungeonText()
    local ids = ns.PickedDungeons()
    if ids[1] then return Name(ids[1]) .. (#ids > 1 and " +" .. (#ids - 1) or "") end
    return (next(Counts()) or (ns.IsDemo and ns.IsDemo())) and AllText() or NO_CATEGORY
end

-- Whether a listing (its activity ids) is for one of the dungeons in want, and (only) for
-- nothing else.
local function ListedFor(activities, want, only)
    local any = false
    for _, a in ipairs(activities) do
        if want[a] then any = true elseif only then return false end
    end
    return any
end

-- Keeps the listings (each with .activities) for the picked dungeons. No pick: all of them.
-- Returns the kept list and how many were left out.
function ns.FilterByDungeon(list)
    local want, only, out = {}, ns.OnlyThisDungeon(), {}
    for _, id in ipairs(ns.PickedDungeons()) do want[id] = true end
    if next(want) == nil then return list, 0 end
    for _, e in ipairs(list) do
        if ListedFor(e.activities or {}, want, only) then out[#out + 1] = e end
    end
    return out, #list - #out
end
