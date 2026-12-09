-- Draft Pick: the desirability weights, as a radar chart (DESIGN 11). One axis per factor
-- (Desire.lua); drag a handle along its axis, or scroll over it, to set that weight from 0
-- to 100%. Opened with the board's Weights button; the board re-sorts when you let go.
local _, ns = ...

local R, SIZE = 78, 210
local DIRS = { level = { 0, 1 }, distance = { 1, 0 }, utility = { 0, -1 }, comp = { -1, 0 } }
local popup, canvas, handles, labels, poly, dragging = nil, nil, {}, {}, {}, nil

local function Line(r, g, b, a, w)
    local l = canvas:CreateLine(nil, "ARTWORK")
    l:SetColorTexture(r, g, b, a)
    l:SetThickness(w or 1)
    return l
end

local function Point(key, v) local d = DIRS[key]; return d[1] * R * v, d[2] * R * v end

local function Layout()
    local w = ns.Weights()
    for i, f in ipairs(ns.FACTORS) do
        local nxt = ns.FACTORS[i % #ns.FACTORS + 1]
        local x1, y1 = Point(f.key, w[f.key] / 100)
        local x2, y2 = Point(nxt.key, w[nxt.key] / 100)
        poly[i]:SetStartPoint("CENTER", canvas, x1, y1)
        poly[i]:SetEndPoint("CENTER", canvas, x2, y2)
        handles[f.key]:ClearAllPoints()
        handles[f.key]:SetPoint("CENTER", canvas, "CENTER", x1, y1)
        labels[f.key]:SetText(("%s %d%%"):format(f.text, w[f.key]))
    end
end

local function Drag()
    if not dragging then return end
    local scale = canvas:GetEffectiveScale()
    local cx, cy = canvas:GetCenter()
    local mx, my = GetCursorPosition()
    local d = DIRS[dragging]
    local along = ((mx / scale - cx) * d[1] + (my / scale - cy) * d[2]) / R
    ns.SetWeight(dragging, math.max(0, math.min(1, along)) * 100)
    Layout()
end

local function Create(board)
    popup = CreateFrame("Frame", "DraftPickWeights", board, "BackdropTemplate")
    popup:SetSize(SIZE + 40, SIZE + 70)
    popup:SetFrameStrata("DIALOG")
    popup:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    popup:SetBackdropColor(0, 0, 0, 0.95)
    popup:EnableMouse(true)
    popup:Hide()
    local title = popup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -10)
    title:SetText("Desirability weights")
    local close = CreateFrame("Button", nil, popup, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)

    canvas = CreateFrame("Frame", nil, popup)
    canvas:SetSize(SIZE, SIZE)
    canvas:SetPoint("TOP", 0, -30)
    for _, p in ipairs({ 0.25, 0.5, 0.75, 1 }) do -- rings
        for i, f in ipairs(ns.FACTORS) do
            local nxt = ns.FACTORS[i % #ns.FACTORS + 1]
            local l = Line(1, 1, 1, p == 1 and 0.35 or 0.12)
            l:SetStartPoint("CENTER", canvas, Point(f.key, p))
            l:SetEndPoint("CENTER", canvas, Point(nxt.key, p))
        end
    end
    for _, f in ipairs(ns.FACTORS) do -- axes and their labels
        local l = Line(1, 1, 1, 0.25)
        l:SetStartPoint("CENTER", canvas, 0, 0)
        l:SetEndPoint("CENTER", canvas, Point(f.key, 1))
        local x, y = Point(f.key, 1.2)
        labels[f.key] = canvas:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        labels[f.key]:SetPoint("CENTER", canvas, "CENTER", x, y)
    end
    for i = 1, #ns.FACTORS do poly[i] = Line(0.25, 0.75, 1, 0.9, 2) end
    for _, f in ipairs(ns.FACTORS) do
        local h = CreateFrame("Button", nil, canvas)
        h:SetSize(14, 14)
        h:SetFrameLevel(canvas:GetFrameLevel() + 5)
        local tex = h:CreateTexture(nil, "OVERLAY")
        tex:SetAllPoints()
        tex:SetTexture("Interface\\Buttons\\UI-RadioButton")
        tex:SetTexCoord(0.25, 0.5, 0, 1)
        h:SetScript("OnMouseDown", function() dragging = f.key end)
        h:SetScript("OnMouseUp", function() dragging = nil; ns.RefreshBoard() end)
        h:EnableMouseWheel(true)
        h:SetScript("OnMouseWheel", function(_, delta)
            ns.SetWeight(f.key, ns.Weights()[f.key] + 5 * delta)
            Layout(); ns.RefreshBoard()
        end)
        h:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(f.text, 1, 1, 1)
            GameTooltip:AddLine(f.tip, nil, nil, nil, true)
            GameTooltip:AddLine("Drag along the axis or scroll: 0 to 100%.", 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
        end)
        h:SetScript("OnLeave", function() GameTooltip:Hide() end)
        handles[f.key] = h
    end
    canvas:SetScript("OnUpdate", Drag)
    popup:SetScript("OnHide", function() if dragging then dragging = nil; ns.RefreshBoard() end end)

    local reset = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
    reset:SetSize(80, 20)
    reset:SetPoint("BOTTOM", 0, 10)
    reset:SetText("Defaults")
    reset:SetScript("OnClick", function() ns.ResetWeights(); Layout(); ns.RefreshBoard() end)
end

-- The Weights button at the board's top right, which opens the radar beside it.
function ns.CreateRadar(board)
    local b = CreateFrame("Button", nil, board, "UIPanelButtonTemplate")
    b:SetSize(70, 20)
    b:SetPoint("TOPRIGHT", board, "TOPRIGHT", -10, -8)
    b:SetText("Weights")
    b:SetScript("OnClick", function()
        if not popup then Create(board) end
        if popup:IsShown() then popup:Hide() return end
        popup:ClearAllPoints()
        popup:SetPoint("TOPLEFT", board, "TOPRIGHT", 4, 0)
        Layout()
        popup:Show()
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("How much level, distance, utility and group comp count toward each player's %.", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
