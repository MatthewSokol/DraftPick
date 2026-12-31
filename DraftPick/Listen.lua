-- Draft Pick: listens to other group addons' hidden channels, for the ones ticked (ListenPage.lua;
-- all on at first), and shows their groups on the board beside the Group Finder's. You don't need
-- those addons. Draft Pick only listens: it never sends on their channels, never answers them, and
-- keeps what it hears in memory only (saved: how many messages of each kind, no names). Nothing is joined before the one-time notice (ListNotice.lua)
-- is closed, or while the board is set to Blizzard only. Ultimate Grouper sends a group once, when it's made or
-- changed, so a ticked addon is heard all the time, not only while the board is open.
local _, ns = ...

local MOST = 200 -- groups kept per addon
local LOGIN_WAIT = 25 -- seconds after login: the game's own channels come first

-- lasts: seconds a group is kept without news of it. finder: its groups are Group Finder listings, passed on.
-- peek: what the addon itself already heard, when it's installed. url: its page. Every addon here is named and
-- linked in README.md, which is also the CurseForge page (tools/check-partners.js).
ns.HEAR = {
    { key = "grouper", name = "Ultimate Grouper", addon = "Grouper", mark = "UG", channel = "Grouper",
        url = "https://www.curseforge.com/wow/addons/classicgrouper",
        prefixes = { "GRPR_GRP_UPD", "GRPR_GRP_RMV" }, read = "ReadGrouper", lasts = 900 },
    { key = "dicebound", name = "Dicebound Sync", addon = "DiceboundSync", mark = "DS", channel = "DiceboundSync",
        url = "https://www.curseforge.com/wow/addons/dicebound-sync",
        prefixes = { "DiceboundNet" }, read = "ReadDicebound", peek = "PeekDicebound", lasts = 360, finder = true },
    { key = "nokkan", name = "Nokkan's Group Finder", addon = "NokkansGroupFinder", mark = "NGF", channel = "NokkansGroupFinder",
        url = "https://www.curseforge.com/wow/addons/ngf", prefixes = { "NokkansGF" }, read = "ReadNokkan", lasts = 360 },
}

local state = {} -- by key: heard = { [full name] = listing }, joined (by us), at (when), refused, peeked
local byPrefix, byChannel, loginAt = {}, {}, nil
for _, src in ipairs(ns.HEAR) do
    state[src.key] = { heard = {} }
    byChannel[src.channel:lower()] = src
    for _, p in ipairs(src.prefixes) do byPrefix[p] = src end
end

-- Ticked: yes, unless you unticked it. Listening: ticked, and allowed by the notice and the board's setting.
function ns.ListenChosen(key) return not (type(DraftPickDB.listen) == "table" and DraftPickDB.listen[key] == false) end
function ns.Listening(key)
    return DraftPickDB ~= nil and DraftPickDB.listNotice == true and ns.Visibility() ~= "blizzard" and ns.ListenChosen(key)
end

local function InChannel(src)
    local n = GetChannelName and GetChannelName(src.channel)
    return type(n) == "number" and n > 0
end
local function Installed(src)
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return loaded and loaded(src.addon) and true or false
end
ns.HearInstalled = Installed

-- Leaves a channel we joined and forgets its groups. The addon's own channel stays when the addon is there to use it.
local function Stop(src)
    if state[src.key].joined and not Installed(src) and InChannel(src) and LeaveChannelByName then pcall(LeaveChannelByName, src.channel) end
    state[src.key] = { heard = {} }
end

local Heard

-- Joins the ticked addons' channels, once each: again only after a loading screen or a new tick.
function ns.ListenTick()
    if ns.IsDemo and ns.IsDemo() then return end
    if not loginAt or GetTime() - loginAt < LOGIN_WAIT then return end
    if InCombatLockdown and InCombatLockdown() then return end
    for _, src in ipairs(ns.HEAR) do
        local st = state[src.key]
        if st.joined and not ns.Listening(src.key) then Stop(src)
        elseif ns.Listening(src.key) and not st.refused and not st.at and not InChannel(src) then
            st.joined, st.at = true, GetTime()
            ns.JoinHidden(src.channel)
        end
        if src.peek and ns.Listening(src.key) and not st.peeked then
            st.peeked = true
            ns[src.peek](function(prefix, text, sender, age) if age < src.lasts then Heard(src, prefix, text, sender, age) end end)
        end
    end
end

function ns.SetListening(key, on)
    DraftPickDB.listen = DraftPickDB.listen or {}
    DraftPickDB.listen[key] = on and true or false
    for _, src in ipairs(ns.HEAR) do
        if src.key == key and not on then Stop(src) elseif src.key == key then state[key] = { heard = {} } end
    end
    ns.ListenTick()
    if ns.RefreshBoard then ns.RefreshBoard() end
