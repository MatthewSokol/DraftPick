-- Draft Pick: listings. Players with the board open are listed to each other, beside the Group
-- Finder's own listings (never instead of them: a mark says which is which). It works over a
-- hidden chat channel that only Draft Picks read.
-- You're listed only while all of these hold: you're solo or lead your group, the board is on
-- Form or Join with one dungeon searched or picked, it suits your level, and you aren't in an
-- instance. It ends 2 minutes after the board closes. What's sent: your name (the game adds
-- it), level, class, roles, dungeon and open seats. Never your wishlist.
-- Nothing is sent or joined until you've closed a one-time notice (it has a "Don't list me"
-- button). If the server refuses the channel, Draft Pick stops for a while, then for good
-- after three times, and Blizzard's listings carry on as always.
-- The channel sends your own messages back to you. That echo is how Draft Pick knows it works:
-- the game can accept a message and still not deliver it.
-- Messages: "L;1;<level>;<class>;<roles>;<activity id>;<size>;<open seats>" lists you ("A;..."
-- the same, and asks the others to list themselves again); "X" takes it off.
local _, ns = ...

local PREFIX, CHANNEL = "DraftPickList", "DraftPickLFG"
local EVERY, LASTS, AFTER = 60, 150, 120 -- seconds: repeat, forget others, stay listed once the board closes
local KEYS = { T = "TANK", H = "HEALER", D = "DAMAGER" }

local listed = {} -- others' listings by full name: { name, class, level, roles, act, size, open, at }
local last = { at = -1000 } -- your own last message: payload, at
local echo = {} -- first: your first message in this channel; at: your last one that came back
local ECHO = 15 -- seconds to wait for it
local running, joined, joinAt, openAt = false, false, 0, -1000
local refused, retryAt, loginAt = 0, 0, nil

-- Who sees you ------------------------------------------------------------------------------

ns.VISIBILITY = {
    { value = "listed", text = "Listed", tip = "Other Draft Picks see you while you look for a group here, and you see them, beside the Group Finder's own listings." },
    { value = "blizzard", text = "Blizzard only", tip = "Only the Group Finder's own listings. Draft Pick doesn't list you, and doesn't show Draft Pick listings." },
}
local LOOK = { value = "look", text = "Look only", tip = "See Draft Pick listings without being listed, for looking ahead or testing. Goes back to Listed when you log out." }
function ns.Visibility()
    if DraftPickDB.listings == "blizzard" then return "blizzard" end
    return ns.Feature("lookonly") and DraftPickCharDB and DraftPickCharDB.lookOnly and "look" or "listed"
end
function ns.VisibilityChoices()
    local out = { ns.VISIBILITY[1], ns.VISIBILITY[2] }
    if ns.Feature("lookonly") then out[3] = LOOK end
    return out
end
function ns.VisibilityText()
    for _, c in ipairs(ns.VisibilityChoices()) do if c.value == ns.Visibility() then return c.text end end
end
function ns.SetVisibility(v)
    DraftPickCharDB = DraftPickCharDB or {}
    DraftPickDB.listings = v == "blizzard" and v or nil
    DraftPickCharDB.lookOnly = v == "look" or nil
    ns.ListingTick()
    if ns.ListenTick then ns.ListenTick() end
    if ns.RefreshBoard then ns.RefreshBoard() end
end

-- The channel ---------------------------------------------------------------------------------

local function Number()
    local n = GetChannelName and GetChannelName(CHANNEL)
    return type(n) == "number" and n > 0 and n or nil
end

local function Refuse(why)
    refused, joined, listed, echo = refused + 1, false, {}, {}
    retryAt = refused >= 3 and math.huge or GetTime() + 900 * 2 ^ (refused - 1)
    ns.Log("basic", "Draft Pick listings aren't available right now (" .. why .. "). The Group Finder's own listings still show.")
end

-- Joins a channel and keeps it out of every chat window.
function ns.JoinHidden(name)
    if ns.DemoBlocks(nil, true) or not JoinTemporaryChannel then return end
    pcall(JoinTemporaryChannel, name)
    C_Timer.After(2, function()
        for i = 1, NUM_CHAT_WINDOWS or 10 do
            if ChatFrame_RemoveChannel and _G["ChatFrame" .. i] then pcall(ChatFrame_RemoveChannel, _G["ChatFrame" .. i], name) end
        end
    end)
