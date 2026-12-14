-- Draft Pick: desirability, 0 to 100%: how much you'd want each player (DESIGN 11). Each
-- factor is 0 to 1; the radar (BoardRadar.lua) weighs them, each weight 0 to 100%.
-- Players who don't offer a role you need count half. Also the board's column sorts and
-- the Proposed section: your top choice for each open slot.
local _, ns = ...

ns.FACTORS = {
    { key = "level", text = "Level", tip = "Higher level, among the players shown (too high for kill XP is already hidden). Counts double while you're under the dungeon's suggested level." },
    { key = "distance", text = "Distance", tip = "In your zone." },
    { key = "utility", text = "Utility", tip = "What they bring that your group lacks: the dungeon's needs, water and portals, summons, help against its creatures, its damage preference." },
    { key = "loot", text = "Loot", tip = "Least gear competition: players who want different gear from you first, then from friends and favorites, guildmates and the rest of the group (Gear for, on the board, picks whose gear comes first). A second of your class counts only for its loot." },
    { key = "makeup", text = "Group makeup", tip = "The strongest group for the dungeon: its needs, damage type (the damage dropdown), creature types, utility your group lacks, how well the class plays the role, and no second of a class." },
}
-- lists: the Fav/Block weight, only while favorites or blocks are set to Bump (Blocks.lua).
ns.DEFAULT_WEIGHTS = { level = 60, distance = 80, utility = 40, loot = 100, makeup = 20, lists = 30 }

function ns.Weights()
    DraftPickDB.weights = DraftPickDB.weights or {}
    local w = DraftPickDB.weights
    if w.loot == nil and w.makeup == nil then -- from 1.1: one Group comp weight, and a mode per character
        local c = type(w.comp) == "number" and w.comp or ns.DEFAULT_WEIGHTS.loot
        local small = math.floor(c * 0.2 + 0.5)
        local best = DraftPickCharDB and DraftPickCharDB.mode == "best"
        w.loot, w.makeup = best and small or c, best and c or small
    end
    w.comp = nil
    for k, v in pairs(ns.DEFAULT_WEIGHTS) do if type(w[k]) ~= "number" then w[k] = v end end
    return w
end
function ns.SetWeight(key, v)
    local w = ns.Weights()
    v = math.max(0, math.min(100, math.floor(v + 0.5)))
    if v == 0 and w[key] ~= nil then -- the factors never all 0: a player's % needs one
        local rest = 0
        for _, f in ipairs(ns.FACTORS) do if f.key ~= key then rest = rest + w[f.key] end end
        if rest == 0 and key ~= "lists" then v = 1 end
    end
    w[key] = v
end

-- Each factor's share of a player's %, in whole percents that always add up to 100 (largest
-- remainder). Fav/Block isn't a share: it moves players by points (Blocks.lua).
function ns.WeightShares()
    local w, total, out, parts, given = ns.Weights(), 0, {}, {}, 0
    for _, f in ipairs(ns.FACTORS) do total = total + w[f.key] end
    for i, f in ipairs(ns.FACTORS) do
        local exact = total > 0 and 100 * w[f.key] / total or 100 / #ns.FACTORS
        out[f.key] = math.floor(exact)
        given = given + out[f.key]
        parts[i] = { key = f.key, rest = exact - out[f.key] }
    end
    table.sort(parts, function(a, b) return a.rest > b.rest end)
    for i = 1, 100 - given do out[parts[i].key] = out[parts[i].key] + 1 end
    return out
end
function ns.ResetWeights() DraftPickDB.weights = { loot = ns.DEFAULT_WEIGHTS.loot } end

-- The Loot and Group makeup weights, for the target group's search and the Why column
-- (both 0: equal).
function ns.Lean()
    local w = ns.Weights()
    if w.loot + w.makeup == 0 then return 1, 1 end
    return w.loot, w.makeup
end

local function Has(group, class)
    for _, m in ipairs(group) do if m.class == class then return true end end
    return false
end

-- What they bring that your group (its members now) lacks, 0 to 1.
function ns.Utility(s, comp)
    local ctx, group = comp.ctx, comp.fixed
    local t, u = ctx.traits or {}, 0
    if t.needs and t.needs[s.class] and not Has(group, s.class) then u = u + 1 end
    if s.class == "MAGE" and not Has(group, "MAGE") then u = u + (s.level >= 40 and 0.7 or 0.5) end
    if s.class == "WARLOCK" and s.level >= 20 and not Has(group, "WARLOCK") then u = u + 0.4 end
    if t.undead and (s.class == "PRIEST" or s.class == "PALADIN") and not (Has(group, "PRIEST") or Has(group, "PALADIN")) then u = u + 0.4 end
    if t.humanoid and (s.class == "MAGE" or s.class == "ROGUE") then u = u + 0.2 end
    if ctx.pref == "physical" and ns.PHYSICAL[s.class] then u = u + 0.3 * ns.PHYSICAL[s.class] end
    if ctx.pref == "caster" and ns.CASTER[s.class] then u = u + 0.3 * ns.CASTER[s.class] end
    return math.min(u, 1)
