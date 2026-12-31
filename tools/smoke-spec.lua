-- Main and off spec (Spec.lua): from your talents, from your second talents with dual spec, or picked;
-- and what each source makes of them (Wishlist.lua).

local CLASS, POINTS, GROUPS, ACTIVE = "DRUID", { [11] = { 0, 0, 0 }, [22] = { 0, 0, 0 } }, 1, 1
UnitClass = function() return CLASS, CLASS, 11 end
UnitLevel = function() return 20 end
DraftPickDB, DraftPickCharDB = {}, {}
C_ClassTalents = { GetActiveConfigID = function() return ACTIVE == 1 and 11 or 22 end }
C_Traits = { GetConfigInfo = function() return { treeIDs = { 7 } } end,
  GetGroupDisplayInfoByTreeID = function() return { { groupID = 103, orderIndex = 3 }, { groupID = 101, orderIndex = 1 }, { groupID = 102, orderIndex = 2 } } end,
  GetGroupCurrencyInfo = function(config, ids)
    local out = {}
    for _, id in ipairs(ids) do out[#out + 1] = { traitNodeGroupID = id, currencyInfos = { { spent = POINTS[config][id - 100] } } } end
    return out
  end }
C_SpecializationInfo = { GetActiveSpecGroup = function() return ACTIVE end, GetCombatConfigIDForSpecGroup = function(g) return g == 1 and 11 or 22 end }
GetNumSpecGroups = function() return GROUPS end
local ns = setmetatable({ Me = function() return { class = CLASS, level = 20, kind = "caster", roles = { "HEALER" } } end,
  Readable = function() return true end, WornLevel = function() return 10 end }, { __index = function(_, k) if not k:match("^Wish") then return function() end end end })
LOAD_FILES({ "Data.lua", "Spec.lua", "Wishlist.lua" }, ns)
-- What an older Draft Pick's dropdowns saved.
function ns.SetMainSpec(v) DraftPickCharDB.mainSpec = v ~= "auto" and v or nil; ns.WishStale() end
function ns.SetOffSpec(v) DraftPickCharDB.offSpec = v ~= "auto" and v or nil; ns.WishStale() end
local function Main() local s, how = ns.MainSpec(); return s.key .. " " .. how end
local function Offs() local t = {}; for _, s in ipairs((ns.OffSpecs())) do t[#t + 1] = s.key end return table.concat(t, " ") end

EXPECT("1.1 no talents: the class default", Main() == "feral class default", Main())
POINTS[11] = { 0, 2, 9 }
EXPECT("1.2 the tree with the most points, in tree order", Main() == "restoration talents", Main())
EXPECT("1.3 one spec: off spec is all the others", ns.OffSpec() == "auto" and Offs() == "balance feral bear", Offs())
GROUPS = 2
EXPECT("1.4 dual spec with nothing in the second: still all", Offs() == "balance feral bear", Offs())
POINTS[22] = { 0, 11, 0 }
EXPECT("1.5 dual spec: the second talents", Offs() == "feral", Offs())
ACTIVE = 2
EXPECT("1.6 swapping talents swaps them", Main() == "feral talents" and Offs() == "restoration", Main() .. " / " .. Offs())
ACTIVE = 1; POINTS[22] = { 0, 0, 11 }
EXPECT("1.7 the same spec twice: all the others", Offs() == "balance feral bear", Offs())
ns.SetOffSpec("all"); POINTS[22] = { 0, 11, 0 }
EXPECT("1.8 all, picked, stays all with dual spec", Offs() == "balance feral bear", Offs())
ns.SetOffSpec("none"); EXPECT("1.9 none", Offs() == "")
ns.SetMainSpec("balance"); ns.SetOffSpec("bear")
EXPECT("1.10 picked ones win over talents", Main() == "balance chosen" and Offs() == "bear", Main() .. " / " .. Offs())
ns.SetOffSpec("Feral"); EXPECT("1.11 a saved name that isn't a spec: auto", ns.OffSpec() == "auto")
ns.SetMainSpec("auto"); ns.SetOffSpec("auto")
for _, class in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
  CLASS = class
  ns.SetOffSpec("all")
  local specs, bad = ns.OffSpecs(), nil
  specs[#specs + 1] = ns.MainSpec()
  for _, s in ipairs(specs) do if not ns.GEAR[class][s.kind] then bad = s.key end end
  EXPECT("1.12 " .. class .. ": every spec has a way to play", bad == nil and #specs >= 3, bad)
end
CLASS = "DRUID"; ns.SetOffSpec("auto")

-- 2 What the sources say: through the automatic tier of a leather item (belt 1)
local ITEM = { id = 1, link = "item:1", slot = "INVTYPE_WAIST", ilvl = 20, minLevel = 1 }
ns.WearableSlot, ns.CanEquip, ns.Owned, ns.OnItemsLoaded = function() return true end, function() return true end, function() return false end, function() end
ns.GoalDungeons = function() return {} end
local function Tier() ns.WishStale(); return (ns.AutoTier(1, ITEM, {})) end
local GAIN, LINES = {}, {}
ForeverLevelingBiS_API = { version = 5, GetSpecLines = function() return LINES end, GetGain = function(_, line) return GAIN[line] end }
LINES, GAIN = { { spec = "balance" }, { spec = "restoration" }, { spec = "feral" } }, { 0, 5, 0 }
EXPECT("2.1 Forever Leveling BiS: your talents' line is main spec", Tier() == 2, Tier())
GAIN = { 0, 0, 5 }
EXPECT("2.2 its line for the off spec", Tier() == 4, Tier())
GAIN = { 5, 0, 0 }
EXPECT("2.3 a line for neither: don't care", Tier() == 5, Tier())
LINES = { { spec = "balance" } }
EXPECT("2.4 no line for your spec: its own main spec stands in, and says so", Tier() == 2 and ns.WishSpecWarning():find("Restoration") ~= nil)
ForeverLevelingBiS_API = nil
local PAWN_READY = false -- Pawn's own flag is a local of its file: other addons only have PawnIsReady
PawnIsReady, PawnCommon = function() return PAWN_READY end, { Scales = { R = { ClassID = 11, SpecID = 4 }, F = { ClassID = 11, SpecID = 2 }, B = { ClassID = 11, SpecID = 1 } } }
local UP = {}
PawnGetItemData, PawnIsItemAnUpgrade = function() return { Link = "x" } end, function() return UP end
UP = { { ScaleName = "R", PercentUpgrade = 0.1 } }
local early = Tier()
EXPECT("2.4b Pawn still loading: no verdict yet", early ~= 2, early)
PAWN_READY = true
EXPECT("2.5 Pawn: your spec's scale is main spec", Tier() == 2 and ns.WishSpecWarning() == nil, Tier())
UP = { { ScaleName = "F", PercentUpgrade = 0.1 } }
EXPECT("2.6 the off spec's scale is off spec", Tier() == 4, Tier())
UP = { { ScaleName = "Mine", PercentUpgrade = 0.1 } }
EXPECT("2.7 a scale of your own counts as main spec", Tier() == 2, Tier())
PawnCommon.Scales.R = nil; UP = { { ScaleName = "B", PercentUpgrade = 0.1 } }
EXPECT("2.8 no scale for your spec: the ones it shows count, and it says so", Tier() == 2 and ns.WishSpecWarning() ~= nil, Tier())
PawnGetItemData = nil
local SPECS = {}
ItemTreeAPI = { IsReady = function() return true end, GetItemFacts = function() return { keep = { gear = { upgrade = true, specs = SPECS } } } end }
SPECS = { "restoration" }; EXPECT("2.9 ItemTree: your spec", Tier() == 2, Tier())
SPECS = { "feral_dps" }; EXPECT("2.10 the off spec", Tier() == 4, Tier())
SPECS = { "balance" }; EXPECT("2.11 neither", Tier() == 5, Tier())
ItemTreeAPI = nil

-- 3 Changes in the source
local hear, stale, weights = nil, 0, { AGI = 1 }
LINES = { { spec = "restoration" } }
ForeverLevelingBiS_API = { version = 5, GetSpecLines = function() return LINES end, GetGain = function() return 0 end,
  GetWeights = function() return weights end, OnChanged = function(fn) hear = fn end }
ns.WatchSource()
EXPECT("3.1 signs up for Forever Leveling BiS's changes", hear ~= nil)
local was = ns.WishStale
ns.WishStale = function() stale = stale + 1; was() end
hear(); hear(); hear()
EXPECT("3.2 many signals with nothing changed: judged again once", stale == 1, stale)
LINES = { { spec = "feral" } }; hear()
EXPECT("3.3 another spec there: judged again", stale == 2, stale)
weights = { AGI = 2 }; hear()
EXPECT("3.4 other stat weights: judged again", stale == 3, stale)
ns.WishStale, ForeverLevelingBiS_API = was, nil
local ON = false
LOF = { Resolver = { Upgrade = { IsEnabled = function() return ON end, GetTooltipInfo = function() if ON then return {} end end } } }
EXPECT("3.5 LootOptimizer with its advisor off isn't used", (ns.WishSource()) == "ilvl", (ns.WishSource()))
ON = true
EXPECT("3.6 and is with it on", (ns.WishSource()) == "lof", (ns.WishSource()))

-- 4 A spec Forever Leveling BiS has no line for: judged with its weights for that spec
LOF, CLASS = nil, "PRIEST"
local STATS = { ["item:1"] = { ITEM_MOD_SPELL_HEALING_DONE_SHORT = 45 }, ["item:2"] = { ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = 20 }, worn = { ITEM_MOD_SPIRIT_SHORT = 4 } }
C_Item = { GetItemStats = function(l) return STATS[l] end }
ns.WornChoices = function() return { { "worn" } } end
local W = { holy = { splheal = 1, spi = 0.25 }, discipline = { splheal = 1, spi = 0.25 }, shadow = { shasplpwr = 1, spi = 0.5 } }
ForeverLevelingBiS_API = { version = 9, GetSpecLines = function() return { { spec = "shadow" } } end, GetWeights = function(_, spec) return W[spec] end,
  GetGain = function(link) return link == "item:2" and 18 or 0 end }
local function Both(spec)
  ns.SetMainSpec(spec); ns.WishStale()
  local two = {}; for k, v in pairs(ITEM) do two[k] = v end
  two.id, two.link = 2, "item:2"
  return (ns.AutoTier(1, ITEM, {})) .. " " .. (ns.AutoTier(2, two, {}))
end
local holy = Both("holy")
EXPECT("4.1 Holy: the healing item main spec, the shadow one off spec", holy == "2 4", holy)
EXPECT("4.2 with nothing to warn about", ns.WishSpecWarning() == nil, ns.WishSpecWarning())
local shadow = Both("shadow")
EXPECT("4.3 Shadow: the other way round", shadow == "4 2", shadow)
ns.WantAgain, ns.IsWorn = function() return true end, function() return true end
ns.WornChoices = function() return { { "item:1" } } end; ns.SetMainSpec("holy"); ns.WishStale()
local t, why = ns.AutoTier(1, ITEM, {})
EXPECT("4.4 wanted again while you wear it: not Don't care", t == 2 and why == "you want another one", t .. " " .. why)
RUN_TIMERS()
t, why = ns.AutoTier(1, ITEM, {})
EXPECT("4.5 and best in slot when no drop beats it", t == 1 and why:find("you wear it") ~= nil, t .. " " .. why)
