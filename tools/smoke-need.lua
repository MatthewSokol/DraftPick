-- The Msg template's {need} (Need.lua): class, else role, else kind of damage, else "another".
LOCALIZED_CLASS_NAMES_MALE = { MAGE = "Mage", PRIEST = "Priest", WARRIOR = "Warrior", DRUID = "Druid", ROGUE = "Rogue", HUNTER = "Hunter" }
UnitClass = function() return "Priest", "PRIEST" end
UnitLevel = function() return 20 end
DraftPickDB = {}
local ns = { Readable = function() return true end }
ns.ROLE_FIT = { TANK = { WARRIOR = 0, DRUID = 1 }, HEALER = { PRIEST = 0, DRUID = 1 },
  DAMAGER = { WARRIOR = 0, ROGUE = 0, HUNTER = 0, MAGE = 0, DRUID = 1, PRIEST = 1 } }
LOAD_FILES({ "Data.lua", "Need.lua", "Actions.lua" }, ns)

-- "WARRIOR:TANK MAGE:DAMAGER" -> a comp with those members and the other seats open
local function Comp(text)
  local comp, left = { fixed = {}, slots = {} }, { TANK = 1, HEALER = 1, DAMAGER = 3 }
  for class, role in text:gmatch("(%u+):(%u+)") do
    local m = { class = class, role = role, kinds = ns.Kinds(class, role) }
    comp.fixed[#comp.fixed + 1] = m
    comp.slots[#comp.slots + 1] = { role = role, member = m }
    left[role] = left[role] - 1
  end
  for _, role in ipairs({ "TANK", "HEALER", "DAMAGER" }) do
    for _ = 1, left[role] do comp.slots[#comp.slots + 1] = { role = role } end
  end
  return comp
end
local function Check(group, s, want)
  local got = ns.NeedText(s, Comp(group))
  EXPECT(want .. " (" .. s.class .. " joins " .. group .. ")", got == want, got)
end
Check("PRIEST:HEALER", { class = "MAGE", dps = true }, "a Mage")
Check("PRIEST:HEALER", { class = "WARRIOR", tank = true, role = "TANK" }, "a Warrior") -- class before role
Check("WARRIOR:DAMAGER", { class = "WARRIOR", tank = true, dps = true, role = "TANK" }, "a tank")
Check("PRIEST:DAMAGER", { class = "PRIEST", healer = true }, "a healer") -- no ranked seat: the open one they offer
Check("PRIEST:HEALER", { class = "PRIEST", dps = true }, "a DPS")
Check("PRIEST:HEALER ROGUE:DAMAGER", { class = "PRIEST", dps = true }, "a caster DPS")
Check("WARRIOR:TANK MAGE:DAMAGER", { class = "WARRIOR", dps = true }, "a melee DPS")
Check("PRIEST:HEALER MAGE:DAMAGER", { class = "PRIEST", dps = true }, "another DPS")
Check("MAGE:DAMAGER", { class = "MAGE", dps = true }, "another DPS")
Check("DRUID:HEALER ROGUE:DAMAGER", { class = "DRUID", dps = true }, "another DPS") -- melee or caster: not known
Check("PRIEST:HEALER DRUID:DAMAGER", { class = "PRIEST", dps = true }, "another DPS") -- the druid may be a caster

ns.BuildComp = function() return Comp("PRIEST:HEALER") end
local mage = { name = "Bob-Realm", class = "MAGE", level = 21, dps = true }
EXPECT("the default template", ns.FillTemplate(mage) == "Hi Bob! We're heading to a dungeon and we need a Mage. Want an invite?", ns.FillTemplate(mage))
DraftPickDB.template = "{class} {level}?"
EXPECT("a template with {class} still works", ns.FillTemplate(mage) == "Mage 21?", ns.FillTemplate(mage))
