-- The Group Finder board (Board.lua) while it's hidden: goals, zone and group changes all call RefreshBoard, and
-- ranking takes 30 to 45 ms while you're solo (the class search), listings or not. Hidden, it only remembers that
-- it's behind; showing it ranks, and so does whisper advice that asks for the Proposed picks (BoardProposed).
DraftPickDB, DraftPickCharDB = { features = {} }, {}
PanelTemplates_SelectTab, PanelTemplates_DeselectTab, PanelTemplates_TabResize = function() end, function() end, function() end
hooksecurefunc = function(t, k, fn) local o = t[k]; rawset(t, k, function(...) o(...); fn(...) end) end
IsInGroup = function() return false end
local CF = CreateFrame
CreateFrame = function(...) -- shown when made, as in the game; a field is nil until the board sets it
    local f = CF(...)
    local methods = getmetatable(f).__index
    getmetatable(f).__index = function(t, k) if k:find("^%u") then return methods(t, k) end end
    rawset(f, "__shown", true)
    rawset(f, "Text", CF("Frame"))
    rawset(f, "GetFrameLevel", function() return 1 end)
    rawset(f, "RegisterEvent", function() end)
    rawset(f, "SetShown", function(_, on) -- runs OnShow before it returns, as in the game
        local fn = on and not rawget(f, "__shown") and rawget(f, "__s_OnShow")
        rawset(f, "__shown", on and true or false)
        if fn then fn(f) end
    end)
    rawset(f, "HookScript", function(_, k, fn) rawset(f, "__h_" .. k, fn) end)
    return f
end
CreateFrame("Frame", "LFGBrowseFrame")

local ranked, forgot, listed = 0, 0, "first" -- rankings, how often the picked dungeon was looked up again, who is listed
local ns = setmetatable({ COMP_HEIGHT = 40, COG = "cog", SORTS = {} }, { __index = function() return function() end end })
ns.Feature, ns.BoardView = function() return true end, nil
ns.FilterByDungeon = function(l) return l, 0 end
ns.ReadAllSolo = function() return { { name = listed, level = 20 } } end
ns.ForgetGoalDungeon = function() forgot = forgot + 1 end
ns.Rank = function(all) ranked = ranked + 1; return all, 0 end
ns.Proposed = function(list) return { { role = "TANK", solo = list[1] } } end
ns.BuildComp = function() return { slots = {} } end
ns.ListsFooter, ns.ListingFooter, ns.ListingMark = function() return "" end, function() return "" end, function() return "" end
ns.DistanceLabel = function() return "here" end
LOAD_FILES({ "Board.lua" }, ns)
ns.SetupBoard()
local board = DraftPickBoard
local function Open(on) -- the browse tab opens or closes: the hooks on it run
    LFGBrowseFrame:SetShown(on)
    rawget(LFGBrowseFrame, on and "__h_OnShow" or "__h_OnHide")(LFGBrowseFrame)
end
local function Pick() local p = ns.BoardProposed()[1]; return p and p.solo.name end

EXPECT("0 the open board has ranked", board:IsShown() and ranked > 0, ranked)
ranked = 0; ns.RefreshBoard()
EXPECT("1 open: a change ranks at once", ranked == 1, ranked)
Open(false); ranked, forgot = 0, 0
for _ = 1, 3 do ns.RefreshBoard() end
board:GetScript("OnEvent")(board, "ZONE_CHANGED_NEW_AREA"); board:GetScript("OnEvent")(board, "GROUP_ROSTER_UPDATE")
EXPECT("2.1 hidden: goals, zone and group changes rank nothing", ranked == 0, ranked)
EXPECT("2.2 the picked dungeon is still looked up again each time", forgot == 5, forgot)
listed = "second"; Open(true)
EXPECT("3.1 shown again: it ranks, and shows who is listed now", ranked > 0 and Pick() == "second", ranked)
EXPECT("3.2 once, not twice", ranked == 1, ranked)
ranked = 0; ns.UpdateBoardShown()
EXPECT("3.3 already open: asked to show, it ranks again", ranked == 1, ranked)
Open(false); ranked = 0; Open(true)
EXPECT("3.4 closed and opened with nothing changed: it ranks, the search may have new results", ranked == 1, ranked)
Open(false); ranked = 0
EXPECT("4.1 hidden, nothing changed: the picks it had, without ranking", Pick() == "second" and ranked == 0, ranked)
listed = "third"; ns.RefreshBoard(); ranked = 0
EXPECT("4.2 hidden, something changed: whisper advice gets fresh picks", Pick() == "third", Pick())
EXPECT("4.3 ranked once for it, however many whispers ask", Pick() == "third" and ranked == 1, ranked)

-- 5 What the hidden ranking did on the side, and who asks for it.
local pruned = 0
ns.PruneWhispers = function() pruned = pruned + 1 end
Open(false); pruned = 0; ns.RefreshBoard()
EXPECT("5.1 hidden: whispers from players now in your group still go", pruned == 1, pruned)
ns.ROLE_FIT, ns.SearchedDungeons = { TANK = { WARRIOR = true } }, function() return {} end
LOAD_FILES({ "Whispers.lua" }, ns)
local seats = { slots = { { role = "TANK" } } }
ranked = 0; ns.JudgeWhisper({ name = "Nobody", class = "WARRIOR" }, seats)
EXPECT("5.2 hidden: a whisper from someone who isn't listed ranks nothing", ranked == 0, ranked)
local j = ns.JudgeWhisper({ name = listed, class = "WARRIOR" }, seats)
EXPECT("5.3 from someone who is, once, and they're among the picks", ranked == 1 and j.ideal and j.role == "TANK", ranked)
LFGParentFrame = CreateFrame("Frame"); rawset(LFGParentFrame, "__shown", false)
ToggleLFGParentFrame = function() Open(true) end
ns.RefreshBoard(); RUN_TIMERS(); ranked = 0; ns.OpenBoard(); RUN_TIMERS()
EXPECT("5.4 /dp opens it ranked once", board:IsShown() and ranked == 1, ranked)
