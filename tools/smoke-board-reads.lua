-- Ranking may read each Group Finder listing only a few times per refresh (Dungeons.lua's Counts, Rank.lua's
-- Searched). "Which dungeon is picked?" is asked for every player, group and class set, and each question used to
-- read every listing again: 56,400 reads for one refresh of 100 listings, a freeze of half a second.
-- Ruins of Lordaeron on purpose: its automatic must-have (disease) makes the class search ask the most.
local N, PICK, OTHER, MOST = 100, 1982, 798, 5 -- MOST: reads allowed per listing and refresh
local CLASSES = { "WARRIOR", "PRIEST", "ROGUE", "MAGE", "HUNTER", "WARLOCK", "DRUID", "SHAMAN" }
local LIST, reads, grouped, seed = {}, 0, false, 7
local function R(k) seed = (seed * 1103515245 + 12345) % 2147483648; return seed // 65536 % k end
for id = 1, N do
  local l = { act = { R(10) < 7 and PICK or OTHER } }
  for i = 1, R(10) < 4 and 2 + R(3) or 1 do
    l[i] = { classFilename = CLASSES[1 + R(8)], level = 18 + R(8), name = "P" .. id .. "x" .. i, isLeader = i == 1, areaName = "Orgrimmar",
      assignedRole = "NONE", lfgRoles = { tank = R(4) == 0, healer = R(3) == 0, dps = true } }
  end
  LIST[id] = l
end
C_LFGList = {
  GetSearchResultInfo = function(id) reads = reads + 1; return { numMembers = #LIST[id], activityIDs = LIST[id].act } end,
  GetSearchResultPlayerInfo = function(id, i) return LIST[id][i] end,
  GetSearchResultMemberCounts = function() end,
  GetActivityInfoTable = function() return { minLevelSuggestion = 18, maxLevelSuggestion = 25 } end,
  GetActivityFullName = function(id) return id == PICK and "Ruins of Lordaeron" or "Ragefire Chasm" end,
  HasActiveEntryInfo = function() return false end,
}
UnitName, UnitClass, UnitLevel = function() return "Me" end, function() return "Shaman", "SHAMAN" end, function() return 21 end
UnitExists, UnitIsUnit, UnitGUID = function(u) return u == "player" end, function(a, b) return a == b end, function() return "Player-1-00000001" end
IsInGroup, IsInRaid, IsInInstance = function() return grouped end, function() return false end, function() return false, "none" end
GetNumSubgroupMembers, GetNumGroupMembers = function() return 0 end, function() return 0 end
GetRealZoneText, GetZoneText = function() return "Undercity" end, function() return "Undercity" end
GetNormalizedRealmName, GetRealmName = function() return "Realm" end, function() return "Realm" end
GetItemCount, GetItemInfo = function() return 0 end, function() end
UnitFactionGroup = function() return "Horde" end
C_AddOns = { GetAddOnMetadata = function() end, IsAddOnLoaded = function() return false end }
C_FriendList = { IsIgnored = function() return false end, IsFriend = function() return false end }
C_ChatInfo = { RegisterAddonMessagePrefix = function() end, SendAddonMessage = function() end }
SlashCmdList, StaticPopupDialogs = {}, {}
CreateFrame("Frame", "LFGBrowseFrame")
LFGBrowseFrame.results, LFGBrowseFrame.ActivityDropdown = {}, { selectedValues = { PICK, OTHER } }
for id = 1, N do LFGBrowseFrame.results[id] = id end
DraftPickDB = { features = { goals = true, musthaves = true }, mustAuto = true, musts = {} }
DraftPickCharDB = { dungeon = PICK } -- as 1.5.0 saved it
local ns, tab = {}, "form"
ns.BoardView = function() return tab end
local files = {}
for _, f in ipairs({ "Core.lua", "Advanced.lua", "Players.lua", "Dungeons.lua", "Data.lua", "Distance.lua", "Party.lua", "Blocks.lua", "Notes.lua", "Items.lua",
  "GoalData.lua", "LootSources.lua", "Wishlist.lua", "Goals.lua", "GoalSources.lua", "GoalsComm.lua", "GoalsUse.lua", "Musts.lua", "Rank.lua", "Comp.lua", "Need.lua", "Desire.lua", "Groups.lua", "Listings.lua" }) do if ADDON_SRC[f] then files[#files + 1] = f end end
LOAD_FILES(files, ns)

-- What Board.lua's RefreshBoard ranks for each tab, in a new frame each time.
local function Reads(fn) NOW = (NOW or 100) + 1; reads = 0; if ns.ForgetGoalDungeon then ns.ForgetGoalDungeon() end; local l = fn(); return reads, l and #l or 0 end
local VIEWS = {
  Form = function() return (ns.Rank(ns.FilterByDungeon(ns.ReadAllSolo()), ns.BuildComp())) end,
  Join = function() return (ns.RankGroups((ns.FilterByDungeon(ns.ReadAllGroups())))) end,
  Merge = function() return (ns.RankMerge((ns.FilterByDungeon(ns.ReadAllGroups())), ns.BuildComp())) end,
}
Reads(function() EXPECT("1.1 the picked dungeon has a must-have", ns.PickedDungeon() == PICK and next(ns.MustHaves()) ~= nil) end)
for i, view in ipairs({ "Form", "Join", "Merge" }) do
  grouped, tab = view == "Merge", view:lower()
  local n, rows = Reads(VIEWS[view])
  EXPECT(("2.%d %s reads each listing at most %d times"):format(i, view, MOST), rows > 0 and n <= MOST * N, n .. " reads of " .. N .. " listings, " .. rows .. " rows")
end
-- The count is kept for one frame only, and only for the same results.
Reads(function()
  local before = ns.PickedDungeon()
  LFGBrowseFrame.results = {}
  EXPECT("3.1 a new search in the same frame counts again", before == PICK and ns.PickedDungeon() == nil)
end)
for id = 1, N do LFGBrowseFrame.results[id] = id end
Reads(function() EXPECT("3.2 the same results table filled later counts again", ns.PickedDungeon() == PICK) end)
-- 4 The best group for the dungeon is kept, but not past other must-haves: the demo tour ticks its own.
grouped, tab = false, "form"
ns.Lean = function() return 20, 100 end -- Group makeup leads
local function Best() local t = {}; Reads(function() for i, sl in ipairs(ns.BuildComp().slots) do t[i] = sl.ideal end end); return table.concat(t, " ") end
local before = Best()
local function Cures(g) return (g:find("PALADIN") or g:find("DRUID") or g:find("SHAMAN")) ~= nil end
ns.SetMustHave("poison", true)
EXPECT("4.1 a must-have ticked: someone in the best group has it", not Cures(before) and Cures(Best()), before .. " / " .. Best())
ns.SetMustHave("poison", false)
EXPECT("4.2 and unticked: the group before", Best() == before, Best())