end

local function Prune(src)
    local st, n = state[src.key], 0
    for full, l in pairs(st.heard) do if GetTime() - l.at > (l.lasts or src.lasts) then st.heard[full] = nil else n = n + 1 end end
    return n
end

-- How much came in this session, so a quiet channel can be told from one that doesn't work. Saved without
-- names (DraftPickDB.heardCounts), by kind of message: n heard, groups read from them.
local function Count(src, prefix, text, full, what)
    local st = state[src.key]
    st.from = st.from or {}
    DraftPickDB.heardCounts = DraftPickDB.heardCounts or {}
    local c = DraftPickDB.heardCounts[src.key]
    if not c or c.login ~= loginAt then c = { login = loginAt, messages = 0, players = 0, kinds = {} }; DraftPickDB.heardCounts[src.key] = c end
    c.messages, c.last = c.messages + 1, time()
    if not st.from[full] and c.players < 500 then st.from[full] = true; c.players = c.players + 1 end
    local kind = #src.prefixes > 1 and prefix or text and text:match("^%u") or "?"
    local k = c.kinds[kind] or { n = 0, groups = 0 }
    c.kinds[kind], k.n = k, k.n + 1
    if what == "set" then k.groups = k.groups + 1 end
end

-- For the settings page: how it's going with one addon, in a few words.
function ns.ListenStatus(src)
    local st = state[src.key]
    if not ns.ListenChosen(src.key) then return "" end
    if ns.Visibility() == "blizzard" then return "Paused: your board is set to Blizzard only." end
    if not DraftPickDB.listNotice then return "Starts once you've opened the board and closed its notice." end
    if st.refused then return "|cffff8800Refused by the server. Untick and tick it to try again.|r" end
    if not InChannel(src) then return st.at and GetTime() - st.at > 10 and "|cffff8800Couldn't join its channel (you may be in too many).|r" or "Joining its channel..." end
    local n, c = Prune(src), DraftPickDB.heardCounts and DraftPickDB.heardCounts[src.key]
    if not c or c.login ~= loginAt then return "|cff66ff66Listening.|r Nothing heard from its players yet." end
    return ("|cff66ff66Listening.|r %d %s from %d %s. %s"):format(c.messages, c.messages == 1 and "message" or "messages", c.players,
        c.players == 1 and "player" or "players", n == 0 and "No groups listed now." or n == 1 and "1 group listed now." or n .. " groups listed now.")
end

local soon = false
local function Redraw()
    if soon or not (DraftPickBoard and DraftPickBoard:IsVisible()) then return end
    soon = true
    C_Timer.After(1, function() soon = false; if ns.RefreshBoard and DraftPickBoard:IsVisible() then ns.RefreshBoard() end end)
end

-- age: seconds since it was sent, when it isn't new.
function Heard(src, prefix, text, sender, age)
    local st, full = state[src.key], ns.FullName(sender)
    if not full or ns.IsMe(sender) then return end
    text = ns.JoinParts(prefix, text, sender)
    local what, l, who
    if text then what, l, who = ns[src.read](prefix, text, sender) end
    if not age then Count(src, prefix, text, full, what) end
    if who then -- someone else's Group Finder listing, passed on: never over, or instead of, their own word
        full = ns.FullName(who)
        if not full or ns.IsMe(who) or (st.heard[full] and not st.heard[full].passed) then return end
    elseif what == "gone" and st.heard[full] and st.heard[full].passed then return end
    if what == "gone" and st.heard[full] then
        st.heard[full] = nil
        Redraw()
    elseif what == "set" and (st.heard[full] or Prune(src) < MOST) then
        l.at, l.name = GetTime() - (age or 0), ns.DisplayName(who or sender)
        st.heard[full] = l
        ns.Log("verbose", "heard a group from " .. src.name .. ".")
        Redraw()
    end
end

-- The board -------------------------------------------------------------------------------------

-- fn(src, full, listing) for every group heard from a ticked addon.
local function Each(fn)
    if ns.IsDemo and ns.IsDemo() then return end
    for _, src in ipairs(ns.HEAR) do
        if ns.Listening(src.key) then
            Prune(src)
            for full, l in pairs(state[src.key].heard) do fn(src, full, l) end
        end
    end
end

