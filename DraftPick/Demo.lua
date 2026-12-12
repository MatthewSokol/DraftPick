-- Draft Pick: demo mode for screenshots (/draft demo). The Form and Join boards fill with
-- made-up players and groups, ranked by the real rules around your own level and zone, so no
-- real player's name shows. Their Inv and Msg do nothing, selecting one asks nobody for goals,
-- and the Fav/Block lists show made-up entries. Off at every login; nothing is saved.
local _, ns = ...

local on = false
function ns.IsDemo() return on end

-- name (first name and surname, as on Forever), class, level from yours, roles (T, H, D), zone (1: yours), guild
local PLAYERS = {
    { "Aldren Ashmoor", "WARRIOR", 1, "TD", 1, "Ember Watch" }, { "Brisa Thornvale", "PRIEST", 0, "H", 2 },
    { "Corvel Duskwright", "MAGE", 2, "D", 1 }, { "Dunmara Fernhollow", "DRUID", -1, "THD", 3, "Ember Watch" },
    { "Eskel Quickmantle", "ROGUE", 0, "D", 2 }, { "Fennic Reedwalker", "HUNTER", 3, "D", 1, "Night Shift" },
    { "Galwyn Cindermark", "WARLOCK", 1, "D", 4 }, { "Hollis Brightforge", "PALADIN", -2, "TH", 2 },
    { "Isra Stormbraid", "SHAMAN", 2, "HD", 1 }, { "Jorund Ironvein", "WARRIOR", -1, "D", 3, "Night Shift" },
    { "Kestra Dawnmere", "PRIEST", 3, "HD", 4 }, { "Lunn Frostwick", "MAGE", -1, "D", 2 },
    { "Morwen Shadeholt", "ROGUE", 14, "D", 1 }, { "Nyssa Willowsong", "DRUID", 1, "H", 1 },
}
-- leader first; each member: name, class, level from yours, role
local GROUPS = {
    { { "Orrin Stonewall", "WARRIOR", 1, "TANK" }, { "Pella Lightbrook", "PRIEST", 2, "HEALER" }, { "Quill Nettlefoot", "ROGUE", 0, "DAMAGER" } },
    { { "Rhosk Embercoil", "MAGE", 0, "DAMAGER" }, { "Saelin Wildbriar", "HUNTER", 2, "DAMAGER" } },
    { { "Tamsin Mossbark", "DRUID", -1, "TANK" }, { "Ulric Grimhallow", "WARLOCK", 1, "DAMAGER" }, { "Vey Starfall", "MAGE", 1, "DAMAGER" }, { "Wren Tidecaller", "SHAMAN", 0, "HEALER" } },
    { { "Yorra Sunmantle", "PALADIN", 3, "HEALER" }, { "Zeph Hammerfall", "WARRIOR", 2, "DAMAGER" } },
}
local LISTS = { favs = { "Aldren Ashmoor", "Nyssa Willowsong" }, chars = { "Galwyn Cindermark" }, favGuilds = { "Ember Watch" }, guilds = { "Gloomhollow" } }
local GUILD = {}
for _, p in ipairs(PLAYERS) do if p[6] then GUILD[p[1]] = p[6] end end
GUILD["Galwyn Cindermark"] = "Gloomhollow"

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

local function Has(list, name) for _, n in ipairs(list) do if n == name then return true end end end

local readSolo, readGroups, invite, message, request = ns.ReadAllSolo, ns.ReadAllGroups, ns.Invite, ns.Message, ns.RequestGoals
local listStatus, blockList, guildOf = ns.ListStatus, ns.BlockList, ns.GuildOf
function ns.ReadAllSolo() if on then return Players(), 0 end return readSolo() end
function ns.ReadAllGroups() if on then return Groups() end return readGroups() end
function ns.Invite(s) if s.demo then return ns.Print("demo player: nobody invited.") end return invite(s) end
function ns.Message(s) if s.demo then return ns.Print("demo player: nothing whispered.") end return message(s) end
function ns.RequestGoals(name) if on then return end return request(name) end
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

-- /draft demo: on or off (on, off, or nothing to switch).
function ns.ToggleDemo(arg)
    arg = (arg or ""):lower()
    on = (arg == "on") or (arg ~= "off" and not on)
    ns.Print(on and "demo on: the board shows made-up players and groups (Inv and Msg do nothing). /draft demo again to stop."
        or "demo off: the board shows the Group Finder again.")
    if ns.BlocksChanged then ns.BlocksChanged() elseif ns.RefreshBoard then ns.RefreshBoard() end
end
