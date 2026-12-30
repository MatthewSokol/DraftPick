-- Draft Pick: which addon your goals come from when groups are ranked and goals are shared: Goal
-- Getter, Forever Leveling BiS (its open wish list) or Draft Pick's own (Goals.lua). One at a time,
-- read in game through what each addon publishes. The goals editor, the drop window and auto rolls
-- stay on Draft Pick's own list.
local _, ns = ...

local STARRED = 2 -- a wish list has no tiers: each item counts as a main spec upgrade

local function FLB()
    local a = ForeverLevelingBiS_API
    return type(a) == "table" and (tonumber(a.version) or 1) >= 6 and type(a.GetWishList) == "function" and type(a.GetSources) == "function" and a or nil
end
local function GG()
    local a = GoalGetterAPI
    return type(a) == "table" and (tonumber(a.version) or 0) >= 1 and type(a.GetGoals) == "function" and a or nil
end

-- Our names for wings that Forever Leveling BiS calls something else.
local WINGS = { ["Lower Blackrock Spire"] = "Blackrock Spire: Lower", ["Upper Blackrock Spire"] = "Blackrock Spire: Upper", ["Stratholme: Living"] = "Stratholme: Live" }

-- Whether what drops in zone drops in the dungeon key: the same one, or one is the other's wing.
local function Within(a, b) return a:sub(1, #b + 2) == b .. ": " end
local function SamePlace(zone, key)
    if type(zone) ~= "string" then return false end
    local theirs, z = WINGS[key] or key, ns.GoalKey(zone) or zone
    if zone == theirs or Within(zone, theirs) or Within(theirs, zone) then return true end
    if zone:find("^Blackrock Spire") then return false end -- its bare name can stand for one wing
    return ns.GoalKeyId(z) == ns.GoalKeyId(key) or Within(z, key) or Within(key, z)
end

-- Each source's goals in a dungeon: { xp, quests, items = { [id] = tier } }, or nil: it can't say yet.
local SOURCES = {
    { key = "gg", text = "Goal Getter", folder = "GoalGetter", ready = GG, waiting = "Installed, but turned off, or a version that doesn't share its goals yet.",
      tip = "Your goals in Goal Getter.",
      read = function(key)
        local g = GG().GetGoals(key)
        if type(g) ~= "table" or type(g.items) ~= "table" then return nil end
        local items = {}
        for id, tier in pairs(g.items) do
            if type(id) == "number" and type(tier) == "number" and tier >= 1 and tier <= 4 then items[id] = tier end
        end
        return { xp = g.xp and true or false, quests = g.quests and true or false, items = items }
      end },
    { key = "flb", text = "Forever Leveling BiS", folder = "ForeverLevelingBiS", ready = FLB, waiting = "Installed, but turned off or an older version.",
      tip = "The items on its open wish list, each as an upgrade. XP and quests stay as on the Goals page.",
      read = function(key, own)
        local list, items = FLB().GetWishList(), {}
        if type(list) ~= "table" then return nil end
        for _, e in ipairs(list) do
            for _, s in ipairs(FLB().GetSources(e.id) or {}) do
                if (s.type == "drop" or s.type == "boe") and SamePlace(s.zone, key) then items[e.id] = STARRED end
            end
        end
        return { xp = own.xp, quests = own.quests, items = items }
      end },
    { key = "own", text = "Draft Pick's own goals", ready = function() return true end, tip = "The list on the Goals page." },
}
local function Source(key) for _, s in ipairs(SOURCES) do if s.key == key then return s end end end

-- The source in use, and the name of the one you picked when it can't be used now. Auto: Goal Getter
-- when it shares goals, else Draft Pick's own.
local function InUse()
    local s = Source(DraftPickDB and DraftPickDB.goalSource)
    if s and s.ready() then return s end
    return GG() and Source("gg") or Source("own"), s and s.text or nil
end
function ns.GoalSource() local s, missing = InUse(); return s.key, missing end

local memo, broken = {}, {}
-- Your goals in a dungeon as the ranking and the group get them. Nil: none, or not known yet.
function ns.GoalsInUse(key)
    local own = ns.MyGoals(key)
    local s = InUse()
    if not own or s.key == "own" or (ns.IsDemo and ns.IsDemo()) then return own end
    local m = memo[key]
    if m and m.own == own and m.source == s.key then return m.goals end
    local ok, g = pcall(s.read, key, own)
    if not ok then
        if not broken[s.key] then broken[s.key] = true; ns.Log("basic", "couldn't read goals from " .. s.text .. ": " .. tostring(g)) end
        g = own
    end
    if g and g ~= own then g.key = key end
    memo[key] = { own = own, source = s.key, goals = g }
    return g
end
ns.OnGoalsChanged(function() memo = {} end)

-- Under the goals editor, which shows Draft Pick's own list: what the ranking uses instead.
function ns.GoalSourceNote()
    local s = InUse()
    return s.key ~= "own" and ("Groups are ranked by " .. s.text .. ", not this list.") or nil
end

local function Installed(folder)
    local get = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local ok, name, _, _, _, reason = pcall(get, folder)
    return ok and name and reason ~= "MISSING"
end
function ns.GoalSourceText()
    local s, missing = InUse()
    return (DraftPickDB.goalSource and not missing and "" or "Auto: ") .. s.text
end
function ns.GoalSourceChoices()
    local out = { { value = "auto", text = "Auto: " .. (GG() and Source("gg") or Source("own")).text, tip = "Goal Getter when it shares goals, else Draft Pick's own." } }
    for _, s in ipairs(SOURCES) do
        if s.ready() then out[#out + 1] = { value = s.key, text = s.text, tip = s.tip }
        else
            local here = Installed(s.folder)
            out[#out + 1] = { value = s.key, text = s.text .. (here and " (not ready)" or " (not installed)"), tip = here and s.waiting or "Not installed.", disabled = true }
        end
    end
    return out
end
function ns.SetGoalSource(key)
    local s = Source(key)
    if key ~= "auto" and not (s and s.ready()) then return ns.Print("that goals source isn't ready.") end
    DraftPickDB.goalSource = key ~= "auto" and key or nil
    ns.GoalsChanged(true)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    local function Changed(key) return function() if InUse().key == key then ns.GoalsChanged() end end end
    if FLB() and type(FLB().OnWishListChanged) == "function" then pcall(FLB().OnWishListChanged, Changed("flb")) end
    if GG() and type(GG().OnGoalsChanged) == "function" then pcall(GG().OnGoalsChanged, Changed("gg")) end
end)
