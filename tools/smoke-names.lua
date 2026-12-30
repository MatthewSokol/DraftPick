-- Names on Forever (Blocks.lua): UnitName gives the surname separately, chat and the Group Finder give "First Surname".
local UNITS, GROUP = { player = { "Ann", "Lee" }, party1 = { "Bob", "Stone" }, party2 = { "Cat" }, party3 = { "Dee", "Far", "Otherrealm" } }, 0
UnitName = function(u) local n = UNITS[u]; if n then return n[1], n[2], n[3] end end
GetNormalizedRealmName = function() return "Home" end
IsInGroup, IsInRaid, GetNumSubgroupMembers = function() return GROUP > 0 end, function() return false end, function() return GROUP end
DraftPickDB = {}
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Readable = function() return true end
LOAD_FILES({ "Blocks.lua" }, ns)
EXPECT("1.1 a unit's full name is the one chat gives", ns.UnitFull("player") == ns.FullName("Ann Lee-Home") and ns.UnitFull("player") == ns.FullName("Ann Lee"), ns.UnitFull("player"))
EXPECT("1.2 without a surname, and with a realm", ns.UnitFull("party2") == "Cat-Home" and ns.UnitFull("party3") == ns.FullName("Dee Far-Otherrealm"), ns.UnitFull("party3"))
EXPECT("1.3 nobody there", ns.UnitFull("party4") == nil)
EXPECT("1.4 the first name to show", ns.ShownName(ns.UnitFull("party1")) == "Bob" and ns.ShownName("Eve-Home") == "Eve")
EXPECT("2.1 you, however you're written", ns.IsMe("Ann Lee") and ns.IsMe("Ann Lee-Home") and ns.IsMe("Ann Lee-Elsewhere"))
EXPECT("2.2 not someone with your first name", not ns.IsMe("Ann") and not ns.IsMe("Ann Other-Home") and not ns.IsMe(nil))
local LIST = { { name = "Ann Lee" }, { name = "Bob Stone-Home" }, { name = "Zed" }, { }, { name = "Zoe", members = { { name = "Zoe" }, { name = "Bob Stone" } } }, { name = "Yan", members = { { name = "Yan" }, {} } } }
local function Names() local o = {}; for i, e in ipairs(ns.WithoutMyGroup(LIST)) do o[i] = e.name or "?" end return table.concat(o, " ") end
EXPECT("3.1 alone: only you go", Names() == "Bob Stone-Home Zed ? Zoe Yan", Names())
GROUP = 3
EXPECT("3.2 in a group: its members and your own group go too", Names() == "Zed ? Yan", Names())

-- Group goals (GoalsComm.lua) know a member with a surname by what they send.
KNOWN_EVENTS.CHAT_MSG_ADDON = true
GetNumGroupMembers = function() return 4 end
UnitClass = function() return "Mage", "MAGE" end
UnitExists = function() return false end
ns.Feature = function() return true end
ns.GoalKey, ns.GoalKeyId = function(k) return k end, function(k) return k end
ns.DemoBlocks = function() return true end
LOAD_FILES({ "GoalsComm.lua" }, ns)
FIRE("GROUP_ROSTER_UPDATE")
FIRE("CHAT_MSG_ADDON", "DraftPick", "G;;DM;x;1;1;", "PARTY", "Bob Stone-Home")
FIRE("CHAT_MSG_ADDON", "DraftPick", "G;;DM;x;1;1;", "PARTY", "Zed Unknown-Home")
local k = ns.KnownGoals(ns.UnitFull("party1"), "DM")
EXPECT("4.1 a group member's goals are taken", k and k.xp == true, k)
EXPECT("4.2 a stranger's aren't", not ns.KnownGoals("Zed Unknown-Home", "DM"))
