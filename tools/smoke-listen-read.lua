-- Reading other addons' messages (ListenRead.lua): long messages put together, Ace3's text form of a value,
-- dungeon names matched to the Group Finder's, and what's dropped.
local ACTS = { [1] = "Deadmines", [2] = "Scarlet Monastery - Graveyard", [3] = "Scarlet Monastery - Library", [4] = "Stratholme", [5] = "Wailing Caverns" }
C_LFGList = { GetAvailableActivities = function() return { 1, 2, 3, 4, 5 } end, GetActivityInfoTable = function(id) return { fullName = ACTS[id] } end }
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Readable = function() return true end
ns.FullName = function(n) return n and (n:gsub("%s", ""):match("^[^-]+") .. "-Realm") end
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
