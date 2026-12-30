-- Wishlist drops (Drops.lua, DropWindow.lua): what shows for your items and a party member's, auto Need and
-- when it holds back, the game's bind question, telling the group why, and congratulations.

IsInRaid = function() return false end
GetNumSubgroupMembers = function() return 1 end
UnitName = function() return "Bob" end
LOOT_ROLL_WON = "%s won: %s"
RAID_CLASS_COLORS = {}
DraftPickDB, DraftPickCharDB = { features = {} }, {}
for _, e in ipairs({ "START_LOOT_ROLL", "CANCEL_LOOT_ROLL", "CANCEL_ALL_LOOT_ROLLS", "CONFIRM_LOOT_ROLL", "LOOT_OPENED", "LOOT_HISTORY_UPDATE_DROP", "CHAT_MSG_LOOT" }) do KNOWN_EVENTS[e] = true end

local ROLLED, SAID, TOLD, PRINTED = {}, {}, {}, {}
RollOnLoot = function(id, kind) ROLLED[#ROLLED + 1] = id .. ":" .. kind end
SendChatMessage = function(text, channel, _, to) SAID[#SAID + 1] = channel .. ":" .. (to or "") .. ":" .. text end
local BOP = false
GetLootRollItemLink = function(id) return "item:" .. id end
GetLootRollItemInfo = function(id) return "tex", "Thing", 1, 3, BOP, true, true end

local MINE, BOBS, RELATION, DEMO = { [1] = 1, [2] = 2, [3] = 5 }, { items = {} }, "party", false
local ns = setmetatable({}, { __index = function(_, k) if not k:match("^Show") and not k:match("^DemoDrops") then return function() end end end })
ns.WISH_OPTIONS = {}
ns.Readable = function() return true end
ns.CurrentDungeonKey = function() return "WC" end
ns.FullName = function(n) return n and (n:match("^[^-]+") .. "-Realm") end
ns.GroupNames = function() return { ["Bob-Realm"] = true } end
ns.KnownGoals = function(n) return n == "Bob-Realm" and BOBS or nil end
ns.DropTier = function(link) local id = tonumber(link:match("%d+")); return MINE[id] or 5, "x", id, id ~= 9 end
ns.UnitRelation = function() return RELATION end
ns.TellGroup = function(t) TOLD[#TOLD + 1] = t end
ns.ItemFacts = function(id) return { link = "[" .. id .. "]" } end
ns.TIERS = { { text = "MS BiS" }, { text = "MS upgrade" }, { text = "OS BiS" }, { text = "OS upgrade" }, { text = "x" }, { text = "y" } }
ns.Tier = function(t) return ns.TIERS[t] end
ns.TierText = function(t) return ns.TIERS[t].text end
ns.FormatPattern = function(fmt) return fmt and "^" .. fmt:gsub("%%s", "(.+)") .. "$" end
ns.Feature = function(k) return DraftPickDB.features[k] == true end
ns.IsDemo = function() return DEMO end
ns.DemoBlocks = function() return DEMO end
ns.Print = function(m) PRINTED[#PRINTED + 1] = m end
LOAD_FILES({ "Actions.lua", "Drops.lua", "DropWindow.lua" }, ns)

local shown, banners, wins = {}, {}, {}
local show, ban, win = ns.ShowDrop, ns.ShowDropBanner, ns.ShowGrats
ns.ShowDrop = function(r) shown[#shown + 1] = r; show(r) end
ns.ShowDropBanner = function(link, text, mine, main) banners[#banners + 1] = (mine and "mine " or "party ") .. link .. " " .. text; ban(link, text, mine, main) end
ns.ShowGrats = function(w) wins[#wins + 1] = w; win(w) end
local function Reset() shown, banners, wins, ROLLED, SAID, TOLD, PRINTED = {}, {}, {}, {}, {}, {}, {}; NOW = (NOW or 100) + 1000; FIRE("CANCEL_ALL_LOOT_ROLLS") end

FIRE("START_LOOT_ROLL", 2, 60000); RUN_TIMERS()
EXPECT("1.1 an item on your list opens the window", #shown == 1 and shown[1].tier == 2 and #banners == 0)
EXPECT("1.2 and rolls nothing by itself", #ROLLED == 0)
ns.Roll(shown[1], 2)
EXPECT("1.3 a click rolls once", table.concat(ROLLED, " ") == "2:2", table.concat(ROLLED, " "))
Reset(); FIRE("START_LOOT_ROLL", 3, 60000); RUN_TIMERS()
EXPECT("1.4 an item nobody wants shows nothing", #shown == 0 and #banners == 0)
Reset(); BOBS.items = { [3] = true }; FIRE("START_LOOT_ROLL", 3, 60000); RUN_TIMERS()
EXPECT("1.5 a party member's item: the banner", #shown == 0 and banners[1] == "party item:3 Bob (MS upgrade)", banners[1])
Reset(); DraftPickDB.dropWindow = "mine"; FIRE("START_LOOT_ROLL", 3, 60000); RUN_TIMERS()
EXPECT("1.6 only for me: no party banner", #banners == 0)
Reset(); DraftPickDB.dropWindow = "off"; FIRE("START_LOOT_ROLL", 1, 60000); RUN_TIMERS()
EXPECT("1.7 off: nothing", #shown == 0)
DraftPickDB.dropWindow = nil

-- 2 Auto Need
Reset(); BOBS.items = {}; FIRE("START_LOOT_ROLL", 1, 60000); RUN_TIMERS()
EXPECT("2.1 off by default: an MS BiS item isn't rolled", #ROLLED == 0 and #shown == 1)
DraftPickDB.features.autoneed = true
Reset(); FIRE("START_LOOT_ROLL", 1, 60000)
EXPECT("2.2 on: nothing rolled at once", #ROLLED == 0 and shown[1].auto ~= nil)
RUN_TIMERS()
EXPECT("2.3 rolled Need once after the countdown", table.concat(ROLLED, " ") == "1:1", table.concat(ROLLED, " "))
Reset(); FIRE("START_LOOT_ROLL", 1, 60000); shown[1].auto = nil; RUN_TIMERS()
EXPECT("2.4 Stop: nothing rolled", #ROLLED == 0)
Reset(); FIRE("START_LOOT_ROLL", 1, 60000); FIRE("CANCEL_LOOT_ROLL", 1); RUN_TIMERS()
EXPECT("2.5 decided in the game's own window meanwhile: nothing rolled", #ROLLED == 0)
Reset(); FIRE("START_LOOT_ROLL", 2, 60000); RUN_TIMERS()
EXPECT("2.6 an MS upgrade is never auto rolled", #ROLLED == 0)
Reset(); MINE[9] = 1; FIRE("START_LOOT_ROLL", 9, 60000); RUN_TIMERS()
EXPECT("2.7 nor an item that isn't on the dungeon's list", #ROLLED == 0 and #shown == 1)
Reset(); BOP = true; LeaPlusDB = { NoConfirmLoot = "On" }; FIRE("START_LOOT_ROLL", 1, 60000); RUN_TIMERS()
EXPECT("2.8 another addon answers bind questions: held back, and says so", #ROLLED == 0 and shown[1].note ~= nil)
LeaPlusDB = nil
local confirmed = 0
ConfirmLootRoll = function() confirmed = confirmed + 1 end
Reset(); FIRE("START_LOOT_ROLL", 1, 60000); RUN_TIMERS(); FIRE("CONFIRM_LOOT_ROLL", 1, 1); RUN_TIMERS()
EXPECT("2.9 the bind question is left for you", confirmed == 0 and #ROLLED == 1 and shown[1].note ~= nil and #PRINTED == 1)
BOP = false
Reset(); ns.SetAutoNeedTier(2); FIRE("START_LOOT_ROLL", 2, 60000); RUN_TIMERS()
EXPECT("2.10 minimum MS upgrade: an MS upgrade is rolled", table.concat(ROLLED, " ") == "2:1" and DraftPickDB.features.autoneed == nil, table.concat(ROLLED, " "))
Reset(); FIRE("START_LOOT_ROLL", 1, 60000); RUN_TIMERS()
EXPECT("2.11 and MS BiS still", table.concat(ROLLED, " ") == "1:1")
Reset(); MINE[4] = 4; FIRE("START_LOOT_ROLL", 4, 60000); RUN_TIMERS()
EXPECT("2.12 below the minimum: yours to roll", #ROLLED == 0 and #shown == 1)
Reset(); BOBS.items = { [2] = 1 }; FIRE("START_LOOT_ROLL", 2, 60000); RUN_TIMERS()
EXPECT("2.13 a party member has it at a higher tier: held back", #ROLLED == 0 and shown[1].note:find("Bob wants it more"))
BOBS.items = {}; ns.SetAutoNeedTier(0)
Reset(); FIRE("START_LOOT_ROLL", 1, 60000); RUN_TIMERS()
EXPECT("2.14 Off: nothing rolled", #ROLLED == 0)
DraftPickDB.features.autogreed = true
Reset(); FIRE("START_LOOT_ROLL", 3, 60000)
EXPECT("2.15 Greed on: a Don't care item opens the window with a countdown", #shown == 1 and shown[1].auto ~= nil and #ROLLED == 0)
RUN_TIMERS()
EXPECT("2.16 and rolls Greed once", table.concat(ROLLED, " ") == "3:2", table.concat(ROLLED, " "))
Reset(); FIRE("START_LOOT_ROLL", 3, 60000); shown[1].auto = nil; RUN_TIMERS()
EXPECT("2.17 Stop: nothing rolled", #ROLLED == 0)
Reset(); FIRE("START_LOOT_ROLL", 1, 60000); FIRE("START_LOOT_ROLL", 4, 60000); RUN_TIMERS()
EXPECT("2.18 wishlist items are never Greeded", #ROLLED == 0)
local drop = ns.DropTier
ns.DropTier = function(_, _) return 5, "loading", 3 end
Reset(); FIRE("START_LOOT_ROLL", 3, 60000); RUN_TIMERS()
EXPECT("2.19 an item that never loaded isn't Greeded", #ROLLED == 0)
ns.DropTier = drop
Reset(); BOBS.items = { [3] = 1 }; FIRE("START_LOOT_ROLL", 3, 60000); RUN_TIMERS()
EXPECT("2.20 a party member's item: the banner and your Greed", banners[1] ~= nil and table.concat(ROLLED, " ") == "3:2")
Reset(); BOP, confirmed = true, 0; FIRE("START_LOOT_ROLL", 3, 60000); RUN_TIMERS(); FIRE("CONFIRM_LOOT_ROLL", 3, 2); RUN_TIMERS()
EXPECT("2.21 Greed: the bind question is left for you", confirmed == 0 and #ROLLED == 1 and #PRINTED == 1)
BOBS.items, MINE[4], DraftPickDB.features.autogreed, DraftPickDB.autoNeedTier, BOP = {}, nil, nil, nil, false

-- 3 Telling the group why
Reset(); FIRE("START_LOOT_ROLL", 2, 60000); ns.Roll(shown[1], 1)
EXPECT("3.1 not told by default", #TOLD == 0)
DraftPickDB.rollReason = "tell"
Reset(); FIRE("START_LOOT_ROLL", 2, 60000); ns.Roll(shown[1], 1); ns.Roll(shown[1], 1)
EXPECT("3.2 told once", table.concat(TOLD, " ") == "R;2;2", table.concat(TOLD, " "))
ns.RollReason("Bob-Realm", "7;1"); ns.RollReason("Bob-Realm", "7;9"); ns.RollReason("Bob-Realm", "junk")
EXPECT("3.3 a reason from the group is printed, junk isn't", #PRINTED == 1 and PRINTED[1]:find("Bob rolled Need on %[7%]: MS BiS"), PRINTED[1])

-- 4 Congratulations
Reset(); BOBS.items = { [4] = 1 }
local info = { itemHyperlink = "item:4", winner = { playerName = "Bob", isSelf = false } }
C_LootHistory = { GetSortedInfoForDrop = function() return info end }
FIRE("LOOT_HISTORY_UPDATE_DROP", 1, 1); FIRE("CHAT_MSG_LOOT", "Bob won: item:4")
EXPECT("4.1 a party member wins from their list: asked once", #wins == 1, #wins)
EXPECT("4.2 nothing said without a click", #SAID == 0)
ns.Congratulate("Bob-Realm", "item:4", "PARTY"); ns.Congratulate("Bob-Realm", "item:4", "WHISPER")
EXPECT("4.3 one message per click", #SAID == 2 and SAID[1] == "PARTY::Grats on item:4, Bob!" and SAID[2] == "WHISPER:Bob-Realm:Grats on item:4, Bob!", SAID[1])
Reset(); RELATION = "friend"; ns.LootWon("Bob", "item:4")
EXPECT("4.4 friends: not asked", #wins == 0)
Reset(); RELATION = "party"; ns.LootWon("Bob", "item:5"); ns.LootWon("Stranger", "item:4")
EXPECT("4.5 not on their list, or not known: not asked", #wins == 0)

-- 5 The demo
Reset(); DEMO = true; FIRE("START_LOOT_ROLL", 1, 60000)
EXPECT("5.1 real rolls don't show in the tour", #shown == 0)
ns.DemoDrops("[Ring]", 1, "[Cape]", 2, "Demo Rogue-Realm")
ns.Roll(shown[1], 1); ns.Congratulate("Demo Rogue", "x", "PARTY")
EXPECT("5.2 the tour's window rolls and says nothing", #shown == 1 and #ROLLED == 0 and #SAID == 0)
ns.DemoDropsEnd()

-- The tour starting while an auto roll counts down: nothing is rolled or said in it, and the countdown goes on after.
DraftPickDB.features.autoneed = true
DEMO = false; Reset(); FIRE("START_LOOT_ROLL", 1, 60000)
local waits, after = 0, C_Timer.After
C_Timer.After = function(s, fn) if DEMO then waits = waits + 1; if waits == 5 then DEMO = false end end after(s, fn) end
DEMO = true; local held = shown[1] and shown[1].auto
RUN_TIMERS()
EXPECT("9 an auto roll waits out the tour, then rolls once", held ~= nil and waits >= 5 and table.concat(ROLLED, " ") == "1:1" and shown[1].autoRolled == true, waits .. " " .. table.concat(ROLLED, " "))
C_Timer.After, DEMO, DraftPickDB.features.autoneed = after, false, nil
