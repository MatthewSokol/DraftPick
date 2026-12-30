-- Draft Pick: instance goals (BACKLOG 20; the "goals" feature flag). For each dungeon each
-- character has goals: XP, Quests and a loot checklist. The defaults follow what the dungeon
-- offers and what you have (GoalData.lua, Items.lua); your edits are kept as Save (until you
-- change them) or Save for this session (until you log out; kept through /reload). XP and Quests
-- keep only the differences from the defaults. The loot is a wishlist with a tier per item
-- (Wishlist.lua): automatic, or manual once you save a pick. An item you get drops off it.
local _, ns = ...

local function CharDB()
    DraftPickCharDB = DraftPickCharDB or {}
    return DraftPickCharDB
end
local function Edits(where)
    local db, k = CharDB(), where == "session" and "goalSession" or "goals"
    db[k] = db[k] or {}
    return db[k]
end

-- Items you have or had: gear and recipes Draft Pick has seen in your bags, on you or in your
-- bank (read when you open it), kept for good: an item you sold or used stays unticked. Items
-- you passed on in a roll are remembered too.
local function ReadBags(first, last, into)
    local NumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    local SlotItem = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
    if not (NumSlots and SlotItem) then return end
    for bag = first, last do
        for slot = 1, (NumSlots(bag) or 0) do
            local id = SlotItem(bag, slot)
            if id then into[id] = true end
        end
    end
end

local function Keep(id) -- gear and recipes only, so the list stays small
    local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not Instant then return true end
    local _, _, _, slot, _, classID = Instant(id)
    return classID == 9 or (type(slot) == "string" and slot ~= "")
end

-- true when an item Draft Pick hadn't seen before turned up.
local function ScanOwned(bank)
    local db, now = CharDB(), {}
    ReadBags(0, NUM_BAG_SLOTS or 4, now)
    for s = 1, 19 do
        local id = GetInventoryItemID("player", s)
        if id then now[id] = true end
    end
    if bank then
        ReadBags(BANK_CONTAINER or -1, BANK_CONTAINER or -1, now)
        local first = (NUM_BAG_SLOTS or 4) + 1
        ReadBags(first, first + (NUM_BANKBAGSLOTS or 6) - 1, now)
    end
    db.goalSeen = db.goalSeen or {}
    local changed = false
    for id, had in pairs(db.goalAgain or {}) do -- wanted again: until another one turns up
        local n = ns.ItemCount(id)
        if n > had then db.goalAgain[id], changed = nil, true elseif n < had then db.goalAgain[id] = n end
    end
    for id in pairs(now) do
        if not db.goalSeen[id] and Keep(id) then db.goalSeen[id], changed = true, true end
    end
    return changed
end

function ns.ItemCount(id)
    local Count = (C_Item and C_Item.GetItemCount) or GetItemCount
    local ok, n = pcall(Count, id, true) -- with the bank
    return ok and tonumber(n) or 0
end
function ns.WantAgain(id)
    local again = CharDB().goalAgain
    return again ~= nil and again[id] ~= nil
end
function ns.Owned(id)
    local seen = CharDB().goalSeen
    return seen ~= nil and seen[id] == true and not ns.WantAgain(id)
end
-- Your word on it, on every dungeon's list at once and without making any of them manual:
-- had = true: you have or had it. false: you want it (again), until you get another one.
function ns.SetHad(id, had)
    local db = CharDB()
    db.goalSeen, db.goalAgain = db.goalSeen or {}, db.goalAgain or {}
    if had then db.goalSeen[id], db.goalAgain[id] = true, nil
    else db.goalAgain[id] = ns.ItemCount(id) end
    ns.GoalsChanged(true)
end

-- A saved pick as a tier (older versions kept ticks: wanted or not).
local function Pick6(v)
    if v == true then return 2 elseif v == false then return 5 elseif v == 7 then return nil end -- 7 (have/had) is a fact, not a pick
    return v
