-- Draft Pick: joining and merging (DESIGN 12). Group rows sum up their members: level is
-- the average (shown as min-max), distance the members' average closeness (Distance.lua). Merge (in a
-- group) ranks groups whose members would fill your open seats: see ns.RankMerge.
-- When you're solo, the board's Join view ranks the group
-- listings in your search by how well you'd fit them: they have an open seat for a role
-- you play; their members want different gear from you (Loot) or you round them out for
-- the dungeon (Group makeup); you'd get kill XP there; they're close. Groups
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

-- A member's role: the one set in their group, else the one they listed for (if only one).
local function MemberRole(p)
    local role = ROLE_OF[Field(p, "assignedRole", "string") or ""]
    if role then return role end
    local listed = Field(p, "lfgRoles", "table")
    local t, h, d = Field(listed, "tank", "boolean"), Field(listed, "healer", "boolean"), Field(listed, "dps", "boolean")
    if (t and 1 or 0) + (h and 1 or 0) + (d and 1 or 0) ~= 1 then return nil end
    return (t and "TANK") or (h and "HEALER") or "DAMAGER"
end

-- The roles the game itself says a listing has no room for ({ HEALER = true }). All three at
-- once can't be (there's a seat left), so that means it doesn't say.
local function ClosedRoles(id)
    local c = C_LFGList.GetSearchResultMemberCounts and C_LFGList.GetSearchResultMemberCounts(id)
    local out, n = {}, 0
    for role in pairs(ROLE_OF) do
        if Field(c, role .. "_REMAINING", "number") == 0 then out[role], n = true, n + 1 end
    end
    return n < 3 and out or {}
end

