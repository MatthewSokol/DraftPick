-- Recipes on a wishlist (Items.lua, Wishlist.lua): your professions as Forever gives them, recipes you know or
-- can't learn yet, ones that make a bind-on-pickup item; Have/had it with its reset (Goals.lua); and items this game doesn't have.

KNOWN_EVENTS.NEW_RECIPE_LEARNED, KNOWN_EVENTS.SKILL_LINES_CHANGED = true, true
ITEM_MIN_SKILL, ITEM_SPELL_KNOWN, ITEM_BIND_ON_PICKUP = "Requires %s (%d)", "Already known", "Binds when picked up"
UnitClass = function() return "Priest", "PRIEST" end
UnitLevel = function() return 20 end
GetInventoryItemLink, GetInventoryItemID = function() end, function() end
local ITEMS = { -- name, class id, subtype, slot, tooltip lines
  [1] = { "Recipe: Elixir", 9, "Alchemy", "", { "Requires Alchemy (90)" } },
  [2] = { "Recipe: Known", 9, "Alchemy", "", { "Requires Alchemy (50)", "Already known" } },
  [3] = { "Plans: Axe", 9, "Blacksmithing", "", { "Requires Blacksmithing (50)" } },
  [4] = { "Pattern: Robe", 9, "Tailoring", "", { "Requires Tailoring (120)" } },
  [5] = { "Pattern: Bag", 9, "Tailoring", "", {} },
  [7] = { "Pattern: Ghost", 9, "Tailoring", "", {} }, -- makes 70, which this game doesn't have
  [40] = { "Robe of Tests", 4, "Cloth", "INVTYPE_ROBE", { "Binds when picked up" } },
  [50] = { "Test Bag", 1, "Bag", "INVTYPE_BAG", {} },
}
local COUNT, asked = {}, 0 -- asked: questions to the server; a look at an item that isn't there is one too
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemID = function() end }
C_Item = { GetItemInfo = function(id) local i = ITEMS[id]; if i then return i[1], "|Hitem:" .. id .. "|h", 3, 20, 10, "", "", 1, i[4], 1, 1, i[2], 1 end asked = asked + 1 end,
  GetItemInfoInstant = function(id) local i = ITEMS[id]; if i then return id, "T", i[3], i[4], 1, i[2], 1 end end,
  GetItemStats = function() return {} end, GetItemCount = function(id) return COUNT[id] or 0 end, RequestLoadItemDataByID = function() asked = asked + 1 end,
  IsItemDataCachedByID = function(id) return id == 83 or ITEMS[id] ~= nil end, -- 83: said to be here, but it has no name
  GetItemSpell = function(id) if id == 4 or id == 5 or id == 7 then return "Learn", id * 100 end end }
