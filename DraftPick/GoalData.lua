-- Draft Pick: what each dungeon offers, for instance goals (the "goals" feature flag).
-- Loot, boss levels and quests come from Dungeon Journal (ForeverDungeonJournal) when it's
-- installed: Draft Pick reads its tables in game and ships none of its data. Without it, a
-- dungeon's loot is what Draft Pick has seen drop there (learned drops: bind-on-pickup items
-- and recipes from loot windows, rolls and loot messages, kept for all your characters).
local _, ns = ...

local function Journal()
    local f = _G.ForeverDungeonJournal_NS
    return type(f) == "table" and type(f.DB) == "table" and f or nil
end
ns.GoalJournal = Journal

local function Norm(s)
    s = tostring(s or ""):lower():gsub("^the%s+", ""):gsub("[^%w]", "")
    return s
end
ns.GoalKeyId = Norm -- one dungeon's names match: "The Deadmines", "Deadmines"

-- A dungeon's goal key: its Dungeon Journal name ("The Deadmines" for "Deadmines" or "dm"),
-- else the name as given (the Group Finder's or the instance's).
function ns.GoalKey(name)
    if type(name) ~= "string" or not ns.Readable(name) or name == "" then return nil end
    local f = Journal()
    if not f or f.DB[name] then return name end
    local n = Norm(name)
    for key in pairs(f.DB) do if Norm(key) == n then return key end end
    local aliases = type(f.DUNGEON_SEARCH_ALIASES) == "table" and f.DUNGEON_SEARCH_ALIASES or {}
    for key, list in pairs(aliases) do
        for _, a in ipairs(type(list) == "table" and list or {}) do if Norm(a) == n then return key end end
    end
    return name
end

local function Range(text)
    local lo, hi = tostring(text or ""):match("(%d+)%D+(%d+)")
    if not lo then lo = tostring(text or ""):match("%d+"); hi = lo end -- raids: "60"
    return tonumber(lo), tonumber(hi)
end

-- A dungeon's wings: Dungeon Journal's entries named "<dungeon>: <wing>", when it has two or
-- more. The game calls all of Scarlet Monastery one instance, so its learned drops have no wing.
function ns.GoalWings(key)
    local f, out = Journal(), {}
    for k in pairs(f and not f.DB[key] and f.DB or {}) do
        if k:sub(1, #key + 2) == key .. ": " then out[#out + 1] = k end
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

-- A dungeon's level range ("15-24" in Dungeon Journal; from its lowest wing to its highest), or nil.
function ns.GoalDungeonRange(key)
    local f = Journal()
    local d = f and f.DB[key]
    if type(d) == "table" then return Range(d.level) end
    local min, max
    for _, wing in ipairs(ns.GoalWings(key)) do
        local lo, hi = Range(f.DB[wing].level)
        if lo then min, max = math.min(min or lo, lo), math.max(max or hi, hi) end
    end
    return min, max
end

-- Loot worth a goal in a dungeon: green or better, and recipes, in Dungeon Journal's boss
-- order, then learned drops. { { id, name, boss, quality } }; an item several bosses drop
-- is listed once.
function ns.GoalLoot(key)
    local out, at = {}, {}
    local function Add(id, name, boss, quality)
        if type(id) ~= "number" then return end
        local i = at[id]
        if i then
            if boss ~= "" and not (", " .. out[i].boss .. ","):find(", " .. boss .. ",", 1, true) then
                out[i].boss = out[i].boss ~= "" and (out[i].boss .. ", " .. boss) or boss
            end
            return
        end
        out[#out + 1] = { id = id, name = name, boss = boss, quality = quality }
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

local function Learn(link)
    if not ns.Feature("goals") or type(link) ~= "string" or not ns.Readable(link) then return end
    local key = ns.CurrentDungeonKey()
    local id = key and tonumber(link:match("item:(%d+)"))
    if not id then return end
    local facts = ns.ItemFacts(id)
    if not (ns.IsRecipe(id) or (facts and facts.bop and (facts.quality or 0) >= 2)) then return end
    local l = Learned()
    l[key] = l[key] or {}
    l[key][id] = true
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
