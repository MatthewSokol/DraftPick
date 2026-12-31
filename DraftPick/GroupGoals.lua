-- Draft Pick: the whole group's goals in one dungeon, as rows for the Group goals window (GroupWindow.lua). It's what
-- Draft Pick users share with their group (GoalsComm.lua), from whichever goals source each of them picked: Goal
-- Getter's own sharing is separate and can differ.
local _, ns = ...

-- The dungeon goals are about now (Goals.lua); with several ticked on the board, the first one that has goals.
function ns.AutoGoalDungeon()
    local key = ns.GoalDungeon()
    if key then return key end
    for _, d in ipairs(ns.SearchedDungeons and ns.SearchedDungeons() or {}) do
        local k = ns.GoalKey(d.name)
        if k and ns.GoalDungeonRange(k) then return k end
    end
end

-- The group: { { name, class, goals (nil: not known) } }, without you.
local function Others(key)
    if ns.IsDemo and ns.IsDemo() then return ns.DemoGroupGoals() end
    local out = {}
    for full, class in pairs(ns.GroupNames()) do
        out[#out + 1] = { name = ns.ShownName(full), class = class ~= true and class or nil, goals = ns.KnownGoals(full, key) }
    end
    return out
end

-- What the loot list says about each item, its place in that list, and in a whole dungeon the wings it drops in.
local function About(key)
    local at, n = {}, 0
    local function Add(list, wing)
        for _, e in ipairs(list or {}) do
            local a = at[e.id]
            if not a then n = n + 1; a = { e = e, order = n, wings = {} }; at[e.id] = a end
            if wing then table.insert(a.wings, wing) end
        end
    end
    local tour = ns.IsDemo and ns.IsDemo() and ns.MyGoals(key)
    Add(tour and tour.list) -- its made-up loot; without it the loot lists have every name and boss
    Add(ns.GoalLoot(key))
    for _, wing in ipairs(ns.GoalWings(key)) do Add(ns.GoalLoot(wing), wing:sub(#key + 3)) end
    return at
end
local function Source(a)
    if not a then return "Not in your loot lists" end
    local boss = a.e.boss and a.e.boss ~= "" and a.e.boss or "Dungeon drop"
    return #a.wings > 0 and boss .. " (" .. table.concat(a.wings, ", ") .. ")" or boss
end

local function ByName(a, b)
    if a.me ~= b.me then return a.me == true end
    return a.name < b.name
end

-- The items your group wants, most wanted first: { { id, best = the highest tier anyone has it at, who = { { name,
-- class, tier, me } }, source, from (the loot addon that lists it), about (its loot entry) } }. Rows whose best is
-- below atLeast are left out, and people below show aren't named (tiers: 1 is the highest). Then who hasn't shared,
-- and who wants XP and who quests ({ name, class, me } each).
function ns.GroupGoals(key, atLeast, show)
    local people, silent = { { name = "You", class = select(2, UnitClass("player")), me = true, goals = ns.GoalsInUse(key) or {} } }, {}
    for _, p in ipairs(Others(key)) do table.insert(p.goals and people or silent, p) end
    table.sort(people, ByName)
    table.sort(silent, ByName)
    local at, rows, xp, quests, about = {}, {}, {}, {}, About(key)
    for _, p in ipairs(people) do
        if p.goals.xp then xp[#xp + 1] = p end
        if p.goals.quests then quests[#quests + 1] = p end
        for id, t in pairs(p.goals.items or {}) do
            local tier = t == true and 2 or t -- older Draft Picks share only "wanted": an MS upgrade
            local row = at[id] or { id = id, best = tier, who = {} }
            at[id] = row
            row.best = math.min(row.best, tier)
            if tier <= show then row.who[#row.who + 1] = { name = p.name, class = p.class, me = p.me, tier = tier } end
        end
    end
    for id, row in pairs(at) do
        if row.best <= atLeast then
            local a = about[id]
            row.source, row.from, row.about, row.order = Source(a), a and a.e.source, a and a.e, a and a.order or 9999
            table.sort(row.who, function(x, y)
                if x.tier ~= y.tier then return x.tier < y.tier end
                return ByName(x, y)
            end)
            rows[#rows + 1] = row
        end
    end
    table.sort(rows, function(a, b)
        if a.best ~= b.best then return a.best < b.best end
        if #a.who ~= #b.who then return #a.who > #b.who end
        if a.order ~= b.order then return a.order < b.order end
        return a.id < b.id
    end)
    return rows, silent, xp, quests
end
