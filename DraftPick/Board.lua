-- Draft Pick: the board. A compact, sorted list of the solo players in the current Group
-- Browser search, docked beside the Group Finder. Hover a row for Blizzard's own listing
-- tooltip; click it to select that listing in Blizzard's list. Each row's Msg and Inv
-- buttons whisper the template or invite: one click, one action (Actions.lua).
local _, ns = ...

local ROWS, ROW_H, WIDTH, TOP = 20, 18, 560, 78
local GAP = 44 -- clear of other addons' side buttons docked on the Group Finder's right edge
local COLS = { { "Name", 8, 112 }, { "Lvl", 122, 24 }, { "Zone", 148, 104 }, { "Roles", 254, 50 }, { "Why", 306, 154 } }
local ROLE_ATLAS = { tank = "groupfinder-icon-role-large-tank", healer = "groupfinder-icon-role-large-heal", dps = "groupfinder-icon-role-large-dps" }
local ROLE_KEYS = { "tank", "healer", "dps" }

-- Blizzard's own role icons (letters if an atlas is missing).
local function SetRoleIcons(row, s)
    local x = COLS[4][2]
    for _, k in ipairs(ROLE_KEYS) do
        local tex = row.roles[k]
        if s[k] then
            tex:ClearAllPoints()
            tex:SetPoint("LEFT", row, "LEFT", x, 0)
            tex:Show()
            x = x + 16
        else
            tex:Hide()
        end
    end
end
ns.ROLE_ATLAS = ROLE_ATLAS
local board, rows, list, offset, hidden = nil, {}, {}, 0, 0
local selectedID -- the selected listing; kept in step with Blizzard's own list
local controls = {}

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

