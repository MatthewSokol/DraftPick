-- Draft Pick: wishlists (instance goals). Every dungeon item gets one of seven tiers of
-- desirability for you: main spec (MS) best in slot, MS upgrade, off spec (OS) best in slot,
-- OS upgrade, don't care, have or had it, can't equip. What counts as an upgrade comes from the addon picked as
-- the source (Forever Leveling BiS, ItemTree, Pawn, LootOptimizer Forever), or item level.
-- "Best in slot" is the best drop for that slot among the dungeons for your level.
-- A dungeon's list is automatic (BiS and upgrades, or BiS only) or manual: your own picks.
local _, ns = ...

local function CharDB() DraftPickCharDB = DraftPickCharDB or {}; return DraftPickCharDB end

ns.TIERS = {
    { value = 1, text = "MS BiS", tip = "Main spec: the best drop for that slot among dungeons for your level.", color = "ffff9020", weight = 1 },
    { value = 2, text = "MS upgrade", tip = "Main spec: better than what you wear.", color = "ff33ff99", weight = 0.75 },
    { value = 3, text = "OS BiS", tip = "Off spec: the best drop for that slot. Hardly counts as gear competition.", color = "ff66aaff", weight = 0.15 },
    { value = 4, text = "OS upgrade", tip = "Off spec: better than what you wear. Hardly counts as gear competition.", color = "ff99bbdd", weight = 0.1 },
    { value = 5, text = "Don't care", tip = "Not on your wishlist.", color = "ff909090", weight = 0 },
    { value = 6, text = "Can't equip", tip = "Your class or professions can't use it.", color = "ff705050", weight = 0, order = 7 },
    { value = 7, text = "Have/had it", tip = "You have it, had it or know it.", color = "ff8f9f70", weight = 0, order = 6 },
}
-- A tier from another player: older Draft Picks share only "wanted" (true), an MS upgrade.
local function Num(t) return t == true and 2 or t end
function ns.Tier(t) return ns.TIERS[Num(t) or 5] end
function ns.TierText(t) local x = ns.Tier(t); return "|c" .. x.color .. x.text .. "|r" end
function ns.TierOrder(t) local x = ns.Tier(t); return x.order or x.value end -- from most wanted to least
function ns.TierWeight(t) return ns.Tier(t).weight end

-- Modes -----------------------------------------------------------------------------------

-- "all" (best in slot and upgrades), "bis" (best in slot only) or "manual" (picks). All of them are choices saved
-- before 1.6.0: nothing here changes them any more.
function ns.WishDefault() return DraftPickDB and DraftPickDB.wishDefault == "bis" and "bis" or "all" end
-- A dungeon's mode, and whether it's its own (else the default).
function ns.WishMode(key)
    local db = CharDB()
    local own = db.wishModes and db.wishModes[key]
    if not own and DraftPickDB.wishDefault == "manual" and db.goals and db.goals[key] and db.goals[key].items then own = "manual" end
    return own or ns.WishDefault(), own ~= nil
end

-- Your specs --------------------------------------------------------------------------------

