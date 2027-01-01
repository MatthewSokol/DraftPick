-- The Group's goals window (GroupGoals.lua, GroupWindow.lua) and its request (GoalsComm.lua): what the group's Draft Picks share for
-- a dungeon you pick, whatever goals source each uses.
local now, sent, grouped = 100, {}, true
GetTime = function() return now end
local ticks = {}
C_Timer = { After = function(_, fn) ticks[#ticks + 1] = fn end }
local function TICK() local run = ticks; ticks = {}; for _, fn in ipairs(run) do fn() end end
local texts = {}
UIDropDownMenu_SetWidth, UIDropDownMenu_Initialize = function() end, function() end
UIDropDownMenu_SetText = function(dd, t) texts[dd] = t end
IsInGroup, IsInRaid = function() return grouped end, function() return false end
local party = { "Bob", "Cat", "Dan" }
GetNumSubgroupMembers = function() return grouped and #party or 0 end
UnitName = function(u) if u == "player" then return "Me" end return party[tonumber(u:match("%d"))] end
UnitClass = function(u) if u == "party2" then return "Mage", "MAGE" end return "Rogue", "ROGUE" end
C_ChatInfo = { SendAddonMessage = function(_, text, channel) sent[#sent + 1] = channel .. " " .. text end, RegisterAddonMessagePrefix = function() end }
KNOWN_EVENTS.CHAT_MSG_ADDON, KNOWN_EVENTS.GROUP_ROSTER_UPDATE, KNOWN_EVENTS.LFG_LIST_ACTIVE_ENTRY_UPDATE = true, true, true
DraftPickDB, DraftPickCharDB = {}, {}
local ns = setmetatable({}, { __index = function() return function() end end })
local changed = {}
ns.OnGoalsChanged = function(fn) changed[#changed + 1] = fn end
ns.GoalsChanged = function() for _, fn in ipairs(changed) do fn() end end
ns.Feature, ns.NeedFeature, ns.Readable = function() return true end, function() return true end, function(v) return v ~= nil end
ns.FullName = function(n) return n and (n:find("-") and n or n .. "-Realm") end
ns.UnitFull = function(u) return ns.FullName((UnitName(u))) end; ns.ShownName = function(n) return n:match("^[^-]+") end
ns.GoalKey, ns.GoalKeyId = function(n) return n end, function(n) return n:lower() end
local auto = "Keep"
ns.GoalDungeon = function() return auto end
ns.SearchedDungeons = function() return { { name = "Nowhere" }, { name = "Crypt" } } end
ns.GoalDungeonRange = function(k) return k == "Crypt" and 10 or nil end
ns.GoalDungeonChoices = function() return { { value = "Keep", text = "Keep" }, { value = "Other", text = "Other" } } end
ns.GoalWings = function(k) return k == "Whole" and { "Whole: East", "Whole: West" } or {} end
ns.InlineIcon = function() return "" end
ns.TierText = function(t) return "T" .. t end
ns.Tier = function(t) return { text = "T" .. t } end
ns.ItemFacts = function(id) return id < 90 and { name = "Item " .. id, quality = 3 } or nil end
ns.GoalLoot = function(k)
    if k == "Whole" then return {} end
    if k == "Whole: East" then return { { id = 1, boss = "Al" } } end
    if k == "Whole: West" then return {} end
    return { { id = 1, boss = "Al" }, { id = 2, boss = "Bo" }, { id = 95, name = "Unseen", boss = "Cy" } } end
local mine = 0
ns.MyGoals = function(key) mine = mine + 1; return { key = key, xp = false, items = { [3] = 1 }, list = {} } end -- Draft Pick's own list
ns.GoalsInUse = function(key) return { key = key, xp = true, quests = false, items = { [1] = 2 } } end -- the source picked
ns.ChoiceDropDown = function() return CreateFrame("Frame") end
LOAD_FILES({ "GoalsComm.lua", "GroupGoals.lua", "GroupWindow.lua" }, ns)
local function Rows(key, atLeast, show)
    local rows, silent, xp, quests = ns.GroupGoals(key or "Keep", atLeast or 2, show or 4)
    local t = {}
    for i, r in ipairs(rows) do
        local who = {}
        for n, p in ipairs(r.who) do who[n] = p.name .. " T" .. p.tier end
        t[i] = r.id .. " T" .. r.best .. " [" .. table.concat(who, ", ") .. "] " .. r.source
    end
    return table.concat(t, " | "), silent, xp, quests
end
local function Names(list) local t = {}; for i, p in ipairs(list) do t[i] = p.name .. "/" .. (p.class or "?") end return table.concat(t, ",") end
local function Is(name, got, want) EXPECT(name, got == want, got) end
FIRE("GROUP_ROSTER_UPDATE")
sent = {}

Is("1.1 before anyone answers: yours, from the source you picked", (Rows()), "1 T2 [You T2] Al")
ns.ShowGroupGoals()
Is("1.2 opening it asks the group for the auto dungeon, once", table.concat(sent, " "), "PARTY Q;Keep")
ns.OnGoalsChanged(function() end); ns.GoalsChanged()
EXPECT("1.3 redrawing doesn't ask again", #sent == 1)
FIRE("CHAT_MSG_ADDON", "DraftPick", "G;;Keep;x;1;1;1,2", "PARTY", "Bob-Realm")
FIRE("CHAT_MSG_ADDON", "DraftPick", "G;;Keep;q;1;1;2,95", "PARTY", "Cat-Realm")
FIRE("CHAT_MSG_ADDON", "DraftPick", "T;;Keep;2:1,95:4", "PARTY", "Cat-Realm")
FIRE("CHAT_MSG_ADDON", "GoalGetter", "G;1;Keep;x;1;1;1:1", "PARTY", "Dan-Realm")
local rows, silent, xp, quests = Rows()
Is("2.1 highest tier first, keenest person first, an old Draft Pick's plain want counts as an MS upgrade", rows,
    "2 T1 [Cat T1, Bob T2] Bo | 1 T2 [You T2, Bob T2] Al")
Is("2.2 a lower limit adds rows", (Rows("Keep", 4)), rows .. " | 95 T4 [Cat T4] Cy")
Is("2.3 people below the second limit aren't named", (Rows("Keep", 4, 1)), "2 T1 [Cat T1] Bo | 1 T2 [] Al | 95 T4 [] Cy")
Is("2.4 who's after XP and quests, with their class", Names(xp) .. " " .. Names(quests), "You/ROGUE,Bob/ROGUE Cat/MAGE")
Is("2.5 who hasn't shared: Goal Getter's messages don't count", Names(silent), "Dan/ROGUE")
Is("2.6 a whole dungeon names the wing", (Rows("Whole")), "1 T2 [You T2] Al (East)")
ns.ShowGroupGoals("Other")
Is("2.7 another dungeon has its own request", sent[#sent], "PARTY Q;Other")
EXPECT("2.8 /draft group closes it when it's open", DraftPickGroupGoals:IsShown() and (ns.ToggleGroupGoals() or true) and not DraftPickGroupGoals:IsShown())
auto = nil
Is("2.9 several dungeons ticked on the board: auto is the first one known", ns.AutoGoalDungeon(), "Crypt")
local fills, Fill = 0, ns.GroupGoals
ns.GroupGoals = function(...) fills = fills + 1; return Fill(...) end
local function Auto() for _, t in pairs(texts) do if t:find("^Auto: ") then return t end end end
TICK(); auto = "Keep"; now = now + 60; ns.ShowGroupGoals(); sent, auto = {}, "Crypt"; TICK()
Is("2.10 open on Auto, it follows a new listing or pick on the board and asks for that dungeon", table.concat(sent, " ") .. ", " .. tostring(Auto()), "PARTY Q;Crypt, Auto: Crypt")
fills = 0; TICK(); TICK(); EXPECT("2.11 and is left alone while that stays the same", fills == 0 and #ticks == 1, fills .. " " .. #ticks)
ns.ShowGroupGoals("Other"); auto, fills = "Keep", 0; TICK(); EXPECT("2.12 a dungeon you picked in it stays", fills == 0, fills)
ns.ToggleGroupGoals(); ns.ToggleGroupGoals(); TICK(); EXPECT("2.13 closed and opened again: still one look a second", #ticks == 1, #ticks)
ns.GroupGoals = function() error("broken") end; auto = "Other"; for _, fn in ipairs(ticks) do ticks = {}; pcall(fn) end
EXPECT("2.19 a drawing that breaks doesn't end it", #ticks == 1, #ticks); ns.GroupGoals = Fill
ns.ToggleGroupGoals(); TICK(); EXPECT("2.14 closed: none", #ticks == 0, #ticks)
ns.GroupGoals = Fill
local kept, Dungeon = "Keep", ns.GoalDungeon -- the real one keeps its answer for the rest of the frame
ns.GoalDungeon, ns.ForgetGoalDungeon = function() return kept end, function() kept = auto end
sent, auto, now = {}, "Crypt", now + 60
for _ = 1, 3 do FIRE("LFG_LIST_ACTIVE_ENTRY_UPDATE"); now = now + 5 end
Is("2.15 your group is listed for another dungeon: it gets your goals for it, once", table.concat(sent, " "), "PARTY G;;Crypt;x;1;1;1")
grouped = false; FIRE("GROUP_ROSTER_UPDATE"); kept, sent = nil, {} -- alone, your group's listing doesn't count
grouped = true; FIRE("GROUP_ROSTER_UPDATE")
Is("2.16 you join one: it gets them, also when the dungeon was looked up just before", table.concat(sent, " "), "PARTY G;;Crypt;x;1;1;1 PARTY Q;Crypt")
now = now + 60; ns.ForgetGoalDungeon(); ns.GoalsChanged() -- this group has them
grouped, auto = false, nil; FIRE("GROUP_ROSTER_UPDATE"); kept, sent, now = nil, {}, now + 60
grouped = true; FIRE("GROUP_ROSTER_UPDATE"); auto = "Crypt"; ns.ForgetGoalDungeon(); ns.GoalsChanged()
Is("2.17 a second group for the same dungeon gets them too, once you're in it", table.concat(sent, " "), "PARTY G;;Crypt;x;1;1;1")
sent, now = {}, now + 60; auto = "Keep"; ns.ForgetGoalDungeon(); for _ = 1, 2 do (ns.ShareGoals or type)(1) end
Is("2.18 a dungeon picked on your board: it gets your goals for that one, once", table.concat(sent, " "), "PARTY G;;Keep;x;1;1;1")
ns.GoalDungeon, auto = Dungeon, nil
sent, grouped = {}, false
now = now + 60; FIRE("GROUP_ROSTER_UPDATE"); ns.ShowGroupGoals("Keep")
EXPECT("3.1 alone: nothing is sent, only your goals", #sent == 0 and (Rows()) == "1 T2 [You T2] Al", (Rows()))
EXPECT("3.2 Draft Pick's own list is never worked out for it: the loot lists say who drops what", mine == 0, mine)
ns.IsDemo = function() return true end
ns.MyGoals = function() return { list = { { id = 1, boss = "Tour Boss" } } } end
ns.DemoBlocks = function() return true end
ns.DemoGroupGoals = function() return { { name = "Demo Rogue", goals = { xp = true, items = { [1] = 1 } } }, { name = "Demo Hunter" } } end
rows, silent = Rows()
Is("4.1 the tour: its made-up group and loot", rows .. " " .. silent[1].name, "1 T1 [Demo Rogue T1, You T2] Tour Boss Demo Hunter")
grouped = true; now = now + 60; ns.ShowGroupGoals("Keep")
EXPECT("4.2 and nothing sent", #sent == 0)
ns.HideGroupGoals()
EXPECT("4.3 the next step closes it", not DraftPickGroupGoals:IsShown())
