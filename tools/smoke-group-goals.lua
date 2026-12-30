-- The Group's goals window (GroupGoals.lua) and its request (GoalsComm.lua): what the group's Draft Picks share for
-- a dungeon you pick, whatever goals source each uses.
local now, sent, grouped = 100, {}, true
GetTime = function() return now end
C_Timer = { After = function(_, fn) fn() end }
local texts = {}
UIDropDownMenu_SetWidth, UIDropDownMenu_Initialize = function() end, function() end
UIDropDownMenu_SetText = function(dd, t) texts[dd] = t end
IsInGroup, IsInRaid = function() return grouped end, function() return false end
local party = { "Bob", "Cat", "Dan" }
GetNumSubgroupMembers = function() return grouped and #party or 0 end
UnitName = function(u) if u == "player" then return "Me" end return party[tonumber(u:match("%d"))] end
C_ChatInfo = { SendAddonMessage = function(_, text, channel) sent[#sent + 1] = channel .. " " .. text end, RegisterAddonMessagePrefix = function() end }
KNOWN_EVENTS.CHAT_MSG_ADDON, KNOWN_EVENTS.GROUP_ROSTER_UPDATE = true, true
DraftPickDB, DraftPickCharDB = {}, {}
local ns = setmetatable({}, { __index = function() return function() end end })
local changed = {}
ns.OnGoalsChanged = function(fn) changed[#changed + 1] = fn end
ns.GoalsChanged = function() for _, fn in ipairs(changed) do fn() end end
ns.Feature, ns.NeedFeature, ns.Readable = function() return true end, function() return true end, function(v) return v ~= nil end
ns.FullName = function(n) return n and (n:find("-") and n or n .. "-Realm") end
ns.GoalKey, ns.GoalKeyId = function(n) return n end, function(n) return n:lower() end
ns.GoalDungeon = function() return "Mine" end
ns.TierOrder = function(t) return t end
ns.Tier = function(t) return { text = "T" .. t } end
ns.ItemFacts = function(id) return id < 90 and { name = "Item " .. id, quality = 3 } or nil end
ns.GoalLoot = function() return { { id = 1, boss = "Al" }, { id = 2, boss = "Bo" }, { id = 95, name = "Unseen", boss = "Cy" } } end
ns.MyGoals = function(key) return { key = key, xp = false, items = { [3] = 1 }, list = {} } end -- Draft Pick's own list
ns.GoalsInUse = function(key) return { key = key, xp = true, quests = false, items = { [1] = 2 } } end -- the source picked
ns.ChoiceDropDown = function() return CreateFrame("Frame") end
ns.FirstGoalDungeon = function() return "Keep" end
LOAD_FILES({ "GoalsComm.lua", "GoalsFrame.lua", "GroupGoals.lua" }, ns)
local function Rows(key)
    local g, t = ns.GroupGoals(key or "Keep"), {}
    for i, e in ipairs(g.items) do t[i] = e.name .. "/" .. e.boss .. ": " .. table.concat(e.names, ", ") end
    return table.concat(t, " | "), g
end
local function Is(name, got, want) EXPECT(name, got == want, got) end
FIRE("GROUP_ROSTER_UPDATE")
sent = {}

Is("1.1 before anyone answers: yours, from the source you picked", (Rows()), "Item 1/Al: you (T2)")
ns.ShowGroupGoals()
Is("1.2 opening it asks the group for that dungeon, once", table.concat(sent, " "), "PARTY Q;Keep")
ns.ShowGroupGoals()
EXPECT("1.3 not again at once", #sent == 1)
FIRE("CHAT_MSG_ADDON", "DraftPick", "G;;Keep;x;1;1;1,2", "PARTY", "Bob-Realm")
FIRE("CHAT_MSG_ADDON", "DraftPick", "G;;Keep;q;1;1;2,95", "PARTY", "Cat-Realm")
FIRE("CHAT_MSG_ADDON", "DraftPick", "T;;Keep;2:1", "PARTY", "Cat-Realm")
FIRE("CHAT_MSG_ADDON", "GoalGetter", "G;1;Keep;x;1;1;1:1", "PARTY", "Dan-Realm")
local rows, g = Rows()
Is("2.1 each item with who wants it: most wanted first, and names from the loot list", rows, "Item 2/Bo: Bob, Cat (T1) | Item 1/Al: you (T2), Bob | Unseen/Cy: Cat")
Is("2.2 who's after XP and quests", table.concat(g.xp, ",") .. " " .. table.concat(g.quests, ","), "you,Bob Cat")
Is("2.3 who hasn't shared: Goal Getter's messages don't count", table.concat(g.waiting, ","), "Dan")
now = now + 4; ns.ShowGroupGoals()
EXPECT("2.4 someone missing: a look a few seconds later asks again", #sent == 2)
ns.ShowGroupGoals("Other")
Is("2.5 another dungeon has its own request", sent[3], "PARTY Q;Other")
Is("2.6 and its own goals", select(2, Rows("Other")).waiting[3] and #select(2, Rows("Other")).items, 1)
EXPECT("2.7 the window shows and keeps your pick", DraftPickGroupGoals:IsShown())
sent, grouped = {}, false
now = now + 60; FIRE("GROUP_ROSTER_UPDATE"); ns.ShowGroupGoals("Keep")
EXPECT("3.1 alone: nothing is sent, only your goals", #sent == 0 and (Rows()) == "Item 1/Al: you (T2)", (Rows()))
ns.IsDemo = function() return true end
ns.DemoBlocks = function() return true end
ns.DemoGroupGoals = function() return { ["Demo Rogue"] = { xp = true, items = { [1] = 1 } } }, { "Demo Hunter" } end
rows, g = Rows()
Is("4.1 the tour: its made-up group", rows .. " " .. g.waiting[1], "Item 1/Al: you (T2), Demo Rogue (T1) Demo Hunter")
grouped = true; now = now + 60; ns.ShowGroupGoals("Keep")
EXPECT("4.2 and nothing sent", #sent == 0)
ns.HideGroupGoals()
EXPECT("4.3 the next step closes it", not DraftPickGroupGoals:IsShown())
