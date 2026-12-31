-- Wishlists (Wishlist.lua, Goals.lua, GoalsComm.lua): six tiers per dungeon item, automatic and manual lists,
-- the source, and sharing tiers with older versions still understanding the list.

local CLASS = "DRUID"
LOCALIZED_CLASS_NAMES_MALE = { DRUID = "Druid", MAGE = "Mage" }
ITEM_CLASSES_ALLOWED, ITEM_SPELL_TRIGGER_ONUSE = "Classes: %s", "Use:"
UnitClass = function() return CLASS, CLASS end
UnitLevel = function() return 20 end
UnitName = function(u) if u == "party1" then return "Bob" end return "Me" end
UnitFactionGroup = function() return "Horde" end
IsInGroup, IsInRaid = function() return true end, function() return false end
GetNumSubgroupMembers, GetNumGroupMembers = function() return 1 end, function() return 2 end
UnitIsGroupLeader = function() return false end
IsInInstance = function() return true, "party" end
GetInstanceInfo = function() return "Deadmines" end
GetNumSkillLines = function() return 1 end
GetSkillLineInfo = function() return "Leatherworking", false end
GetInventoryItemID, GetInventoryItemLink = function() end, function() end
C_Container = { GetContainerNumSlots = function() return 0 end, GetContainerItemID = function() end }
DraftPickDB, DraftPickCharDB = {}, {}
NOW, ITEM_BIND_ON_PICKUP = 100, "Binds when picked up"

