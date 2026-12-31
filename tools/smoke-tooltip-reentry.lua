-- Instance goals' item tooltip line (GoalsFrame.lua's OnItem) must not re-enter itself. Draft Pick reads item
-- facts by filling its own hidden scan tooltip; the game runs every item post-call on that fill (and on Pawn's
-- hidden scans), so answering hidden tooltips looped OnItem -> WhoWantsWhat -> MyGoals -> ItemFacts -> TipLines
-- -> SetHyperlink -> OnItem until the C stack overflowed (on entering Wailing Caverns, 1.4.1).

ITEM_CLASSES_ALLOWED, ITEM_SET_NAME = "Classes: %s", "%s (%d/%d)"
ITEM_SPELL_TRIGGER_ONUSE, ITEM_BIND_ON_PICKUP, ITEM_SPELL_KNOWN = "Use:", "Binds when picked up", "Already known"
LOCALIZED_CLASS_NAMES_MALE = { DRUID = "Druid", WARRIOR = "Warrior" }
UnitClass = function() return "Druid", "DRUID" end
UnitLevel = function() return 20 end
IsInGroup = function() return false end
GetNumSkillLines = function() return 1 end
GetSkillLineInfo = function() return "Leatherworking", false, false, 100 end
GetInventoryItemID, GetInventoryItemLink = function() return nil end, function() return nil end
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemID = function() return nil end }
DraftPickDB, DraftPickCharDB = {}, {}

-- Wailing Caverns: two pieces of gear and a Leatherworking pattern, all loaded.
local ITEMS = {
  [6460] = { "Cobrahn's Grasp", 4, 4, 2 }, -- armor (leather)
  [6473] = { "Armor of the Fang", 4, 4, 2 },
  [6474] = { "Pattern: Deviate Scale Cloak", 9, 9, 1 }, -- a recipe
}
ITEM_LINES[6460] = { "Cobrahn's Grasp", ITEM_BIND_ON_PICKUP }
ITEM_LINES[6473] = { "Armor of the Fang", "Classes: |cffff7c0aDruid|r", ITEM_BIND_ON_PICKUP } -- colored, as the game may show it
ITEM_LINES[6474] = { "Pattern: Deviate Scale Cloak", ITEM_SPELL_KNOWN }
C_Item = {
  GetItemInfo = function(id)
    local i = ITEMS[id]; if not i then return nil end
    return i[1], "item:" .. id, 3, 25, 18, nil, nil, nil, i[2] == 4 and "INVTYPE_WAIST" or "", 1, nil, i[2], i[4]
  end,
  GetItemInfoInstant = function(id)
    local i = ITEMS[id]; if not i then return nil end
    return id, "x", i[2] == 9 and "Leatherworking" or "Armor", nil, nil, i[2]
  end,
  GetItemStats = function() return {} end,
}

local SECRET = {} -- stands for a secret value: ns.Readable says no
local function NewNS()
  local ns = setmetatable({}, { __index = function() return function() end end })
  ns.Feature, ns.NeedFeature = function() return true end, function() return true end
  ns.CurrentDungeonKey = function() return "WC" end
  ns.GoalKey = function() return "WC" end
  ns.GoalLoot = function() return { { id = 6460, boss = "Cobrahn" }, { id = 6473, boss = "Mutanus" }, { id = 6474, boss = "Trash" } } end
  ns.GoalQuests = function() return {} end
  ns.GroupNames = function() return {} end
  ns.Me = function() return { class = "DRUID", level = 20, kind = "melee", roles = {} } end
  ns.GoalDungeons = function() return {} end
  ns.GEAR = {} -- Data.lua's: no class fits gear, so only class items, recipes and Use: items are wanted
  ns.Readable = function(v) return v ~= SECRET end
  return LOAD_FILES({ "Items.lua", "Spec.lua", "Wishlist.lua", "Goals.lua", "GoalSources.lua", "GoalsFrame.lua" }, ns)
end
local ns = NewNS()

-- Count WhoWantsWhat calls and the deepest nesting.
local calls, depth, deepest = 0, 0, 0
local real = ns.WhoWantsWhat
ns.WhoWantsWhat = function(...)
  calls, depth = calls + 1, depth + 1
  deepest = math.max(deepest, depth)
  local r = { pcall(real, ...) }
  depth = depth - 1
  if not r[1] then error(r[2], 0) end
  return table.unpack(r, 2)
