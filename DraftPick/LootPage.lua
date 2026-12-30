-- Draft Pick: the settings page that lists the loot addons goals are merged from, and which were
-- read (LootSources.lua reads them). Also /draft sources, and a button on the main page.
local _, ns = ...

-- Addons that know drops but can't say what a dungeon has: listed only when you have them.
local OTHERS = {
    { "ItemTree", "ItemTree", "It answers for one item at a time, not a whole dungeon." },
    { "Forever Leveling BiS", "ForeverLevelingBiS", "It lists best-in-slot picks, not everything that drops." },
    { "GearQuest Forever", "GearQuestForever", "Its drops are by monster, without the dungeon." },
}

local function Folder(name) -- "on", "off" or nil (not installed)
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if loaded and loaded(name) then return "on" end
    local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local ok, found, _, _, _, reason = pcall(info, name)
    if ok and found and reason ~= "MISSING" then return "off" end
end

local Dungeons, Loot = ns.GoalDungeons, ns.GoalLoot -- the real ones, also during the demo tour
-- { { text, status, read = bool, others = bool } } and how many were read.
function ns.LootSourceList(count)
    local out, read, items = {}, 0, {}
    if count then
        for _, d in ipairs(Dungeons()) do
            for _, e in ipairs(Loot(d.key)) do
                local s = e.source or (e.boss ~= "Seen here" and "DungeonJournal") or "seen"
                items[s] = (items[s] or 0) + 1
            end
        end
    end
    local first = true
    for i, s in ipairs(ns.LOOT_SOURCES) do
        local ok, status = ns.LootSourceState(i), nil
        if ok then
            read = read + 1
            status = "Read. " .. (first and "" or "Adds ") .. (items[s.text] or 0) .. " drops" .. (first and "." or " the ones above don't list.")
            first = false
        elseif ok == false then status = "Couldn't be read: it may have changed. Please report it."
        else
            local folder = Folder(s.folder)
            status = folder == "on" and (s.waiting or "On, but its data isn't there.") or folder == "off" and "Installed, but turned off." or "Not installed."
        end
        out[#out + 1] = { text = s.text, status = status, read = ok and true or false }
    end
    for _, o in ipairs(OTHERS) do
        if Folder(o[2]) then out[#out + 1] = { text = o[1], status = "Not read. " .. o[3], read = false, other = true } end
    end
    if items.seen then out[#out + 1] = { text = "Your own runs", status = items.seen .. " drops you've seen that no addon lists.", read = true, other = true } end
    return out, read
end
function ns.LootButtonText()
    local _, read = ns.LootSourceList()
    return "Loot sources: " .. read .. " read"
end

local page, handle
function ns.CreateLootPage()
    page = CreateFrame("Frame")
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Loot sources")
    local note = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    note:SetWidth(600)
    note:SetJustifyH("LEFT")
    note:SetText("Goals and wishlists merge what these addons say each dungeon drops. An item several of them list shows once, "
        .. "and its tooltip names the first one here that has it (nothing for DungeonJournal).")
    local rows = {}
    page:SetScript("OnShow", function()
        local list = ns.LootSourceList(true)
        for i = 1, math.max(#list, #rows) do
            local row, s = rows[i], list[i]
            if not row then
                row = { name = page:CreateFontString(nil, "ARTWORK", "GameFontNormal"), status = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight") }
                row.name:SetPoint("TOPLEFT", 16, -76 - (i - 1) * 24)
                row.status:SetPoint("TOPLEFT", 176, -76 - (i - 1) * 24)
                rows[i] = row
            end
            row.name:SetText(s and s.text or "")
            row.status:SetText(s and s.status or "")
            if s and s.read then row.status:SetTextColor(0.4, 1, 0.4) else row.status:SetTextColor(0.7, 0.7, 0.7) end
        end
    end)
    handle = ns.AddSettingsPage(page, "Loot sources")
end
function ns.OpenLootPage() ns.OpenSettingsPage(handle) end
