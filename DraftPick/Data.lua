-- Draft Pick: game data for ranking. What gear each class wants by how it plays (gear
-- competition), same-class clashes, damage kinds, dungeon traits and the gray-mob level rule.
local _, ns = ...

-- Armor a class collects at a level (Classic: mail at 40 for hunters and shamans, plate at
-- 40 for warriors and paladins).
local function Armor(class, level)
    if class == "MAGE" or class == "PRIEST" or class == "WARLOCK" then return "cloth" end
    if class == "ROGUE" or class == "DRUID" then return "leather" end
    if class == "HUNTER" or class == "SHAMAN" then return (level or 1) >= 40 and "mail" or "leather" end
    return (level or 1) >= 40 and "plate" or "mail" -- WARRIOR, PALADIN
end
ns.Armor = Armor

-- What each class wants by how it plays it: main stats (weights) and weapon types.
-- melee: strength and agility; ranged: hunters; caster: intellect (damage or healing).
local GEAR = {
    WARRIOR = { melee = { stats = { STR = 1, AGI = 0.5 }, weapons = { sword = 1, axe = 1, mace = 1, polearm = 1, dagger = 1, fist = 1 } } },
    ROGUE = { melee = { stats = { AGI = 1, STR = 0.5 }, weapons = { dagger = 1, sword = 1, fist = 1, mace = 1 } } },
    HUNTER = { ranged = { stats = { AGI = 1, INT = 0.25 }, weapons = { bow = 1, gun = 1, crossbow = 1, polearm = 1, axe = 1, sword = 1, staff = 1 } } },
    PALADIN = {
        melee = { stats = { STR = 1 }, weapons = { mace = 1, sword = 1, axe = 1, polearm = 1 } },
        caster = { stats = { INT = 1 }, weapons = { mace = 1, sword = 1 } },
    },
    DRUID = {
        melee = { stats = { AGI = 1, STR = 1 }, weapons = { staff = 1, mace = 1 } },
        caster = { stats = { INT = 1 }, weapons = { staff = 1, mace = 1, dagger = 1 } },
    },
    SHAMAN = {
        melee = { stats = { STR = 1, AGI = 0.5 }, weapons = { axe = 1, mace = 1 } },
        caster = { stats = { INT = 1 }, weapons = { mace = 1, staff = 1, dagger = 1 } },
    },
    PRIEST = { caster = { stats = { INT = 1 }, weapons = { staff = 1, mace = 1, dagger = 1, wand = 1 } } },
    MAGE = { caster = { stats = { INT = 1 }, weapons = { staff = 1, dagger = 1, sword = 1, wand = 1 } } },
    WARLOCK = { caster = { stats = { INT = 1 }, weapons = { staff = 1, dagger = 1, sword = 1, wand = 1 } } },
}
ns.GEAR = GEAR

-- How a class plays a role: { kind = likelihood }. Healers are casters, tanks melee, paladin
-- damage is melee (retribution). Druid and shaman damage can be melee (feral, enhancement)
-- or caster (balance, elemental): half each, unless a druid also offers to tank (feral).
-- No role known: half each for the hybrids.
function ns.Kinds(class, role, offersTank)
    local g = GEAR[class]
    if not g then return {} end
    if g.melee and g.caster then
        if role == "HEALER" then return { caster = 1 } end
        if role == "TANK" then return { melee = 1 } end
        if role == "DAMAGER" and (class == "PALADIN" or (class == "DRUID" and offersTank)) then return { melee = 1 } end
        return { melee = 0.5, caster = 0.5 }
    end
    return { [next(g)] = 1 }
end

local function Overlap(a, b)
    local o = 0
    for stat, w in pairs(a) do if b[stat] then o = o + math.min(w, b[stat]) end end
    return math.min(o, 1)
end

local function SharesWeapon(a, b)
    for w in pairs(a) do if b[w] then return true end end
    return false
end

-- Two kinds that want the same stats compete for rings, necks, cloaks and trinkets (1), for
-- armor of the same type (2) and for weapons of the same types (1). Different stats: no
-- competition whatever the armor (a resto and a feral druid want different leather).
local function KindCompetition(ca, la, ka, cb, lb, kb)
    local a, b = GEAR[ca] and GEAR[ca][ka], GEAR[cb] and GEAR[cb][kb]
    if not (a and b) then return 0 end
    local o = Overlap(a.stats, b.stats)
    if o == 0 then return 0 end
    local c = o
    if Armor(ca, la) == Armor(cb, lb) then c = c + 2 * o end
    if SharesWeapon(a.weapons, b.weapons) then c = c + o end
    return c
end

-- a, b: { class, level, kinds }. 0 (nothing in common) to 4 (the same gear).
function ns.Competition(a, b)
    local total = 0
    for ka, pa in pairs(a.kinds or {}) do
        for kb, pb in pairs(b.kinds or {}) do
            total = total + pa * pb * KindCompetition(a.class, a.level, ka, b.class, b.level, kb)
        end
    end
    return total
end

-- Two of a class: 1 in the same role, 0.5 in different roles (a druid tank and a druid
-- healer clash least). Their gear competition is counted on its own.
function ns.Duplicate(a, b)
    if a.class ~= b.class then return 0 end
    return (a.role and b.role and a.role ~= b.role) and 0.5 or 1
end

-- Least competition's cost for a second of a class: loot only. Without goals it stands in for
-- the class items and set pieces only that class wants; with goals (GoalsUse.lua) the item
-- lists count those already (class items double), so it's 0. Best group weighs duplicates
-- on its own, for the group's composition.
function ns.LootDuplicate(a, b) return ns.Duplicate(a, b) end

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
