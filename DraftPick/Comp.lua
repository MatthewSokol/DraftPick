-- Draft Pick: the target group, by the Loot and Group makeup weights (DESIGN 9). Five slots: tank, healer,
-- three damage. Your group's members are fixed points: each takes a slot of their role
-- (no role assigned: the slots that fit the group best together). The open slots are
-- searched together, every combination of classes, for the best set around who you have.
-- While Group makeup outweighs Loot, each slot also has the ideal class for the dungeon,
-- for the strip's X.
local _, ns = ...

local SLOTS = { "TANK", "HEALER", "DAMAGER", "DAMAGER", "DAMAGER" }
local LIST_ROLE = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }
-- How well each class fills a role in Classic (0 best). Only these classes can take it.
ns.ROLE_FIT = {
    TANK = { WARRIOR = 0, DRUID = 0.5, PALADIN = 1.5 },
    HEALER = { PRIEST = 0, DRUID = 0.5, SHAMAN = 0.5, PALADIN = 0.5 },
    DAMAGER = { WARRIOR = 0, ROGUE = 0, HUNTER = 0, MAGE = 0, WARLOCK = 0, PALADIN = 1, SHAMAN = 1, DRUID = 1, PRIEST = 1.5 },
}
local CLASSES = { "WARRIOR", "PRIEST", "ROGUE", "MAGE", "HUNTER", "WARLOCK", "DRUID", "SHAMAN", "PALADIN" }
local CAN = {}
for role, fits in pairs(ns.ROLE_FIT) do
    CAN[role] = {}
    for _, class in ipairs(CLASSES) do if fits[class] then CAN[role][#CAN[role] + 1] = class end end
end

-- Least competition: whose gear counts, a near-strict order (each tier 25 times the next,
-- more than a tier can add up to): the "Gear for" member, you, friends and favorites, guildmates, others
-- already in the group, then gear among the players still to come.
local B = 25
ns.TIER = { focus = B ^ 5, self = B ^ 4, friend = B ^ 3, favorite = B ^ 3, guild = B ^ 2, party = B, future = 1 }
-- A second of a class costs like 1.5 points of the top person's gear competition (yours, or
-- the "Gear for" member's): taken only when every other class is clearly worse for them.
-- Loot only (ns.LootDuplicate): once goals say who wants which items, it's in those.
local DUP = 1.5

local function Fit(x) return ns.ROLE_FIT[x.role] and ns.ROLE_FIT[x.role][x.class] or 0 end

-- What adding x { class, level, role, kinds } to group costs (lower is better). x.met (only the class
-- search sets it) keeps what x costs beside each player, so no two are compared twice.
function ns.SlotCost(least, x, group, ctx)
    local cost = 0
    if least then
        local top = ns.TIER.self
        for _, m in ipairs(group) do if m.focus then top = ns.TIER.focus end end
        local met = x.met
        for _, m in ipairs(group) do
            local p = met and met[m]
            local gear, dup = p and p[1] or ns.Competition(x, m), p and p[2] or ns.LootDuplicate(x, m)
            if met and not p then met[m] = { gear, dup } end
            cost = cost + gear * ns.TIER[m.focus and "focus" or m.relation] + dup * DUP * top
        end
        return cost + 0.01 * Fit(x) -- how well the class plays the role: only to break ties
    end
    cost = ns.BestScore(x.class, x.level, group, ctx) + 2 * Fit(x)
    for _, m in ipairs(group) do cost = cost + 1.5 * ns.Duplicate(x, m) end
    return cost
end

local function Future(class, role, level)
    return { class = class, role = role, level = level, relation = "future", kinds = ns.Kinds(class, role) }
end

-- How many sets in combos have a lower field: each set's rank (ties share).
local function Ranks(combos, field, into)
    local order = {}
    for i = 1, #combos do order[i] = i end
    table.sort(order, function(a, b) return combos[a][field] < combos[b][field] end)
    local better = 0
    for k, i in ipairs(order) do
        if k > 1 and combos[i][field] > combos[order[k - 1]][field] then better = k - 1 end
        combos[i][into] = better
    end
end

-- The best classes for roles (in SLOTS order) around group, weighing Loot (wl) and Group
-- makeup (wm). Damage slots are searched as combinations, so even a solo player's search is
-- a few hundred sets. The two costs don't share a scale (loot tiers are 25 times apart), so
-- each set is ranked on each, and the weighted ranks decide. Every set is made of the same
-- few players, one per role and class, so what two of them cost beside each other is kept (met).
local function Search(roles, group, level, ctx, wl, wm)
    local combos, chosen, base, players = {}, {}, #group, {}
    for _, role in ipairs(roles) do
        if not players[role] then
            players[role] = {}
            for j, class in ipairs(CAN[role]) do
                local x = Future(class, role, level)
                x.met, players[role][j] = {}, x
            end
        end
    end
    local function Walk(i, l, m, from)
        if i > #roles then
            local c = { l = l, m = m }
            for k = 1, #roles do c[k] = chosen[k] end
            combos[#combos + 1] = c
            return
        end
        local list = players[roles[i]]
        for j = (roles[i] == roles[i - 1]) and from or 1, #list do
            local x = list[j]
            local cl = wl > 0 and ns.SlotCost(true, x, group, ctx) or 0
            local cm = wm > 0 and ns.SlotCost(false, x, group, ctx) or 0
            chosen[i], group[base + i] = x.class, x
            Walk(i + 1, l + cl, m + cm, j)
            group[base + i] = nil
        end
    end
    Walk(1, 0, 0, 1)
    if next(ns.MustHaves()) then -- sets that cover every must-have, when any does
        local ok = {}
        for _, c in ipairs(combos) do
            local g = {}
            for i, m in ipairs(group) do g[i] = m end
            for k = 1, #roles do g[#g + 1] = { class = c[k], level = level } end
            if not ns.MustMissing(g, 0, level) then ok[#ok + 1] = c end
        end
        if #ok > 0 then combos = ok end
    end
    Ranks(combos, "l", "lr")
    Ranks(combos, "m", "mr")
    local best, bestCost
    for _, c in ipairs(combos) do
        local cost = wl * c.lr + wm * c.mr
        if not bestCost or cost < bestCost then best, bestCost = c, cost end
    end
    return best or {}
end

-- Members without an assigned role: the assignment of the free slots that fits them best
-- together (a bear druid tanks, the shaman heals), steering clear of the roles you ticked
-- as still needed and toward your own Group Finder roles and talents.
local function PlaceLoose(loose, free, needs)
    local bestCost, bestPlan, used, plan = nil, nil, {}, {}
    local function Cost(m, role)
        local c = ns.ROLE_FIT[role][m.class] or 9
        if needs and needs[LIST_ROLE[role]] then c = c + 3 end
        for k, r in ipairs(m.prefer or {}) do if r == role then c = c - 0.4 / k; break end end
        return c
    end
    local function Walk(i, cost)
        if i > #loose then
            if not bestCost or cost < bestCost then
                bestCost, bestPlan = cost, {}
                for k = 1, #loose do bestPlan[k] = plan[k] end
            end
            return
        end
        for j = 1, #free do
            if not used[j] then
                used[j], plan[i] = true, j
                Walk(i + 1, cost + Cost(loose[i], free[j].role))
                used[j] = false
            end
        end
    end
    Walk(1, 0)
    for i, m in ipairs(loose) do
        local sl = bestPlan and free[bestPlan[i]]
        if sl then sl.member, m.role = m, sl.role end
    end
end

local function Place(party, slots, manual)
    local function Free(role)
        for _, sl in ipairs(slots) do if not sl.member and (not role or sl.role == role) then return sl end end
    end
    local loose = {}
    for _, m in ipairs(party) do
        if m.role then -- a second tank or healer plays damage if there's room
            local sl = Free(m.role) or Free("DAMAGER") or Free()
            if sl then sl.member = m end
        else
            loose[#loose + 1] = m
        end
    end
    local free = {}
    for _, sl in ipairs(slots) do if not sl.member then free[#free + 1] = sl end end
    PlaceLoose(loose, free, manual)
    for _, m in ipairs(party) do
        if not m.kinds then m.kinds = m.kind and { [m.kind] = 1 } or ns.Kinds(m.class, m.role) end
    end
    -- Best group: within a role, a member goes to the slot whose ideal is their class.
    for _, role in ipairs({ "TANK", "HEALER", "DAMAGER" }) do
        local same, members = {}, {}
        for _, sl in ipairs(slots) do
            if sl.role == role then same[#same + 1] = sl; if sl.member then members[#members + 1] = sl.member end end
        end
        for _, sl in ipairs(same) do sl.member = nil end
        local rest = {}
        for _, m in ipairs(members) do
            local done
            for _, sl in ipairs(same) do
                if not sl.member and sl.ideal == m.class then sl.member, done = m, true; break end
            end
            if not done then rest[#rest + 1] = m end
        end
        for _, m in ipairs(rest) do
            for _, sl in ipairs(same) do if not sl.member then sl.member = m; break end end
        end
    end
end

local idealCache, openCache, cached = {}, {}, 0
-- The open slots' picks weigh loot, so goals (yours, or a member's arriving) start them over.
if ns.OnGoalsChanged then ns.OnGoalsChanged(function() openCache, cached = {}, 0 end) end

local function Key(...)
    local t = {}
    for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end
    return table.concat(t, "|")
end

-- comp: { least (Loot weighs at least as much as Group makeup), ctx, slots, fixed (members,
-- roles settled), needs }. slot: { role, ideal (Group makeup leads), member or pick, pickX,
-- count }. Kept as ns.lastComp (the Need boxes read it).
function ns.BuildComp()
    local wl, wm = ns.Lean()
    local least, party, ctx = wl >= wm, ns.ReadParty(), ns.RankContext()
    local level = UnitLevel("player") or 1
    local manual = ns.ManualNeeds()
    local slots = {}
    for i, role in ipairs(SLOTS) do slots[i] = { role = role } end

    if not least then -- the ideal group for the dungeon, as if the group were empty
        local key = Key(ctx.name, ctx.pref, level, ns.MustKey()) -- the tour ticks must-haves of its own
        idealCache[key] = idealCache[key] or Search(SLOTS, {}, level, ctx, 0, 1)
        for i, sl in ipairs(slots) do sl.ideal = idealCache[key][i] end
    end

    Place(party, slots, manual)

    local roles, open, keyParts = {}, {}, { Key(wl, wm, ctx.name, ctx.pref, level, ns.MustKey()) }
    for _, m in ipairs(party) do
        keyParts[#keyParts + 1] = Key(m.class, m.role, m.level, m.relation, m.focus, m.kinds.melee, m.kinds.caster, m.kinds.ranged)
    end
    for _, sl in ipairs(slots) do
        if not sl.member then roles[#roles + 1], open[#open + 1] = sl.role, sl end
    end
    local key = table.concat(keyParts, ";") .. ";" .. table.concat(roles, ",")
    if not openCache[key] then
        cached = cached + 1
        if cached > 200 then openCache, cached = {}, 1 end -- a long session's groups: start over
        local group = {}
        for i, m in ipairs(party) do group[i] = m end
        openCache[key] = Search(roles, group, level, ctx, wl, wm)
    end
    for i, sl in ipairs(open) do
        sl.pick = openCache[key][i]
        sl.pickX = sl.pick and Future(sl.pick, sl.role, level)
    end

    local needs = manual
    if not needs then
        needs = {}
        for _, sl in ipairs(open) do needs[LIST_ROLE[sl.role]] = true end
    end
    local comp = { least = least, ctx = ctx, slots = slots, fixed = party, needs = needs }
    ns.lastComp = comp
    return comp
end

-- The group a player would join in a role: your members plus the target's other open
-- slots (the one they'd fill left out, preferably the slot meant for their class).
function ns.GroupWith(comp, role, class)
    local skip
    for i, sl in ipairs(comp.slots) do
        if not sl.member and sl.role == role and sl.pick == class then skip = i; break end
    end
    if not skip then
        for i, sl in ipairs(comp.slots) do if not sl.member and sl.role == role then skip = i; break end end
    end
    local group = {}
    for _, m in ipairs(comp.fixed) do group[#group + 1] = m end
    for i, sl in ipairs(comp.slots) do
        if i ~= skip and sl.pickX then group[#group + 1] = sl.pickX end
    end
    return group
end

-- How many players on the board could fill each open slot (that class, offering that role).
function ns.CountPicks(comp, list)
    for _, sl in ipairs(comp.slots) do
        if sl.pick then
            local n, key = 0, LIST_ROLE[sl.role]
            for _, s in ipairs(list) do if s.class == sl.pick and s[key] then n = n + 1 end end
            sl.count = n
        end
    end
end
