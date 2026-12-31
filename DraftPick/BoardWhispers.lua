-- Draft Pick: the whisper panel beside the board (DESIGN 13). One row per player who
-- whispered you while listed: name, why they fit or don't, and three buttons, each one
-- action for that one player: Inv (a fit), Reply (the tailored line, or "we filled up"
-- once you're full) and X (dismiss, no reply). Hover a row for their whisper and the reply.
local _, ns = ...

local ROWS, ROW_H, WIDTH = 8, 18, 340
local panel, rows = nil, {}

local function ClassColor(c)
    local col = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
    if col then return col.r, col.g, col.b end
    return 1, 1, 1
end

local function Button(row, text, x, w, onClick)
    local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    b:SetSize(w, ROW_H - 2)
    b:SetPoint("LEFT", row, "LEFT", x, 0)
    b:SetText(text)
    b:SetScript("OnClick", function() if row.w then onClick(row.w, row.j) end end)
    return b
end

local function Invite(w)
    ns.InviteName(w.name); w.status = "invited"; ns.RefreshWhispers()
end
local function Reply(w, j)
    ns.Whisper(w.name, ns.WhisperReply(w, j))
    w.status = j.reason == "full" and "full sent" or "replied"
    ns.RefreshWhispers()
end

local function Tip(row)
    if not row.w then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(row.w.name, ClassColor(row.w.class))
    if row.w.text then GameTooltip:AddLine("\"" .. row.w.text .. "\"", 1, 1, 1, true) end
    GameTooltip:AddLine(ns.WhisperReason(row.j), 0.8, 0.8, 0.8, true)
    if row.j.reason and row.j.reason ~= "blocked" then
        GameTooltip:AddLine("Reply sends: " .. ns.WhisperReply(row.w, row.j), 0.6, 0.8, 1, true)
    end
    GameTooltip:AddLine("Status: " .. row.w.status, 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

function ns.CreateWhisperPanel(board)
    panel = CreateFrame("Frame", "DraftPickWhispers", board, "BackdropTemplate")
    panel:SetSize(WIDTH, 34 + ROWS * ROW_H)
    panel:SetPoint("TOPLEFT", board, "TOPRIGHT", ns.SideGap and ns.SideGap() or 4, 0)
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    panel:SetBackdropColor(0.03, 0.03, 0.03, 1)
    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.title:SetPoint("TOPLEFT", 10, -9)
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, panel)
        row:SetSize(WIDTH - 16, ROW_H)
        row:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -28 - (i - 1) * ROW_H)
        row:EnableMouse(true)
        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.name:SetPoint("LEFT", 0, 0); row.name:SetWidth(84); row.name:SetJustifyH("LEFT")
        row.why = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.why:SetPoint("LEFT", 86, 0); row.why:SetWidth(112); row.why:SetJustifyH("LEFT")
        row.inv = Button(row, "Inv", 200, 34, Invite)
        row.reply = Button(row, "Reply", 236, 52, Reply)
        row.x = Button(row, "x", 290, 22, function(w) w.status = "dismissed"; ns.RefreshWhispers() end)
        row:SetScript("OnMouseUp", function(self, button) -- right-click: whisper, invite or reply; your lists (RowMenu.lua)
            local w, j = self.w, self.j
            if button ~= "RightButton" or not w then return end
            local reply = self.reply:IsShown()
            ns.ShowRowMenu({ name = w.name, off = j.reason == "blocked" or nil,
                invite = function() Invite(w) end,
                message = reply and function() Reply(w, j) end or nil, text = reply and ns.WhisperReply(w, j) or nil })
        end)
        row:SetScript("OnEnter", Tip)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        rows[i] = row
    end
    ns.DemoMark(panel, "BOTTOMRIGHT", "TOPRIGHT", -8, 2)
    panel:Hide()
end

function ns.RefreshWhispers()
    if not panel then return end
    ns.PruneWhispers()
    local list = ns.whispers
    if #list == 0 or not panel:GetParent():IsShown() then return panel:Hide() end
    local comp = ns.BuildComp()
    local pending = 0
    for i, row in ipairs(rows) do
        local w = list[i]
        row.w = w
        row:SetShown(w ~= nil)
        if w then
            local j = ns.JudgeWhisper(w, comp)
            row.j = j
            row.name:SetText(w.name:match("^[^-]+") or w.name)
            row.name:SetTextColor(ClassColor(j.class or w.class))
            local why = ns.WhisperReason(j)
            if w.status == "replied" and j.ideal then why = "now fits! " .. why end
            row.why:SetText(why)
            if j.ideal then row.why:SetTextColor(0.3, 1, 0.3)
            elseif j.reason == "blocked" then row.why:SetTextColor(1, 0.35, 0.35)
            else row.why:SetTextColor(0.8, 0.8, 0.8) end
            row.inv:SetShown(j.ideal and w.status ~= "invited")
            -- Reply: a tailored line for those who don't fit; once full, "we filled up" for
            -- anyone not yet told.
            local canReply = (j.reason == "full" and w.status ~= "full sent")
                or (j.reason and j.reason ~= "full" and j.reason ~= "blocked" and w.status == "new")
            row.reply:SetShown(canReply)
            row.reply:SetText(j.reason == "full" and "Full" or "Reply")
            if canReply or (j.ideal and w.status ~= "invited") then pending = pending + 1 end
        end
    end
    panel.title:SetText(("Whispers while listed (%d to answer)"):format(pending))
    panel:Show()
end