local OFFERS = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }
local function Row(src, full, l, a)
    local lead = l.members[1]
    -- dp: a listing with no Group Finder entry behind it, like Draft Pick's own (Actions.lua).
    local e = { id = src.key .. ":" .. full, dp = "only", heard = src, at = l.at, name = l.name, class = lead.class, level = lead.level,
        zone = lead.zone, activities = l.acts, passed = l.passed }
    if #l.members == 1 then
        local roles = lead.roles or lead.role and { [lead.role] = true }
        if roles and next(roles) then for r in pairs(roles) do e[OFFERS[r]] = true end else e.tank, e.healer, e.dps = true, true, true end
        return e
    end
    e.group, e.size, e.members, e.closed, e.rolesKnown = true, #l.members, {}, l.closed or {}, true
    e.counts = { TANK = 0, HEALER = 0, DAMAGER = 0 }
    for i, m in ipairs(l.members) do
        if m.role then e.counts[m.role] = e.counts[m.role] + 1 else e.rolesKnown = false end
        e.members[i] = { name = m.name, class = m.class, level = m.level, role = m.role, zone = m.zone, relation = "party",
            kinds = ns.Kinds(m.class, m.role) }
    end
    e.minLevel, e.maxLevel = a.minLevelSuggestion, a.maxLevelSuggestion
    ns.SummarizeGroup(e)
    return e
end

-- list with the heard groups of that kind added: for the dungeons you searched, else those for your level.
-- Someone already on the list (the Group Finder's or Draft Pick's) isn't added again.
local function Add(list, group)
    local want, at = nil, {}
    for _, d in ipairs(ns.SearchedDungeons()) do want = want or {}; want[d.id] = true end
    for _, e in ipairs(list) do local full = ns.FullName(e.name); if full then at[full] = true end end
    local more = {}
    Each(function(src, full, l)
        if at[full] or (#l.members > 1) ~= group then return end
        for _, id in ipairs(l.acts) do
            local a = C_LFGList.GetActivityInfoTable(id)
            if type(a) == "table" and ns.Readable(a) and (want and want[id] or not want and ns.LevelFits(a.minLevelSuggestion, a.maxLevelSuggestion)) then
                at[full] = true
                more[#more + 1] = Row(src, full, l, a)
                return
            end
        end
    end)
    table.sort(more, function(a, b) return a.id < b.id end)
    for _, e in ipairs(more) do list[#list + 1] = e end
    return list
end
local readSolo, readGroups, counts = ns.ReadAllSolo, ns.ReadAllGroups, ns.DraftCounts
function ns.ReadAllSolo()
    local list, skipped = readSolo()
    return ns.WithoutMyGroup(Add(list, false)), skipped
end
function ns.ReadAllGroups() return ns.WithoutMyGroup(Add(readGroups(), true)) end
function ns.DraftCounts()
    local n = counts()
    Each(function(_, _, l) for _, id in ipairs(l.acts) do n[id] = (n[id] or 0) + 1 end end)
    return n
end

local mark, words = ns.ListingMark, ns.ListingWords
function ns.ListingMark(e) return e.heard and "|cffffb84d" .. e.heard.mark .. "|r " or mark(e) end
function ns.ListingWords(e)
    if not e.heard then return words(e) end
    local min = math.floor((GetTime() - e.at) / 60)
    local where = (e.heard.finder or e.passed) and "Listed in the Group Finder and passed on by %s (%s). The game didn't show it to you. Heard %s."
        or "Listed with %s (%s), not in the Group Finder. Heard %s."
    return where:format(e.heard.name, e.heard.mark, min < 1 and "just now" or min .. " min ago")
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "CHAT_MSG_ADDON", "CHAT_MSG_CHANNEL_NOTICE" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, event, a, b, c, d, _, _, _, _, base)
    if event == "CHAT_MSG_ADDON" then
        local src = type(a) == "string" and ns.Readable(a) and byPrefix[a]
        if not src or c ~= "CHANNEL" or not ns.Listening(src.key) then return end
        if type(b) == "string" and type(d) == "string" and ns.Readable(b) and ns.Readable(d) then Heard(src, a, b, d) end
    elseif event == "CHAT_MSG_CHANNEL_NOTICE" then
        local src = type(base) == "string" and ns.Readable(base) and byChannel[base:lower()]
        if src and ns.Listening(src.key) and type(a) == "string" and ns.Readable(a) and ns.ChannelRefused(a) then
            state[src.key].refused = true -- a password or a ban too: never tried another way
            ns.Log("basic", "Can't listen to " .. src.name .. " now: the server refused its channel.")
        end
    else
        if event == "PLAYER_ENTERING_WORLD" then
            loginAt = loginAt or GetTime()
            for _, st in pairs(state) do st.at = nil end
        end
        C_Timer.After(LOGIN_WAIT + 1, ns.ListenTick)
    end
end)
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    for p in pairs(byPrefix) do C_ChatInfo.RegisterAddonMessagePrefix(p) end
end
