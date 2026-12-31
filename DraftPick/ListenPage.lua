-- Draft Pick: the "Listen to" settings page. A tick for each group addon Draft Pick can hear
-- (Listen.lua), then the ones waiting for their author's OK, with a link to ask for it.
local _, ns = ...

-- Addons that share groups on a hidden channel, with all rights reserved: nothing about them is
-- built until their author agrees. Listed so players who'd like it can say so.
ns.HEAR_ASK = {
    { name = "ForeverForge LFG Bulletin Board", url = "https://www.curseforge.com/wow/addons/foreverforge-lfg-bulletin-board" },
}

-- Addons can't open a browser: the link is shown for you to copy.
StaticPopupDialogs.DRAFTPICK_LINK = {
    text = "%s\n\nCopy this link (Ctrl+C) and open it in your browser.%s",
    button1 = CLOSE or "Close", hasEditBox = true, editBoxWidth = 320, timeout = 0, whileDead = true, hideOnEscape = true,
    OnShow = function(self, url)
        local box = self.EditBox or self.editBox
        box:SetText(url or "")
        box:HighlightText()
        box:SetFocus()
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
}
function ns.ShowLink(entry, ask)
    StaticPopup_Show("DRAFTPICK_LINK", entry.name, ask and " A short, friendly comment helps most." or "", entry.url)
end

local page, handle
local rows = {}

local function Refresh()
    for _, r in ipairs(rows) do
        r.check:SetChecked(ns.ListenChosen(r.src.key))
        r.status:SetText(ns.ListenStatus(r.src))
    end
end
ns.RefreshListenPage = Refresh

local function Text(font, anchor, y, text, x)
    local t = page:CreateFontString(nil, "ARTWORK", font)
    t:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x or 0, y)
    t:SetWidth(600)
    t:SetJustifyH("LEFT")
    t:SetText(text)
    return t
end

function ns.CreateListenPage()
    page = CreateFrame("Frame")
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Listen to other group addons")
    local last = Text("GameFontHighlightSmall", title, -8, "Some group addons share their players' groups on a hidden chat channel. While one is ticked, its groups "
        .. "show on your board too. Every row is marked with where it's from: Bz is Blizzard's Group Finder, DP is Draft Pick. |cffffffffYou don't need that addon installed|r, but they're worth a look: Get it shows an addon's page.\n\nDraft Pick only listens: it sends nothing there, and saves only how many messages it heard. "
        .. "Each tick uses one of your chat channels. It can take a few minutes before the first messages come in. Groups show on your board when they're for your dungeons.")
    for i, src in ipairs(ns.HEAR) do
        local check = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        check:SetPoint("TOPLEFT", last, "BOTTOMLEFT", i == 1 and -4 or 0, i == 1 and -12 or -14)
        local name = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        name:SetPoint("LEFT", check, "RIGHT", 2, 0)
        name:SetText(("%s (%s)%s"):format(src.name, src.mark, ns.HearInstalled(src) and " |cff888888installed|r" or ""))
        local get = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
        get:SetSize(60, 20)
        get:SetPoint("LEFT", name, "RIGHT", 8, 0)
        get:SetText("Get it")
        get:SetShown(not ns.HearInstalled(src))
        get:SetScript("OnClick", function() ns.ShowLink(src) end)
        local status = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        status:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
        check:SetScript("OnClick", function(self) ns.SetListening(src.key, self:GetChecked() and true or false); Refresh() end)
        rows[i], last = { src = src, check = check, status = status }, check
    end
    last = Text("GameFontNormal", last, -26, "Waiting for the author's OK", 4)
    last = Text("GameFontHighlightSmall", last, -6, "This one shares groups too, but all rights to it are reserved, so Draft Pick won't listen unless its author agrees. "
        .. "Would you like it? Tell the author on the addon's page.")
    for i, e in ipairs(ns.HEAR_ASK) do
        local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
        b:SetSize(130, 22)
        b:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, i == 1 and -10 or -6)
        b:SetText("+1 integration")
        b:SetScript("OnClick", function() ns.ShowLink(e, true) end)
        local name = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        name:SetPoint("LEFT", b, "RIGHT", 8, 0)
        name:SetText(e.name)
        last = b
    end
    local since = 0
    page:SetScript("OnShow", Refresh)
    page:SetScript("OnUpdate", function(_, dt) since = since + dt; if since > 1 then since = 0; Refresh() end end)
    handle = ns.AddSettingsPage(page, "Listen to")
end
function ns.OpenListenPage() ns.OpenSettingsPage(handle) end
