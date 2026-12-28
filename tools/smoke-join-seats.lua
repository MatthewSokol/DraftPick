-- Join (Groups.lua): groups with no open seat for a role you play go to the bottom at 0%.
UnitName = function() return "Me" end
DraftPickDB = {}
local LISTINGS, COUNTS = {}, {}
C_LFGList = {
  GetSearchResultInfo = function(id) return { numMembers = #LISTINGS[id] } end,
  GetSearchResultPlayerInfo = function(id, i) return LISTINGS[id][i] end,
  GetSearchResultMemberCounts = function(id) return COUNTS[id] end,
  GetActivityInfoTable = function() end,
}
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Readable = function() return true end
ns.Closeness, ns.DistanceOrigin = function() return 1 end, function() return {} end
ns.ReadActivities = function() return {} end
ns.Lean = function() return 1, 0 end
ns.RankContext = function() return {} end
ns.TooHigh = function() return false end
ns.ReadAllSolo = function() return {} end
ns.FilterByDungeon = function(l) return l, 0 end
ns.Utility, ns.SlotCost = function() return 0 end, function() return 0 end
ns.Weights = function() return { level = 20, distance = 20, utility = 20, loot = 20, makeup = 20 } end
ns.ApplyMusts, ns.MarkLists = function(l) return l, 0 end, function(l) return l end
ns.ClassWord = function(c) return c end
ns.ROLE_FIT = { TANK = {}, HEALER = {}, DAMAGER = {} }
LOAD_FILES({ "Data.lua", "Desire.lua", "Groups.lua" }, ns)
ns.Utility = function() return 0 end

-- "WARRIOR:TANK PRIEST:?" (no role set) or "PRIEST:healer" (none set, listed as a healer)
local function Group(id, text)
  local g = {}
  for class, role in text:gmatch("(%u+):(%S+)") do
    g[#g + 1] = { classFilename = class, level = 20, name = "Lead" .. id, isLeader = #g == 0,
      assignedRole = role:find("%u") and role or "NONE", lfgRoles = { tank = role == "tank", healer = role == "healer", dps = role == "dps" } }
  end
  LISTINGS[id] = g
end
Group(1, "WARRIOR:TANK PRIEST:HEALER")                    -- has a healer
Group(2, "WARRIOR:TANK MAGE:DAMAGER")                     -- needs one
Group(3, "WARRIOR:TANK PRIEST:healer")                    -- its healer only listed as one
Group(4, "WARRIOR:TANK PRIEST:?")                         -- a priest with no role set
Group(5, "MAGE:? ROGUE:?"); COUNTS[5] = { TANK_REMAINING = 1, HEALER_REMAINING = 0, DAMAGER_REMAINING = 1 } -- the game says no healer
Group(6, "MAGE:DAMAGER ROGUE:DAMAGER HUNTER:DAMAGER")     -- all its damage
Group(7, "MAGE:? ROGUE:?"); COUNTS[7] = { TANK_REMAINING = 0, HEALER_REMAINING = 0, DAMAGER_REMAINING = 0 } -- it doesn't say
local function Rank(...)
  local roles = { ... }
  ns.Me = function() return { class = "SHAMAN", level = 20, roles = roles } end
  local list = {}
  for id = 1, 7 do list[id] = ns.ReadGroup(id) end
  local shown, hidden, why = ns.RankGroups(list)
  local by = {}
  for i, g in ipairs(shown) do by[g.id] = g; g.at = i end
  return by, shown, hidden, why
end

local by, shown, hidden, why = Rank("HEALER")
EXPECT("1.1 nothing is hidden for its seats", #shown == 7 and hidden == 0, #shown .. " " .. hidden)
for _, id in ipairs({ 1, 3, 5 }) do
  EXPECT("1.2 healer: group " .. id .. " has one, so 0% at the bottom", by[id].desire == 0 and by[id].at >= 5, by[id].desire .. "% at " .. by[id].at)
  EXPECT("1.3 group " .. id .. " says why", by[id].tags:find("^no healer seat") ~= nil, by[id].tags)
end
for _, id in ipairs({ 2, 4, 6, 7 }) do EXPECT("1.4 healer: group " .. id .. " keeps its place", by[id].desire > 0 and by[id].at <= 4, by[id].desire) end
EXPECT("1.5 counted for the footer", why.seat == 3, why.seat)
EXPECT("1.6 a priest with no role set may be the healer", by[4].tags:find("priest may be the healer") and by[4].desire < by[2].desire, by[4].tags)
table.sort(shown, ns.ByPin(ns.SORTS.name))
EXPECT("1.7 still at the bottom sorted by name", shown[4].fits and not shown[5].fits)

by = Rank("TANK")
EXPECT("2.1 tank: a group with a tank is at 0%", by[1].desire == 0 and by[2].desire == 0)
EXPECT("2.2 tank: one without keeps its place", by[6].desire > 0)
by = Rank("DAMAGER")
EXPECT("3.1 damage: three damage dealers leave no damage seat", by[6].desire == 0 and by[6].tags:find("^no damage seat") ~= nil, by[6].tags)
EXPECT("3.2 damage: others keep their place", by[1].desire > 0)
by = Rank("HEALER", "DAMAGER")
EXPECT("4 two roles: a seat for either will do", by[1].desire > 0 and by[1].role == "DAMAGER" and by[6].role == "HEALER", by[1].desire)
