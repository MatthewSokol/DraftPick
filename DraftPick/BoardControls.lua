-- Draft Pick: the board's control row. Mode (least competition or best group), the roles
-- your group needs (automatic from assigned roles, or set by hand), and the searched
-- dungeon's damage preference (saved per dungeon, used by Best group).
local _, ns = ...

local PREFS = {
    { value = "none", text = "Any damage", tip = "No preference for this dungeon." },
    { value = "physical", text = "Physical damage", tip = "This dungeon is hard on casters: favour warriors, rogues, hunters (hybrids count half). Saved for this dungeon." },
    { value = "caster", text = "Caster damage", tip = "This dungeon is hard on melee: favour mages, warlocks, priests (hybrids count half). Saved for this dungeon." },
}
local ROLES = { { "tank", "Tank" }, { "healer", "Healer" }, { "dps", "Damage" } }

local function TextOf(choices, value)
    for _, c in ipairs(choices) do if c.value == value then return c.text end end
    return choices[1].text
end

function ns.CreateBoardControls(board, controls)
    local mode = ns.ChoiceDropDown("DraftPickModeDropDown", board, 120, function() return ns.MODES end,
        ns.Mode, function(v) ns.SetMode(v) end, ns.RefreshBoard)
    mode:SetPoint("TOPLEFT", board, "TOPLEFT", 74, -4)

    local pref = ns.ChoiceDropDown("DraftPickPrefDropDown", board, 120, function() return PREFS end,
        function() return ns.DungeonPref(ns.SearchedDungeon()) or "none" end,
        function(v)
            local d = ns.SearchedDungeon()
            if not d then return ns.Print("search for a dungeon first; the preference is saved per dungeon.") end
            ns.SetDungeonPref(d, v)
        end, ns.RefreshBoard)
    pref:SetPoint("LEFT", mode, "RIGHT", -16, 0)

    local needLabel = board:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    needLabel:SetPoint("TOPLEFT", board, "TOPLEFT", 14, -40)
    needLabel:SetText("Need:")
    local checks, x = {}, 50
    for _, r in ipairs(ROLES) do
        local cb = CreateFrame("CheckButton", nil, board, "UICheckButtonTemplate")
        cb:SetSize(20, 20)
        cb:SetPoint("LEFT", needLabel, "LEFT", x - 14, 0)
        local label = board:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("LEFT", cb, "RIGHT", 0, 0)
        label:SetText(r[2])
        cb:SetScript("OnClick", function(self)
            local n = {}
            for k, v in pairs(ns.CurrentNeeds()) do n[k] = v end
            n[r[1]] = self:GetChecked() and true or false
            ns.SetManualNeeds(n)
            ns.RefreshBoard()
        end)
        checks[r[1]] = cb
        x = x + 66
    end
    local auto = CreateFrame("Button", nil, board, "UIPanelButtonTemplate")
    auto:SetSize(56, 18)
    auto:SetPoint("LEFT", needLabel, "LEFT", x - 10, 0)
    auto:SetText("Auto")
    auto:SetNormalFontObject("GameFontHighlightSmall")
    auto:SetScript("OnClick", function() ns.SetManualNeeds(nil); ns.RefreshBoard() end)
    auto:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Work out the needed roles from your group's assigned roles. Ticking a role yourself overrides it.", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    auto:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local state = board:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    state:SetPoint("LEFT", auto, "RIGHT", 6, 0)

    function controls.Refresh()
        UIDropDownMenu_SetText(mode, TextOf(ns.MODES, ns.Mode()))
        UIDropDownMenu_SetText(pref, TextOf(PREFS, ns.DungeonPref(ns.SearchedDungeon()) or "none"))
        local needs = ns.CurrentNeeds()
        for k, cb in pairs(checks) do cb:SetChecked(needs[k] and true or false) end
        state:SetText(ns.ManualNeeds() and "set by you" or "automatic")
    end
end
