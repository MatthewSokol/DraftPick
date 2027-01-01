-- Draft Pick: the board's control row. Group makeup's damage preference for the searched
-- dungeon (saved per dungeon), Loot's "Gear for" (whose gear comes first; per character),
-- and the roles your group needs (automatic from the target group's open slots, or set by
-- hand); on Join, My role. How much each of Loot and Group makeup counts: the Weights radar.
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
    local pref = ns.ChoiceDropDown("DraftPickPrefDropDown", board, 120, function() return PREFS end,
        function() return ns.DungeonPref(ns.SearchedDungeon()) or "none" end,
        function(v)
            local d = ns.SearchedDungeon()
            if not d then return ns.Print("search for a dungeon first; the preference is saved per dungeon.") end
            ns.SetDungeonPref(d, v)
        end, ns.RefreshBoard)
    pref:SetPoint("TOPLEFT", board, "TOPLEFT", 102, -4) -- right of the icon and title

    -- Whose gear comes first: you (then friends, guild, group), or one member you're helping.
    local function GearChoices()
        local list = { { value = "", text = "Gear: you first", tip = "Your gear first, then friends', guildmates', the rest of the group's, then the players still to come." } }
        for _, m in ipairs(ns.ReadParty()) do
            if m.relation ~= "self" and m.guid and m.name then
                list[#list + 1] = { value = m.guid, text = "Gear: " .. m.name .. " first",
                    tip = "Helping " .. m.name .. ": their gear comes first, then yours and the rest as usual. Kept while they're in your group." }
            end
        end
        return list
    end
    local gear = ns.ChoiceDropDown("DraftPickGearDropDown", board, 120, GearChoices,
        function() return ns.GearFocus() or "" end, ns.SetGearFocus, ns.RefreshBoard)
    gear:SetPoint("LEFT", pref, "RIGHT", -16, 0)

    local needParts = {} -- the Need row: only on the Form tab
    local needLabel = board:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    needParts[#needParts + 1] = needLabel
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
        needParts[#needParts + 1], needParts[#needParts + 2] = cb, label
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
        GameTooltip:SetText("Work out the needed roles from the target group's open slots (your group's assigned roles, or the best guess for who plays what). Ticking a role yourself overrides it.", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    auto:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local state = board:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    needParts[#needParts + 1], needParts[#needParts + 2] = auto, state
    state:SetPoint("LEFT", auto, "RIGHT", 6, 0)

    -- My role (Join): the Group Finder's own role boxes, shown and changed here too.
    local mine, myBoxes, mx = {}, {}, 64
    local myLabel = board:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    myLabel:SetPoint("TOPLEFT", board, "TOPLEFT", 14, -40)
    myLabel:SetText("My role:")
    mine[1] = myLabel
    for _, r in ipairs(ROLES) do
        local cb = CreateFrame("CheckButton", nil, board, "UICheckButtonTemplate")
        cb:SetSize(20, 20)
        cb:SetPoint("LEFT", myLabel, "LEFT", mx - 14, 0)
        local label = board:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("LEFT", cb, "RIGHT", 0, 0)
        label:SetText(r[2])
        cb:SetScript("OnClick", function(self)
            if not ns.SetListedRole(r[1], self:GetChecked()) then
                ns.Print("the game didn't change your role. Try it on the Group Finder's listing tab.")
            end
            ns.RefreshBoard() -- shows what the game has now
        end)
        cb:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("The roles you'd take, the same as the Group Finder's own: changing one changes the other. Groups with no seat for any of them go to the bottom at 0%.", 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
        myBoxes[r[1]] = cb
        mine[#mine + 1], mine[#mine + 2] = cb, label
        mx = mx + 66
    end
    local myState = board:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    myState:SetPoint("LEFT", myLabel, "LEFT", mx - 10, 0)
    mine[#mine + 1] = myState
    local roleEvents = CreateFrame("Frame") -- changed in the Group Finder: follow it
    pcall(roleEvents.RegisterEvent, roleEvents, "LFG_LIST_ROLE_UPDATE")
    roleEvents:SetScript("OnEvent", function() if board:IsVisible() then ns.RefreshBoard() end end)

    -- Summons: with a warlock in your group, distance can be ignored (every tab).
    local summon = CreateFrame("CheckButton", nil, board, "UICheckButtonTemplate")
    summon:SetSize(20, 20)
    summon:SetPoint("TOPRIGHT", board, "TOPRIGHT", -150, -36)
    local summonLabel = board:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summonLabel:SetPoint("LEFT", summon, "RIGHT", 0, 0)
    summonLabel:SetText("Summons: ignore distance")
    summon:SetScript("OnClick", function(self)
        DraftPickCharDB = DraftPickCharDB or {}
        DraftPickCharDB.ignoreDistance = self:GetChecked() and true or nil
        ns.RefreshBoard()
    end)
    summon:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("A warlock in your group can summon, so everyone counts as close and distance stops mattering. Distance is measured from the searched dungeon's entrance (or from you when no dungeon is selected).", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    summon:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- The dungeon selector (every tab): only listings for the dungeons ticked, ranked for them.
    local dungeonLabel = board:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dungeonLabel:SetPoint("TOPLEFT", board, "TOPLEFT", 14, -66)
    dungeonLabel:SetText("Dungeon:")
    local dungeon = ns.ChoiceDropDown("DraftPickDungeonDropDown", board, 180, ns.DungeonChoices,
        ns.DungeonPicked, ns.TogglePickedDungeon, function() ns.RefreshBoard(); ns.ShareGoals() end, true)
    dungeon:SetPoint("LEFT", dungeonLabel, "RIGHT", -12, -2)
    local only = CreateFrame("CheckButton", nil, board, "UICheckButtonTemplate")
    only:SetSize(20, 20)
    only:SetPoint("LEFT", dungeon, "RIGHT", -8, 2)
    local onlyLabel = board:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    onlyLabel:SetPoint("LEFT", only, "RIGHT", 0, 0)
    onlyLabel:SetText("Just this one")
    only:SetScript("OnClick", function(self) ns.SetOnlyThisDungeon(self:GetChecked()); ns.RefreshBoard() end)
    only:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Leave out players and groups that also listed for a dungeon you haven't ticked.", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    only:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Draft Pick listings: whether others see you (Listings.lua).
    local seen = ns.ChoiceDropDown("DraftPickVisibility", board, 104, ns.VisibilityChoices, ns.Visibility, ns.SetVisibility, ns.RefreshBoard)
    seen:SetPoint("TOPRIGHT", board, "TOPRIGHT", 8, -58)

    function controls.Refresh()
        UIDropDownMenu_SetText(seen, ns.VisibilityText())
        local picked = #ns.PickedDungeons()
        UIDropDownMenu_SetText(dungeon, ns.PickedDungeonText())
        only:SetChecked(ns.OnlyThisDungeon())
        only:SetShown(picked > 0); onlyLabel:SetShown(picked > 0)
        onlyLabel:SetText(picked > 1 and "Just these" or "Just this one")
        local lock = ns.HasWarlock()
        summon:SetShown(lock); summonLabel:SetShown(lock)
        summon:SetChecked(ns.IgnoreDistance())
        local form = not ns.BoardView or ns.BoardView() == "form"
        for _, p in ipairs(needParts) do p:SetShown(form) end
        local join = not form and ns.BoardView() == "join"
        for _, p in ipairs(mine) do p:SetShown(join) end
        if join then
            local roles = ns.ListedRoles()
            for k, cb in pairs(myBoxes) do cb:SetChecked(roles ~= nil and roles[k]); cb:SetEnabled(roles ~= nil) end
            local any = roles and (roles.tank or roles.healer or roles.dps)
            myState:SetText(any and "" or "none: going by your talents")
        end
        UIDropDownMenu_SetText(pref, TextOf(PREFS, ns.DungeonPref(ns.SearchedDungeon()) or "none"))
        local text = "Gear: you first"
        for _, m in ipairs(ns.lastComp and ns.lastComp.fixed or {}) do
            if m.focus and m.name then text = "Gear: " .. m.name .. " first" end
        end
        UIDropDownMenu_SetText(gear, text)
        local needs = ns.CurrentNeeds()
        for k, cb in pairs(checks) do cb:SetChecked(needs[k] and true or false) end
        state:SetText(ns.ManualNeeds() and "set by you" or "automatic")
    end
end
