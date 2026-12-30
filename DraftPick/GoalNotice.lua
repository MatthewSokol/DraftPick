-- Draft Pick: the popup that says choosing goals has moved to Goal Getter, when that isn't installed, is turned off or
-- is too old (ns.GoalAdvice, GoalSources.lua). Once for each of those, after login, never over a fight, the tour or
-- another Draft Pick popup. A fresh install gets it in the Welcome popup instead (WhatsNew.lua).
local _, ns = ...

local popup
local function Create()
    local f = CreateFrame("Frame", "DraftPickGoalNotice", UIParent, "BackdropTemplate")
    f:SetSize(420, 220)
    f:SetPoint("CENTER", 0, 80)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    f:SetBackdropColor(0.03, 0.03, 0.03, 1)
    f:EnableMouse(true)
    ns.AddIcon(f, 48)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 50, -12)
    title:SetText("Goals have moved to Goal Getter")
    f.body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.body:SetPoint("TOPLEFT", 18, -46)
    f.body:SetWidth(384)
    f.body:SetJustifyH("LEFT")
    f.body:SetSpacing(3)
    local function Button(text, point, x, fn)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(150, 24)
        b:SetPoint(point, x, 14)
        b:SetText(text)
        b:SetScript("OnClick", fn)
        return b
    end
    Button("OK", "BOTTOMLEFT", 18, function() f:Hide() end)
    f.go = Button("", "BOTTOMRIGHT", -18, function()
        f:Hide()
        if f.state ~= "off" then return ns.OpenGoalsPage() end
        local enable = C_AddOns and C_AddOns.EnableAddOn or EnableAddOn
        enable("GoalGetter", UnitName("player"))
        ReloadUI()
    end)
    tinsert(UISpecialFrames, "DraftPickGoalNotice") -- Escape closes it
    -- Seen once closed; Alt+Z hiding the whole UI doesn't count.
    f:SetScript("OnHide", function() if UIParent:IsShown() then DraftPickDB.goalMoved = f.state end end)
    return f
end

local function Busy()
    return InCombatLockdown() or ns.IsDemo() or (DraftPickWhatsNew and DraftPickWhatsNew:IsShown())
        or (DraftPickListNotice and DraftPickListNotice:IsShown())
end
function ns.GoalNotice()
    local state, advice = ns.GoalAdvice()
    if not state or DraftPickDB.goalMoved == state then return end
    if ns.freshInstall then DraftPickDB.goalMoved = state; return end -- the Welcome popup says it
    if Busy() then return C_Timer.After(5, ns.GoalNotice) end
    popup = popup or Create()
    popup.state = state
    popup.body:SetText("Draft Pick no longer has a goals list to edit. Goal Getter, an addon of its own, does that now, "
        .. "and Draft Pick ranks groups by the goals you choose there.\n\n|cffff9933" .. advice .. "|r\n\n"
        .. "Until then Draft Pick uses its legacy goals: worked out by itself, plus what you saved before.")
    popup.go:SetText(state == "off" and "Turn on and reload" or "Goals settings")
    popup:SetHeight(46 + (popup.body:GetStringHeight() or 110) + 56)
    popup:Show()
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    C_Timer.After(8, ns.GoalNotice) -- after What's new, which waits 6
end)
