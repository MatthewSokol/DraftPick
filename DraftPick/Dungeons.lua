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
local function Counts()
    local n = {}
    local results = LFGBrowseFrame and LFGBrowseFrame.results
    if type(results) ~= "table" or not ns.Readable(results) then return n end
    for _, rid in ipairs(results) do
        local info = ns.Readable(rid) and C_LFGList.GetSearchResultInfo(rid)
        for _, id in ipairs(ns.ReadActivities(info)) do n[id] = (n[id] or 0) + 1 end
    end
    return n
end

-- The picked dungeon's activity id while it's in the current results, else nil (all).
function ns.PickedDungeon()
    local id = DB().dungeon
    if id and Counts()[id] then return id end
    return nil
end

function ns.SetPickedDungeon(id) DB().dungeon = (id and id ~= 0) and id or nil end
function ns.OnlyThisDungeon() return DB().onlyDungeon and true or false end
function ns.SetOnlyThisDungeon(on) DB().onlyDungeon = on and true or nil end

-- The dropdown's choices: all, then each dungeon in the results with how many listed for it.
function ns.DungeonChoices()
    local list = { { value = 0, text = "All dungeons", tip = "Everyone in your Group Finder search." } }
    local counts, ids = Counts(), {}
    for id in pairs(counts) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return Name(a) < Name(b) end)
    for _, id in ipairs(ids) do
        list[#list + 1] = { value = id, text = ("%s (%d)"):format(Name(id), counts[id]),
            tip = "Only players and groups listed for " .. Name(id) .. ". Ranked for it: kill XP, distance from its entrance." }
    end
    return list
end

function ns.PickedDungeonText()
    local id = ns.PickedDungeon()
    return id and Name(id) or "All dungeons"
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
