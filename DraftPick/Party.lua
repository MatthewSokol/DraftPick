-- Draft Pick: who's in your group, for ranking. Each member's class, level, assigned role
-- and how close they are to you: yourself, a friend, a guildmate or someone else.
local _, ns = ...

ns.WEIGHT = { self = 3, friend = 2, guild = 1, other = 0 } -- least competition (DESIGN 2.2)

local function Relation(unit)
    if UnitIsUnit(unit, "player") then return "self" end
    local guid = UnitGUID(unit)
    if guid and C_FriendList and C_FriendList.IsFriend and C_FriendList.IsFriend(guid) then return "friend" end
    if UnitIsInMyGuild and UnitIsInMyGuild(unit) then return "guild" end
    return "other"
end

local function Role(unit)
    local r = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
    return (r == "TANK" or r == "HEALER" or r == "DAMAGER") and r or nil
end

-- { { class, level, role, relation }, ... }, you first.
function ns.ReadParty()
    local units = { "player" }
    if not IsInRaid() then
        for i = 1, GetNumSubgroupMembers() do units[#units + 1] = "party" .. i end
    end
    local list = {}
    for _, unit in ipairs(units) do
        local _, class = UnitClass(unit)
        if class then
            list[#list + 1] = { class = class, level = UnitLevel(unit), role = Role(unit), relation = Relation(unit) }
        end
    end
    return list
end

-- Roles the group still needs, worked out from assigned roles (1 tank, 1 healer, the rest
-- damage). Nil when nobody has a role assigned: then the board's Need toggles decide.
function ns.AutoNeeds(party)
    local have, assigned = { TANK = 0, HEALER = 0, DAMAGER = 0 }, false
    for _, m in ipairs(party) do
        if m.role then have[m.role] = have[m.role] + 1; assigned = true end
    end
    if not assigned then return nil end
    local open = 5 - #party
    return {
        tank = have.TANK == 0, healer = have.HEALER == 0,
        dps = open > (have.TANK == 0 and 1 or 0) + (have.HEALER == 0 and 1 or 0),
    }
end
