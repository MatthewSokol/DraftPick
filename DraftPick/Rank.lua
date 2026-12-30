-- Draft Pick: ranks the solo players for the board. Each is scored two ways, and the radar's
-- Loot and Group makeup weights blend them (Desire.lua):
--   loot:   least gear competition, in a near-strict order of whose gear counts: the "Gear
--          for" member if set, you, friends, guildmates, others in the group, then (after
--          avoiding a second of a class) the players still to come.
--   makeup: the best group for the dungeon: its needs, its damage type, its creature types,
--          utility the group lacks and how well the class plays the role. Loot is ignored.
-- Each player is scored as if they joined the target group (Comp.lua) in the role they'd
-- fill. Players too high to get kill XP from the dungeon are hidden.
local _, ns = ...

ns.XP_FILTERS = {
    { value = "trash", text = "Gray trash", tip = "Hide players for whom the dungeon's easiest mobs would be gray (no kill XP)." },
    { value = "boss", text = "Gray bosses", tip = "Hide only players for whom even the dungeon's top mobs would be gray." },
    { value = "off", text = "Off", tip = "Show every level." },
}

local function CharDB() DraftPickCharDB = DraftPickCharDB or {}; return DraftPickCharDB end
function ns.XPFilter() return (DraftPickDB and DraftPickDB.xpFilter) or "trash" end
function ns.ManualNeeds() return CharDB().need end -- nil: automatic, from the target group's open slots
-- Loot's "Gear for": a group member's GUID whose gear comes first (nil: yours).
function ns.GearFocus() return CharDB().gearFor end
function ns.SetGearFocus(guid) CharDB().gearFor = (guid ~= "" and guid) or nil end
function ns.SetManualNeeds(t) CharDB().need = t end
function ns.DungeonPref(name) return name and DraftPickDB.dungeonPref and DraftPickDB.dungeonPref[name] end
function ns.SetDungeonPref(name, v)
    if not name then return end
    DraftPickDB.dungeonPref = DraftPickDB.dungeonPref or {}
    DraftPickDB.dungeonPref[name] = (v ~= "none") and v or nil
end

-- The dungeons you searched for, with their names and suggested levels: only the board's
-- picked dungeons when there are any (Dungeons.lua).
local known, knownAt = {}, nil -- this frame: [activity id] = { id, name, min, max }, or false when unreadable
local function Searched()
    local out, ids = {}, LFGBrowseFrame and LFGBrowseFrame.ActivityDropdown and LFGBrowseFrame.ActivityDropdown.selectedValues
    local picked = ns.PickedDungeons and ns.PickedDungeons() or {}
    if picked[1] then ids = picked end
    if knownAt ~= GetTime() then known, knownAt = {}, GetTime() end
    for _, id in ipairs(type(ids) == "table" and ids or {}) do
        if known[id] == nil then
            local info = C_LFGList.GetActivityInfoTable(id)
            local name = C_LFGList.GetActivityFullName(id)
            known[id] = type(info) == "table" and ns.Readable(info) and ns.Readable(name)
                and { id = id, name = name, min = info.minLevelSuggestion, max = info.maxLevelSuggestion } or false
        end
        if known[id] then out[#out + 1] = known[id] end
    end
    return out
end
function ns.SearchedDungeon() local s = Searched(); return s[1] and s[1].name end

-- The mob level the kill XP setting watches in dungeon d, or nil. Trash: the middle of the
-- suggested range (most of its mobs gray), not its minimum: only the lowest mobs are gray
-- there, and the rest still give XP. Bosses: its suggested maximum.
local function MobLevel(d)
    local filter, mob = ns.XPFilter(), d.min
    if filter == "off" then return nil end
    if filter == "boss" then mob = d.max
    elseif type(d.min) == "number" and type(d.max) == "number" and d.max > d.min then mob = math.floor((d.min + d.max) / 2) end
    return (type(mob) == "number" and mob > 0) and mob or nil
end

-- Gray for level in every dungeon (we can't tell which one they'd join).
local function Gray(level, dungeons)
    if #dungeons == 0 then return false end
    for _, d in ipairs(dungeons) do
        local mob = MobLevel(d)
        if not mob or ns.GrayLevel(level) < mob then return false end
    end
    return true
end

-- Too high for kill XP: the gray mob rule. Skipped when you're too high yourself: you're
-- not there for the XP, so their level doesn't matter either. Also skipped when nobody in
-- your group has an XP goal for the dungeon (instance goals).
local function TooHigh(level, dungeons)
    if ns.PartyWantsXP() == false then return false end -- nobody in the group has an XP goal (instance goals)
    if not Gray(level, dungeons) then return false end
    return not Gray(UnitLevel("player") or 1, dungeons)
end

-- Where your own level stands for the dungeons: "high" (gray for you: the rule is off),
-- "low" (under the suggested minimum: higher players and groups count more), or "fits".
-- For "low", cap is the highest level the mobs aren't gray for (a group's highest
-- member above it makes the mobs gray for everyone).
function ns.LevelStance(dungeons)
    local me, d = UnitLevel("player") or 1, dungeons[1]
    if Gray(me, dungeons) then return "high" end
    if d and type(d.min) == "number" and d.min > 0 and me < d.min then
        local mob, cap = MobLevel(d), d.max or d.min
        if mob then cap = me; while ns.GrayLevel(cap + 1) < mob and cap < 80 do cap = cap + 1 end end
        return "low", cap
    end
    return "fits"
