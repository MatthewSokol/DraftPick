-- Draft Pick: feature flags, on the Advanced settings page. Advanced features ship turned off:
-- each flag is a toggle (account-wide, off by default), and while it's off its feature
-- does nothing at all (no frames, scans or messages).
local _, ns = ...

ns.FEATURES = {
    { key = "blocks", text = "Favorites and block lists",
      tip = "Favorites (players you'd group with again) get a star and rank higher. Blocked characters and guilds are marked on the board and in the Group Finder, never proposed, and their whispers are flagged." },
    { key = "autoneed", text = "Minimum tier to auto roll Need",
      choices = function() return ns.AUTO_NEED_CHOICES end, cur = function() return ns.AutoNeedTier() end, set = function(v) ns.SetAutoNeedTier(v) end,
      tip = "Rolls Need for you on wishlist items of this tier or better, 5 seconds after they drop (Stop cancels it; needs the drop window on). Not when a party member's Draft Pick wants it more. If the game asks to confirm a bind, you answer." },
    { key = "autogreed", text = "Auto roll Greed on Don't care and below",
      tip = "Rolls Greed for you on items that are Don't care, Have/had it or Can't equip, with the same 5 seconds and Stop. If the game asks to confirm a bind, you answer." },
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

local page, handle, checks, drops = nil, nil, {}, {}
local STEP = 60 -- a feature's height on the page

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
        local y = -64 - (i - 1) * STEP
        local label = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        label:SetPoint("TOPLEFT", page, "TOPLEFT", 48, y - 9)
        label:SetText(f.text)
        if f.choices then -- one of several: a dropdown after its name
            local function Show() for _, c in ipairs(f.choices()) do if c.value == f.cur() then UIDropDownMenu_SetText(drops[f.key].frame, c.text) end end end
            local d = ns.ChoiceDropDown("DraftPickAdvanced" .. i, page, 120, f.choices, f.cur, f.set, Show)
            d:SetPoint("LEFT", label, "RIGHT", -8, -2)
            drops[f.key] = { frame = d, show = Show }
        else
            local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
            cb:SetPoint("TOPLEFT", page, "TOPLEFT", 12, y)
            cb:SetScript("OnClick", function(self) ns.SetFeature(f.key, self:GetChecked()) end)
            checks[f.key] = cb
        end
        local tip = page:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        tip:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -2)
        tip:SetWidth(520)
        tip:SetJustifyH("LEFT")
        tip:SetText(f.tip)
    end
    local extra = ns.CreateMustsAdvanced and ns.CreateMustsAdvanced(page, -64 - #ns.FEATURES * STEP + 4)
    page:SetScript("OnShow", function()
        for key, cb in pairs(checks) do cb:SetChecked(ns.Feature(key)) end
        for _, d in pairs(drops) do d.show() end
        if extra then extra() end
    end)
    handle = ns.AddSettingsPage(page, "Advanced")
end

function ns.OpenAdvanced() ns.OpenSettingsPage(handle) end
