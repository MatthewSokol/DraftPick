-- Where goals come from for ranking and sharing (GoalSources.lua): Goal Getter, Forever Leveling BiS or our own.
DraftPickDB, DraftPickCharDB = {}, {}
KNOWN_EVENTS.PLAYER_REGEN_ENABLED, KNOWN_EVENTS.CHAT_MSG_ADDON = true, true
local logged, listeners, said, changes, demo = {}, {}, {}, 0, false
local ns = setmetatable({}, { __index = function() return function() end end })
local own = { key = "Keep", xp = true, quests = false, items = { [1] = 1 } }
local mine = 0 -- how often our own are worked out
ns.MyGoals = function(key) mine = mine + 1; return key and own or nil end
ns.GoalKey = function(n) return n == "Keep Alias" and "Keep" or n end
ns.GoalKeyId = function(n) return n:lower() end
ns.IsDemo = function() return demo end
ns.Log = function(_, m) logged[#logged + 1] = m end
ns.Print = function(m) said[#said + 1] = m end
ns.OnGoalsChanged = function(fn) listeners[#listeners + 1] = fn end
ns.GoalsChanged = function() changes = changes + 1; for _, fn in ipairs(listeners) do fn() end end
C_AddOns = { GetAddOnInfo = function(n) return n, n, "", false, n == "GoalGetter" and "DISABLED" or "MISSING" end }
ns.Feature = function() return true end
ns.GoalDungeon = function() return "Keep" end
ns.Competition = function() return 99 end
ns.TierWeight = function(t) return t == 1 and 1 or 0.5 end
ns.KnownGoals = function() return { items = { [5] = 1 } } end
LOAD_FILES({ "GoalSources.lua", "GoalsUse.lua" }, ns)
local function Rivalry() return ns.Competition({ relation = "self" }, { name = "Bob" }) end
local function Items(key)
    local g, t = ns.GoalsInUse(key or "Keep"), {}
    if not g then return "nil" end
    for id, tier in pairs(g.items) do t[#t + 1] = id .. ":" .. tostring(tier) end
    table.sort(t)
    return table.concat(t, " ")
end
local function Texts() local t = {}; for _, c in ipairs(ns.GoalSourceChoices()) do t[#t + 1] = c.text .. (c.disabled and "-" or "") end return table.concat(t, ", ") end
local function Is(name, got, want) EXPECT(name, got == want, got) end

Is("1.1 no other addon: our own goals", ns.GoalSource() .. " " .. Items(), "own 1:1")
Is("1.2 the dropdown says what's missing", Texts(), "Auto: Draft Pick's legacy goals, Goal Getter (not ready)-, Forever Leveling BiS (not installed)-, Draft Pick's legacy goals")
ns.SetGoalSource("flb")
EXPECT("1.3 one that isn't there can't be picked", DraftPickDB.goalSource == nil and #said == 1)

local where = { [5] = { { type = "drop", zone = "Keep Alias" } }, [6] = { { type = "boe", zone = "Keep: East" } }, [7] = { { type = "quest", zone = "Keep" } },
    [8] = { { type = "drop", zone = "Keepsake" } }, [9] = { { type = "vendor" }, { type = "drop", zone = "Abbey" } } }
local wish, reads, onWish = { { id = 5 }, { id = 6 }, { id = 7 }, { id = 8 }, { id = 9 }, { id = 10 } }, 0, nil
Is("1.4 our own list and theirs have nothing in common", Rivalry(), 0)
ForeverLevelingBiS_API = { version = 6, GetWishList = function() reads = reads + 1; return wish end, GetSources = function(id) return where[id] end,
    OnWishListChanged = function(fn) onWish = fn end }
FIRE("PLAYER_LOGIN")
Is("2.1 with it installed, ours stay the default for now", ns.GoalSource(), "own")
onWish()
EXPECT("2.2 its changes don't matter while it isn't used", changes == 0)
ns.SetGoalSource("flb")
Is("2.3 picked: its starred drops here, whole dungeon and wings", Items(), "5:2 6:2")
Is("2.3b the ranking counts it: an item both want", Rivalry(), 0.75)
Is("2.4 a wing has what the whole dungeon drops too", Items("Abbey: North"), "9:2")
Is("2.5 its own wing, not the other", Items("Keep: West"), "5:2")
where[30], where[31], where[32] = { { type = "drop", zone = "Blackrock Spire: Upper" } }, { { type = "drop", zone = "Stratholme: Live" } }, { { type = "drop", zone = "Blackrock Spire" } }
for id = 30, 32 do wish[#wish + 1] = { id = id } end
ns.GoalsChanged()
Is("2.5b wings the two name differently", table.concat({ Items("Upper Blackrock Spire"), Items("Lower Blackrock Spire"), Items("Blackrock Spire"), Items("Stratholme: Living") }, " | "),
    "30:2 32:2 | 32:2 | 30:2 32:2 | 31:2")
local g = ns.GoalsInUse("Keep")
EXPECT("2.6 XP and quests stay ours", g.xp == true and g.quests == false and g.key == "Keep")
local before = reads; ns.GoalsInUse("Keep")
EXPECT("2.7 asked again: not read again", reads == before and ns.GoalsInUse("Keep") == g)
wish = { { id = 5 } }; onWish()
Is("2.8 its list changed", Items(), "5:2")
wish = nil; ns.GoalsChanged()
Is("2.9 it can't say yet: not known, not empty", Items(), "nil")
EXPECT("2.10 the Goals tab says where they come from", ns.GoalsStatus():find("Forever Leveling BiS") ~= nil)
demo = true; Is("2.11 the demo tour keeps its made-up goals", Items(), "1:1"); demo = false
ForeverLevelingBiS_API.GetWishList = function() error("changed") end; ns.GoalsChanged()
Is("2.12 it fails: ours, said once", Items() .. Items("Abbey") .. #logged, "1:11:11")
ForeverLevelingBiS_API.version = 5
local key, missing = ns.GoalSource()
EXPECT("2.13 too old: back to auto, naming your pick", key == "own" and missing == "Forever Leveling BiS" and ns.GoalSourceText() == "Auto: Draft Pick's legacy goals")
ForeverLevelingBiS_API.version = 6

DraftPickDB.goalSource = nil
local theirs = { xp = false, quests = true, items = { [20] = 3, [21] = 9, x = 1 } }
GoalGetterAPI = { version = 1, GetGoals = function(k) return k == "Keep" and theirs or nil end }
ns.GoalsChanged()
Is("3.1 Goal Getter shares goals: the default, over the other", ns.GoalSource() .. " " .. Items(), "gg 20:3")
g = ns.GoalsInUse("Keep")
EXPECT("3.2 with its XP and quests, and its table left alone", g.xp == false and g.quests == true and theirs.items[21] == 9)
Is("3.3 nil: it can't say", Items("Abbey"), "nil")
ns.SetGoalSource("own")
Is("3.4 your pick wins", ns.GoalSource() .. " " .. Items() .. " " .. ns.GoalSourceText(), "own 1:1 Draft Pick's legacy goals")
local asks, stamp = 0, 1
GoalGetterAPI.GetGoals = function(k) asks = asks + 1; return k == "Keep" and theirs or nil end
ns.LootStamp = function() return stamp end
ns.SetGoalSource("auto"); mine = 0
Is("3.5 with Goal Getter in use ours aren't worked out, also when it can't say", Items() .. " " .. Items("Abbey") .. " " .. mine, "20:3 nil 0")
ns.GoalsInUse("Keep"); stamp = 2; ns.GoalsInUse("Keep"); ns.GoalsInUse("Keep")
Is("3.6 it's asked again when a loot addon's data comes in, once", asks, 3)
GoalGetterAPI.GetGoals = function() error("changed") end; ns.GoalsChanged(); logged, mine = {}, 0
local broke = Items() .. " " .. Items("Abbey") .. " " .. #logged
GoalGetterAPI.GetGoals = function() return theirs end; ns.GoalsChanged()
Is("3.7 it breaks: ours, said once; when it works again, only its own", broke .. " " .. Items() .. " " .. mine, "1:1 1:1 1 20:3 2")
local had, GG = Items(), GoalGetterAPI; GoalGetterAPI = nil
Is("3.8 it goes away without a word: ours at once", had .. " " .. Items(), "20:3 1:1"); GoalGetterAPI = GG

-- 4 In a fight goals stay as they were, for the list on screen and for the group; what changed counts after it.
local fight, sent = false, {}
NOW = 100
InCombatLockdown = function() return fight end
IsInGroup, IsInRaid, GetNumSubgroupMembers = function() return true end, function() return false end, function() return 1 end
UnitClass = function() return "Mage", "MAGE" end
C_ChatInfo = { SendAddonMessage = function(_, text) sent[#sent + 1] = text end }
ns.UnitFull = function(unit) return unit == "player" and "Me" or "Bob" end
ns.FullName, ns.Readable = function(n) return n end, function() return true end
ns.CurrentDungeonKey = function() return "Keep" end
ns.Tier = function(t) return { text = "T" .. t } end
LOAD_FILES({ "GoalsComm.lua", "GoalsFrame.lua" }, ns)
local function Goals(items, list) own = { key = "Keep", xp = true, items = items, list = list }; ns.GoalsChanged() end
local function Ask(key) FIRE("CHAT_MSG_ADDON", "DraftPick", "Q;" .. key, "PARTY", "Bob") end
local function Sent() local t = table.concat(sent, " "); sent, NOW = {}, NOW + 10; return t end
local function Shown() local t = {}; for i = 2, 4 do t[i - 1] = DraftPickWants.lines[i]:GetText() end return table.concat(t, " ") end
ns.SetGoalSource("own"); Goals({ [1] = 1 }); FIRE("GROUP_ROSTER_UPDATE"); Sent(); RUN_TIMERS(); Sent()
fight, mine = true, 0
Goals({ [1] = 1, [2] = 2 }); Goals({ [1] = 1, [2] = 2 })
Is("4.1 what changes in a fight isn't worked out in it, whoever shows it, nor sent", mine .. Sent() .. " " .. Shown(), "0 item 1 - you (T1)  ")
Ask("Keep")
Is("4.2 a question in it is answered with the goals as they were", mine .. " " .. Sent(), "0 G;;Keep;x;1;1;1 T;;Keep;1:1")
fight, changes = false, 0; FIRE("PLAYER_REGEN_ENABLED"); FIRE("PLAYER_REGEN_ENABLED")
Is("4.3 after it the group and the list get what changed, once", changes .. " " .. Sent() .. " " .. Shown(), "1 G;;Keep;x;1;1;1,2 T;;Keep;1:1 item 1 - you (T1) item 2 - you (T2) ")
fight, mine = true, 0; Ask("Abbey"); Ask("Abbey")
Is("4.4 a first question about a dungeon in a fight is still answered, then kept", mine .. " " .. #sent, "1 4"); Sent()
fight = false; Goals({}, { { id = 3, why = "loading" } }); Sent(); fight, mine = true, 0
Goals({ [3] = 2 }, { { id = 3, why = "an upgrade" } }); Goals({ [3] = 2, [4] = 2 })
Is("4.5 an item that was still loading counts as soon as it's there, later changes don't", mine .. " " .. Sent(), "1 G;;Keep;x;1;1;3")
fight = false; ns.SetGoalSource("auto"); Sent(); fight, theirs = true, { xp = true, items = { [7] = 2 } }
GoalGetterAPI.GetGoals = function() asks = asks + 1; return theirs end
asks = 0; ns.GoalsChanged(); ns.GoalsChanged(); local during = asks
fight = false; FIRE("PLAYER_REGEN_ENABLED")
Is("4.6 Goal Getter isn't asked in the fight either, but once after it", during .. " " .. asks .. " " .. Sent(), "0 1 G;;Keep;x;1;1;7")
fight, theirs = true, nil; local unknown = Items("Abbey")
theirs = { items = { [8] = 2 } }; ns.GoalsChanged(); local known = Items("Abbey")
theirs = { items = { [9] = 2 } }; ns.GoalsChanged()
Is("4.7 goals that weren't known yet count as soon as they are, what changes after that waits", unknown .. " " .. known .. " " .. Items("Abbey"), "nil 8:2 8:2")
