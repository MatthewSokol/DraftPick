-- Recipes on a wishlist (Items.lua, Wishlist.lua): your professions as Forever gives them, recipes you know or
-- can't learn yet, ones that make a bind-on-pickup item; and Have/had it with its reset (Goals.lua).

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
  [40] = { "Robe of Tests", 4, "Cloth", "INVTYPE_ROBE", { "Binds when picked up" } },
  [50] = { "Test Bag", 1, "Bag", "INVTYPE_BAG", {} },
}
local COUNT = {}
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemID = function() end }
C_Item = { GetItemInfo = function(id) local i = ITEMS[id]; if i then return i[1], "|Hitem:" .. id .. "|h", 3, 20, 10, "", "", 1, i[4], 1, 1, i[2], 1 end end,
  GetItemInfoInstant = function(id) local i = ITEMS[id]; if i then return id, "T", i[3], i[4], 1, i[2], 1 end end,
  GetItemStats = function() return {} end, GetItemCount = function(id) return COUNT[id] or 0 end, RequestLoadItemDataByID = function() end,
  GetItemSpell = function(id) if id == 4 or id == 5 then return "Learn", id * 100 end end }
C_TooltipInfo = { GetHyperlink = function(l) local out = {}; for _, t in ipairs(ITEMS[tonumber(l:match("%d+"))][5]) do out[#out + 1] = { leftText = t } end return { lines = out } end }
C_TradeSkillUI = { GetRecipeSchematic = function(spell) return { outputItemID = ({ [400] = 40, [500] = 50 })[spell] } end }
GetProfessions = function() return 11, 12, nil, nil, 13 end
GetProfessionInfo = function(i) if i == 11 then return "Alchemy", 1, 60 elseif i == 12 then return "Tailoring", 1, 150 else return "Cooking", 1, 1 end end
GetNumSkillLines, GetSkillLineInfo = nil, nil
DraftPickDB, DraftPickCharDB = {}, {}
local ns = setmetatable({ Me = function() return { class = "PRIEST", level = 20, kind = "caster", roles = { "HEALER" } } end,
  Readable = function() return true end, Feature = function() return true end }, { __index = function(_, k) return function() end end })
LOAD_FILES({ "Data.lua", "Items.lua", "GoalData.lua", "Spec.lua", "Wishlist.lua", "Goals.lua" }, ns)
ns.GoalLoot = function() local t = {}; for _, id in ipairs({ 1, 2, 3, 4, 5, 40 }) do t[#t + 1] = { id = id, boss = "Trash" } end return t end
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
