-- Draft Pick: the demo's made-up Group Finder (the tour is DemoTour.lua). While it's on, the
-- board's Form, Join and Merge tabs rank made-up players and groups by the real rules around
-- your own level and zone, the Fav/Block tab and marks show made-up favorites and blocks, and
-- the whisper panel shows made-up whispers. Every name is obviously made up.
-- Safety (wow-mod-dev demo.md 4): DraftPickDB and DraftPickCharDB are swapped for in-memory
-- copies, so nothing the tour or the player changes is saved, and the real tables come back
-- when it ends (or at logout, before the game saves them). ns.DemoBlocks (Core.lua) refuses
-- every invite, whisper and addon message. Real whispers and the run prompt pause.
local _, ns = ...

local on = false
function ns.IsDemo() return on end

-- name, class, level from yours, roles (T, H, D), zone (1: yours), guild
local PLAYERS = {
    { "Demo Warrior", "WARRIOR", 1, "TD", 1, "Demo Guild" }, { "Demo Priest", "PRIEST", 0, "H", 2 },
    { "Demo Mage", "MAGE", 2, "D", 1 }, { "Demo Druid", "DRUID", -1, "THD", 3, "Demo Guild" },
    { "Demo Rogue", "ROGUE", 0, "D", 2 }, { "Demo Hunter", "HUNTER", 3, "D", 1, "Sample Guild" },
    { "Demo Warlock", "WARLOCK", 1, "D", 4, "Test Guild" }, { "Demo Paladin", "PALADIN", -2, "TH", 2 },
    { "Demo Shaman", "SHAMAN", 2, "HD", 1 }, { "Sample Warrior", "WARRIOR", -1, "D", 3, "Sample Guild" },
    { "Sample Priest", "PRIEST", 3, "HD", 4 }, { "Sample Mage", "MAGE", -1, "D", 2 },
    { "Sample Rogue", "ROGUE", 14, "D", 1 }, { "Sample Druid", "DRUID", 1, "H", 1 },
}
-- leader first; each member: name, class, level from yours, role
local GROUPS = {
    { { "Test Warrior", "WARRIOR", 1, "TANK" }, { "Test Priest", "PRIEST", 2, "HEALER" }, { "Test Rogue", "ROGUE", 0, "DAMAGER" } },
    { { "Mock Mage", "MAGE", 0, "DAMAGER" }, { "Mock Hunter", "HUNTER", 2, "DAMAGER" } },
    { { "Trial Druid", "DRUID", -1, "TANK" }, { "Trial Warlock", "WARLOCK", 1, "DAMAGER" }, { "Trial Mage", "MAGE", 1, "DAMAGER" }, { "Trial Shaman", "SHAMAN", 0, "HEALER" } },
    { { "Model Paladin", "PALADIN", 3, "HEALER" }, { "Model Warrior", "WARRIOR", 2, "DAMAGER" } },
}
local LISTS = { favs = { "Demo Warrior", "Sample Druid" }, chars = { "Demo Warlock" }, favGuilds = { "Demo Guild" }, guilds = { "Test Guild" } }
-- The whisper panel's made-up whispers (players above, so the real rules judge them).
local WHISPERS = {
    { "Demo Mage", "Hi! Mage looking for a group, room for me?" },
    { "Sample Rogue", "inv pls" },
    { "Sample Priest", "Healer here if you need one" },
    { "Demo Warlock", "can I come?" },
}
local GUILD, CLASS = {}, {}
for _, p in ipairs(PLAYERS) do GUILD[p[1]], CLASS[p[1]] = p[6], p[2] end

local function Zone(i)
    if i == 1 then return GetRealZoneText() end
    return ({ nil, "The Barrens", "Stormwind City", "Orgrimmar" })[i]
end
local function Level(d) return math.max(1, math.min(60, (UnitLevel("player") or 1) + d)) end
-- Demo listings' dungeon: the one you picked if it suits your level, else the first of the
-- Group Finder's dungeons that does (its own list, no search needed), else none.
local DUNGEONS_CATEGORY = 2
function ns.DemoDungeon()
    local get = C_LFGList.GetAvailableActivities
    if not (on and get) then return nil end
    local ok, ids = pcall(get, DUNGEONS_CATEGORY)
    if not ok or type(ids) ~= "table" or not ns.Readable(ids) then return nil end
    local saved, first = DraftPickCharDB and DraftPickCharDB.dungeon, nil
    for _, id in ipairs(ids) do
        local info = ns.Readable(id) and C_LFGList.GetActivityInfoTable and C_LFGList.GetActivityInfoTable(id)
        if type(info) == "table" and ns.Readable(info)
            and ns.LevelFits(info.minLevelSuggestion, info.maxLevelSuggestion) then
            if id == saved then return id end
            first = first or id
        end
    end
    return first
