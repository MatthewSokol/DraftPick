-- Draft Pick: the board's dungeon selector. The Group Finder search can cover several
-- dungeons (or a whole category), and players list for several at once. Picking one
-- dungeon keeps only listings that include it (optionally: only listings for just that
-- one), and ranks for it alone: kill XP, distance from its entrance, its traits.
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

-- The picked dungeon's activity id while it's in the current results, else nil (all).
function ns.PickedDungeon()
    local id = DB().dungeon
    if id and Counts()[id] then return id end
    return nil
end

function ns.SetPickedDungeon(id) DB().dungeon = (id and id ~= 0) and id or nil end

-- "Only dungeons for my level" (on unless unticked; the board's Dungeon list and the Goals
-- tab's): leave out dungeons whose last boss (else top level) is gray for you and ones you're
-- more than 2 levels under. A dungeon with no known range always counts.
function ns.OnlyMyLevel() return not (DraftPickDB and DraftPickDB.allDungeons) end
function ns.LevelFits(min, max, top)
    if type(min) ~= "number" or min <= 0 then return true end
    local level = UnitLevel("player") or 1
    if level < min - 2 then return false end
    return ns.GrayLevel(level) < (top or max or min)
end
local levelListeners = {}
function ns.OnLevelFilter(fn) levelListeners[#levelListeners + 1] = fn end
function ns.SetOnlyMyLevel(on)
    DraftPickDB.allDungeons = (not on) or nil
    for _, fn in ipairs(levelListeners) do pcall(fn) end
    if ns.RefreshSettings then ns.RefreshSettings() end
    if ns.RefreshBoard then ns.RefreshBoard() end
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
    local list = { { value = 0, text = "All dungeons", tip = "Everyone in your Group Finder search." } }
    local only = ns.OnlyMyLevel()
    for id in pairs(counts) do
        if not only or id == DB().dungeon or Fits(id) then ids[#ids + 1] = id end
    end
    table.sort(ids, function(a, b) return Name(a) < Name(b) end)
    for _, id in ipairs(ids) do
        list[#list + 1] = { value = id, text = ("%s (%d)"):format(Name(id), counts[id]),
            tip = "Only players and groups listed for " .. Name(id) .. ". Ranked for it: kill XP, distance from its entrance." }
    end
    return list
end

function ns.PickedDungeonText()
    local id = ns.PickedDungeon()
    if id then return Name(id) end
    return (next(Counts()) or (ns.IsDemo and ns.IsDemo())) and "All dungeons" or NO_CATEGORY
end

-- Whether a listing (its activity ids) is for dungeon id.
local function ListedFor(activities, id, only)
    if only and #activities ~= 1 then return false end
    for _, a in ipairs(activities) do if a == id then return true end end
    return false
end

-- Keeps the listings (each with .activities) for the picked dungeon. No pick: all of them.
-- Returns the kept list and how many were left out.
function ns.FilterByDungeon(list)
    local id = ns.PickedDungeon()
    if not id then return list, 0 end
    local only, out = ns.OnlyThisDungeon(), {}
    for _, e in ipairs(list) do
        if ListedFor(e.activities or {}, id, only) then out[#out + 1] = e end
    end
    return out, #list - #out
end
