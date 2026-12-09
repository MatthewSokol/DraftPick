-- Draft Pick: the target group for the current mode. Five slots (tank, healer, three
-- damage). Your group's members are fixed points: each takes a slot of their role. In Best
-- group, each slot also has the ideal class for the dungeon; a member who isn't it keeps the
-- slot and the ideal shows faded and crossed out. Open slots get the best class around the
-- group you have (DESIGN 9).
local _, ns = ...

local SLOTS = { "TANK", "HEALER", "DAMAGER", "DAMAGER", "DAMAGER" }
-- How well each class fills a role in Classic (0 best). Only these classes can take it.
ns.ROLE_FIT = {
    TANK = { WARRIOR = 0, DRUID = 0.5, PALADIN = 1.5 },
    HEALER = { PRIEST = 0, DRUID = 0.5, SHAMAN = 0.5, PALADIN = 0.5 },
    DAMAGER = { WARRIOR = 0, ROGUE = 0, HUNTER = 0, MAGE = 0, WARLOCK = 0, PALADIN = 1, SHAMAN = 1, DRUID = 1, PRIEST = 1.5 },
}
local ORDER = { "WARRIOR", "PRIEST", "ROGUE", "MAGE", "HUNTER", "WARLOCK", "DRUID", "SHAMAN", "PALADIN" }

local function SlotScore(least, class, role, level, party, ctx)
    local s
    if least then s = ns.LeastScore(class, level, party)
    else s = ns.BestScore(class, level, party, ctx) + 2 * ns.ROLE_FIT[role][class] end
    return s + 1.5 * ns.CountClass(party, class) -- variety: a second of a class adds less
end

local function Pick(least, role, level, party, ctx)
    local best, bestScore
    for _, class in ipairs(ORDER) do
        if ns.ROLE_FIT[role][class] then
            local s = SlotScore(least, class, role, level, party, ctx)
            if not bestScore or s < bestScore then best, bestScore = class, s end
        end
    end
    return best
end

-- The role a member without an assigned role most likely plays: the free one their class fills best.
local function GuessRole(class, free)
    local best, fit
    for _, role in ipairs({ "DAMAGER", "HEALER", "TANK" }) do
        local f = ns.ROLE_FIT[role][class]
        if free[role] and f and (not fit or f < fit) then best, fit = role, f end
    end
    return best
end

local LIST_ROLE = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }

-- slots: { role, ideal (Best group only), member (a fixed point) or pick, count (players on the board) }
function ns.TargetComp(list)
    local least, party, ctx = ns.Mode() == "least", ns.ReadParty(), ns.RankContext()
    local level = UnitLevel("player") or 1
    local slots = {}
    for i, role in ipairs(SLOTS) do slots[i] = { role = role } end

    if not least then -- the ideal group for the dungeon, ignoring who you have
        local virtual = {}
        for _, sl in ipairs(slots) do
            sl.ideal = Pick(false, sl.role, level, virtual, ctx)
            virtual[#virtual + 1] = { class = sl.ideal, level = level, relation = "other" }
        end
    end

    local function Free(role)
        for _, sl in ipairs(slots) do
            if not sl.member and sl.role == role then return sl end
        end
    end
    local function Place(m, role)
        local target
        for _, sl in ipairs(slots) do -- a slot whose ideal is this class first
            if not sl.member and sl.role == role and sl.ideal == m.class then target = sl; break end
        end
        target = target or Free(role)
        if not target then -- more of a role than the group has slots for: any free slot
            for _, sl in ipairs(slots) do if not sl.member then target = sl; break end end
        end
        if target then target.member = m end
    end
    for _, m in ipairs(party) do if m.role then Place(m, m.role) end end
    for _, m in ipairs(party) do
        if not m.role then
            local free = {}
            for _, sl in ipairs(slots) do if not sl.member then free[sl.role] = true end end
            Place(m, GuessRole(m.class, free) or "DAMAGER")
        end
    end

    local virtual = {}
    for _, m in ipairs(party) do virtual[#virtual + 1] = m end
    for _, sl in ipairs(slots) do
        if not sl.member then
            sl.pick = Pick(least, sl.role, level, virtual, ctx)
            virtual[#virtual + 1] = { class = sl.pick, level = level, relation = "other" }
            local n, key = 0, LIST_ROLE[sl.role]
            for _, s in ipairs(list or {}) do if s.class == sl.pick and s[key] then n = n + 1 end end
            sl.count = n
        end
    end
    return slots
end
