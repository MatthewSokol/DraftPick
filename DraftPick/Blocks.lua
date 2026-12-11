-- Draft Pick: block lists (BACKLOG 11; the "blocks" feature flag). Characters and guilds you
-- won't group with, account-wide, kept only in your saved variables and never sent to
-- anyone. Blizzard's own ignore list counts as blocked too. The game can't link a stranger's
-- characters to one player, so alts are blocked one by one.
-- Guilds: the Group Finder doesn't say a player's guild, so Draft Pick remembers the guild
-- of each player it meets as a unit (target, mouseover, your group, nameplates) or in /who.
local _, ns = ...

local function Store()
    DraftPickDB.blocks = DraftPickDB.blocks or {}
    local b = DraftPickDB.blocks
    b.chars, b.guilds, b.guildOf = b.chars or {}, b.guilds or {}, b.guildOf or {}
    return b
end

local function MyRealm()
    local r = GetNormalizedRealmName and GetNormalizedRealmName()
    if type(r) == "string" and r ~= "" then return r end
    return ((GetRealmName and GetRealmName()) or ""):gsub("[%s%-]", "")
end

-- "Name" or "Name-Realm" -> "Name-Realm" for display, and its lookup key (lower case).
function ns.FullName(name)
    if type(name) ~= "string" or not ns.Readable(name) then return nil end
    name = name:gsub("%s+", "")
    if name == "" then return nil end
    local n, r = name:match("^([^-]+)-(.+)$")
    n, r = n or name, r or MyRealm()
    n = n:sub(1, 1):upper() .. n:sub(2)
    local full = r ~= "" and (n .. "-" .. r) or n
    return full, full:lower()
end

local function GuildKey(g)
    if type(g) ~= "string" or not ns.Readable(g) then return nil end
    g = g:gsub("^%s+", ""):gsub("%s+$", "")
    return g ~= "" and g:lower() or nil, g
end

-- The guild Draft Pick last saw a player in: the name, false (no guild), or nil (never seen).
function ns.GuildOf(name)
    local _, key = ns.FullName(name)
    local g = key and Store().guildOf[key]
    if type(g) == "table" then return g.guild end
    return nil
end

local function Learn(name, realm, guild)
    if not ns.Feature("blocks") or not name or not ns.Readable(name) then return end
    local _, key = ns.FullName(realm and realm ~= "" and (name .. "-" .. realm) or name)
    if not key then return end
    if guild ~= nil and not ns.Readable(guild) then return end
    Store().guildOf[key] = { guild = (type(guild) == "string" and guild ~= "") and guild or false, at = time() }
end

local function LearnUnit(unit)
    if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then return end
    local name, realm = UnitName(unit)
    local guild = GetGuildInfo(unit)
    if guild == nil and not UnitIsVisible(unit) then return end -- not loaded yet: don't record "no guild"
    Learn(name, realm, guild or false)
end

-- Why a player is blocked ("blocked", "guild <name>" or "ignored"), or nil. Always nil while
-- the feature is off.
function ns.BlockedWhy(name)
    if not ns.Feature("blocks") then return nil end
    local full, key = ns.FullName(name)
    if not key then return nil end
    local b = Store()
    if b.chars[key] then return "blocked" end
    local g = ns.GuildOf(full)
    local gk = g and GuildKey(g)
    if gk and b.guilds[gk] then return "guild " .. g end
    local short = full:match("^[^-]+")
    local ok, ignored = pcall(function()
        return C_FriendList and C_FriendList.IsIgnored and (C_FriendList.IsIgnored(full) or C_FriendList.IsIgnored(short))
    end)
    if ok and ignored then return "ignored" end
    return nil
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

function ns.BlockCharacter(name)
    local full, key = ns.FullName(name)
    if not key then return ns.Print("block whom? /draft block Name or Name-Realm.") end
    Store().chars[key] = { name = full, at = time() }
    ns.Print(full .. " is blocked" .. (ns.GuildOf(full) and (" (guild " .. ns.GuildOf(full) .. ")") or "") .. ".")
    ns.BlocksChanged()
end

