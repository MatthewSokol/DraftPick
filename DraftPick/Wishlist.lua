-- Draft Pick: wishlists (instance goals). Every dungeon item gets one of six tiers of
-- desirability for you: main spec (MS) best in slot, MS upgrade, off spec (OS) best in slot,
-- OS upgrade, don't care, can't equip. What counts as an upgrade comes from the addon picked as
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
    { value = 6, text = "Can't equip", tip = "Your class or professions can't use it.", color = "ff705050", weight = 0 },
}
-- A tier from another player: older Draft Picks share only "wanted" (true), an MS upgrade.
local function Num(t) return t == true and 2 or t end
function ns.Tier(t) return ns.TIERS[Num(t) or 5] end
function ns.TierText(t) local x = ns.Tier(t); return "|c" .. x.color .. x.text .. "|r" end
function ns.TierWeight(t) return ns.Tier(t).weight end

-- Modes -----------------------------------------------------------------------------------

ns.WISH_MODES = {
    { value = "all", text = "Auto: BiS + upgrades", tip = "Everything that's an upgrade for you. Follows your gear and level." },
    { value = "bis", text = "Auto: BiS only", tip = "Only the best drop for each slot. Follows your gear and level." },
    { value = "manual", text = "Manual", tip = "Your own picks, until you change them. Refresh fills them in from the automatic list." },
}
function ns.WishModeText(m)
    for _, c in ipairs(ns.WISH_MODES) do if c.value == m then return c.text end end
end
function ns.WishDefault() return DraftPickDB and DraftPickDB.wishDefault or "all" end
function ns.SetWishDefault(m) DraftPickDB.wishDefault = m ~= "all" and m or nil; ns.GoalsChanged(true) end
-- A dungeon's mode, and whether it's its own (else the default).
function ns.WishMode(key)
    local own = CharDB().wishModes and CharDB().wishModes[key]
    return own or ns.WishDefault(), own ~= nil
end
function ns.SetWishMode(key, m)
    local db = CharDB()
    db.wishModes = db.wishModes or {}
    db.wishModes[key] = m ~= "default" and m or nil
    ns.GoalsChanged(true)
end

-- Your specs --------------------------------------------------------------------------------

