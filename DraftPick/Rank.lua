-- Draft Pick: ranks the solo players for the board, in one of two modes (per character):
--   least: least gear competition with you (x3), your friends (x2) and guildmates (x1).
--   best:  the best group for the dungeon: its needs, its damage type, its creature types
--          and utility (water, portals, summons). Loot is ignored.
-- Both: players for a role you need first, then your zone, then the mode, then highest
-- level. Players too high to get kill XP from the dungeon are hidden.
local _, ns = ...

ns.MODES = {
    { value = "least", text = "Least competition", tip = "Players who want different gear from you, your friends and your guildmates first." },
    { value = "best", text = "Best group", tip = "The strongest group for this dungeon: its needs, damage type, creature types and utility. Loot is ignored." },
}
ns.XP_FILTERS = {
    { value = "trash", text = "Gray trash", tip = "Hide players for whom the dungeon's easiest mobs would be gray (no kill XP)." },
    { value = "boss", text = "Gray bosses", tip = "Hide only players for whom even the dungeon's top mobs would be gray." },
    { value = "off", text = "Off", tip = "Show every level." },
}

local function CharDB() DraftPickCharDB = DraftPickCharDB or {}; return DraftPickCharDB end
function ns.Mode() return CharDB().mode or "least" end
function ns.SetMode(v) CharDB().mode = v end
function ns.XPFilter() return (DraftPickDB and DraftPickDB.xpFilter) or "trash" end
function ns.ManualNeeds() return CharDB().need end -- nil: automatic from assigned roles
function ns.SetManualNeeds(t) CharDB().need = t end
function ns.DungeonPref(name) return name and DraftPickDB.dungeonPref and DraftPickDB.dungeonPref[name] end
function ns.SetDungeonPref(name, v)
    if not name then return end
    DraftPickDB.dungeonPref = DraftPickDB.dungeonPref or {}
    DraftPickDB.dungeonPref[name] = (v ~= "none") and v or nil
end

-- The dungeons you searched for, with their names and suggested levels.
local function Searched()
    local out, ids = {}, LFGBrowseFrame and LFGBrowseFrame.ActivityDropdown and LFGBrowseFrame.ActivityDropdown.selectedValues
    for _, id in ipairs(type(ids) == "table" and ids or {}) do
        local info = C_LFGList.GetActivityInfoTable(id)
        local name = C_LFGList.GetActivityFullName(id)
        if type(info) == "table" and ns.Readable(info) and ns.Readable(name) then
            out[#out + 1] = { id = id, name = name, min = info.minLevelSuggestion, max = info.maxLevelSuggestion }
        end
    end
    return out
end
function ns.SearchedDungeon() local s = Searched(); return s[1] and s[1].name end

-- Too high for kill XP in every searched dungeon (we can't tell which one they'd join).
local function TooHigh(level, dungeons)
    local filter = ns.XPFilter()
    if filter == "off" or #dungeons == 0 then return false end
    for _, d in ipairs(dungeons) do
        local mob = filter == "boss" and d.max or d.min
        if type(mob) ~= "number" or mob <= 0 or ns.GrayLevel(level) < mob then return false end
    end
    return true
end

local function Needs(party)
    return ns.ManualNeeds() or ns.AutoNeeds(party) or {}
end
ns.CurrentNeeds = function() return Needs(ns.ReadParty()) end

local function Count(party, class)
    local n = 0
    for _, m in ipairs(party) do if m.class == class then n = n + 1 end end
    return n
end
ns.CountClass = Count

-- Least competition score for a class at a level against the group (lower is better).
function ns.LeastScore(class, level, party)
    local comp, mine = 0, 0
    for _, m in ipairs(party) do
        local c = ns.Competition(class, level, m.class, m.level)
        comp = comp + c * (ns.WEIGHT[m.relation] or 0)
        if m.relation == "self" then mine = c end
    end
    return comp, comp == 0 and "no gear overlap" or (mine >= 2 and "wants your gear") or ""
end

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
    return { dungeons = dungeons, name = name, traits = ns.DungeonTraits(name), pref = ns.DungeonPref(name) }
end

-- Ranks the board's list in place. Returns the shown list and how many were hidden.
function ns.Rank(list)
    local party, ctx = ns.ReadParty(), ns.RankContext()
    local needs, dungeons, least = Needs(party), ctx.dungeons, ns.Mode() == "least"
    local shown, hidden = {}, 0
    for _, s in ipairs(list) do
        if TooHigh(s.level, dungeons) then
            hidden = hidden + 1
        else
            s.here = ns.IsHere(s.zone)
            s.fits = not (needs.tank or needs.healer or needs.dps)
                or (needs.tank and s.tank) or (needs.healer and s.healer) or (needs.dps and s.dps) or false
            if least then s.score, s.tags = ns.LeastScore(s.class, s.level, party)
            else s.score, s.tags = ns.BestScore(s.class, s.level, party, ctx) end
            local lead = {}
            if s.fits and (needs.tank or needs.healer or needs.dps) then lead[#lead + 1] = "needed role" end
            if #lead > 0 then s.tags = table.concat(lead, ", ") .. (s.tags ~= "" and ", " .. s.tags or "") end
            shown[#shown + 1] = s
        end
    end
    table.sort(shown, function(a, b)
        if a.fits ~= b.fits then return a.fits end
        if a.here ~= b.here then return a.here end
        if a.score ~= b.score then return a.score < b.score end
        if a.level ~= b.level then return a.level > b.level end
        return (a.name or "") < (b.name or "")
    end)
    return shown, hidden
end
