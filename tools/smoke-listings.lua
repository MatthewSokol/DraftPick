-- Draft Pick listings (Listings.lua): when you're listed and when not, what's sent, others' listings merged with
-- Blizzard's (once each, marked), and stopping when the server refuses the channel.

local GROUP, LEADER, SIZE, INSTANCE, VIEW, LEVEL = false, true, 1, false, "form", 20
UnitName = function() return "Me" end
UnitLevel = function() return LEVEL end
UnitClass = function() return "Priest", "PRIEST" end
IsInRaid, IsInGroup = function() return false end, function() return GROUP end
GetNumGroupMembers, UnitIsGroupLeader = function() return SIZE end, function() return LEADER end
IsInInstance = function() return INSTANCE, "party" end
KNOWN_EVENTS.CHAT_MSG_ADDON, KNOWN_EVENTS.CHAT_MSG_CHANNEL_NOTICE = true, true
DraftPickDB, DraftPickCharDB = { features = {} }, {}

local SENT, NUMBER, CODE, JOINS, LEAVES = {}, 0, 0, 0, 0
JoinTemporaryChannel = function() JOINS = JOINS + 1; NUMBER = 5 end
LeaveChannelByName = function() LEAVES = LEAVES + 1; NUMBER = 0 end
GetChannelName = function() return NUMBER end
C_ChatInfo = { RegisterAddonMessagePrefix = function() end, SendAddonMessage = function(_, text, ch, n) SENT[#SENT + 1] = ch .. n .. " " .. text; return CODE end }
C_LFGList = { GetActivityInfoTable = function(id) return (id == 7 or id == 8) and { minLevelSuggestion = 17, maxLevelSuggestion = 24 } or nil end }

local SEARCHED, BLIZZ, DEMO, NOTICES = { { id = 7, name = "Deadmines", min = 17, max = 24 } }, {}, false, 0
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Readable = function() return true end
ns.IsMe = function(n) return n ~= nil and n:match("^[^-]+") == "Me" end; ns.WithoutMyGroup = function(l) return l end
ns.FullName = function(n) return n and (n:gsub("%s", ""):match("^[^-]+") .. "-Realm") end
ns.DisplayName = function(n) return n end
ns.Feature = function(k) return DraftPickDB.features[k] == true end
ns.IsDemo, ns.DemoBlocks = function() return DEMO end, function() return DEMO end
ns.SearchedDungeons = function() return SEARCHED end
ns.LevelFits = function(min) return UnitLevel() >= min - 2 and UnitLevel() < 40 end
ns.BoardView = function() return VIEW end
ns.Me = function() return { class = "PRIEST", level = LEVEL, roles = { "HEALER", "DAMAGER" } } end
ns.BuildComp = function() return { slots = { { member = {}, role = "HEALER" }, { role = "TANK" }, { role = "DAMAGER" }, { role = "DAMAGER" } } } end
ns.ReadAllSolo = function() local out = {}; for i, n in ipairs(BLIZZ) do out[i] = { id = i, name = n } end return out, 0 end
ns.ReadAllGroups = function() return {} end
ns.ShowListNotice = function() NOTICES = NOTICES + 1 end
ns.DistanceOrigin = function() return { zones = {} } end
ns.Closeness = function() return 0.25 end
LOAD_FILES({ "Data.lua" }, ns)
LOAD_FILES({ "Listings.lua" }, ns)
DraftPickBoard = CreateFrame("Frame", "DraftPickBoard"); DraftPickBoard:Show()

NOW = 1000; FIRE("PLAYER_ENTERING_WORLD", true); NOW = 1100
local function Tick(s) NOW = NOW + (s or 5); ns.ListingTick() end
local function Take() local t = table.concat(SENT, " | "); SENT = {}; return t end

ns.ListingTick()
EXPECT("1.1 before the notice is closed: nothing sent or joined", JOINS == 0 and Take() == "")
DraftPickDB.listNotice = true
Tick()
EXPECT("1.2 then listed: level, class, roles, dungeon, seats, and nothing else", Take() == "CHANNEL5 A;1;20;PRIEST;HD;7;1;", SENT[1])
Tick(); EXPECT("1.3 not repeated every few seconds", Take() == "")
Tick(60); EXPECT("1.4 repeated each minute", Take() == "CHANNEL5 L;1;20;PRIEST;HD;7;1;")
GROUP, SIZE = true, 2; Tick(12)
EXPECT("1.5 leading a group: its size and open seats", Take() == "CHANNEL5 L;1;20;PRIEST;HD;7;2;TD")

local function Off(name, set, unset)
  set(); Tick(12); EXPECT("2 not listed: " .. name, Take() == "CHANNEL5 X", "")
  Tick(12); EXPECT("2 and quiet: " .. name, Take() == "")
  unset(); Tick(12); EXPECT("2 listed again after: " .. name, Take():find("A;1", 1, true) ~= nil)
end
Off("in someone else's group", function() LEADER = false end, function() LEADER = true end)
Off("in an instance", function() INSTANCE = true end, function() INSTANCE = false end)
Off("on Goals", function() VIEW = "goals" end, function() VIEW = "form" end)
Off("too low for it", function() LEVEL = 10 end, function() LEVEL = 20 end)
Off("no single dungeon", function() SEARCHED[2] = { id = 8, min = 17 } end, function() SEARCHED[2] = nil end)
Off("a full group", function() SIZE = 5 end, function() SIZE = 2 end)
DraftPickBoard:Hide(); Tick(60); local kept = Take(); Tick(70)
EXPECT("3.1 the board closed: listed 2 more minutes, then off, and the channel left", not kept:find("X") and Take() == "CHANNEL5 X" and LEAVES == 1)
DraftPickBoard:Show(); Tick(); Tick(); Take()

-- 4 Others
Tick(20)
EXPECT("4.0 nothing came back: the footer doesn't claim you're listed", ns.ListingEcho() == "no" and ns.ListingFooter():find("may not be reaching") ~= nil, ns.ListingFooter())
Take()
local function Hear(text, who) FIRE("CHAT_MSG_ADDON", "DraftPickList", text, "CHANNEL", who); RUN_TIMERS() end
Hear("L;1;21;MAGE;D;7;1;", "Ann Lee"); Hear("L;1;22;WARRIOR;T;7;3;H", "Tom"); Hear("L;1;21;ROGUE;D;8;1;", "Other")
Hear("L;1;99;MAGE;D;7;1;", "Bad1"); Hear("L;1;21;WIZARD;D;7;1;", "Bad2"); Hear("|cffjunk", "Bad3"); Hear("L;1;20;PRIEST;HD;7;1;", "Me")
local solo, groups = ns.ReadAllSolo(), ns.ReadAllGroups()
EXPECT("4.1 a solo player shows on Form, for the searched dungeon only", #solo == 1 and solo[1].name == "Ann Lee" and solo[1].dps and solo[1].dp == "only", #solo)
EXPECT("4.2 a group shows on Join with the seats it needs", #groups == 1 and groups[1].size == 3 and groups[1].closed.TANK and not groups[1].closed.HEALER)
BLIZZ = { "AnnLee", "Zed" }; solo = ns.ReadAllSolo()
EXPECT("4.3 in both: once, marked", #solo == 2 and solo[1].dp == "both" and solo[2].dp == nil, #solo)
EXPECT("4.4 the marks", ns.ListingMark(solo[1]):find("DP") and ns.ListingMark(solo[2]):find("Bz"))
VIEW = "merge"; EXPECT("4.5 not on Merge", #ns.ReadAllGroups() == 0); VIEW = "form"
Hear("X", "Ann Lee"); BLIZZ = {}
EXPECT("4.6 taken off", #ns.ReadAllSolo() == 0)
Hear("L;1;21;MAGE;D;7;1;", "Ann Lee"); NOW = NOW + 200
EXPECT("4.7 forgotten when not heard for a while", #ns.ReadAllSolo() == 0)
Tick(); Take(); NOW = NOW + 20; Hear("A;1;21;MAGE;D;7;1;", "New")
EXPECT("4.8 a newcomer asks: yours is sent once more", Take():find("L;1;20", 1, true) ~= nil)

-- 4b The echo: your own message coming back is the proof that the channel delivers
local before = #ns.ReadAllSolo(); Hear("L;1;20;PRIEST;HD;7;1;", "Me")
EXPECT("4.9 it came back: listed, and you aren't shown to yourself", ns.ListingEcho() == "yes" and ns.ListingFooter():find("You're listed", 1, true) ~= nil and #ns.ReadAllSolo() == before)
Take()

-- 5 Choices
Hear("L;1;21;MAGE;D;7;1;", "Ann Lee")
DraftPickDB.features.lookonly = true; ns.SetVisibility("look"); local said = Take()
EXPECT("5.1 Look only: taken off, still sees others", said == "CHANNEL5 X" and #ns.ReadAllSolo() > 0, said)
Tick(70); EXPECT("5.2 and sends nothing", Take() == "")
DraftPickDB.features.lookonly = nil
EXPECT("5.3 only while it's on in Advanced", ns.Visibility() == "listed" and #ns.VisibilityChoices() == 2)
DraftPickCharDB.lookOnly = true; FIRE("PLAYER_ENTERING_WORLD", true)
EXPECT("5.4 it ends at logout", DraftPickCharDB.lookOnly == nil)
Tick(12); Take(); ns.SetVisibility("blizzard"); said = Take()
EXPECT("5.5 Blizzard only: taken off, channel left, no Draft Pick rows", said == "CHANNEL5 X" and NUMBER == 0 and #ns.ReadAllSolo() == 0, said)
ns.SetVisibility("listed"); Tick(12); Take()

-- 6 The server refuses
NOW = NOW + 60; CODE = 7; Tick(); Take(); CODE = 0; local before = JOINS
Tick(60); EXPECT("6.1 refused: no more joining or sending for a while", JOINS == before and Take() == "")
EXPECT("6.2 the board says so", ns.ListingFooter():find("unavailable") ~= nil)
Tick(900); Tick(); EXPECT("6.3 tried again after 15 minutes", JOINS == before + 1); Take()
FIRE("CHAT_MSG_CHANNEL_NOTICE", "NOT_PERMITTED", "", "", "", "", "", 0, 0, "DraftPickLFG")
Tick(2000); FIRE("CHAT_MSG_CHANNEL_NOTICE", "NOT_PERMITTED", "", "", "", "", "", 0, 0, "DraftPickLFG")
before = JOINS; Tick(100000); EXPECT("6.4 after three refusals it stays off", JOINS == before)

DEMO = true; Take(); DraftPickDB.listNotice = nil; ns.StartListing(); ns.ListingTick()
EXPECT("7 the tour sends nothing and shows no notice", Take() == "" and NOTICES == 0)