-- How you play your main spec ({ caster = 1 }), and your class's other ways (off specs).
local function Specs()
    local me = ns.Me()
    local main = me.kind and { [me.kind] = 1 } or ns.Kinds(me.class, me.roles and me.roles[1])
    local off = {}
    for kind in pairs(ns.GEAR[me.class] or {}) do if not main[kind] then off[#off + 1] = kind end end
    return { class = me.class, level = me.level, main = main, off = off }
end

function ns.OffSpec() return CharDB().offSpec or "all" end
function ns.SetOffSpec(v) CharDB().offSpec = v ~= "all" and v or nil; ns.WishStale() end

-- Sources: ready() says whether it can judge now; judge(f, link, me) returns what the item is
-- worth over what you wear, { main = score, off = score } (nil: no upgrade), or nil, "loading".

local function Meta(folder)
    local get = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local ok, name, _, _, _, reason = pcall(get, folder)
    return ok and name and reason ~= "MISSING"
end

local function FLB()
    local a = ForeverLevelingBiS_API
    return type(a) == "table" and (a.version or 1) >= 4 and type(a.GetGain) == "function" and a or nil
end
local function Lines()
    local a = FLB()
    local ok, lines = pcall(function() return a and a.GetSpecLines and a.GetSpecLines() end)
    return ok and type(lines) == "table" and lines or {}
end
local function LineName(l) return type(l) == "table" and (l.label or l.spec) or nil end

-- Off spec choices: all, none, or (Forever Leveling BiS) one of the specs it lists for you.
function ns.OffSpecChoices()
    local out = { { value = "all", text = "All other specs", tip = "Items for any other spec of your class count as off spec." },
        { value = "none", text = "None", tip = "No off spec: only main spec items are on your lists." } }
    for i, l in ipairs(ns.WishSource() == "flb" and Lines() or {}) do
        local name = LineName(l)
        if i > 1 and name then out[#out + 1] = { value = name, text = name, tip = "Only this off spec." } end
    end
    return out
end

-- Off spec without a source that knows your specs: fits another way of playing your class,
-- with a higher item level than what you wear.
local function OffByLevel(f, me)
    if ns.OffSpec() == "none" or (f.ilvl or 0) <= ns.WornLevel(f.slot) then return nil end
    for _, kind in ipairs(me.off) do
        if (ns.ClassWants(me.class, me.level, { [kind] = 1 }, f) or 0) >= 0.5 then return f.ilvl end
    end
end

local function LOF()
    local u = type(LOF) == "table" and LOF.Resolver and LOF.Resolver.Upgrade or nil
    return u
end

local SPEC_KIND = { holy = "caster", discipline = "caster", shadow = "caster", elemental = "caster", restoration = "caster", balance = "caster",
    arcane = "caster", fire = "caster", frost = "caster", affliction = "caster", demonology = "caster", destruction = "caster",
    beast_mastery = "ranged", marksmanship = "ranged", survival = "ranged" }

local SOURCES = {
    { key = "flb", text = "Forever Leveling BiS", folder = "ForeverLevelingBiS", ready = function() return FLB() ~= nil end,
      judge = function(_, link)
        local a, out, want = FLB(), {}, ns.OffSpec()
        for i = 1, math.max(1, #Lines()) do
            if i == 1 or want == "all" or want == LineName(Lines()[i]) then
                for _, opts in ipairs({ false, { later = true } }) do -- wearable now, or at a higher level
                    local ok, gain, loading = pcall(a.GetGain, link, i, opts or nil)
                    if ok and loading == true then return nil, "loading" end
                    if ok and type(gain) == "number" and gain >= (a.UPGRADE_GAIN or 0.05) then
                        local k = i == 1 and "main" or "off"
                        out[k] = math.max(out[k] or 0, gain)
                    end
                end
            end
        end
        return out
      end },
    { key = "itemtree", text = "ItemTree", folder = "ItemTree",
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
        for _, spec in ipairs(type(g.specs) == "table" and g.specs or {}) do
            out[me.main[SPEC_KIND[spec] or "melee"] and "main" or "off"] = f.ilvl
        end
        if not next(out) then out.main = f.ilvl end
        if ns.OffSpec() == "none" then out.off = nil end
        return out
      end },
    { key = "pawn", text = "Pawn", folder = "Pawn", ready = function() return type(PawnGetItemData) == "function" and type(PawnIsItemAnUpgrade) == "function" end,
      judge = function(f, link, me)
        if not PawnIsInitialized then return nil, "loading" end
        local ok, item = pcall(PawnGetItemData, link)
        if not ok or not item or not item.Link then return nil, "loading" end
        local ok2, info = pcall(PawnIsItemAnUpgrade, item)
        local out = {}
        for _, u in ipairs(ok2 and type(info) == "table" and info or {}) do out.main = math.max(out.main or 0, u.PercentUpgrade or 0) end
        if not out.main then out.off = OffByLevel(f, me) end
        return out
      end },
    { key = "lof", text = "LootOptimizer Forever", folder = "LOF",
      ready = function() local u = LOF(); return u ~= nil and type(u.GetTooltipInfo) == "function" end,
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

local function Source(key) for _, s in ipairs(SOURCES) do if s.key == key then return s end end end
local function Ready(s) local ok, yes = pcall(s.ready); return ok and yes and true or false end

-- The source in use (its key), and the one you picked when it can't be used now.
function ns.WishSource()
    local want = DraftPickDB and DraftPickDB.wishSource
    local s = want and Source(want)
    if s and Ready(s) then return s.key end
    for _, o in ipairs(SOURCES) do if Ready(o) then return o.key, s and s.text or nil end end
end
function ns.WishSourceText()
    local key, missing = ns.WishSource()
    local picked = DraftPickDB and DraftPickDB.wishSource
    return (picked and not missing) and Source(key).text or ("Auto (" .. Source(key).text .. ")")
end
-- The dropdown's choices: auto, then the sources that can judge right now.
function ns.WishSourceChoices()
    local out = { { value = "auto", text = "Auto", tip = "The first of these you have: Forever Leveling BiS, ItemTree, Pawn, LootOptimizer Forever, else item level." } }
    for _, s in ipairs(SOURCES) do
        if Ready(s) then
            out[#out + 1] = { value = s.key, text = s.text, tip = s.key == "ilvl" and "A fit for your class with a higher item level than what you wear."
                or (s.text .. " says what's an upgrade for you.") }
        elseif Meta(s.folder) then
            out[#out + 1] = { value = s.key, text = s.text .. " (not ready)", tip = "Installed, but turned off or still starting: it can't be picked now.", disabled = true }
        end
    end
    return out
end
function ns.SetWishSource(key)
    local s = Source(key)
    if key ~= "auto" and not (s and Ready(s)) then return ns.Print("that source isn't ready.") end
    DraftPickDB.wishSource = key ~= "auto" and key or nil
    ns.WishStale()
end

-- Verdicts and the best drop per slot ---------------------------------------------------------

local verdicts, best, me = {}, nil, nil
local building, queued, retries = false, false, 0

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
        if retries < 5 then -- the source is still loading: ask again shortly
            retries = retries + 1
            C_Timer.After(3, function() ns.GoalsChanged() end)
        end
        return {}, why
    end
    if not link then verdicts[f.id] = v end
    return v
end

local function Usable(f) return (f.minLevel or 0) <= (UnitLevel("player") or 1) end

-- Ranks the drops of every dungeon for your level, a few items at a time so it never hitches.
local function Build()
    if building then queued = true; return end
    building, queued = true, false
    local ids, seen, at, new = {}, {}, 1, {}
    for _, d in ipairs(ns.GoalDungeons()) do
        if d.min and ns.LevelFits(d.min, d.max, ns.GoalTopBossLevel(d.key)) then
            for _, e in ipairs(ns.GoalLoot(d.key)) do
                if not seen[e.id] then seen[e.id] = true; ids[#ids + 1] = e.id end
            end
        end
    end
    local function Step()
        if InCombatLockdown and InCombatLockdown() then return C_Timer.After(2, Step) end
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
    verdicts, me, retries = {}, nil, 0
    if best or building then Build() end -- the old ranking stands until the new one is ready
    ns.GoalsChanged()
end
ns.OnItemsLoaded(function() if best or building then Build() end end)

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
        if not professions[f.recipe] then return 6, "not your profession" end
        if ns.Owned(id) then return 5, "you have or had it" end
        if ns.RecipeKnown(id) then return 5, "you know it" end
        return 2, "for your " .. f.recipe
    end
    if f.classes and not f.classes[class] then return 6, "for other classes" end
    if not ns.CanEquip(class, f) then return 6, "your class can't use it" end
    if ns.Owned(id) then return 5, "you have or had it" end
    if CharDB().goalPassed and CharDB().goalPassed[id] then return 5, "you passed on it" end
    local v, why = Verdict(f, link)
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

-- A drop's tier for you in dungeon key: from its list, else (an item the list doesn't know,
-- such as a world drop) judged on the spot. Manual lists hold only your picks. Returns the tier,
-- why, the item id and whether it's on the dungeon's list.
function ns.DropTier(link, key)
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if not id then return 5, "" end
    local g = key and ns.MyGoals(key)
    for _, item in ipairs(g and g.list or {}) do if item.id == id then return item.tier, item.why, id, true end end
    local mode = key and ns.WishMode(key) or ns.WishDefault()
    if mode == "manual" then return 5, "not on your list", id end
    local tier, why = ns.AutoTier(id, ns.ItemFacts(id), ns.MyProfessions(), link)
    return mode == "bis" and ns.BisOnly(tier) or tier, why, id
end
