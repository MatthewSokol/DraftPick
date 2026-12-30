-- AtlasLoot and AllTheThings merged into goals, and the list of loot sources (LootSources.lua).
DraftPickDB, DraftPickCharDB = {}, {}
local logged = {}
local ns = setmetatable({ Readable = function(v) return v ~= nil end, Feature = function() return true end, IsRecipe = function() return false end,
  Log = function(_, m) logged[#logged + 1] = m end }, { __index = function() return function() end end })
GetBuildInfo = function() return "1.60.1", "1", "x", 16001 end
local AREAS = { [1] = "Alpha Keep", [2] = "Red Abbey" }
C_Map = { GetAreaInfo = function(id) return AREAS[id] end }
C_Item = { GetItemQualityByID = function(id) return id == 99 and 1 or 3 end, GetItemInfoInstant = function(id) return id, "", "", "", 1, 4 end }
local ADDONS = { ForeverDungeonJournal = "on", DungeonMaster = "on", AtlasLootClassic = "on", AllTheThings = "off", ItemTree = "on" }
C_AddOns = { IsAddOnLoaded = function(n) return ADDONS[n] == "on" end,
  GetAddOnInfo = function(n) return n, n, "", false, ADDONS[n] and "DISABLED" or "MISSING" end }
LOAD_FILES({ "GoalData.lua", "LootSources.lua", "LootPage.lua" }, ns)
local function J(...) local t = {}; for i, id in ipairs({ ... }) do t[i] = { id, "Item " .. id, "", 3 } end return t end
local journal = { DB = {
  ["Alpha Keep"] = { level = "10-20", bosses = { { name = "Al", loot = J(1, 2, 3) } } },
  ["Red Abbey: Crypt"] = { level = "30-35", bosses = { { name = "Cy", loot = J(11, 12, 13) } } },
  ["Red Abbey: Tower"] = { level = "35-40", bosses = { { name = "Ty", loot = J(21, 22, 23) } } },
} }
local function Rows(...) local t = {}; for i, id in ipairs({ ... }) do t[i] = { i, id } end t[#t + 1] = { 16, "INV_Box_01", nil, "Forever" }; return t end
local atlas = {
  AK = { MapID = 1, LevelRange = { 5, 10, 20 }, items = { { name = "|cffffffffAl|r", Rows(1, 4, 99) }, false, { name = "Trash Mobs", ExtraList = true, Rows(5) },
    { name = "Keys", IgnoreAsSource = true, Rows(6) }, { name = "Sets", TableType = 2, Rows(203) }, { name = "Quest Rewards", Rows(7) } } },
  Crypt = { name = "Red Abbey - Crypt", LevelRange = { 25, 30, 35 }, items = { { name = "Cy", Rows(11, 14) } } },
  Later = { name = "Later Raid", LevelRange = { 60, 60, 60 }, items = { { name = "L", Rows(71, 72, 73) } } },
  WorldBosses = { name = "World Bosses", items = { { name = "W", Rows(80) } } },
}
local function I(id, extra) local t = extra or {}; t.itemID = id; return t end
local attRoot = { g = { { RootCategory = "Zones" }, { RootCategory = "Instances", g = { { headerID = -1, g = {
  { instanceID = 63, zoneTextAreaID = 1, lvl = 10, g = {
    { questID = 5, g = { I(8) } }, { npcID = 501, g = { I(1), I(9), I(10, { u = 1 }), I(15, { awp = 16002 }), I(16, { cost = {} }) } },
    { headerID = -63, g = { I(5), I(17) } }, { npcID = 502, g = { I(18) } } } },
  { instanceID = 316, zoneTextAreaID = 2, lvl = { 30, 40 }, g = { { headerID = -63, g = { I(30) } }, { headerID = -361, g = {
    { npcID = 503, g = { I(11), I(12), I(13), I(19) } }, { npcID = 504, g = { I(21), I(22), I(23), I(24) } } } } } },
} } } } } }
local att = { HeaderConstants = { ZONE_DROPS = -63 }, GetDatabaseRoot = function() return attRoot end, GetKnownNPCName = function(id) return id == 501 and "Al" or nil end }
local function List(key)
  local out = {}
  for _, e in ipairs(ns.GoalLoot(key)) do if e.source then out[#out + 1] = e.id .. "=" .. e.boss .. "/" .. e.source end end
  return table.concat(out, ", ")
end
local function Keys() local t = {}; for _, d in ipairs(ns.GoalDungeons()) do t[#t + 1] = d.key end return table.concat(t, ", ") end
local function Is(name, got, want) EXPECT(name, got == want, got) end

EXPECT("1.0 nothing on: no source", ns.GoalJournal() == nil and #ns.GoalDungeons() == 0)
ForeverDungeonJournal_NS, AllTheThings = journal, att
AtlasLoot = { ItemDB = { Storage = { AtlasLootClassic_DungeonsAndRaids = atlas } } }
local before = ns.LootStamp()
Is("1.1 AtlasLoot adds what's missing: no whites, keys, sets or quest rewards", List("Alpha Keep"), "4=Al/AtlasLoot, 5=Trash/AtlasLoot")
FIRE("PLAYER_ENTERING_WORLD")
Is("1.2 then AllTheThings, once in the world: no quest, vendor, removed or later items", List("Alpha Keep"), "4=Al/AtlasLoot, 5=Trash/AtlasLoot, 9=Al/AllTheThings, 17=Trash/AllTheThings, 18=Dungeon drop/AllTheThings")
EXPECT("1.3 its data coming in changes the stamp, asking again doesn't", ns.LootStamp() ~= before and ns.LootStamp() == ns.LootStamp())
Is("1.4 a whole instance is shared out by items", List("Red Abbey: Crypt") .. " | " .. List("Red Abbey: Tower"), "14=Cy/AtlasLoot, 19=Cy/AllTheThings | 24=Ty/AllTheThings")
Is("1.5 its trash shows for the whole name", List("Red Abbey"), "30=Trash/AllTheThings")
Is("1.6 no raid that only AtlasLoot has, nor the whole beside its wings", Keys(), "Alpha Keep, Red Abbey: Crypt, Red Abbey: Tower")

local list, read = ns.LootSourceList(true)
local out = {}; for _, s in ipairs(list) do out[#out + 1] = s.text .. "=" .. s.status end
EXPECT("2.1 the list: read, not there, and others you have", read == 3 and out[1] == "DungeonJournal=Read. 9 drops." and out[2]:find("On, but")
  and out[3] == "AtlasLoot=Read. Adds 3 drops the ones above don't list." and out[4] == "AllTheThings=Read. Adds 5 drops the ones above don't list."
  and #out == 4, table.concat(out, " | "))
do -- the page itself: both sections, each with its rows
    local made, make, page = {}, CreateFrame, nil
    CreateFrame = function(...)
        local f = make(...)
        f.CreateFontString = function()
            local t = setmetatable({}, { __index = function() return function() end end })
            t.SetText = function(_, x) t.text = x end
            made[#made + 1] = t
            return t
        end
        return f
    end
    ns.AddSettingsPage = function(f) page = f end
    ns.WishSourceList = function() return { { text = "Pawn", status = "In use", read = true } } end
    ns.CreateLootPage(); CreateFrame = make
    page:GetScript("OnShow")(page)
    local said = {}; for i = 3, #made do said[#said + 1] = made[i].text ~= "" and made[i].text or nil end
    said = table.concat(said, "|")
    EXPECT("2.1b the page shows both sections", said:find("^Dungeon loot|DungeonJournal|Read") and said:find("Upgrade scoring|Pawn|In use$"), said)
end
AllTheThings.GetDatabaseRoot = nil
AtlasLoot = nil
list = ns.LootSourceList()
EXPECT("2.2 an addon that's on without its data", list[3].status:find("Open AtlasLoot once") and not list[3].read, list[3].status)
ADDONS.AtlasLootClassic = nil
EXPECT("2.3 one that isn't installed", ns.LootSourceList()[3].status == "Not installed.")
AtlasLoot = { ItemDB = { Storage = { AtlasLootClassic_DungeonsAndRaids = { X = { name = "X", items = { { name = {} , 5 } }, LevelRange = { 1, {}, 2 } } } } } }
EXPECT("2.4 one that changed: said so, no error, the rest still works", ns.LootSourceList()[3].status:find("Couldn't be read") and #logged == 1 and List("Red Abbey: Tower") == "24=Ty/AllTheThings", ns.LootSourceList()[3].status)

ForeverDungeonJournal_NS = nil
AtlasLoot = { ItemDB = { Storage = { AtlasLootClassic_DungeonsAndRaids = atlas } } }
atlas.Tower = { name = "Red Abbey - Tower", LevelRange = { 25, 35, 40 }, items = { { name = "Ty", Rows(21, 22) } } }
atlas.Crypt.items[1] = { name = "Cy", Rows(11, 12, 14) }
atlas.Tower.items[1] = { name = "Ty", Rows(21, 22, 24) }
Is("3.1 without the other two, theirs make the list, wings once", Keys(), "Alpha Keep, Red Abbey: Crypt, Red Abbey: Tower, Later Raid")
EXPECT("3.2 and count as a source, with ranges and wings", ns.GoalJournal() and ns.GoalDungeonRange("Alpha Keep") == 10 and #ns.GoalWings("Red Abbey") == 2)
