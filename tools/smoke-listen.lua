-- Listening to other group addons (Listen.lua, ListenPage.lua): off until ticked, never sends, its groups on the
-- board once each, forgotten in time, refused channels left alone.
StaticPopupDialogs = {}
time = time or function() return 1 end
UnitName = function() return "Me" end
UnitLevel = function() return 20 end
InCombatLockdown = function() return false end
KNOWN_EVENTS.CHAT_MSG_ADDON, KNOWN_EVENTS.CHAT_MSG_CHANNEL_NOTICE, KNOWN_EVENTS.PLAYER_REGEN_ENABLED = true, true, true
DraftPickDB, DraftPickCharDB = { listNotice = false, listen = { dicebound = false, nokkan = false } }, {}
local VIS = "listed"
local JOINED, SENT, IN, LEFT, OTHER = {}, 0, false, 0, false
LeaveChannelByName = function() LEFT = LEFT + 1; IN = false end
JoinTemporaryChannel = function() end
GetChannelName = function() return IN and 7 or 0 end -- one channel for all: the other two are unticked until parts 6 and 7
C_ChatInfo = { RegisterAddonMessagePrefix = function() end, SendAddonMessage = function() SENT = SENT + 1 end }
C_AddOns = { IsAddOnLoaded = function() return OTHER end }
C_LFGList = { GetActivityInfoTable = function(id) return { fullName = "D" .. id, minLevelSuggestion = id == 9 and 50 or 17, maxLevelSuggestion = id == 9 and 60 or 24 } end }
local DEMO, SEARCHED, BLIZZ = false, {}, {}
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Readable = function() return true end
ns.IsMe = function(n) return n ~= nil and n:match("^[^-]+") == "Me" end; ns.WithoutMyGroup = function(l) return l end
ns.IsDemo = function() return DEMO end
ns.Visibility = function() return VIS end
ns.FullName = function(n) return n and (n:gsub("%s", ""):match("^[^-]+") .. "-Realm") end
ns.DisplayName = function(n) return n end
ns.SearchedDungeons = function() return SEARCHED end
ns.LevelFits = function(min) return UnitLevel() >= min - 2 end
ns.ReadAllSolo = function() return {}, 3 end
ns.ReadAllGroups = function() local o = {}; for i, n in ipairs(BLIZZ) do o[i] = { id = i, name = n } end return o end
ns.DraftCounts = function() return { [1] = 2 } end
ns.ListingMark = function() return "Bz " end
ns.ListingWords = function() return "Blizzard" end
ns.JoinHidden = function(n) JOINED[#JOINED + 1] = n; IN = true end
ns.ChannelRefused = function(a) return a == "WRONG_PASSWORD" end
ns.SummarizeGroup = function(g) g.level = 20 end
LOAD_FILES({ "Data.lua", "ListenRead.lua" }, ns)
-- the message itself is tested in smoke-listen-read.lua
C_Map = nil
ns.ReadGrouper = function(_, text) if text == "gone" then return "gone" end
  local acts, n = text:match("^(%d+) (%d)$"); if not acts then return nil end
  local m = { { name = "Ann", class = "PRIEST", level = 20, role = "HEALER" }, { name = "Bob", class = "WARRIOR", level = 21, role = "TANK" } }
  return "set", { acts = { tonumber(acts) }, members = { m[1], n == "2" and m[2] or nil } } end
LOAD_FILES({ "Listen.lua", "ListenPage.lua" }, ns)
local function Say(text, who) FIRE("CHAT_MSG_ADDON", "GRPR_GRP_UPD", text, "CHANNEL", who); RUN_TIMERS() end

NOW = 1000; FIRE("PLAYER_ENTERING_WORLD", true); NOW = 1100; ns.ListenTick()
Say("1 2", "Ann")
EXPECT("1.1 nothing joined or kept before the notice is closed", #JOINED == 0 and #ns.ReadAllGroups() == 0 and ns.ListenChosen("grouper"))
DraftPickDB.listNotice = true; VIS = "blizzard"; ns.ListenTick()
EXPECT("1.1b nor with the board on Blizzard only", #JOINED == 0 and ns.ListenStatus(ns.HEAR[1]):find("Blizzard only") ~= nil)
VIS = "listed"; ns.ListenTick()
EXPECT("1.2 on by default: its channel is joined, once", #JOINED == 1 and JOINED[1] == "Grouper")
ns.ListenTick(); EXPECT("1.3 not again", #JOINED == 1)

Say("1 2", "Ann"); Say("1 1", "Solo"); Say("junk", "Bad"); Say("1 2", "Me")
local g, s, skipped = ns.ReadAllGroups(), ns.ReadAllSolo()
s, skipped = ns.ReadAllSolo()
EXPECT("2.1 a group, with its members and roles", #g == 1 and g[1].size == 2 and g[1].counts.TANK == 1 and g[1].rolesKnown and g[1].members[2].class == "WARRIOR", #g)
EXPECT("2.2 a leader alone shows with the players", #s == 1 and s[1].name == "Solo" and s[1].healer and not s[1].tank and skipped == 3, #s)
EXPECT("2.3 marked, and the tooltip says where it's from", ns.ListingMark(g[1]):find("UG") and ns.ListingWords(g[1]):find("Ultimate Grouper") and ns.ListingMark({}) == "Bz ")
EXPECT("2.4 counted in the Dungeon list", ns.DraftCounts()[1] == 4, ns.DraftCounts()[1])
BLIZZ = { "Ann" }; EXPECT("2.5 already in the Group Finder: not twice", #ns.ReadAllGroups() == 1 and not ns.ReadAllGroups()[1].heard); BLIZZ = {}
SEARCHED = { { id = 2 } }; EXPECT("2.6 only the dungeons you searched", #ns.ReadAllGroups() == 0); SEARCHED = {}
Say("9 2", "High"); EXPECT("2.7 else those for your level", #ns.ReadAllGroups() == 1)
Say("gone", "Ann"); EXPECT("2.8 taken off", #ns.ReadAllGroups() == 0)
Say("1 2", "Ann"); NOW = NOW + 1000; EXPECT("2.9 forgotten after 15 minutes without news", #ns.ReadAllGroups() == 0)
Say("1 2", "Ann"); DEMO = true; EXPECT("2.10 nothing from it in the tour", #ns.ReadAllGroups() == 0); DEMO = false

FIRE("CHAT_MSG_CHANNEL_NOTICE", "WRONG_PASSWORD", "", "", "", "", "", 0, 0, "Grouper"); IN = false
FIRE("PLAYER_ENTERING_WORLD", false); NOW = NOW + 60; RUN_TIMERS()
EXPECT("3.1 refused: left alone", #JOINED == 1 and ns.ListenStatus(ns.HEAR[1]):find("Refused") ~= nil)
ns.SetListening("grouper", false); ns.SetListening("grouper", true)
EXPECT("3.2 a new tick tries again", #JOINED == 2)
ns.SetListening("grouper", false)
EXPECT("3.3 unticked: the channel is left, its groups go", LEFT == 1 and #ns.ReadAllGroups() == 0)
ns.SetListening("grouper", true); OTHER = true; ns.SetListening("grouper", false)
EXPECT("3.4 not when the addon itself uses it", LEFT == 1)
ns.SetListening("grouper", false); FIRE("PLAYER_ENTERING_WORLD", false); RUN_TIMERS()
EXPECT("3.5 unticked stays unticked", not ns.ListenChosen("grouper") and not ns.Listening("grouper"))
OTHER = false; IN = false; ns.SetListening("grouper", true); VIS = "blizzard"; ns.ListenTick()
EXPECT("3.6 switching to Blizzard only leaves the channel", LEFT == 2 and #ns.ReadAllGroups() == 0, LEFT); VIS = "listed"
EXPECT("4.1 it never sends anything", SENT == 0)

local SHOWN; StaticPopup_Show = function(_, name, _, url) SHOWN = name .. " " .. url end
ns.ShowLink(ns.HEAR_ASK[1])
EXPECT("5.1 the support button shows that addon's page to copy", SHOWN and SHOWN:find("ForeverForge") and SHOWN:find("https://www.curseforge.com/wow/addons/", 1, true) ~= nil, SHOWN)
EXPECT("5.2 the page can be made", (pcall(ns.CreateListenPage)), select(2, pcall(ns.CreateListenPage)))

-- Dicebound Sync: its own channel, how long its groups last, and what it already heard when it's installed
IN, OTHER, VIS = false, true, "listed"
ns.SetListening("grouper", false)
local raw = "L|0|1|1|T|0|0|20|WARRIOR|0|||"
DiceboundSync = { API_VERSION = 1, GetListings = function() return { { raw = raw, leader = "Eve", seenAt = NOW - 300 }, { raw = raw, leader = "Old", seenAt = NOW - 400 } } end }
ns.DisplayName = function(n) return n end
ns.SetListening("dicebound", true)
s = ns.ReadAllSolo()
EXPECT("6.1 its channel is joined, and what the addon already heard is there", JOINED[#JOINED] == "DiceboundSync" and #s == 1 and s[1].name == "Eve" and s[1].tank and not s[1].healer, #s)
EXPECT("6.2 the tooltip says it's a Group Finder listing", ns.ListingMark(s[1]):find("DS") and ns.ListingWords(s[1]):find("in the Group Finder and passed on by Dicebound Sync") and ns.ListingWords(s[1]):find("5 min ago") ~= nil)
NOW = NOW + 100; EXPECT("6.3 forgotten 6 minutes after it was sent", #ns.ReadAllSolo() == 0)
FIRE("CHAT_MSG_ADDON", "DiceboundNet", raw, "CHANNEL", "Fay"); FIRE("CHAT_MSG_ADDON", "DiceboundNet", raw, "WHISPER", "Gus"); RUN_TIMERS()
EXPECT("6.4 heard on its channel only", #ns.ReadAllSolo() == 1)
FIRE("CHAT_MSG_ADDON", "DiceboundNet", "D", "CHANNEL", "Fay"); EXPECT("6.5 taken off", #ns.ReadAllSolo() == 0)
EXPECT("6.6 still nothing sent", SENT == 0)

-- Nokkan's Group Finder: its players' own listings, and the Group Finder's that they pass on
ns.SetListening("dicebound", false); OTHER, IN = false, false
DraftPickDB.listen.nokkan = nil; EXPECT("7.1 on by default, like the others", ns.ListenChosen("nokkan"))
ns.SetListening("nokkan", true)
EXPECT("7.2 its channel is joined", JOINED[#JOINED] == "NokkansGroupFinder", JOINED[#JOINED])
C_LFGList.GetAvailableActivities = function() return { 1 } end
C_LFGList.GetActivityInfoTable = function(id) return id == 1 and { fullName = "The Deadmines", categoryID = 2, minLevelSuggestion = 17, maxLevelSuggestion = 24 } or nil end
local function Nok(text, who) FIRE("CHAT_MSG_ADDON", "NokkansGF", text, "CHANNEL", who); RUN_TIMERS() end
local function Find(name) for _, e in ipairs(ns.ReadAllSolo()) do if e.name == name then return e end end end
Nok("S~2~PRIEST~20~Westfall~LFG~DM~h~~~hi", "Ivy"); Nok("G~2~Joe~MAGE~20~Westfall~LFG~DM~d~1~1~~", "Ivy")
local ivy, joe = Find("Ivy"), Find("Joe")
EXPECT("7.3 its player, and one passed on under their own name", ivy and ivy.healer and ivy.zone == "Westfall" and joe and joe.dps and ns.ListingMark(ivy):find("NGF"))
EXPECT("7.4 each says where it's from", ivy and joe and ns.ListingWords(ivy):find("Listed with Nokkan's Group Finder (NGF), not in the Group Finder", 1, true) and ns.ListingWords(joe):find("in the Group Finder and passed on by Nokkan's", 1, true) ~= nil)
Nok("G~2~Ivy~MAGE~20~x~LFG~DM~d~1~1~~", "Joe"); Nok("D~2~Ivy", "Joe"); Nok("G~2~Me~MAGE~20~x~LFG~DM~d~1~1~~", "Joe")
EXPECT("7.5 nobody else changes a player's own listing, or lists you", Find("Ivy") and Find("Ivy").healer and not Find("Me"))
Nok("X~2", "Joe"); EXPECT("7.6 a Group Finder listing isn't taken off by the addon's own X", Find("Joe") ~= nil)
NOW = NOW + 400; EXPECT("7.7 their own goes after 6 minutes, one passed on after 10", not Find("Ivy") and Find("Joe"))
Nok("D~2~Joe", "Ivy"); EXPECT("7.8 gone when it's said to be", not Find("Joe"))
Nok("V~2~Joe~x", "Joe"); local c = DraftPickDB.heardCounts.nokkan
EXPECT("7.8b what came in is counted by kind, without names", c.players == 2 and c.kinds.S.groups == 1 and c.kinds.V.n == 1 and c.kinds.V.groups == 0 and c.kinds.G.n == 3, c.players)
EXPECT("7.8c the page says so, also with no group listed", ns.ListenStatus(ns.HEAR[3]):find(c.messages .. " messages from 2 players. No groups listed now.", 1, true) ~= nil, ns.ListenStatus(ns.HEAR[3]))
EXPECT("7.9 the page can be made, with a link for each addon", pcall(ns.CreateListenPage) and SENT == 0)
SHOWN = nil; for _, src in ipairs(ns.HEAR) do ns.ShowLink(src) if not SHOWN:find(src.url, 1, true) then SHOWN = "" break end end
EXPECT("7.10 every link opens that addon's page", SHOWN ~= nil and SHOWN ~= "")
