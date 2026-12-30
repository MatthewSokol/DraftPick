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
LOAD_FILES({ "Core.lua", "Advanced.lua", "Dungeons.lua", "Wishlist.lua", "GoalsEditor.lua", "Demo.lua", "WhatsNew.lua", "Tests.lua" }, ns)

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

-- 6 Ranking asks for the made-up list and dungeon thousands of times: both are kept, but never past a change.
local now, level, looked = 1, 20, 0
GetTime, UnitLevel = function() return now end, function() return level end
ns.Readable, ns.LevelFits = function() return true end, function(min, max) return level >= min and level <= max end
C_LFGList = { GetAvailableActivities = function() looked = looked + 1; return { 1, 2, 3 } end,
  GetActivityInfoTable = function(id) return { minLevelSuggestion = id == 3 and 40 or 17, maxLevelSuggestion = id == 3 and 50 or 26 } end }
ns.DemoStart()
g = ns.MyGoals(key)
local id = g.list[1].id
EXPECT("6.1 the list is made once", ns.MyGoals(key) == g)
ns.SaveGoals(key, { items = { [id] = 1 } }, "saved")
EXPECT("6.2 a pick shows", ns.MyGoals(key).list[1].tier == 1)
ns.SaveGoals(key, { items = { [id] = 4 } }, "saved")
EXPECT("6.3 the next pick shows too", ns.MyGoals(key).list[1].tier == 4, ns.MyGoals(key).list[1].tier)
ns.SetWishMode(key, "bis")
EXPECT("6.4 so does another mode", ns.MyGoals(key).mode == "bis" and ns.MyGoals(key).list[1].tier ~= 4)
ns.ResetGoals(key)
EXPECT("6.5 and going back to the defaults", ns.MyGoals(key).mode == "all" and ns.MyGoals(key).list[1].want == false)
looked = 0
EXPECT("6.6 the dungeon is looked up once a frame", ns.DemoDungeon() == 1 and ns.DemoDungeon() == 1 and looked == 1, looked)
ns.TogglePickedDungeon(2)
EXPECT("6.7 your pick counts at once", ns.DemoDungeon() == 2)
level = 45
EXPECT("6.8 and so does a new level", ns.DemoDungeon() == 3)
now, looked = 2, 0
EXPECT("6.9 looked up again in the next frame", ns.DemoDungeon() == 3 and looked == 1, looked)
ns.DemoStop()
EXPECT("6.10 no dungeon once the tour is over", ns.DemoDungeon() == nil)

-- 7 Starting and ending the tour rank the board once each: the goals hook does it, after everything else is swapped.
LOAD_FILES({ "DemoTour.lua" }, ns)
local ran = {}
ns.RunFeatureHooks = function(feature) ran[#ran + 1] = feature end
ns.RefreshBoard = function() ran[#ran + 1] = "ranked again" end
ns.GoalsChanged, ns.DemoMark = ns.RefreshBoard, function() end
ns.DemoGo(1)
EXPECT("7.1 the start ranks once, last", ns.IsDemo() and table.concat(ran, ", ") == "blocks, musthaves, goals", table.concat(ran, ", "))
ran = {}
ns.DemoEnd()
EXPECT("7.2 the end too", not ns.IsDemo() and table.concat(ran, ", ") == "blocks, musthaves, goals", table.concat(ran, ", "))

-- 8 What the tour leaves behind, put right as it ends.
ns.DemoStart(); DraftPickCharDB.goalPassed = { [77] = true }; ns.DemoStop()
EXPECT("8.1 an item passed on in a real roll during the tour stays passed", DraftPickCharDB.goalPassed ~= nil and DraftPickCharDB.goalPassed[77] == true)
local applied, listing, closed, dp, boardOn = 0, 0, 0, true, true
ns.ShortcutOn = function() return dp end
ns.ApplyShortcut = function() applied = applied + 1 end
ns.StartListing = function() listing = listing + 1 end
ns.BoardEnabled = function() return boardOn end
ns.UpdateBoardShown = function() closed = closed + 1; DraftPickBoard:Hide() end
DraftPickBoard = CreateFrame("Frame"); DraftPickBoard:Show()
local stop = ns.DemoStop
ns.DemoGo(1); listing = 0; ns.DemoEnd()
EXPECT("8.2 the board still open: you're listed again; /dp untouched", listing == 1 and applied == 0 and closed == 0, listing .. " " .. applied)
ns.DemoGo(1); dp = false; ns.DemoStop = function() dp = true; stop() end; ns.DemoEnd()
EXPECT("8.3 /dp unticked in the tour works again", applied == 1, applied)
ns.DemoStop = stop; ns.DemoGo(1); boardOn, listing = false, 0; ns.DemoEnd()
EXPECT("8.4 a board you keep turned off closes, and you aren't listed", closed == 1 and listing == 0, closed .. " " .. listing)