-- id = name, slot, class id, subclass id, item level, needs level, gain for main, gain for off
local I = {
  [1] = { "Best Belt", "INVTYPE_WAIST", 4, 2, 25, 18, 5 }, [2] = { "Good Belt", "INVTYPE_WAIST", 4, 2, 22, 18, 3 },
  [3] = { "Off Gloves", "INVTYPE_HAND", 4, 2, 22, 18, nil, 4 }, [4] = { "Off Gloves 2", "INVTYPE_HAND", 4, 2, 20, 18, nil, 2 },
  [5] = { "Plate Helm", "INVTYPE_HEAD", 4, 4, 25, 18, 9 }, [6] = { "Junk Boots", "INVTYPE_FEET", 4, 2, 5, 1 },
  [7] = { "Later Legs", "INVTYPE_LEGS", 4, 2, 30, 24, 8 }, [8] = { "Pattern: Vest", "", 9, 1, 20, 0 },
  [9] = { "Pattern: Robe", "", 9, 2, 20, 0 }, [10] = { "Mage Hat", "INVTYPE_HEAD", 4, 1, 25, 18 },
  [11] = { "Use Trinket", "INVTYPE_TRINKET", 4, 0, 25, 18 }, [12] = { "Other Belt", "INVTYPE_WAIST", 4, 2, 24, 18, 4 },
}
ITEM_LINES[10], ITEM_LINES[11] = { "Classes: Mage" }, { "Use: Do a thing." }
C_Item = {
  GetItemInfo = function(id)
    id = tonumber(id) or tonumber(tostring(id):match("item:(%d+)"))
    local i = I[id]; if not i then C_Item.RequestLoadItemDataByID(id) return end -- the game's own look asks the server too
    return i[1], "item:" .. id, 3, i[5], i[6], nil, nil, nil, i[2], 1, nil, i[3], i[4]
  end,
  GetItemInfoInstant = function(id) local i = I[id]; if i then return id, "x", i[3] == 9 and (i[4] == 1 and "Leatherworking" or "Tailoring") or "Armor", i[2], nil, i[3] end end,
  GetItemStats = function() return {} end, RequestLoadItemDataByID = function() end,
  IsItemDataCachedByID = function(id) return I[id] ~= nil end,
}
local function Loot(...) local out = {}; for _, id in ipairs({ ... }) do out[#out + 1] = { id, I[id][1], nil, 3 } end return out end
ForeverDungeonJournal_NS = { DB = {
  ["The Deadmines"] = { level = "17-24", bosses = { { name = "Boss", loot = Loot(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11) } } },
  ["Wailing Caverns"] = { level = "17-24", bosses = { { name = "Boss", loot = Loot(12) } } },
} }
ForeverLevelingBiS_API = { version = 5, UPGRADE_GAIN = 0.05,
  GetSpecLines = function() return { { label = "Balance", spec = "balance" }, { label = "Feral", spec = "feral" } } end,
  GetGain = function(link, line) local i = I[tonumber(link:match("item:(%d+)"))]; return i and i[6 + line] end }

local SENT = {}
C_ChatInfo = { SendAddonMessage = function(_, text, channel) SENT[#SENT + 1] = text end, RegisterAddonMessagePrefix = function() end }
local function NewNS()
  return setmetatable({ Readable = function() return true end, DemoBlocks = function() return false end, Log = function() end, Print = function(m) print("  " .. m) end,
    Me = function() return { class = CLASS, level = 20, kind = "caster", roles = { "HEALER" } } end,
    FullName = function(n) return n and (n:match("^[^-]+") .. "-Realm") end, UnitFull = function(u) return UnitName(u) .. "-Realm" end, IsBlocked = function() return false end,
    LevelFits = function() return true end, OnFeature = function() end, SearchedDungeons = function() return {} end,
    Duplicate = function() return 0 end }, { __index = function(_, k) if k:match("^Refresh") then return function() end end end })
end
KNOWN_EVENTS.CHAT_MSG_ADDON, KNOWN_EVENTS.PLAYER_EQUIPMENT_CHANGED, KNOWN_EVENTS.CHAT_MSG_LOOT = true, true, true
-- What an older Draft Pick's dropdowns saved.
local function Setters(ns)
    function ns.SetWishDefault(m) DraftPickDB.wishDefault = m ~= "all" and m or nil; ns.GoalsChanged(true) end
    function ns.SetOffSpec(v) DraftPickCharDB.offSpec = v ~= "auto" and v or nil; ns.WishStale() end
end
local ns = LOAD_FILES({ "Data.lua", "Advanced.lua", "Items.lua", "GoalData.lua", "LootSources.lua", "Spec.lua", "Wishlist.lua", "Goals.lua", "GoalSources.lua", "GoalsComm.lua", "GoalsUse.lua" }, NewNS()); Setters(ns)

local KEY = "The Deadmines"
local function Tiers() local t = {}; for _, i in ipairs(ns.MyGoals(KEY).list) do t[i.id] = i.tier end return t end
local function Is(name, got, want)
  local bad = {}
  for id, w in pairs(want) do if got[id] ~= w then bad[#bad + 1] = I[id][1] .. "=" .. tostring(got[id]) .. " want " .. w end end
  EXPECT(name, #bad == 0, table.concat(bad, ", "))
end

EXPECT("1.1 goals are on for everyone", ns.Feature("goals") == true)
Is("1.2 before the slots are ranked, upgrades are upgrades", Tiers(), { [1] = 2, [2] = 2, [3] = 4 })
RUN_TIMERS()
Is("1.3 the automatic tiers", Tiers(), { [1] = 1, [2] = 2, [3] = 3, [4] = 4, [5] = 6, [6] = 5, [7] = 2, [8] = 2, [9] = 6, [10] = 6, [11] = 5 })
I[12][7] = 7; ns.WishStale(); RUN_TIMERS()
Is("1.4 a better belt in another dungeon: this one is only an upgrade", Tiers(), { [1] = 2 })
I[12][7] = 4; ns.WishStale(); RUN_TIMERS()

-- Timers at their time, between Timed(true) and Timed(false): WAIT(secs).
local After, queue = C_Timer.After, {}
local function Timed(on) C_Timer.After = on and function(secs, fn) queue[#queue + 1] = { NOW + secs, fn } end or After end
local function WAIT(secs)
  local to = NOW + secs
  while true do
    local n
    for i, t in ipairs(queue) do if t[1] <= to and (not n or t[1] < queue[n][1]) then n = i end end
    if not n then break end
    local t = table.remove(queue, n); NOW = t[1]; t[2]()
  end
  NOW = to
end
NOW = NOW + 10; RUN_TIMERS(); Timed(true)
local told = 0; ns.OnGoalsChanged(function() told = told + 1 end)
local function Drop(id) FIRE("CHAT_MSG_LOOT", "You receive loot: |Hitem:" .. id .. "::|h[x]|h") end
I[13] = { "New Belt", "INVTYPE_WAIST", 4, 2, 26, 18, 9 }; ITEM_LINES[13], SENT = { ITEM_BIND_ON_PICKUP }, {}
Drop(13); WAIT(0.5); local soon = Tiers()[13]; WAIT(20)
EXPECT("1.5 a drop none of your loot addons list is on your goals at once", soon == 1, soon)
Is("1.6 your drops are ranked with it", Tiers(), { [13] = 1, [1] = 2 })
EXPECT("1.7 and your group hears of it", table.concat(SENT, " "):find("13:1", 1, true) ~= nil, table.concat(SENT, " "))
told = 0; Drop(13); WAIT(20); EXPECT("1.8 once it's known here, it changes nothing", told == 0, told)
I[13], DraftPickDB.learned = nil, nil; ns.WishStale(); WAIT(20); Timed(false)

-- Choices saved by versions with a goals editor (up to 1.5.x), as they are on disk.
local function Saved(key, items, mode)
    DraftPickCharDB.goals = items and { [key] = { items = items } } or nil
    DraftPickCharDB.wishModes = mode and { [key] = mode } or nil
    ns.GoalsChanged(true)
end
Saved(KEY, nil, "bis")
Is("2.1 BiS only", Tiers(), { [1] = 1, [2] = 5, [3] = 3, [4] = 5, [7] = 5 })
Saved(KEY); ns.SetWishDefault("bis")
Is("2.2 the default mode applies to dungeons without their own", Tiers(), { [2] = 5 })
ns.SetWishDefault("all")
Saved(KEY, { [1] = 1, [2] = 2, [3] = 3, [6] = 2 }, "manual")
EXPECT("2.3 a list saved by hand is still read", (ns.WishMode(KEY)) == "manual")
Is("2.4 with its picks", Tiers(), { [1] = 1, [2] = 2, [3] = 3, [6] = 2, [5] = 6, [11] = 5 })
I[2][7] = 50; ns.WishStale(); RUN_TIMERS()
Is("2.5 a manual list doesn't follow your gear", Tiers(), { [1] = 1, [2] = 2 })
I[2][7] = 3; ns.WishStale(); RUN_TIMERS()
DraftPickCharDB.goalSession = { [KEY] = { items = { [1] = 5 } } }; ns.GoalsChanged(true)
Is("2.6 a session pick", Tiers(), { [1] = 5 })
DraftPickCharDB.goalSession = nil; ns.GoalsChanged(true)
Is("2.7 the session ends: the saved pick is back", Tiers(), { [1] = 1 })
DraftPickCharDB.goalSeen = { [1] = true }; ns.GoalsChanged(true)
Is("2.8 an item you got drops off, also from a manual list", Tiers(), { [1] = 7 })
DraftPickCharDB.goals[KEY].items[1], DraftPickCharDB.goals[KEY].again = 2, { [1] = true }; ns.GoalsChanged(true)
Is("2.9 unless you had picked it again", Tiers(), { [1] = 2 })
DraftPickCharDB.goalSeen = nil; Saved(KEY); DraftPickDB.wishDefault = "manual"
EXPECT("2.10 manual as the old default, nothing saved for this dungeon: automatic", (ns.WishMode(KEY)) == "all")
Saved(KEY, { [6] = 2 })
EXPECT("2.10.1 with picks saved for it: those", (ns.WishMode(KEY)) == "manual")
DraftPickDB.wishDefault = nil; Saved(KEY)
DraftPickCharDB.goals = { [KEY] = { items = { [6] = true, [1] = false } } }; ns.GoalsChanged(true)
Is("2.11 ticks from before tiers still count", Tiers(), { [6] = 2, [1] = 5 })
DraftPickCharDB.goals = nil; ns.GoalsChanged(true)

-- 3 Sources
ForeverLevelingBiS_API, FLB = nil, ForeverLevelingBiS_API
ns.WishStale(); RUN_TIMERS()
EXPECT("3.1 without upgrade addons, auto is item level", (ns.WishSource()) == "ilvl")
EXPECT("3.2 item level gives tiers too", Tiers()[1] == 1 and Tiers()[5] == 6, Tiers()[1])
DraftPickDB.wishSource = "pawn"
EXPECT("3.3 a saved source that isn't there: the next one", (ns.WishSource()) == "ilvl")
DraftPickDB.wishSource = nil
ForeverLevelingBiS_API = FLB; ns.SetOffSpec("none"); RUN_TIMERS()
Is("3.4 no off spec", Tiers(), { [1] = 1, [3] = 5 })
ns.SetOffSpec("all"); RUN_TIMERS()
-- An upgrade addon that's still loading.
local Gain, asks, busy = ForeverLevelingBiS_API.GetGain, 0, 0 -- busy: until when it is
ForeverLevelingBiS_API.GetGain = function(...) asks = asks + 1; if NOW < busy then return nil, true end return Gain(...) end
local function Gear(secs) busy = NOW + secs; ns.WishStale() end
local right = { [1] = 1, [2] = 2, [3] = 3, [4] = 4, [7] = 2 }
Timed(true)
Gear(60); WAIT(120); Is("3.5 busy for a minute after new gear: asked again until it answers, then ranked", Tiers(), right)
Gear(1000); WAIT(200); asks = 0; WAIT(600); EXPECT("3.6 one that never answers isn't asked without end", asks == 0, asks)
Gear(1000); WAIT(55); Gear(5); WAIT(25); Is("3.7 a new change starts from the beginning", Tiers(), right)
told = 0; WAIT(60); EXPECT("3.8 and what was still planned before it is off", told == 0, told)
Timed(false); ForeverLevelingBiS_API.GetGain = Gain

-- 4 Sharing: off spec items only in T, which older versions skip
FIRE("GROUP_ROSTER_UPDATE")
local msgs = ns.GoalMessages("", KEY, "x", { [1] = 1, [2] = 2, [3] = 3 })
EXPECT("4.1 G holds the main spec items, as before", msgs[1] == "G;;The Deadmines;x;1;1;1,2", msgs[1])
EXPECT("4.2 T holds the tiers", msgs[2] == "T;;The Deadmines;1:1,3:3", msgs[2])
for _, m in ipairs(msgs) do FIRE("CHAT_MSG_ADDON", "DraftPick", m, "PARTY", "Bob-Realm") end
local k = ns.KnownGoals("Bob", KEY)
EXPECT("4.3 received with tiers", k and k.items[1] == 1 and k.items[2] == true and k.items[3] == 3)
local big = {}
for i = 1, 80 do big[200000 + i] = 1 end
local long = 0
for _, m in ipairs(ns.GoalMessages("Somebody-Realm", KEY, "xqo", big)) do long = math.max(long, #m) end
EXPECT("4.4 every message fits", long <= 255, long)

-- 5 Off spec is a very soft conflict
local meM, bob = { relation = "self", class = CLASS, level = 20 }, { name = "Bob", class = "DRUID", level = 20 }
local function Bob(items) for _, m in ipairs(ns.GoalMessages("", KEY, "", items)) do FIRE("CHAT_MSG_ADDON", "DraftPick", m, "PARTY", "Bob-Realm") end return ns.Competition(meM, bob) end
local ms, os = Bob({ [1] = 1 }), Bob({ [3] = 3 })
EXPECT("5 an item both want most counts far more than an off spec one", ms == 1.5 and os > 0 and os < 0.3, ms .. " " .. os)

-- 6 The demo tour swaps in its own dungeon (The Deadmines alone) and settings: your lists are never ranked with them.
LOAD_FILES({ "Demo.lua" }, ns)
I[12][7] = 7; ns.WishStale(); RUN_TIMERS()
local want = { [1] = 2, [2] = 2, [3] = 3, [4] = 4, [12] = nil }
Is("6.1 before the tour: the better belt is in another dungeon", Tiers(), want)
ns.DemoStart(); ns.WishStale(); RUN_TIMERS(); ns.DemoStop()
Is("6.2 gear changed in the tour: the same tiers right after it", Tiers(), want)
RUN_TIMERS()
Is("6.3 and once ranked again", Tiers(), want)
ns.DemoStart(); ns.SetOffSpec("none"); ns.AutoTier(3, ns.ItemFacts(3), ns.MyProfessions(), "item:3"); RUN_TIMERS(); ns.DemoStop(); RUN_TIMERS()
Is("6.4 another spec picked in the tour: yours is back", Tiers(), want)
ns.WishStale(); ns.DemoStart(); ns.SetOffSpec("none"); RUN_TIMERS(); ns.DemoStop()
Is("6.5 a ranking under way when the tour starts doesn't go on with the tour's spec", Tiers(), want)
RUN_TIMERS()
Is("6.6 and is made again after it", Tiers(), want)
ns.DemoStart(); I[1][7] = 9; ns.WishStale(); ns.DemoStop(); RUN_TIMERS()
Is("6.7 what changed in the tour counts after it", Tiers(), { [1] = 1, [2] = 2 })
ns = LOAD_FILES({ "Data.lua", "Advanced.lua", "Items.lua", "GoalData.lua", "LootSources.lua", "Spec.lua", "Wishlist.lua", "Goals.lua", "GoalSources.lua", "GoalsComm.lua", "GoalsUse.lua", "Demo.lua" }, NewNS()); Setters(ns)
ns.DemoStart(); ns.SetOffSpec("none"); ns.AutoTier(6, ns.ItemFacts(6), ns.MyProfessions(), "item:6"); ns.DemoStop(); Tiers(); RUN_TIMERS()
Is("6.8 the same when nothing was ranked before the tour", Tiers(), { [1] = 1, [3] = 3, [4] = 4 })

-- 7 AtlasLoot lists items this game doesn't have. It answers no (20), nothing (21) or yes without the item (22); 23's answer takes long.
-- Dungeon Journal lists one too (19: no).
local SAYS, asked, way, work, listed = { [19] = false, [20] = false, [22] = true }, {}, {}, 0, ns.GoalLoot
C_Timer.After = function(secs, fn) After(secs, function() NOW = NOW + secs; fn() end) end
C_Item.RequestLoadItemDataByID = function(id)
  if way[id] then return end -- one question at a time goes out for an item
  way[id], asked[id] = true, (asked[id] or 0) + 1
  if id ~= 23 then C_Timer.After(0.1, function() way[id] = nil; FIRE("GET_ITEM_INFO_RECEIVED", id, SAYS[id]) end) end
end
C_Item.GetItemQualityByID = function(id) work = work + 1; if not I[id] then C_Item.RequestLoadItemDataByID(id) end return I[id] and 3 end
ns.GoalLoot = function(key) work = work + 1; return listed(key) end
AtlasLoot = { ItemDB = { Storage = { AtlasLootClassic_DungeonsAndRaids = {
  DM = { name = "The Deadmines", LevelRange = { 10, 17, 26 }, items = { { name = "Ghost", { { 1, 20 }, { 2, 21 }, { 3, 22 }, { 4, 23 } } } } } } } } }
table.insert(ForeverDungeonJournal_NS.DB[KEY].bosses[1].loot, { 19, "Ghost", nil, 3 })
ns.GoalsChanged(true); RUN_TIMERS()
local most = math.max(asked[19], asked[20], asked[21], asked[22])
EXPECT("7.1 the game is asked for each a few times at most, whatever it answers", most <= 4, most)
work = 0; RUN_TIMERS()
EXPECT("7.2 then nothing is worked out again", work == 0, work)
listed(KEY); local t = Tiers()
local gone = not (t[19] or t[20] or t[21] or t[22])
EXPECT("7.3 they leave the lists and aren't asked about again; one still on its way stays", gone and work == 1 and t[23] == 5 and t[1] == 1, work)
for id = 20, 23 do I[id] = { "Late " .. id, "INVTYPE_FINGER", 4, 0, 25, 18, id } end
for id = 20, 23 do FIRE("GET_ITEM_INFO_RECEIVED", id, true) end
RUN_TIMERS(); work = 0; RUN_TIMERS(); t = Tiers()
EXPECT("7.4 the ones that come after all are back, with their tiers", gone and work == 0 and t[23] == 1 and t[22] == 1 and t[21] == 2 and t[20] == 2,
  table.concat({ work, tostring(t[20]), tostring(t[21]), tostring(t[22]), tostring(t[23]) }, " "))
way[19] = true -- no answer this time
Drop(19); RUN_TIMERS(); local back = Tiers()[19]
I[19] = { "Dropped Ring", "INVTYPE_FINGER", 4, 0, 25, 18, 30 }; FIRE("GET_ITEM_INFO_RECEIVED", 19, true); RUN_TIMERS()
EXPECT("7.5 one that drops is in this game: on the list again, with its tier once its data is here", not t[19] and back == 5 and Tiers()[19] == 1,
  table.concat({ tostring(t[19]), tostring(back), tostring(Tiers()[19]) }, " "))

-- 8 In a fight your goals stay as they were (GoalSources.lua), except where an item was still loading.
local fight = true
InCombatLockdown = function() return fight end
C_Item.RequestLoadItemDataByID = function() end
AtlasLoot.ItemDB.Storage.AtlasLootClassic_DungeonsAndRaids = { DM = { name = "The Deadmines", items = { { name = "Ghost", { { 1, 24 } } } } } }
local function Mine(id) return ns.GoalsInUse(KEY).items[id] end
local before = Mine(24)
I[24] = { "Slow Cape", "INVTYPE_CLOAK", 4, 1, 25, 18, 9 }; FIRE("GET_ITEM_INFO_RECEIVED", 24, true); RUN_TIMERS()
local came = Mine(24)
DraftPickCharDB.goalPassed = { [24] = true }; ns.GoalsChanged(true)
local during = Mine(24); fight = false; ns.GoalsChanged(true)
EXPECT("8.1 one that comes in the fight counts at once, one you pass on after that stays until its end", not before and came == 1 and during == 1 and not Mine(24),
  table.concat({ tostring(before), tostring(came), tostring(during), tostring(Mine(24)) }, " "))
RUN_TIMERS()
local made, after, at, together, List = 0, 0, nil, false, ns.GoalLoot -- (the other dungeon's list: only the ranking makes it)
ns.GoalLoot = function(key) if fight then made = made + 1 elseif key ~= KEY then after, at = after + 1, NOW end return List(key) end
ForeverLevelingBiS_API.GetGain = function(...) together = together or NOW == at; return Gain(...) end
fight, I[12][7] = true, 10; for _ = 1, 3 do FIRE("PLAYER_EQUIPMENT_CHANGED", 1) end RUN_TIMERS()
local kept = Mine(1); fight = false; RUN_TIMERS()
EXPECT("8.2 new gear in the fight: ranked again after it, once, and no lists made in it", made == 0 and after == 1 and kept == 1 and Mine(1) == 2,
  table.concat({ made, after, tostring(kept), tostring(Mine(1)) }, " "))
EXPECT("8.3 the lists are made first, the items are judged from the next moment on", after == 1 and not together)
