-- Draft Pick: reads other group addons' listings (Listen.lua hears them). Written from what the
-- messages look like; none of those addons' code is used. Everything here comes from other
-- players, so it's checked for shape, length and range, and dropped when it doesn't fit.
local _, ns = ...

local MAX_PARTS, PART_LIFE, MAX_OPEN = 40, 60, 40 -- long messages come in parts
local MAX_DEPTH, MAX_VALUES = 8, 3000

-- Long messages -------------------------------------------------------------------------------
-- The common addon library Ace3 cuts a long message up: a first byte of 1 starts it, 2 goes on,
-- 3 ends it, and 4 means the rest is the whole message.
local open = {} -- [prefix .. sender] = { at, parts }
function ns.JoinParts(prefix, text, sender)
    local kind, key, now = text:byte(1), prefix .. "\n" .. sender, GetTime()
    if not kind or kind > 4 or kind < 1 then return text end
    text = text:sub(2)
    if kind == 4 then return text end
    if kind == 1 then
        local n = 0
        for k, o in pairs(open) do if now - o.at > PART_LIFE then open[k] = nil else n = n + 1 end end
        open[key] = n < MAX_OPEN and { at = now, text } or nil
        return nil
    end
    local o = open[key]
    if not o then return nil end
    if #o >= MAX_PARTS or now - o.at > PART_LIFE then open[key] = nil; return nil end
    o[#o + 1] = text
    if kind == 2 then return nil end
    open[key] = nil
    return table.concat(o)
end

-- Values --------------------------------------------------------------------------------------
-- Ace3's text form of a value: "^1", then ^S text, ^N number, ^F ^f number in two parts, ^B ^b
-- true and false, ^Z nil, ^T ... ^t a table (key, value, key, value), and "^^" at the end.
local function Plain(s)
    return (s:gsub("~(.)", function(c)
        local b = c:byte()
        if b == 122 then return "\030" elseif b == 123 then return "\127" elseif b == 124 then return "~" elseif b == 125 then return "^" end
        return b >= 64 and b < 122 and string.char(b - 64) or ""
    end))
end
local function Finite(n) return n and n == n and n > -math.huge and n < math.huge and n or nil end

-- The first value in text, or nil when it isn't in that form.
function ns.ReadAce(text)
    text = text:gsub("[%c ]", "")
    if text:sub(1, 2) ~= "^1" then return nil end
    local nextToken, values = text:gmatch("(%^.)([^^]*)"), 0
    nextToken()
    local Value
    function Value(tag, body, depth)
        values = values + 1
        if values > MAX_VALUES or depth > MAX_DEPTH then error("too big", 0) end
        if tag == "^S" then return Plain(body) end
        if tag == "^N" then return Finite(tonumber(body)) or error("number", 0) end
        if tag == "^F" then
            local t2, e = nextToken()
            local m = tonumber(body)
            e = t2 == "^f" and tonumber(e)
            return m and e and Finite(m * 2 ^ e) or error("number", 0)
        end
        if tag == "^B" then return true end
        if tag == "^b" then return false end
        if tag == "^Z" then return nil end
        if tag ~= "^T" then error("shape", 0) end
        local out = {}
        while true do
            local kt, kb = nextToken()
            if kt == "^t" then return out end
            local k = Value(kt, kb, depth + 1)
            local vt, vb = nextToken()
            local v = Value(vt, vb, depth + 1)
            if k == nil then error("key", 0) end
            out[k] = v
        end
    end
    local ok, v = pcall(function() local t, b = nextToken(); return Value(t, b, 1) end)
    return ok and v or nil
end

-- Dungeon names -------------------------------------------------------------------------------

local function Words(name)
    name = " " .. name:lower():gsub("'", ""):gsub("[^%w]+", " ") .. " "
    return (name:gsub("^ the ", " "):gsub("%s+", " "))
end
-- The Group Finder's activity for a dungeon's name, or nil: no guessing between two.
function ns.ActivityNamed(name)
    if type(name) ~= "string" or #name > 60 or not (C_LFGList and C_LFGList.GetAvailableActivities) then return nil end
    local want, base = Words(name), Words((name:gsub("%s+%-%s+.*$", "")))
    local ids = C_LFGList.GetAvailableActivities(2) -- dungeons
    if type(ids) ~= "table" or not ns.Readable(ids) then return nil end
    local holds, holdsN, whole = nil, 0, nil
    for _, id in ipairs(ids) do
        local info = C_LFGList.GetActivityInfoTable(id)
        local full = type(info) == "table" and ns.Readable(info) and info.fullName
        if type(full) == "string" and ns.Readable(full) then
            local has = Words(full)
            if has == want then return id end
            if has == base then whole = id end
            local all = true
            for w in want:gmatch("%w+") do if not has:find(" " .. w .. " ", 1, true) then all = false; break end end
            if all then holds, holdsN = id, holdsN + 1 end
        end
    end
    return holdsN == 1 and holds or whole
end

-- Ultimate Grouper ----------------------------------------------------------------------------

local ROLES = { tank = "TANK", healer = "HEALER", dps = "DAMAGER" }
local function Member(m)
    if type(m) ~= "table" then return nil end
    local class, level = type(m.class) == "string" and m.class:upper():gsub("%s", "") or nil, tonumber(m.level)
    if not class or not ns.GEAR[class] or not level or level < 1 or level > 60 or level ~= math.floor(level) then return nil end
    return { name = type(m.name) == "string" and #m.name <= 60 and not m.name:find("|", 1, true) and m.name or nil,
        class = class, level = level, role = type(m.role) == "string" and ROLES[m.role:lower()] or nil }
end

-- "set" and a listing, "gone", or nil. A listing: { acts = { ids }, members = { leader first } }.
-- Only a group's own leader may list it.
function ns.ReadGrouper(prefix, text, sender)
    if prefix == "GRPR_GRP_RMV" then return "gone" end
    local msg = ns.ReadAce(text)
    local g = type(msg) == "table" and msg.type == "GROUP_UPDATE" and msg.data
    if type(g) ~= "table" or type(g.leader) ~= "string" or ns.FullName(g.leader) ~= ns.FullName(sender) then return nil end
    -- Listed for something else now, or full: the old listing no longer holds.
    if g.type ~= "dungeon" or type(g.members) ~= "table" or type(g.dungeons) ~= "table" then return "gone" end
    local acts, seen, n = {}, {}, 0
    for name, on in pairs(g.dungeons) do
        n = n + 1
        if n > 30 then break end
        local id = on and ns.ActivityNamed(name)
        if id and not seen[id] then seen[id] = true; acts[#acts + 1] = id end
    end
    if #acts == 0 or #g.members < 1 or #g.members > 4 then return "gone" end
    table.sort(acts)
    local members, led = {}, false
    for i = 1, #g.members do
        local m = Member(g.members[i])
        if not m then return "gone" end
        if m.name and ns.FullName(m.name) == ns.FullName(sender) then led = true; table.insert(members, 1, m) else members[#members + 1] = m end
    end
    if not led then return "gone" end
    return "set", { acts = acts, members = members }
end

-- Dicebound Sync ------------------------------------------------------------------------------
-- Its author agreed to this (2026-12-30). A Group Finder listing in one line, repeated every 2 minutes:
-- "L|group 1/0|size|activity ids|leader's roles|playstyle|voice|level|CLASS@map|new players|members|open seats|comment"
-- with members as "Name:<class letter><level><role letter>@map" and open seats as three digits (tank, healer,
-- damage). "D": taken off. The comment isn't read.

local CLASS_OF = { W = "WARRIOR", P = "PALADIN", H = "HUNTER", R = "ROGUE", S = "PRIEST", M = "SHAMAN", G = "MAGE", K = "WARLOCK", D = "DRUID" }
local ROLE_OF = { T = "TANK", H = "HEALER", D = "DAMAGER" }

local function Zone(map)
    local id = tonumber(map)
    if not id then return map and map ~= "" and #map <= 40 and map or nil end
    local info = id > 0 and id < 100000 and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    return type(info) == "table" and ns.Readable(info) and type(info.name) == "string" and info.name ~= "" and info.name or nil
end
local function Player(class, level, map)
    level = tonumber(level)
    if not class or not ns.GEAR[class] or not level or level < 1 or level > 60 then return nil end
    return { class = class, level = level, zone = Zone(map) }
end

-- The leader's role isn't sent, but the open seats are counted with it: the one role that makes them add up.
local function LeaderRole(letters, members, seats)
    local fits, n = nil, 0
    for letter, role in pairs(ROLE_OF) do
        local have = { TANK = 0, HEALER = 0, DAMAGER = 0 }
        have[role] = 1
        for _, m in ipairs(members) do have[m.role] = have[m.role] + 1 end
        if seats == ("%d%d%d"):format(math.max(0, 1 - have.TANK), math.max(0, 1 - have.HEALER), math.max(0, 3 - have.DAMAGER)) then fits, n = role, n + 1 end
    end
    return n == 1 and fits or #letters == 1 and ROLE_OF[letters] or nil
end

function ns.ReadDicebound(_, text, sender)
    if text == "D" then return "gone" end
    if text:sub(1, 2) ~= "L|" or #text > 255 then return nil end
    local p = {}
    for part in (text .. "|"):gmatch("(.-)|") do p[#p + 1] = part end
    if #p < 11 then return nil end
    local size, letters = tonumber(p[3]), p[5]:match("^[THD]*$")
    if not size or not letters then return nil end
    local acts, seen = {}, {}
    for id in p[4]:gmatch("%d+") do
        id = #id <= 6 and tonumber(id)
        local a = id and not seen[id] and #acts < 6 and C_LFGList.GetActivityInfoTable(id)
        if type(a) == "table" and ns.Readable(a) and (a.categoryID == nil or a.categoryID == 2) then seen[id] = true; acts[#acts + 1] = id end -- 2: dungeons
    end
    local class, map = p[9]:match("^(%u+)@?(.*)$")
    local lead = Player(class, p[8], map)
    -- Listed for something else now, full, or without who's in it: the old listing no longer holds.
    if #acts == 0 or size < 1 or size > 4 or not lead then return "gone" end
    local others = {}
    if #p >= 13 then
        for entry in p[11]:gmatch("[^,]+") do
            local c, level, r, where = entry:match("^[^:]+:(%u)(%d+)([THD])@?(.*)$")
            local m = c and Player(CLASS_OF[c], level, where)
            if not m then return "gone" end
            m.role = ROLE_OF[r] -- without the name: it's sent without the surname, so it could be someone else's
            others[#others + 1] = m
        end
    end
    if #others ~= size - 1 then return "gone" end
    lead.name = ns.DisplayName(sender)
    if size == 1 then
        lead.roles = {}
        for letter in letters:gmatch(".") do lead.roles[ROLE_OF[letter]] = true end
        return "set", { acts = acts, members = { lead } }
    end
    local seats, closed = p[12]:match("^%d%d%d$"), nil
    lead.role = LeaderRole(letters, others, seats)
    if seats and seats ~= "000" then
        closed = { TANK = seats:sub(1, 1) == "0", HEALER = seats:sub(2, 2) == "0", DAMAGER = seats:sub(3, 3) == "0" }
    end
    table.insert(others, 1, lead)
    return "set", { acts = acts, members = others, closed = closed }
end

-- With Dicebound Sync installed: fn(prefix, message, sender, age in seconds) for each listing it already has.
-- Not its test rows, nor the ones it has from Draft Pick (source).
function ns.PeekDicebound(fn)
    local sync = _G.DiceboundSync
    if type(sync) ~= "table" or (tonumber(sync.API_VERSION) or 0) < 1 or type(sync.GetListings) ~= "function" then return end
    local ok, all = pcall(sync.GetListings)
    if not ok or type(all) ~= "table" then return end
    for _, l in pairs(all) do
        if type(l) == "table" and not l.isTest and l.source == nil and type(l.raw) == "string" and type(l.leader) == "string" and tonumber(l.seenAt) then
            fn("DiceboundNet", l.raw, l.leader, math.max(0, GetTime() - l.seenAt))
        end
    end
end

-- Nokkan's Group Finder ------------------------------------------------------------------------
-- Its author agreed to this, and asked to be named on Draft Pick's page (2026-12-30). Fields are split by "~":
-- "S~2~CLASS~level~zone~LFG or LFM~dungeon keys~roles~talents~rest of the group~note": its player's own listing, every 2 minutes
-- "X~2": that one is taken off
-- "G~2~leader~CLASS~level~zone~LFG or LFM~dungeon keys~roles~size~time~members~comment": a Group Finder listing passed on
-- "D~2~leader": that one is gone
-- Roles are letters of t, h and d: the player's own, and for a group passed on the ones it still wants.
-- What it passes on from chat, its thumbs, notes and comments aren't read.

local NOKKAN_LASTS = 600 -- seconds for one passed on: said again every few minutes at best
local LETTERS = { t = "TANK", h = "HEALER", d = "DAMAGER" }
-- Its keys, with the names the Group Finder may have for each. Raids aren't here.
local KEYS = {
    RFC = { "Ragefire Chasm" }, HOT = { "Hall of Thanes" }, WC = { "Wailing Caverns" }, ROL = { "Ruins of Lordaeron" }, DM = { "The Deadmines" },
    SFK = { "Shadowfang Keep" }, BFD = { "Blackfathom Deeps" }, STOCKS = { "The Stockade" }, EXCA = { "Excavation Site - Wetlands" },
    DALA = { "City of Dalaran" }, GNOMER = { "Gnomeregan" }, RFK = { "Razorfen Kraul" }, SM = { "Scarlet Monastery" },
    SMGY = { "Scarlet Monastery - Graveyard" }, SMLIB = { "Scarlet Monastery - Library" }, SMARM = { "Scarlet Monastery - Armory" },
    SMCATH = { "Scarlet Monastery - Cathedral" }, DROWNED = { "The Drowned City" }, RFD = { "Razorfen Downs" }, ULDA = { "Uldaman" },
    KROL = { "Krol'dok Stronghold" }, ZF = { "Zul'Farrak" }, MARA = { "Maraudon" }, ALCAZ = { "Alcaz Prison" },
    ST = { "Sunken Temple", "Temple of Atal'Hakkar" }, BRD = { "Blackrock Depths" }, LBRS = { "Lower Blackrock Spire" },
    UBRS = { "Upper Blackrock Spire" }, BLACKMAW = { "Blackmaw Hold" }, DIRE = { "Dire Maul" }, DME = { "Dire Maul - East" },
    DMW = { "Dire Maul - West" }, DMN = { "Dire Maul - North" }, SCHOLO = { "Scholomance" }, STRAT = { "Stratholme" },
    STRATL = { "Stratholme - Living" }, STRATU = { "Stratholme - Undead" }, SHAPER = { "Shaper's Terrace" },
}
local WINGS = { SM = { "SMGY", "SMLIB", "SMARM", "SMCATH" }, DIRE = { "DME", "DMW", "DMN" }, STRAT = { "STRATL", "STRATU" } }

local known = {} -- [key] = activity id, once found
local function KeyActivity(key)
    if known[key] then return known[key] end
    local id = tonumber(key:match("^A(%d%d?%d?%d?%d?%d?)$")) -- one its list doesn't have: the Group Finder's own number
    if id then
        local a = C_LFGList.GetActivityInfoTable(id)
        if type(a) ~= "table" or not ns.Readable(a) or a.categoryID ~= 2 then return nil end
    end
    for _, name in ipairs(KEYS[key] or {}) do id = id or ns.ActivityNamed(name) end
    known[key] = id
    return id
end
local function KeyActivities(text)
    local acts, seen, n = {}, {}, 0
    local function Take(id) if id and not seen[id] then seen[id] = true; acts[#acts + 1] = id end end
    for key in text:gmatch("[^,]+") do
        n = n + 1
        if n > 40 then break end
        local id = KeyActivity(key)
        Take(id)
        if not id then for _, wing in ipairs(WINGS[key] or {}) do Take(KeyActivity(wing)) end end -- the whole of one listed by wing
    end
    return acts
end

local function RoleSet(letters)
    local out
    for l, role in pairs(LETTERS) do if letters:find(l, 1, true) then out = out or {}; out[role] = true end end
    return out
end
-- "CLASS.level.role;..." or, passed on, "name.CLASS.level.role;...": nil when one can't be right. Roles come as a
-- letter or a word. Names aren't kept: only who listed the group is.
local function Others(text, named)
    local out = {}
    for part in text:gmatch("[^;]+") do
        if named then part = part:match("^[^.]*%.(.*)$") or "" end
        local class, level, role = part:match("^(%u+)%.(%d+)%.(%a*)$")
        local m = class and #out < 5 and Player(class, level)
        if not m then return nil end
        m.role = LETTERS[role:sub(1, 1)]
        out[#out + 1] = m
    end
    return out
end

-- As above, and a third result for a listing passed on: whose it is.
function ns.ReadNokkan(_, text, sender)
    if #text > 255 or text:find("[|%c]") then return nil end
    local p = {}
    for part in (text .. "~"):gmatch("(.-)~") do p[#p + 1] = part end
    local kind, who = p[1], nil
    if p[2] ~= "2" then return nil end
    if kind == "X" then return "gone" end
    if kind == "G" or kind == "D" then
        who = p[3]
        if not who or #who > 50 or not who:find("^[^%d%s][^%d]*$") then return nil end
        if kind == "D" then return "gone", nil, who end
        table.remove(p, 3) -- from here both have the same order, up to the roles
    elseif kind ~= "S" then return nil end
    if #p < (who and 11 or 10) then return nil end
    local lead, wants, acts = Player(p[3], p[4], p[5]), RoleSet(p[8]), KeyActivities(p[7])
    -- Listed for something else now, full, or without who's in it: the old listing no longer holds.
    if not lead or #acts == 0 or (p[6] ~= "LFG" and p[6] ~= "LFM") then return "gone", nil, who end
    local l = { acts = acts, members = { lead }, passed = who ~= nil, lasts = who and NOKKAN_LASTS or nil }
    if p[6] == "LFM" then
        local rest = Others(p[who and 11 or 10], who ~= nil)
        if not rest then return "gone", nil, who end
        if who then
            local first = table.remove(rest, 1)
            if not first or tonumber(p[9]) ~= #rest + 1 then return "gone", nil, who end
            lead.role = first.role
            if wants then l.closed = { TANK = not wants.TANK, HEALER = not wants.HEALER, DAMAGER = not wants.DAMAGER } end
        elseif wants then lead.role = wants.TANK and "TANK" or wants.HEALER and "HEALER" or "DAMAGER" end
        if #rest > 3 then return "gone", nil, who end
        for _, m in ipairs(rest) do l.members[#l.members + 1] = m end
    else
        lead.roles = wants
    end
    lead.name = ns.DisplayName(who or sender)
    return "set", l, who
end
