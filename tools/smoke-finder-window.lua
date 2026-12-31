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

local ns = setmetatable({ COMP_HEIGHT = 40, COG = "cog", SORTS = {} }, { __index = function() return function() end end })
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
LOAD_FILES({ "Dungeons.lua", "Board.lua", "Finder.lua", "FinderWindow.lua", "FinderBar.lua", "FinderList.lua" }, ns)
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
Click(win.WhoListingTab); EXPECT("2.3 its Who tab shows Blizzard's own page", not board:IsVisible() and LFGWhoListFrame.alpha == 1 and win.w == 353)
Click(win.BrowsingTab); EXPECT("2.4 and back", board:IsVisible() and LFGWhoListFrame.alpha == 0 and win.w == board.w)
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
