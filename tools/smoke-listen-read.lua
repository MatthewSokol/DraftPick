-- Reading other addons' messages (ListenRead.lua): long messages put together, Ace3's text form of a value,
-- dungeon names matched to the Group Finder's, and what's dropped.
local ACTS = { [1] = "Deadmines", [2] = "Scarlet Monastery - Graveyard", [3] = "Scarlet Monastery - Library", [4] = "Stratholme", [5] = "Wailing Caverns" }
C_LFGList = { GetAvailableActivities = function() return { 1, 2, 3, 4, 5 } end, GetActivityInfoTable = function(id) return { fullName = ACTS[id] } end }
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Readable = function() return true end
ns.FullName = function(n) return n and (n:gsub("%s", ""):match("^[^-]+") .. "-Realm") end
ns.DisplayName = function(n) return n end
LOAD_FILES({ "Data.lua", "ListenRead.lua" }, ns)

-- Ace3's text form, written the way it's documented
local function Esc(s) return (s:gsub("[%c \94\126\127]", function(c)
  local b = c:byte()
  if b == 94 then return "~\125" elseif b == 126 then return "~\124" elseif b == 127 then return "~\123" elseif b == 30 then return "~\122" end
  return "~" .. string.char(b + 64)
end)) end
local function Ser(v)
  if type(v) == "string" then return "^S" .. Esc(v) elseif type(v) == "number" then return "^N" .. v elseif type(v) == "boolean" then return v and "^B" or "^b" end
  local out = "^T"
  for k, x in pairs(v) do out = out .. Ser(k) .. Ser(x) end
  return out .. "^t"
end
local function Ace(v) return "^1" .. Ser(v) .. "^^" end

local v = ns.ReadAce(Ace({ a = "x ^~ y", b = 12, c = true, d = { 1, 2, false } }))
EXPECT("1.1 text, numbers, true and false, tables", v and v.a == "x ^~ y" and v.b == 12 and v.c == true and v.d[2] == 2 and v.d[3] == false, v and v.a)
EXPECT("1.2 a number in two parts", ns.ReadAce("^1^F5^f-1^^") == 2.5, tostring(ns.ReadAce("^1^F5^f-1^^")))
local bad = 0
for _, s in ipairs({ "", "hello", "^1", "^1^T", "^1^T^Sa", "^1^T^Sa^t^^", "^1^Q1^^", "^1^Nabc^^", "^1^N1e999^^", "^1" .. ("^T^N1"):rep(50) .. "^^", "^1^T^Z^N1^t^^" }) do
  if ns.ReadAce(s) == nil then bad = bad + 1 end
end
EXPECT("1.3 anything malformed or too deep is dropped, without an error", bad == 11, bad)

EXPECT("2.1 a short message as it is", ns.JoinParts("P", "abc", "A") == "abc" and ns.JoinParts("P", "\004\001x", "A") == "\001x")
EXPECT("2.2 parts are kept until the last", ns.JoinParts("P", "\001ab", "A") == nil and ns.JoinParts("P", "\002cd", "A") == nil and ns.JoinParts("P", "\003ef", "A") == "abcdef")
ns.JoinParts("P", "\001ab", "A"); ns.JoinParts("P", "\001xy", "B")
EXPECT("2.3 two senders don't mix", ns.JoinParts("P", "\003!", "B") == "xy!" and ns.JoinParts("P", "\003!", "A") == "ab!")
EXPECT("2.4 an end without a start is dropped", ns.JoinParts("P", "\003zz", "A") == nil)
ns.JoinParts("P", "\001ab", "A"); NOW = 1000
EXPECT("2.5 one left open too long is dropped", ns.JoinParts("P", "\003zz", "A") == nil)

EXPECT("3.1 the same dungeon by another spelling", ns.ActivityNamed("The Deadmines") == 1 and ns.ActivityNamed("Scarlet Monastery - Library") == 3)
EXPECT("3.2 a wing the Group Finder has whole", ns.ActivityNamed("Stratholme - Live") == 4)
EXPECT("3.3 no guessing between two, or for one it doesn't have", ns.ActivityNamed("Scarlet Monastery") == nil and ns.ActivityNamed("Utgarde Keep") == nil)

local function Group(o)
  local d = { id = "x", type = "dungeon", leader = "Ann Lee", dungeons = { ["The Deadmines"] = { name = "The Deadmines" }, ["Wailing Caverns"] = {} },
    members = { { name = "Bob", class = "Warrior", level = 21, role = "tank" }, { name = "Ann Lee-Realm", class = "Priest", level = 20, role = "healer" } } }
  for k, x in pairs(o or {}) do d[k] = x end
  return Ace({ type = "GROUP_UPDATE", sender = "Ann", data = d })
