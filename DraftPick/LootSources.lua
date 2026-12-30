-- Draft Pick: the loot addons goals are merged from. GoalData.lua reads DungeonJournal and
-- DungeonMaster; this file adds AtlasLoot and AllTheThings (their tables are read in game, none of
-- their data ships). LootPage.lua lists every source, and whether it was read.
local _, ns = ...

local ATLAS = "AtlasLootClassic_DungeonsAndRaids"
local entered = false -- in the world: AllTheThings has its settings, so its data can be asked for

local function Plain(s)
    if type(s) ~= "string" then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
end
local function Area(id) return type(id) == "number" and C_Map and C_Map.GetAreaInfo and Plain(C_Map.GetAreaInfo(id)) or nil end

-- A list with gaps or false entries, in order: only its tables.
local function Tables(t)
    local last, out = 0, {}
    for i in pairs(type(t) == "table" and t or {}) do if type(i) == "number" and i > last then last = i end end
    for i = 1, last do if type(t[i]) == "table" then out[#out + 1] = t[i] end end
    return out
end

-- AtlasLoot: { [key] = { name, MapID (an area), LevelRange = { enter, min, max }, items = { { name,
-- [difficulty] = { { position, item } } } } } }. It loads that part itself at login, by default.
local function AtlasData()
    local a = _G.AtlasLoot
    local db = type(a) == "table" and type(a.ItemDB) == "table" and a.ItemDB.Storage
    return type(db) == "table" and type(db[ATLAS]) == "table" and db[ATLAS] or nil
end
local function ReadAtlas(data)
    local out = {}
    for key, d in pairs(data) do
        if type(d) == "table" and type(d.items) == "table" and key ~= "WorldBosses" then
            local name = Plain(d.name) or Area(d.MapID)
            local range = type(d.LevelRange) == "table" and d.LevelRange or {}
            local e = { name = name and name:gsub(" %- ", ": "), min = range[2], max = range[3], raid = (range[2] or 60) >= 60 or nil, bosses = {} }
            for _, b in ipairs(Tables(d.items)) do
                local boss = Plain(b.name) or ""
                -- (not its shared lists of keys and sets, shops, or quest rewards)
                if b.name and not b.IgnoreAsSource and (b.TableType or 1) == 1 and not boss:find("Quest", 1, true) then
                    local trash = boss:find("^Trash") ~= nil
                    local g = { name = trash and "Trash" or boss, trash = trash, ids = {} }
                    for diff, rows in pairs(b) do
                        for _, row in ipairs(type(diff) == "number" and Tables(rows) or {}) do
                            if type(row[2]) == "number" then g.ids[#g.ids + 1] = row[2] end
                        end
                    end
                    e.bosses[#e.bosses + 1] = g
                end
            end
            if e.name then out[#out + 1] = e end
        end
    end
    return out
end

-- AllTheThings: a tree of groups ({ g = children, and instanceID, npcID, headerID, questID or
-- itemID }). Read with rawget: its other fields are looked up from the game when asked for.
local instances
local function AttData()
    if instances then return instances end
    local app = _G.AllTheThings
    if not entered or type(app) ~= "table" or type(app.GetDatabaseRoot) ~= "function" then return nil end
    local root = app:GetDatabaseRoot()
    for _, c in ipairs(type(root) == "table" and rawget(root, "g") or {}) do
        if rawget(c, "RootCategory") == "Instances" then instances = c end
    end
    return instances
end
local function ReadAtt(data)
    local app, out = _G.AllTheThings, {}
    local build = select(4, GetBuildInfo())
    local zoneDrops = type(app.HeaderConstants) == "table" and app.HeaderConstants.ZONE_DROPS
    local function Known(id) local n = app.GetKnownNPCName and app.GetKnownNPCName(id); return ns.Readable(n) and Plain(n) or nil end
    local function Walk(node, e, group)
        for _, c in ipairs(rawget(node, "g") or {}) do
            local item = rawget(c, "itemID")
            local later = rawget(c, "awp")
            if rawget(c, "u") or (type(later) == "number" and later > build) then -- not in the game (yet)
            elseif not e and rawget(c, "instanceID") then
                local range = rawget(c, "lvl")
                local min = type(range) == "table" and range[1] or range
                local areas = rawget(c, "zoneTextAreaIDs")
                local d = { name = Area(rawget(c, "zoneTextAreaID")) or Area(type(areas) == "table" and areas[1]), min = tonumber(min),
                    raid = rawget(c, "isRaid") and true or nil, bosses = {} }
                Walk(c, d)
                if d.name then out[#out + 1] = d end
            elseif item then
                if e and type(item) == "number" and not rawget(c, "cost") then
                    if not group then group = { name = "Trash", trash = true, ids = {} }; e.bosses[#e.bosses + 1] = group end
                    group.ids[#group.ids + 1] = item
                end
            elseif not rawget(c, "questID") then
                local npc, g = rawget(c, "npcID"), group
                if e and type(npc) == "number" then g = { name = Known(npc), ids = {} }
                elseif e and rawget(c, "objectID") then g = { name = "Chest", ids = {} }
                elseif e and rawget(c, "headerID") then
                    local trash = zoneDrops and rawget(c, "headerID") == zoneDrops
                    g = { name = trash and "Trash" or "Other drops", trash = true, ids = {} }
                end
                if e and g ~= group then e.bosses[#e.bosses + 1] = g end
                Walk(c, e, g)
            end
        end
    end
    Walk(data)
    return out
end

ns.LOOT_SOURCES = { -- the first that lists an item is the one its tooltip names
    { text = "DungeonJournal", folder = "ForeverDungeonJournal", data = function() return ns.LootTables() end },
    { text = "DungeonMaster", folder = "DungeonMaster", data = function() return select(2, ns.LootTables()) end },
    { text = "AtlasLoot", folder = "AtlasLootClassic", data = AtlasData, read = ReadAtlas,
        waiting = "On, but its dungeon lists aren't loaded. Open AtlasLoot once." },
    { text = "AllTheThings", folder = "AllTheThings", data = AttData, read = ReadAtt, waiting = "On, but still loading its data." },
}

-- Merging --------------------------------------------------------------------------------------

-- Which of the known dungeons (DungeonJournal's and DungeonMaster's: { [key] = { [item] = boss } })
-- shares the most of these items, how many, and whose boss drops most of them.
local function Closest(ids, known, only)
    local best, most, boss = nil, 0, nil
    for key, set in pairs(known) do
        if not only or only[key] then
            local n, by = 0, {}
            for _, id in ipairs(ids) do
                local b = set[id]
                if b then n = n + 1; by[b] = (by[b] or 0) + 1 end
            end
            if n > most or (n == most and n > 0 and key < best) then
                best, most, boss = key, n, nil
                for b, c in pairs(by) do if not boss or c > by[boss] or (c == by[boss] and b < boss) then boss = b end end
            end
        end
    end
    return best, most, boss
end

-- One dungeon of theirs into ours: by name, else by the items it shares. One they have whole and
-- we have in parts (Scarlet Monastery, Blackrock Spire: they list a third or more of what two of
-- ours have) is shared out, each boss to the part with its items; its trash stays under the whole
-- name, for when you're inside.
local function Place(s, d, known, index)
    local all, has, key = {}, {}, ns.LootKnownKey(d.name)
    for _, b in ipairs(d.bosses) do for _, id in ipairs(b.ids) do all[#all + 1] = id; has[id] = true end end
    if #all == 0 then return end
    local wings, count = {}, 0
    for k, set in pairs(known) do
        local size, shared = 0, 0
        for id in pairs(set) do size = size + 1; if has[id] then shared = shared + 1 end end
        if shared >= 3 and shared * 3 >= size and ns.GoalKeyId(k) ~= ns.GoalKeyId(d.name) then wings[k] = true; count = count + 1 end
    end
    if count < 2 then wings = nil end
    if not key and not wings then
        local k, n = Closest(all, known)
        if k and n >= 3 and n * 4 >= #all then key = k end
    end
    local whole = wings and d.name or key or d.name
    for _, b in ipairs(d.bosses) do
        local wing, _, boss
        if not b.trash then wing, _, boss = Closest(b.ids, known, wings or { [whole] = true }) end
        local into = wings and wing or whole
        local id = ns.GoalKeyId(into)
        index[id] = index[id] or { key = into, min = d.min, max = d.max, raid = d.raid, wings = wings and true or nil, list = {} }
        local l = index[id].list
        l[#l + 1] = { name = b.name or boss or "Dungeon drop", ids = b.ids }
    end
end

local refs, builds = {}, 0
-- Reads the sources again when one of them has new tables (they load at different times).
local function Refresh()
    local changed = builds == 0
    for i, s in ipairs(ns.LOOT_SOURCES) do
        local ok, data = pcall(s.data)
        data = ok and data or nil
        if refs[i] ~= data then changed = true end
        refs[i] = data
    end
    if not changed then return end
    builds = builds + 1
    local known = ns.LootKnown()
    for i, s in ipairs(ns.LOOT_SOURCES) do
        s.index, s.failed = {}, nil
        if s.read and refs[i] then
            local ok, list = pcall(s.read, refs[i])
            if ok then for _, d in ipairs(list) do Place(s, d, known, s.index) end
            else s.failed, s.index = true, {}; ns.Log("basic", "couldn't read " .. s.text .. "'s loot: " .. tostring(list)) end
            -- Without DungeonJournal and DungeonMaster, the next one is matched to this one.
            for _, e in pairs(not (refs[1] or refs[2]) and s.index or {}) do
                if not e.wings then
                    known[e.key] = known[e.key] or {}
                    for _, b in ipairs(e.list) do for _, id in ipairs(b.ids) do known[e.key][id] = b.name end end
                end
            end
        end
    end
end
-- Changes when any source's tables did.
function ns.LootStamp() Refresh(); return builds end

-- AtlasLoot's and AllTheThings' entry for a dungeon, each: { { source text, entry } }.
function ns.ExtraLoot(key)
    Refresh()
    local out = {}
    for _, s in ipairs(ns.LOOT_SOURCES) do
        local e = s.index and s.index[ns.GoalKeyId(key)]
        if e then out[#out + 1] = { text = s.text, entry = e } end
    end
    return out
end
-- The dungeons only those two have. With DungeonJournal or DungeonMaster on, theirs is the list of
-- what's in the game: AtlasLoot also has raids that aren't.
function ns.ExtraDungeons()
    Refresh()
    local out, seen = {}, {}
    if refs[1] or refs[2] then return out end
    for _, s in ipairs(ns.LOOT_SOURCES) do
        for id, e in pairs(s.index) do if not seen[id] then seen[id] = true; out[#out + 1] = e end end
    end
    return out
end
-- Each source's state: true once read, false if that failed, nil when its data isn't there.
function ns.LootSourceState(i)
    Refresh()
    if not refs[i] then return nil end
    return not ns.LOOT_SOURCES[i].failed
end
function ns.AnyLootSource() Refresh(); return next(refs) ~= nil end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(self) entered = true; self:UnregisterAllEvents() end)
