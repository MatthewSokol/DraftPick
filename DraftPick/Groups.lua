-- Draft Pick: joining and merging (DESIGN 12). Group rows sum up their members: level is
-- the average (shown as min-max), distance the members' average closeness (Distance.lua). Merge (in a
-- group) ranks groups whose members would fill your open seats: see ns.RankMerge.
-- When you're solo, the board's Join view ranks the group
-- listings in your search by how well you'd fit them: they have an open seat for a role
-- you play; their members want different gear from you (Least competition) or you round
-- them out for the dungeon (Best group); you'd get kill XP there; they're close. Groups
-- you'd get no kill XP with are hidden (the same setting as for players). Msg whispers the
-- leader your join template; groups can't be invited into or applied to.
local _, ns = ...

local function Field(t, key, kind)
    if type(t) ~= "table" or not ns.Readable(t) then return nil end
    local v = t[key]
    if not ns.Readable(v) or type(v) ~= kind then return nil end
    return v
end

local ROLE_OF = { TANK = "TANK", HEALER = "HEALER", DAMAGER = "DAMAGER" }

-- One group listing with 2 to 4 members, or nil.
function ns.ReadGroup(id)
    if not ns.Readable(id) then return nil end
    local info = C_LFGList.GetSearchResultInfo(id)
    local n = Field(info, "numMembers", "number")
    if not n or n < 2 or n > 4 or Field(info, "isDelisted", "boolean") then return nil end
    local g = { id = id, group = true, size = n, members = {}, counts = { TANK = 0, HEALER = 0, DAMAGER = 0 } }
    local total, assigned = 0, false
    for i = 1, n do
        local p = C_LFGList.GetSearchResultPlayerInfo(id, i)
        local class, level = Field(p, "classFilename", "string"), Field(p, "level", "number")
        if class and level then
            local role = ROLE_OF[Field(p, "assignedRole", "string") or ""]
            if role then g.counts[role], assigned = g.counts[role] + 1, true end
            local m = { class = class, level = level, role = role, relation = "party", zone = Field(p, "areaName", "string") }
            m.kinds = ns.Kinds(class, role)
            g.members[#g.members + 1] = m
            total = total + level
            if Field(p, "isLeader", "boolean") or i == 1 then
                g.name, g.class, g.zone = Field(p, "name", "string"), class, m.zone
            end
        end
    end
    if #g.members == 0 then return nil end
    g.level = math.floor(total / #g.members + 0.5)
    local lo, hi, here, near = 99, 0, 0, 0
    local origin = ns.DistanceOrigin()
    for _, m in ipairs(g.members) do
        lo, hi = math.min(lo, m.level), math.max(hi, m.level)
        local c = ns.Closeness(m.zone, origin)
        near = near + c
        if c >= 1 then here = here + 1 end
    end
    g.levelText = lo == hi and tostring(lo) or (lo .. "-" .. hi)
    g.here, g.distanceFit = here > 0, near / #g.members
    if here > 0 then g.zone = ("%d/%d %s"):format(here, #g.members, origin.mine and "in your zone" or "near") end
    g.rolesKnown = assigned
    local ids = Field(info, "activityIDs", "table")
    local act = ids and ns.Readable(ids) and ids[1]
    local a = act and C_LFGList.GetActivityInfoTable(act)
    g.minLevel = Field(a, "minLevelSuggestion", "number")
    return g
end

function ns.ReadAllGroups()
    local list = {}
    local results = LFGBrowseFrame and LFGBrowseFrame.results
    if type(results) ~= "table" or not ns.Readable(results) then return list end
    for _, id in ipairs(results) do
        local g = ns.ReadGroup(id)
        if g then list[#list + 1] = g end
    end
    return list
end

-- Roles still open in a group: a tank and a healer if they have none, damage while there's
-- a seat beyond those. Nobody's role assigned: every role is open.
local function OpenRoles(g)
    if not g.rolesKnown then return { TANK = true, HEALER = true, DAMAGER = true } end
    local c, seats = g.counts, 5 - g.size
    local tank, healer = c.TANK == 0, c.HEALER == 0
    return { TANK = tank, HEALER = healer, DAMAGER = seats > (tank and 1 or 0) + (healer and 1 or 0) }
end

local ROLE_TEXT = { TANK = "tank", HEALER = "healer", DAMAGER = "damage dealer" }

-- Your score with group g in a mode (lower is better), and the role you'd take.
local function ScoreFor(g, me, least, ctx, open)
    local best, bestRole, bestX
    local try = {}
    for _, r in ipairs(me.roles) do if open[r] then try[#try + 1] = r end end
    local fits = #try > 0
    if not fits then try = me.roles end
    for _, r in ipairs(try) do
        local x = { class = me.class, level = me.level, role = r, kinds = me.kind and { [me.kind] = 1 } or ns.Kinds(me.class, r) }
        local cost
        if least then -- only your gear: what the members want of it, and a second of your class
            cost = 0
            for _, m in ipairs(g.members) do cost = cost + ns.Competition(x, m) + 1.5 * ns.Duplicate(x, m) end
        else
            cost = ns.SlotCost(false, x, g.members, ctx)
        end
        if not best or cost < best then best, bestRole, bestX = cost, r, x end
    end
    return best, bestRole, bestX, fits
end

-- Ranks group listings for you. Returns the shown list (most desirable first) and how many
-- were hidden (no kill XP for you in their dungeon).
function ns.RankGroups(list)
    local me, ctx, least = ns.Me(), ns.RankContext(), ns.Mode() == "least"
    local shown, hidden = {}, 0
    local filter = ns.XPFilter()
    for _, g in ipairs(list) do
        if filter ~= "off" and g.minLevel and g.minLevel > 0 and ns.GrayLevel(me.level) >= g.minLevel then
            hidden = hidden + 1
        else
            local open = OpenRoles(g)
            g.score, g.role, g.x, g.fits = ScoreFor(g, me, least, ctx, open)
            g.otherScore = ScoreFor(g, me, not least, ctx, open)
            g.levelFit = math.max(0, 1 - math.abs(g.level - me.level) / 8)
            g.utility = ns.Utility(me, { fixed = g.members, ctx = ctx })
            local tags = {}
            tags[#tags + 1] = g.fits and ("needs a " .. ROLE_TEXT[g.role]) or "no seat for your roles"
            local worst, same = 0, false
            for _, m in ipairs(g.members) do
                worst = math.max(worst, ns.Competition(g.x, m))
                if m.class == me.class then same = true end
            end
            tags[#tags + 1] = worst == 0 and "no gear overlap" or (worst >= 2 and "wants your gear" or nil)
            if same then tags[#tags + 1] = "same class" end
            tags[#tags + 1] = g.size .. "/5"
            g.tags = table.concat(tags, ", ")
            shown[#shown + 1] = g
        end
    end
    ns.Desire(shown, { fixed = {}, ctx = ctx })
    table.sort(shown, ns.SORTS.desire)
    return shown, hidden
end

-- Merge: seats for a group's members among your open slots. Assigned roles take a slot of
-- that role (a second tank or healer may take a damage slot if their class can deal
-- damage); members without a role take any open slot their class plays, best fit first.
-- Returns { { member, role } } or nil when they don't fit.
local function Seat(g, open)
    if g.size > #open then return nil end
    local free, out = {}, {}
    for i, r in ipairs(open) do free[i] = r end
    local function Take(role)
        for i, r in ipairs(free) do if r == role then table.remove(free, i); return role end end
    end
    local loose = {}
    for _, m in ipairs(g.members) do
        if m.role then
            local r = Take(m.role) or (ns.ROLE_FIT.DAMAGER[m.class] and Take("DAMAGER"))
            if not r then return nil end
            out[#out + 1] = { member = m, role = r }
        else
            loose[#loose + 1] = m
        end
    end
    for _, m in ipairs(loose) do
        local best, fit
        for _, r in ipairs(free) do
            local f = ns.ROLE_FIT[r][m.class]
            if f and (not fit or f < fit) then best, fit = r, f end
        end
        if not best then return nil end
        Take(best)
        out[#out + 1] = { member = m, role = best }
    end
    return out
end

local function MergeScore(seats, comp, least)
    local group, cost = {}, 0
    for i, m in ipairs(comp.fixed) do group[i] = m end
    for _, s in ipairs(seats) do
        local x = { class = s.member.class, level = s.member.level, role = s.role, relation = "future",
            kinds = ns.Kinds(s.member.class, s.role) }
        cost = cost + ns.SlotCost(least, x, group, comp.ctx)
        group[#group + 1] = x
    end
    return cost, group
end

-- Ranks group listings to merge with your group (comp: ns.BuildComp()). Returns the shown
-- list (most desirable first) and how many were hidden (too big, or no seats for them).
function ns.RankMerge(list, comp)
    local open, total, n = {}, 0, 0
    for _, sl in ipairs(comp.slots) do if not sl.member then open[#open + 1] = sl.role end end
    for _, m in ipairs(comp.fixed) do total, n = total + (m.level or 0), n + 1 end
    local ours = n > 0 and total / n or (UnitLevel("player") or 1)
    local shown, hidden = {}, 0
    for _, g in ipairs(list) do
        local seats = Seat(g, open)
        if not seats then
            hidden = hidden + 1
        else
            local group
            g.score, group = MergeScore(seats, comp, comp.least)
            g.otherScore = MergeScore(seats, comp, not comp.least)
            g.fits = true
            g.levelFit = math.max(0, 1 - math.abs(g.level - ours) / 8)
            local u = 0
            for _, s in ipairs(seats) do u = u + ns.Utility(s.member, { fixed = comp.fixed, ctx = comp.ctx }) end
            g.utility = math.min(u, 1)
            local roles, worst = {}, 0
            for _, s in ipairs(seats) do roles[#roles + 1] = ROLE_TEXT[s.role] end
            local me
            for _, m in ipairs(comp.fixed) do if m.relation == "self" then me = m end end
            for i = #comp.fixed + 1, #group do
                if me then worst = math.max(worst, ns.Competition(group[i], me)) end
            end
            local tags = { "fills " .. table.concat(roles, ", ") }
            for _, s in ipairs(seats) do
                if s.member.role and s.member.role ~= s.role then
                    tags[#tags + 1] = "their " .. ROLE_TEXT[s.member.role] .. " would " .. (s.role == "DAMAGER" and "deal damage" or ROLE_TEXT[s.role])
                end
            end
            tags[#tags + 1] = worst == 0 and "no gear overlap with you" or (worst >= 2 and "wants your gear" or nil)
            tags[#tags + 1] = (#comp.fixed + g.size) .. "/5 together"
            g.tags = table.concat(tags, ", ")
            shown[#shown + 1] = g
        end
    end
    ns.Desire(shown, comp)
    table.sort(shown, ns.SORTS.desire)
    return shown, hidden
end
