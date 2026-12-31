-- The Group Finder service behind 2.0's window (Finder.lua): one call per click, how each answer is told,
-- the checks before listing, nothing in the tour, and Blizzard's comment box back where it was.
for _, e in ipairs({ "LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_SEARCH_FAILED", "LFG_LIST_ACTIVE_ENTRY_UPDATE",
  "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do KNOWN_EVENTS[e] = true end -- creation-failed left unknown on purpose
local CALLS, LISTED, DEMO, GROUP, LEADER, FAIL = {}, false, false, 0, true, nil
local function Note(name) return function(...) CALLS[#CALLS + 1] = { name, ... }; if FAIL then error(FAIL) end end end
C_LFGList = { Search = Note("search"), CreateListing = Note("create"), UpdateListing = Note("update"), RemoveListing = Note("remove"),
  HasActiveEntryInfo = function() return LISTED end, GetActiveEntryInfo = function() return { voiceMode = 3, activityIDs = { 1 } } end,
  GetFilteredSearchResults = function() return 7, { 11, 12 } end, GetActivityInfoTable = function() return { maxNumPlayers = 5 } end }
LFGUtil_GetFilteredActivities = function() return { 1, 2, 3 } end
LFGListingUtil_CanEditListing = function() return LEADER end
Constants = { LFGConstsExposed = { GROUP_FINDER_MAX_ACTIVITY_CAPACITY = 4 } }
IsInGroup = function() return GROUP > 0 end
GetNumGroupMembers = function() return GROUP end
local PARENT, POINTS, SIZE = "view", { { "BOTTOM", "view", "BOTTOM", 0, 19 } }, { 285, 47 }
LFGListingFrame = { ActivityView = { Comment = { GetParent = function() return PARENT end, SetParent = function(_, p) PARENT = p end,
  GetWidth = function() return SIZE[1] end, GetHeight = function() return SIZE[2] end, SetSize = function(_, w, h) SIZE = { w, h } end,
  GetNumPoints = function() return #POINTS end, GetPoint = function(_, i) return table.unpack(POINTS[i]) end,
  ClearAllPoints = function() POINTS = {} end, SetPoint = function(_, ...) POINTS[#POINTS + 1] = { ... } end, Show = function() end } } }

local ns = { Readable = function() return true end, DemoBlocks = function() return DEMO end }
LOAD_FILES({ "Finder.lua" }, ns)
local SAID = {}
ns.OnFinder(function(what, result, detail) SAID[#SAID + 1] = what .. " " .. result .. (detail and " " .. detail or "") end)
local function Last() return SAID[#SAID] end

EXPECT("1.1 a click searches once, all of the category when none is picked", ns.FinderSearch(2, {}) and #CALLS == 1 and CALLS[1][2] == 2 and #CALLS[1][8] == 3)
EXPECT("1.2 a second click while waiting does nothing", not ns.FinderSearch(2, { 1 }) and #CALLS == 1)
FIRE("LFG_LIST_SEARCH_RESULTS_RECEIVED")
EXPECT("1.3 the answer, and the results", Last() == "search ok 2 found" and ns.finder.total == 7 and #SAID == 1, Last())
FIRE("LFG_LIST_SEARCH_RESULTS_RECEIVED"); EXPECT("1.4 Blizzard's own search isn't told as ours", #SAID == 1)
RUN_TIMERS(); EXPECT("1.5 an answered call never times out", #SAID == 1)
ns.FinderSearch(2, { 1 }); FIRE("LFG_LIST_SEARCH_FAILED", "throttled"); EXPECT("1.6 a failed search", Last() == "search failed throttled", Last())

ns.FinderList({ 1, 2 }, true)
EXPECT("2.1 not listed: creates, with what was picked", CALLS[#CALLS][1] == "create" and #CALLS[#CALLS][2].activityIDs == 2 and CALLS[#CALLS][2].newPlayerFriendly == true)
LISTED = true; FIRE("LFG_LIST_ACTIVE_ENTRY_UPDATE"); EXPECT("2.2 told once it's up", Last() == "list ok", Last())
ns.FinderList({ 1 }); EXPECT("2.3 listed: updates, voice kept", CALLS[#CALLS][1] == "update" and CALLS[#CALLS][2].voiceMode == 3)
FIRE("ADDON_ACTION_BLOCKED", "OtherAddon", "x"); EXPECT("2.4 another addon's block isn't ours", Last() == "list ok")
FIRE("ADDON_ACTION_FORBIDDEN", ADDON_NAME, "UpdateListing()"); EXPECT("2.5 blocked is told as blocked", Last() == "update blocked UpdateListing()", Last())
ns.FinderUnlist(); FIRE("LFG_LIST_ACTIVE_ENTRY_UPDATE"); EXPECT("2.6 still listed: not told as done", Last():find("^update") ~= nil)
LISTED = false; FIRE("LFG_LIST_ACTIVE_ENTRY_UPDATE"); EXPECT("2.7 unlisted", Last() == "unlist ok", Last())
ns.FinderList({ 1 }); RUN_TIMERS(); EXPECT("2.8 no answer is told", Last() == "list no answer", Last())
FAIL = "secret"; EXPECT("2.9 an error is told, and the next click works", not ns.FinderList({ 1 }) and Last():find("^list error") ~= nil, Last()); FAIL = nil

local n = #CALLS
EXPECT("3.1 nothing picked, or too many", not ns.FinderList({}) and not ns.FinderList({ 1, 2, 3, 4, 5 }))
GROUP = 5; EXPECT("3.2 a full group", not ns.FinderList({ 1 })); GROUP = 2
LEADER = false; LISTED = true; EXPECT("3.3 not the leader: no listing, no unlisting", not ns.FinderList({ 1 }) and not ns.FinderUnlist()); LEADER, LISTED, GROUP = true, false, 0
EXPECT("3.4 not listed: nothing to unlist", not ns.FinderUnlist())
DEMO = true; EXPECT("3.5 nothing in the tour", not ns.FinderSearch(2, {}) and not ns.FinderList({ 1 }) and not ns.FinderUnlist()); DEMO = false
EXPECT("3.6 none of them reached the game", #CALLS == n, #CALLS - n)

ns.HostComment("ours", "TOP", 0, -10, 200, 60); ns.HostComment("ours", "TOP", 0, -10, 200, 60)
EXPECT("4.1 the comment box shows in our window", PARENT == "ours" and SIZE[1] == 200)
ns.ReturnComment()
EXPECT("4.2 and goes back exactly", PARENT == "view" and #POINTS == 1 and POINTS[1][1] == "BOTTOM" and POINTS[1][5] == 19 and SIZE[1] == 285 and SIZE[2] == 47)
