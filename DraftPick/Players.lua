-- Draft Pick: reads solo players from the Group Browser's results (class, level, zone).
-- Forever can hand addons secret values: every field is checked before it's read, and a
-- result we can't read is skipped, never guessed.
local _, ns = ...

local function Readable(v)
    if issecretvalue and issecretvalue(v) then return false end
    if canaccessvalue and not canaccessvalue(v) then return false end
    if type(v) == "table" and canaccesstable and not canaccesstable(v) then return false end
    return true
end
ns.Readable = Readable

local function Field(t, key, kind)
    if type(t) ~= "table" or not Readable(t) then return nil end
    local v = t[key]
    if not Readable(v) or type(v) ~= kind then return nil end
    return v
end

-- One solo listing, or nil when the result is a group, delisted or unreadable.
-- { id, name, class (e.g. "MAGE"), level, zone (may be a subzone), tank, healer, dps }
-- The name is for the Group Finder board only: never logged.
function ns.ReadSolo(id)
    if not Readable(id) then return nil end
    local info = C_LFGList.GetSearchResultInfo(id)
    if Field(info, "numMembers", "number") ~= 1 then return nil end
    local p = C_LFGList.GetSearchResultPlayerInfo(id, 1)
    local class, level = Field(p, "classFilename", "string"), Field(p, "level", "number")
    if not class or not level then return nil end
    local roles = Readable(p) and p.lfgRoles
    local function Role(key) return type(roles) == "table" and Readable(roles) and Readable(roles[key]) and roles[key] == true end
    local zone = Field(p, "areaName", "string")
    return {
        id = id, name = Field(p, "name", "string"), class = class, level = level, zone = (zone ~= "" and zone) or nil,
        tank = Role("tank"), healer = Role("healer"), dps = Role("dps"),
        activities = ns.ReadActivities(info),
    }
end

-- The zone the player is in now, and whether a listing's zone counts as "here".
-- Subzones aren't folded into their zone yet (backlog 3), so a subzone name only
-- matches when you stand in that same subzone.
function ns.IsHere(zone)
    if not zone then return false end
    return zone == GetRealZoneText() or zone == GetZoneText() or zone == GetSubZoneText()
end

-- Every readable solo player in the Group Browser's current results.
function ns.ReadAllSolo()
    local list, skipped = {}, 0
    local results = LFGBrowseFrame and LFGBrowseFrame.results
    if type(results) ~= "table" or not Readable(results) then return list, 0 end
    for _, id in ipairs(results) do
        local s = ns.ReadSolo(id)
        if s then list[#list + 1] = s else skipped = skipped + 1 end
    end
    return list, skipped
end

-- /draft scan: what Draft Pick sees in the current search (feature output).
function ns.PrintScan()
    if not LFGBrowseFrame then
        return ns.Print("open the Group Finder and search for a dungeon first.")
    end
    local list, skipped = ns.ReadAllSolo()
    local here, zoned, origin = 0, 0, ns.DistanceOrigin()
    for _, s in ipairs(list) do
        if s.zone then zoned = zoned + 1 end
        if ns.IsClose(s.zone, origin) then here = here + 1 end
    end
    ns.Print(("%d solo players (%d show a zone, %d %s); %d groups or unreadable listings skipped.")
        :format(#list, zoned, here, origin.label, skipped))
    for _, s in ipairs(list) do
        ns.Log("verbose", ("  %s %d, %s"):format(s.class, s.level, s.zone or "no zone"))
    end
end
