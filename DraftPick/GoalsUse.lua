-- Draft Pick: what instance goals change (the "goals" feature flag). Gear competition counts
-- only the items players still want in the dungeon: both players' lists once both are known,
-- else how much the other's class wants each item on the known list (class items count
-- double). With no XP goal in the group the kill XP rule is off (Rank.lua's TooHigh). The
-- board's tooltips show players' goals once they've shared them.
local _, ns = ...

-- Quest items that drop for only one player, by dungeon key and item id. No data source lists
-- them yet, so this is empty and quests never add competition; two players who both have the
-- Quests goal would compete gently (half an item) for each one listed here.
local QUEST_DROPS = {}

-- The items a player wants in the dungeon: yours, or theirs once shared; nil while unknown.
local function Wants(m, key)
    if m.relation == "self" then
        local g = ns.GoalsInUse(key)
        return g and g.items, g
    end
    local k = (m.full or m.name) and ns.KnownGoals(m.full or m.name, key)
    return k and k.items, k
end

local memo = {}
ns.OnGoalsChanged(function() memo = {} end)

-- 0 (no item both want) to 4: 1.5 per item both would want, less for upgrades than for best in
-- slot, and hardly anything for off spec items (Wishlist.lua's tier weights).
local function ItemsCompetition(a, b, key)
    local wa, ga = Wants(a, key)
    local wb, gb = Wants(b, key)
    if not wa and not wb then return nil end
    local shared = 0
    if wa and wb then
        for id in pairs(wa) do
            if wb[id] then
                local f = ns.ItemFacts(id)
                shared = shared + math.min(ns.TierWeight(wa[id]), ns.TierWeight(wb[id])) * ((f and f.classes) and 2 or 1)
            end
        end
    else
        local list, other = wa or wb, wa and b or a
        local kinds = other.kinds or {}
        local sig = table.concat({ key, tostring(list), other.class or "?", other.level or 0, kinds.melee or 0, kinds.caster or 0, kinds.ranged or 0 }, "|")
        if memo[sig] then return memo[sig] end
        for id, tier in pairs(list) do
            local f = ns.ItemFacts(id)
            local want = f and ns.ClassWants(other.class, other.level, other.kinds, f)
            shared = shared + (want or 0) * ns.TierWeight(tier) * ((f and f.classes) and 2 or 1)
        end
        memo[sig] = math.min(4, 1.5 * shared)
        return memo[sig]
    end
    local drops = QUEST_DROPS[key]
    if drops and ga and gb and ga.quests and gb.quests then
        for _ in pairs(drops) do shared = shared + 0.5 end
    end
    return math.min(4, 1.5 * shared)
end

local base = ns.Competition
function ns.Competition(a, b)
    if ns.Feature("goals") then
        local key = ns.GoalDungeon()
        local c = key and ItemsCompetition(a, b, key)
        if c then return c end
    end
    return base(a, b)
end

-- A second of a class: with goals the item lists already hold what they'd both want, so no
-- extra cost (only loot counts in Loot; Group makeup still weighs duplicates).
local baseDup = ns.LootDuplicate
function ns.LootDuplicate(a, b)
    if ns.Feature("goals") then
        local key = ns.GoalDungeon()
        if key and ItemsCompetition(a, b, key) then return 0 end
    end
    return baseDup(a, b)
end

-- "XP, quests, 3 items (Name, Name +1)" for shared goals.
local function Summary(k)
    local names, n = {}, 0
    for id in pairs(k.items) do
        n = n + 1
        if #names < 2 then
            local f = ns.ItemFacts(id)
            names[#names + 1] = f and f.name or ("item " .. id)
        end
    end
    local parts = {}
    if k.xp then parts[#parts + 1] = "XP" end
    if k.quests then parts[#parts + 1] = "quests" end
    if n > 0 then
        parts[#parts + 1] = ("%d item%s (%s%s)"):format(n, n == 1 and "" or "s", table.concat(names, ", "), n > 2 and (" +" .. (n - 2)) or "")
    end
    return #parts > 0 and table.concat(parts, ", ") or "nothing"
end

local function Known(m)
    local key = ns.Feature("goals") and ns.GoalDungeon()
    return key and (m.full or m.name) and ns.KnownGoals(m.full or m.name, key) or nil
end

-- A member's goals, under their line in a group's tooltip (once shared).
function ns.MemberGoalLine(tip, m)
    local k = Known(m)
    if k then tip:AddLine("    goals: " .. Summary(k), 0.6, 1, 0.6, true) end
end

-- Under a tooltip about players: how to get their goals, while none are known.
function ns.GoalTooltipHint(tip, players)
    if not ns.Feature("goals") or not ns.GoalDungeon() then return end
    for _, m in ipairs(players) do if Known(m) then return end end
    tip:AddLine("Goals: select this row to ask for them (answered if they share).", 0.5, 0.5, 0.5, true)
end

-- A solo player's row: Draft Pick's lines under Blizzard's listing tooltip (your lists, where
-- they're listed, their goals).
function ns.PlayerTooltip(row, s)
    local goals = ns.Feature("goals") and ns.GoalDungeon()
    local above = LFGBrowseSearchEntryTooltip
    GameTooltip:SetOwner(row, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    if above and above:IsShown() then GameTooltip:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    else GameTooltip:SetPoint("TOPLEFT", row, "TOPRIGHT", 12, 0) end
    GameTooltip:SetText("Draft Pick", 1, 0.82, 0)
    ns.ListTooltipLines(GameTooltip, s.listLines)
    GameTooltip:AddLine(ns.ListingWords(s), 0.8, 0.8, 0.8, true)
    local k = goals and Known(s)
    if k then GameTooltip:AddLine("Goals: " .. Summary(k), 0.6, 1, 0.6, true) end
    ns.GoalTooltipHint(GameTooltip, { s })
    GameTooltip:Show()
end
