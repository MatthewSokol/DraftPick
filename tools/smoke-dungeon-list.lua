-- The Goals tab's Dungeon list: only dungeons and raids, each with a level range where one is known.
DraftPickDB, DraftPickCharDB = {}, {}
local ns = setmetatable({ Readable = function() return true end, Feature = function() return true end, IsRecipe = function() return false end },
  { __index = function() return function() end end })
LOAD_FILES({ "Data.lua", "Dungeons.lua", "GoalData.lua", "LootSources.lua" }, ns)
DraftPickDB.learned = { ["Scarlet Monastery"] = { [1] = true }, ["Somewhere New"] = { [2] = true } }
local boss = { { name = "Boss", loot = {} } }
ForeverDungeonJournal_NS = { DB = {
  ["Shadowfang Keep"] = { level = "20-30", bosses = boss },
  ["Scarlet Monastery: Graveyard"] = { level = "30-38", bosses = boss },
  ["Scarlet Monastery: Cathedral"] = { level = "38-46", bosses = boss },
  ["Excavation Site: Wetlands"] = { level = "26-33", bosses = boss },
  ["Onyxia's Lair"] = { level = "60", raidPage = true, bosses = boss },
  ["Cozy Sleeping Bag"] = { level = "14+", questChainPage = true, bosses = {} },
  ["Tier 0.5"] = { level = "58+", questChainPage = true, bosses = {} },
  ["__FDJ_RECIPE_SEARCH__"] = { recipeSearch = true, bosses = boss },
  ["__FILTER__"] = { level = "", lootFilterPage = true, bosses = boss },
}, BOSS_LEVELS = { ["Scarlet Monastery: Graveyard"] = { A = "34" }, ["Scarlet Monastery: Cathedral"] = { B = "42" } } }
local function List(level)
  UnitLevel = function() return level end
  local out = {}
  for _, d in ipairs(ns.GoalDungeons()) do if ns.LevelFits(d.min, d.max, ns.GoalTopBossLevel(d.key)) then out[#out + 1] = d.key end end
  return table.concat(out, ", ")
end
local by = {}
for _, d in ipairs(ns.GoalDungeons()) do by[d.key] = d end
EXPECT("1.1 quest chains aren't dungeons", not by["Cozy Sleeping Bag"] and not by["Tier 0.5"])
EXPECT("1.6 nor are the journal's search pages", not by["__FDJ_RECIPE_SEARCH__"] and not by["__FILTER__"])
EXPECT("1.2 Scarlet Monastery spans its wings", by["Scarlet Monastery"].min == 30 and by["Scarlet Monastery"].max == 46)
EXPECT("1.3 and its top boss is its wings'", ns.GoalTopBossLevel("Scarlet Monastery") == 42)
EXPECT("1.4 a raid's one level is its range", by["Onyxia's Lair"].min == 60 and by["Onyxia's Lair"].raid == true)
EXPECT("1.5 one entry with a colon has no wings", #ns.GoalWings("Excavation Site") == 0)
EXPECT("2.1 level 20", List(20) == "Shadowfang Keep, Somewhere New", List(20))
EXPECT("2.2 level 38 has Scarlet Monastery and its wings", List(38):find("Scarlet Monastery,", 1, true) and List(38):find("Cathedral", 1, true) and not List(38):find("Onyxia", 1, true), List(38))
EXPECT("2.3 level 60 has the raid", List(60):find("Onyxia's Lair", 1, true) ~= nil, List(60))