C_TooltipInfo = { GetHyperlink = function(l) local out = {}; for _, t in ipairs(ITEMS[tonumber(l:match("%d+"))][5]) do out[#out + 1] = { leftText = t } end return { lines = out } end }
C_TradeSkillUI = { GetRecipeSchematic = function(spell) return { outputItemID = ({ [400] = 40, [500] = 50, [700] = 70 })[spell] } end }
GetProfessions = function() return 11, 12, nil, nil, 13 end
GetProfessionInfo = function(i) if i == 11 then return "Alchemy", 1, 60 elseif i == 12 then return "Tailoring", 1, 150 else return "Cooking", 1, 1 end end
GetNumSkillLines, GetSkillLineInfo = nil, nil
DraftPickDB, DraftPickCharDB = {}, {}
local ns = setmetatable({ Me = function() return { class = "PRIEST", level = 20, kind = "caster", roles = { "HEALER" } } end,
  Readable = function() return true end, Feature = function() return true end }, { __index = function(_, k) return function() end end })
LOAD_FILES({ "Data.lua", "Items.lua", "GoalData.lua", "Spec.lua", "Wishlist.lua", "Goals.lua" }, ns)
ns.GoalLoot = function() local t = {}; for _, id in ipairs({ 1, 2, 3, 4, 5, 7, 40 }) do t[#t + 1] = { id = id, boss = "Trash" } end return t end
ns.GoalQuests, ns.GoalTopBossLevel, ns.GoalDungeons = function() return {} end, function() return 20 end, function() return {} end
ns.CanEquip = function() return true end
local function Item(id) ns.GoalsChanged(true); local g = ns.MyGoals("Keep"); for _, i in ipairs(g.list) do if i.id == id then return i, g end end end
local function Is(n, id, tier, why)
  local i = Item(id)
  EXPECT(n, i.tier == tier and i.why:find(why, 1, true) ~= nil, i.tier .. " " .. i.why)
end
EXPECT("1.1 professions with their ranks, no old skill list needed", ns.MyProfessions().Alchemy == 60 and ns.MyProfessions().Cooking == 1)
Is("1.2 your profession, skill too low: wanted, and says when", 1, 2, "for your Alchemy (at skill 90)")
Is("1.3 one you know", 2, 7, "you know it")
Is("1.4 another profession's", 3, 6, "not your profession")
local robe = Item(40)
Is("1.5 it makes a bind-on-pickup robe: the robe's tier", 4, robe.tier, "makes Robe of Tests: " .. robe.why)
Is("1.6 it makes something you don't wear: for your profession", 5, 2, "for your Tailoring")
local function Had(id, had) -- the choices older versions saved
  local db = DraftPickCharDB
  db.goalSeen, db.goalAgain = db.goalSeen or {}, db.goalAgain or {}
  if had then db.goalSeen[id] = true else db.goalAgain[id] = ns.ItemCount(id) end
  ns.GoalsChanged(true)
end
Had(40, true)
Is("1.7 you have the robe: the recipe too", 4, 7, "makes Robe of Tests: you have or had it")
Is("1.8 and the robe itself", 40, 7, "you have or had it")
ns.ItemFacts(70); FIRE("GET_ITEM_INFO_RECEIVED", 70, false)
Is("1.9 it makes something this game doesn't have: for your profession", 7, 2, "for your Tailoring")
COUNT[40] = 1; Had(40, false)
local again, g = Item(40)
EXPECT("2.1 want it again: its own tier, still automatic", again.tier == robe.tier and g.mode == "all" and DraftPickCharDB.wishModes == nil, again.tier)
FIRE("BAG_UPDATE_DELAYED"); RUN_TIMERS()
EXPECT("2.2 the one you still have doesn't undo it", Item(40).tier <= 4, Item(40).tier)
COUNT[40] = 0; FIRE("BAG_UPDATE_DELAYED"); COUNT[40] = 1; FIRE("BAG_UPDATE_DELAYED")
EXPECT("2.3 another one does", Item(40).tier == 7, Item(40).tier)
Had(2, false)
Is("2.4 a recipe you know, wanted again", 2, 2, "for your Alchemy")
DraftPickCharDB.wishModes = { Keep = "manual" }; ns.GoalsChanged(true)
EXPECT("2.5 a manual list shows it too", Item(40).tier == 7 and ns.MyGoals("Keep").mode == "manual", Item(40).tier)
EXPECT("2.6 sorted between Don't care and Can't equip", ns.TierOrder(5) < ns.TierOrder(7) and ns.TierOrder(7) < ns.TierOrder(6))

-- 3 Items this game doesn't have (Items.lua). Every refresh asks for the item again, as the loot lists do.
local want, loads = nil, 0
ns.OnItemsLoaded(function() loads = loads + 1; if want then ns.ItemFacts(want) end end)
local function Came(id, success) FIRE("GET_ITEM_INFO_RECEIVED", id, success); RUN_TIMERS() end
local function Answered(id, success)
  want, asked, loads = id, 0, 0
  ns.ItemFacts(id)
  for _ = 1, 20 do Came(id, success) end
  want = nil
  return ("asked %d, refreshed %d"):format(asked, loads)
end
local function Same(name, got, right) EXPECT(name, got == right, got) end
Same("3.1 the server doesn't have it: not asked for again, one refresh", Answered(80, false), "asked 2, refreshed 1")
Same("3.2 nor one that two answers didn't bring", Answered(81, true), "asked 5, refreshed 3")
EXPECT("3.3 both are known to be missing", ns.ItemMissing(80) and ns.ItemMissing(81) and not ns.ItemMissing(40))
ITEMS[80], ITEMS[81], loads = ITEMS[50], ITEMS[50], 0
for _ = 1, 3 do Came(80, true) end
EXPECT("3.4 one that comes after all counts again, with one refresh", ns.ItemFacts(80) and not ns.ItemMissing(80) and loads == 1, loads)
loads = 0; local here = ns.ItemFacts(81); RUN_TIMERS()
EXPECT("3.5 so does one that's here with nothing said", here and not ns.ItemMissing(81) and loads == 1, loads)
Answered(82, false)
EXPECT("3.6 one that drops is in this game", ns.ItemMissing(82) and ns.ItemDropped(82) and not ns.ItemMissing(82) and not ns.ItemDropped(82))
Same("3.7 it's asked for again, a little, whatever the server says", Answered(82, false), "asked 5, refreshed 2")
ITEMS[82], loads = ITEMS[50], 0; Came(82, true)
EXPECT("3.8 it never counts as missing again, and the lists hear when it comes", loads == 1 and not ns.ItemMissing(82), loads)
Answered(83, true); Same("3.9 one the game says is here, without a name, isn't asked for without end", Answered(83, true), "asked 1, refreshed 0")
for id = 84, 87 do ns.ItemFacts(id) end
loads = 0; for id = 84, 87 do FIRE("GET_ITEM_INFO_RECEIVED", id, true) end RUN_TIMERS()
Same("3.10 a burst of answers refreshes once", loads, 1)

-- 4 Whether you know a recipe, and that it makes nothing, is kept (Items.lua): the game makes its whole tooltip to tell.
local reads, Tip, spell = 0, C_TooltipInfo.GetHyperlink, nil
C_TooltipInfo.GetHyperlink = function(l) reads = reads + 1; return Tip(l) end
C_Item.GetItemSpell = function() reads = reads + 1; return "Learn", spell end
local function Five(fn, id) reads = 0; for _ = 1, 4 do fn(id) end return tostring((fn(id))) .. " " .. reads end
ITEMS[6] = { "Retrieving item information", 9, "Tailoring", "", { "Retrieving item information" } } -- the game doesn't have it yet
for i, e in ipairs({ "NEW_RECIPE_LEARNED", "SKILL_LINES_CHANGED" }) do
  ITEMS[4][5] = { "Pattern: Robe", "Requires Tailoring (120)" }; FIRE(e)
  local got = Five(ns.RecipeKnown, 4)
  ITEMS[4][5][3] = "Already known"; FIRE(e)
  got = table.concat({ got, Five(ns.RecipeKnown, 4), Five(ns.RecipeKnown, 6) }, ", ")
  EXPECT("4." .. i .. " whether you know it is read once, and again after " .. e .. "; not kept before the game has the recipe", got == "false 1, true 1, false 5", got)
end
local got = Five(ns.RecipeProduct, 6); spell = 600
got = got .. ", " .. Five(ns.RecipeProduct, 6)
EXPECT("4.3 one that makes no item is asked for once, but not kept before its spell is known", got == "nil 5, nil 1", got)
