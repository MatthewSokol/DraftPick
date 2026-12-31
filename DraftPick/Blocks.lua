-- Draft Pick: favorites and block lists (BACKLOG 11; the "blocks" feature flag). Favorite
-- characters and guilds: ones you'd group with again; blocked characters and guilds, ones you
-- won't. When entries disagree about a player, the first that applies wins: a blocked player
-- (Blizzard's ignore list counts) > a favorite player > a blocked guild > a favorite guild.
-- Account-wide, kept only in your saved variables and never sent to anyone. The game can't
-- link a stranger's characters to one player, so alts are listed one by one.
-- Guilds: the Group Finder doesn't say a player's guild, so Draft Pick remembers the guild
-- of each player it meets as a unit (target, mouseover, your group, nameplates) or in /who.
local _, ns = ...

-- How many days a guild is remembered after you last met the player (ForgetGuilds).
ns.GUILD_DAYS = 14
local DAY = 86400

local function Store()
    DraftPickDB.blocks = DraftPickDB.blocks or {}
    local b = DraftPickDB.blocks
    b.chars, b.guilds, b.guildOf, b.favs = b.chars or {}, b.guilds or {}, b.guildOf or {}, b.favs or {}
    b.favGuilds = b.favGuilds or {}
    return b
end

local function MyRealm()
    local r = GetNormalizedRealmName and GetNormalizedRealmName()
    if type(r) == "string" and r ~= "" then return r end
    return ((GetRealmName and GetRealmName()) or ""):gsub("[%s%-]", "")
end

-- "Name" for a player of your realm, else "Name-Realm" (the lists).
function ns.DisplayName(full)
    local n, r = (full or ""):match("^([^-]+)-(.+)$")
    if n and r == MyRealm() then return n end
    return full
end

-- A name without spaces, with the realm where the game has one, and its lookup key (lower case).
function ns.FullName(name)
    if type(name) ~= "string" or not ns.Readable(name) then return nil end
    local spaced = name:find("^%s*[^%s-]+%s+[^%s-]")
    name = name:gsub("%s+", "")
    if name == "" then return nil end
    local n, r = name:match("^([^-]+)-(.+)$")
    n, r = n or name, r or MyRealm()
    if spaced and MyRealm() == "" then r = "" end -- Forever: "First Surname-Realm" is the same player as "First Surname"
    n = n:sub(1, 1):upper() .. n:sub(2)
    local full = r ~= "" and (n .. "-" .. r) or n
    return full, full:lower()
end

-- A unit's name as chat and the Group Finder give it, for FullName's form. On Forever UnitName returns the
-- surname separately, where other clients return the realm. Second: the name as it's written, "First Surname".
local firstName = {}
function ns.UnitFull(unit)
    local first, surname, realm = UnitName(unit)
    local function Text(v) return type(v) == "string" and ns.Readable(v) and v ~= "" end
    if not Text(first) then return nil end
    local name = first
    if Text(surname) then
        local c = Constants and Constants.CharacterNameSeparatorConsts
        name = first .. (c and c.CHARACTERNAME_SURNAME_SEPARATOR or " ") .. surname
    end
    local full = ns.FullName(Text(realm) and (name .. "-" .. realm) or name)
    if full then firstName[full] = first end
    return full, name
end

-- A name to show and save: as written, without extra spaces or your own realm.
local function Written(name)
    name = name:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    if MyRealm() == "" and name:find(" ") then name = name:gsub("%-[^%-]*$", "") end
    return name:sub(1, 1):upper() .. name:sub(2)
end

-- Up to 1.6.0 someone met as a unit was saved as "First-Surname", as if the surname were a realm. Names have no
-- realm on Forever, so there every such entry is one of those: saved again under the full name, once. The
-- favorites and blocks as they were stay in blocks.before160.
function ns.OldName(name)
    if MyRealm() ~= "" or type(name) ~= "string" then return name end
    return (name:gsub("^([^%s%-]+)%-([^%s%-]+)$", "%1 %2"))
end
function ns.FixSavedNames()
    local b = Store()
    if b.names == 2 or MyRealm() ~= "" then return end
    local function Newer(a, c) return not c or (a.at or 0) > (c.at or 0) end
    local guilds = {}
    for key, g in pairs(b.guildOf) do
        local new = key:gsub("%-", "")
        if type(g) == "table" and Newer(g, guilds[new]) then guilds[new] = g end
    end
    b.before160 = { favs = b.favs, chars = b.chars }
    local new = { favs = {}, chars = {} }
    for _, kind in ipairs({ "favs", "chars" }) do
        for key, c in pairs(b[kind]) do
            local k = key:gsub("%-", "")
            if type(c) == "table" and Newer(c, new[kind][k]) then new[kind][k] = { name = ns.OldName(c.name), at = c.at } end
        end
    end
    for k, c in pairs(new.chars) do -- never on both: the later choice stands
        if new.favs[k] then if Newer(new.favs[k], c) then new.chars[k] = nil else new.favs[k] = nil end end
    end
    b.guildOf, b.favs, b.chars, b.names = guilds, new.favs, new.chars, 2
end
-- The short name to show for a full one: the first name, for someone met as a unit.
function ns.ShownName(full) return firstName[full] or full:match("^[^-]+") or full end

-- Names are compared without the realm here: it isn't always given for someone in your group.
local function Bare(full) return full and full:lower():match("^[^-]+") end
function ns.IsMe(name)
    local a = Bare(ns.FullName(name))
    return a ~= nil and a == Bare(ns.UnitFull("player"))
end

-- A list of players or groups without you, your group's members, and your own group.
function ns.WithoutMyGroup(list)
    local mine, raid = {}, IsInRaid()
    local function Mine(unit) local n = Bare(ns.UnitFull(unit)); if n then mine[n] = true end end
    Mine("player")
    if IsInGroup() then for i = 1, raid and GetNumGroupMembers() or GetNumSubgroupMembers() do Mine((raid and "raid" or "party") .. i) end end
    local function Is(name) local n = Bare(ns.FullName(name)); return n ~= nil and mine[n] == true end
    local out = {}
    for _, e in ipairs(list) do
        local own = Is(e.name)
        for _, m in ipairs(e.members or {}) do own = own or Is(m.name) end
        if not own then out[#out + 1] = e end
    end
    return out
end

local function GuildKey(g)
    if type(g) ~= "string" or not ns.Readable(g) then return nil end
    g = g:gsub("^%s+", ""):gsub("%s+$", "")
    return g ~= "" and g:lower() or nil, g
end

-- The guild Draft Pick last saw a player in, or nil: in none, never met, or forgotten.
function ns.GuildOf(name)
    local _, key = ns.FullName(name)
    local g = key and Store().guildOf[key]
    if type(g) == "table" then return g.guild end
    return nil
end

local function Learn(name, guild)
    if not ns.Feature("blocks") or not name or not ns.Readable(name) then return end
    local _, key = ns.FullName(name)
    if not key then return end
    if guild ~= nil and not ns.Readable(guild) then return end
    local list = Store().guildOf
    local e = list[key]
    if type(guild) ~= "string" or guild == "" then -- in no guild: nothing to remember
        if e then list[key] = nil end
        return
    end
    if e and e.guild == guild and time() - (e.at or 0) < DAY then return end -- noted within a day
    list[key] = { guild = guild, at = time() }
end

-- Once at login, or the list grows without end: forget players in no guild (older versions saved them) and players
-- not met for ns.GUILD_DAYS days. Those on your favorites or block lists stay, by name or by guild.
local function ForgetGuilds()
    local b, oldest = Store(), time() - (ns.GUILD_DAYS + 1) * DAY -- one more: noted once a day
    local function Listed(key, guild) return b.favs[key] or b.chars[key] or b.favGuilds[guild] or b.guilds[guild] end
    for key, e in pairs(b.guildOf) do
        local guild = type(e) == "table" and e.guild
        if not guild or ((e.at or 0) < oldest and not Listed(key, GuildKey(guild))) then b.guildOf[key] = nil end
    end
end

local function LearnUnit(unit)
    if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then return end
    local _, name = ns.UnitFull(unit)
    local guild = GetGuildInfo(unit)
    if guild == nil and not UnitIsVisible(unit) then return end -- not loaded yet: don't record "no guild"
    Learn(name, guild or false)
end

-- The game wants the name as written, with its space.
local function Ignored(full, name)
    local short = name:match("^[^-]+")
    local ok, ignored = pcall(function()
        return C_FriendList and C_FriendList.IsIgnored and (C_FriendList.IsIgnored(name) or C_FriendList.IsIgnored(short) or C_FriendList.IsIgnored(full))
    end)
    return ok and ignored
end

-- Where a player stands on your lists: "block" or "fav"; why ("blocked", "ignored", "favorite"
-- or "guild <name>"); and by which entry ("player" or "guild"). nil when on none, and always
-- while the feature is off. The first that applies wins: a blocked player (your ignore list
-- counts) > a favorite player > a blocked guild > a favorite guild.
function ns.ListStatus(name)
    if not ns.Feature("blocks") then return nil end
    local full, key = ns.FullName(name)
    if not key then return nil end
    local b = Store()
    if b.chars[key] then return "block", "blocked", "player" end
    if Ignored(full, name) then return "block", "ignored", "player" end
    if b.favs[key] then return "fav", "favorite", "player" end
    local g = ns.GuildOf(full)
    local gk = g and GuildKey(g)
    if gk and b.guilds[gk] then return "block", "guild " .. g, "guild" end
    if gk and b.favGuilds[gk] then return "fav", "guild " .. g, "guild" end
    return nil
end

-- Why a player is blocked ("blocked", "ignored" or "guild <name>"), or nil.
function ns.BlockedWhy(name)
    local kind, why = ns.ListStatus(name)
    return kind == "block" and why or nil
end

function ns.IsBlocked(name) return ns.BlockedWhy(name) ~= nil end

-- On your own lists (not counting the ignore list or a blocked guild).
function ns.IsBlockedCharacter(name)
    local _, key = ns.FullName(name)
    return key ~= nil and Store().chars[key] ~= nil
end
function ns.IsBlockedGuild(guild)
    local key = GuildKey(guild)
    return key ~= nil and Store().guilds[key] ~= nil
end

-- A favorite: a player you'd group with again, or one of a favorite guild, unless an entry
-- above it says otherwise (ns.ListStatus). Always false while the feature is off.
function ns.IsFavorite(name) return (ns.ListStatus(name)) == "fav" end

-- On your own favorite lists (whatever else applies).
function ns.IsFavoriteCharacter(name)
    local _, key = ns.FullName(name)
    return key ~= nil and Store().favs[key] ~= nil
end
function ns.IsFavoriteGuild(guild)
    local key = GuildKey(guild)
    return key ~= nil and Store().favGuilds[key] ~= nil
end

-- A player is a favorite or blocked, never both: each takes them off the other list.
function ns.FavoriteCharacter(name)
    local full, key = ns.FullName(name)
    if not key then return ns.Print("favorite whom? /draft fav First Surname.") end
    local b = Store()
    local wasBlocked = b.chars[key] ~= nil
    full = Written(name)
    b.favs[key], b.chars[key] = { name = full, at = time() }, nil
    ns.Print(full .. " is a favorite" .. (wasBlocked and "; no longer blocked" or "") .. ".")
    ns.BlocksChanged()
end

function ns.UnfavoriteCharacter(name)
    local full, key = ns.FullName(name)
    if not key or not Store().favs[key] then return ns.Print((full and Written(name) or "that player") .. " isn't a favorite.") end
    Store().favs[key] = nil
    ns.Print(Written(name) .. " is no longer a favorite.")
    ns.BlocksChanged()
end

function ns.BlockCharacter(name)
    local full, key = ns.FullName(name)
    if not key then return ns.Print("block whom? /draft block First Surname.") end
    local b = Store()
    local wasFavorite = b.favs[key] ~= nil
    full = Written(name)
    b.chars[key], b.favs[key] = { name = full, at = time() }, nil
    ns.Print(full .. " is blocked" .. (ns.GuildOf(full) and (" (guild " .. ns.GuildOf(full) .. ")") or "")
        .. (wasFavorite and "; no longer a favorite" or "") .. ".")
    ns.BlocksChanged()
end

function ns.UnblockCharacter(name)
    local full, key = ns.FullName(name)
    if not key or not Store().chars[key] then return ns.Print((full and Written(name) or "that player") .. " isn't on your block list.") end
    Store().chars[key] = nil
    ns.Print(Written(name) .. " is no longer blocked.")
    ns.BlocksChanged()
end

-- The guild's own spelling, if Draft Pick has seen one of its members; else as typed.
local function Spelled(key, shown)
    for _, seen in pairs(Store().guildOf) do
        if type(seen.guild) == "string" and seen.guild:lower() == key then return seen.guild end
    end
    return shown
end

-- A guild is a favorite or blocked, never both: each takes it off the other list.
function ns.BlockGuild(guild)
    local key, shown = GuildKey(guild)
    if not key then return ns.Print("block which guild? /draft blockguild Guild Name.") end
    shown = Spelled(key, shown)
    local b = Store()
    local wasFavorite = b.favGuilds[key] ~= nil
    b.guilds[key], b.favGuilds[key] = { name = shown, at = time() }, nil
    ns.Print("guild " .. shown .. " is blocked" .. (wasFavorite and "; no longer a favorite" or "") .. ".")
    ns.BlocksChanged()
end

function ns.FavoriteGuild(guild)
    local key, shown = GuildKey(guild)
    if not key then return ns.Print("favorite which guild? /draft favguild Guild Name.") end
    shown = Spelled(key, shown)
    local b = Store()
    local wasBlocked = b.guilds[key] ~= nil
    b.favGuilds[key], b.guilds[key] = { name = shown, at = time() }, nil
    ns.Print("guild " .. shown .. " is a favorite" .. (wasBlocked and "; no longer blocked" or "") .. ".")
    ns.BlocksChanged()
end

function ns.UnfavoriteGuild(guild)
    local key, shown = GuildKey(guild)
    if not key or not Store().favGuilds[key] then return ns.Print("guild " .. (shown or "?") .. " isn't a favorite.") end
    Store().favGuilds[key] = nil
    ns.Print("guild " .. shown .. " is no longer a favorite.")
    ns.BlocksChanged()
end

function ns.UnblockGuild(guild)
    local key, shown = GuildKey(guild)
    if not key or not Store().guilds[key] then return ns.Print("guild " .. (shown or "?") .. " isn't on your block list.") end
    Store().guilds[key] = nil
    ns.Print("guild " .. shown .. " is no longer blocked.")
    ns.BlocksChanged()
end

-- { favs and chars = { { name, guild, at } }, favGuilds and guilds = { { name, at } } }, each
-- sorted by name.
function ns.BlockList()
    local b, out = Store(), { favs = {}, chars = {}, favGuilds = {}, guilds = {} }
    for _, kind in ipairs({ "favs", "chars" }) do
        for _, c in pairs(b[kind]) do out[kind][#out[kind] + 1] = { name = c.name, guild = ns.GuildOf(c.name), at = c.at } end
    end
    for _, kind in ipairs({ "favGuilds", "guilds" }) do
        for _, g in pairs(b[kind]) do out[kind][#out[kind] + 1] = { name = g.name, at = g.at } end
    end
    for _, l in pairs(out) do table.sort(l, function(x, y) return x.name < y.name end) end
    return out
end

local changed = {} -- fn() run after the block list changes
function ns.OnBlocksChanged(fn) changed[#changed + 1] = fn end
function ns.BlocksChanged()
    for _, fn in ipairs(changed) do fn() end
    if ns.RefreshBoard then ns.RefreshBoard() end
end

-- Members of your group on your block list: a warning in chat, once per player per session.
local warned = {}
local function CheckGroup()
    if not ns.Feature("blocks") then return end
    local n = IsInRaid() and GetNumGroupMembers() or GetNumSubgroupMembers()
    for i = 1, n do
        local unit = (IsInRaid() and "raid" or "party") .. i
        LearnUnit(unit)
        local full, name = ns.UnitFull(unit)
        local why = full and ns.BlockedWhy(name)
        if why and not warned[full] and not UnitIsUnit(unit, "player") then
            warned[full] = true
            ns.Print(("|cffff6060%s in your group is on your block list (%s).|r"):format(name, why))
        end
    end
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "NAME_PLATE_UNIT_ADDED", "WHO_LIST_UPDATE", "PLAYER_LOGIN" }) do
    pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then ns.FixSavedNames(); return ForgetGuilds() end
    if not ns.Feature("blocks") then return end
    if event == "UPDATE_MOUSEOVER_UNIT" then LearnUnit("mouseover")
    elseif event == "PLAYER_TARGET_CHANGED" then LearnUnit("target")
    elseif event == "NAME_PLATE_UNIT_ADDED" then LearnUnit(unit)
    elseif event == "GROUP_ROSTER_UPDATE" then CheckGroup()
    elseif event == "WHO_LIST_UPDATE" and C_FriendList and C_FriendList.GetNumWhoResults then
        for i = 1, C_FriendList.GetNumWhoResults() do
            local w = C_FriendList.GetWhoInfo(i)
            if type(w) == "table" and w.fullName then Learn(w.fullName, w.fullGuildName or false) end
        end
    end
end)
ns.OnFeature(function(key, on) if key == "blocks" and on then CheckGroup() end end)

-- How blocked players and favorites show on the board: a dropdown each on the Fav/Block tab
-- and the settings page. Bump: the Fav/Block weight in Weights (BoardRadar.lua), 1
-- desirability point per 2%.
ns.LIST_MODES = {
    blocks = {
        { value = "hide", text = "Hide them", tip = "Blocked players, and groups with one, aren't on the board." },
        { value = "bump", text = "Bump down (a weight)", tip = "They lose desirability: the Fav/Block weight in Weights, 1 point per 2%. Proposed like anyone if they still come out on top." },
        { value = "bottom", text = "Bottom of the list", tip = "Last on the board, whatever the sort. Never proposed, and no Msg or Inv." },
        { value = "tooltip", text = "Warn in the tooltip only", tip = "Ranked like anyone; only the row's tooltip says they're blocked." },
    },
    favs = {
        { value = "only", text = "Show only favorites", tip = "Only favorites, and groups with one, are on the board." },
        { value = "bump", text = "Bump up (a weight)", tip = "They gain desirability: the Fav/Block weight in Weights, 1 point per 2%." },
        { value = "top", text = "Top of the list", tip = "First on the board, whatever the sort, and proposed first." },
        { value = "tooltip", text = "Mark in the tooltip only", tip = "Ranked like anyone; only the row's tooltip says they're a favorite." },
    },
}
local DEFAULT_MODE = { blocks = "bottom", favs = "bump" }

-- kind: "blocks" or "favs".
function ns.ListMode(kind)
    local m = DraftPickDB.listModes and DraftPickDB.listModes[kind]
    for _, c in ipairs(ns.LIST_MODES[kind]) do if c.value == m then return m end end
    return DEFAULT_MODE[kind]
end

function ns.SetListMode(kind, mode)
    DraftPickDB.listModes = DraftPickDB.listModes or {}
    DraftPickDB.listModes[kind] = mode
    if ns.RefreshRadar then ns.RefreshRadar() end
    ns.BlocksChanged()
end

-- Whether the Fav/Block weight counts (a list set to Bump): the radar shows its axis.
function ns.ListsWeighted()
    return ns.Feature("blocks") and (ns.ListMode("blocks") == "bump" or ns.ListMode("favs") == "bump")
end

-- Marks blocked players and favorites, and groups by the member whose entry decides
-- (ns.ListsOf), as their modes say; returns the list without the ones those modes hide
-- (counted in its hiddenBlocked and hiddenOthers). Each gets listLines (its tooltip lines,
-- every mode) and, unless its mode is the tooltip only: blocked (why) or favorite (their
-- name), a tag first in its text, and pin (1 first, -1 last, whatever the sort: ns.ByPin).
-- shunned (blocked, at the bottom): never proposed, no Msg or Inv. Nothing while the flag is
-- off.
function ns.MarkLists(list)
    if not ns.Feature("blocks") then return list end
    local bmode, fmode = ns.ListMode("blocks"), ns.ListMode("favs")
    local bump = math.floor((ns.Weights().lists or 0) / 2 + 0.5)
    local out = { hiddenBlocked = 0, hiddenOthers = 0 }
    for _, s in ipairs(list) do
        local names = {}
        for _, m in ipairs(s.group and (s.members or {}) or { s }) do names[#names + 1] = m.name end
        local best, lines = ns.ListsOf(names, s.group)
        local why = best and best.kind == "block" and (s.group and (best.who .. ": " .. best.why) or best.why)
        local fav = best and best.kind == "fav" and best.who
        s.blocked, s.favorite, s.shunned, s.pin, s.listLines = nil, nil, nil, nil, lines
        local tag
        if why and bmode ~= "tooltip" then
            s.blocked, tag = why, why == "blocked" and "BLOCKED" or ("BLOCKED (" .. why .. ")")
            if bmode == "bump" then s.desire = math.max(0, (s.desire or 0) - bump)
            elseif bmode == "bottom" then s.pin, s.shunned = -1, true end
        elseif fav and fmode ~= "tooltip" then
            local by = best.why ~= "favorite" and best.why -- a favorite guild's
            s.favorite = fav
            if s.group then tag = "FAVORITE (" .. fav .. (by and (": " .. by) or "") .. ")"
            else tag = by and ("FAVORITE (" .. by .. ")") or "FAVORITE" end
            if fmode == "bump" then s.desire = math.min(100, (s.desire or 0) + bump)
            elseif fmode == "top" then s.pin = 1 end
        end
        if tag then s.tags = tag .. ((s.tags and s.tags ~= "") and (", " .. s.tags) or "") end
        if why and bmode == "hide" then out.hiddenBlocked = out.hiddenBlocked + 1
        elseif fmode == "only" and not fav then out.hiddenOthers = out.hiddenOthers + 1
        else out[#out + 1] = s end
    end
    return out
end

-- The board footer's words about your lists ("" in the tooltip-only modes).
function ns.ListsFooter(list)
    if not ns.Feature("blocks") then return "" end
    local mode, n, t = ns.ListMode("blocks"), 0, ""
    for _, s in ipairs(list) do if s.blocked then n = n + 1 end end
    if mode == "hide" and (list.hiddenBlocked or 0) > 0 then t = (" %d blocked, hidden."):format(list.hiddenBlocked)
    elseif mode == "bump" and n > 0 then t = (" %d blocked, bumped down."):format(n)
    elseif mode == "bottom" and n > 0 then t = (" %d blocked, at the bottom (never proposed)."):format(n) end
    if ns.ListMode("favs") == "only" then t = t .. (" Only favorites shown (%d others hidden)."):format(list.hiddenOthers or 0) end
    return t
end

-- A tooltip line about one listed player (ns.ListStatus's kind and why). who: their name, for
-- a group's member.
function ns.ListNote(kind, why, who, group)
    if kind == "block" then
        if group then return ("Blocked: %s (%s)"):format(who, why) end
        return why == "blocked" and "Blocked" or ("Blocked (" .. why .. ")")
    end
    local by = why ~= "favorite" and (" (" .. why .. ")") or ""
    if group then return "Favorite in this group: " .. who .. by end
    return why == "favorite" and "One of your favorites" or ("A favorite" .. by)
end

local RANK = { block = { player = 4, guild = 2 }, fav = { player = 3, guild = 1 } }
-- Players (one, or a group's members, by name) against your lists: the entry that decides for
-- them all, the highest of a blocked player > a favorite player > a blocked guild > a
-- favorite guild ({ kind, why, who }, or nil), and a tooltip line for each listed player, the
-- deciding one first ({ { kind, text } }).
function ns.ListsOf(names, group)
    local best, top, lines = nil, 0, {}
    for _, name in ipairs(names) do
        local kind, why, by = ns.ListStatus(name)
        if kind then
            local who = name:match("^[^-]+") or name
            local rank = RANK[kind][by]
            if rank > top then best, top = { kind = kind, why = why, who = who }, rank end
            lines[#lines + 1] = { kind = kind, rank = rank, at = #lines, text = ns.ListNote(kind, why, who, group) }
        end
    end
    table.sort(lines, function(a, b) return a.rank > b.rank or (a.rank == b.rank and a.at < b.at) end)
    return best, lines
end

local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:12:12|t "
-- A tooltip's lines about your lists, in every mode (MarkLists' listLines, or ns.ListsOf's).
function ns.ListTooltipLines(tip, lines)
    for _, l in ipairs(lines or {}) do
        if l.kind == "block" then tip:AddLine(l.text, 1, 0.4, 0.4, true)
        else tip:AddLine(STAR .. l.text, 1, 0.82, 0, true) end
    end
end