end

local function JoinList()
    if ns.DemoBlocks(nil, true) then return end
    if joined or GetTime() < retryAt or not JoinTemporaryChannel then return end
    -- Not in the first seconds after login: the channel would take General's number.
    if not loginAt or GetTime() - loginAt < 20 then return end
    joined, joinAt = true, GetTime()
    ns.JoinHidden(CHANNEL)
end

local function Leave()
    if not joined then return end
    joined, listed, echo = false, {}, {}
    if Number() and LeaveChannelByName then pcall(LeaveChannelByName, CHANNEL) end
end

-- true when it went out.
local function SendList(text)
    if ns.DemoBlocks(nil, true) then return end
    local n = Number()
    if not n then return false end
    local ok, code = pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, "CHANNEL", n)
    if ok and (code == nil or code == true or code == 0) then echo.first = echo.first or GetTime(); return true end
    if code == 3 or code == 8 or code == 11 then last.at = GetTime(); return false end -- busy, or a boss fight: later
    Refuse("the server refused a message")
    return false
end

-- "yes": your messages come back. "no": none has, so others may not get them. nil: too early to say.
function ns.ListingEcho()
    if echo.at then return "yes" end
    return echo.first and GetTime() - echo.first > ECHO and "no" or nil
end
local function CheckEcho()
    if echo.told or ns.ListingEcho() ~= "no" then return end
    echo.told = true
    ns.Log("basic", "Your Draft Pick listing was sent, but it didn't come back from the channel, so others may not see it. The Group Finder's own listings still work.")
    if ns.RefreshBoard and DraftPickBoard and DraftPickBoard:IsVisible() then ns.RefreshBoard() end -- the footer says so too
end

-- Your listing --------------------------------------------------------------------------------

local function Letters(roles)
    local out = ""
    for _, l in ipairs({ "T", "H", "D" }) do if roles[KEYS[l]] then out = out .. l end end
    return out
end

-- What others would see now, or nil when you aren't to be listed.
function ns.MyListing()
    if ns.Visibility() ~= "listed" or not DraftPickDB.listNotice or IsInRaid() or (IsInInstance()) then return nil end
    local size = IsInGroup() and GetNumGroupMembers() or 1
    if size > 4 or (size > 1 and not UnitIsGroupLeader("player")) then return nil end
    local view = ns.BoardView()
    if view ~= "form" and view ~= "join" then return nil end
    local d = ns.SearchedDungeons()
    if #d ~= 1 or not ns.LevelFits(d[1].min, d[1].max, ns.GoalTopBossLevel(ns.GoalKey(d[1].name))) then return nil end
    local me, roles, open = ns.Me(), {}, ""
    for _, r in ipairs(me.roles) do roles[r] = true end
    if size > 1 then
        local seats = {}
        for _, sl in ipairs(ns.BuildComp().slots) do if not sl.member then seats[sl.role] = true end end
        open = Letters(seats)
    end
    return ("1;%d;%s;%s;%d;%d;%s"):format(me.level, me.class, Letters(roles), d[1].id, size, open)
end

local function Send(kind)
    local mine = ns.MyListing()
    if not mine then return end
    if SendList((kind or "L") .. ";" .. mine) then last.payload, last.at = mine, GetTime() end
end

-- Every few seconds while the board is open (and 2 minutes after): join, list, repeat, end.
function ns.ListingTick()
    if ns.IsDemo and ns.IsDemo() then return end
    local now = GetTime()
    if DraftPickBoard and DraftPickBoard:IsVisible() then openAt = now end
    if ns.Visibility() == "blizzard" or not DraftPickDB.listNotice or now - openAt > AFTER then
        if last.payload then SendList("X"); last.payload = nil end
        return Leave()
    end
    JoinList()
    if not joined then return end
    if not Number() then
        if now - joinAt > 10 then Refuse("no channel") end
        return
    end
    CheckEcho()
    local mine = ns.MyListing()
    if not mine then
        if last.payload then SendList("X"); last.payload = nil end
    elseif not last.payload then
        if now - last.at >= 5 then Send("A") end
    elseif (mine ~= last.payload and now - last.at >= 10) or now - last.at >= EVERY then
        Send()
    end
    local gone = false
    for name, l in pairs(listed) do if now - l.at > LASTS then listed[name], gone = nil, true end end
    if gone and ns.RefreshBoard then ns.RefreshBoard() end
