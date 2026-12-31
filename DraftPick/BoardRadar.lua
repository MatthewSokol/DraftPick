-- Draft Pick: the desirability weights, as a radar chart (DESIGN 11). One axis per factor
-- (Desire.lua), plus Fav/Block while favorites or blocks are set to Bump (Blocks.lua); drag a
-- handle along its axis, or scroll over it, to set that weight from 0 to 100%. Opened with
-- the board's Weights button; the board re-sorts when you let go.
local _, ns = ...

local R, SIZE, MAX = 78, 210, 6
local LISTS = { key = "lists", text = "Fav/Block", tip = "How far a favorite moves up (Bump up) or a blocked player down (Bump down): 1 desirability point per 2%. How each list shows: the Fav/Block tab." }
local popup, canvas, dragging = nil, nil, nil
local rings, axes, poly, handles, labels = {}, {}, {}, {}, {}

local function Factors()
    local list = {}
    for _, f in ipairs(ns.FACTORS) do list[#list + 1] = f end
    if ns.ListsWeighted() then list[#list + 1] = LISTS end
    return list
end

-- Axis i of n: the first straight up, the others clockwise.
local function Dir(i, n)
    local a = math.pi / 2 - 2 * math.pi * (i - 1) / n
    return math.cos(a), math.sin(a)
end
local function Point(i, n, v) local x, y = Dir(i, n); return x * R * v, y * R * v end

local function Line(r, g, b, a, w)
    local l = canvas:CreateLine(nil, "ARTWORK")
    l:SetColorTexture(r, g, b, a)
    l:SetThickness(w or 1)
    return l
end

local function Layout()
    local w, list, shares = ns.Weights(), Factors(), ns.WeightShares()
    local n = #list
    for r, p in ipairs({ 0.25, 0.5, 0.75, 1 }) do
        for i = 1, MAX do
            rings[r][i]:SetShown(i <= n)
            if i <= n then
                rings[r][i]:SetStartPoint("CENTER", canvas, Point(i, n, p))
                rings[r][i]:SetEndPoint("CENTER", canvas, Point(i % n + 1, n, p))
            end
        end
    end
    for i = 1, MAX do
        local f = list[i]
        for _, part in ipairs({ axes[i], poly[i], handles[i], labels[i] }) do part:SetShown(f ~= nil) end
        handles[i].factor = f
        if f then
            local x, y = Point(i, n, w[f.key] / 100)
            axes[i]:SetStartPoint("CENTER", canvas, 0, 0)
            axes[i]:SetEndPoint("CENTER", canvas, Point(i, n, 1))
            poly[i]:SetStartPoint("CENTER", canvas, x, y)
            poly[i]:SetEndPoint("CENTER", canvas, Point(i % n + 1, n, w[list[i % n + 1].key] / 100))
            handles[i]:ClearAllPoints()
            handles[i]:SetPoint("CENTER", canvas, "CENTER", x, y)
            labels[i]:ClearAllPoints()
            labels[i]:SetPoint("CENTER", canvas, "CENTER", Point(i, n, 1.2))
            if f.key == "lists" then labels[i]:SetText(("%s +/-%d"):format(f.text, math.floor(w.lists / 2 + 0.5)))
            else labels[i]:SetText(("%s %d%%"):format(f.text, shares[f.key])) end
        end
    end
end

-- Lists set to Bump or not: the Fav/Block axis comes or goes.
function ns.RefreshRadar()
    if not popup then return end
    popup:SetHeight(SIZE + 84 + (ns.Feature("musthaves") and ns.MUSTS_HEIGHT or 0))
    ns.RefreshMustsSection()
    if popup:IsShown() then Layout() end
end

local function Drag()
    if not dragging then return end
    local list, at = Factors(), nil
    for i, f in ipairs(list) do if f.key == dragging then at = i end end
    if not at then dragging = nil; return end
    local scale = canvas:GetEffectiveScale()
    local cx, cy = canvas:GetCenter()
    local mx, my = GetCursorPosition()
    local dx, dy = Dir(at, #list)
    local along = ((mx / scale - cx) * dx + (my / scale - cy) * dy) / R
    ns.SetWeight(dragging, math.max(0, math.min(1, along)) * 100)
    Layout()
end

local function Create(board)
    popup = CreateFrame("Frame", "DraftPickWeights", board, "BackdropTemplate")
    popup:SetSize(SIZE + 60, SIZE + 84 + (ns.Feature("musthaves") and ns.MUSTS_HEIGHT or 0))
    popup:SetFrameStrata("DIALOG")
    popup:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    popup:SetBackdropColor(0.03, 0.03, 0.03, 1)
    popup:EnableMouse(true)
    popup:Hide()
    local title = popup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -10)
    title:SetText("Desirability weights")
    ns.AddIcon(popup, 44)
    local sub = popup:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("TOP", popup, "TOP", 0, -30 - SIZE - 2) -- under the chart, then Default weights, then must-haves
    sub:SetText("Shares of each player's %: they add up to 100%.")
    local close = CreateFrame("Button", nil, popup, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)

    canvas = CreateFrame("Frame", nil, popup)
    canvas:SetSize(SIZE, SIZE)
    canvas:SetPoint("TOP", 0, -30)
    for r, p in ipairs({ 0.25, 0.5, 0.75, 1 }) do -- rings
        rings[r] = {}
        for i = 1, MAX do rings[r][i] = Line(1, 1, 1, p == 1 and 0.35 or 0.12) end
    end
    for i = 1, MAX do -- axes, the weights' outline, their labels and handles
        axes[i] = Line(1, 1, 1, 0.25)
        poly[i] = Line(0.25, 0.75, 1, 0.9, 2)
        labels[i] = canvas:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        local h = CreateFrame("Button", nil, canvas)
        h:SetSize(14, 14)
        h:SetFrameLevel(canvas:GetFrameLevel() + 5)
        local tex = h:CreateTexture(nil, "OVERLAY")
        tex:SetAllPoints()
        tex:SetTexture("Interface\\Buttons\\UI-RadioButton")
        tex:SetTexCoord(0.25, 0.5, 0, 1)
        h:SetScript("OnMouseDown", function(self) dragging = self.factor and self.factor.key end)
        h:SetScript("OnMouseUp", function() dragging = nil; ns.RefreshBoard() end)
        h:EnableMouseWheel(true)
        h:SetScript("OnMouseWheel", function(self, delta)
            if not self.factor then return end
            ns.SetWeight(self.factor.key, ns.Weights()[self.factor.key] + 5 * delta)
            Layout(); ns.RefreshBoard()
        end)
        h:SetScript("OnEnter", function(self)
            if not self.factor then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.factor.text, 1, 1, 1)
            GameTooltip:AddLine(self.factor.tip, nil, nil, nil, true)
            if self.factor.key == "lists" then
                GameTooltip:AddLine(("Moves favorites up and blocked players down by %d points."):format(math.floor(ns.Weights().lists / 2 + 0.5)), 1, 0.82, 0, true)
            else
                GameTooltip:AddLine(("Its share of each player's %%: %d%%. The shares always add up to 100%%; "
                    .. "pulling one out takes share from the others."):format(ns.WeightShares()[self.factor.key]), 1, 0.82, 0, true)
            end
            GameTooltip:AddLine("Drag along the axis or scroll.", 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
        end)
        h:SetScript("OnLeave", function() GameTooltip:Hide() end)
        handles[i] = h
    end
    canvas:SetScript("OnUpdate", Drag)
    popup:SetScript("OnHide", function() if dragging then dragging = nil; ns.RefreshBoard() end end)

    local reset = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
    reset:SetSize(110, 20)
    reset:SetPoint("TOP", sub, "BOTTOM", 0, -4)
    reset:SetText("Default weights")
    reset:SetScript("OnClick", function() ns.ResetWeights(); Layout(); ns.RefreshBoard() end)
    ns.CreateMustsSection(popup, reset)
end

-- The Weights button at the board's top right, which opens the radar beside it.
-- show: true opens the radar beside the board, false closes it (the demo tour's Weights step).
function ns.ShowWeights(show)
    local board = DraftPickBoard
    if not show then if popup then popup:Hide() end return end
    if not board then return end
    if not popup then Create(board); ns.DemoMark(popup, "BOTTOMLEFT", "TOPLEFT", 12, 2) end
    popup:ClearAllPoints()
    popup:SetPoint("TOPLEFT", board, "TOPRIGHT", ns.SideGap and ns.SideGap() or 4, 0)
    popup:Show()
    ns.RefreshRadar()
end

function ns.CreateRadar(board)
    local b = CreateFrame("Button", nil, board, "UIPanelButtonTemplate")
    b:SetSize(70, 20)
    b:SetPoint("TOPRIGHT", board, "TOPRIGHT", -10, -8)
    b:SetText("Weights")
    board.weights = b
    b:SetScript("OnClick", function() ns.ShowWeights(not (popup and popup:IsShown())) end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("How much level, distance, utility, loot and group makeup count toward each player's % "
            .. "(and favorites and blocks, while either is set to Bump on the Fav/Block tab)"
            .. (ns.Feature("musthaves") and ", and what the dungeon must have." or "."), 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