-- One group listing with 2 to 4 members, or nil.
function ns.ReadGroup(id)
    if not ns.Readable(id) then return nil end
    local info = C_LFGList.GetSearchResultInfo(id)
    local n = Field(info, "numMembers", "number")
    if not n or n < 2 or n > 4 or Field(info, "isDelisted", "boolean") then return nil end
    local g = { id = id, group = true, size = n, members = {}, counts = { TANK = 0, HEALER = 0, DAMAGER = 0 } }
    local assigned = false
    for i = 1, n do
        local p = C_LFGList.GetSearchResultPlayerInfo(id, i)
        local class, level = Field(p, "classFilename", "string"), Field(p, "level", "number")
        if class and level then
            local role = MemberRole(p)
            if role then g.counts[role], assigned = g.counts[role] + 1, true end
            local m = { class = class, level = level, role = role, relation = "party", zone = Field(p, "areaName", "string"),
                name = Field(p, "name", "string") }
            m.kinds = ns.Kinds(class, role)
            g.members[#g.members + 1] = m
            if Field(p, "isLeader", "boolean") or i == 1 then
                g.name, g.class, g.zone = Field(p, "name", "string"), class, m.zone
            end
        end
    end
    if #g.members == 0 then return nil end
    g.rolesKnown, g.closed = assigned, ClosedRoles(id)
    ns.SummarizeGroup(g)
    g.activities = ns.ReadActivities(info)
    local ids = Field(info, "activityIDs", "table")
    local act = ids and ns.Readable(ids) and ids[1]
    local a = act and C_LFGList.GetActivityInfoTable(act)
    g.minLevel = Field(a, "minLevelSuggestion", "number")
    g.maxLevel = Field(a, "maxLevelSuggestion", "number")
    return g
end

-- A group's level (average, and min-max as text), top level and closeness, from its members.
function ns.SummarizeGroup(g)
    local total = 0
    for _, m in ipairs(g.members) do total = total + m.level end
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
    g.top = hi
    g.here, g.distanceFit = here > 0, near / #g.members
    if here > 0 then g.zone = ("%d/%d %s"):format(here, #g.members, origin.mine and "in your zone" or "near") end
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
-- a seat beyond those. Nobody's role known: every role is open, but for what the game says.
local function OpenRoles(g)
    local shut = g.closed or {}
    if not g.rolesKnown then return { TANK = not shut.TANK, HEALER = not shut.HEALER, DAMAGER = not shut.DAMAGER } end
    local c, seats = g.counts, 5 - g.size
    local tank, healer = c.TANK == 0 and not shut.TANK, c.HEALER == 0 and not shut.HEALER
    return { TANK = tank, HEALER = healer, DAMAGER = not shut.DAMAGER and seats > (tank and 1 or 0) + (healer and 1 or 0) }
end

local ROLE_TEXT = { TANK = "tank", HEALER = "healer", DAMAGER = "damage dealer" }

-- "healer", "tank or healer": the roles you play, for a group with no seat for them.
local function RoleList(roles)
    local out = {}
    for i, r in ipairs(roles) do out[i] = r == "DAMAGER" and "damage" or ROLE_TEXT[r] end
    return table.concat(out, " or ")
end

-- A member with no role set who probably has your seat: a priest for a healer, a warrior for a tank.
local LIKELY = { HEALER = "PRIEST", TANK = "WARRIOR" }
local function LikelyTaken(g)
    for _, m in ipairs(g.members) do
        if not m.role and m.class == LIKELY[g.role] then return ns.ClassWord(m.class):lower() .. " may be the " .. ROLE_TEXT[g.role] end
    end
end

-- Fill (DESIGN 12.6): how fast a group fills its remaining seats, from how scarce solo
-- players are for each seat's role in your search (level-appropriate ones). A seat whose
-- role nobody is looking for costs a full 1; one of ten looking, 1/11. fill = e^(-2 x
-- the sum): a group that only lacks damage fills fast; one that needs a healer while no
-- healer is looking hardly fills at all. Desirability is scaled by 0.25 + 0.75 x fill.
local SOLO_KEY = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }
function ns.RoleSupply()
    local dungeons = ns.SearchedDungeons and ns.SearchedDungeons() or {}
    local d, me = dungeons[1], UnitName and UnitName("player")
    local n = { TANK = 0, HEALER = 0, DAMAGER = 0 }
    for _, s in ipairs((ns.FilterByDungeon(ns.ReadAllSolo()))) do
        local ok = not ns.TooHigh(s.level, dungeons)
            and not (d and type(d.min) == "number" and d.min > 0 and s.level < d.min - 2)
            and (s.name or ""):match("^[^-]+") ~= me
        if ok then for r, k in pairs(SOLO_KEY) do if s[k] then n[r] = n[r] + 1 end end end
    end
    return n
end

-- seats: { role = count } still to fill; weight: how sure we are they're open (0.5 when
-- nobody's role is known). Returns fill (0 to 1) and the scarcest role needed.
local function Fill(seats, supply, weight)
    local wait, worst, worstCost = 0, nil, 0
    for r, k in pairs(seats) do
        for i = 1, k do
            local cost = (weight[r] or 1) / (math.max(0, supply[r] - (i - 1)) + 1)
            wait = wait + cost
            if cost > worstCost then worst, worstCost = r, cost end
        end
    end
    return math.exp(-2 * wait), worst
end

local function ApplyFill(g, seats, supply, weight)
    local fill, worst = Fill(seats, supply, weight)
    g.fill = fill
    if fill >= 0.6 then g.fillTag = "fills fast"
    elseif worst then g.fillTag = ("still needs a %s (%d looking)"):format(ROLE_TEXT[worst], supply[worst]) end
end

-- Each member's match with you (0 to 100, the group tooltip): gear (half; none of the
-- same gear is best), level (a quarter; within 8 levels) and closeness (a quarter).
local function MatchMembers(g, x)
    if not x then return end
    for _, m in ipairs(g.members) do
        local gear = 1 - ns.Competition(x, m) / 4
        local level = math.max(0, 1 - math.abs(m.level - x.level) / 8)
        m.match = math.floor(100 * (0.5 * gear + 0.25 * level + 0.25 * ns.Closeness(m.zone)) + 0.5)
    end
end

local function ScaleByFill(list)
    for _, g in ipairs(list) do
        if g.fill then
            g.desire = math.floor((g.desire or 0) * (0.25 + 0.75 * g.fill) + 0.5)
            if g.fillTag then g.tags = g.fillTag .. ", " .. (g.tags or "") end
        end
    end
end

