-- Several dungeons ticked in the board's Dungeon list (Dungeons.lua, Rank.lua, Distance.lua, the dropdown in Settings.lua).
local A, B, C = 1, 2, 3
local NAMES = { "Wailing Caverns", "The Deadmines", "Shadowfang Keep" }
local LIST = { { A }, { B }, { A, B }, { A, C }, { C } }
C_LFGList = {
  GetSearchResultInfo = function(id) return { activityIDs = LIST[id] } end,
  GetActivityInfoTable = function() return { minLevelSuggestion = 18, maxLevelSuggestion = 25 } end,
  GetActivityFullName = function(id) return NAMES[id] end,
}
UnitLevel = function() return 21 end
GetRealZoneText, GetZoneText = function() return "Orgrimmar" end, function() return "Orgrimmar" end
CreateFrame("Frame", "LFGBrowseFrame")
LFGBrowseFrame.results, LFGBrowseFrame.ActivityDropdown = { 1, 2, 3, 4, 5 }, {}
DraftPickDB, DraftPickCharDB = {}, { dungeon = A }
local ns = setmetatable({ Readable = function() return true end, IgnoreDistance = function() return false end, ReadParty = function() return {} end },
  { __index = function(_, k) if k == "IsDemo" or k == "DraftCounts" or k == "GoalKey" then return nil end return function() end end })
LOAD_FILES({ "Dungeons.lua", "Distance.lua", "Rank.lua", "Settings.lua" }, ns)
ns.GrayLevel = function() return 10 end
ns.IgnoreDistance = function() return false end
local entries = {}
for i, a in ipairs(LIST) do entries[i] = { id = i, activities = a } end
local function Kept() NOW = (NOW or 100) + 1; local t = {}; for _, e in ipairs((ns.FilterByDungeon(entries))) do t[#t + 1] = e.id end return table.concat(t, " ") end
local function Is(name, got, want) EXPECT(name, got == want, got) end

EXPECT("1.1 a pick from 1.5.0 is kept, as a tick", ns.PickedDungeon() == A and DraftPickCharDB.dungeon == nil and DraftPickCharDB.dungeons[A])
Is("1.2 one dungeon, as before", Kept(), "1 3 4")
Is("1.3 its name", ns.PickedDungeonText(), "Wailing Caverns")
local near = ns.DistanceOrigin()
Is("1.4 near it", near.label, "near Wailing Caverns")
ns.TogglePickedDungeon(B)
Is("2.1 two: listed for either", Kept(), "1 2 3 4")
Is("2.2 the list's text", ns.PickedDungeonText(), "The Deadmines +1")
EXPECT("2.3 no single pick, two searched", ns.PickedDungeon() == nil and #ns.SearchedDungeons() == 2, #ns.SearchedDungeons())
EXPECT("2.4 distance counts from both", ns.Closeness("The Barrens") == 1 and ns.Closeness("Westfall") == 1 and ns.Closeness("Silverpine Forest") < 1)
ns.SetOnlyThisDungeon(true)
Is("2.5 Just these: for nothing else", Kept(), "1 2 3")
ns.SetOnlyThisDungeon(false)
LFGBrowseFrame.results = { 1, 4 }
Is("2.6 a ticked dungeon nobody lists for doesn't count, and stays ticked", ns.PickedDungeonText() .. tostring(ns.DungeonPicked(B)), "Wailing Cavernstrue")
LFGBrowseFrame.results, LFGBrowseFrame.ActivityDropdown = { 1, 2, 3, 4, 5 }, {}
ns.TogglePickedDungeon(A)
Is("2.7 unticked", Kept(), "2 3")

-- What messages say with two ticked (The Deadmines, Wailing Caverns).
ns.TogglePickedDungeon(A)
KNOWN_EVENTS.CHAT_MSG_WHISPER = true
LOAD_FILES({ "Actions.lua", "Whispers.lua" }, ns)
UnitClass, UnitLevel = function() return "Mage", "MAGE" end, function() return 21 end
ns.Template = function() return "for {dungeon}" end
Is("4.1 Msg names a ticked dungeon, not the first they listed for", ns.FillTemplate({ name = "X" }, { activityIDs = { C, A } }), "for Wailing Caverns")
Is("4.2 the whisper reply names both", ns.WhisperReply({ name = "X" }, { reason = "dungeon" }):match("only doing (.-) right now"), "The Deadmines or Wailing Caverns")
ns.TogglePickedDungeon(A)

-- The dropdown: ticks, stays open; All dungeons clears and closes.
local fill, infos, closed = nil, {}, 0
UIDropDownMenu_SetWidth = function() end
UIDropDownMenu_Initialize = function(_, fn) fill = fn end
UIDropDownMenu_CreateInfo = function() return {} end
UIDropDownMenu_AddButton = function(i) infos[#infos + 1] = i end
CloseDropDownMenus = function() closed = closed + 1 end
ns.ChoiceDropDown("X", UIParent, 100, ns.DungeonChoices, ns.DungeonPicked, ns.TogglePickedDungeon, nil, true)
local function Open() NOW = NOW + 1; infos = {}; fill(nil, 1); return infos end
local l = Open() -- All, Shadowfang Keep, The Deadmines, Wailing Caverns
EXPECT("3.1 tick boxes, only the picked one ticked, none on All dungeons", #l == 4 and l[1].notCheckable and l[2].isNotRadio and not l[2].checked and l[3].checked == true and not l[4].checked)
l[4].func(nil, l[4].arg1)
EXPECT("3.2 a tick adds one and keeps the list open", closed == 0 and l[4].keepShownOnClick and ns.DungeonPicked(A) and ns.DungeonPicked(B))
l[1].func(nil, l[1].arg1)
EXPECT("3.3 All dungeons clears the ticks and closes it", closed == 1 and DraftPickCharDB.dungeons == nil and Kept() == "1 2 3 4 5")
