-- Draft Pick: whispers while your group is listed (DESIGN 13). Each whisper from a player
-- outside your group, friends and guild is kept with a judgement: in your ideal group, or
-- why not (listed for other dungeons, full, too high for kill XP, too low, no open seat for their roles, not the class
-- you're hoping for, far away). The board's whisper panel (BoardWhispers.lua) offers one
-- click each: Inv for a fit, Reply with a line tailored to the reason, or dismiss.
-- Nothing here sends, invites or replies on its own.
local _, ns = ...

ns.whispers = {} -- in arrival order: { name, class, text, time, status = "new" | "invited" | "replied" | "full sent" }
local MAX_AGE = 30 * 60

local function Short(n) return type(n) == "string" and (n:match("^[^-]+") or n) or nil end
local function ClassName(c) return c and ((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c]) or c:lower()) or "player" end
local ROLE_TEXT = { TANK = "tank", HEALER = "healer", DAMAGER = "damage dealer" }
local KEY = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }

local function Or(list)
    if #list <= 1 then return list[1] or "" end
    return table.concat(list, ", ", 1, #list - 1) .. " or " .. list[#list]
end

-- Their solo listing in your current search, if they have one.
function ns.FindSolo(name)
    local short = Short(name)
    for _, s in ipairs(ns.ReadAllSolo()) do
        if Short(s.name) == short then return s end
    end
end

local function IsFull(open) return #open == 0 or (GetNumGroupMembers and GetNumGroupMembers() >= 5) end

-- { ideal = bool, reason = nil | "blocked" | "full" | "dungeon" | "high" | "low" | "role" | "class" | "far", ... }
-- A blocked player (Blocks.lua, only with the block lists flag) gets no Inv and no Reply.
function ns.JudgeWhisper(w, comp)
    local blocked = ns.BlockedWhy and ns.BlockedWhy(w.name)
    if blocked then return { reason = "blocked", blocked = blocked, class = w.class } end -- no Inv, no Reply
    comp = comp or ns.BuildComp()
    local open = {}
    for _, sl in ipairs(comp.slots) do if not sl.member then open[#open + 1] = sl end end
    if IsFull(open) then return { reason = "full" } end
    local s = ns.FindSolo(w.name)
    local class, level = (s and s.class) or w.class, s and s.level
    local j = { solo = s, class = class, level = level }
    local _, other = ns.FilterByDungeon(s and { s } or {})
    if other > 0 then j.reason = "dungeon"; return j end -- listed for other dungeons only
    local dungeons = ns.SearchedDungeons()
    if level and ns.TooHigh(level, dungeons) then j.reason = "high"; return j end
    local min -- the lowest of them: too low for one may suit another
    for _, d in ipairs(dungeons) do
        local m = type(d.min) == "number" and d.min or 0
        if not min or m < min then min = m end
    end
    if level and min and min > 0 and level < min - 2 then j.reason, j.min = "low", min; return j end
    local function Offers(role)
        if not class or not ns.ROLE_FIT[role][class] then return false end
        if s then return s[KEY[role]] end
        return true -- no listing: any role their class plays
    end
    local seat, roles, picks, seen = false, {}, {}, {}
    for _, sl in ipairs(open) do
        if Offers(sl.role) then
            seat = true
            if not sl.pick or sl.pick == class then j.ideal, j.role = true, sl.role end
        end
        if not seen[sl.role] then seen[sl.role] = true; roles[#roles + 1] = ROLE_TEXT[sl.role] end
        if sl.pick and not seen[sl.pick] then seen[sl.pick] = true; picks[#picks + 1] = ClassName(sl.pick) end
    end
    for _, p in ipairs(s and ns.BoardProposed and ns.BoardProposed() or {}) do
        if p.solo and Short(p.solo.name) == Short(s.name) then j.ideal, j.role = true, p.role end
    end
    if j.ideal then
        if s and s.zone and ns.Closeness(s.zone) < 0.6 then j.far, j.reason = s.zone, "far" end -- a fit, but you may prefer to reply
        return j
    end
    if not seat then j.reason, j.want = "role", Or(roles); return j end
    if s and s.zone and ns.Closeness(s.zone) < 0.6 and #picks == 0 then j.reason = "far"; return j end
    j.reason, j.want = "class", Or(#picks > 0 and picks or roles)
    return j
end

local LATER = " I'll let you know if things change."
local LINES = {
    dungeon = "Thanks {name}! We're only doing {dungeon} right now." .. LATER,
    full = "Sorry {name}, we just filled up. Thanks for the whisper, I'll let you know if a spot opens.",
    high = "Thanks {name}! {dungeon} would be gray for you at {level}, so no kill XP for you there." .. LATER,
    low = "Thanks {name}! We're aiming for level {min}+ for {dungeon}." .. LATER,
    role = "Thanks {name}! We're looking for a {want} right now." .. LATER,
    class = "Thanks {name}! We're hoping for a {want} right now." .. LATER,
    far = "Thanks {name}! We're meeting {zone}, a bit far from you." .. LATER,
}
local SHORT = { blocked = "blocked", dungeon = "listed for other dungeons", full = "group full", high = "too high for kill XP", low = "level too low",
    role = "no seat for their roles", class = "not the class you want", far = "far away" }

function ns.WhisperReason(j)
    if j.ideal then return j.far and ("fits (" .. ROLE_TEXT[j.role] .. "), in " .. j.far) or ("fits (" .. ROLE_TEXT[j.role] .. ")") end
    if j.reason == "blocked" then return j.blocked == "blocked" and "blocked" or ("blocked (" .. j.blocked .. ")") end
    return SHORT[j.reason] or "?"
end

-- The tailored reply for a whisper that isn't a fit (or any whisper once you're full).
function ns.WhisperReply(w, j)
    local line = LINES[j.reason] or LINES.class
    return (line:gsub("{(%a+)}", function(k)
        if k == "name" then return Short(w.name) or "there" end
        if k == "dungeon" then
            local names = {}
            for i, d in ipairs(ns.SearchedDungeons()) do if i <= 3 then names[i] = d.name end end
            return names[1] and Or(names) or "the dungeon"
        end
        if k == "level" then return tostring(j.level or "") end
        if k == "min" then return tostring(j.min or "") end
        if k == "want" then return j.want or "different class" end
        if k == "zone" then
            local o = ns.DistanceOrigin()
            if o.dungeon then return "at " .. o.dungeon .. " (" .. o.zones[1] .. ")" end
            return "in " .. (GetRealZoneText() or "our zone")
        end
    end))
end

-- Whispers count while you have a listing, from players who aren't friends, guildmates or
-- in your group.
local function Stranger(name, guid)
    if UnitInParty and (UnitInParty(name) or UnitInParty(Short(name))) then return false end
    if ns.Readable(guid) and type(guid) == "string" and guid ~= "" then
        if C_FriendList and C_FriendList.IsFriend and C_FriendList.IsFriend(guid) then return false end
        if IsGuildMember and IsGuildMember(guid) then return false end
    end
    return true
end

function ns.Listed()
    return C_LFGList and C_LFGList.HasActiveEntryInfo and C_LFGList.HasActiveEntryInfo() or false
end

function ns.FindWhisper(name)
    for _, w in ipairs(ns.whispers) do if w.name == name then return w end end
end

function ns.OnWhisper(text, name, flags, guid)
    if ns.IsDemo and ns.IsDemo() then return end -- paused: the demo's panel holds made-up whispers
    if not ns.Readable(name) or type(name) ~= "string" or name == "" or flags == "GM" then return end
    if not ns.Listed() or not Stranger(name, guid) then return end
    local w = ns.FindWhisper(name)
    if not w then
        local class
        if ns.Readable(guid) and type(guid) == "string" and GetPlayerInfoByGUID then
            local _, c = GetPlayerInfoByGUID(guid)
            if ns.Readable(c) then class = c end
        end
        w = { name = name, class = class, status = "new" }
        table.insert(ns.whispers, w)
    end
    w.text, w.time = ns.Readable(text) and text or w.text, GetTime()
    return w
end

-- Drops whispers older than 30 minutes, dismissed ones and players now in your group.
function ns.PruneWhispers()
    local now, keep = GetTime(), {}
    for _, w in ipairs(ns.whispers) do
        local inGroup = UnitInParty and (UnitInParty(w.name) or UnitInParty(Short(w.name)))
        if now - (w.time or now) < MAX_AGE and w.status ~= "dismissed" and not inGroup then keep[#keep + 1] = w end
    end
    ns.whispers = keep
end

-- Keep whispers that are a fit hidden? Hiding only changes what your chat window shows.
function ns.HideOthers() return DraftPickDB and DraftPickDB.hideWhispers == true end

-- Events: keep whispers while listed; hide (in chat only) those that aren't a fit, if chosen.
local f = CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_WHISPER")
f:SetScript("OnEvent", function(_, _, text, name, _, _, _, flags, _, _, _, _, _, guid)
    if ns.OnWhisper(text, name, flags, guid) and ns.RefreshWhispers then ns.RefreshWhispers() end
end)

if ChatFrame_AddMessageEventFilter then
    local lastLine, lastHide
    ChatFrame_AddMessageEventFilter("CHAT_MSG_WHISPER", function(_, _, text, name, _, _, _, flags, _, _, _, _, line, guid)
        if not ns.HideOthers() then return false end
        if line and line == lastLine then return lastHide end -- one judgement per line, for every chat tab
        lastLine, lastHide = line, false
        local w = ns.OnWhisper(text, name, flags, guid) -- the filter may run before our own event
        if w and w.status == "new" then
            local ok, j = pcall(ns.JudgeWhisper, w)
            lastHide = ok and j and not j.ideal or false
        end
        return lastHide
    end)
end
