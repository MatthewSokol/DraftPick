-- Draft Pick: a "Draft Pick comment" button beside the Group Finder listing's comment box.
-- Blizzard's listing reads that box itself and addons may not write to it, so the button
-- opens a small copy box with the suggested comment selected: Ctrl+C, then Ctrl+V into the
-- listing's comment, and you post the listing with Blizzard's own button.
local _, ns = ...

local function ClassName(c) return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c]) or c:lower() end
local ROLE_TEXT = { TANK = "tank", HEALER = "healer", DAMAGER = "DPS" }

-- "LF2M Wailing Caverns: mage, paladin" from the target group's open slots.
function ns.ListingComment(comp)
    comp = comp or ns.BuildComp()
    local picks = {}
    for _, sl in ipairs(comp.slots) do
        if not sl.member then
            local what = sl.pick and ClassName(sl.pick) or ROLE_TEXT[sl.role]
            if sl.pick and sl.role ~= "DAMAGER" then what = what .. " " .. ROLE_TEXT[sl.role] end
            picks[#picks + 1] = what
        end
    end
    if #picks == 0 then return nil end
    local dungeon = ns.SearchedDungeon()
    return ("LF%dM%s: %s"):format(#picks, dungeon and (" " .. dungeon) or "", table.concat(picks, ", "))
end

local copy
local function ShowCopy(text)
    if not copy then
        copy = CreateFrame("Frame", "DraftPickCopyFrame", UIParent, "BackdropTemplate")
        copy:SetSize(380, 64)
        copy:SetFrameStrata("DIALOG")
        copy:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        local label = copy:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("TOPLEFT", 10, -8)
        label:SetText("Ctrl+C, then Ctrl+V into the listing's comment (Esc closes)")
        local box = CreateFrame("EditBox", nil, copy, "InputBoxTemplate")
        box:SetSize(350, 20)
        box:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 6, -6)
        box:SetAutoFocus(false)
        box:SetScript("OnEscapePressed", function() copy:Hide() end)
        box:SetScript("OnTextChanged", function(self, user) if user then self:SetText(copy.text); self:HighlightText() end end)
        copy.box = box
    end
    copy.text = text
    local listing = LFGListingFrame
    copy:ClearAllPoints()
    if listing and listing:IsShown() then copy:SetPoint("TOP", listing, "BOTTOM", 0, -4) else copy:SetPoint("CENTER") end
    copy:Show()
    copy.box:SetText(text)
    copy.box:SetFocus()
    copy.box:HighlightText()
end

function ns.CopyListingComment()
    local text = ns.ListingComment()
    if not text then return ns.Print("your group is full: nothing to look for.") end
    ShowCopy(text)
end

local function AddButton()
    local view = LFGListingFrame and LFGListingFrame.ActivityView
    local comment = view and view.Comment
    if not comment or comment.draftPick then return end
    local b = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
    b:SetSize(140, 20)
    b:SetPoint("BOTTOMRIGHT", comment, "TOPRIGHT", 0, 2)
    b:SetText("Draft Pick comment")
    b:SetScript("OnClick", ns.CopyListingComment)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Suggests a comment from your target group, ready to copy:\n" .. (ns.ListingComment() or "(group full)"), 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    comment.draftPick = b
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    if LFGListingFrame then
        AddButton()
        if not f.hooked then f.hooked = true; LFGListingFrame:HookScript("OnShow", AddButton) end
    end
end)
