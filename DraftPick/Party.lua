-- Draft Pick: who's in your group, for ranking. Each member's class, level, assigned role
-- and how close they are to you: yourself, a friend, a guildmate or someone already in the
-- group. For you also the roles you lean to (your Group Finder roles, your talents) and how
-- you play (talents), which sharpen your own gear competition, the one that counts most.
local _, ns = ...

local function Relation(unit, guid)
    if UnitIsUnit(unit, "player") then return "self" end
    if ns.Readable(guid) and guid then
        if C_FriendList and C_FriendList.IsFriend and C_FriendList.IsFriend(guid) then return "friend" end
        local ok, bnet = pcall(function()
            return C_BattleNet and C_BattleNet.GetGameAccountInfoByGUID and C_BattleNet.GetGameAccountInfoByGUID(guid)
        end)
        if ok and bnet then return "friend" end -- a Battle.net friend's character
    end
    local name, realm = UnitName(unit)
    if type(name) == "string" and ns.Readable(name) then
        local full = (type(realm) == "string" and ns.Readable(realm) and realm ~= "") and (name .. "-" .. realm) or name
        if ns.IsFavorite(full) then return "favorite" end -- their gear counts like a friend's (Comp.lua)
    end
    if UnitIsInMyGuild and UnitIsInMyGuild(unit) then return "guild" end
    return "party"
end

-- A unit's relation to you: self, friend, favorite, guild or party.
function ns.UnitRelation(unit) return Relation(unit, UnitGUID(unit)) end

local function AssignedRole(unit)
    local r = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
    return (r == "TANK" or r == "HEALER" or r == "DAMAGER") and r or nil
end

-- The roles ticked in the Group Finder ({ tank, healer, dps }: the game's own setting, which
-- the Join tab's My role boxes show and change), or nil. The tour keeps its own copy.
function ns.ListedRoles()
    if ns.IsDemo and ns.IsDemo() and DraftPickCharDB.demoRoles then return DraftPickCharDB.demoRoles end
    local ok, roles = pcall(function() return C_LFGListRoles and C_LFGListRoles.GetRoles() end)
    if not ok or type(roles) ~= "table" or not ns.Readable(roles) then return nil end
    local out = {}
    for _, k in ipairs({ "tank", "healer", "dps" }) do out[k] = ns.Readable(roles[k]) and roles[k] == true end
    return out
end

-- Ticks or clears one of them, as clicking the Group Finder's own box does. false if the game refused.
function ns.SetListedRole(key, on)
    local roles = ns.ListedRoles()
    if not roles then return false end
    roles = { tank = roles.tank, healer = roles.healer, dps = roles.dps }
    roles[key] = on and true or false
    if ns.IsDemo and ns.IsDemo() then DraftPickCharDB.demoRoles = roles; return true end
    local ok, done = pcall(C_LFGListRoles.SetRoles, roles)
    return ok and done ~= false
end

-- The one role ticked in your Group Finder listing, if exactly one.
local function ListedRole()
    local roles = ns.ListedRoles()
    if not roles then return nil end
    local role, n = nil, 0
    if roles.tank then role, n = "TANK", n + 1 end
    if roles.healer then role, n = "HEALER", n + 1 end
    if roles.dps then role, n = "DAMAGER", n + 1 end
    return n == 1 and role or nil
end

-- Points in one of your talent trees (clients differ in how they report it).
local function TreePoints(i)
    local ok, p = pcall(function()
        if C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo then
            local v = select(7, C_SpecializationInfo.GetSpecializationInfo(i))
            if type(v) == "number" then return v end
        end
        if GetTalentTabInfo then
            local a, _, c, _, e = GetTalentTabInfo(i)
            if type(a) == "string" and type(c) == "number" then return c end -- name, icon, points
            if type(e) == "number" then return e end -- id, name, description, icon, points
        end
    end)
    return ok and type(p) == "number" and p or 0
end

-- Talent tree (in each class's tree order) -> the roles you'd likely take, and how you play.
local SPEC = {
    DRUID = { { { "DAMAGER" }, "caster" }, { { "TANK", "DAMAGER" }, "melee" }, { { "HEALER" }, "caster" } },
    SHAMAN = { { { "DAMAGER" }, "caster" }, { { "DAMAGER" }, "melee" }, { { "HEALER" }, "caster" } },
    PALADIN = { { { "HEALER" }, "caster" }, { { "TANK", "DAMAGER" }, "melee" }, { { "DAMAGER" }, "melee" } },
    PRIEST = { { { "HEALER" }, "caster" }, { { "HEALER" }, "caster" }, { { "DAMAGER", "HEALER" }, "caster" } },
    WARRIOR = { { { "DAMAGER" }, "melee" }, { { "DAMAGER" }, "melee" }, { { "TANK" }, "melee" } },
}

local function SelfSpec(class)
    local s = SPEC[class]
    if not s then return nil end
    local best, bestPoints, tie = nil, 0, false
    for i = 1, 3 do
        local p = TreePoints(i)
        if p > bestPoints then best, bestPoints, tie = i, p, false
        elseif p == bestPoints and p > 0 then tie = true end
    end
    if best and not tie then return s[best][1], s[best][2] end
end

-- { { class, level, role, relation, guid, name, prefer, kind, focus }, ... }, you first.
-- role is the assigned one (nil if none). focus: the member whose gear comes first.
function ns.ReadParty()
    local units = { "player" }
    if not IsInRaid() then
        for i = 1, GetNumSubgroupMembers() do units[#units + 1] = "party" .. i end
    end
    local focus = ns.GearFocus()
    local list = {}
    for _, unit in ipairs(units) do
        local _, class = UnitClass(unit)
        if class then
            local guid = UnitGUID(unit)
            local m = { class = class, level = UnitLevel(unit), role = AssignedRole(unit), relation = Relation(unit, guid) }
            if ns.Readable(guid) then m.guid = guid end
            local name = UnitName(unit)
            if ns.Readable(name) then m.name = name end
            m.full = ns.UnitFull(unit)
            if m.relation == "self" then
                local roles, kind = SelfSpec(class)
                m.prefer = {}
                local listed = ListedRole()
                if listed then m.prefer[1] = listed end
                for _, r in ipairs(roles or {}) do m.prefer[#m.prefer + 1] = r end
                m.kind = kind
            end
            m.focus = focus ~= nil and m.guid == focus and m.relation ~= "self"
            list[#list + 1] = m
        end
    end
    return list
end

-- You, for joining a group: { class, level, kind (talents), roles = roles you'd take }.
-- Roles: those ticked in your Group Finder listing, else what your talents suggest, else
-- every role your class can play.
function ns.Me()
    local _, class = UnitClass("player")
    local me = { class = class, level = UnitLevel("player") or 1, roles = {} }
    local talentRoles, kind = SelfSpec(class)
    me.kind = kind
    local listed = ns.ListedRoles()
    local want = {}
    if listed then
        if listed.tank then want[#want + 1] = "TANK" end
        if listed.healer then want[#want + 1] = "HEALER" end
        if listed.dps then want[#want + 1] = "DAMAGER" end
    end
    if #want == 0 then want = talentRoles or {} end
    for _, r in ipairs(want) do
        if ns.ROLE_FIT[r] and ns.ROLE_FIT[r][class] then me.roles[#me.roles + 1] = r end
    end
    if #me.roles == 0 then
        for _, r in ipairs({ "TANK", "HEALER", "DAMAGER" }) do
            if ns.ROLE_FIT[r][class] then me.roles[#me.roles + 1] = r end
        end
    end
    return me
end