-- Your cost with group g (lower is better), Loot's if least else Group makeup's, and the
-- role you'd take.
local function ScoreFor(g, me, least, ctx, open)
    local best, bestRole, bestX
    local try = {}
    for _, r in ipairs(me.roles) do if open[r] then try[#try + 1] = r end end
    local fits = #try > 0
    if not fits then try = me.roles end
    for _, r in ipairs(try) do
        local x = { class = me.class, level = me.level, role = r, relation = "self", kinds = me.kind and { [me.kind] = 1 } or ns.Kinds(me.class, r) }
        local cost
        if least then -- only your gear: what the members want of it, and a second of your class
            cost = 0
            for _, m in ipairs(g.members) do cost = cost + ns.Competition(x, m) + 1.5 * ns.LootDuplicate(x, m) end
        else
            cost = ns.SlotCost(false, x, g.members, ctx)
        end
        if not best or cost < best then best, bestRole, bestX = cost, r, x end
    end
    return best, bestRole, bestX, fits
end

-- Ranks group listings for you. Returns the shown list (most desirable first), how many
-- were hidden, and why: { xp = no kill XP for you in their dungeon (the same test as for
-- players) }. why.seat isn't hidden: groups with no open seat for any role you play (you
-- heal and they have a healer), kept at the bottom at 0%.
function ns.RankGroups(list)
    local wl, wm = ns.Lean()
    local me, ctx, least = ns.Me(), ns.RankContext(), wl >= wm
    local shown, hidden, why = {}, 0, { xp = 0, seat = 0 }
    for _, g in ipairs(list) do
        if ns.TooHigh(g.top, { { min = g.minLevel, max = g.maxLevel } }) then -- gray for their highest: no XP for anyone
            hidden, why.xp = hidden + 1, why.xp + 1
        else
            local open = OpenRoles(g)
            g.score, g.role, g.x, g.fits = ScoreFor(g, me, least, ctx, open)
            MatchMembers(g, g.x)
            local other = ScoreFor(g, me, not least, ctx, open)
            if least then g.loot, g.makeup = g.score, other else g.loot, g.makeup = other, g.score end
            if ctx.stance == "low" and ctx.levelCap and ctx.levelCap > me.level then
                -- You're under the dungeon: the higher they are (short of gray), the better.
                g.levelFit = math.max(0, math.min(1, (g.level - me.level) / (ctx.levelCap - me.level)))
            else
                g.levelFit = math.max(0, 1 - math.abs(g.level - me.level) / 8)
            end
            g.utility = ns.Utility(me, { fixed = g.members, ctx = ctx })
            local tags = {}
            g.likelyTaken = g.fits and LikelyTaken(g) or nil
            if not g.fits then why.seat = why.seat + 1 end
            tags[#tags + 1] = not g.fits and ("no " .. RoleList(me.roles) .. " seat")
                or g.likelyTaken or ("your seat: " .. ROLE_TEXT[g.role])
            local worst, same = 0, false
            for _, m in ipairs(g.members) do
                worst = math.max(worst, ns.Competition(g.x, m))
                if m.class == me.class then same = true end
            end
            tags[#tags + 1] = worst == 0 and "no gear overlap" or (worst >= 2 and "wants your gear" or nil)
            if same then tags[#tags + 1] = "same class" end
            tags[#tags + 1] = g.size .. "/5"
            g.tags = table.concat(tags, ", ")
            local group = { { class = me.class, level = me.level, relation = "self" } }
            for _, m in ipairs(g.members) do group[#group + 1] = m end
            g.mustMissing = ns.MustMissing(group, math.max(0, 4 - g.size), me.level)
            shown[#shown + 1] = g
        end
    end
    ns.Desire(shown, { fixed = {}, ctx = ctx })
    local supply = ns.RoleSupply()
    for _, g in ipairs(shown) do
        local seats, weight = { TANK = 0, HEALER = 0, DAMAGER = 0 }, {}
        local c, left = g.counts, 5 - g.size - (g.fits and 1 or 0)
        if not g.rolesKnown then weight.TANK, weight.HEALER = 0.5, 0.5 end
        local tank = (not g.rolesKnown or c.TANK == 0) and g.role ~= "TANK"
        local healer = (not g.rolesKnown or c.HEALER == 0) and g.role ~= "HEALER"
        if tank and left > 0 then seats.TANK, left = 1, left - 1 end
        if healer and left > 0 then seats.HEALER, left = 1, left - 1 end
        seats.DAMAGER = math.max(0, left)
        if g.fits then ApplyFill(g, seats, supply, weight) end
        if g.likelyTaken then g.desire = math.floor((g.desire or 0) / 2 + 0.5) end
    end
    ScaleByFill(shown)
    shown, why.must = ns.ApplyMusts(shown)
    hidden = hidden + why.must
    shown = ns.MarkLists(shown)
    for _, g in ipairs(shown) do -- whatever the column sorted by; only blocked groups go lower
        if not g.fits then g.desire, g.pin = 0, math.min(g.pin or 0, -0.5) end
    end
    table.sort(shown, ns.ByPin(ns.SORTS.desire))
    return shown, hidden, why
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
    return out, free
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
        local seats, free = Seat(g, open)
        if not seats then
            hidden = hidden + 1
        else
            local group
            g.score, group = MergeScore(seats, comp, comp.least)
            local other = MergeScore(seats, comp, not comp.least)
            if comp.least then g.loot, g.makeup = g.score, other else g.loot, g.makeup = other, g.score end
            g.fits = true
            for _, m in ipairs(comp.fixed) do
                if m.relation == "self" then MatchMembers(g, { class = m.class, level = m.level or 1, kinds = m.kinds or ns.Kinds(m.class, m.role) }) end
            end
            g.freeSeats = { TANK = 0, HEALER = 0, DAMAGER = 0 }
            for _, r in ipairs(free) do g.freeSeats[r] = g.freeSeats[r] + 1 end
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
            g.mustMissing = ns.MustMissing(group, #free, me and me.level or (UnitLevel("player") or 1))
            shown[#shown + 1] = g
        end
    end
    ns.Desire(shown, comp)
    local supply = ns.RoleSupply()
    for _, g in ipairs(shown) do ApplyFill(g, g.freeSeats, supply, {}) end
    ScaleByFill(shown)
    local gone
    shown, gone = ns.ApplyMusts(shown)
    hidden = hidden + gone
    shown = ns.MarkLists(shown)
    table.sort(shown, ns.ByPin(ns.SORTS.desire))
    return shown, hidden
end

-- The group rows' Draft Pick tooltip, under Blizzard's listing tooltip: each member's match
-- with you, the seat you'd take, and how fast the group fills.
local ROLE_SHORT = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }
function ns.GroupTooltip(row, g)
    local above = LFGBrowseSearchEntryTooltip
    GameTooltip:SetOwner(row, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    if above and above:IsShown() then GameTooltip:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    else GameTooltip:SetPoint("TOPLEFT", row, "TOPRIGHT", 12, 0) end
    GameTooltip:SetText(("Draft Pick: %d%%"):format(g.desire or 0), 1, 0.82, 0)
    ns.ListTooltipLines(GameTooltip, g.listLines)
    GameTooltip:AddLine(ns.ListingWords(g), 0.8, 0.8, 0.8, true)
    for _, m in ipairs(g.members) do
        local col = RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.class]
        local class = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[m.class]) or m.class
        GameTooltip:AddDoubleLine(("%s %d %s%s"):format(class, m.level, m.role and ROLE_SHORT[m.role] or "", m.zone and (", " .. m.zone) or ""),
            m.match and (m.match .. "% match") or "", col and col.r or 1, col and col.g or 1, col and col.b or 1, 1, 1, 1)
        ns.MemberGoalLine(GameTooltip, m)
    end
    if g.fits and g.role then GameTooltip:AddLine("Your seat: " .. ROLE_TEXT[g.role], 0.8, 0.8, 0.8) end
    if g.fill then GameTooltip:AddLine(("Fill: %d%%%s"):format(math.floor(g.fill * 100 + 0.5), g.fillTag and (" (" .. g.fillTag .. ")") or ""), 0.8, 0.8, 0.8) end
    if g.tags then GameTooltip:AddLine(g.tags, 0.6, 0.8, 1, true) end
    ns.GoalTooltipHint(GameTooltip, g.members)
    GameTooltip:AddLine("Match: gear overlap with you (half), level and closeness.", 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
end
