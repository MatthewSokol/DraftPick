-- 2.0's window (FinderWindow, FinderBar, FinderList with the real board and Dungeon list): the board fills Blizzard's
-- window, Blizzard's pages stay shown but see-through, the key closes what it opened, and Blizzard's look comes back whole.
KNOWN_EVENTS = setmetatable({}, { __index = function() return true end })
DraftPickDB, DraftPickCharDB = { features = {} }, {}
PanelTemplates_SelectTab, PanelTemplates_DeselectTab, PanelTemplates_TabResize = function() end, function() end, function() end
UIDropDownMenu_SetText = function(dd, text) dd.said = text end
date = function() return "" end
SlashCmdList = {}
local CLOCK, FIGHT, CALLS, LISTED, ENTRY = 1, false, {}, false, nil
GetTime = function() return CLOCK end
InCombatLockdown = function() return FIGHT end
IsInGroup = function() return false end
UnitLevel = function() return 20 end
hooksecurefunc = function(t, k, fn)
  if type(t) == "string" then t, k, fn = _G, t, k end
  local o = t[k]; rawset(t, k, function(...) o(...); fn(...) end)
end
-- Frames that remember size, place, level, see-through and hooks; shown and hidden with their parent, as in the game.
local CF, KIDS = CreateFrame, {}
local function Fire(f, what) for _, fn in ipairs(rawget(f, "hooks_" .. what) or {}) do fn(f) end end
local function Seen(f) local p = rawget(f, "up"); return rawget(f, "on") and (p == nil or Seen(p)) or false end
local function Tell(f, what) Fire(f, what); for _, k in ipairs(KIDS) do if rawget(k, "up") == f and rawget(k, "on") then Tell(k, what) end end end
CreateFrame = function(kind, name, up, template)
  local f = CF(kind, name, up, template)
  local methods = getmetatable(f).__index
  getmetatable(f).__index = function(_, k) if k:find("^%u") and not k:find("Tab$") and k ~= "CloseButton" and k ~= "ActivityView" then return methods(f, k) end end
  KIDS[#KIDS + 1] = f
  local function S(k, fn) rawset(f, k, fn) end
  S("up", type(up) == "table" and up ~= UIParent and up or nil); S("on", true); S("w", 0); S("h", 0); S("alpha", 1); S("level", 1); S("pts", {}); S("Text", CF("Frame"))
  S("GetObjectType", function() return kind end); S("GetName", function() return name end)
  S("SetSize", function(_, w, h) f.w, f.h = w, h end); S("SetHeight", function(_, h) f.h = h end); S("SetWidth", function(_, w) f.w = w end)
  S("GetWidth", function() return f.w end); S("GetHeight", function() return f.h end)
  S("SetAlpha", function(_, a) f.alpha = a end); S("SetFrameLevel", function(_, l) f.level = l end); S("GetFrameLevel", function() return f.level end)
  S("ClearAllPoints", function() rawset(f, "pts", {}) end); S("GetNumPoints", function() return #f.pts end); S("GetPoint", function(_, i) return table.unpack(f.pts[i]) end)
  S("SetPoint", function(_, ...) f.pts[#f.pts + 1] = { ... } end)
  S("GetParent", function() return rawget(f, "up") end); S("SetParent", function(_, p) rawset(f, "up", p) end)
  S("GetChildren", function() local o = {}; for _, k in ipairs(KIDS) do if rawget(k, "up") == f then o[#o + 1] = k end end return table.unpack(o) end)
  S("GetHitRectInsets", function() return 0, 30, 0, 74 end); S("SetHitRectInsets", function(_, ...) rawset(f, "insets", { ... }) end)
  S("IsProtected", function() return false end); S("IsMouseOver", function() return true end); S("SetChecked", function(_, c) rawset(f, "checked", c) end); S("GetChecked", function() return rawget(f, "checked") end)
  S("HookScript", function(_, k, fn) local h = rawget(f, "hooks_" .. k) or {}; h[#h + 1] = fn; rawset(f, "hooks_" .. k, h) end)
  local set = methods(f, "SetScript")
  S("SetScript", function(_, k, fn) set(f, k, fn); rawset(f, "hooks_" .. k, { fn }) end)
  S("IsShown", function() return f.on end); S("IsVisible", function() return Seen(f) end)
  S("SetShown", function(_, on) on = on and true or false; if on == f.on then return end
    local was = Seen(f); f.on = on; if on and Seen(f) then Tell(f, "OnShow") elseif was then f.on = true; f.on = false; Tell(f, "OnHide") end end)
  S("Show", function() f:SetShown(true) end); S("Hide", function() f:SetShown(false) end)
  return f
end
local function Click(f, button) for _, fn in ipairs(rawget(f, "hooks_OnMouseUp")) do fn(f, button or "LeftButton") end end

-- Blizzard's window as Forever has it, and another addon's tab hanging off it.
local win = CreateFrame("Frame", "LFGParentFrame"); win:SetSize(353, 424); win.on = false
for _, n in ipairs({ "LFGListingFrame", "LFGBrowseFrame", "LFGWhoListFrame", "LFGParentFramePortrait" }) do CreateFrame("Frame", n, win) end
for _, k in ipairs({ "ListingTab", "BrowsingTab", "WhoListingTab" }) do rawset(win, k, CreateFrame("Frame", nil, win)) end
local x = CreateFrame("Button", nil, win); x:SetSize(24, 24); x:SetPoint("TOPRIGHT", 1, 0); x.level = 510
local other = CreateFrame("Frame", "OtherAddonTab", win); other:SetPoint("BOTTOMLEFT", win.ListingTab, "TOPLEFT", 0, 2)
local view = CreateFrame("Frame", nil, LFGListingFrame); rawset(LFGListingFrame, "ActivityView", view)
rawset(view, "Comment", CreateFrame("ScrollFrame", nil, view)); view.Comment:SetPoint("BOTTOM", 0, 19); view.Comment:SetSize(285, 47)
local tab = 1
LFGVanilla_ShowFrame = function(t) tab = t or tab; win:SetShown(true) end
HideUIPanel = function(f) f:SetShown(false) end
LFGVanilla_ToggleFrame = function(t) if win:IsShown() and (not t or t == tab) then HideUIPanel(win) else LFGVanilla_ShowFrame(t) end end
C_LFGList = { Search = function(...) CALLS[#CALLS + 1] = { "search", ... } end, CreateListing = function(d) CALLS[#CALLS + 1] = { "create", d } end,
  UpdateListing = function() end, RemoveListing = function() CALLS[#CALLS + 1] = { "remove" } end, HasActiveEntryInfo = function() return LISTED end, GetActiveEntryInfo = function() return ENTRY end,
  GetAvailableActivities = function(c) return c == 2 and { 31, 32, 33 } or { 91 } end, GetAvailableCategories = function() return { 2, 114 } end,
  GetLfgCategoryInfo = function(c) return { name = c == 2 and "Dungeons" or "Raids" } end, GetActivityFullName = function(id) return "D" .. id end,
  GetActivityInfoTable = function() return { maxNumPlayers = 5 } end, GetFilteredSearchResults = function() return 0, {} end }

-- The game's player search: six online, two classes, a continent with two zones and one without.
local TOUI, MENU = nil, {}
local WHO = { { "Al One", "MAGE", 18, "Gnome", "Elwynn", "Mates" }, { "Bo Two", "PRIEST", 22, "Human", "Westfall", "" }, { "Cy Three", "MAGE", 9, "Human", "Elwynn", "Aces" } }
Enum = { SocialWhoOrigin = { Social = 1 }, UIMapType = { World = 1 } }
C_FriendList = { SetWhoToUi = function(on) TOUI = on end, SendWho = function(...) CALLS[#CALLS + 1] = { "who", ... } end, GetNumWhoResults = function() return #WHO, 60 end,
  GetWhoInfo = function(i) local w = WHO[i]; return { fullName = w[1], filename = w[2], classStr = w[2], level = w[3], raceStr = w[4], area = w[5], fullGuildName = w[6] } end,
  GetWhoRaceFilters = function() return { { ID = 1, name = "Human" }, { ID = 7, name = "Gnome" } } end }
C_SpecializationInfo = { GetAllClassIDs = function() return { 5, 8 } end }
GetClassInfo = function(id) return id == 5 and "Priest" or "Mage" end
local MAPS = { [1] = { { mapID = 10, name = "East" }, { mapID = 20, name = "Isle" } }, [10] = { { mapID = 12, name = "Westfall" }, { mapID = 11, name = "Elwynn" } } }
C_Map = { GetMapChildrenInfo = function(id) return MAPS[id] end, IsMapValidForNavBarDropdown = function() return true end, GetBestMapForUnit = function() return 11 end }
MapUtil = { GetMapParentInfo = function() return { mapID = 1 } end }
UIDropDownMenu_SetWidth, CloseDropDownMenus = function() end, function() end
UIDropDownMenu_Initialize = function(dd, fn) dd.menu = fn end
UIDropDownMenu_CreateInfo = function() return {} end
UIDropDownMenu_AddButton = function(info) MENU[#MENU + 1] = info end
local function Menu(dd, level, list) MENU = {}; dd.menu(dd, level, list); return MENU end

local ns = setmetatable({ STAR = "*", COMP_HEIGHT = 40, COG = "cog", SORTS = {} }, { __index = function() return function() end end })
ns.DisplayName = function(n) return n end
ns.Readable, ns.Feature = function() return true end, function() return true end
ns.DemoBlocks, ns.IsDemo = function() return false end, function() return false end
ns.ListedRoles = function() return { tank = true } end
ns.ReadAllSolo = function() return {} end
ns.Rank = function(all) return all, 0 end
ns.Proposed = function() return {} end
ns.BuildComp = function() return { slots = {} } end
ns.ListsFooter, ns.ListingFooter, ns.ListingMark = function() return "" end, function() return "" end, function() return "" end
ns.DistanceLabel, ns.PickedDungeonText = function() return "here" end, nil
ns.ChoiceDropDown = function(name, parent) return CreateFrame("Frame", name, parent) end
ns.CreateRadar = function(board) board.weights = CreateFrame("Button", nil, board) end
-- by name: what the files define replaces these, and nil fields must read nil here
for _, k in ipairs({ "EmbedBoard", "WindowWants", "Embedded" }) do rawset(ns, k, false) end
LOAD_FILES({ "Dungeons.lua", "Board.lua", "Finder.lua", "FinderWindow.lua", "FinderBar.lua", "FinderList.lua", "FinderWho.lua" }, ns)
ns.SetupBoard()
local board = DraftPickBoard
local function Key() CLOCK = CLOCK + 1; LFGVanilla_ToggleFrame(1); RUN_TIMERS() end

EXPECT("1.1 closed: nothing opens by itself", not win:IsShown() and not board:IsVisible())
Key()
EXPECT("1.2 the key opens the board, in the window", win:IsShown() and board:IsVisible() and ns.BoardView() == "form")
EXPECT("1.3 the window is the board's size, so what hangs off its edges fits", win.w == board.w and win.h == board.h and win.h > 500 and win.insets[2] == 0, win.w .. "x" .. win.h)
EXPECT("1.4 Blizzard's pages: still shown for other addons, but see-through", LFGBrowseFrame:IsVisible() and LFGBrowseFrame.alpha == 0 and LFGListingFrame.alpha == 0)
EXPECT("1.5 other addons' tabs untouched and visible", other:IsVisible() and other.alpha == 1 and other.pts[1][2] == win.ListingTab)
EXPECT("1.6 above everything of Blizzard's, its X above ours", board.level > 510 and x.level > board.level and x.pts[1][2] == board)
Key(); EXPECT("1.7 the key again closes it", not win:IsShown() and not board:IsVisible())
Key(); tab = 2; Key(); EXPECT("1.8 also when the game had moved to its other tab", not win:IsShown())

Key(); Click(win.ListingTab)
EXPECT("2.1 Blizzard's listing tab opens our List tab, with its comment box", ns.BoardView() == "list" and view.Comment:GetParent() ~= view)
Click(win.BrowsingTab); EXPECT("2.2 its browse tab opens the ranking; the box goes home", ns.BoardView() == "form" and view.Comment:GetParent() == view and view.Comment.pts[1][1] == "BOTTOM")
Click(win.WhoListingTab); EXPECT("2.3 its Who tab opens ours, in the same look", ns.BoardView() == "who" and board:IsVisible() and LFGWhoListFrame.alpha == 0 and win.w == board.w and TOUI == true)
Click(win.BrowsingTab); EXPECT("2.4 and back: answers go to chat again", ns.BoardView() == "form" and board:IsVisible() and TOUI == false)
CLOCK = CLOCK + 1; LFGVanilla_ShowFrame(1); RUN_TIMERS(); EXPECT("2.5 asked for the listing page (the minimap menu): our List tab", ns.BoardView() == "list")

ns.ShowBlizzard()
EXPECT("3.1 the escape hatch: Blizzard's window exactly as it was", not board:IsVisible() and LFGListingFrame.alpha == 1 and win.w == 353 and win.h == 424 and win.insets[2] == 30
  and x.level == 510 and x.pts[1][2] == 1 and view.Comment:GetParent() == view)
Click(win.BrowsingTab); EXPECT("3.2 its tabs are its own there", not board:IsVisible())
win:Hide(); Key(); EXPECT("3.3 opened again: Draft Pick", board:IsVisible())
ns.SetReplace(false); EXPECT("3.4 the option off: docked beside Blizzard's, as in 1.x", board:IsVisible() and board.pts[1][3] == "TOPRIGHT" and win.w == 353 and LFGBrowseFrame.alpha == 1 and ns.BoardView() ~= "list")
ns.SetReplace(true); EXPECT("3.5 and on", win.w == board.w and DraftPickDB.replace == nil)

ns.SetView("form"); ns.TogglePickedDungeon(32); ns.RefreshBoard()
EXPECT("4.1 a dungeon can be picked before any search", ns.PickedDungeons()[1] == 32 and #ns.DungeonChoices() == 4, #ns.DungeonChoices())
ns.FinderTry("search", ns.FinderSearch(ns.FinderCategory(), ns.PickedDungeons())); FIRE("LFG_LIST_SEARCH_RESULTS_RECEIVED")
EXPECT("4.2 the search is for it", CALLS[1][2] == 2 and CALLS[1][8][1] == 32 and #CALLS[1][8] == 1)
ns.SetView("list"); EXPECT("4.3 the List tab starts from it", #ns.ListTicks() == 1 and ns.ListTicks()[1] == 32)
ns.FinderTry("list", ns.FinderList(ns.ListTicks(), ns.ListFriendly())); LISTED, ENTRY = true, { activityIDs = { 32 }, comment = "x" }; FIRE("LFG_LIST_ACTIVE_ENTRY_UPDATE")
EXPECT("4.4 listed: on to who's there, and the bar says so", CALLS[2][1] == "create" and ns.BoardView() == "form" and ns.ListingSummary() == "Listed: D32", ns.ListingSummary())
EXPECT("4.5 saved for reading later, without the text", DraftPickDB.finderTrial[#DraftPickDB.finderTrial]:find("list: ok, with a comment", 1, true), DraftPickDB.finderTrial[#DraftPickDB.finderTrial])
ns.SetFinderCategory(114); EXPECT("4.6 another category offers its own", #ns.WindowActivities() == 1 and ns.WindowAllText() == "All of them")
FIGHT = true; tab = 2; Key(); EXPECT("5.1 in a fight the key still closes it", not win:IsShown())
Key(); EXPECT("5.2 and opens it", board:IsVisible())
EXPECT("6 no call to the game but the clicked ones", #CALLS == 2, #CALLS)
FIGHT = false
ns.SetView("who")
EXPECT("7.1 nothing picked: the game gets only the text", #ns.WhoFilters().classIDs == 0 and #ns.WhoFilters().raceIDs == 0 and #ns.WhoFilters().uiMapIDs == 0)
local m = Menu(DraftPickWhoClassDropDown, 1); m[3].func()
m = Menu(DraftPickWhoRaceDropDown, 1); m[2].func()
m = Menu(DraftPickWhoZoneDropDown, 1)
EXPECT("7.2 zones sit under their continent", #m == 3 and m[2].text == "East" and m[2].hasArrow and #Menu(DraftPickWhoZoneDropDown, 2, "East") == 2 and MENU[1].text == "Elwynn")
MENU[1].func()
local w = ns.WhoFilters()
EXPECT("7.3 picked: the other classes and races are left out, the zone is looked in", w.classIDs[1] == 5 and #w.classIDs == 1 and w.raceIDs[1] == 7 and #w.raceIDs == 1 and w.uiMapIDs[1] == 11 and #w.uiMapIDs == 1)
EXPECT("7.4 and the dropdowns say so", DraftPickWhoClassDropDown.said == "Mage" and DraftPickWhoZoneDropDown.said == "Elwynn", tostring(DraftPickWhoZoneDropDown.said))
ns.FinderTry("who", ns.FinderWho("15-20", w)); FIRE("WHO_LIST_UPDATE"); RUN_TIMERS()
EXPECT("7.5 one click, one search", #CALLS == 3 and CALLS[3][1] == "who" and CALLS[3][2] == "15-20" and CALLS[3][4] == w)
EXPECT("7.6 highest level first", ns.WhoPlayers()[1].name == "Bo Two" and ns.WhoPlayers()[3].name == "Cy Three")
EXPECT("7.7 the bar says what came back", DraftPickDB.finderTrial[#DraftPickDB.finderTrial]:find("who: ok (3 found)", 1, true), DraftPickDB.finderTrial[#DraftPickDB.finderTrial])
m = Menu(DraftPickWhoClassDropDown, 1); m[1].func(); EXPECT("7.8 All classes takes the picks off", #ns.WhoFilters().classIDs == 0)
win:Hide(); Key(); EXPECT("7.9 opened again: the ranking, not Who", ns.BoardView() == "form" and TOUI == false)
FIRE("WHO_LIST_UPDATE"); RUN_TIMERS(); EXPECT("7.10 a /who with many answers opens Who", ns.BoardView() == "who" and #CALLS == 3)
ns.ShowBlizzard(); FIRE("WHO_LIST_UPDATE"); RUN_TIMERS(); EXPECT("7.11 on Blizzard's pages it stays there", not board:IsVisible())
