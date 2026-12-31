-- Who can wield what (Items.lua's CanEquip, Data.lua's GEAR): rogues use one-handed axes in WoW Forever, not two-handed.
UnitClass, UnitLevel = function() return "Rogue", "ROGUE" end, function() return 20 end
DraftPickDB, DraftPickCharDB = {}, {}
local ns = setmetatable({}, { __index = function() return function() end end })
LOAD_FILES({ "Data.lua", "Items.lua" }, ns)
local one = { weapon = "axe", slot = "INVTYPE_WEAPON", stats = { AGI = 5 } }
local two = { weapon = "axe", slot = "INVTYPE_2HWEAPON", stats = { AGI = 5 } }
EXPECT("1.1 a rogue can use a one-handed axe", ns.CanEquip("ROGUE", one))
EXPECT("1.2 and wants it", ns.GEAR.ROGUE.melee.weapons.axe == 1)
EXPECT("1.3 not a two-handed one", not ns.CanEquip("ROGUE", two))
EXPECT("1.4 others as before", ns.CanEquip("WARRIOR", two) and not ns.CanEquip("MAGE", one) and not ns.CanEquip("DRUID", one))
