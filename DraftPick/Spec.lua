-- Draft Pick: which specs your wishlists are for. Main spec: auto (the talents you have active,
-- the tree with the most points) or one you pick. Off spec: auto (your second talents once you
-- have dual spec, else every other spec of your class), all, none, or one you pick. Both are
-- saved per character. The table and the look match Bargain Basement's spec list.
local _, ns = ...

local function CharDB() DraftPickCharDB = DraftPickCharDB or {}; return DraftPickCharDB end

-- Per class, in talent tree order: key (Forever Leveling BiS's), tree (talent tab), label, kind
-- (how it plays: Data.lua's GEAR), icon, pawn (Pawn's SpecID), it (ItemTree's key).
local function S(key, tree, label, kind, icon, pawn, it)
    return { key = key, tree = tree, label = label, kind = kind, icon = "Interface\\Icons\\" .. icon, pawn = pawn or tree, it = it or key }
end
local SPECS = {
    WARRIOR = { S("arms", 1, "Arms", "melee", "Ability_Warrior_SavageBlow"), S("fury", 2, "Fury", "melee", "Ability_Warrior_InnerRage"),
        S("protection", 3, "Protection", "melee", "INV_Shield_06") },
    PALADIN = { S("holy", 1, "Holy", "caster", "Spell_Holy_HolyBolt"), S("protection", 2, "Protection", "melee", "Spell_Holy_DevotionAura"),
        S("retribution", 3, "Retribution", "melee", "Spell_Holy_AuraOfLight") },
    HUNTER = { S("beastmastery", 1, "Beast Mastery", "ranged", "Ability_Hunter_BeastTaming", nil, "beast_mastery"),
        S("marksmanship", 2, "Marksmanship", "ranged", "Ability_Marksmanship"), S("survival", 3, "Survival", "ranged", "Ability_Hunter_SwiftStrike"),
        S("survivalmelee", 3, "Survival (melee)", "ranged", "Ability_Hunter_SwiftStrike", nil, "survival") },
    ROGUE = { S("assassination", 1, "Assassination", "melee", "Ability_Rogue_Eviscerate"), S("combat", 2, "Combat", "melee", "Ability_BackStab"),
        S("subtlety", 3, "Subtlety", "melee", "Ability_Stealth") },
    PRIEST = { S("discipline", 1, "Discipline", "caster", "Spell_Holy_WordFortitude"), S("holy", 2, "Holy", "caster", "Spell_Holy_HolyBolt"),
        S("shadow", 3, "Shadow", "caster", "Spell_Shadow_ShadowWordPain") },
    SHAMAN = { S("elemental", 1, "Elemental", "caster", "Spell_Nature_Lightning"), S("enhancement", 2, "Enhancement", "melee", "Spell_Nature_LightningShield"),
        S("restoration", 3, "Restoration", "caster", "Spell_Nature_MagicImmunity") },
    MAGE = { S("arcane", 1, "Arcane", "caster", "Spell_Holy_MagicalSentry"), S("fire", 2, "Fire", "caster", "Spell_Fire_FireBolt02"),
        S("frost", 3, "Frost", "caster", "Spell_Frost_FrostBolt02") },
    WARLOCK = { S("affliction", 1, "Affliction", "caster", "Spell_Shadow_DeathCoil"), S("demonology", 2, "Demonology", "caster", "Spell_Shadow_Metamorphosis"),
        S("destruction", 3, "Destruction", "caster", "Spell_Shadow_RainOfFire") },
    DRUID = { S("balance", 1, "Balance", "caster", "Spell_Nature_StarFall"), S("feral", 2, "Feral (cat)", "melee", "Ability_Druid_CatForm", nil, "feral_dps"),
        S("bear", 2, "Feral (bear)", "melee", "Ability_Racial_BearForm", 3, "feral_tank"), S("restoration", 3, "Restoration", "caster", "Spell_Nature_HealingTouch", 4) },
}
-- Before any talent points: the usual levelling spec.
local STARTER = { WARRIOR = "arms", PALADIN = "retribution", HUNTER = "marksmanship", ROGUE = "combat", PRIEST = "shadow",
    SHAMAN = "enhancement", MAGE = "frost", WARLOCK = "affliction", DRUID = "feral" }

local function Mine()
    local _, class = UnitClass("player")
    return SPECS[class] or {}, class
end
local function Find(key) for _, s in ipairs((Mine())) do if s.key == key then return s end end end

ns.FindSpec = Find

-- Talents -----------------------------------------------------------------------------------

local function Try(t, name, ...)
    local fn = type(t) == "table" and t[name]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return v end
end

-- Points per talent tree of one talent setup (a trait config), in tree order; nil when unknown.
local function Points(config)
    if type(config) ~= "number" or config <= 0 then return nil end -- the client crashes on some calls with 0 or less
    local info = Try(C_Traits, "GetConfigInfo", config) or Try(C_Traits, "GetConfigInfo", Try(C_ClassTalents, "GetActiveConfigID"))
    local tree = type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
    local groups = tree and Try(C_Traits, "GetGroupDisplayInfoByTreeID", tree)
    if type(groups) ~= "table" or #groups == 0 then return nil end
    local order, ids, out = {}, {}, {}
    for i, g in ipairs(groups) do order[i] = g end
    table.sort(order, function(a, b) return (a.orderIndex or 0) < (b.orderIndex or 0) end)
    for i, g in ipairs(order) do ids[i], out[i] = g.groupID, 0 end
    for _, c in ipairs(Try(C_Traits, "GetGroupCurrencyInfo", config, ids) or {}) do
        local first = type(c.currencyInfos) == "table" and c.currencyInfos[1]
        for i, id in ipairs(ids) do if id == c.traitNodeGroupID then out[i] = tonumber(first and first.spent) or 0 end end
    end
    return out
end

-- The spec with the most points (the first on a tie); nil when none are spent.
local function Biggest(points)
    local tree, most = nil, 0
    for i, n in ipairs(points or {}) do if n > most then tree, most = i, n end end
    for _, s in ipairs((Mine())) do if s.tree == tree then return s end end
end

local function Detected()
    local s = Biggest(Points(Try(C_ClassTalents, "GetActiveConfigID")))
    if s then return s, "talents" end
    local specs, class = Mine()
    return Find(STARTER[class]) or specs[1], "class default"
end
-- Your main spec's entry, and how it's known: "chosen", "talents" or "class default".
function ns.MainSpec()
    local chosen = Find(CharDB().mainSpec)
    if chosen then return chosen, "chosen" end
    return Detected()
end

-- The spec of the talents you don't have active; nil without dual spec, or with nothing in them.
function ns.SecondSpec()
    if (tonumber(Try(_G, "GetNumSpecGroups")) or 1) < 2 then return nil end
    local active = tonumber(Try(C_SpecializationInfo, "GetActiveSpecGroup")) or 1
    return Biggest(Points(Try(C_SpecializationInfo, "GetCombatConfigIDForSpecGroup", active == 1 and 2 or 1)))
end

-- Off spec ------------------------------------------------------------------------------------

function ns.OffSpec()
    local v = CharDB().offSpec
    return (v == "all" or v == "none" or Find(v)) and v or "auto"
end

-- What auto means now: your second talents when they're another spec, else nil (all of them).
local function AutoOff()
    local s = ns.SecondSpec()
    return s and s ~= ns.MainSpec() and s or nil
end

-- The specs that count as off spec (entries), and whether that's all of them.
function ns.OffSpecs()
    local v, main = ns.OffSpec(), ns.MainSpec()
    if v == "none" then return {}, false end
    local one = Find(v) or (v == "auto" and AutoOff()) or nil
    if one then return one ~= main and { one } or {}, false end
    local out = {}
    for _, s in ipairs((Mine())) do if s ~= main then out[#out + 1] = s end end
    return out, true
end

function ns.SetMainSpec(v) CharDB().mainSpec = Find(v) and v or nil; ns.WishStale() end
function ns.SetOffSpec(v) CharDB().offSpec = v ~= "auto" and v or nil; ns.WishStale() end
function ns.MainSpecChoice() return Find(CharDB().mainSpec) and CharDB().mainSpec or "auto" end

-- Dropdowns -----------------------------------------------------------------------------------

function ns.InlineIcon(tex) return tex and ("|T" .. tex .. ":16:16|t ") or "" end
local function Named(s) return s and (ns.InlineIcon(s.icon) .. s.label) or "?" end

-- The closed dropdowns' text.
function ns.MainSpecText()
    local s, how = ns.MainSpec()
    return (how == "chosen" and "" or "Auto: ") .. Named(s)
end
function ns.OffSpecText()
    local v = ns.OffSpec()
    if v == "all" then return "All other specs" elseif v == "none" then return "None" elseif v ~= "auto" then return Named(Find(v)) end
    local s = AutoOff()
    return "Auto: " .. (s and Named(s) or "All other specs")
end

function ns.MainSpecChoices()
    local s, how = Detected()
    local out = { { value = "auto", text = "Auto: " .. Named(s) .. " (" .. how .. ")", tip = "Follows the talents you have active: the tree with the most points." } }
    for _, o in ipairs((Mine())) do out[#out + 1] = { value = o.key, text = Named(o), tip = "Your wishlists' MS tiers are for this spec, whatever your talents." } end
    return out
end
function ns.OffSpecChoices()
    local s = AutoOff()
    local out = {
        { value = "auto", text = "Auto: " .. (s and (Named(s) .. " (second talents)") or "All other specs"),
          tip = "Once you have dual spec, the talents you don't have active. Until then, every other spec of your class." },
        { value = "all", text = "All other specs", tip = "Items for any other spec of your class count as off spec." },
        { value = "none", text = "None", tip = "No off spec: only main spec items are on your lists." } }
    local main = ns.MainSpec()
    for _, o in ipairs((Mine())) do
        if o ~= main then out[#out + 1] = { value = o.key, text = Named(o), tip = "Only this off spec." } end
    end
    return out
end