function ns.UnblockCharacter(name)
    local full, key = ns.FullName(name)
    if not key or not Store().chars[key] then return ns.Print((full or "that player") .. " isn't on your block list.") end
    Store().chars[key] = nil
    ns.Print(full .. " is no longer blocked.")
    ns.BlocksChanged()
end

function ns.BlockGuild(guild)
    local key, shown = GuildKey(guild)
    if not key then return ns.Print("block which guild? /draft blockguild Guild Name.") end
    for _, seen in pairs(Store().guildOf) do -- the guild's own spelling, if Draft Pick has seen it
        if type(seen.guild) == "string" and seen.guild:lower() == key then shown = seen.guild; break end
    end
    Store().guilds[key] = { name = shown, at = time() }
    ns.Print("guild " .. shown .. " is blocked.")
    ns.BlocksChanged()
end

function ns.UnblockGuild(guild)
    local key, shown = GuildKey(guild)
    if not key or not Store().guilds[key] then return ns.Print("guild " .. (shown or "?") .. " isn't on your block list.") end
    Store().guilds[key] = nil
    ns.Print("guild " .. shown .. " is no longer blocked.")
    ns.BlocksChanged()
end

-- { chars = { { name, guild, at } }, guilds = { { name, at } } }, each sorted by name.
function ns.BlockList()
    local b, out = Store(), { chars = {}, guilds = {} }
    for _, c in pairs(b.chars) do out.chars[#out.chars + 1] = { name = c.name, guild = ns.GuildOf(c.name), at = c.at } end
    for _, g in pairs(b.guilds) do out.guilds[#out.guilds + 1] = { name = g.name, at = g.at } end
    table.sort(out.chars, function(x, y) return x.name < y.name end)
    table.sort(out.guilds, function(x, y) return x.name < y.name end)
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
        local name, realm = UnitName(unit)
        local full = name and ns.Readable(name) and ns.FullName(realm and realm ~= "" and (name .. "-" .. realm) or name)
        local why = full and ns.BlockedWhy(full)
        if why and not warned[full] and not UnitIsUnit(unit, "player") then
            warned[full] = true
            ns.Print(("|cffff6060%s in your group is on your block list (%s).|r"):format(full, why))
        end
    end
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "NAME_PLATE_UNIT_ADDED", "WHO_LIST_UPDATE" }) do
    pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function(_, event, unit)
    if not ns.Feature("blocks") then return end
    if event == "UPDATE_MOUSEOVER_UNIT" then LearnUnit("mouseover")
    elseif event == "PLAYER_TARGET_CHANGED" then LearnUnit("target")
    elseif event == "NAME_PLATE_UNIT_ADDED" then LearnUnit(unit)
    elseif event == "GROUP_ROSTER_UPDATE" then CheckGroup()
    elseif event == "WHO_LIST_UPDATE" and C_FriendList and C_FriendList.GetNumWhoResults then
        for i = 1, C_FriendList.GetNumWhoResults() do
            local w = C_FriendList.GetWhoInfo(i)
            if type(w) == "table" and w.fullName then Learn(w.fullName, nil, w.fullGuildName or false) end
        end
    end
end)
ns.OnFeature(function(key, on) if key == "blocks" and on then CheckGroup() end end)

-- Marks blocked players (s.blocked = why) and groups with a blocked member (s.blocked =
-- "Name: why"): desirability 0 and the reason first in the row's text. They stay on the board
-- so you see them, but are never proposed. Nothing while the flag is off.
function ns.MarkBlocked(list)
    if not ns.Feature("blocks") then return end
    for _, s in ipairs(list) do
        local why
        if s.group then
            for _, m in ipairs(s.members or {}) do
                local w = m.name and ns.BlockedWhy(m.name)
                if w then why = (m.name:match("^[^-]+") or m.name) .. ": " .. w; break end
            end
        else
            why = s.name and ns.BlockedWhy(s.name)
        end
        s.blocked = why
        if why then
            s.desire = 0
            s.tags = "BLOCKED (" .. why .. ")" .. ((s.tags and s.tags ~= "") and (", " .. s.tags) or "")
        end
    end
end
