-- The demo tour's made-up instance goals (Demo.lua): real Deadmines items with made-up ticks, whose
-- tooltips are written line by line (ns.GoalItemTooltip) and never go through the game's item tooltip,
-- where other addons add the player's own data. Also runs /draft test (Tests.lua) with the demo guard.

SlashCmdList = SlashCmdList or {}
C_AddOns = { GetAddOnMetadata = function(_, key) if key == "Version" then return "v1.4.2-3-gabc1234" end end }
UnitClass = function() return "Rogue", "ROGUE" end
UnitLevel = function() return 60 end
IsInGroup = function() return false end
C_Item = { GetItemInfoInstant = function(id) return id, "Weapon", "Sword", "INVTYPE_WEAPON", 135321 end }
DraftPickDB, DraftPickCharDB = { features = {} }, {}

local ns = setmetatable({}, { __index = function() return function() end end })
ns.OnItemsLoaded = function() end
LOAD_FILES({ "Core.lua", "Advanced.lua", "Wishlist.lua", "GoalsEditor.lua", "Demo.lua", "WhatsNew.lua", "Tests.lua" }, ns)

-- 1 Demo off: goals come from the real code (here a stub), not the made-up ones.
EXPECT("1 demo off: no made-up goals", ns.MyGoals("The Deadmines") == nil)

-- 2 Demo on: the made-up dungeon and its goals, whatever the character.
ns.DemoStart()
local key = ns.GoalDungeon()
local g = ns.MyGoals(key)
EXPECT("2.1 the goals dungeon is The Deadmines", key == "The Deadmines", key)
EXPECT("2.2 the Dungeon list holds it", ns.GoalDungeons()[1].key == key)
EXPECT("2.3 every made-up item is listed", g and #g.list == #ns.DEMO_GOAL_LOOT, g and #g.list)
local ticked, icons = 0, 0
for _, item in ipairs(g and g.list or {}) do
  if item.want then ticked = ticked + 1 end
  if item.icon == 135321 then icons = icons + 1 end
end
EXPECT("2.4 some items ticked, some not", ticked > 0 and ticked < #g.list, ticked)
EXPECT("2.5 icons from the game's item database", icons == #g.list, icons)

-- 3 Each tooltip: text lines only, the item's name in its quality colour first.
for _, item in ipairs(g.list) do
  local calls, first = {}, nil
  local tip = setmetatable({}, { __index = function(_, method)
    return function(_, text) calls[#calls + 1] = method; if method == "SetText" then first = text end end
  end })
  ns.GoalItemTooltip(tip, item)
  local bad = nil
  for _, m in ipairs(calls) do if m ~= "SetText" and m ~= "AddLine" then bad = m end end
  EXPECT("3 " .. item.name .. ": text only", bad == nil and first == item.name, bad or first)
end

-- 4 Ticks changed in the tour stay in the tour.
ns.SaveGoals(key, { items = { [g.list[1].id] = 1 } }, "saved")
EXPECT("4.1 a saved tick shows in the tour", ns.MyGoals(key).list[1].want == true)
EXPECT("4.2 a pick makes the tour's list manual", ns.MyGoals(key).mode == "manual")
ns.DemoStop()
EXPECT("4.2 nothing written to the saved goals", next(DraftPickCharDB) == nil)
ns.DemoStart()
EXPECT("4.3 a new tour starts on the made-up ticks", ns.MyGoals(key).list[1].want == false)
ns.DemoStop()

-- 5 /draft test passes, including the demo tooltip checks.
EXPECT("5 /draft test passes", ns.RunTests() == true)
