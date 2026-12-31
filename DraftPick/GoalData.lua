-- Draft Pick: what each dungeon offers, for instance goals (the "goals" feature flag).
-- Loot, boss levels and quests come from Dungeon Journal (ForeverDungeonJournal) when it's
-- installed, and loot also from DungeonMaster: Draft Pick reads their tables in game and ships
-- none of their data. With both, DungeonMaster only adds the items Dungeon Journal lacks, and
-- AtlasLoot and AllTheThings (LootSources.lua) what those two lack. Then
-- come the drops Draft Pick has seen there (learned drops: bind-on-pickup items and recipes
-- from loot windows, rolls and loot messages, kept for all your characters).
local _, ns = ...

local function Journal()
    local f = _G.ForeverDungeonJournal_NS
    return type(f) == "table" and type(f.DB) == "table" and f or nil
end

-- DungeonMaster's tables hang on its window. It builds dungeonInfo at login, by the client's
-- dungeon names: { [name] = { instanceID, min, max, raid, wing, trash = { id }, bosses = { { name,
-- loot = { id } } } } }. Its other tables have the English names and classic items' quality.
local function Master()
    local w = _G.DungeonMasterFrame
    local m = type(w) == "table" and w.ns
    if type(m) == "table" and type(m.dungeonInfo) == "table" then return m.dungeonInfo, m end
end
-- Any addon that says what drops where, or nil.
function ns.GoalJournal() return Journal() or Master() or (ns.AnyLootSource() and true) or nil end
function ns.LootTables() local f = Journal(); return f and f.DB, (Master()) end

local function Norm(s)
    s = tostring(s or ""):lower():gsub("^the%s+", ""):gsub("[^%w]", "")
    return s
end
ns.GoalKeyId = Norm -- one dungeon's names match: "The Deadmines", "Deadmines"

-- Dungeon Journal's name for a dungeon, or nil.
local function JournalKey(name)
    local f = Journal()
    if not f or f.DB[name] then return f and name end
    local n = Norm(name)
    for key in pairs(f.DB) do if Norm(key) == n then return key end end
    local aliases = type(f.DUNGEON_SEARCH_ALIASES) == "table" and f.DUNGEON_SEARCH_ALIASES or {}
    for key, list in pairs(aliases) do
        for _, a in ipairs(type(list) == "table" and list or {}) do if Norm(a) == n then return key end end
    end
end

-- Dungeon Journal's dungeon that shares the most bosses with one of DungeonMaster's (two or
-- more), for names that differ ("Stormwind Stockades").
local function JournalByBosses(d)
    local mine, best, most = {}, nil, 1
    for _, b in ipairs(d.bosses) do mine[Norm(b.name)] = true end
    for key, j in pairs(Journal() and Journal().DB or {}) do
        local n = 0
        for _, b in ipairs(type(j) == "table" and type(j.bosses) == "table" and j.bosses or {}) do
            if type(b) == "table" and not b.trash and mine[Norm(b.name)] then n = n + 1 end
        end
        if n > most and not (j.questChainPage or j.lootFilterPage or j.recipeSearch) then best, most = key, n end
    end
    return best
end

