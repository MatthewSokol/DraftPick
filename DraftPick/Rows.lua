-- Draft Pick: shows each solo player's zone on their row in the Group Browser.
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

local function UpdateRow(row)
    if not row or not row.CreateFontString then return end
    local solo = row.resultID and ns.ReadSolo(row.resultID)
    if not solo or not solo.zone then
        if row.DraftPickZone then row.DraftPickZone:SetText("") end
        return
    end
    local fs, c = ZoneText(row), ns.IsClose(solo.zone) and HERE or AWAY
    fs:SetText(solo.zone)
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
