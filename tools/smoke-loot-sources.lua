-- Loot from DungeonMaster beside Dungeon Journal, alone, and neither (GoalData.lua).
DraftPickDB, DraftPickCharDB = {}, {}
local ns = setmetatable({ Readable = function() return true end, Feature = function() return true end,
  IsRecipe = function(id) return id == 90 end }, { __index = function() return function() end end })
LOAD_FILES({ "GoalData.lua", "LootSources.lua" }, ns)
C_Item = { GetItemQualityByID = function(id) if id == 14 then return 1 end end,
  GetItemInfoInstant = function(id) return id, "", "", "", 1, id == 16 and 12 or 4 end } -- 16: a quest item
local function B(name, ...) return { name = name, loot = { ... } } end
local function J(...) local t = {}; for i, id in ipairs({ ... }) do t[i] = { id, "Item " .. id, "", 3 } end return t end
local journal = { DUNGEON_SEARCH_ALIASES = { ["The Deadmines"] = { "dm" } }, DB = {
  ["The Deadmines"] = { level = "17-26", bosses = { { name = "Rhahk'Zor", loot = J(1, 2) } } },
  ["The Stockade"] = { level = "24-32", bosses = { { name = "Hamhock", loot = J(5) }, { name = "Bazil Thredd", loot = {} } } },
  ["Scarlet Monastery: Graveyard"] = { level = "30-38", bosses = { { name = "Vishas", loot = J(20) } } },
  ["Scarlet Monastery: Library"] = { level = "33-40", bosses = { { name = "Loksey", loot = J(21) } } },
} }
local master = {
  classicItems = { [1] = { "Item 1", 3 }, [11] = { "Buckler", 2 }, [12] = { "White Shirt", 1 }, [90] = { "Recipe", 1 } },
  dungeons = { [36] = { name = "Deadmines" }, [34] = { name = "Stormwind Stockades" }, [189] = { name = "Scarlet Monastery" }, [999] = { name = "Hall X" } },
  dungeonInfo = {
    ["Todesminen"] = { instanceID = 36, min = 17, max = 26, bosses = { B("Rhahk'Zor", 1, 11, 12), B("Rare One", 13, 14, 16) }, trash = { 2, 90 } },
    ["Stormwind Stockades"] = { instanceID = 34, min = 24, max = 32, bosses = { B("Hamhock", 5), B("Bazil Thredd", 15) } },
    ["Scarlet Monastery: Graveyard"] = { instanceID = 189, wing = 1, min = 30, max = 36, bosses = { B("Vishas", 20) }, trash = { 21, 22 } },
    ["Scarlet Monastery: Library"] = { instanceID = 189, wing = 2, min = 33, max = 41, bosses = { B("Loksey", 21) }, trash = { 21, 22 } },
    ["Hall X"] = { instanceID = 999, min = 13, max = 20, bosses = { B("X", 30) } },
    ["The Lair"] = { instanceID = 249, min = 60, max = 60, raid = true, bosses = { B("Y", 31) } },
  } }
local function List(key)
  local out = {}
  for _, e in ipairs(ns.GoalLoot(key)) do out[#out + 1] = e.id .. "=" .. e.boss .. (e.source and "*" or "") end
  return table.concat(out, ", ")
end
local function Keys() local t = {}; for _, d in ipairs(ns.GoalDungeons()) do t[#t + 1] = d.key .. ":" .. tostring(d.min) .. (d.raid and "r" or "") end return table.concat(t, ", ") end
local function Is(name, got, want) EXPECT(name, got == want, got) end

ForeverDungeonJournal_NS, DungeonMasterFrame = journal, { ns = master }
Is("1.1 both: its dungeons once, plus the ones only DungeonMaster has", Keys(), "Hall X:13, The Deadmines:17, The Stockade:24, Scarlet Monastery: Graveyard:30, Scarlet Monastery: Library:33, The Lair:60r")
Is("1.2 only what the journal lacks is added, whites and quest items left out, recipes kept", List("The Deadmines"), "1=Rhahk'Zor, 2=Rhahk'Zor, 11=Rhahk'Zor*, 13=Rare One*, 90=Trash*")
Is("1.3 names that differ are matched by bosses", List("The Stockade"), "5=Hamhock, 15=Bazil Thredd*")
Is("1.4 a wing's trash says any wing, without what another wing lists", List("Scarlet Monastery: Graveyard"), "20=Vishas, 22=Trash (any wing)*")
Is("1.5 the client's name leads to the journal's", ns.GoalKey("Todesminen"), "The Deadmines")
journal.DB["Strath: Living"] = { level = "58-60", bosses = { { name = "A", loot = J(50) }, { name = "B", loot = J(51) } } }
journal.DB["Strath: Undead"] = { level = "58-60", bosses = { { name = "C", loot = J(52) } } }
local whole = {}; for k, v in pairs(master.dungeonInfo) do whole[k] = v end
whole.Strath = { instanceID = 329, min = 58, max = 60, bosses = { B("A", 50), B("B", 51), B("C", 52) } }
master.dungeonInfo = whole
Is("1.7 one it has whole isn't put in a wing", List("Strath: Living"), "50=A, 51=B")
EXPECT("1.8 nor listed beside the wings, and in the instance it fills the list", not Keys():find("Strath:58") and List("Strath") == "50=A*, 51=B*, 52=C*", List("Strath"))
DraftPickDB.learned = { ["The Deadmines"] = { [13] = true, [40] = true } }
Is("1.6 seen drops join what's listed", List("The Deadmines"), "1=Rhahk'Zor, 2=Rhahk'Zor, 11=Rhahk'Zor*, 13=Rare One, Seen here*, 90=Trash*, 40=Seen here")
DraftPickDB.learned = nil

ForeverDungeonJournal_NS = nil
master.dungeonInfo = setmetatable({}, nil)
for k, v in pairs({ ["Deadmines"] = { instanceID = 36, min = 17, max = 26, bosses = { B("Rhahk'Zor", 1) } },
  ["Scarlet Monastery: Graveyard"] = { instanceID = 189, wing = 1, min = 30, max = 36, bosses = { B("Vishas", 20) }, trash = { 22 } },
  ["Scarlet Monastery: Library"] = { instanceID = 189, wing = 2, min = 33, max = 41, bosses = { B("Loksey", 21) } } }) do master.dungeonInfo[k] = v end
Is("2.1 DungeonMaster alone fills the list", List("Deadmines"), "1=Rhahk'Zor*")
Is("2.2 its names are found", ns.GoalKey("The Deadmines"), "Deadmines")
local lo, hi = ns.GoalDungeonRange("Scarlet Monastery")
EXPECT("2.3 wings and their range", #ns.GoalWings("Scarlet Monastery") == 2 and lo == 30 and hi == 41, tostring(lo) .. "-" .. tostring(hi))
EXPECT("2.4 it counts as a loot source", ns.GoalJournal() ~= nil)
DungeonMasterFrame = { ns = {} }
EXPECT("3.1 before it has built its tables: none, and no error", ns.GoalJournal() == nil and #ns.GoalLoot("Deadmines") == 0 and #ns.GoalDungeons() == 0)
DungeonMasterFrame = nil
EXPECT("3.2 neither addon", ns.GoalJournal() == nil and ns.GoalKey("Deadmines") == "Deadmines" and #ns.GoalLoot("Deadmines") == 0)