-- Dungeon Journal's "<name>: <wing>" entries, two or more, else none.
local function JournalWings(name)
    local f, out = Journal(), {}
    for k in pairs(f and not f.DB[name] and f.DB or {}) do
        if k:sub(1, #name + 2) == name .. ": " then out[#out + 1] = k end
    end
    return #out > 1 and out or {}
end

-- DungeonMaster's dungeons by goal key: { [Norm(key)] = { key, d } }, and the keys by its own
-- names. One it has whole and Dungeon Journal in wings (Stratholme) keeps its own name. Kept
-- until it builds a new table: matching the names takes a moment.
local indexed, index, keyOf = nil, {}, {}
local function MasterIndex()
    local info, m = Master()
    if info == indexed then return index end
    indexed, index, keyOf = info, {}, {}
    for name, d in pairs(info or {}) do
        if type(name) == "string" and type(d) == "table" and type(d.bosses) == "table" and next(d.bosses) then
            local own = not d.wing and type(m.dungeons) == "table" and m.dungeons[d.instanceID]
            local english = own and own.name or name
            local key = JournalKey(name) or JournalKey(english) or #JournalWings(english) > 0 and english or JournalByBosses(d) or name
            index[Norm(key)] = { key = key, d = d }
            keyOf[Norm(name)] = key
        end
    end
    return index
end
local function MasterDungeon(key) local e = MasterIndex()[Norm(key)]; return e and e.d end

-- A dungeon's goal key: its Dungeon Journal name ("The Deadmines" for "Deadmines" or "dm"),
-- else DungeonMaster's, else the name as given (the Group Finder's or the instance's).
function ns.GoalKey(name)
    if type(name) ~= "string" or not ns.Readable(name) or name == "" then return nil end
    local key = JournalKey(name)
    if key then return key end
    local e = MasterIndex()[Norm(name)]
    if e or keyOf[Norm(name)] then return e and e.key or keyOf[Norm(name)] end
    for _, x in ipairs(ns.ExtraLoot(name)) do return x.entry.key end
    return name
end

-- For LootSources.lua: a dungeon's key by its name in Dungeon Journal or DungeonMaster, else nil;
-- and what those two list: { [key] = { [item] = boss } }.
function ns.LootKnownKey(name)
    local e = MasterIndex()[Norm(name)]
    return JournalKey(name) or e and e.key or keyOf[Norm(name)]
end
function ns.LootKnown()
    local out = {}
    local function Set(key) out[key] = out[key] or {}; return out[key] end
    for key, d in pairs(Journal() and Journal().DB or {}) do
        if type(d) == "table" and type(d.bosses) == "table" and not (d.questChainPage or d.lootFilterPage or d.recipeSearch) then
            local set = Set(key)
            for _, b in ipairs(d.bosses) do
                for _, e in ipairs(type(b.loot) == "table" and b.loot or {}) do
                    if type(e) == "table" and e[1] then set[e[1]] = b.trash and "Trash" or tostring(b.name or "") end
                end
            end
        end
    end
    for _, e in pairs(MasterIndex()) do
        local set = Set(e.key)
        for _, b in ipairs(e.d.bosses) do
            for _, id in ipairs(type(b.loot) == "table" and b.loot or {}) do set[id] = set[id] or tostring(b.name or "") end
        end
    end
    return out
end

local function Range(text)
    local lo, hi = tostring(text or ""):match("(%d+)%D+(%d+)")
    if not lo then lo = tostring(text or ""):match("%d+"); hi = lo end -- raids: "60"
    return tonumber(lo), tonumber(hi)
end

-- A dungeon's wings: the entries named "<dungeon>: <wing>" (Dungeon Journal's, else
-- DungeonMaster's), when there are two or more. The game calls all of Scarlet Monastery one
-- instance, so its learned drops have no wing.
function ns.GoalWings(key)
    local out = JournalWings(key)
    if not Journal() then
        for _, e in pairs(MasterIndex()) do if e.key:sub(1, #key + 2) == key .. ": " then out[#out + 1] = e.key end end
        for _, e in ipairs(ns.ExtraDungeons()) do if e.key:sub(1, #key + 2) == key .. ": " then out[#out + 1] = e.key end end
    end
    table.sort(out)
    return #out > 1 and out or {}
end

local function Learned()
    DraftPickDB.learned = DraftPickDB.learned or {}
    return DraftPickDB.learned
end

-- The dungeons to set goals for, by level: { { key, min, max } }.
function ns.GoalDungeons()
    local out, seen = {}, {}
    local f = Journal()
    for key, d in pairs(f and f.DB or {}) do
        -- (not its quest chain pages, like Cozy Sleeping Bag, or the pages its searches make)
        if type(d) == "table" and type(d.bosses) == "table" and next(d.bosses)
            and not (d.questChainPage or d.lootFilterPage or d.recipeSearch) then
            local lo, hi = Range(d.level)
            out[#out + 1] = { key = key, min = lo, max = hi, raid = d.raidPage and true or nil }
            seen[key] = true
        end
    end
    for _, e in pairs(MasterIndex()) do
        if not seen[e.key] and #ns.GoalWings(e.key) == 0 then
            out[#out + 1] = { key = e.key, min = tonumber(e.d.min), max = tonumber(e.d.max), raid = e.d.raid and true or nil }
            seen[e.key] = true
        end
    end
    for _, e in ipairs(ns.ExtraDungeons()) do
        if not seen[e.key] and not e.wings then
            out[#out + 1] = { key = e.key, min = e.min, max = e.max, raid = e.raid }
            seen[e.key] = true
        end
    end
    for key in pairs(Learned()) do
        if not seen[key] then
            local lo, hi = ns.GoalDungeonRange(key)
            out[#out + 1] = { key = key, min = lo, max = hi }
        end
    end
    table.sort(out, function(a, b)
        if (a.min or 99) ~= (b.min or 99) then return (a.min or 99) < (b.min or 99) end
        return a.key < b.key
    end)
    return out
end

-- A dungeon's level range ("15-24" in Dungeon Journal, else DungeonMaster's; from its lowest wing
-- to its highest), or nil.
function ns.GoalDungeonRange(key)
    local f = Journal()
    local d = f and f.DB[key]
    if type(d) == "table" then return Range(d.level) end
    local min, max
    for _, wing in ipairs(ns.GoalWings(key)) do
        local lo, hi = ns.GoalDungeonRange(wing)
        if lo then min, max = math.min(min or lo, lo), math.max(max or hi, hi) end
    end
    if min then return min, max end
    local d2 = MasterDungeon(key)
    if d2 then return tonumber(d2.min), tonumber(d2.max) end
    for _, x in ipairs(ns.ExtraLoot(key)) do if x.entry.min then return x.entry.min, x.entry.max end end
end

-- Lists of item ids into Add(id, name, boss, quality): each green or better item (or one whose
-- quality isn't known yet) and recipe, without quest items and what this game doesn't have. skip[id]: left out.
local function Lister(skip, Add)
    local _, m = Master()
    local Quality = (C_Item and C_Item.GetItemQualityByID) or function() end
    local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant or function() end
    local facts = type(m) == "table" and type(m.classicItems) == "table" and m.classicItems or {}
    return function(ids, boss)
        for _, id in ipairs(type(ids) == "table" and ids or {}) do
            if not (skip[id] or ns.ItemMissing(id)) then -- before Quality: that asks the server too
                local c = facts[id]
                local quality = c and tonumber(c[2]) or tonumber((Quality(id)))
                if ((quality or 2) >= 2 or ns.IsRecipe(id)) and select(6, Instant(id)) ~= 12 then Add(id, c and c[1], boss, quality) end
            end
        end
    end
end

-- DungeonMaster's loot for a dungeon. Its trash lists are per instance, so a wing's says so.
local function MasterLoot(key, List)
    local d = MasterDungeon(key)
    if not d then return end
    for _, b in ipairs(d.bosses) do List(b.loot, tostring(b.name or "")) end
    List(d.trash, d.wing and "Trash (any wing)" or "Trash")
end

-- What Dungeon Journal lists in a dungeon and, for DungeonMaster's wings, in the other wings of
-- the same instance: { [id] = true }.
local function JournalHas(key)
    local f, d, has = Journal(), MasterDungeon(key), {}
    local function From(k)
        local j = f and f.DB[k]
        for _, b in ipairs(type(j) == "table" and type(j.bosses) == "table" and j.bosses or {}) do
            for _, e in ipairs(type(b.loot) == "table" and b.loot or {}) do if type(e) == "table" and e[1] then has[e[1]] = true end end
        end
    end
    From(key)
    for _, e in pairs(d and d.wing and MasterIndex() or {}) do if e.d.instanceID == d.instanceID then From(e.key) end end
    return has
end

-- Loot worth a goal in a dungeon: green or better, and recipes, in Dungeon Journal's boss
-- order, then what only DungeonMaster, AtlasLoot or AllTheThings lists, then learned drops. { { id, name, boss, quality,
-- source } } (source: the addon that lists it, when Dungeon Journal doesn't); an item several bosses drop is listed once.
function ns.GoalLoot(key)
    local out, at, source = {}, {}, nil
    local function Add(id, name, boss, quality)
        if type(id) ~= "number" or ns.ItemMissing(id) then return end
        local i = at[id]
        if i then
            if boss ~= "" and not (", " .. out[i].boss .. ","):find(", " .. boss .. ",", 1, true) then
                out[i].boss = out[i].boss ~= "" and (out[i].boss .. ", " .. boss) or boss
            end
            return
        end
        out[#out + 1] = { id = id, name = name, boss = boss, quality = quality, source = source }
        at[id] = #out
    end
    local f = Journal()
    local d = f and f.DB[key]
    for _, b in ipairs(type(d) == "table" and type(d.bosses) == "table" and d.bosses or {}) do
        local boss = b.trash and "Trash" or tostring(b.name or "")
        for _, e in ipairs(type(b.loot) == "table" and b.loot or {}) do
            if type(e) == "table" and ((type(e[4]) == "number" and e[4] >= 2) or ns.IsRecipe(e[1])) then
                Add(e[1], e[2], boss, e[4])
            end
        end
    end
    source = "DungeonMaster"
    local has = JournalHas(key)
    MasterLoot(key, Lister(has, Add))
    for _, x in ipairs(ns.ExtraLoot(key)) do
        for id in pairs(at) do has[id] = true end
        source = x.text
        local List = Lister(has, Add)
        for _, b in ipairs(x.entry.list) do List(b.ids, b.name) end
    end
    source = nil
    local seen = {}
    for id in pairs(Learned()[key] or {}) do seen[#seen + 1] = id end
    table.sort(seen, function(a, b) return tostring(a) < tostring(b) end) -- the same order every time
    for _, id in ipairs(seen) do Add(id, nil, "Seen here", nil) end
    return out
end

-- The highest boss level in a dungeon (Dungeon Journal), else nil.
function ns.GoalTopBossLevel(key)
    local f = Journal()
    local levels = f and type(f.BOSS_LEVELS) == "table" and f.BOSS_LEVELS[key]
    local top
    for _, v in pairs(type(levels) == "table" and levels or {}) do
        local n = tonumber(tostring(v):match("%d+"))
        if n and (not top or n > top) then top = n end
    end
    for _, wing in ipairs(ns.GoalWings(key)) do
        local n = ns.GoalTopBossLevel(wing)
        if n and (not top or n > top) then top = n end
    end
    return top
end

-- Dungeon Journal's quests in a dungeon that you can do now: your faction, your class, your
-- level. { { id, name, level } }.
function ns.GoalQuests(key)
    local f = Journal()
    local d = f and f.DB[key]
    local out = {}
    local faction, level = UnitFactionGroup("player"), UnitLevel("player") or 1
    local _, class = UnitClass("player")
    for _, q in ipairs(type(d) == "table" and type(d.quests) == "table" and d.quests or {}) do
        if type(q) == "table" and type(q.id) == "number" and not q.hideFromMainList
            and (q.faction == nil or q.faction == "Both" or q.faction == faction)
            and (q.classOnly == nil or tostring(q.classOnly):find(class or "?", 1, true))
            and (tonumber(q.requires) or 1) <= level then
            out[#out + 1] = { id = q.id, name = q.name, level = q.level }
        end
    end
    return out
end

function ns.QuestDone(id)
    local done = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
    return done ~= nil and done(id) and true or false
end

-- Learned drops: inside a 5-player dungeon, bind-on-pickup items and recipes that drop.
local function InDungeon()
    local inside, kind = IsInInstance()
    return inside and kind == "party"
end

function ns.CurrentDungeonKey()
    if not InDungeon() then return nil end
    return ns.GoalKey((GetInstanceInfo()))
end

-- Remembers a drop. One that's new here goes on your goals at once: your group hears of it, and your drops are ranked with it.
local function Learn(link)
    if not ns.Feature("goals") or type(link) ~= "string" or not ns.Readable(link) then return end
    local key = ns.CurrentDungeonKey()
    local id = key and tonumber(link:match("item:(%d+)"))
    if not id then return end
    if ns.ItemDropped(id) then ns.WishAskAgain() end -- your lists lacked it because it counted as missing
    local facts = ns.ItemFacts(id)
    if not (ns.IsRecipe(id) or (facts and facts.bop and (facts.quality or 0) >= 2)) then return end
    local l = Learned()
    l[key] = l[key] or {}
    if l[key][id] then return end
    l[key][id] = true
    ns.WishAskAgain()
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "CHAT_MSG_LOOT", "START_LOOT_ROLL", "LOOT_OPENED" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, event, arg)
    if not ns.Feature("goals") or not InDungeon() then return end
    if event == "CHAT_MSG_LOOT" then
        if type(arg) == "string" and ns.Readable(arg) then
            for link in arg:gmatch("|Hitem:[^|]+|h") do Learn(link) end
        end
    elseif event == "START_LOOT_ROLL" then
        Learn(GetLootRollItemLink and GetLootRollItemLink(arg))
    elseif event == "LOOT_OPENED" then
        for i = 1, (GetNumLootItems and GetNumLootItems() or 0) do Learn(GetLootSlotLink(i)) end
    end
end)
