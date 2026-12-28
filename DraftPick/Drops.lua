-- Draft Pick: wishlist drops in a dungeon. An item on your wishlist that goes to a roll opens
-- the drop window (DropWindow.lua) with its tier and Need, Greed and Pass; one a party member
-- wants (their Draft Pick shares it) shows a short banner. When a party member wins an item on
-- their wishlist, a small window offers to congratulate them.
-- Auto Need (Advanced, off by default) is the one thing Draft Pick does without a click: it
-- rolls Need for MS BiS items on this dungeon's list, 5 seconds after they drop unless you stop
-- it. When the game asks to confirm ("will bind it to you": it couldn't be traded afterwards),
-- nothing has been rolled, and Draft Pick never answers that question for you.
local _, ns = ...

ns.DROP_CHOICES = {
    { value = "all", text = "For me and my party", tip = "A window for items on your wishlist, a short banner for items party members want." },
    { value = "mine", text = "Only for me", tip = "A window for items on your wishlist." },
    { value = "off", text = "Off", tip = "Only the game's own roll windows." },
}
ns.GRATS_CHOICES = {
    { value = "others", text = "Ask, except for friends", tip = "When a party member who isn't a friend wins an item on their wishlist, ask whether to congratulate them." },
    { value = "all", text = "Ask for everyone", tip = "Friends too." },
    { value = "off", text = "Off", tip = "Never ask." },
}
ns.REASON_CHOICES = {
    { value = "off", text = "Keep it to myself", tip = "Nobody is told why you rolled Need." },
    { value = "tell", text = "Tell the group's Draft Picks", tip = "When you roll Need from the drop window, Draft Picks in your group see why (MS BiS, OS upgrade...). A hidden message: nothing in party chat." },
}
function ns.DropMode() return DraftPickDB.dropWindow or "all" end
function ns.GratsMode() return DraftPickDB.grats or "others" end
function ns.ReasonMode() return DraftPickDB.rollReason or "off" end
local function Option(label, choices, field, default)
    ns.WISH_OPTIONS[#ns.WISH_OPTIONS + 1] = { label, function() return choices end, function() return DraftPickDB[field] or default end,
        function(v) DraftPickDB[field] = v ~= default and v or nil end }
end
Option("When a wishlist item drops", ns.DROP_CHOICES, "dropWindow", "all")
Option("When you roll Need for one", ns.REASON_CHOICES, "rollReason", "off")
Option("When a party member wins an item on their wishlist", ns.GRATS_CHOICES, "grats", "others")

local rolls = {} -- by roll id: { id, link, item, tier, listed, bop, need, greed, ends, wants }
ns.dropRolls = rolls

local function Item(link) return type(link) == "string" and ns.Readable(link) and tonumber(link:match("item:(%d+)")) or nil end

-- Party members who want an item in this dungeon (known from their Draft Pick): { { name, tier } },
-- the best tier first.
function ns.PartyWants(id, key)
    local out = {}
    for name in pairs(ns.GroupNames()) do
        local k = ns.KnownGoals(name, key)
        local tier = k and k.items[id]
        if tier then out[#out + 1] = { name = name, tier = tier == true and 2 or tier } end
    end
    table.sort(out, function(a, b) if a.tier ~= b.tier then return a.tier < b.tier end return a.name < b.name end)
    return out
end
function ns.WantsText(wants)
    local out = {}
    for i, w in ipairs(wants) do out[i] = ("%s (%s)"):format(w.name:match("^[^-]+"), ns.Tier(w.tier).text) end
    return table.concat(out, ", ")
end

-- Another addon that answers the "will bind it to you" question by itself: then nothing would
-- stop an auto Need on an item you couldn't trade back.
local function ConfirmsItself() return type(LeaPlusDB) == "table" and LeaPlusDB.NoConfirmLoot == "On" end

-- Whether auto Need may roll this one, else why not (nil: it isn't on).
function ns.MayAutoNeed(r)
    if not ns.Feature("autoneed") or r.tier ~= 1 or not r.listed then return false end
    if not r.need then return false, "you can't roll Need" end
    if r.bop and ConfirmsItself() then return false, "Leatrix Plus confirms loot by itself, so a mistake couldn't be undone" end
    for _, w in ipairs(r.wants) do if w.tier < r.tier then return false, w.name:match("^[^-]+") .. " wants it more" end end
    return true
end

-- One roll on one item: 1 Need, 2 Greed, 0 Pass.
function ns.Roll(r, kind)
    r.auto = nil
    if kind == 1 and ns.ReasonMode() == "tell" and not r.told then
        r.told = true
        ns.TellGroup(("R;%d;%d"):format(r.item, r.tier))
    end
    ns.RollLoot(r.id, kind)
end

-- Another Draft Pick in the group says why it rolled Need.
function ns.RollReason(from, rest)
    local id, tier = rest:match("^(%d+);([1-4])$")
    if not id then return end
    local f = ns.ItemFacts(tonumber(id))
    ns.Print(("%s rolled Need on %s: %s."):format(from:match("^[^-]+"), f and f.link or ("item " .. id), ns.TierText(tonumber(tier))))
end

local function AutoTick(r)
    if not r.auto or rolls[r.id] ~= r then return end
    if r.auto > 0 then
        ns.RefreshDrop(r)
        r.auto = r.auto - 1
        return C_Timer.After(1, function() AutoTick(r) end)
    end
    local ok = ns.MayAutoNeed(r) -- still? (someone's list may have come in)
    if ok then
        r.autoRolled = true
        ns.Roll(r, 1)
        ns.Log("basic", "rolled Need on " .. r.link .. " (MS BiS).")
    end
    r.auto = nil
    ns.RefreshDrop(r)
end

local seen = {} -- items shown lately, so the loot window doesn't repeat a roll
local function Mark(id) seen[id] = GetTime() end
local function Fresh(id) return not seen[id] or GetTime() - seen[id] > 60 end

local function Started(rollID, ms, tries)
    if ns.DropMode() == "off" or (ns.IsDemo and ns.IsDemo()) then return end
    local link = GetLootRollItemLink and GetLootRollItemLink(rollID)
    local id, key = Item(link), ns.CurrentDungeonKey()
    if not id or not key then return end
    Mark(id)
    local _, _, _, _, bop, need, greed = GetLootRollItemInfo(rollID)
    local tier, why, _, listed = ns.DropTier(link, key)
    if why == "loading" and tries < 4 then
        return C_Timer.After(1, function() Started(rollID, ms and ms - 1000, tries + 1) end)
    end
    local r = { id = rollID, link = link, item = id, tier = tier, listed = listed, bop = bop, need = need, greed = greed,
        ends = GetTime() + math.max(1, (ms or 60000) / 1000), wants = ns.PartyWants(id, key) }
    if tier <= 4 then
        if not GetLootRollItemLink(rollID) then return end -- decided while the item loaded
        rolls[rollID] = r
        local auto, no = ns.MayAutoNeed(r)
        if auto then r.auto = 5 elseif no then r.note = "No auto Need: " .. no .. "." end
        ns.ShowDrop(r)
        AutoTick(r)
    elseif #r.wants > 0 and ns.DropMode() == "all" then
        ns.ShowDropBanner(link, ns.WantsText(r.wants), false, r.wants[1].tier <= 2)
    end
end

local function Ended(rollID)
    rolls[rollID] = nil
    ns.HideDrop(rollID)
end

-- Loot with no roll (group loot under the threshold, free for all): a banner says it's there.
local function Looted()
    local key = ns.CurrentDungeonKey()
    if not key or ns.DropMode() == "off" then return end
    for i = 1, (GetNumLootItems and GetNumLootItems() or 0) do
        local link = GetLootSlotLink(i)
        local id = Item(link)
        if id and Fresh(id) then
            local tier = ns.DropTier(link, key)
            local wants = ns.PartyWants(id, key)
            if tier <= 4 then Mark(id); ns.ShowDropBanner(link, ns.Tier(tier).text, true, tier <= 2)
            elseif #wants > 0 and ns.DropMode() == "all" then Mark(id); ns.ShowDropBanner(link, ns.WantsText(wants), false, wants[1].tier <= 2) end
        end
    end
end

-- Congratulations ---------------------------------------------------------------------------

local asked = {}
local function UnitOf(full)
    for i = 1, GetNumSubgroupMembers() do
        local name, realm = UnitName("party" .. i)
        if name and ns.Readable(name) and ns.FullName(realm and realm ~= "" and (name .. "-" .. realm) or name) == full then return "party" .. i end
    end
end

-- name won link: ask to congratulate them when it's on their wishlist.
function ns.LootWon(name, link)
    local id, full, key = Item(link), ns.FullName(name), ns.CurrentDungeonKey()
    if ns.GratsMode() == "off" or not id or not full or not key or not ns.GroupNames()[full] then return end
    local k = ns.KnownGoals(full, key)
    local tier = k and k.items[id]
    if not tier or (asked[full .. id] and GetTime() - asked[full .. id] < 300) then return end
    local unit = UnitOf(full)
    if ns.GratsMode() == "others" and unit and ns.UnitRelation(unit) == "friend" then return end
    asked[full .. id] = GetTime()
    ns.ShowGrats({ name = full, link = link, tier = tier })
end

local WON = ns.FormatPattern(LOOT_ROLL_WON)
local f = CreateFrame("Frame")
for _, e in ipairs({ "START_LOOT_ROLL", "CANCEL_LOOT_ROLL", "CANCEL_ALL_LOOT_ROLLS", "CONFIRM_LOOT_ROLL", "LOOT_OPENED",
    "LOOT_HISTORY_UPDATE_DROP", "CHAT_MSG_LOOT" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, event, a, b)
    if event == "START_LOOT_ROLL" then Started(a, b, 0)
    elseif event == "CANCEL_LOOT_ROLL" then Ended(a)
    elseif event == "CANCEL_ALL_LOOT_ROLLS" then for id in pairs(rolls) do Ended(id) end
    elseif event == "CONFIRM_LOOT_ROLL" then -- the game's own question is open: yours to answer
        local r = rolls[a]
        if r and r.autoRolled then
            r.autoRolled, r.note = nil, "It would bind to you for good: answer the game's question yourself."
            ns.RefreshDrop(r)
            ns.Print("no auto Need on " .. r.link .. ": it couldn't be traded afterwards. The game is asking you.")
        end
    elseif event == "LOOT_OPENED" then C_Timer.After(0.5, Looted)
    elseif event == "LOOT_HISTORY_UPDATE_DROP" then
        local ok, d = pcall(function() return C_LootHistory.GetSortedInfoForDrop(a, b) end)
        local w = ok and type(d) == "table" and ns.Readable(d) and d.winner
        if type(w) == "table" and ns.Readable(w) and not w.isSelf and type(w.playerName) == "string" and ns.Readable(w.playerName) then
            ns.LootWon(w.playerName, d.itemHyperlink)
        end
    elseif event == "CHAT_MSG_LOOT" and WON and type(a) == "string" and ns.Readable(a) then
        local name, link = a:match(WON)
        if name then ns.LootWon(name, link) end
    end
end)