end

local function Loop()
    ns.ListingTick()
    if GetTime() - openAt <= AFTER + 10 then C_Timer.After(5, Loop) else running = false end
end
-- The board opened.
function ns.StartListing()
    if ns.IsDemo and ns.IsDemo() then return end
    openAt = GetTime()
    if not DraftPickDB.listNotice and ns.Visibility() == "listed" then ns.ShowListNotice() end
    if not running then running = true; C_Timer.After(1, Loop) end
end

-- Others' listings ------------------------------------------------------------------------------

local soon = false
local function Redraw()
    if soon then return end
    soon = true
    C_Timer.After(1, function() soon = false; if ns.RefreshBoard and DraftPickBoard and DraftPickBoard:IsVisible() then ns.RefreshBoard() end end)
end

local function Heard(text, sender)
    local full = ns.FullName(sender)
    if not full then return end
    if ns.IsMe(sender) then
        local first = not echo.at
        echo.at = GetTime()
        if first then
            ns.Log("basic", "Draft Pick's listing channel works: your own message came back.")
            if echo.told then Redraw() end -- the footer said it might not
        end
        return
    end
    if text == "X" then
        if listed[full] then listed[full] = nil; Redraw() end
        return
    end
    local kind, level, class, roles, act, size, open = text:match("^([LA]);1;(%d+);(%u+);([THD]*);(%d+);([1-4]);([THD]*)$")
    level = tonumber(level)
    if not kind or not ns.GEAR[class] or level < 1 or level > 60 then return end
    if not listed[full] then
        local n = 0
        for _ in pairs(listed) do n = n + 1 end
        if n >= 200 then return end
    end
    listed[full] = { name = ns.DisplayName(sender), class = class, level = level, roles = roles, act = tonumber(act), size = tonumber(size), open = open, at = GetTime() }
    Redraw()
    if kind == "A" and last.payload and GetTime() - last.at > 15 then -- someone new: show yourself, not all at once
        C_Timer.After(1 + math.random() * 4, function() if last.payload and GetTime() - last.at > 15 then Send() end end)
    end
end