-- Click a row to select it (and the same listing in Blizzard's list); click it again to clear.
local function ToggleSelected(id)
    if selectedID == id then
        selectedID = nil
        local sel = LFGBrowseFrame and LFGBrowseFrame.selectionBehavior
        if sel and sel.ClearSelections then sel:ClearSelections() end
    else
        selectedID = id
        SelectInBrowser(id)
    end
    for _, row in ipairs(rows) do row.sel:SetShown(row.solo ~= nil and row.solo.id == selectedID) end
end

-- Blizzard's selection changed (a click there, a new search): follow it.
local function FollowBrowser()
    local sel = LFGBrowseFrame and LFGBrowseFrame.selectionBehavior
    local data = sel and sel.HasSelection and sel:HasSelection() and sel:GetSelectedElementData()
    selectedID = type(data) == "table" and data[1] and data[1].resultID or nil
    for _, row in ipairs(rows) do row.sel:SetShown(row.solo ~= nil and row.solo.id == selectedID) end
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
    row:SetPoint("TOPLEFT", board, "TOPLEFT", 8, -TOP - (i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.cells = {}
    for c, col in ipairs(COLS) do row.cells[c] = Cell(row, col) end
    row.roles = {}
    for _, k in ipairs(ROLE_KEYS) do
        local tex = row:CreateTexture(nil, "OVERLAY")
        tex:SetSize(14, 14)
        if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ROLE_ATLAS[k]) then
            tex:SetAtlas(ROLE_ATLAS[k])
            row.iconRoles = true
        end -- no atlas: the letters in the Roles cell stay
        row.roles[k] = tex
    end
    row.sel = row:CreateTexture(nil, "BACKGROUND")
    row.sel:SetAllPoints()
    row.sel:SetColorTexture(0.25, 0.55, 1, 0.3)
    row.sel:Hide()
    row:SetScript("OnClick", function(self) if self.solo then ToggleSelected(self.solo.id) end end)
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
    Act("Msg", 464, ns.Message, function(s)
        local text = ns.FillTemplate(s, C_LFGList.GetSearchResultInfo(s.id))
        return (ns.MsgMode() == "edit" and "Open a whisper with: " or "Whisper: ") .. text
    end)
    Act("Inv", 504, ns.Invite, function() return "Invite this player to your group." end)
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
    for _, s in ipairs(list) do if s.here then here = here + 1 end end
    offset = math.max(0, math.min(offset, #list - ROWS))
    for i = 1, ROWS do
        local row, s = rows[i], list[offset + i]
        row.solo = s
        row.sel:SetShown(s ~= nil and s.id == selectedID)
        if s then
            local c = row.cells
            c[1]:SetText(s.name or "?"); c[1]:SetTextColor(ClassColor(s.class))
            c[2]:SetText(s.level)
            c[3]:SetText(s.zone or "-")
            if s.here then c[3]:SetTextColor(0.4, 1, 0.4) else c[3]:SetTextColor(0.7, 0.7, 0.7) end
            c[4]:SetText(row.iconRoles and "" or Roles(s))
            SetRoleIcons(row, s)
            c[5]:SetText(s.tags or "")
            row:Show()
        else
            row:Hide()
        end
    end
    board.footer:SetText(("%d solo players, %d in your zone, %d hidden (too high for kill XP). Msg whispers, Inv invites.")
        :format(#list, here, hidden))
end

function ns.RefreshBoard()
    if not board then return end
    local all = ns.ReadAllSolo()
    local comp = ns.BuildComp()
    list, hidden = ns.Rank(all, comp)
    ns.CountPicks(comp, list)
    if controls.Refresh then controls.Refresh() end
    ns.RefreshCompStrip(comp)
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
    board:SetSize(WIDTH, TOP + ROWS * ROW_H + ns.COMP_HEIGHT + 28)
    local pos = DraftPickDB.boardPos
    board:SetPoint("TOPLEFT", parent, "TOPRIGHT", pos and pos[1] or GAP, pos and pos[2] or 0)
    board:SetFrameLevel(parent:GetFrameLevel() + 40) -- above anything else docked beside the Group Finder
    board:SetToplevel(true)
    -- Drag the board by its top edge; the spot is saved (relative to the Group Finder).
    board:SetMovable(true)
    board:EnableMouse(true)
    board:RegisterForDrag("LeftButton")
    board:SetScript("OnDragStart", board.StartMoving)
    board:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = self:GetLeft() - parent:GetRight(), self:GetTop() - parent:GetTop()
        DraftPickDB.boardPos = { x, y }
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", parent, "TOPRIGHT", x, y)
    end)
    board:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    board:SetBackdropColor(0, 0, 0, 0.9)
    local title = board:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("Draft Pick")
    local head = CreateFrame("Frame", nil, board)
    head:SetSize(WIDTH - 16, ROW_H)
    head:SetPoint("TOPLEFT", 8, -TOP + ROW_H)
    ns.CreateBoardControls(board, controls)
    ns.CreateCompStrip(board, -(TOP + ROWS * ROW_H + 6))
    for _, col in ipairs(COLS) do Cell(head, col, "GameFontNormalSmall"):SetText(col[1]) end
    for i = 1, ROWS do rows[i] = MakeRow(i) end
    board.footer = board:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    board.footer:SetPoint("BOTTOMLEFT", 12, 10)
    board.footer:SetWidth(WIDTH - 24)
    board.footer:SetJustifyH("LEFT")
    board:EnableMouseWheel(true)
    board:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta * 3; Draw() end)
    board:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    board:RegisterEvent("GROUP_ROSTER_UPDATE") -- someone joined or left: re-rank
    board:SetScript("OnEvent", function() ns.RefreshBoard() end)
    board:SetScript("OnShow", function() ns.RefreshBoard() end)
    LFGBrowseFrame:HookScript("OnShow", ShowIfWanted)
    LFGBrowseFrame:HookScript("OnHide", ShowIfWanted)
    if type(LFGBrowseFrame.UpdateResults) == "function" then
        hooksecurefunc(LFGBrowseFrame, "UpdateResults", function() if board:IsShown() then ns.RefreshBoard() end end)
    end
    if type(LFGBrowseFrame.UpdateButtonState) == "function" then
        hooksecurefunc(LFGBrowseFrame, "UpdateButtonState", FollowBrowser)
    end
    ShowIfWanted()
end

-- /draft board: show or hide the board (also a checkbox in the settings).
function ns.ToggleBoard(arg)
    if arg == "reset" then
        DraftPickDB.boardPos = nil
        if board then
            board:ClearAllPoints()
            board:SetPoint("TOPLEFT", LFGParentFrame or LFGBrowseFrame, "TOPRIGHT", GAP, 0)
        end
        return ns.Print("the board is back beside the Group Finder.")
    end
    DraftPickDB.board = not ns.BoardEnabled()
    ShowIfWanted()
    if ns.RefreshSettings then ns.RefreshSettings() end
    ns.Print("the board is " .. (ns.BoardEnabled() and "on" or "off") .. ".")
end
