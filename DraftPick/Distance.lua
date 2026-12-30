-- Draft Pick: distance (DESIGN 14). Measured from the searched dungeon's entrance zone, or
-- from your own zone when no dungeon is selected. Closeness: 1 in the same zone (or inside
-- the dungeon), 0.6 in a neighbouring zone, 0.25 elsewhere on the same continent, 0 on the
-- other continent. Unknown zones (cities not listed, other names) count as 0.25. With a
-- warlock in your group you can ignore distance (summons): then everyone counts as close.
-- Zone names are the English client's.
local _, ns = ...

local KALIMDOR, EK = "Kalimdor", "Eastern Kingdoms"
-- zone = { continent, neighbours... }
local ZONES = {
    ["Durotar"] = { KALIMDOR, "Orgrimmar", "The Barrens" },
    ["Orgrimmar"] = { KALIMDOR, "Durotar", "The Barrens" },
    ["Mulgore"] = { KALIMDOR, "Thunder Bluff", "The Barrens" },
    ["Thunder Bluff"] = { KALIMDOR, "Mulgore" },
    ["The Barrens"] = { KALIMDOR, "Durotar", "Orgrimmar", "Mulgore", "Ashenvale", "Stonetalon Mountains", "Thousand Needles", "Dustwallow Marsh" },
    ["Ashenvale"] = { KALIMDOR, "The Barrens", "Stonetalon Mountains", "Darkshore", "Felwood", "Azshara" },
    ["Stonetalon Mountains"] = { KALIMDOR, "The Barrens", "Ashenvale", "Desolace" },
    ["Desolace"] = { KALIMDOR, "Stonetalon Mountains", "Feralas" },
    ["Feralas"] = { KALIMDOR, "Desolace", "Thousand Needles" },
    ["Thousand Needles"] = { KALIMDOR, "The Barrens", "Feralas", "Tanaris" },
    ["Tanaris"] = { KALIMDOR, "Thousand Needles", "Un'Goro Crater" },
    ["Un'Goro Crater"] = { KALIMDOR, "Tanaris", "Silithus" },
    ["Silithus"] = { KALIMDOR, "Un'Goro Crater" },
    ["Dustwallow Marsh"] = { KALIMDOR, "The Barrens" },
    ["Azshara"] = { KALIMDOR, "Ashenvale" },
    ["Felwood"] = { KALIMDOR, "Ashenvale", "Winterspring", "Moonglade" },
    ["Winterspring"] = { KALIMDOR, "Felwood", "Moonglade" },
    ["Moonglade"] = { KALIMDOR, "Felwood", "Winterspring" },
    ["Darkshore"] = { KALIMDOR, "Ashenvale" },
    ["Teldrassil"] = { KALIMDOR, "Darnassus" },
    ["Darnassus"] = { KALIMDOR, "Teldrassil" },
    ["Elwynn Forest"] = { EK, "Stormwind City", "Westfall", "Redridge Mountains", "Duskwood" },
    ["Stormwind City"] = { EK, "Elwynn Forest" },
    ["Westfall"] = { EK, "Elwynn Forest", "Duskwood" },
    ["Duskwood"] = { EK, "Elwynn Forest", "Westfall", "Deadwind Pass", "Stranglethorn Vale" },
    ["Redridge Mountains"] = { EK, "Elwynn Forest", "Burning Steppes" },
    ["Stranglethorn Vale"] = { EK, "Duskwood" },
    ["Deadwind Pass"] = { EK, "Duskwood", "Swamp of Sorrows" },
    ["Swamp of Sorrows"] = { EK, "Deadwind Pass", "Blasted Lands" },
    ["Blasted Lands"] = { EK, "Swamp of Sorrows" },
    ["Burning Steppes"] = { EK, "Redridge Mountains", "Searing Gorge", "Blackrock Mountain" },
    ["Searing Gorge"] = { EK, "Burning Steppes", "Blackrock Mountain" },
    ["Blackrock Mountain"] = { EK, "Burning Steppes", "Searing Gorge" },
    ["Badlands"] = { EK, "Loch Modan" },
    ["Loch Modan"] = { EK, "Dun Morogh", "Wetlands", "Badlands" },
    ["Dun Morogh"] = { EK, "Ironforge", "Loch Modan" },
    ["Ironforge"] = { EK, "Dun Morogh" },
    ["Wetlands"] = { EK, "Loch Modan", "Arathi Highlands" },
    ["Arathi Highlands"] = { EK, "Wetlands", "Hillsbrad Foothills", "The Hinterlands" },
    ["Hillsbrad Foothills"] = { EK, "Arathi Highlands", "Alterac Mountains", "Silverpine Forest", "The Hinterlands" },
    ["Alterac Mountains"] = { EK, "Hillsbrad Foothills", "Silverpine Forest", "Western Plaguelands" },
    ["Silverpine Forest"] = { EK, "Tirisfal Glades", "Hillsbrad Foothills", "Alterac Mountains" },
    ["Tirisfal Glades"] = { EK, "Undercity", "Silverpine Forest", "Western Plaguelands" },
    ["Undercity"] = { EK, "Tirisfal Glades" },
    ["Western Plaguelands"] = { EK, "Tirisfal Glades", "Eastern Plaguelands", "Alterac Mountains", "The Hinterlands" },
    ["Eastern Plaguelands"] = { EK, "Western Plaguelands" },
    ["The Hinterlands"] = { EK, "Hillsbrad Foothills", "Arathi Highlands", "Western Plaguelands" },
}