-- Your specs (Spec.lua): spec and offs (entries), and how they play: main ({ caster = 1 }) and
-- off (the off specs' ways that aren't the main spec's).
local function Specs()
    local me = ns.Me()
    local spec, how = ns.MainSpec()
    local offs, all = ns.OffSpecs()
    local main = { [spec.kind] = 1 }
    if how == "class default" then main = me.kind and { [me.kind] = 1 } or ns.Kinds(me.class, me.roles and me.roles[1]) end
    local off, has = {}, {}
    for _, s in ipairs(offs) do
        if not main[s.kind] and not has[s.kind] then has[s.kind] = true; off[#off + 1] = s.kind end
    end
    return { class = me.class, level = me.level, main = main, off = off, spec = spec, how = how, offs = offs, all = all }
end
local function IsOff(me, field, value)
    for _, s in ipairs(me.offs) do if s[field] == value then return true end end
    return false
end

-- Sources: ready() says whether it can judge now; judge(f, link, me) returns what the item is
-- worth over what you wear, { main = score, off = score } (nil: no upgrade), or nil, "loading".

local function FLB()
    local a = ForeverLevelingBiS_API
    return type(a) == "table" and (a.version or 1) >= 4 and type(a.GetGain) == "function" and a or nil
end
local function Lines()
    local a = FLB()
    local ok, lines = pcall(function() return a and a.GetSpecLines and a.GetSpecLines() end)
    return ok and type(lines) == "table" and lines or {}
end
local Weights
-- Its lines for your specs: { [line] = "main" or "off" }, the ways to play no off line covers,
-- and whether it can judge your main spec: by a line, or by its weights (else its own main
-- spec, line 1, stands in).
local function MyLines(me)
    local use, found, left, covered = {}, false, {}, {}
    local lines = Lines()
    for i, l in ipairs(lines) do
        if not found and me.how ~= "class default" and type(l) == "table" and l.spec == me.spec.key then use[i], found = "main", true end
    end
    local own = not found and me.how ~= "class default" and Weights(me, me.spec) ~= nil
    if not found and not own then use[1] = "main" end
    for i, l in ipairs(lines) do
        if not use[i] and type(l) == "table" then
            for _, s in ipairs(me.offs) do if s.key == l.spec then use[i], covered[s.kind] = "off", true end end
            if me.all and not use[i] then -- other weights, or a build we don't know
                local s = ns.FindSpec(l.spec)
                use[i] = "off"
                if s then covered[s.kind] = true end
            end
        end
    end
    for _, kind in ipairs(me.off) do if not covered[kind] then left[#left + 1] = kind end end
    me.unlined = {} -- your specs without a line that its weights can judge: { { spec, "main" or "off" } }
    if own then me.unlined[1] = { me.spec, "main" } end
    for _, s in ipairs(me.offs) do
        local has = false
        for _, l in ipairs(lines) do has = has or type(l) == "table" and l.spec == s.key end
        if not has and Weights(me, s) then me.unlined[#me.unlined + 1] = { s, "off" } end
    end
    return use, left, found or me.how == "class default" or #lines == 0 or own
end

-- Off spec without a source that knows it: fits that way of playing your class (kinds; default:
-- all your off specs'), with a higher item level than what you wear.
local function OffByLevel(f, me, kinds)
    if (f.ilvl or 0) <= ns.WornLevel(f.slot) then return nil end
    for _, kind in ipairs(kinds or me.off) do
        if (ns.ClassWants(me.class, me.level, { [kind] = 1 }, f) or 0) >= 0.5 then return f.ilvl end
    end
end

-- A spec Forever Leveling BiS has no line for: its weights for that spec (GetWeights answers for
-- any), over the item's stats as the game gives them. In points, as its own gains are.
local STAT_KEYS = { STRENGTH = "str", AGILITY = "agi", STAMINA = "sta", INTELLECT = "int", SPIRIT = "spi", ATTACK_POWER = "atkpwr",
    RANGED_ATTACK_POWER = "rgdatkpwr", SPELL_POWER = "splpwr", SPELL_DAMAGE_DONE = "spldmg", SPELL_HEALING_DONE = "splheal",
    ARCANE_DAMAGE_DONE = "arcsplpwr", FIRE_DAMAGE_DONE = "firsplpwr", FROST_DAMAGE_DONE = "frosplpwr", HOLY_DAMAGE_DONE = "holsplpwr",
    NATURE_DAMAGE_DONE = "natsplpwr", SHADOW_DAMAGE_DONE = "shasplpwr", MANA_REGENERATION = "manargn", POWER_REGEN0 = "manargn",
    DEFENSE_SKILL_RATING = "defrtng", BLOCK_VALUE = "block", DAMAGE_PER_SECOND = "dps" }
local statsOf = {}
local function Worth(weights, link)
    local s = statsOf[link]
    if not s then
        local Stats = (C_Item and C_Item.GetItemStats) or GetItemStats
        local ok, t = pcall(Stats, link)
        if not ok or type(t) ~= "table" then return nil end
        s = { armor = t.RESISTANCE0_NAME }
        for k, v in pairs(t) do
            local key = STAT_KEYS[k:match("^ITEM_MOD_(.+)_SHORT$") or ""]
            if key and type(v) == "number" then s[key] = (s[key] or 0) + v end
        end
        statsOf[link] = s
    end
    local n = 0
    for key, v in pairs(s) do n = n + v * (weights[key] or 0) end
    return n
end
function Weights(me, spec)
    me.weights = me.weights or {}
    if me.weights[spec.key] == nil then
        local a = FLB()
        local ok, w = pcall(function() return a.GetWeights(me.class, spec.key) end)
        me.weights[spec.key] = ok and type(w) == "table" and next(w) and w or false
    end
    return me.weights[spec.key] or nil
end
-- The points an item gains a spec over what you wear, or nil and whether that's still loading.
local function Gain(me, spec, f, link)
    local w = Weights(me, spec)
    if not w then return nil end
    local mine, least = Worth(w, link), nil
    if not mine then return nil, true end
    for _, links in ipairs(ns.WornChoices(f.slot, spec.kind ~= "caster")) do
        local sum = 0
        for _, l in pairs(links) do
            local n = Worth(w, l)
            if not n then return nil, true end
            sum = sum + n
        end
        least = math.min(least or sum, sum)
    end
    return mine - (least or 0)
end

local function LOF()
    local u = type(_G.LOF) == "table" and _G.LOF.Resolver and _G.LOF.Resolver.Upgrade or nil
    return u
end

-- Pawn's visible scales made for your class: { [scale name] = "main", "off" or "other" }, and
-- whether your main spec has one. Without one, every scale it shows counts as your main spec.
local function PawnScales(me)
    if me.scales then return me.scales, me.scaled end
    local out, found = {}, false
    local _, _, classID = UnitClass("player")
    for name, s in pairs(type(PawnCommon) == "table" and type(PawnCommon.Scales) == "table" and PawnCommon.Scales or {}) do
        if type(s) == "table" and s.ClassID == classID and s.SpecID and (type(PawnIsScaleVisible) ~= "function" or PawnIsScaleVisible(name)) then
            out[name] = s.SpecID == me.spec.pawn and "main" or IsOff(me, "pawn", s.SpecID) and "off" or "other"
            found = found or out[name] == "main"
        end
    end
    me.scales, me.scaled = found and out or {}, found
    return me.scales, me.scaled
end

local SOURCES = {
    { key = "flb", text = "Forever Leveling BiS", ready = function() return FLB() ~= nil end,
      judge = function(f, link, me)
        local a, out = FLB(), {}
        if not me.lines then me.lines, me.left = MyLines(me) end
        for i, k in pairs(me.lines) do
            for _, opts in ipairs({ false, { later = true } }) do -- wearable now, or at a higher level
                local ok, gain, loading = pcall(a.GetGain, link, i, opts or nil)
                if ok and loading == true then return nil, "loading" end
                if ok and type(gain) == "number" and gain >= (a.UPGRADE_GAIN or 0.05) then out[k] = math.max(out[k] or 0, gain) end
            end
        end
        for _, u in ipairs(me.unlined) do
            local gain, loading = Gain(me, u[1], f, link)
            if loading then return nil, "loading" end
            if gain and gain >= (a.UPGRADE_GAIN or 0.05) then out[u[2]] = math.max(out[u[2]] or 0, gain) end
        end
        if not out.main and not out.off and #me.unlined == 0 then out.off = OffByLevel(f, me, me.left) end -- an off spec it has no line for
        return out
      end },
    { key = "itemtree", text = "ItemTree",
      ready = function() return type(ItemTreeAPI) == "table" and type(ItemTreeAPI.GetItemFacts) == "function" and type(ItemTreeAPI.IsReady) == "function" end,
      judge = function(f, link, me)
        if not ItemTreeAPI.IsReady() then
            if ItemTreeAPI.RequestData then pcall(ItemTreeAPI.RequestData) end
            return nil, "loading"
        end
        local ok, facts = pcall(ItemTreeAPI.GetItemFacts, f.id, link)
        local g = ok and type(facts) == "table" and facts.keep and facts.keep.gear
        local out = {}
        if not g or not g.upgrade then return out end
        local specs = type(g.specs) == "table" and g.specs or {}
        for _, it in ipairs(specs) do
            if it == me.spec.it then out.main = f.ilvl elseif IsOff(me, "it", it) then out.off = f.ilvl end
        end
        if #specs == 0 then out.main = f.ilvl end
        return out
      end },
    { key = "pawn", text = "Pawn", ready = function() return type(PawnGetItemData) == "function" and type(PawnIsItemAnUpgrade) == "function" end,
      judge = function(f, link, me)
        if type(PawnIsReady) == "function" and not PawnIsReady() then return nil, "loading" end
        local ok, item = pcall(PawnGetItemData, link)
        if not ok or not item or not item.Link then return nil, "loading" end
        local ok2, info = pcall(PawnIsItemAnUpgrade, item)
        local out = {}
        local scales = PawnScales(me)
        for _, u in ipairs(ok2 and type(info) == "table" and info or {}) do
            local k = scales[u.ScaleName] or "main" -- a scale of your own making counts as main spec
            if k ~= "other" then out[k] = math.max(out[k] or 0, u.PercentUpgrade or 0) end
        end
        if not out.main and not out.off then out.off = OffByLevel(f, me) end
        return out
      end },
    { key = "lof", text = "LootOptimizer Forever",
      ready = function() -- not while its Upgrade Advisor is off: it answers nothing then
        local u = LOF()
        return u ~= nil and type(u.GetTooltipInfo) == "function" and (type(u.IsEnabled) ~= "function" or u.IsEnabled() == true)
      end,
      judge = function(f, link, me)
        local ok, info = pcall(LOF().GetTooltipInfo, link)
        if not ok or type(info) ~= "table" then return nil, "loading" end
        local s = info.self
        if type(s) == "table" then return { main = s.emptySlot and 1000 or s.percent or 0 } end
        return { off = OffByLevel(f, me) }
      end },
    { key = "ilvl", text = "Item level", ready = function() return true end,
      judge = function(f, _, me)
        local fit = ns.ClassWants(me.class, me.level, me.main, f) or 0
        if fit >= 0.5 and (f.ilvl or 0) > ns.WornLevel(f.slot) then return { main = f.ilvl * fit } end
        return { off = OffByLevel(f, me) }
      end },
}

local me -- your specs (Specs), until something changes them
local function Source(key) for _, s in ipairs(SOURCES) do if s.key == key then return s end end end
local function Ready(s) local ok, yes = pcall(s.ready); return ok and yes and true or false end

-- The source in use (its key), and the one you picked when it can't be used now.
function ns.WishSource()
    local want = DraftPickDB and DraftPickDB.wishSource
    local s = want and Source(want)
    if s and Ready(s) then return s.key end
    for _, o in ipairs(SOURCES) do if Ready(o) then return o.key, s and s.text or nil end end
end
-- Says when the source can't judge for the spec you play, else nil.
function ns.WishSpecWarning()
    me = me or Specs()
    if me.how == "class default" then return nil end
    local key = ns.WishSource()
    if key == "flb" and not select(3, MyLines(me)) then
        return "Forever Leveling BiS isn't set up for " .. me.spec.label .. ": judging by its own main spec. Add it in /bis."
    elseif key == "pawn" and not select(2, PawnScales(me)) then
        return "Pawn shows no " .. me.spec.label .. " scale: judging by the scales it shows."
    elseif key == "lof" and me.how == "chosen" then
        return "LootOptimizer Forever judges by your talents, whatever spec you pick."
    end
end

-- Verdicts and the best drop per slot ---------------------------------------------------------

local verdicts, best = {}, nil
local building, queued = false, false
local retries, retry = 0, nil -- how often a source that was still loading was asked again, and the next time

local SLOT_KEY = { INVTYPE_ROBE = "INVTYPE_CHEST", INVTYPE_WEAPONMAINHAND = "INVTYPE_WEAPON", INVTYPE_SHIELD = "INVTYPE_WEAPONOFFHAND",
    INVTYPE_HOLDABLE = "INVTYPE_WEAPONOFFHAND", INVTYPE_RANGEDRIGHT = "INVTYPE_RANGED", INVTYPE_THROWN = "INVTYPE_RANGED" }
local TWO = { INVTYPE_FINGER = true, INVTYPE_TRINKET = true } -- two worn: the best two

local function Verdict(f, link)
    local v = not link and verdicts[f.id]
    if v then return v end
    if not f.link or not ns.WearableSlot(f.slot) then return {} end
    me = me or Specs()
    local why
    v, why = Source(ns.WishSource()).judge(f, link or f.link, me)
    if not v then
        if retries < 5 and not retry then -- the source is still loading: ask again in 3 seconds, then in 6, 12, 24 and 48
            local this = {}
            retries, retry = retries + 1, this
            C_Timer.After(1.5 * 2 ^ retries, function() if retry == this then retry = nil; ns.WishAskAgain() end end)
        end
        return {}, why
    end
    if not link then verdicts[f.id] = v end
    return v
end

local function Usable(f) return (f.minLevel or 0) <= (UnitLevel("player") or 1) end

-- The drops of every dungeon for your level, each once.
local function Drops()
    local ids, seen = {}, {}
    for _, d in ipairs(ns.GoalDungeons()) do
        if d.min and not d.raid and ns.LevelFits(d.min, d.max, ns.GoalTopBossLevel(d.key)) then
            for _, e in ipairs(ns.GoalLoot(d.key)) do
                if not seen[e.id] then seen[e.id] = true; ids[#ids + 1] = e.id end
            end
        end
    end
    return ids
end
-- Ranks them, a few items at a time so it never hitches, and not in a fight.
local afterTour -- the tour swaps in its own dungeon, spec and source: your lists are ranked once it ends
local function Build()
    if ns.IsDemo and ns.IsDemo() then afterTour = true; return end
    if building then queued = true; return end
    building, queued = true, false
    local ids, at, new = nil, 1, {}
    local function Step()
        if ns.IsDemo and ns.IsDemo() then building, afterTour = false, true; return end -- the tour's spec and source would judge the rest
        if InCombatLockdown and InCombatLockdown() then return C_Timer.After(2, Step) end
        if not ids then ids, queued = Drops(), false; return C_Timer.After(0.05, Step) end -- with all that changed until now
        for _ = 1, 4 do
            local f = ids[at] and ns.ItemFacts(ids[at])
            at = at + 1
            if f and not f.recipe and Usable(f) and not (f.classes and not f.classes[select(2, UnitClass("player"))]) then
                local slot = SLOT_KEY[f.slot] or f.slot or ""
                for which, score in pairs((Verdict(f))) do
                    new[slot .. which] = new[slot .. which] or {}
                    table.insert(new[slot .. which], score)
                end
            end
        end
        if at <= #ids then return C_Timer.After(0.05, Step) end
        for _, list in pairs(new) do table.sort(list, function(a, b) return a > b end) end
        building, best = false, new
        ns.GoalsChanged()
        if queued then C_Timer.After(2, Build) end
    end
    C_Timer.After(1, Step) -- a moment, so a burst of changes is ranked once
end

-- Your gear, level, specs or the source changed: judge everything again.
function ns.WishStale()
    verdicts, me, retries, retry = {}, nil, 0, nil
    if best or building or (ns.IsDemo and ns.IsDemo()) then Build() end -- the old ranking stands until the new one is ready
    ns.GoalsChanged()
end
function ns.WishAfterTour() if afterTour then afterTour = nil; ns.WishStale() end end
-- Item data, an answer or a new drop came in: rank again, if anything has asked for a ranking yet.
function ns.WishAskAgain()
    if best or building then Build() end
    ns.GoalsChanged()
end
ns.OnItemsLoaded(ns.WishAskAgain)

-- Forever Leveling BiS says something changed, also on many bag changes: judge again only when
-- its specs or stat weights did (your gear, level and talents are watched in Goals.lua).
local function Setup()
    local a, out = FLB(), {}
    local _, class = UnitClass("player")
    for _, l in ipairs(Lines()) do
        out[#out + 1] = table.concat({ tostring(l.spec), tostring(l.setup), tostring(l.weights), tostring(l.compare) }, ":")
        local ok, w = pcall(function() return a.GetWeights(class, l.spec, nil, l.setup) end)
        local list = {}
        for k, v in pairs(ok and type(w) == "table" and w or {}) do list[#list + 1] = tostring(k) .. "=" .. tostring(v) end
        table.sort(list)
        out[#out + 1] = table.concat(list, ",")
    end
    return table.concat(out, ";")
end
local setup, watching
function ns.WatchSource()
    local a = FLB()
    if watching or not a or type(a.OnChanged) ~= "function" then return end
    watching = true
    pcall(a.OnChanged, function()
        if ns.WishSource() ~= "flb" then return end
        local now = Setup()
        if now ~= setup then setup = now; ns.WishStale() end
    end)
end

-- true while the first best in slot ranking is being made: until then the best items read as upgrades.

local function IsBest(f, which, score)
    if not best then
        if not building then Build() end
        return false
    end
    if not Usable(f) then return false end
    local list = best[(SLOT_KEY[f.slot] or f.slot or "") .. which]
    local top = list and list[TWO[f.slot] and math.min(2, #list) or 1]
    return not top or score >= top - 0.0001
end

-- The automatic tier of an item for you, and why. link: the drop's own link when it has a
-- suffix ("of the Bear") the plain item doesn't.
function ns.AutoTier(id, f, professions, link)
    if not f then return 5, "loading" end
    local _, class = UnitClass("player")
    if f.recipe then
        local rank = professions[f.recipe]
        if not rank then return 6, "not your profession" end
        if ns.Owned(id) then return 7, "you have or had it" end
        if ns.RecipeKnown(id) and not ns.WantAgain(id) then return 7, "you know it" end
        local at = type(rank) == "number" and f.skill and rank < f.skill and (" (at skill " .. f.skill .. ")") or ""
        -- What it makes binds to you: the recipe is worth what that item is.
        local made = ns.RecipeProduct(id)
        local m = made and ns.ItemFacts(made)
        if made and not m and not ns.ItemMissing(made) then return 5, "loading" end
        if m and not m.recipe and m.bop and ns.WearableSlot(m.slot) then
            local tier, why = ns.AutoTier(made, m, professions)
            return tier, "makes " .. m.name .. ": " .. why .. at
        end
        return 2, "for your " .. f.recipe .. at
    end
    if f.classes and not f.classes[class] then return 6, "for other classes" end
    if not ns.CanEquip(class, f) then return 6, "your class can't use it" end
    if ns.Owned(id) then return 7, "you have or had it" end
    if CharDB().goalPassed and CharDB().goalPassed[id] then return 5, "you passed on it" end
    local v, why = Verdict(f, link)
    if not v.main and not why and ns.WantAgain(id) and ns.IsWorn(id) then -- it can't beat itself: does anything else?
        if IsBest(f, "main", 0) then return 1, "best for its slot: you wear it" end
        return 2, "you want another one"
    end
    local later = not Usable(f) and (" at level " .. f.minLevel) or ""
    if v.main then
        if IsBest(f, "main", v.main) then return 1, "best for its slot" end
        return 2, "an upgrade" .. later
    end
    if f.classes then return 2, "a class item" end
    if v.off then
        if IsBest(f, "off", v.off) then return 3, "off spec: best for its slot" end
        return 4, "off spec: an upgrade" .. later
    end
    if why then return 5, why end
    if f.use then return 5, "has a Use: effect; pick a tier if you want it" end
    return 5, "not an upgrade"
end
-- BiS only: upgrades drop off the list.
function ns.BisOnly(tier) return (tier == 2 or tier == 4) and 5 or tier end