end
local what, l = ns.ReadGrouper("GRPR_GRP_UPD", Group(), "Ann Lee")
EXPECT("4.1 a group: its dungeons, and its members with the leader first", what == "set" and #l.acts == 2 and l.acts[1] == 1 and l.acts[2] == 5 and l.members[1].class == "PRIEST" and l.members[1].role == "HEALER" and l.members[2].level == 21, tostring(what))
EXPECT("4.2 only its own leader may list it", ns.ReadGrouper("GRPR_GRP_UPD", Group(), "Mallory") == nil)
EXPECT("4.3 full, a raid or an unknown dungeon: no longer listed", ns.ReadGrouper("GRPR_GRP_UPD", Group({ type = "raid" }), "Ann Lee") == "gone"
  and ns.ReadGrouper("GRPR_GRP_UPD", Group({ dungeons = { Nowhere = true } }), "Ann Lee") == "gone"
  and ns.ReadGrouper("GRPR_GRP_UPD", Group({ members = { {}, {}, {}, {}, {} } }), "Ann Lee") == "gone")
EXPECT("4.4 a member that can't be right", ns.ReadGrouper("GRPR_GRP_UPD", Group({ members = { { name = "Ann Lee", class = "Wizard", level = 20 } } }), "Ann Lee") == "gone"
  and ns.ReadGrouper("GRPR_GRP_UPD", Group({ members = { { name = "Ann Lee", class = "Mage", level = 900 } } }), "Ann Lee") == "gone")
EXPECT("4.5 taken off", ns.ReadGrouper("GRPR_GRP_RMV", "anything", "Ann Lee") == "gone")
EXPECT("4.6 other messages are ignored", ns.ReadGrouper("GRPR_GRP_UPD", Ace({ type = "PRESENCE", data = {} }), "Ann Lee") == nil and ns.ReadGrouper("GRPR_GRP_UPD", "junk", "Ann Lee") == nil)

-- Dicebound Sync
C_LFGList.GetActivityInfoTable = function(id) return ACTS[id] and { fullName = ACTS[id], categoryID = 2 } or id == 50 and { categoryID = 114 } or nil end
C_Map = { GetMapInfo = function(id) return id == 1413 and { name = "The Barrens" } or nil end }
local function DS(text) return ns.ReadDicebound("DiceboundNet", text, "Ann Lee") end
what, l = DS("L|0|1|5|TH|0|0|20|PALADIN@1413|0|||need | group")
EXPECT("5.1 a player alone: every role, and the zone", what == "set" and #l.members == 1 and l.members[1].roles.TANK and l.members[1].roles.HEALER and not l.members[1].roles.DAMAGER
  and l.members[1].zone == "The Barrens" and l.members[1].name == "Ann Lee" and l.acts[1] == 5, tostring(what))
what, l = DS("L|1|3|5,1|THD|2|1|21|DRUID@1413|0|Bob:W22T@1413,Cat:G20D|111|hi")
EXPECT("5.2 seats that don't add up: the leader's role isn't guessed", what == "set" and #l.members == 3 and l.members[1].role == nil, tostring(what))
what, l = DS("L|1|3|5,1|THD|2|1|21|DRUID@1413|0|Bob:W22T@1413,Cat:G20D|002|hi")
EXPECT("5.3 a healer leading: seats, classes, dungeons", what == "set" and l.members[1].role == "HEALER" and l.closed.TANK and l.closed.HEALER and not l.closed.DAMAGER
  and l.members[2].class == "WARRIOR" and l.members[2].role == "TANK" and l.members[2].name == nil and l.members[3].class == "MAGE" and #l.acts == 2, tostring(what))
EXPECT("5.4 a zone sent by name", select(2, DS("L|0|1|5|D|0|0|20|MAGE@Durotar|0|||")).members[1].zone == "Durotar")
EXPECT("5.5 full, a raid, or a member that can't be right: no longer listed", DS("L|1|5|5|T|0|0|20|MAGE|0|A:W20T,B:W20D,C:W20D,D:W20D|000|") == "gone"
  and DS("L|0|1|50|T|0|0|20|MAGE|0|||") == "gone" and DS("L|1|2|5|T|0|0|20|MAGE|0|A:X20T|011|") == "gone" and DS("L|1|3|5|T|0|0|20|MAGE|0|A:W20T|011|") == "gone"
  and DS("L|0|1|5|T|0|0|99|MAGE|0|||") == "gone" and DS("L|0|1|5|T|0|0|20|WIZARD|0|||") == "gone")
EXPECT("5.6 other messages and junk are ignored", DS("H:S1.0.6") == nil and DS("A:S1.0.6") == nil and DS("L|") == nil and DS("L|0|x|5|T|0|0|20|MAGE|0|||") == nil and DS("L|0|1|5|T" .. ("|"):rep(300)) == nil)
EXPECT("5.7 taken off", DS("D") == "gone")
local got = {}
ns.PeekDicebound(function(_, text, who, age) got[#got + 1] = who .. age .. text end)
NOW = 2000
DiceboundSync = { API_VERSION = 1, GetListings = function() return { a = { raw = "L|x", leader = "Ann", seenAt = 1990 }, b = { raw = "L|y", leader = "T", seenAt = 1990, isTest = true },
  c = { raw = "L|z", leader = "Dp", seenAt = 1990, source = "Draft Pick" }, d = 5 } end }
ns.PeekDicebound(function(_, text, who, age) got[#got + 1] = who .. age .. text end)
EXPECT("5.8 what the addon already has: not its test rows, nor ours", #got == 1 and got[1]:find("^Ann10") ~= nil, #got)

-- Nokkan's Group Finder
C_LFGList.GetActivityInfoTable = function(id) return ACTS[id] and { fullName = ACTS[id], categoryID = 2 } or id == 50 and { fullName = "Molten Core", categoryID = 114 } or nil end
local function NG(text) return ns.ReadNokkan("NokkansGF", text, "Ann Lee") end
local who
what, l, who = NG("S~2~PALADIN~20~The Barrens~LFG~WC,DM,MC~th~14-2-0~~need ~ group")
EXPECT("6.1 a player's own listing: dungeons by key, roles, zone", what == "set" and who == nil and #l.members == 1 and #l.acts == 2 and l.acts[1] == 5 and l.acts[2] == 1 and not l.passed
  and l.members[1].roles.TANK and l.members[1].roles.HEALER and not l.members[1].roles.DAMAGER and l.members[1].zone == "The Barrens" and l.members[1].name == "Ann Lee", tostring(what))
what, l = NG("S~2~DRUID~21~Durotar~LFM~SMLIB~h~~WARRIOR.24.tank;MAGE.22.d;ROGUE.23.~hi")
EXPECT("6.2 a group, its roles as words or letters, or none", what == "set" and #l.members == 4 and l.members[1].role == "HEALER" and l.members[2].role == "TANK" and l.members[3].role == "DAMAGER"
  and l.members[4].role == nil and l.members[2].name == nil and l.acts[1] == 3, tostring(what))
EXPECT("6.3 a dungeon listed by wing, whole; one with the Group Finder's number", #select(2, NG("S~2~MAGE~20~x~LFG~SM~d~~~")).acts == 2 and select(2, NG("S~2~MAGE~20~x~LFG~A5~d~~~")).acts[1] == 5
  and NG("S~2~MAGE~20~x~LFG~A50~d~~~") == "gone")
what, l, who = NG("G~2~Bob Ray~WARRIOR~22~Westfall~LFM~DM~hd~3~1700000000~Bob Ray.WARRIOR.22.t;Cat.MAGE.20.d;.ROGUE.21.d~lfm ~ dm")
EXPECT("6.4 a Group Finder group passed on: whose, and the seats it wants", what == "set" and who == "Bob Ray" and l.passed and #l.members == 3 and l.members[1].name == "Bob Ray" and l.members[1].role == "TANK"
  and l.closed.TANK and not l.closed.HEALER and l.lasts == 600, tostring(what))
what, l, who = NG("G~2~Eve~PRIEST~18~~LFG~DM~h~1~1700000000~~")
EXPECT("6.5 a player passed on", what == "set" and who == "Eve" and #l.members == 1 and l.members[1].roles.HEALER and l.members[1].zone == nil, tostring(what))
what, l, who = NG("D~2~Eve"); EXPECT("6.6 taken off: their own, or one passed on", what == "gone" and who == "Eve" and NG("X~2") == "gone" and select(3, NG("X~2")) == nil)
EXPECT("6.7 full, a raid, members missing or wrong: no longer listed", NG("S~2~MAGE~20~x~LFM~DM~d~~WARRIOR.20.t;WARRIOR.20.d;WARRIOR.20.d;WARRIOR.20.d~") == "gone"
  and NG("S~2~MAGE~20~x~LFG~MC~d~~~") == "gone" and NG("S~2~MAGE~20~x~LFM~DM~d~~WIZARD.20.t~") == "gone" and NG("S~2~MAGE~99~x~LFG~DM~d~~~") == "gone"
  and NG("G~2~Bob~WARRIOR~22~x~LFM~DM~hd~4~1~Bob.WARRIOR.22.t;Cat.MAGE.20.d~") == "gone" and NG("G~2~Bob~WARRIOR~22~x~LFM~DM~hd~3~1~~") == "gone")
EXPECT("6.8 chat lines, thumbs, other versions and junk are ignored", NG("P~2~Bob~MAGE~20~LFG~DM~d~1~Trade~x~lfg dm") == nil and NG("V~3~Bob~1") == nil and NG("I~2~MAGE~20~x~") == nil and NG("Q~2") == nil
  and NG("S~3~MAGE~20~x~LFG~DM~d~~~") == nil and NG("S~2") == nil and NG("") == nil and NG("G~2~|cffBob~MAGE~20~x~LFG~DM~d~1~1~~") == nil and NG("G~2~123~MAGE~20~x~LFG~DM~d~1~1~~") == nil and NG("D~2") == nil
  and NG("S~2~MAGE~20~x~LFG~DM~d~~~" .. ("x"):rep(300)) == nil)
