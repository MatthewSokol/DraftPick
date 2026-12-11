-- Draft Pick: what other addons already know about a run, for the question when your group
-- splits up (RunPrompt.lua). Read only: Draft Pick records no combat data. Details: each
-- player's damage, healing, damage taken and deaths over the run's fights, boss kills and
-- wipes. NovaInstanceTracker: the time spent inside. A missing addon's facts are left out.
local _, ns = ...

local function Short(n)
    if n >= 1e6 then return ("%.1fM"):format(n / 1e6) end
    if n >= 1e3 then return ("%.1fk"):format(n / 1e3) end
    return tostring(math.floor(n))
end

-- Details' fights since the run started, in its instances.
local function Fights(run, places)
    local D, list = _G.Details, {}
    if not (type(D) == "table" and D.GetCombatSegments) then return list end
    pcall(function()
        for _, c in ipairs(D:GetCombatSegments() or {}) do
            local start = c:GetStartTime()
            if type(start) == "number" and start >= run.since and places[rawget(c, "zoneName") or ""] then list[#list + 1] = c end
        end
    end)
    return list
end

-- Minutes inside the run's instances, from NovaInstanceTracker's log; nil without it.
local function Minutes(run, places)
    local N = _G.NIT
    local log = type(N) == "table" and type(N.data) == "table" and N.data.instances
    if type(log) ~= "table" then return nil end
    local now, secs = (GetServerTime and GetServerTime()) or time(), 0
    for _, r in ipairs(log) do
        if type(r) == "table" and places[r.instanceName or ""] and type(r.enteredTime) == "number" then
            local left = (type(r.leftTime) == "number" and r.leftTime > 0) and r.leftTime or now
            if left >= run.at - 60 then secs = secs + math.max(0, left - r.enteredTime) end
        end
    end
    return secs > 0 and math.floor(secs / 60 + 0.5) or nil
end

local function Player(players, name)
    local _, key = ns.FullName(name)
    if not key then return nil end
    players[key] = players[key] or { damage = 0, healing = 0, taken = 0, deaths = 0, time = 0 }
    return key, players[key]
end

-- { players = { [key] = { damage, healing, taken, deaths, time, stood = { boss } } }, kills, wipes,
-- deaths, fights, last, minutes } for a run. stood: bosses they finished as the last one
-- standing. time: seconds of the fights they hit in. last: when the last fight started.
function ns.RunInfo(run)
    local places = {}
    for _, p in ipairs(run.places or {}) do places[p] = true end
    local info = { players = {}, kills = {}, wipes = {}, deaths = 0, fights = 0, minutes = Minutes(run, places) }
    for _, c in ipairs(Fights(run, places)) do
        pcall(function()
            local inFight, dead, length = {}, {}, tonumber(c:GetCombatTime()) or 0
            for attribute, field in pairs({ [1] = "damage", [2] = "healing" }) do -- Details: 1 damage, 2 healing
                for _, a in ipairs(c:GetActorList(attribute) or {}) do
                    local key, p
                    if a.grupo and type(a.nome) == "string" then key, p = Player(info.players, a.nome) end
                    if key then
                        p[field] = p[field] + (tonumber(a.total) or 0)
                        if attribute == 1 then p.taken, p.time = p.taken + (tonumber(a.damage_taken) or 0), p.time + length end
                        inFight[key] = true
                    end
                end
            end
            for _, d in ipairs(c:GetDeaths() or {}) do
                local key, p
                if type(d) == "table" and type(d[3]) == "string" then key, p = Player(info.players, d[3]) end
                if key then p.deaths, dead[key], info.deaths = p.deaths + 1, true, info.deaths + 1 end
            end
            info.fights = info.fights + 1
            info.last = math.max(info.last or 0, c:GetStartTime())
            local boss = c:GetBossInfo()
            local name = type(boss) == "table" and boss.name
            if type(name) ~= "string" then return end
            if not boss.killed then info.wipes[#info.wipes + 1] = name; return end
            info.kills[#info.kills + 1] = name
            local alive, n = {}, 0
            for key in pairs(inFight) do n = n + 1; if not dead[key] then alive[#alive + 1] = key end end
            if n >= 3 and #alive == 1 then -- everyone else died, and they finished the boss
                local p = info.players[alive[1]]
                p.stood = p.stood or {}
                p.stood[#p.stood + 1] = name
            end
        end)
    end
    return info
end

-- A player's role: as assigned, else healer if they healed more than they hit, tank if they
-- took the most damage, else damage dealer.
local function Role(info, run, key)
    local m, p = run.met[key], info.players[key]
    if m and m.role then return m.role end
    if not p then return nil end
    if p.healing > p.damage then return "HEALER" end
    for k, o in pairs(info.players) do if k ~= key and o.taken >= p.taken then return "DAMAGER" end end
    return p.taken > 0 and "TANK" or "DAMAGER"
end

-- They left, and then someone took their place or the group fought on: not just the group
-- breaking up at the end.
local function LeftEarly(info, run, key)
    local m = run.met[key]
    if not (m and m.gone) then return false end
    if info.last and info.last > m.gone then return true end
    for _, joined in pairs(run.seen or {}) do if joined > m.gone then return true end end
    return false
end

-- One line about a player's run: their place among the damage dealers (or healing, or damage
-- taken), deaths, a boss they finished alone, and whether they left early.
function ns.RunLine(info, run, key)
    local parts, p = {}, info.players[key]
    if p then
        local role = Role(info, run, key)
        if role == "HEALER" then
            parts[#parts + 1] = "healer, " .. Short(p.healing) .. " healing"
        elseif role == "TANK" then
            parts[#parts + 1] = "tank, " .. Short(p.taken) .. " damage taken"
        else
            local dps = {}
            for k in pairs(info.players) do if Role(info, run, k) == "DAMAGER" then dps[#dps + 1] = k end end
            -- By damage per second of the fights they were in: fair to late joiners and early leavers.
            local function Rate(k) local o = info.players[k]; return o.damage / math.max(o.time, 1) end
            table.sort(dps, function(a, b) return Rate(a) > Rate(b) end)
            for i, k in ipairs(dps) do
                if k == key then parts[#parts + 1] = ("#%d of %d damage dealers, %s dps"):format(i, #dps, Short(Rate(k))) end
            end
        end
        parts[#parts + 1] = p.deaths == 0 and "no deaths" or (p.deaths == 1 and "died once" or ("died " .. p.deaths .. " times"))
        if p.stood then parts[#parts + 1] = "|cffffd100last one standing: finished " .. table.concat(p.stood, ", ") .. "|r" end
    end
    if LeftEarly(info, run, key) then parts[#parts + 1] = "left early" end
    return table.concat(parts, ", ")
end

-- The run in a line: where, how long, bosses, wipes and deaths.
function ns.RunSummary(info, run)
    local parts = { table.concat(run.places or {}, ", ") }
    if info.minutes then parts[#parts + 1] = info.minutes .. " min" end
    if info.fights > 0 then
        local k, w = #info.kills, #info.wipes
        if k > 0 then parts[#parts + 1] = k .. (k == 1 and " boss" or " bosses") end
        parts[#parts + 1] = w == 0 and "no wipes" or (w .. (w == 1 and " wipe (" or " wipes (") .. table.concat(info.wipes, ", ") .. ")")
        parts[#parts + 1] = info.deaths == 0 and "no deaths" or (info.deaths .. (info.deaths == 1 and " death" or " deaths"))
    end
    return table.concat(parts, ", ")
end

-- Which addons the facts came from.
function ns.RunSources()
    local s = {}
    if type(_G.Details) == "table" and _G.Details.GetCombatSegments then s[#s + 1] = "fights from Details" end
    if type(_G.NIT) == "table" and type(_G.NIT.data) == "table" then s[#s + 1] = "time inside from NovaInstanceTracker" end
    return #s > 0 and ("Read from your addons: " .. table.concat(s, "; ") .. ".") or ""
end
