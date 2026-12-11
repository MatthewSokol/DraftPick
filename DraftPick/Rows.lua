-- Draft Pick: shows each solo player's zone on their row in the Group Browser, and marks
-- favorites, blocked players and groups with one (the favorites and block lists flag).
-- Only adds a text to Blizzard's rows (hooksecurefunc, never a replaced function), so
-- Blizzard's own clicks, invites and applications are untouched.
local _, ns = ...

local HERE, AWAY = { 0.4, 1, 0.4 }, { 0.65, 0.65, 0.65 }

local function ZoneText(row)
    local fs = row.DraftPickZone
    if not fs then
        fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        -- Bottom-right corner: the middle of the row holds the role icons (TESTING.md 2.2.2).
        fs:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -10, 8)
        fs:SetJustifyH("RIGHT")
        row.DraftPickZone = fs
    end
    return fs
end

local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:12:12|t "

-- A blocked player, or a group with one (Blocks.lua): their name and why. Else a favorite,
-- or a group with one: their name alone. nil when neither. Third: whether it's a group.
local function Marked(id)
    if not ns.Feature("blocks") or not id then return nil end
    local info = C_LFGList.GetSearchResultInfo(id)
    local n = type(info) == "table" and ns.Readable(info) and info.numMembers
    if type(n) ~= "number" or not ns.Readable(n) then return nil end
    local fav
    for i = 1, n do
        local p = C_LFGList.GetSearchResultPlayerInfo(id, i)
        local name = type(p) == "table" and ns.Readable(p) and p.name
        if type(name) == "string" and ns.Readable(name) then
            local why = ns.BlockedWhy(name)
            if why then return (name:match("^[^-]+") or name), why, n > 1 end
            if not fav and ns.IsFavorite(name) then fav = name:match("^[^-]+") or name end
        end
    end
    return fav, nil, n > 1
end

-- Draft Pick's line under Blizzard's tooltip for a row with a blocked player or a favorite,
-- in every mode (the only mark in the tooltip-only ones).
local tipRow
local function RowEnter(row)
    local who, why, group = Marked(row.resultID)
    if not who then return end
    local above = LFGBrowseSearchEntryTooltip
    GameTooltip:SetOwner(row, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    if above and above:IsShown() then GameTooltip:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    else GameTooltip:SetPoint("TOPLEFT", row, "TOPRIGHT", 12, 0) end
    GameTooltip:SetText("Draft Pick", 1, 0.82, 0)
    ns.ListTooltipLine(GameTooltip, why and { blockNote = ns.BlockNote(who, why, group) } or { favNote = ns.FavNote(who, group) })
    GameTooltip:Show()
    tipRow = row
end
local function RowLeave(row) if tipRow == row then tipRow = nil; GameTooltip:Hide() end end

local function UpdateRow(row)
    if not row or not row.CreateFontString then return end
    if not row.DraftPickTip and row.HookScript then -- once per row frame (Blizzard reuses them)
        row.DraftPickTip = true
        row:HookScript("OnEnter", RowEnter)
        row:HookScript("OnLeave", RowLeave)
    end
    local who, why = Marked(row.resultID)
    -- Set to the tooltip only: no mark on the row.
    if why and ns.ListMode("blocks") == "tooltip" then who, why = nil, nil end
    if who and not why and ns.ListMode("favs") == "tooltip" then who = nil end
    if why then
        local fs = ZoneText(row)
        fs:SetText(("Blocked: %s (%s)"):format(who, why))
        fs:SetTextColor(1, 0.35, 0.35)
        return
    end
    local solo = row.resultID and ns.ReadSolo(row.resultID)
    if who and not (solo and solo.zone) then -- a group with a favorite
        local fs = ZoneText(row)
        fs:SetText(STAR .. "Favorite: " .. who)
        fs:SetTextColor(1, 0.82, 0)
        return
    end
    if not solo or not solo.zone then
        if row.DraftPickZone then row.DraftPickZone:SetText("") end
        return
    end
    local fs, c = ZoneText(row), ns.IsClose(solo.zone) and HERE or AWAY
    fs:SetText((who and STAR or "") .. solo.zone)
    fs:SetTextColor(c[1], c[2], c[3])
end

-- Two hooks, in case one is missing on a client: each row's own update, and the
-- browser's refresh of the visible rows.
local function UpdateVisibleRows()
    local box = LFGBrowseFrame and LFGBrowseFrame.ScrollBox
    if box and box.ForEachFrame then box:ForEachFrame(UpdateRow) end
end

local hooked = false
local function HookBrowser()
    if hooked or not LFGBrowseFrame then return end
    hooked = true
    if type(LFGBrowseSearchEntry_Update) == "function" then
        hooksecurefunc("LFGBrowseSearchEntry_Update", UpdateRow)
    end
    if type(LFGBrowseFrame.UpdateResults) == "function" then
        hooksecurefunc(LFGBrowseFrame, "UpdateResults", UpdateVisibleRows)
    end
    if ns.SetupBoard then ns.SetupBoard() end
    ns.Log("basic", "showing solo players' zones in the Group Finder.")
end

-- The Group Browser is load-on-demand (Blizzard_GroupFinder_VanillaStyle on Forever).
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, _, name)
    if name == "Blizzard_GroupFinder_VanillaStyle" then HookBrowser() end
    if hooked then self:UnregisterEvent("ADDON_LOADED") end
end)
HookBrowser() -- already loaded (after a /reload)
