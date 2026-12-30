-- Draft Pick: who you ran an instance with (the favorites and block lists flag), for the
-- question when your group splits up (RunPrompt.lua). Everyone in your group while you're
-- inside a dungeon or raid counts, even players who left early and were replaced; friends and
-- guildmates don't. Only names, classes, levels, roles and when they joined or left: no combat
-- data. Times are GetTime(), the clock Details uses for its fights.
local _, ns = ...

local function Inside()
    local inside, kind = IsInInstance()
    if not inside or (kind ~= "party" and kind ~= "raid") then return nil end
    local name = GetInstanceInfo()
    return type(name) == "string" and ns.Readable(name) and name or nil
end

-- Notes the instance and everyone in your group now, while you're inside one.
local function Note()
    local place = IsInGroup() and Inside()
    if not place then return end
    local db, now = DraftPickCharDB, GetTime()
    local run = db.run
    if not run or run.names ~= 2 then -- 2: full names (Blocks.lua); an older one starts over
        run = { at = GetServerTime and GetServerTime() or time(), since = now, places = {}, met = {}, order = {}, seen = {}, names = 2 }
        db.run = run
    end
    local known = false
    for _, p in ipairs(run.places) do if p == place then known = true end end
    if not known then run.places[#run.places + 1] = place end
    local raid, here, unread = IsInRaid(), {}, false
    for i = 1, raid and GetNumGroupMembers() or GetNumSubgroupMembers() do
        local unit = (raid and "raid" or "party") .. i
        local name = UnitName(unit)
        local readable = type(name) == "string" and ns.Readable(name) and name ~= UNKNOWNOBJECT
        if not readable then unread = true end
        if readable and UnitIsPlayer(unit) and not UnitIsUnit(unit, "player") then
            local _, written = ns.UnitFull(unit)
            local _, key = ns.FullName(written)
            local relation = key and ns.UnitRelation(unit)
            if key then here[key], run.seen[key] = true, run.seen[key] or now end -- seen: when they joined, friends too
            -- Not friends or guildmates (a favorite guildmate's relation reads "favorite").
            local skip = relation == "friend" or relation == "guild" or (UnitIsInMyGuild and UnitIsInMyGuild(unit))
            if key and not skip then
                local m = run.met[key]
                if not m then
                    m = { name = written }
                    run.met[key], run.order[#run.order + 1] = m, key
                end
                m.class = select(2, UnitClass(unit)) or m.class
                local level = UnitLevel(unit)
                if type(level) == "number" and level > 0 then m.level = level end
                local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
                if role == "TANK" or role == "HEALER" or role == "DAMAGER" then m.role = role end
            end
        end
    end
    if unread then return end -- a name still loading: who's gone waits for the next update
    for key, m in pairs(run.met) do
        if here[key] then m.gone = nil elseif not m.gone then m.gone = now end
    end
end

-- The group split up: the run becomes the question, kept until it's closed (even over a
-- reload or a logout).
local function Split()
    local db = DraftPickCharDB
    if IsInGroup() then return end
    if db.run and #db.run.order > 0 then db.runAsk = db.run end
    db.run = nil
    if db.runAsk and ns.ShowRunPrompt then ns.ShowRunPrompt(db.runAsk) end
end

function ns.RunAsked() if DraftPickCharDB then DraftPickCharDB.runAsk = nil end end

local f = CreateFrame("Frame")
for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, event)
    if not DraftPickCharDB then return end
    if not ns.Feature("blocks") then DraftPickCharDB.run, DraftPickCharDB.runAsk = nil, nil; return end
    if IsInGroup() then Note()
    elseif event == "PLAYER_ENTERING_WORLD" and DraftPickCharDB.run then
        C_Timer.After(10, function() if ns.Feature("blocks") then Split() end end) -- at login the group can show up late
    else Split() end
end)
