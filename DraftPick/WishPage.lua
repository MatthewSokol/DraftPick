-- Draft Pick: the settings page for wishlists and goals (dropdowns, one per option), and the
-- wishlist beside the Group Finder's listing tab: pick a dungeon to list for, and its goals
-- show next to it, so your list is right before anyone joins.
local _, ns = ...

-- { label, choices(), cur(), set(v), text() (the shown text; default: the choice's) }
ns.WISH_OPTIONS = {
    { "Goals used to rank groups and shared with yours", ns.GoalSourceChoices, function() return DraftPickDB.goalSource or "auto" end, ns.SetGoalSource, ns.GoalSourceText },
    { "Wishlists, unless a dungeon has its own setting (this account)", function() return ns.WISH_MODES end, ns.WishDefault, ns.SetWishDefault },
    { "What says an item is an upgrade", ns.WishSourceChoices, function() return DraftPickDB.wishSource or "auto" end, ns.SetWishSource, ns.WishSourceText },
    { "Main spec (this character)", ns.MainSpecChoices, ns.MainSpecChoice, ns.SetMainSpec, ns.MainSpecText },
    { "Off spec (this character)", ns.OffSpecChoices, ns.OffSpec, ns.SetOffSpec, ns.OffSpecText },
}

local page, handle
function ns.CreateWishPage()
    page = CreateFrame("Frame")
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Wishlists and goals")
    local drops = {}
    local function Refresh()
        for _, d in ipairs(drops) do
            local o, text = d.option, nil
            for _, c in ipairs(o[2]()) do if c.value == o[3]() then text = c.text end end
            UIDropDownMenu_SetText(d, o[5] and o[5]() or text or "")
        end
    end
    for i, o in ipairs(ns.WISH_OPTIONS) do
        local label = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        label:SetPoint("TOPLEFT", 16, -48 - (i - 1) * 54)
        label:SetText(o[1])
        local d = ns.ChoiceDropDown("DraftPickWishOption" .. i, page, 260, o[2], o[3], o[4], Refresh)
        d:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -16, -4)
        d.option = o
        drops[i] = d
    end
    page:SetScript("OnShow", Refresh)
    handle = ns.AddSettingsPage(page, "Wishlists and goals")
end
function ns.OpenWishPage() ns.OpenSettingsPage(handle) end

-- Beside the listing tab ---------------------------------------------------------------------

local panel
-- The dungeon ticked on the listing tab: the one shown while it's still ticked, else the first.
local function ListingDungeon()
    local acts, first = LFGListingFrame and LFGListingFrame.activities, nil
    if type(acts) ~= "table" or not ns.Readable(acts) then return nil end
    local ids = {}
    for id, on in pairs(acts) do if on then ids[#ids + 1] = id end end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local name = C_LFGList.GetActivityFullName and C_LFGList.GetActivityFullName(id)
        local key = ns.GoalKey(name)
        if key and panel and panel.editor.key == key then return key end
        first = first or key
    end
    return first
end

local function Create()
    panel = CreateFrame("Frame", "DraftPickListingWishlist", LFGListingFrame, "BackdropTemplate")
    panel:SetSize(560, ns.GOALS_EDITOR_H + 14 * 18 + 40)
    panel:SetPoint("TOPLEFT", LFGParentFrame or LFGListingFrame, "TOPRIGHT", 44, 0)
    panel:SetFrameLevel((LFGParentFrame or LFGListingFrame):GetFrameLevel() + 40) -- above anything else docked there, like the board
    panel:SetToplevel(true)
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    panel:SetBackdropColor(0.03, 0.03, 0.03, 1)
    panel:EnableMouse(true)
    panel:SetClampedToScreen(true)
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 14, -10)
    title:SetText("Draft Pick: what you want from the dungeon you're listing for")
    ns.DemoMark(panel)
    panel.editor = ns.CreateGoalsEditor(panel, 532, 14)
    panel.editor:SetPoint("TOPLEFT", 14, -30)
    local x = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    x:SetPoint("TOPRIGHT", 0, 0)
    x:SetScript("OnClick", function() panel.closed = true; panel:Hide() end)
end

local function Update()
    if not LFGListingFrame or not LFGListingFrame:IsVisible() then return end
    local key = ns.BoardEnabled() and ListingDungeon()
    if not key then if panel then panel:Hide() end return end
    if not panel then Create() end
    if panel.editor.key ~= key then ns.SetEditorDungeon(panel.editor, key); panel.closed = nil end
    panel:SetShown(not panel.closed)
end
ns.UpdateListingWishlist = Update

local f, hooked = CreateFrame("Frame"), false
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
    if hooked or not LFGListingFrame then return end
    hooked = true
    self:UnregisterAllEvents()
    for _, m in ipairs({ "SetActivity", "UpdateFrameView", "ClearActivities" }) do
        if type(LFGListingFrame[m]) == "function" then hooksecurefunc(LFGListingFrame, m, Update) end
    end
    LFGListingFrame:HookScript("OnShow", Update)
end)
