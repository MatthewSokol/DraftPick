-- Draft Pick: the board. A compact, sorted list of the solo players in the current Group
-- Browser search, docked beside the Group Finder. Hover a row for Blizzard's own listing
-- tooltip; click it to select that listing in Blizzard's list. Each row's Msg and Inv
-- buttons whisper the template or invite: one click, one action (Actions.lua).
local _, ns = ...

local ROWS, ROW_H, WIDTH = 22, 18, 524
local COLS = { { "Name", 8, 118 }, { "Lvl", 130, 26 }, { "Zone", 160, 118 }, { "Roles", 282, 40 }, { "Why", 326, 108 } }
local board, rows, list, offset = nil, {}, {}, 0

-- Short reasons a player ranks where they do (the sort's tie-breaks come in later units).
function ns.Tags(s)
    local t = {}
    if ns.IsHere(s.zone) then t[#t + 1] = "same zone" end
    if s.class == "MAGE" then t[#t + 1] = s.level >= 40 and "water, portals" or "water" end
    if s.class == "WARLOCK" and s.level >= 20 then t[#t + 1] = "summons" end
    return table.concat(t, ", ")
end

local function Sort(a, b)
    local ha, hb = ns.IsHere(a.zone), ns.IsHere(b.zone)
    if ha ~= hb then return ha end
    if a.level ~= b.level then return a.level > b.level end
    return (a.name or "") < (b.name or "")
end

local function ClassColor(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    return c and c.r or 1, c and c.g or 1, c and c.b or 1
end

local function Roles(s)
    return (s.tank and "T" or "") .. (s.healer and "H" or "") .. (s.dps and "D" or "")
end

-- Select the listing in Blizzard's own list (scrolling to it), like clicking its row there.
local function SelectInBrowser(id)
    local box, sel = LFGBrowseFrame and LFGBrowseFrame.ScrollBox, LFGBrowseFrame and LFGBrowseFrame.selectionBehavior
    if not box or not sel then return end
    if box.ScrollToElementDataByPredicate then
        box:ScrollToElementDataByPredicate(function(d) return d.resultID == id end)
    end
    local frame = box.FindFrameByPredicate and box:FindFrameByPredicate(function(f, d) return d and d.resultID == id end)
    if frame and not frame.isDelisted and sel.Select then sel:Select(frame) end
end

local function Cell(row, col, template)
    local fs = row:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    fs:SetPoint("LEFT", row, "LEFT", col[2], 0)
    fs:SetWidth(col[3])
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function MakeRow(i)
    local row = CreateFrame("Button", nil, board)
    row:SetSize(WIDTH - 16, ROW_H)
    row:SetPoint("TOPLEFT", board, "TOPLEFT", 8, -46 - (i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.cells = {}
    for c, col in ipairs(COLS) do row.cells[c] = Cell(row, col) end
    row:SetScript("OnClick", function(self) if self.solo then SelectInBrowser(self.solo.id) end end)
    -- One click, one action: Msg whispers the template, Inv invites. A short lockout stops a double click.
    local function Act(label, x, fn, tip)
        local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        b:SetSize(38, ROW_H - 2)
        b:SetPoint("LEFT", row, "LEFT", x, 0)
        b:SetText(label)
        b:SetNormalFontObject("GameFontHighlightSmall")
        b:SetScript("OnClick", function(self)
            if not row.solo then return end
            fn(row.solo)
            self:Disable()
            C_Timer.After(1.5, function() self:Enable() end)
        end)
        b:SetScript("OnEnter", function(self)
            if not row.solo then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(tip(row.solo), 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    Act("Msg", 436, ns.Message, function(s)
        local text = ns.FillTemplate(s, C_LFGList.GetSearchResultInfo(s.id))
        return (ns.MsgMode() == "edit" and "Open a whisper with: " or "Whisper: ") .. text
    end)
    Act("Inv", 476, ns.Invite, function() return "Invite this player to your group." end)
    row:SetScript("OnEnter", function(self)
        if self.solo and LFGBrowseSearchEntryTooltip and LFGBrowseSearchEntryTooltip_UpdateAndShow then
            LFGBrowseSearchEntryTooltip_UpdateAndShow(LFGBrowseSearchEntryTooltip, self.solo.id)
            LFGBrowseSearchEntryTooltip:ClearAllPoints()
            LFGBrowseSearchEntryTooltip:SetPoint("TOPLEFT", self, "TOPRIGHT", 12, 0)
        end
    end)
    row:SetScript("OnLeave", function() if LFGBrowseSearchEntryTooltip then LFGBrowseSearchEntryTooltip:Hide() end end)
    return row
end

local function Draw()
    if not board or not board:IsShown() then return end
    local here = 0
    for _, s in ipairs(list) do if ns.IsHere(s.zone) then here = here + 1 end end
    offset = math.max(0, math.min(offset, #list - ROWS))
    for i = 1, ROWS do
        local row, s = rows[i], list[offset + i]
        row.solo = s
        if s then
            local c = row.cells
            c[1]:SetText(s.name or "?"); c[1]:SetTextColor(ClassColor(s.class))
            c[2]:SetText(s.level)
            c[3]:SetText(s.zone or "-")
            if ns.IsHere(s.zone) then c[3]:SetTextColor(0.4, 1, 0.4) else c[3]:SetTextColor(0.7, 0.7, 0.7) end
            c[4]:SetText(Roles(s))
            c[5]:SetText(ns.Tags(s))
            row:Show()
        else
            row:Hide()
        end
    end
    board.footer:SetText(("%d solo players, %d in your zone. Scroll for more. Msg whispers your template, Inv invites.")
        :format(#list, here))
end

function ns.RefreshBoard()
    if not board then return end
    list = ns.ReadAllSolo()
    table.sort(list, Sort)
    Draw()
end

function ns.BoardEnabled() return not DraftPickDB or DraftPickDB.board ~= false end

local function ShowIfWanted()
    if not board then return end
    board:SetShown(ns.BoardEnabled() and LFGBrowseFrame and LFGBrowseFrame:IsVisible())
    if board:IsShown() then ns.RefreshBoard() end
end
ns.UpdateBoardShown = ShowIfWanted

function ns.SetupBoard()
    if board or not LFGBrowseFrame then return end
    local parent = LFGParentFrame or LFGBrowseFrame
    board = CreateFrame("Frame", "DraftPickBoard", parent, "BackdropTemplate")
    board:SetSize(WIDTH, 46 + ROWS * ROW_H + 28)
    board:SetPoint("TOPLEFT", parent, "TOPRIGHT", 4, 0)
    board:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    board:SetBackdropColor(0, 0, 0, 0.9)
    local title = board:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("Draft Pick")
    local head = CreateFrame("Frame", nil, board)
    head:SetSize(WIDTH - 16, ROW_H)
    head:SetPoint("TOPLEFT", 8, -26)
    for _, col in ipairs(COLS) do Cell(head, col, "GameFontNormalSmall"):SetText(col[1]) end
    for i = 1, ROWS do rows[i] = MakeRow(i) end
    board.footer = board:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    board.footer:SetPoint("BOTTOMLEFT", 12, 10)
    board.footer:SetWidth(WIDTH - 24)
    board.footer:SetJustifyH("LEFT")
    board:EnableMouseWheel(true)
    board:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta * 3; Draw() end)
    board:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    board:SetScript("OnEvent", function() ns.RefreshBoard() end)
    board:SetScript("OnShow", function() ns.RefreshBoard() end)
    LFGBrowseFrame:HookScript("OnShow", ShowIfWanted)
    LFGBrowseFrame:HookScript("OnHide", ShowIfWanted)
    if type(LFGBrowseFrame.UpdateResults) == "function" then
        hooksecurefunc(LFGBrowseFrame, "UpdateResults", function() if board:IsShown() then ns.RefreshBoard() end end)
    end
    ShowIfWanted()
end

-- /draft board: show or hide the board (also a checkbox in the settings).
function ns.ToggleBoard()
    DraftPickDB.board = not ns.BoardEnabled()
    ShowIfWanted()
    if ns.RefreshSettings then ns.RefreshSettings() end
    ns.Print("the board is " .. (ns.BoardEnabled() and "on" or "off") .. ".")
end
