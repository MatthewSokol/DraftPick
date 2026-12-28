-- My role (Party.lua): reads and sets the Group Finder's own roles; the tour only changes a copy.
local native, sets, refuse, demo = { tank = false, healer = true, dps = false }, 0, false, false
C_LFGListRoles = {
  GetRoles = function() return native end,
  SetRoles = function(r) if refuse then return false end; native, sets = r, sets + 1; return true end,
}
UnitClass = function() return "Shaman", "SHAMAN" end
UnitLevel = function() return 20 end
DraftPickCharDB = {}
local ns = { Readable = function() return true end, IsDemo = function() return demo end }
ns.ROLE_FIT = { TANK = {}, HEALER = { SHAMAN = 0 }, DAMAGER = { SHAMAN = 1 } }
LOAD_FILES({ "Party.lua" }, ns)
local function Roles() return table.concat(ns.Me().roles, " ") end

EXPECT("1 follows the Group Finder's roles", Roles() == "HEALER", Roles())
EXPECT("2.1 ticking a role sets it in the Group Finder", ns.SetListedRole("dps", true) and native.dps and native.healer)
EXPECT("2.2 and ranks by both", Roles() == "HEALER DAMAGER", Roles())
native = { tank = false, healer = false, dps = true }
EXPECT("3 a change made in the Group Finder is picked up", Roles() == "DAMAGER", Roles())
refuse = true
EXPECT("4 a refused change is reported, nothing changes", ns.SetListedRole("healer", true) == false and not native.healer)
refuse, demo = false, true
local before = sets
EXPECT("5.1 the tour changes its copy", ns.SetListedRole("healer", true) and Roles() == "HEALER DAMAGER", Roles())
EXPECT("5.2 never the real setting", sets == before and not native.healer)
demo, DraftPickCharDB = false, {}
EXPECT("6 none ticked: every role the class plays", (function() native = {}; return Roles() end)() == "HEALER DAMAGER", Roles())
C_LFGListRoles = nil
EXPECT("7 no such API: no error, no change", ns.ListedRoles() == nil and ns.SetListedRole("dps", true) == false)
