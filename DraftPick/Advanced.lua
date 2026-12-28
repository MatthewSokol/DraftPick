-- Draft Pick: feature flags, on the Advanced settings page. Advanced features ship turned off:
-- each flag is a toggle (account-wide, off by default), and while it's off its feature
-- does nothing at all (no frames, scans or messages).
local _, ns = ...

ns.FEATURES = {
    { key = "blocks", text = "Favorites and block lists",
      tip = "Favorites (players you'd group with again) get a star and rank higher. Blocked characters and guilds are marked on the board and in the Group Finder, never proposed, and their whispers are flagged." },
    { key = "autoneed", text = "Auto Need for MS BiS",
      tip = "Rolls Need for you on items your dungeon wishlist has as MS BiS, 5 seconds after they drop (Stop cancels it; needs the drop window on). Not when a party member wants it more, and when the game warns that it would bind to you for good, you answer that yourself." },
    { key = "lookonly", text = "Look only",
      tip = "Adds Look only to the board's listing choices: see Draft Pick listings without being listed yourself, for looking ahead or testing. It goes back to Listed when you log out." },
    { key = "musthaves", text = "Must-haves",
      tip = "Tick what a dungeon needs (water, a disease cure, lockpicking...) under the Weights chart: players and groups who'd leave one uncovered drop to 0% or are hidden. Options below." },
}

local hooks = {} -- functions called when a flag changes: fn(key, on)

-- Instance goals started as an Advanced feature; they're on for everyone since 1.5.0.
function ns.Feature(key)
    if key == "goals" then return true end
    local f = DraftPickDB and DraftPickDB.features
    return type(f) == "table" and f[key] == true
end

-- Runs the hooks for a flag's current value (also when the demo tour swaps the settings).
function ns.RunFeatureHooks(key)
    for _, fn in ipairs(hooks) do fn(key, ns.Feature(key)) end
end

function ns.SetFeature(key, on)
    DraftPickDB.features = DraftPickDB.features or {}
    DraftPickDB.features[key] = on and true or nil
    ns.RunFeatureHooks(key)
    if ns.RefreshBoard then ns.RefreshBoard() end
end

-- fn(key, on) runs whenever a flag is turned on or off.
function ns.OnFeature(fn) hooks[#hooks + 1] = fn end

-- A command for a feature that's off says where to turn it on.
function ns.NeedFeature(key)
    if ns.Feature(key) then return true end
    for _, f in ipairs(ns.FEATURES) do
        if f.key == key then ns.Print(f.text .. " is off: turn it on in the settings' Advanced page (/draft advanced).") end
    end
    return false
end

local page, handle, checks = nil, nil, {}

function ns.CreateAdvancedPage()
    page = CreateFrame("Frame")
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Advanced")
    local note = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    note:SetWidth(560)
    note:SetJustifyH("LEFT")
    note:SetText("Extra features for players who want more control. Each is off until you turn it on here.")
    for i, f in ipairs(ns.FEATURES) do
        local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        cb:SetPoint("TOPLEFT", page, "TOPLEFT", 12, -64 - (i - 1) * 72)
        local label = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        label:SetText(f.text)
        local tip = page:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        tip:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -2)
        tip:SetWidth(520)
        tip:SetJustifyH("LEFT")
        tip:SetText(f.tip)
        cb:SetScript("OnClick", function(self) ns.SetFeature(f.key, self:GetChecked()) end)
        checks[f.key] = cb
    end
    local extra = ns.CreateMustsAdvanced and ns.CreateMustsAdvanced(page, -64 - #ns.FEATURES * 72 + 16)
    page:SetScript("OnShow", function()
        for key, cb in pairs(checks) do cb:SetChecked(ns.Feature(key)) end
        if extra then extra() end
    end)
    handle = ns.AddSettingsPage(page, "Advanced")
end

function ns.OpenAdvanced() ns.OpenSettingsPage(handle) end
