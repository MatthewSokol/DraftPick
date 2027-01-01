-- Draft Pick: the board. The solo players in the current Group Browser search, docked
-- beside the Group Finder. On top, Proposed: your top choice for each open slot, with Msg
-- next and Inv next (each click acts on one proposed player). Below, everyone else,
-- sorted by a column header (desirability by default). Hover a row for Blizzard's own
-- listing tooltip; click it to select it. Each row's Msg and Inv act on that player.
-- Three tabs: Form (solo players for your group), Join (solo only: groups you could join)
-- and Merge (in a group: groups whose members would fill your open seats). Join and Merge
-- rank group listings (Groups.lua); Msg whispers the leader; no Proposed section or Inv.
local _, ns = ...

local ROWS, ROW_H, WIDTH, TOP = 20, 18, 560, 100
local GAP = 44 -- clear of other addons' side buttons docked on the Group Finder's right edge
-- { header, x, width, sort key }
local COLS = { { "%", 8, 30, "desire" }, { "Name", 40, 108, "name" }, { "Lvl", 150, 30, "level" }, { "Zone", 182, 76, "zone" },
    { "Roles", 260, 46 }, { "Why", 308, 152 } }
local ROLE_TEXT = { TANK = "Tank", HEALER = "Healer", DAMAGER = "Damage" }
local ROLE_ATLAS = { tank = "groupfinder-icon-role-large-tank", healer = "groupfinder-icon-role-large-heal", dps = "groupfinder-icon-role-large-dps" }
local ROLE_KEYS = { "tank", "healer", "dps" }

-- Blizzard's own role icons (letters if an atlas is missing).
local function SetRoleIcons(row, s)
    local x = COLS[5][2]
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
local elsewhere = 0 -- listings left out by the dungeon selector (Dungeons.lua)
local why -- Join: hidden groups by reason ({ xp, seat })
local proposed, rest, heads = {}, {}, {}
local done = { msg = {}, inv = {} }
local CLASS_ICONS = "Interface\\TargetingFrame\\UI-Classes-Circles"
local STAR = ns.STAR -- a favorite (Blocks.lua)