end

-- 1 for the best (lowest) value of field in list, 0 for the worst; ties share.
local function Percentiles(list, field)
    local out, n = {}, #list
    for i, a in ipairs(list) do
        local better = 0
        for _, b in ipairs(list) do if b[field] < a[field] then better = better + 1 end end
        out[i] = n > 1 and 1 - better / (n - 1) or 1
    end
    return out
end

-- Fills s.factors and s.desire (0 to 100) for each player (or group, Groups.lua) in list,
-- from each entry's raw costs s.loot and s.makeup (lower is better) and the rest.
-- An entry may bring its own levelFit and utility (groups: closeness to your level, what
-- you'd add to them).
-- Under the dungeon's suggested level (ctx.stance "low"), level counts double.
function ns.Desire(list, comp)
    local w = {}
    for k, v in pairs(ns.Weights()) do w[k] = v end
    if comp and comp.ctx and comp.ctx.stance == "low" then w.level = w.level * 2 end
    local total = w.level + w.distance + w.utility + w.loot + w.makeup
    local lo, hi
    for _, s in ipairs(list) do
        lo, hi = math.min(lo or s.level, s.level), math.max(hi or s.level, s.level)
    end
    local loot, makeup = Percentiles(list, "loot"), Percentiles(list, "makeup")
    for i, s in ipairs(list) do
        local f = {
            level = s.levelFit or ((hi and hi > lo) and (s.level - lo) / (hi - lo) or 1),
            distance = s.distanceFit or s.closeness or (s.here and 1 or 0),
            utility = s.utility or ns.Utility(s, comp),
            loot = loot[i],
            makeup = makeup[i],
        }
        local d = 0
        if total > 0 then
            for k, v in pairs(f) do d = d + v * w[k] end
            d = d / total
        end
        -- None of their roles has an open seat (a tank when yours is filled): a tenth, so they
        -- sit well under everyone who fits (it was half, which left a strong one at 30%).
        if not s.fits then d = d * 0.1 end
        s.factors, s.desire = f, math.floor(d * 100 + 0.5)
    end
end

local function Tie(a, b)
    if a.fits ~= b.fits then return a.fits end
    if (a.favorite ~= nil) ~= (b.favorite ~= nil) then return a.favorite ~= nil end -- favorites win ties
    if a.here ~= b.here then return a.here end
    if a.score ~= b.score then return a.score < b.score end
    if a.level ~= b.level then return a.level > b.level end
    return (a.name or "") < (b.name or "")
end
-- The board's column sorts (each a "comes first" order; clicking a header again reverses it).
ns.SORTS = {
    desire = function(a, b) if a.desire ~= b.desire then return a.desire > b.desire end return Tie(a, b) end,
    name = function(a, b) if (a.name or "") ~= (b.name or "") then return (a.name or "") < (b.name or "") end return Tie(a, b) end,
    level = function(a, b) if a.level ~= b.level then return a.level > b.level end return Tie(a, b) end,
    zone = function(a, b)
        if a.here ~= b.here then return a.here end
        if (a.zone or "") ~= (b.zone or "") then return (a.zone or "") < (b.zone or "") end
        return Tie(a, b)
    end,
}

-- fn, with pinned entries kept in place whatever the order (Blocks.lua MarkLists: favorites
-- set to Top of the list first, blocked players set to Bottom of the list last).
function ns.ByPin(fn)
    return function(a, b)
        local pa, pb = a.pin or 0, b.pin or 0
        if pa ~= pb then return pa > pb end
        return fn(a, b)
    end
end

local KEY = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }
-- Your top choice for each open slot of the target group: the most desirable player who
-- offers that role (and whose class can play it), each player once. Tank and healer slots
-- pick first, since fewer players offer them. list: sorted most desirable first.
function ns.Proposed(list, comp)
    local out, used = {}, {}
    for _, role in ipairs({ "TANK", "HEALER", "DAMAGER" }) do
        for _, sl in ipairs(comp.slots) do
            if not sl.member and sl.role == role then
                for _, s in ipairs(list) do
                    if not used[s] and not s.shunned and s[KEY[role]] and ns.ROLE_FIT[role][s.class] then
                        used[s] = true
                        out[#out + 1] = { role = role, solo = s }
                        break
                    end
                end
            end
        end
    end
    return out
end
