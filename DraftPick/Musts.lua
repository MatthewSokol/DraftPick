-- Draft Pick: must-haves (DESIGN 20, behind the "musthaves" flag). Ticked under the Weights
-- radar, saved per dungeon: water, portals, a curse, poison, disease or magic cure, summons,
-- lockpicking. A player or group who'd leave one uncovered (no seat left for anyone who
-- covers it) drops to 0% (Advanced: a smaller penalty) or is hidden. You cover a must-have
-- with your class and level, or with an item in your bags (a potion that cures disease).
local _, ns = ...

-- by: class = the level it's learned at. items: item IDs that cover it from your bags.
ns.MUSTS = {
    { key = "water", text = "Water", tip = "Conjured water for the group: a mage.",
      by = { MAGE = 4 } },
    { key = "portals", text = "Portals", tip = "A portal home after the run: a mage of level 40 or more.",
      by = { MAGE = 40 } },
    { key = "curse", text = "Curse removal", tip = "Removes curses: a mage (18) or druid (24), or a potion in your bags.",
      by = { MAGE = 18, DRUID = 24 }, items = { 13462, 9030 } },
    { key = "poison", text = "Poison cure", tip = "Cures poison: a paladin (8), druid (14) or shaman (16), or anti-venom or a potion in your bags.",
      by = { PALADIN = 8, DRUID = 14, SHAMAN = 16 }, items = { 6452, 6453, 19440, 3386, 13462, 9030 } },
    { key = "disease", text = "Disease cure", tip = "Cures disease: a paladin (8), priest (14) or shaman (22), or a remedy or potion in your bags.",
      by = { PALADIN = 8, PRIEST = 14, SHAMAN = 22 }, items = { 2633, 13462, 9030 } },
    { key = "magic", text = "Magic dispel", tip = "Dispels magic from a friend: a priest (18) or paladin (42), or a potion in your bags.",
      by = { PRIEST = 18, PALADIN = 42 }, items = { 9030 } },
    { key = "summons", text = "Summons", tip = "Summons to the dungeon: a warlock of level 20 or more.",
      by = { WARLOCK = 20 } },
    { key = "lockpick", text = "Lockpicking", tip = "Opens locked doors and boxes: a rogue (16), or a skeleton key in your bags.",
      by = { ROGUE = 16 }, items = { 15869, 15870, 15871, 15872 } },
}
local BY_KEY = {}
for _, m in ipairs(ns.MUSTS) do BY_KEY[m.key] = m end
local CLASSES = { "WARRIOR", "PRIEST", "ROGUE", "MAGE", "HUNTER", "WARLOCK", "DRUID", "SHAMAN", "PALADIN" }

-- Dungeon mechanics for the Advanced auto-fill, matched on the activity name.
ns.MUST_DUNGEONS = {
    { match = "Ruins of Lordaeron", musts = { "disease" } },
    { match = "Stratholme", musts = { "disease" } },
    { match = "Scholomance", musts = { "disease", "curse" } },
    { match = "Razorfen Downs", musts = { "disease" } },
    { match = "Maraudon", musts = { "poison" } },
    { match = "Dire Maul", musts = { "lockpick" } },
}

local function DB() return DraftPickDB end
local function On() return ns.Feature("musthaves") end
local function Dungeon() return (ns.SearchedDungeon and ns.SearchedDungeon()) or "" end

-- Advanced: 1 = 0% (the default), 0.5 = half the %.
function ns.MustPenalty() local p = DB().mustPenalty; return type(p) == "number" and p or 1 end
function ns.SetMustPenalty(v) DB().mustPenalty = math.max(0, math.min(1, v)) end
function ns.MustHide() return DB().mustHide and true or false end
function ns.SetMustHide(on) DB().mustHide = on and true or nil end
function ns.MustAutoFill() return DB().mustAuto and true or false end
function ns.SetMustAutoFill(on) DB().mustAuto = on and true or nil end

-- The ticked must-haves for the searched dungeon (key = true). With auto-fill, a dungeon
-- you haven't set yet starts with its mechanics.
function ns.MustHaves()
    if not On() then return {} end
    DB().musts = DB().musts or {}
    local d = Dungeon()
    if not DB().musts[d] and ns.MustAutoFill() then
        local t = {}
        for _, row in ipairs(ns.MUST_DUNGEONS) do
            if d:find(row.match, 1, true) then for _, k in ipairs(row.musts) do t[k] = true end end
        end
        return t
    end
    return DB().musts[d] or {}