-- "form", "join" (only while you're not in a group), "merge" (only while you are), "goals"
-- (instance goals) or "lists" (favorites and block lists), each of the last two only while its
-- feature is on.
local function InWindow() return ns.Embedded and ns.Embedded() or false end -- 2.0: the board fills the Group Finder's window (FinderWindow.lua)
function ns.BoardView()
    local v = DraftPickCharDB and DraftPickCharDB.view
    if v == "goals" and ns.Feature("goals") then return "goals" end
    if (v == "list" or v == "who") and InWindow() then return v end
    if v == "lists" and ns.Feature("blocks") then return "lists" end
    if v == "join" and not IsInGroup() then return "join" end
    if v == "merge" and IsInGroup() then return "merge" end
    return "form"
end
local TABS = { { "form", "Form" }, { "join", "Join" }, { "merge", "Merge" }, { "list", "List" }, { "who", "Who" }, { "goals", "Goals" }, { "lists", "Fav/Block" } }
local FLAG = { goals = "goals", lists = "blocks" } -- tabs shown only while their feature is on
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
    if type(id) ~= "number" then return end -- a Draft Pick listing: not in Blizzard's list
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
    row.blockTint = row:CreateTexture(nil, "BACKGROUND") -- a blocked player or group (Blocks.lua)
    row.blockTint:SetAllPoints()
    row.blockTint:SetColorTexture(0.8, 0.1, 0.1, 0.25)
    row.blockTint:Hide()
    row.favTint = row:CreateTexture(nil, "BACKGROUND") -- a favorite, or a group with one
    row.favTint:SetAllPoints()
    row.favTint:SetColorTexture(1, 0.82, 0, 0.12)
    row.favTint:Hide()
    row.classes = {} -- a group's members, as class icons in the Roles column
    for k = 1, 4 do
        local tex = row:CreateTexture(nil, "OVERLAY")
        tex:SetSize(11, 11) -- four fit the Roles column (46): at 13 the fourth ran into Why
        tex:SetPoint("LEFT", row, "LEFT", COLS[5][2] + (k - 1) * 11, 0)
        tex:SetTexture(CLASS_ICONS)
        tex:Hide()
        row.classes[k] = tex
    end
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        if not self.solo then return end
        if button ~= "RightButton" then
            ToggleSelected(self.solo.id)
            if selectedID == self.solo.id then ns.RequestGoals(self.solo.name) end -- one goals request (instance goals)
            return
        end
        -- Right-click: whisper, invite or message this player (a group: its leader; it can't be
        -- invited), and favorite or block them or the group's members (RowMenu.lua).
        local s, names = self.solo, nil
        if s.group then
            names = {}
            for _, m in ipairs(s.members or {}) do if m.name then names[#names + 1] = m.name end end
        end
        ns.ShowRowMenu({ name = ns.WhisperTarget(s), names = names, off = s.shunned and true or nil,
            text = ns.FillTemplate(s, ns.SearchInfo(s.id)),
            message = function() ns.Message(s); done.msg[s.id] = true end,
            invite = not s.group and function() ns.Invite(s); done.inv[s.id] = true end or nil })
    end)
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
            done[label == "Msg" and "msg" or "inv"][row.solo.id] = true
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
        return b
    end
    row.msg = Act("Msg", 464, ns.Message, function(s)
        local text = ns.FillTemplate(s, ns.SearchInfo(s.id))
        return (ns.MsgMode() == "edit" and "Open a whisper with: " or "Whisper: ") .. text
    end)
    row.inv = Act("Inv", 504, ns.Invite, function() return "Invite this player to your group." end)
    -- The Proposed header's buttons: each click acts on ONE proposed player, the next one
    -- not yet whispered (or invited). One click, one action: never several from one press.
    local function Next(label, x, w, kind, fn, verb)
        local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        b:SetSize(w, ROW_H - 2)
        b:SetPoint("LEFT", row, "LEFT", x, 0)
        b:SetText(label)
        b:SetNormalFontObject("GameFontHighlightSmall")
        local function Target()
            for _, p in ipairs(proposed) do if not done[kind][p.solo.id] then return p.solo end end
        end
        b:SetScript("OnClick", function(self)
            local s = Target()
            if not s then return end
            fn(s)
            done[kind][s.id] = true
            self:Disable()
            C_Timer.After(1.5, function() self:Enable() end)
        end)
        b:SetScript("OnEnter", function(self)
            local s = Target()
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(s and (verb .. " " .. (s.name or "the next proposed player") .. ". One player per click.")
                or "Every proposed player has had one.", 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        return b
    end
    row.msgAll = Next("Msg next", 430, 60, "msg", ns.Message, "Whisper your template to")
    row.invAll = Next("Inv next", 492, 50, "inv", ns.Invite, "Invite")
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.label:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.label:SetWidth(420)
    row.label:SetJustifyH("LEFT")
    row.line = row:CreateTexture(nil, "ARTWORK")
    row.line:SetColorTexture(1, 0.82, 0, 0.35)
    row.line:SetHeight(1)
    row.line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 1)
    row.line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 1)
    row:SetScript("OnEnter", function(self)
        if self.solo and ns.SearchInfo(self.solo.id) and LFGBrowseSearchEntryTooltip and LFGBrowseSearchEntryTooltip_UpdateAndShow then
            LFGBrowseSearchEntryTooltip_UpdateAndShow(LFGBrowseSearchEntryTooltip, self.solo.id)
            LFGBrowseSearchEntryTooltip:ClearAllPoints()
            LFGBrowseSearchEntryTooltip:SetPoint("TOPLEFT", self, "TOPRIGHT", 12, 0)
        end
        if self.solo and self.solo.group then ns.GroupTooltip(self, self.solo)
        elseif self.solo then ns.PlayerTooltip(self, self.solo) end
    end)
    row:SetScript("OnLeave", function()
        if LFGBrowseSearchEntryTooltip then LFGBrowseSearchEntryTooltip:Hide() end
        GameTooltip:Hide()
    end)
    row:Hide() -- shown only once Draw fills it (never empty rows with live buttons)
    return row
end

-- A row shows a player, the Proposed header or the line above everyone else.
local function ShowRow(row, kind, s, slotRole)
    row.solo = kind == "player" and s or nil
    row.sel:SetShown(row.solo ~= nil and s.id == selectedID)
    local player = kind == "player"
    for _, cell in ipairs(row.cells) do cell:SetShown(player) end
    for _, tex in pairs(row.roles) do if not player then tex:Hide() end end
    row.msg:SetShown(player); row.inv:SetShown(player and not s.group)
    local blocked = player and s.blocked ~= nil
    row.blockTint:SetShown(blocked)
    row.favTint:SetShown(player and not blocked and s.favorite ~= nil)
    local shunned = player and s.shunned
    row.msg:SetEnabled(not shunned); row.inv:SetEnabled(not shunned) -- blocked, at the bottom: nothing to send
    for k = 1, 4 do
        local m = player and s.group and s.members[k]
        local tc = m and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[m.class]
        if tc then row.classes[k]:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
        row.classes[k]:SetShown(tc ~= nil and tc ~= false)
    end
    local groups = ns.BoardView() ~= "form"
    -- Groups: the best group's own row has Msg, so the header has no buttons.
    row.msgAll:SetShown(kind == "header" and not groups); row.invAll:SetShown(kind == "header" and not groups)
    row.label:SetShown(not player); row.line:SetShown(not player)
    if kind == "header" then
        local view = ns.BoardView()
        if view == "join" then row.label:SetText("Best group to join")
        elseif view == "merge" then row.label:SetText("Best group to merge with")
        else row.label:SetText(("Proposed: your top pick for each open slot (%d)"):format(#proposed)) end
    elseif kind == "divider" then
        row.label:SetText("Everyone else")
    elseif player then
        local c = row.cells
        c[1]:SetText((s.desire or 0) .. "%")
        c[2]:SetText(ns.ListingMark(s) .. (s.favorite and STAR or "") .. (s.name or "?") .. (s.group and (" +" .. (s.size - 1)) or ""))
        c[2]:SetTextColor(ClassColor(s.class))
        c[3]:SetText(s.levelText or s.level)
        c[4]:SetText(s.zone or "-")
        if s.here then c[4]:SetTextColor(0.4, 1, 0.4) else c[4]:SetTextColor(0.7, 0.7, 0.7) end
        if s.group then
            c[5]:SetText("")
            for _, tex in pairs(row.roles) do tex:Hide() end
        else
            c[5]:SetText(row.iconRoles and "" or Roles(s))
            SetRoleIcons(row, s)
        end
        c[6]:SetText((slotRole and (ROLE_TEXT[slotRole] .. " pick: ") or "") .. (s.tags or ""))
    end
    row:SetShown(kind ~= nil)
end

local function Draw()
    if not board or not board:IsShown() then return end
    local here = 0
    for _, s in ipairs(list) do if s.here then here = here + 1 end end
    local pinned = #proposed > 0 and #proposed + 2 or 0
    local room = ROWS - pinned
    offset = math.max(0, math.min(offset, #rest - room))
    for i = 1, ROWS do
        local row = rows[i]
        if i == 1 and pinned > 0 then ShowRow(row, "header")
        elseif i <= #proposed + 1 and pinned > 0 then ShowRow(row, "player", proposed[i - 1].solo, proposed[i - 1].role)
        elseif i == pinned then ShowRow(row, "divider")
        else
            local s = rest[offset + i - pinned]
            ShowRow(row, s and "player" or nil, s)
        end
    end
    local view = ns.BoardView()
    local others = elsewhere > 0 and (" %d listed for other dungeons."):format(elsewhere) or ""
    others = others .. ns.ListsFooter(list) .. ns.ListingFooter()
    if view ~= "form" then
        local reason = why and ("%d too high for kill XP"):format(why.xp)
            .. ((why.must or 0) > 0 and (", %d missing a must-have"):format(why.must) or "")
            or "too many, or no seats for their roles"
        if why and why.seat > 0 then others = (" %d with no seat for your role, at the bottom."):format(why.seat) .. others end
        board.footer:SetText(("%s: %d groups, %d with someone %s, %d hidden (%s). Msg whispers the leader.%s")
            :format(view == "join" and "Join" or "Merge", #list, here, ns.DistanceLabel(), hidden, reason, others))
    else
        board.footer:SetText(("%d solo players, %d %s, %d hidden (too high for kill XP). Click a header to sort.%s")
            :format(#list, here, ns.DistanceLabel(), hidden, others))
    end
end

-- The list below Proposed, in the chosen column's order (clicking it again reverses it).
local function SortRest()
    local sort = DraftPickDB.sort or { key = "desire" }
    local fn = ns.SORTS[sort.key] or ns.SORTS.desire
    local taken = {}
    for _, p in ipairs(proposed) do taken[p.solo] = true end
    rest = {}
    for _, s in ipairs(list) do if not taken[s] then rest[#rest + 1] = s end end
    table.sort(rest, ns.ByPin(sort.reverse and function(a, b) return fn(b, a) end or fn))
    for _, col in ipairs(COLS) do
        local h = heads[col[4] or ""]
        if h then
            local on = col[4] == sort.key
            h.text:SetText(col[1] .. (on and (sort.reverse and " ^" or " v") or ""))
            if on then h.text:SetTextColor(1, 1, 1) else h.text:SetTextColor(1, 0.82, 0) end
        end
    end
end

local behind = false -- a refresh was skipped while the board was hidden
local function Refill()
    behind = false
    if ns.RefreshMustsSection then ns.RefreshMustsSection() end -- the dungeon or your group may have changed
    local view = ns.BoardView()
    local x = board.tabsOnTop and 48 or 6 -- tabs on top start clear of the round icon
    for _, t in ipairs(board.tabs or {}) do
        local usable = t.view == "form" or FLAG[t.view] ~= nil or (t.view == "join") ~= IsInGroup()
        if t.view == "list" or t.view == "who" then usable = true; t:SetShown(InWindow())
        else t:SetShown(not FLAG[t.view] or ns.Feature(FLAG[t.view])) end
        if t:IsShown() then -- side by side, with no gap where a feature's tab is hidden
            t:ClearAllPoints()
            if board.tabsOnTop then t:SetPoint("BOTTOMLEFT", board, "TOPLEFT", x, -2)
            else t:SetPoint("TOPLEFT", board, "BOTTOMLEFT", x, 2) end
            x = x + math.max(70, (t:GetWidth() or 0) + 4)
        end
        -- Blizzard's tab look; it's only cosmetic, so it may never stop the board drawing.
        pcall(function()
            if t.view == view then PanelTemplates_SelectTab(t) else PanelTemplates_DeselectTab(t) end
            if not usable and PanelTemplates_SetDisabledTabState then PanelTemplates_SetDisabledTabState(t) end
        end)
        -- An unusable tab stays clickable: the click says why (SetView), the tooltip too.
        t:SetEnabled(t.view ~= view)
        local text = t.Text or t:GetFontString()
        if text and not usable then text:SetTextColor(0.5, 0.5, 0.5) end
    end
    ns.ShowBoardGoals(board, view == "goals")
    ns.ShowBoardLists(board, view == "lists")
    if ns.ShowBoardList then ns.ShowBoardList(board, view == "list"); ns.ShowBoardWho(board, view == "who"); ns.RefreshBar() end
    if FLAG[view] or view == "list" or view == "who" then return end
    if view ~= "form" then
        local groups
        groups, elsewhere = ns.FilterByDungeon(ns.ReadAllGroups())
        why = nil
        if view == "join" then list, hidden, why = ns.RankGroups(groups)
        else list, hidden = ns.RankMerge(groups, ns.BuildComp()) end
        proposed = {} -- the one best group, above the line (never one with a blocked member kept at the bottom, or no seat for you)
        for _, g in ipairs(list) do if not g.shunned and g.fits then proposed = { { solo = g } }; break end end
        SortRest()
        if controls.Refresh then controls.Refresh() end
        ns.ShowCompStrip(false)
        return Draw()
    end
    ns.ShowCompStrip(true)
    local all
    all, elsewhere = ns.FilterByDungeon(ns.ReadAllSolo())
    local comp = ns.BuildComp()
    list, hidden = ns.Rank(all, comp)
    ns.CountPicks(comp, list)
    proposed = ns.Proposed(list, comp)
    SortRest()
    if controls.Refresh then controls.Refresh() end
    ns.RefreshCompStrip(comp)
    Draw()
    ns.RefreshWhispers()
end

-- Hidden, it only notes that it's behind: showing it ranks (OnShow), and so does BoardProposed. Ranking takes
-- about 30 to 45 ms while you're solo (the class search), and goals, zone and group changes all come through here.
function ns.RefreshBoard()
    if not board then return end
    if ns.ForgetGoalDungeon then ns.ForgetGoalDungeon() end -- the dungeon may have just been picked
    if ns.ForgetDungeons then ns.ForgetDungeons() end
    if board:IsShown() then return Refill() end
    behind = true
    if ns.PruneWhispers then ns.PruneWhispers() end -- who joins your group and leaves again doesn't come back
end

function ns.SetView(view)
    if FLAG[view] and not ns.NeedFeature(FLAG[view]) then return end
    if (view == "list" or view == "who") and not InWindow() then return end
    if view == "join" and IsInGroup() then return ns.Print("you're in a group: Join is for finding a group while you're solo (try Merge).") end
    if view == "merge" and not IsInGroup() then return ns.Print("you're solo: Merge is for groups (try Join).") end
    DraftPickCharDB = DraftPickCharDB or {}
    DraftPickCharDB.view = view
    if view == "form" or view == "join" or view == "merge" then DraftPickCharDB.lastRanking = view end
    offset = 0
    ns.RefreshBoard()
end

-- A page over the board's rows for a tab that isn't a ranking (Goals, Fav/Block): opaque, above
-- the rows, with a title (cover.title). Each tab makes its own, once.
local covers, lift = {}, 0 -- lift: the bar along the bottom of 2.0's window
function ns.BoardCover(parent, title)
    local cover = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    cover:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, -4)
    cover:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -4, 4 + lift)
    covers[#covers + 1] = cover
    cover:SetFrameLevel(parent:GetFrameLevel() + 30)
    local fill = cover:CreateTexture(nil, "BACKGROUND") -- solid: the tooltip background lets the board show through
    fill:SetAllPoints()
    fill:SetColorTexture(0.02, 0.02, 0.02, 1)
    cover:EnableMouse(true)
    cover.title = cover:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    cover.title:SetPoint("TOPLEFT", 44, -6) -- clear of the round icon
    cover.title:SetText(title)
    return cover
end

-- The Proposed picks shown on the Form tab (the whisper panel checks whisperers against them).
function ns.BoardProposed()
    if behind then Refill() end
    return proposed
end

function ns.BoardEnabled() return not DraftPickDB or DraftPickDB.board ~= false end

local drawnAt -- when showing it last ranked it
local function ShowIfWanted()
    if not board then return end
    local was, wants = board:IsShown(), ns.WindowWants and ns.WindowWants()
    if wants == nil then wants = ns.BoardEnabled() and LFGBrowseFrame and LFGBrowseFrame:IsVisible() end
    board:SetShown(wants)
    if not board:IsShown() then return end
    if (was or behind) and not (InWindow() and drawnAt == GetTime()) then ns.RefreshBoard() end -- else OnShow has just ranked it
    ns.StartListing()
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
    board:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    board:SetBackdropColor(0.03, 0.03, 0.03, 1) -- solid: the tooltip background let the world show through
    local title = board:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ns.AddIcon(board)
    title:SetPoint("TOPLEFT", board, "TOPLEFT", 50, -10)
    title:SetText("Draft Pick")
    local head = CreateFrame("Frame", nil, board)
    head:SetSize(WIDTH - 16, ROW_H)
    head:SetPoint("TOPLEFT", 8, -TOP + ROW_H)
    ns.CreateBoardControls(board, controls)
    ns.CreateCompStrip(board, -(TOP + ROWS * ROW_H + 6))
    for _, col in ipairs(COLS) do
        local text = Cell(head, col, "GameFontNormalSmall")
        text:SetText(col[1])
        if col[4] then -- click to sort by this column; again to reverse
            local h = CreateFrame("Button", nil, head)
            h:SetPoint("LEFT", head, "LEFT", col[2], 0)
            h:SetSize(col[3], ROW_H)
            h.text = text
            h:SetScript("OnClick", function()
                local sort = DraftPickDB.sort or { key = "desire" }
                DraftPickDB.sort = { key = col[4], reverse = sort.key == col[4] and not sort.reverse or false }
                SortRest(); Draw()
            end)
            heads[col[4]] = h
        end
    end
    ns.CreateRadar(board)
    local cog = CreateFrame("Button", nil, board)
    cog:SetSize(20, 20)
    cog:SetPoint("TOPRIGHT", board, "TOPRIGHT", -86, -8)
    board.cog = cog
    cog:SetNormalTexture(ns.COG)
    cog:SetHighlightTexture(ns.COG, "ADD")
    cog:SetScript("OnClick", function() ns.OpenSettings() end)
    cog:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Settings", 1, 1, 1)
        GameTooltip:AddLine("Draft Pick's settings (also /dp settings).", nil, nil, nil, true)
        GameTooltip:Show()
    end)
    cog:SetScript("OnLeave", function() GameTooltip:Hide() end)
    ns.CreateWhisperPanel(board)
    ns.DemoMark(board, "BOTTOMRIGHT", "TOPRIGHT", -12, 2) -- above the top edge, right of the tabs
    -- The tabs, on the board's top edge (also /draft form, /draft join, /draft merge).
    board.tabs = {}
    local TIPS = { form = "Rank solo players to fill your group's open seats.",
        join = "Rank groups you could join. Only while you're not in a group.",
        merge = "Rank groups whose members would fill your group's open seats. Only while you're in a group: greyed while you're solo.",
        list = "List yourself or your group in the Group Finder, or change your listing.",
        who = "Find players who are online, by name, level, class or zone, and invite them.",
        goals = "Where your dungeon goals come from, and your group's goals.",
        lists = "Your favorites and block lists, from Memberries or Draft Pick's own. Right-click a row on Form, Join or Merge to favorite or block that player." }
    for i, t in ipairs(TABS) do
        -- Blizzard's top-edge tab where the client has one; else its bottom tab, on the
        -- board's bottom edge (where that tab belongs).
        local b
        for _, tpl in ipairs({ "PanelTopTabButtonTemplate", "TabButtonTemplate" }) do
            local ok, made = pcall(CreateFrame, "Button", "DraftPickBoardTab" .. i, board, tpl)
            if ok and made then b = made; break end
        end
        if b then
            board.tabsOnTop = true
            b:SetPoint("BOTTOMLEFT", board, "TOPLEFT", 6 + (i - 1) * 70, -2)
        else
            b = CreateFrame("Button", "DraftPickBoardTab" .. i, board, "PanelTabButtonTemplate")
            b:SetPoint("TOPLEFT", board, "BOTTOMLEFT", 6 + (i - 1) * 70, 2)
        end
        b:SetText(t[2])
        if not pcall(PanelTemplates_TabResize, b, 4) then b:SetSize(64, 24) end
        b.view = t[1]
        b:SetScript("OnClick", function() ns.SetView(t[1]) end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(TIPS[t[1]], 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        board.tabs[i] = b
    end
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
    board:SetScript("OnShow", function() drawnAt = GetTime(); ns.RefreshBoard() end)
    LFGBrowseFrame:HookScript("OnShow", ShowIfWanted)
    LFGBrowseFrame:HookScript("OnHide", ShowIfWanted)
    if type(LFGBrowseFrame.UpdateResults) == "function" then
        hooksecurefunc(LFGBrowseFrame, "UpdateResults", function() if board:IsShown() then ns.RefreshBoard() end end)
    end
    if type(LFGBrowseFrame.UpdateButtonState) == "function" then
        hooksecurefunc(LFGBrowseFrame, "UpdateButtonState", FollowBrowser)
    end
    ShowIfWanted()
    if ns.EmbedBoard then ns.EmbedBoard(board, parent) end
end

-- In 2.0's window: room for its bar and close button, and it can't be dragged off. Docked: as in 1.x.
function ns.LayoutBoard(inWindow)
    lift = inWindow and ns.BAR_HEIGHT or 0 -- FinderBar.lua
    board:SetHeight(TOP + ROWS * ROW_H + ns.COMP_HEIGHT + 28 + lift)
    board.footer:SetPoint("BOTTOMLEFT", 12, 10 + lift)
    for _, cover in ipairs(covers) do cover:SetPoint("BOTTOMRIGHT", board, "BOTTOMRIGHT", -4, 4 + lift) end
    board.weights:SetPoint("TOPRIGHT", board, "TOPRIGHT", inWindow and -30 or -10, -8)
    board.cog:SetPoint("TOPRIGHT", board, "TOPRIGHT", inWindow and -104 or -86, -8)
    if inWindow then board:RegisterForDrag() else board:RegisterForDrag("LeftButton") end
end
function ns.DockBoard()
    local pos = DraftPickDB.boardPos
    board:ClearAllPoints()
    board:SetPoint("TOPLEFT", LFGParentFrame or LFGBrowseFrame, "TOPRIGHT", pos and pos[1] or GAP, pos and pos[2] or 0)
end

-- /dp with nothing after it: open the Group Finder's Browse tab with the board beside it
-- (the board turned on if it was off). If the game won't open it, say how.
function ns.OpenBoard()
    if not (LFGBrowseFrame and LFGBrowseFrame:IsVisible()) then
        if LFGParentFrame and not LFGParentFrame:IsShown() then
            if ToggleLFGParentFrame then ToggleLFGParentFrame() else ShowUIPanel(LFGParentFrame) end
        end
    end
    if not ns.BoardEnabled() then
        DraftPickDB.board = true
        if ns.RefreshSettings then ns.RefreshSettings() end
    end
    -- The Group Finder opens on the tab you last used; clicking its tabs from code breaks
    -- Blizzard's tab handler, so on another tab, say where the board is.
    C_Timer.After(0.1, function()
        if not board then ns.SetupBoard() end
        if not (board and board:IsShown()) then ShowIfWanted() end -- shown: it was ranked as it opened
        if not (board and board:IsShown()) then
            ns.Print("the board shows beside the Group Finder's Browse tab: click Browse.")
        end
    end)
end

-- /draft board: show or hide the board (also a checkbox in the settings).
function ns.ToggleBoard(arg)
    if ns.WindowWants and ns.WindowWants() ~= nil then return ns.Print("the board is the Group Finder's window now. /draft replace puts Blizzard's back, with the board beside it.") end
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
