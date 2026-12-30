-- Draft Pick: the settings page for wishlists and goals (dropdowns, one per option).
local _, ns = ...

-- { label, choices(), cur(), set(v), text() (the shown text; default: the choice's) }
ns.WISH_OPTIONS = {
    { "Goals used to rank groups and shared with yours", ns.GoalSourceChoices, function() return DraftPickDB.goalSource or "auto" end, ns.SetGoalSource, ns.GoalSourceText },
    { "What Draft Pick's own goals hold (this account)", function() return ns.WISH_MODES end, ns.WishDefault, ns.SetWishDefault },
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
