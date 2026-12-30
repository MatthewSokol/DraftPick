-- Draft Pick: the one-time notice about Draft Pick listings (Listings.lua). Nothing is sent
-- before it's closed; "Don't list me" switches to Blizzard's listings only.
local _, ns = ...

local notice
local function Create()
    local f = CreateFrame("Frame", "DraftPickListNotice", UIParent, "BackdropTemplate")
    f:SetSize(420, 245)
    f:SetPoint("CENTER", 0, 60)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    f:SetBackdropColor(0.03, 0.03, 0.03, 1)
    f:EnableMouse(true)
    ns.AddIcon(f, 48)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 50, -12)
    title:SetText("New: Draft Pick listings")
    local body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    body:SetPoint("TOPLEFT", 18, -46)
    body:SetWidth(384)
    body:SetJustifyH("LEFT")
    body:SetSpacing(3)
    body:SetText("While you have the board open for a dungeon, other players with Draft Pick can see you, and you see them, "
        .. "beside the Group Finder's own listings.\n\nThey see your name, level, class, roles, dungeon and open seats. "
        .. "It ends 2 minutes after you close the board. Change it any time in the list at the top right of the board."
        .. "\n\nGroups from other group addons show too, each marked with where it's from. Choose which with /draft listen.")
    local function Button(text, point, x, fn)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(150, 24)
        b:SetPoint(point, x, 14)
        b:SetText(text)
        b:SetScript("OnClick", fn)
    end
    Button("OK", "BOTTOMLEFT", 18, function() f:Hide() end)
    Button("Don't list me", "BOTTOMRIGHT", -18, function() DraftPickDB.listings = "blizzard"; f:Hide(); ns.RefreshBoard() end)
    if UISpecialFrames then tinsert(UISpecialFrames, "DraftPickListNotice") end
    -- Closed by a button or Esc; Alt+Z hiding the whole UI doesn't count, nor does the tour.
    f:SetScript("OnHide", function() if UIParent:IsShown() and not ns.IsDemo() then DraftPickDB.listNotice = true; ns.ListingTick(); ns.ListenTick() end end)
    return f
end
function ns.ShowListNotice()
    if ns.IsDemo and ns.IsDemo() then return end
    notice = notice or Create()
    notice:Show()
end