end
function ns.SetMustHave(key, on)
    local t = {}
    for k, v in pairs(ns.MustHaves()) do t[k] = v end
    t[key] = on and true or nil
    DB().musts = DB().musts or {}
    DB().musts[Dungeon()] = t
end
-- The dungeon's mechanics (auto-fill's list), for the tooltip.
function ns.MustMechanics()
    local d, out = Dungeon(), {}
    for _, row in ipairs(ns.MUST_DUNGEONS) do
        if d:find(row.match, 1, true) then for _, k in ipairs(row.musts) do out[k] = true end end
    end
    return out
end

local function Covers(m, class, level) local at = m.by[class]; return at ~= nil and (level or 0) >= at end
local function InBags(m)
    if not GetItemCount then return nil end
    for _, id in ipairs(m.items or {}) do
        if GetItemCount(id) > 0 then return id end
    end
end

-- Who covers must-have key: "you", "your <item>", a member's name, or nil. members: your
-- group as ns.ReadParty gives it.
function ns.MustCoveredBy(key, members)
    local m = BY_KEY[key]
    for _, x in ipairs(members) do
        if x.relation == "self" and Covers(m, x.class, x.level) then return "you" end
    end
    local item = InBags(m)
    if item then
        local name = GetItemInfo and GetItemInfo(item)
        return "your " .. (name or "item")
    end
    for _, x in ipairs(members) do
        if x.relation ~= "self" and Covers(m, x.class, x.level) then return x.name or "your group" end
    end
    return nil
end

-- The fewest more players (at level) that would cover the unmet keys.
local function Fewest(unmet, level)
    if #unmet == 0 then return 0 end
    local function Try(n, from, left)
        if #left == 0 then return true end
        if n == 0 then return false end
        for i = from, #CLASSES do
            local rest = {}
            for _, k in ipairs(left) do if not Covers(BY_KEY[k], CLASSES[i], level) then rest[#rest + 1] = k end end
            if #rest < #left and Try(n - 1, i, rest) then return true end
        end
        return false
    end
    for n = 1, #unmet do if Try(n, 1, unmet) then return n end end
    return math.huge
end

-- The must-haves group (players { class, level }, members first) would leave uncovered with
-- seats more players still to come (at level): a list of their names, or nil. Your bags
-- count when you're in group.
function ns.MustMissing(group, seats, level)
    local musts = ns.MustHaves()
    if not next(musts) then return nil end
    local unmet = {}
    for _, m in ipairs(ns.MUSTS) do
        if musts[m.key] then
            local covered = false
            for _, x in ipairs(group) do
                if Covers(m, x.class, x.level) or (x.relation == "self" and InBags(m)) then covered = true; break end
            end
            if not covered then unmet[#unmet + 1] = m.key end
        end
    end
    if Fewest(unmet, level) <= seats then return nil end
    local names = {}
    for _, k in ipairs(unmet) do names[#names + 1] = BY_KEY[k].text:lower() end
    return names
end

-- Applies the penalty to list entries marked e.mustMissing (after desirability): their %
-- drops (default: to 0), or they're taken out (the hide option). Returns the list and how
-- many were hidden.
function ns.ApplyMusts(list)
    local out, hidden, p = {}, 0, ns.MustPenalty()
    for _, e in ipairs(list) do
        if e.mustMissing and ns.MustHide() then
            hidden = hidden + 1
        else
            if e.mustMissing then
                e.desire = math.floor((e.desire or 0) * (1 - p) + 0.5)
                -- First, so a narrow Why column still shows it.
                local miss = "no " .. table.concat(e.mustMissing, ", no ")
                e.tags = miss .. ((e.tags and e.tags ~= "") and (", " .. e.tags) or "")
            end
            out[#out + 1] = e
        end
    end
    return out, hidden
end

-- The ticked must-haves as text, for the target group's cache.
function ns.MustKey()
    local t = {}
    for _, m in ipairs(ns.MUSTS) do if ns.MustHaves()[m.key] then t[#t + 1] = m.key end end
    return table.concat(t, ",")
end

-- Default must-haves: forget your ticks for the searched dungeon (back to none, or to its
-- mechanics with auto-fill on).
function ns.ResetMustHaves()
    if DB().musts then DB().musts[Dungeon()] = nil end
end
