-- Draft Pick: sharing instance goals (the "goals" feature flag). In a group, each member's
-- Draft Pick shares its goals for the dungeon on the group's hidden addon channel, so every
-- member sees who still wants what. Outside your group, goals go only on request: selecting
-- a player's or group's row on your board sends that one player (a group's leader) one
-- request, and their Draft Pick answers only if they allow it (the Goals settings; off by
-- default). A leader passes on only the goals of members who allow it too. Blocked players
-- get no answer.
-- Messages: "Q;<dungeon>" asks; "G;<who>;<dungeon>;<flags>;<part>;<parts>;<item ids>" answers
-- (who: empty for the sender, else the member a leader passes on; flags: x XP, q quests,
-- o answers outside the group). The ids are main spec items; "T;<who>;<dungeon>;<id>:<tier>,..."
-- follows with the tiers that aren't a plain MS upgrade (off spec items only show there, so
-- versions before 1.5.0, which skip T, don't count them). Each stays under the 255-byte limit.
local _, ns = ...

local PREFIX = "DraftPick"
local known, asked, answered, roster = {}, {}, {}, {}
local lastSent, nextSend, waiting = nil, 0, false

local function SendMsg(text, channel, target)
    if ns.DemoBlocks(nil, true) then return end -- the demo tour sends nothing
    local send = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
    if send then pcall(send, PREFIX, text, channel, target) end
end

local function Me() return (ns.FullName(UnitName("player"))) end

local function ReadRoster()
    roster = {}
    local raid = IsInRaid()
    for i = 1, raid and GetNumGroupMembers() or GetNumSubgroupMembers() do
        local unit = (raid and "raid" or "party") .. i
        local name, realm = UnitName(unit)
        local full = name and ns.Readable(name) and ns.FullName(realm and realm ~= "" and (name .. "-" .. realm) or name)
        if full and full ~= Me() then
            local _, class = UnitClass(unit)
            roster[full] = class and ns.Readable(class) and class or true
        end
    end
end

local function GroupChannel() return IsInRaid() and "RAID" or "PARTY" end

local function Flags(g, outside)
    return (g.xp and "x" or "") .. (g.quests and "q" or "") .. (outside and "o" or "")
end

-- A list as comma-separated chunks of at most room characters (always one, even if empty).
local function Chunks(list, room)
    table.sort(list)
    local chunks, cur, len = {}, {}, 0
    for _, id in ipairs(list) do
        if #cur > 0 and len + #id + 1 > room then chunks[#chunks + 1], cur, len = table.concat(cur, ","), {}, 0 end
        cur[#cur + 1], len = id, len + #id + 1
    end
    chunks[#chunks + 1] = table.concat(cur, ",")
    return chunks
end

-- The messages for one player's goals: item ids split so each message stays short.
function ns.GoalMessages(who, key, flags, items)
    local ids, tiers = {}, {}
    for id, tier in pairs(items or {}) do
        if tier == true or tier <= 2 then ids[#ids + 1] = tostring(id) end
        if tier ~= true and tier ~= 2 then tiers[#tiers + 1] = id .. ":" .. tier end
    end
    local head = "G;" .. who .. ";" .. key .. ";" .. flags .. ";"
    local chunks = Chunks(ids, 240 - #head - 8)
    local out = {}
    for i, c in ipairs(chunks) do out[i] = head .. i .. ";" .. #chunks .. ";" .. c end
    head = "T;" .. who .. ";" .. key .. ";"
    for _, c in ipairs(#tiers > 0 and Chunks(tiers, 240 - #head) or {}) do out[#out + 1] = head .. c end
    return out
end

local function MyMessages(key)
    local g = key and ns.GoalsInUse(ns.GoalKey(key))
    if not g then return nil end
    return ns.GoalMessages("", g.key, Flags(g, DraftPickDB.goalsShareOutside == true), g.items)
end

-- Your goals for the dungeon, to your group: when they change, someone joins or asks.
-- At most once every 2 seconds; only when they differ from the last sent, unless force.
local function ShareWithGroup(force)
    if not ns.Feature("goals") or not IsInGroup() then return end
    local msgs = MyMessages(ns.GoalDungeon())
    if not msgs then return end
    local sig = table.concat(msgs, "\n")
    if sig == lastSent and not force then return end
    local wait = nextSend - GetTime()
    if wait > 0 then
        if not waiting then
            waiting = true
            C_Timer.After(wait, function() waiting = false; ShareWithGroup(force) end)
        end
        return
    end
    lastSent, nextSend = sig, GetTime() + 2
    for _, m in ipairs(msgs) do SendMsg(m, GroupChannel()) end
end

-- What a player wants in a dungeon, once known: { xp, quests, outside, items = { [id] = tier, or true from
-- a version before tiers } }. A group member's while they're in your group; anyone else's for 15 minutes after they answered.
function ns.KnownGoals(name, key)
    local full = ns.FullName(name)
    local k = full and key and known[full] and known[full][ns.GoalKeyId(key)]
    if not k or k.got < k.parts then return nil end
    if not roster[full] and GetTime() - k.at > 900 then return nil end
    return k
end

local function Store(name, key, flags, part, parts, ids)
    known[name] = known[name] or {}
    key = ns.GoalKeyId(key)
    local k = known[name][key]
    if part == 1 or not k then k = { items = {}, got = 0 }; known[name][key] = k end
    k.xp, k.quests, k.outside = flags:find("x", 1, true) ~= nil, flags:find("q", 1, true) ~= nil, flags:find("o", 1, true) ~= nil
    for id in ids:gmatch("%d+") do k.items[tonumber(id)] = true end
    k.got, k.parts, k.at = k.got + 1, parts, GetTime()
    if k.got >= k.parts then ns.GoalsChanged() end
end

local function StoreTiers(name, key, list)
    local k = known[name] and known[name][ns.GoalKeyId(key)]
    if not k then return end
    for id, tier in list:gmatch("(%d+):([1-4])") do k.items[tonumber(id)] = tonumber(tier) end
    ns.GoalsChanged()
end

-- Selecting a row on the board: one request to that one player (a group's leader), for the
-- dungeon goals are about. Not again for the same player and dungeon for 5 minutes.
function ns.RequestGoals(name)
    if not ns.Feature("goals") then return end
    local key, full = ns.GoalDungeon(), ns.FullName(name)
    if not key or not full or full == Me() or roster[full] or ns.IsBlocked(full) then return end
    local a = asked[full]
    if a and a.key == key and GetTime() - a.at < 300 then return end
    asked[full] = { key = key, at = GetTime() }
    SendMsg("Q;" .. key, "WHISPER", name)
    ns.Log("verbose", "asked " .. full .. " for their goals in " .. key .. ".")
end

-- The group's goals for any dungeon (the Group's goals window): one request to the group, not again for the same
-- dungeon within 10 seconds, unless someone's goals for it are still missing after 3.
local groupAsked = {}
function ns.AskGroupGoals(key)
    if not ns.Feature("goals") or not IsInGroup() then return end
    local id, missing = ns.GoalKeyId(key), false
    for name in pairs(roster) do missing = missing or not ns.KnownGoals(name, key) end
    if groupAsked[id] and GetTime() - groupAsked[id] < (missing and 3 or 10) then return end
    groupAsked[id] = GetTime()
    SendMsg("Q;" .. key, GroupChannel())
end

-- A request from outside the group: yours, and as leader the members who allow it.
local function AnswerOutside(from, key)
    local msgs = MyMessages(key)
    if not msgs then return end
    for _, m in ipairs(msgs) do SendMsg(m, "WHISPER", from) end
    if not UnitIsGroupLeader("player") then return end
    key = ns.GoalKey(key)
    for name in pairs(roster) do
        local k = ns.KnownGoals(name, key)
        if k and k.outside then
            for _, m in ipairs(ns.GoalMessages(name, key, Flags(k, true), k.items)) do SendMsg(m, "WHISPER", from) end
        end
    end
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, event, prefix, text, channel, sender)
    if event ~= "CHAT_MSG_ADDON" then
        local before = roster
        ReadRoster()
        local joined = false
        for name in pairs(roster) do if not before[name] then joined = true end end
        if joined and ns.Feature("goals") then
            ShareWithGroup(true)
            local key = ns.GoalDungeon()
            if key then SendMsg("Q;" .. key, GroupChannel()) end
        end
        return
    end
    if prefix ~= PREFIX or not ns.Feature("goals") then return end
    if type(text) ~= "string" or type(sender) ~= "string" or not ns.Readable(text) or not ns.Readable(sender) then return end
    local from = ns.FullName(sender)
    if not from or from == Me() then return end
    local kind, rest = text:match("^(%a);(.*)$")
    if kind == "Q" and rest ~= "" then
        if roster[from] then
            local key = ns.GoalKey(rest)
            if key == ns.GoalDungeon() then return ShareWithGroup(true) end
            for _, m in ipairs(MyMessages(key) or {}) do SendMsg(m, GroupChannel()) end
            return
        end
        if channel ~= "WHISPER" or DraftPickDB.goalsShareOutside ~= true or ns.IsBlocked(from) then return end
        if answered[from] and GetTime() - answered[from] < 30 then return end
        answered[from] = GetTime()
        return AnswerOutside(sender, rest)
    elseif kind == "R" then
        if roster[from] and ns.RollReason then ns.RollReason(from, rest) end
    elseif kind == "G" or kind == "T" then
        local who, key, flags, part, parts, ids = rest:match("^([^;]*);([^;]+);(%a*);(%d+);(%d+);([%d,]*)$")
        local tiers
        if kind == "T" then who, key, tiers = rest:match("^([^;]*);([^;]+);([%d:,]+)$") end
        if not key then return end
        if not roster[from] then -- outside the group: only answers to our own request
            local a = asked[from]
            if channel ~= "WHISPER" or not a or GetTime() - a.at > 120 then return end
        end
        local name = who ~= "" and ns.FullName(who) or from
        if not name or name == Me() then return end
        if tiers then return StoreTiers(name, ns.GoalKey(key), tiers) end
        Store(name, ns.GoalKey(key), flags, tonumber(part), tonumber(parts), ids)
    end
end)

-- One line to your group's Draft Picks (Drops.lua: why you rolled Need).
function ns.TellGroup(text) if IsInGroup() then SendMsg(text, GroupChannel()) end end

-- Your group's members: { [full name] = class, or true when it isn't known }, for who wants what.
function ns.GroupNames() return roster end

if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
elseif RegisterAddonMessagePrefix then RegisterAddonMessagePrefix(PREFIX) end
ns.OnGoalsChanged(function() ShareWithGroup(false) end)
