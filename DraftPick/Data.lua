-- Draft Pick: game data for ranking. Gear overlap between classes (least competition),
-- what each class brings (best group), dungeon traits, and the gray-mob level rule.
local _, ns = ...

-- Armor a class collects at a level (Classic rules: mail at 40 for hunters and shamans,
-- plate at 40 for warriors and paladins).
local function Armor(class, level)
    if class == "MAGE" or class == "PRIEST" or class == "WARLOCK" then return "cloth" end
    if class == "ROGUE" or class == "DRUID" then return "leather" end
    if class == "HUNTER" or class == "SHAMAN" then return level >= 40 and "mail" or "leather" end
    return level >= 40 and "plate" or "mail" -- WARRIOR, PALADIN
end

local STATS = {
    MAGE = { INT = true }, WARLOCK = { INT = true }, PRIEST = { INT = true },
    DRUID = { AGI = true, INT = true }, ROGUE = { AGI = true }, HUNTER = { AGI = true },
    SHAMAN = { INT = true, STR = true }, WARRIOR = { STR = true }, PALADIN = { STR = true },
}
local WEAPONS = {
    MAGE = { staff = 1, dagger = 1, wand = 1 }, WARLOCK = { staff = 1, dagger = 1, wand = 1 },
    PRIEST = { staff = 1, mace = 1, wand = 1 }, DRUID = { staff = 1, mace = 1 },
    ROGUE = { dagger = 1, sword = 1, fist = 1 }, HUNTER = { bow = 1, gun = 1, polearm = 1 },
    SHAMAN = { mace = 1, axe = 1 }, WARRIOR = { sword = 1, axe = 1, mace = 1, polearm = 1 },
    PALADIN = { mace = 1, sword = 1 },
}
local function Shares(a, b)
    for k in pairs(a or {}) do if b and b[k] then return true end end
    return false
end

-- How much two characters want the same loot: same armor 2, same main stat 1, same weapons 1.
function ns.Competition(classA, levelA, classB, levelB)
    local score = Armor(classA, levelA) == Armor(classB, levelB) and 2 or 0
    if Shares(STATS[classA], STATS[classB]) then score = score + 1 end
    if Shares(WEAPONS[classA], WEAPONS[classB]) then score = score + 1 end
    return score
end
ns.Armor = Armor

-- Damage kind: 1 = fully that kind; hybrids count half for both.
ns.PHYSICAL = { WARRIOR = 1, ROGUE = 1, HUNTER = 1, PALADIN = 0.5, SHAMAN = 0.5, DRUID = 0.5 }
ns.CASTER = { MAGE = 1, WARLOCK = 1, PRIEST = 0.5, SHAMAN = 0.5, DRUID = 0.5 }

-- Built-in traits for well-known Classic dungeons, matched on the activity name. Forever's
-- own dungeons aren't here: set their damage preference from the board, and it's saved.
-- undead: Shackle Undead (priests) and paladins help. humanoid: Polymorph and Sap help.
-- needs: a class the run needs (Dire Maul's locked doors open to a rogue's lockpicking).
ns.DUNGEONS = {
    { match = "Stratholme", undead = true },
    { match = "Scholomance", undead = true },
    { match = "Razorfen Downs", undead = true },
    { match = "Scarlet Monastery", humanoid = true },
    { match = "Deadmines", humanoid = true },
    { match = "Stockade", humanoid = true },
    { match = "Blackrock Depths", humanoid = true },
    { match = "Dire Maul", needs = { ROGUE = "the locked doors" } },
}

function ns.DungeonTraits(name)
    if type(name) ~= "string" then return nil end
    for _, d in ipairs(ns.DUNGEONS) do
        if name:find(d.match, 1, true) then return d end
    end
    return nil
end

-- Highest mob level that's gray (no XP) for a character of this level (Classic rule).
function ns.GrayLevel(level)
    if level <= 5 then return 0 end
    if level <= 39 then return level - 5 - math.floor(level / 10) end
    return level - 1 - math.floor(level / 5)
end
