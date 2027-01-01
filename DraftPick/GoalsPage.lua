-- Draft Pick: which goals are used. There is no goals editor: goals are set in Goal Getter or Forever Leveling BiS
-- (GoalSources.lua), and without them Draft Pick's legacy goals work in the background. The settings page (/draft goals)
-- picks one; it and the board's Goals tab say what that means, with a button for the group's goals. The page also has
-- the choice to answer goal requests from outside your group.
local _, ns = ...

local page, handle
local panels = {}

local function Button(parent, text, w, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function Refresh(p)
    if not p:IsVisible() then return end
    local title, text = ns.GoalsStatus()
    p.title:SetText(title)
    p.text:SetText(text)
    p:SetHeight(24 + (p.text:GetStringHeight() or 130) + 40) -- what's under it moves with the text
    p.open:SetShown(ns.CanOpenGoalGetter())
    p.group:ClearAllPoints()
    if p.open:IsShown() then p.group:SetPoint("LEFT", p.open, "RIGHT", 6, 0) else p.group:SetPoint("TOPLEFT", p.text, "BOTTOMLEFT", 0, -12) end
end

local function Panel(parent, width)
    local p = CreateFrame("Frame", nil, parent)
    p:SetSize(width, 200)
    p.title = p:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    p.title:SetPoint("TOPLEFT", 0, 0)
    p.text = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    p.text:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -8)
    p.text:SetWidth(width)
    p.text:SetJustifyH("LEFT")
    p.text:SetSpacing(3)
    p.open = Button(p, "Open Goal Getter", 140, function() ns.OpenGoalGetter() end)
    p.open:SetPoint("TOPLEFT", p.text, "BOTTOMLEFT", 0, -12)
    p.group = Button(p, "Group's goals", 120, function() ns.ShowGroupGoals() end)
    p:SetScript("OnShow", Refresh)
    panels[#panels + 1] = p
    Refresh(p) -- made while its parent is shown: no OnShow comes
    return p
end

function ns.CreateGoalsPage()
    page = CreateFrame("Frame")
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Wishlists and goals")
    local note = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    note:SetWidth(600)
    note:SetJustifyH("LEFT")
    note:SetText("Goals are what this character still wants from each dungeon: XP, quests and loot. Gear competition counts only what "
        .. "players still want, your group's Draft Picks see your goals (and you theirs), and with no XP goal in the group, the kill XP rule is off.")
    local label = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -16)
    label:SetText("Goals used to rank groups and shared with yours")
    local source
    local function ShowSource() UIDropDownMenu_SetText(source, ns.GoalSourceText()) end
    source = ns.ChoiceDropDown("DraftPickGoalSource", page, 260, ns.GoalSourceChoices, function() return DraftPickDB.goalSource or "auto" end, ns.SetGoalSource, ShowSource)
    source:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -16, -4)
    local panel = Panel(page, 600)
    panel:SetPoint("TOPLEFT", source, "BOTTOMLEFT", 16, -12)
    local share = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    share:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", -4, -8)
    local text = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", share, "RIGHT", 2, 0)
    text:SetText("Answer goal requests from players outside my group")
    share:SetScript("OnClick", function(self)
        DraftPickDB.goalsShareOutside = self:GetChecked() and true or nil
        ns.GoalsChanged() -- your group knows at once: its leader passes your goals on only with this on
    end)
    share:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("When a player outside your group selects your listing on their Draft Pick board, it asks "
            .. "yours for your goals in that dungeon. Off: yours doesn't answer. As a group's leader, you pass on only "
            .. "the goals of members who allow it too. Your group always sees your goals.", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    share:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page:SetScript("OnShow", function() ShowSource(); share:SetChecked(DraftPickDB.goalsShareOutside == true) end)
    handle = ns.AddSettingsPage(page, "Wishlists and goals")
end

function ns.OpenGoalsPage() ns.OpenSettingsPage(handle) end

-- The board's Goals tab, over the board's list (made the first time it's shown).
local cover
function ns.ShowBoardGoals(board, show)
    if not show then
        if cover then cover:Hide() end
        return
    end
    if not cover then
        cover = ns.BoardCover(board, "Draft Pick: your goals (this character)")
        local panel = Panel(cover, board:GetWidth() - 44)
        panel:SetPoint("TOPLEFT", 18, -48)
    end
    cover:Show()
end

ns.OnGoalsChanged(function() for _, p in ipairs(panels) do Refresh(p) end end)
