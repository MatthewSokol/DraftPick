-- Draft Pick: which addon your goals come from when groups are ranked and goals are shared: Goal
-- Getter, Forever Leveling BiS (its open wish list) or Draft Pick's own (Goals.lua). One at a time,
-- read in game through what each addon publishes. Draft Pick's own can't be changed in Draft Pick, and
-- are only worked out when they're used; Goal Getter can import what was saved.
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
      tip = "The items on its open wish list, each as an upgrade. XP and quests follow your level and quest log.",
      read = function(key)
        local list, items = FLB().GetWishList(), {}
        if type(list) ~= "table" then return nil end
        for _, e in ipairs(list) do
            for _, s in ipairs(FLB().GetSources(e.id) or {}) do
                if (s.type == "drop" or s.type == "boe") and SamePlace(s.zone, key) then items[e.id] = STARRED end
            end
        end
        local own = ns.MyGoals(key)
        return { xp = own.xp, quests = own.quests, items = items }
      end },
    { key = "own", text = "Draft Pick's legacy goals", ready = function() return true end, tip = "Worked out from your gear, level and quests, plus anything you saved in an older Draft Pick. They can't be changed." },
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
-- What a source says; Draft Pick's own when it breaks.
local function Read(s, key)
    if s.key == "own" then return ns.MyGoals(key) end
    local ok, g = pcall(s.read, key)
    if not ok then
        if not broken[s.key] then broken[s.key] = true; ns.Log("basic", "couldn't read goals from " .. s.text .. ": " .. tostring(g)) end
        return ns.MyGoals(key)
    end
    if g then g.key = key end
    return g
end
-- Your goals in a dungeon as the ranking and the group get them. Nil: none, or not known yet.
function ns.GoalsInUse(key)
    if ns.IsDemo and ns.IsDemo() then return ns.MyGoals(key) end
    if not key or not ns.Feature("goals") then return nil end
    local s, m, stamp = InUse(), memo[key], ns.LootStamp and ns.LootStamp()
    if not m or m.source ~= s.key or m.stamp ~= stamp then -- (stamp: a loot addon's data came in)
        m = { source = s.key, stamp = stamp, goals = Read(s, key) }
        memo[key] = m
    end
    return m.goals
end

-- In a fight your goals stay as they were, for the lists, the ranking and the group's questions: what changes then counts
-- once it's over. Only goals that weren't known yet, or had items or upgrades still loading, are worked out again at once.
local late = false -- something changed in this fight
local function Unfinished(g)
    for _, item in ipairs(g and g.list or {}) do if item.why == "loading" then return true end end
    return not g
end
ns.OnGoalsChanged(function()
    late = InCombatLockdown and InCombatLockdown()
    if not late then memo = {}; return end
    for key, m in pairs(memo) do if Unfinished(m.goals) then memo[key] = nil end end
end)
local after = CreateFrame("Frame")
pcall(after.RegisterEvent, after, "PLAYER_REGEN_ENABLED")
after:SetScript("OnEvent", function() if late then ns.GoalsChanged() end end)

local function Installed(folder)
    local get = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local ok, name, _, _, _, reason = pcall(get, folder)
    return ok and name and reason ~= "MISSING"
end
-- Goal Getter: "on" (it shares goals), "old" (on, but it doesn't), "off" (installed) or "missing".
local function GoalGetter()
    if GG() then return "on" end
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if loaded and loaded("GoalGetter") then return "old" end
    return Installed("GoalGetter") and "off" or "missing"
end
local ADVICE = {
    old = "Goal Getter is on, but this version doesn't share its goals. Update it to use them here.",
    off = "Goal Getter is installed but turned off. Turn it on to choose your own goals.",
    missing = "Goal Getter isn't installed. Get it from CurseForge (search for Goal Getter) to choose your own goals, or star items in Forever Leveling BiS.",
}
-- What to do about Goal Getter while the legacy goals are in use: its state and the text; nil when it's ready.
function ns.GoalAdvice()
    local state = GoalGetter()
    if InUse().key ~= "own" or state == "on" then return nil end
    return state, ADVICE[state]
end
-- For the Goals tab and page: a title and what to do.
function ns.GoalsStatus()
    local s = InUse()
    if s.key == "gg" then return "Your goals come from Goal Getter.", "Draft Pick ranks groups by them and shares them with your group's Draft Picks." end
    if s.key == "flb" then
        return "Your goals come from Forever Leveling BiS.", "The items on its open wish list. Star or unstar items there (/bis)."
    end
    local title, text = "Your goals are Draft Pick's legacy goals.", "Worked out from your gear, level and quests, plus anything you saved in an older "
        .. "Draft Pick. They can't be changed: they're a backup, and a start for Goal Getter."
    local _, advice = ns.GoalAdvice()
    if advice then
        title = "|cffff9933Goals have moved to Goal Getter|r"
        text = "Draft Pick no longer has a goals list to edit: Goal Getter, an addon of its own, does that now.\n\n|cffff9933" .. advice
            .. "|r\n\nUntil then Draft Pick uses its legacy goals. " .. text
    else
        text = text .. "\n\nGoal Getter is ready: pick it in the settings (/draft goals) to use its goals."
    end
    if not ns.GoalJournal() then
        text = text .. "\n\n|cffff4d4dError: no loot source found. Install or turn on DungeonJournal, DungeonMaster, AtlasLoot or AllTheThings, then restart the game.|r"
    end
    local warn = ns.WishSpecWarning()
    return title, warn and text .. "\n\n|cffff9933" .. warn .. "|r" or text
end
function ns.CanOpenGoalGetter() return GoalGetter() ~= "missing" and GoalGetter() ~= "off" and type(SlashCmdList.GOALGETTER) == "function" end
function ns.OpenGoalGetter() if ns.CanOpenGoalGetter() then SlashCmdList.GOALGETTER("") end end

function ns.GoalSourceText()
    local s, missing = InUse()
    return (DraftPickDB.goalSource and not missing and "" or "Auto: ") .. s.text
end
function ns.GoalSourceChoices()
    local out = { { value = "auto", text = "Auto: " .. (GG() and Source("gg") or Source("own")).text, tip = "Goal Getter when it shares goals, else Draft Pick's legacy goals." } }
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