end

function ns.CurrentNeeds() return ns.ManualNeeds() or (ns.lastComp and ns.lastComp.needs) or {} end

local function Count(party, class)
    local n = 0
    for _, m in ipairs(party) do if m.class == class then n = n + 1 end end
    return n
end
ns.CountClass = Count

-- Best group score for a class around the group you already have (lower is better):
-- what the group already brings counts less (a second mage adds no water).
function ns.BestScore(class, level, party, ctx)
    local score, tags, t = 0, {}, ctx.traits or {}
    local why = t.needs and t.needs[class]
    if why and Count(party, class) == 0 then score = score - 10; tags[#tags + 1] = "for " .. why end
    if ctx.pref == "physical" and ns.PHYSICAL[class] then score = score - 2 * ns.PHYSICAL[class]; tags[#tags + 1] = "physical" end
    if ctx.pref == "caster" and ns.CASTER[class] then score = score - 2 * ns.CASTER[class]; tags[#tags + 1] = "caster" end
    if t.undead and (class == "PRIEST" or class == "PALADIN") then
        score = score - ((Count(party, "PRIEST") + Count(party, "PALADIN")) == 0 and 2 or 0.5); tags[#tags + 1] = "vs undead"
    end
    if t.humanoid and (class == "MAGE" or class == "ROGUE") then score = score - 1; tags[#tags + 1] = "crowd control" end
    if class == "MAGE" and Count(party, "MAGE") == 0 then
        score = score - (level >= 40 and 1.5 or 1); tags[#tags + 1] = level >= 40 and "water, portals" or "water"
    end
    if class == "WARLOCK" and level >= 20 and Count(party, "WARLOCK") == 0 then score = score - 1; tags[#tags + 1] = "summons" end
    return score, table.concat(tags, ", ")
end

-- The searched dungeon and what's known about it.
function ns.RankContext()
    local dungeons = Searched()
    local name = dungeons[1] and dungeons[1].name
    local stance, cap = ns.LevelStance(dungeons)
    return { dungeons = dungeons, name = name, traits = ns.DungeonTraits(name), pref = ns.DungeonPref(name),
        stance = stance, levelCap = cap }
end

local ROLES = { { "TANK", "tank" }, { "HEALER", "healer" }, { "DAMAGER", "dps" } }
local WHOSE = { self = "your", friend = "a friend's", favorite = "a favorite's", guild = "a guildmate's" }

-- Short reasons for a Least competition score: whose gear they want, a second of a class.
local function LeastTags(x, fixed)
    local tags, total, worst = {}, 0, nil
    for _, m in ipairs(fixed) do
        local comp = ns.Competition(x, m)
        total = total + comp
        if comp >= 2 then
            local tier = m.focus and "focus" or m.relation
            if not worst or ns.TIER[tier] > ns.TIER[worst.tier] then worst = { tier = tier, m = m } end
        end
    end
    if total == 0 then tags[#tags + 1] = "no gear overlap"
    elseif worst and worst.tier == "focus" then tags[#tags + 1] = "wants " .. (worst.m.name or "their") .. "'s gear"
    elseif worst and WHOSE[worst.tier] then tags[#tags + 1] = "wants " .. WHOSE[worst.tier] .. " gear" end
    return tags
end

-- A player's score in comp, as if they joined it: in each role they'd take (a needed one if
-- they offer it; one their class can play), the best. No such role: as damage.
-- least: the Loot cost (else Group makeup's).
-- Returns score, role, the scored player { class, level, role, kinds } and whether they fit.
function ns.ScoreIn(s, comp, least)
    local needs = comp.needs
    local anyNeed = needs.tank or needs.healer or needs.dps
    local fits = not anyNeed
    for _, r in ipairs(ROLES) do if anyNeed and s[r[2]] and needs[r[2]] then fits = true end end
    local try = {}
    for _, r in ipairs(ROLES) do
        local offered = s[r[2]] or not (s.tank or s.healer or s.dps)
        if offered and ns.ROLE_FIT[r[1]][s.class] and (not anyNeed or not fits or needs[r[2]]) then
            try[#try + 1] = r[1]
        end
    end
    if #try == 0 then try[1] = "DAMAGER" end
    local best, role, bx
    for _, r in ipairs(try) do
        local x = { class = s.class, level = s.level, role = r, kinds = ns.Kinds(s.class, r, s.tank), name = s.name }
        local score = ns.SlotCost(least, x, ns.GroupWith(comp, r, s.class), comp.ctx)
        if not best or score < best then best, role, bx = score, r, x end
    end
    return best, role, bx, fits
end

-- Ranks the board's list against the target group comp (ns.BuildComp): each player's Loot
-- and Group makeup costs (role: the leading one's), tags and desirability (Desire.lua);
-- sorted most desirable first. Returns the shown list and how many were hidden.
function ns.Rank(list, comp)
    local least, ctx, needs = comp.least, comp.ctx, comp.needs
    local wl, wm = ns.Lean()
    local anyNeed = needs.tank or needs.healer or needs.dps
    local shown, hidden = {}, 0
    local seats, level = -1, UnitLevel("player") or 1
    for _, sl in ipairs(comp.slots) do if not sl.member then seats = seats + 1 end end
    local origin = ns.DistanceOrigin()
    for _, s in ipairs(list) do
        if TooHigh(s.level, ctx.dungeons) then
            hidden = hidden + 1
        else
            s.closeness = ns.Closeness(s.zone, origin)
            s.here = s.closeness >= 1
            s.score, s.role, s.x, s.fits = ns.ScoreIn(s, comp, least)
            local other = ns.ScoreIn(s, comp, not least)
            if least then s.loot, s.makeup = s.score, other else s.loot, s.makeup = other, s.score end
            local tags = {}
            if s.fits and anyNeed then tags[#tags + 1] = "needed role" end
            if not s.fits then tags[#tags + 1] = "no open seat for their role" end
            if wl > 0 then
                for _, t in ipairs(LeastTags(s.x, comp.fixed)) do tags[#tags + 1] = t end
            end
            if wm > 0 then
                local _, why = ns.BestScore(s.class, s.level, ns.GroupWith(comp, s.role, s.class), ctx)
                if why ~= "" then tags[#tags + 1] = why end
            end
            for _, m in ipairs(comp.fixed) do
                if m.class == s.class then tags[#tags + 1] = "same class"; break end
            end
            s.tags = table.concat(tags, ", ")
            local group = { { class = s.class, level = s.level } }
            for _, m in ipairs(comp.fixed) do group[#group + 1] = m end
            s.mustMissing = ns.MustMissing(group, math.max(0, seats), level)
            shown[#shown + 1] = s
        end
    end
    ns.Desire(shown, comp)
    local gone
    shown, gone = ns.ApplyMusts(shown)
    hidden = hidden + gone
    shown = ns.MarkLists(shown)
    table.sort(shown, ns.ByPin(ns.SORTS.desire))
    return shown, hidden
end

-- For whispers (Whispers.lua): the searched dungeons and the kill XP test.
ns.SearchedDungeons = Searched
ns.TooHigh = TooHigh