end
function ns.DemoListings() return #PLAYERS + #GROUPS end
local function Activities() local id = ns.DemoDungeon(); return id and { id } or {} end

local function Players()
    local out = {}
    for i, p in ipairs(PLAYERS) do
        out[i] = { id = -i, demo = true, name = p[1], class = p[2], level = Level(p[3]), zone = Zone(p[5]),
            tank = p[4]:find("T") ~= nil, healer = p[4]:find("H") ~= nil, dps = p[4]:find("D") ~= nil, activities = Activities() }
    end
    return out
end

local function Groups()
    local out, range = {}, ns.SearchedDungeons and ns.SearchedDungeons()[1]
    for i, list in ipairs(GROUPS) do
        local g = { id = -100 - i, demo = true, group = true, size = #list, members = {}, counts = { TANK = 0, HEALER = 0, DAMAGER = 0 },
            rolesKnown = true, activities = Activities(), minLevel = range and range.min, maxLevel = range and range.max }
        for k, m in ipairs(list) do
            local member = { name = m[1], class = m[2], level = Level(m[3]), role = m[4], relation = "party", zone = Zone(k == 1 and 1 or 2) }
            member.kinds = ns.Kinds(member.class, member.role)
            g.counts[m[4]] = g.counts[m[4]] + 1
            g.members[k] = member
        end
        g.name, g.class, g.zone = list[1][1], list[1][2], g.members[1].zone
        ns.SummarizeGroup(g)
        out[i] = g
    end
    return out
end

-- The made-up whispers, for the tour's whisper panel step.
function ns.DemoWhispers()
    if not on then return end
    local out = {}
    for i, w in ipairs(WHISPERS) do out[i] = { name = w[1], class = CLASS[w[1]], text = w[2], time = GetTime(), status = "new" } end
    ns.whispers = out
end

local function Has(list, name) for _, n in ipairs(list) do if n == name then return true end end end

local readSolo, readGroups = ns.ReadAllSolo, ns.ReadAllGroups
local listStatus, blockList, guildOf = ns.ListStatus, ns.BlockList, ns.GuildOf
function ns.ReadAllSolo() if on then return Players(), 0 end return readSolo() end
function ns.ReadAllGroups() if on then return Groups() end return readGroups() end
function ns.GuildOf(name) if on and GUILD[name] then return GUILD[name] end return guildOf(name) end
function ns.ListStatus(name)
    if not on then return listStatus(name) end
    if not ns.Feature("blocks") then return nil end
    if Has(LISTS.chars, name) then return "block", "blocked", "player" end
    if Has(LISTS.favs, name) then return "fav", "favorite", "player" end
    local g = GUILD[name]
    if g and Has(LISTS.guilds, g) then return "block", "guild " .. g, "guild" end
    if g and Has(LISTS.favGuilds, g) then return "fav", "guild " .. g, "guild" end
    return nil
end
function ns.BlockList()
    if not on then return blockList() end
    local out = {}
    for kind, names in pairs(LISTS) do
        out[kind] = {}
        for i, n in ipairs(names) do out[kind][i] = { name = n, guild = (kind == "favs" or kind == "chars") and GUILD[n] or nil } end
    end
    return out
end

-- The settings swap. Start: in-memory copies with every Advanced feature on and the board
-- shown; Stop: the real tables back. Neither refreshes any frame (DemoTour.lua does).
local real
local function Copy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = Copy(v) end
    return out
end
function ns.DemoStart()
    if on then return end
    real = { db = DraftPickDB, char = DraftPickCharDB, whispers = ns.whispers }
    DraftPickDB, DraftPickCharDB = Copy(DraftPickDB or {}), Copy(DraftPickCharDB or {})
    DraftPickDB.features = {}
    for _, f in ipairs(ns.FEATURES) do DraftPickDB.features[f.key] = true end
    DraftPickDB.board, DraftPickCharDB.view = nil, nil
    -- Every dungeon starts with two must-haves ticked (in the copy), so the tour shows them at
    -- work; Default must-haves puts these back.
    DraftPickDB.musts = setmetatable({}, { __index = function(t, d)
        local v = { disease = true, lockpick = true }
        rawset(t, d, v)
        return v
    end })
    ns.whispers = {}
    on = true
end
function ns.DemoStop()
    if not on then return end
    on = false
    DraftPickDB, DraftPickCharDB, ns.whispers = real.db, real.char, real.whispers
    real = nil
end
-- The saved data are written at logout, after PLAYER_LOGOUT: put the real tables back first.
local logout = CreateFrame("Frame")
logout:RegisterEvent("PLAYER_LOGOUT")
logout:SetScript("OnEvent", function() ns.DemoStop() end)