end

local memo, stamp = {}, nil

-- The Group Finder's top suggested level for a dungeon you're searching (without Dungeon Journal).
local function SearchedMax(key)
    for _, d in ipairs(ns.SearchedDungeons and ns.SearchedDungeons() or {}) do
        if ns.GoalKeyId(d.name) == ns.GoalKeyId(key) then return d.max end
    end
end

-- Your goals in a dungeon (nil for none): { key, xp, quests, items = { [id] = tier } for what you
-- want (tiers 1 to 4), mode and modeOwn (Wishlist.lua), list = the loot with .tier, .auto (the
-- automatic tier), .want, .why and .edited ("saved" or "session"), xpWhy, questsWhy, questList
-- (quests to do), xpEdited, questsEdited }.
function ns.MyGoals(key)
    if not key or not ns.Feature("goals") then return nil end
    if ns.LootStamp and ns.LootStamp() ~= stamp then memo, stamp = {}, ns.LootStamp() end -- a loot addon's data came in
    if memo[key] then return memo[key] end
    local level, professions = UnitLevel("player") or 1, ns.MyProfessions()
    local saved, session = Edits("saved")[key] or {}, Edits("session")[key] or {}
    local function Pick(field, default) -- the value, and "session" or "saved" when it's your edit
        if session[field] ~= nil then return session[field], "session" end
        if saved[field] ~= nil then return saved[field], "saved" end
        return default, nil
    end
    local g = { key = key, items = {}, list = {}, questList = {} }
    local top = ns.GoalTopBossLevel(key) or select(2, ns.GoalDungeonRange(key)) or SearchedMax(key)
    local xpDefault = not (top and top <= level - 3)
    g.xpWhy = xpDefault and "bosses still give you XP" or "every boss is 3 or more levels below you"
    g.xpDefault = xpDefault
    g.xp, g.xpEdited = Pick("xp", xpDefault)
    local all = ns.GoalQuests(key)
    for _, q in ipairs(all) do if not ns.QuestDone(q.id) then g.questList[#g.questList + 1] = q end end
    g.questsWhy = #all == 0 and "no quests here for you yet" or (#g.questList == 0 and "all done")
        or (#g.questList .. " to do")
    g.questsDefault = #g.questList > 0
    g.quests, g.questsEdited = Pick("quests", g.questsDefault)
    local si, vi = session.items or {}, saved.items or {}
    g.mode, g.modeOwn = ns.WishMode(key)
    for _, e in ipairs(ns.GoalLoot(key)) do
        local f = ns.ItemFacts(e.id)
        local auto, why = ns.AutoTier(e.id, f, professions)
        local item = { id = e.id, name = (f and f.name) or e.name or ("item " .. e.id), boss = e.boss, source = e.source, quality = (f and f.quality) or e.quality,
            icon = f and f.icon, link = f and f.link, auto = auto, why = why }
        local pick = Pick6(vi[e.id])
        if g.mode == "manual" then
            item.base, item.edited = pick or (auto >= 6 and auto or 5), pick and "saved" or nil
            if pick and pick <= 4 and ns.Owned(e.id) and not (saved.again and saved.again[e.id]) then item.base = 7 end
        elseif type(vi[e.id]) == "boolean" then item.base, item.edited = pick, "saved" -- ticked before wishlists had tiers
        else item.base = g.mode == "bis" and ns.BisOnly(auto) or auto end
        item.tier = item.base
        if Pick6(si[e.id]) then item.tier, item.edited = Pick6(si[e.id]), "session" end
        item.want = item.tier <= 4
        if item.want then g.items[e.id] = item.tier end
        g.list[#g.list + 1] = item
    end
    memo[key] = g
    return g
end

local listeners, soon = {}, false
function ns.OnGoalsChanged(fn) listeners[#listeners + 1] = fn end

-- Goals changed (an edit, an item you got, a level): recount, and tell the editors and the
-- group. From events: once for a burst.
function ns.GoalsChanged(now)
    if not now then
        if soon then return end
        soon = true
        return C_Timer.After(0.3, function() soon = false; ns.GoalsChanged(true) end)
    end
    memo = {}
    for _, fn in ipairs(listeners) do pcall(fn) end
    if ns.RefreshBoard then ns.RefreshBoard() end
end

-- changes = { xp = bool, quests = bool, items = { [id] = tier } }; where = "saved" or
-- "session". A saved XP or Quests choice that matches the default isn't kept (the default
-- follows the game); a session choice is measured against the saved one. Saving a loot pick
-- for good makes the dungeon's list manual, starting from the list as it was. Saving for
-- good clears the same session edits.
function ns.SaveGoals(key, changes, where)
    local g = key and ns.MyGoals(key)
    if not g then return end
    local saved = Edits("saved")[key] or {}
    local function Base(default, savedChoice)
        if where == "session" and savedChoice ~= nil then return savedChoice end
        return default
    end
    local into = Edits(where)
    local t = into[key] or {}
    local session = where ~= "session" and Edits("session")[key]
    for _, field in ipairs({ "xp", "quests" }) do
        local want = changes[field]
        if want ~= nil then
            if want == Base(g[field .. "Default"], saved[field]) then t[field] = nil else t[field] = want end
            if session then session[field] = nil end
        end
    end
    local byId = {}
    for _, item in ipairs(g.list) do byId[item.id] = item end
    if where ~= "session" and next(changes.items or {}) and g.mode ~= "manual" then
        t.items, t.again = {}, nil
        for _, item in ipairs(g.list) do if item.base <= 4 then t.items[item.id] = item.base end end
    end
    if where ~= "session" and next(changes.items or {}) then
        local db = CharDB()
        db.wishModes = db.wishModes or {}
        db.wishModes[key] = "manual"
    end
    for id, tier in pairs(changes.items or {}) do
        local item = byId[id]
        if item then
            t.items = t.items or {}
            if where == "session" and tier == item.base then t.items[id] = nil else t.items[id] = tier end
            if where ~= "session" and ns.Owned(id) then -- you have one and want another
                t.again = t.again or {}
                t.again[id] = tier <= 4 or nil
            end
            if session and session.items then session.items[id] = nil end
        end
    end
    if t.items and next(t.items) == nil then t.items = nil end
    into[key] = next(t) and t or nil
    ns.GoalsChanged(true)
end

-- Back to the defaults in a dungeon (saved and session edits both, and the default mode).
function ns.ResetGoals(key)
    if CharDB().wishModes then CharDB().wishModes[key] = nil end
    Edits("saved")[key], Edits("session")[key] = nil, nil
    ns.GoalsChanged(true)
end

-- The dungeon goals are about right now: the one you're in, else your group's own listing,
-- else the one picked or searched in the Group Finder (each only when it's just one).
local function ListedDungeon()
    local ok, name = pcall(function()
        if not (C_LFGList.HasActiveEntryInfo and C_LFGList.HasActiveEntryInfo()) then return nil end
        local entry = C_LFGList.GetActiveEntryInfo()
        local ids = type(entry) == "table" and ns.Readable(entry) and entry.activityIDs
        if type(ids) == "table" and ns.Readable(ids) and #ids == 1 then return C_LFGList.GetActivityFullName(ids[1]) end
    end)
    return ok and type(name) == "string" and ns.Readable(name) and name or nil
end

local lastKey, lastAt = nil, -1
function ns.GoalDungeon()
    if not ns.Feature("goals") then return nil end
    if GetTime() == lastAt then return lastKey end -- the same frame: ranking asks often
    local key = ns.CurrentDungeonKey() or (IsInGroup() and ns.GoalKey(ListedDungeon()))
    if not key then
        local s = ns.SearchedDungeons and ns.SearchedDungeons() or {}
        if #s == 1 then key = ns.GoalKey(s[1].name) end
    end
    lastKey, lastAt = key, GetTime()
    return key
end
function ns.ForgetGoalDungeon() lastAt = -1 end

-- false when nobody in your group has an XP goal in the dungeon (you, and members whose goals
-- are known: a member whose goals aren't known counts as wanting XP); nil when it can't be told.
function ns.PartyWantsXP()
    local key = ns.GoalDungeon()
    local g = key and ns.GoalsInUse(key)
    if not g then return nil end
    if g.xp then return true end
    local n = IsInRaid() and 0 or GetNumSubgroupMembers()
    for i = 1, n do
        local name, realm = UnitName("party" .. i)
        local full = name and ns.Readable(name) and (realm and realm ~= "" and (name .. "-" .. realm) or name)
        local theirs = full and ns.KnownGoals and ns.KnownGoals(full, key)
        if not theirs or theirs.xp then return true end
    end
    return false
end

local PASSED = {}
for _, fmt in ipairs({ LOOT_ROLL_PASSED_SELF, LOOT_ROLL_PASSED_SELF_AUTO }) do
    local p = ns.FormatPattern(fmt)
    if p then PASSED[#PASSED + 1] = p end
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_OPENED",
    "PLAYERBANKSLOTS_CHANGED", "PLAYER_LEVEL_UP", "QUEST_TURNED_IN", "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED",
    "CHAT_MSG_LOOT", "ZONE_CHANGED_NEW_AREA", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED",
    "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED" }) do
    pcall(f.RegisterEvent, f, e)
end
local bankOpen = false
local SCAN = { PLAYER_ENTERING_WORLD = true, BAG_UPDATE_DELAYED = true, PLAYER_EQUIPMENT_CHANGED = true,
    BANKFRAME_OPENED = true, PLAYERBANKSLOTS_CHANGED = true }
local JUDGE = { PLAYER_EQUIPMENT_CHANGED = true, PLAYER_LEVEL_UP = true, PLAYER_TALENT_UPDATE = true, CHARACTER_POINTS_CHANGED = true,
    TRAIT_CONFIG_UPDATED = true, ACTIVE_TALENT_GROUP_CHANGED = true, ACTIVE_COMBAT_CONFIG_CHANGED = true }
f:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "PLAYER_ENTERING_WORLD" and a1 then CharDB().goalSession = nil end -- a new login: session edits end
    if not ns.Feature("goals") then return end
    if event == "BANKFRAME_OPENED" then bankOpen = true end
    if event == "CHAT_MSG_LOOT" then
        if type(a1) ~= "string" or not ns.Readable(a1) then return end
        for _, p in ipairs(PASSED) do
            local link = a1:match(p)
            local id = link and tonumber(link:match("item:(%d+)"))
            if id then
                local db = CharDB()
                db.goalPassed = db.goalPassed or {}
                db.goalPassed[id] = true
                return ns.GoalsChanged()
            end
        end
        return
    end
    if JUDGE[event] then ns.WishStale() end
    if event == "PLAYER_ENTERING_WORLD" and (a1 or a2) then C_Timer.After(5, ns.WishStale) end -- talents and other addons are ready by then
    if SCAN[event] and not ScanOwned(bankOpen) and event ~= "PLAYER_ENTERING_WORLD" then return end -- nothing new
    ns.GoalsChanged()
end)
local closed = CreateFrame("Frame")
pcall(closed.RegisterEvent, closed, "BANKFRAME_CLOSED")
closed:SetScript("OnEvent", function() bankOpen = false end)
ns.OnItemsLoaded(function() if ns.Feature("goals") then ns.GoalsChanged() end end)
ns.OnFeature(function(key) if key == "goals" then ScanOwned(false); ns.GoalsChanged(true) end end)
-- Forever Leveling BiS loads after Draft Pick, so sign up for its changes once you're in.
local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function() ns.WatchSource() end)