-- Dungeon (matched in the activity's name) -> entrance zones.
ns.ENTRANCES = {
    { "Ragefire Chasm", "Orgrimmar" },
    { "Wailing Caverns", "The Barrens" },
    { "Blackfathom Deeps", "Ashenvale" },
    { "Razorfen Kraul", "The Barrens" },
    { "Razorfen Downs", "The Barrens" },
    { "Zul'Farrak", "Tanaris" },
    { "Maraudon", "Desolace" },
    { "Dire Maul", "Feralas" },
    { "Deadmines", "Westfall" },
    { "Shadowfang Keep", "Silverpine Forest" },
    { "Stockade", "Stormwind City" },
    { "Gnomeregan", "Dun Morogh" },
    { "Scarlet Monastery", "Tirisfal Glades" },
    { "Uldaman", "Badlands" },
    { "Sunken Temple", "Swamp of Sorrows" },
    { "Atal'Hakkar", "Swamp of Sorrows" },
    { "Blackrock Depths", "Blackrock Mountain", "Searing Gorge", "Burning Steppes" },
    { "Blackrock Spire", "Blackrock Mountain", "Searing Gorge", "Burning Steppes" },
    { "Stratholme", "Eastern Plaguelands" },
    { "Scholomance", "Western Plaguelands" },
}

local function Entrance(dungeon)
    if type(dungeon) ~= "string" then return nil end
    for _, e in ipairs(ns.ENTRANCES) do
        if dungeon:find(e[1], 1, true) then return { select(2, unpack(e)) }, e[1] end
    end
end

-- Where distance is measured from: { zones = {...}, label = "near Wailing Caverns" | "in your zone",
-- dungeon (the first), dungeons }. Several dungeons: the nearest one counts.
function ns.DistanceOrigin()
    local all, shorts = {}, {}
    for _, d in ipairs(ns.SearchedDungeons and ns.SearchedDungeons() or {}) do
        local zones, short = Entrance(d.name)
        for _, z in ipairs(zones or {}) do all[#all + 1] = z end
        if zones then shorts[#shorts + 1] = short end
    end
    if shorts[1] then
        return { zones = all, dungeon = shorts[1], dungeons = shorts,
            label = "near " .. (#shorts > 1 and "one of the dungeons" or shorts[1]) }
    end
    local mine = {}
    for _, z in ipairs({ GetRealZoneText and GetRealZoneText(), GetZoneText and GetZoneText(), GetSubZoneText and GetSubZoneText() }) do
        if z and z ~= "" then mine[#mine + 1] = z end
    end
    return { zones = mine, label = "in your zone", mine = true }
end

-- Is there a warlock in your group (you included)? Then distance can be ignored.
function ns.HasWarlock()
    for _, m in ipairs(ns.ReadParty and ns.ReadParty() or {}) do if m.class == "WARLOCK" then return true end end
    return false
end
function ns.IgnoreDistance()
    return DraftPickCharDB and DraftPickCharDB.ignoreDistance == true and ns.HasWarlock() or false
end

-- 0 to 1 for one zone from one origin.
local function From(zone, origin)
    local best = 0
    for _, o in ipairs(origin.zones) do
        if zone == o then return 1 end
        local z, oz = ZONES[zone], ZONES[o]
        if z and oz then
            for i = 2, #oz do if oz[i] == zone then best = math.max(best, 0.6) end end
            if z[1] == oz[1] then best = math.max(best, 0.25) end
        else
            best = math.max(best, 0.25)
        end
    end
    return best
end

function ns.Closeness(zone, origin)
    if ns.IgnoreDistance() then return 1 end
    if type(zone) ~= "string" or zone == "" then return 0.25 end
    origin = origin or ns.DistanceOrigin()
    for _, short in ipairs(origin.dungeons or {}) do if zone:find(short, 1, true) then return 1 end end -- inside the dungeon
    return From(zone, origin)
end

function ns.DistanceLabel()
    if ns.IgnoreDistance() then return "close (distance ignored: summons)" end
    return ns.DistanceOrigin().label
end

-- "Close": same zone as the origin (or distance ignored).
function ns.IsClose(zone, origin) return ns.Closeness(zone, origin) >= 1 end