-- Draft Pick listings to show: for the dungeons you searched, else those for your level.
function ns.DraftListings()
    local out, want = {}, nil
    if ns.Visibility() == "blizzard" then return out end
    for _, d in ipairs(ns.SearchedDungeons()) do want = want or {}; want[d.id] = true end
    for full, l in pairs(listed) do
        local info = C_LFGList.GetActivityInfoTable and C_LFGList.GetActivityInfoTable(l.act)
        if type(info) == "table" and ns.Readable(info) and GetTime() - l.at <= LASTS then
            if want and want[l.act] or (not want and ns.LevelFits(info.minLevelSuggestion, info.maxLevelSuggestion)) then
                out[#out + 1] = { full = full, l = l, min = info.minLevelSuggestion, max = info.maxLevelSuggestion }
            end
        end
    end
    table.sort(out, function(a, b) return a.full < b.full end)
    return out
end

-- How many Draft Pick listings each dungeon has, for the board's Dungeon list.
function ns.DraftCounts()
    local n = {}
    if ns.Visibility() == "blizzard" then return n end
    for _, l in pairs(listed) do n[l.act] = (n[l.act] or 0) + 1 end
    return n
end

-- list (Blizzard's) with the Draft Pick listings of that kind added. A player in both shows
-- once, as Blizzard's listing, marked as in both.
local function Merge(list, group)
    local at = {}
    for _, e in ipairs(list) do local full = ns.FullName(e.name); if full then at[full] = e end end
    for _, d in ipairs(ns.DraftListings()) do
        local l = d.l
        if (l.size > 1) == group then
            if at[d.full] then at[d.full].dp = "both"
            else
                local has = function(k, s) return s:find(k, 1, true) ~= nil end
                local e = { id = "dp:" .. d.full, dp = "only", name = l.name, class = l.class, level = l.level, activities = { l.act },
                    tank = has("T", l.roles), healer = has("H", l.roles), dps = has("D", l.roles) }
                if group then
                    local role = #l.roles == 1 and KEYS[l.roles] or nil
                    e.group, e.size, e.rolesKnown, e.minLevel, e.maxLevel = true, l.size, true, d.min, d.max
                    e.members = { { name = l.name, class = l.class, level = l.level, role = role, relation = "party", kinds = ns.Kinds(l.class, role) } }
                    e.closed = { TANK = not has("T", l.open), HEALER = not has("H", l.open), DAMAGER = not has("D", l.open) }
                    e.counts = { TANK = e.closed.TANK and 1 or 0, HEALER = e.closed.HEALER and 1 or 0 }
                    e.counts.DAMAGER = math.max(0, l.size - e.counts.TANK - e.counts.HEALER)
                    ns.SummarizeGroup(e)
                end
                list[#list + 1] = e
            end
        end
    end
    return list
end
local readSolo, readGroups = ns.ReadAllSolo, ns.ReadAllGroups
function ns.ReadAllSolo()
    local list, skipped = readSolo()
    return Merge(list, false), skipped
end
-- Not on Merge: a Draft Pick listing doesn't say who the other members are, so their seats can't be planned.
function ns.ReadAllGroups()
    local list = readGroups()
    return ns.BoardView() == "merge" and list or Merge(list, true)
end

-- The mark before a name on the board, and the tooltip's words for it.
function ns.ListingMark(e) return e.dp and "|cff66ccffDP|r " or "|cff888888Bz|r " end
function ns.ListingWords(e)
    if e.dp == "both" then return "Listed in the Group Finder and with Draft Pick." end
    if e.dp then return "Listed with Draft Pick (DP), not in the Group Finder." .. (e.group and e.size > 2 and " Only the leader's class is known." or "") end
    return "Listed in Blizzard's Group Finder (Bz)."
end
-- For the board's footer: whether others see you.
function ns.ListingFooter()
    local v = ns.Visibility()
    if v == "blizzard" then return "" end
    if retryAt > GetTime() then return " Draft Pick listings are unavailable right now." end
    if v == "look" then return " Look only: you aren't listed." end
    if not last.payload and ns.Visibility() == "listed" and #ns.PickedDungeons() > 1 then
        return " Tick just one dungeon to be listed with Draft Pick."
    end
    if last.payload and ns.ListingEcho() == "no" then return " Your Draft Pick listing may not be reaching anyone." end
    return last.payload and " You're listed with Draft Pick." or ""
end

local BAD = { "NOT_PERMITTED", "WRONG_PASSWORD", "BANNED", "INVALID_NAME", "MUTED", "RESTRICTED" }
-- A channel notice that means the server won't have us there.
function ns.ChannelRefused(notice)
    for _, bad in ipairs(BAD) do if notice:find(bad, 1, true) then return true end end
    return false
end
local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "CHAT_MSG_ADDON", "CHAT_MSG_CHANNEL_NOTICE" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, event, a, b, c, d, _, _, _, _, base)
    if event == "PLAYER_ENTERING_WORLD" then
        if a and DraftPickCharDB then DraftPickCharDB.lookOnly = nil end -- a new login
        loginAt = loginAt or GetTime()
    elseif event == "CHAT_MSG_ADDON" then
        if a ~= PREFIX or c ~= "CHANNEL" or not joined then return end
        if type(b) == "string" and type(d) == "string" and ns.Readable(b) and ns.Readable(d) then Heard(b, d) end
    elseif joined and type(base) == "string" and ns.Readable(base) and base:lower() == CHANNEL:lower() and type(a) == "string" and ns.Readable(a) then
        if ns.ChannelRefused(a) then return Refuse("the server said " .. a) end
    end
end)
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
