-- Draft Pick: where the goals editor lives. The Goals settings page (/draft goals), with the
-- choice to answer goal requests from players outside your group, and the board's Goals tab.
local _, ns = ...

local page, handle

function ns.CreateGoalsPage()
    page = CreateFrame("Frame")
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Instance goals")
    local note = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    note:SetWidth(600)
    note:SetJustifyH("LEFT")
    note:SetText("What this character wants from each dungeon: XP, quests and a loot wishlist (click an item to change "
        .. "its tier). Gear competition counts only what players still want; your group sees your goals (and you theirs); and with no XP goal in the "
        .. "group, the kill XP rule is off. Also on the board's Goals tab.")
    local editor = ns.CreateGoalsEditor(page, 600, 12)
    editor:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -8)
    local share = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    share:SetPoint("TOPLEFT", editor, "BOTTOMLEFT", -4, -8)
    local text = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", share, "RIGHT", 2, 0)
    text:SetText("Answer goal requests from players outside my group")
    share:SetScript("OnClick", function(self) DraftPickDB.goalsShareOutside = self:GetChecked() and true or nil end)
    share:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("When a player outside your group selects your listing on their Draft Pick board, it asks "
            .. "yours for your goals in that dungeon. Off: yours doesn't answer. As a group's leader, you pass on only "
            .. "the goals of members who allow it too. Your group always sees your goals.", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    share:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page:SetScript("OnShow", function()
        share:SetChecked(DraftPickDB.goalsShareOutside == true)
        share:SetShown(ns.Feature("goals")); text:SetShown(ns.Feature("goals"))
    end)
    handle = ns.AddSettingsPage(page, "Goals")
end

function ns.OpenGoalsPage() ns.OpenSettingsPage(handle) end

-- The board's Goals tab: the editor over the board's list (made the first time it's shown).
local cover
function ns.ShowBoardGoals(board, show)
    if not show then
        if cover then cover:Hide() end
        return
    end
    if not cover then
        cover = ns.BoardCover(board, "Draft Pick: your goals (this character)")
        local rows = math.max(6, math.floor((board:GetHeight() - 8 - 30 - ns.GOALS_EDITOR_H) / 18))
        local editor = ns.CreateGoalsEditor(cover, board:GetWidth() - 28, rows)
        editor:SetPoint("TOPLEFT", 10, -22)
        editor.dungeonLabel:SetPoint("TOPLEFT", 28, -8) -- clear of the round icon
    end
    cover:Show()
end
