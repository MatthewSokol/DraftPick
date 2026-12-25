-- Draft Pick: what a player would be the only one of in your group, for the Msg template's
-- {need}: their class ("a Mage"), else their role ("a healer"), else how they deal damage ("a
-- caster DPS"). Nothing they'd be the only one of: "another DPS".
local _, ns = ...

local ROLE_WORD = { TANK = "tank", HEALER = "healer", DAMAGER = "DPS" }
local OFFERS = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }

function ns.ClassWord(class)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or tostring(class):lower()
end

local function A(word) return (word:find("^[AEIOUaeiou]") and "an " or "a ") .. word end

-- The seat they'd take: the one the board ranked them for, else the first open one they offer.
local function Seat(s, comp)
    if s.role then return s.role end
    for _, sl in ipairs(comp.slots) do
        if not sl.member and s[OFFERS[sl.role]] and ns.ROLE_FIT[sl.role][s.class] then return sl.role end
    end
    return (s.tank and "TANK") or (s.healer and "HEALER") or "DAMAGER"
end

-- s: a solo player. comp: ns.BuildComp's (comp.fixed is you and your group, roles settled).
function ns.NeedText(s, comp)
    comp = comp or ns.BuildComp()
    local role = Seat(s, comp)
    local kinds = ns.Kinds(s.class, role, s.tank)
    local classTaken, roleTaken, kindTaken = false, false, {}
    for _, m in ipairs(comp.fixed) do
        if m.class == s.class then classTaken = true end
        if m.role == role then
            roleTaken = true
            for kind, chance in pairs(m.kinds or {}) do if chance > 0 then kindTaken[kind] = true end end
        end
    end
    if not classTaken then return A(ns.ClassWord(s.class)) end
    if not roleTaken then return A(ROLE_WORD[role]) end
    -- Said only when it's sure: a druid or shaman may play melee or caster (Data.lua ns.Kinds).
    local kind, chance = next(kinds)
    if role == "DAMAGER" and chance == 1 and not kindTaken[kind] then return A(kind .. " DPS") end
    return "another " .. ROLE_WORD[role]
end
