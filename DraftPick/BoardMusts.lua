-- Draft Pick: the must-haves section under the Weights radar (DESIGN 20), and its two
-- options on the Advanced page (the penalty, auto-fill from the dungeon's mechanics). Only
-- while the "musthaves" flag is on. A must-have you or your group cover is grayed out.
local _, ns = ...

ns.MUSTS_HEIGHT = 176
local ROW, COL = 20, 128
local section, checks, hideCheck, title = nil, {}, nil, nil

local function Tip(owner, head, body, extra)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(head, 1, 1, 1)
    GameTooltip:AddLine(body, nil, nil, nil, true)
    if extra then GameTooltip:AddLine(extra, 1, 0.82, 0, true) end
    GameTooltip:Show()
end

local function Check(parent, x, y, text)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(20, 20)
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb.label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 1, 0)
    cb.label:SetText(text)
    cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return cb
end

function ns.CreateMustsSection(popup, canvas)
    section = CreateFrame("Frame", nil, popup)
    section:SetSize(2 * COL, ns.MUSTS_HEIGHT - 10)
    section:SetPoint("TOP", canvas, "BOTTOM", 0, -2)
    title = section:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("TOPLEFT", 0, 0)
    for i, m in ipairs(ns.MUSTS) do
        local cb = Check(section, ((i - 1) % 2) * COL, -14 - math.floor((i - 1) / 2) * ROW, m.text)
        cb:SetScript("OnClick", function(self)
            ns.SetMustHave(m.key, self:GetChecked())
            ns.RefreshMustsSection(); ns.RefreshBoard()
        end)
        cb:SetScript("OnEnter", function(self)
            local by = ns.MustCoveredBy(m.key, ns.ReadParty())
            local extra = by and ("Covered by " .. by .. ", so it's grayed out.") or nil
            if ns.MustMechanics()[m.key] then
                extra = (extra and extra .. "\n" or "") .. "This dungeon needs it (Advanced: auto-fill)."
            end
            Tip(self, m.text, m.tip, extra)
        end)
        cb:SetMotionScriptsWhileDisabled(true)
        checks[m.key] = cb
    end
    hideCheck = Check(section, 0, -14 - math.ceil(#ns.MUSTS / 2) * ROW - 4, "Hide who'd leave one uncovered")
    hideCheck:SetScript("OnClick", function(self) ns.SetMustHide(self:GetChecked()); ns.RefreshBoard() end)
    local reset = CreateFrame("Button", nil, section, "UIPanelButtonTemplate")
    reset:SetSize(130, 20)
    reset:SetPoint("TOP", section, "TOP", 0, -14 - math.ceil(#ns.MUSTS / 2) * ROW - 30)
    reset:SetText("Default must-haves")
    reset:SetScript("OnClick", function()
        ns.ResetMustHaves(); ns.RefreshMustsSection(); ns.RefreshBoard()
    end)
    reset:SetScript("OnEnter", function(self)
        Tip(self, "Default must-haves", "Clears your ticks for this dungeon: back to none, or to the dungeon's mechanics "
            .. "while auto-fill is on (Advanced). The hide option and the weights stay as they are.")
    end)
    reset:SetScript("OnLeave", function() GameTooltip:Hide() end)
    hideCheck:SetScript("OnEnter", function(self)
        Tip(self, "Hide them", "Off: players and groups who'd leave a must-have uncovered (no seat left for anyone who covers it) "
            .. "drop to 0% and say what's missing in the Why column. On: they're hidden, and the footer counts them.")
    end)
    ns.RefreshMustsSection()
end

function ns.RefreshMustsSection()
    if not section then return end
    local on = ns.Feature("musthaves")
    section:SetShown(on)
    if not on then return end
    local d = ns.SearchedDungeon and ns.SearchedDungeon()
    title:SetText("Must-haves" .. (d and (" for " .. d) or "") .. ":")
    local musts, party = ns.MustHaves(), ns.ReadParty()
    for key, cb in pairs(checks) do
        local by = ns.MustCoveredBy(key, party)
        cb:SetChecked(musts[key] and true or false)
        cb:SetEnabled(not by)
        if by then cb.label:SetTextColor(0.5, 0.5, 0.5) else cb.label:SetTextColor(1, 1, 1) end
    end
    hideCheck:SetChecked(ns.MustHide())
end

-- The Advanced page's options for must-haves, under its flags. Returns the page's refresh.
function ns.CreateMustsAdvanced(page, y)
    local slider = CreateFrame("Slider", "DraftPickMustPenalty", page, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", page, "TOPLEFT", 48, y - 12)
    slider:SetWidth(220)
    slider:SetMinMaxValues(0, 100)
    slider:SetValueStep(10)
    slider:SetObeyStepOnDrag(true)
    local text, low, high = _G.DraftPickMustPenaltyText, _G.DraftPickMustPenaltyLow, _G.DraftPickMustPenaltyHigh
    if low then low:SetText("0%") end
    if high then high:SetText("100%") end
    local function Label(v)
        if text then text:SetText(("Missing a must-have: %d%% off (%s)"):format(v, v == 100 and "down to 0%" or "less of their %")) end
    end
    slider:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v + 0.5)
        Label(v)
        if math.floor(ns.MustPenalty() * 100 + 0.5) ~= v then ns.SetMustPenalty(v / 100); ns.RefreshBoard() end
    end)
    local auto = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    auto:SetPoint("TOPLEFT", page, "TOPLEFT", 40, y - 44)
    local autoLabel = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    autoLabel:SetPoint("LEFT", auto, "RIGHT", 4, 0)
    autoLabel:SetText("Fill must-haves from the dungeon's mechanics (a dungeon you haven't set yet)")
    auto:SetScript("OnClick", function(self) ns.SetMustAutoFill(self:GetChecked()); ns.RefreshRadar(); ns.RefreshBoard() end)
    local function Refresh()
        local on = ns.Feature("musthaves")
        slider:SetShown(on); auto:SetShown(on); autoLabel:SetShown(on)
        slider:SetValue(math.floor(ns.MustPenalty() * 100 + 0.5))
        Label(math.floor(ns.MustPenalty() * 100 + 0.5))
        auto:SetChecked(ns.MustAutoFill())
    end
    ns.OnFeature(function(key) if key == "musthaves" then Refresh() end end)
    return Refresh
end

ns.OnFeature(function(key) if key == "musthaves" and ns.RefreshRadar then ns.RefreshRadar() end end)