end
local function Reset() calls, deepest = 0, 0; for k in pairs(ERRORS) do ERRORS[k] = nil end end
local function Wanted(tip)
  local n = 0
  for _, l in ipairs(rawget(tip, "__lines")) do if l:find("^Draft Pick: wanted by") then n = n + 1 end end
  return n
end

-- 1 Entering the dungeon: the goals frame refreshes, reading every item's facts.
FIRE("PLAYER_ENTERING_WORLD"); RUN_TIMERS()
EXPECT("1.1 entering the dungeon raises no error", #ERRORS == 0, ERRORS[1])
EXPECT("1.2 goals ran on entering", ns.MyGoals("WC") ~= nil)
local g = ns.MyGoals("WC")
local why = {}
for _, it in ipairs(g and g.list or {}) do why[it.id] = it.why end
EXPECT("1.3 the class item is wanted", why[6473] == "a class item", why[6473])
EXPECT("1.4 the known recipe reads as known", why[6474] == "you know it", why[6474])

-- 2 Visible tooltips: one line each.
for _, name in ipairs({ "GameTooltip", "ItemRefTooltip" }) do
  Reset(); _G[name]:SetHyperlink("item:6473")
  EXPECT("2 " .. name .. ": one wanted-by line", Wanted(_G[name]) == 1, Wanted(_G[name]))
  EXPECT("2 " .. name .. ": goals asked once, not nested", calls == 1 and deepest == 1, calls .. " calls, depth " .. deepest)
  EXPECT("2 " .. name .. ": no error", #ERRORS == 0, ERRORS[1])
end

-- 3 Hidden scanners: not answered at all.
for _, name in ipairs({ "DraftPickScanTip", "PawnPrivateTooltip1" }) do
  local tip = _G[name] or CreateFrame("GameTooltip", name)
  Reset(); tip:SetHyperlink("item:6473")
  EXPECT("3 " .. name .. ": goals not asked", calls == 0, calls)
  EXPECT("3 " .. name .. ": no line added", Wanted(tip) == 0)
end

-- 4 Pawn installed: it scans items on its own hidden tooltip while Draft Pick judges upgrades.
PawnIsReady = function() return true end
PawnShouldItemLinkHaveUpgradeArrow = function(link) PawnPrivateTooltip1:SetHyperlink(link); return false end
FIRE("GROUP_ROSTER_UPDATE"); ns.GoalsChanged(true); RUN_TIMERS()
Reset(); GameTooltip:SetHyperlink("item:6460")
EXPECT("4 with Pawn: no error, not nested", #ERRORS == 0 and deepest <= 1, (ERRORS[1] or "") .. " depth " .. deepest)

-- 5 With the tooltip data API (C_TooltipInfo): facts are read without filling any tooltip, a secret line is
-- skipped, an API error is handled. A fresh load, so no item facts are cached yet.
local fills = 0
local scanFill = DraftPickScanTip.SetHyperlink
rawset(DraftPickScanTip, "SetHyperlink", function(...) fills = fills + 1; return scanFill(...) end)
C_TooltipInfo = { GetHyperlink = function(link)
  local id = tonumber(link:match("item:(%d+)"))
  if id == 6460 then error("no data") end
  local lines = {}
  for _, t in ipairs(ITEM_LINES[id] or {}) do lines[#lines + 1] = { leftText = t } end
  lines[#lines + 1] = SECRET
  lines[#lines + 1] = { leftText = SECRET }
  return { lines = lines }
end }
PawnIsReady, PawnShouldItemLinkHaveUpgradeArrow = nil, nil
local ns2 = NewNS()
Reset()
FIRE("PLAYER_ENTERING_WORLD"); RUN_TIMERS()
local g2, why2 = ns2.MyGoals("WC"), {}
for _, it in ipairs(g2 and g2.list or {}) do why2[it.id] = it.why end
EXPECT("5.1 no error with the data API", #ERRORS == 0, ERRORS[1])
EXPECT("5.2 class item read from data", why2[6473] == "a class item", why2[6473])
EXPECT("5.3 known recipe read from data", why2[6474] == "you know it", why2[6474])
EXPECT("5.4 an API error leaves the item judged", why2[6460] == "not an upgrade", why2[6460])
EXPECT("5.5 no hidden tooltip filled", fills == 0, fills)
