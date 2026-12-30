-- Draft Pick: settings panel in Blizzard's Options window. Chat logging is a dropdown (ui.md 1, 2, 5).
local _, ns = ...

local panel, category, logDropDown, hideDropDown
local HIDE_CHOICES = {
    { value = "show", text = "Show in chat", tip = "They show in chat as usual, and in the board's whisper panel." },
    { value = "hide", text = "Only in the whisper panel", tip = "Hidden from your chat window (nothing is sent to them); they still show in the board's whisper panel, where you can reply or dismiss. Friends, guildmates and your group always show." },
}

-- A dropdown of choices() = { { value, text, tip }, ... }, ticked at cur(); picking calls set(value).
-- multi: tick several. cur(value) says whether one is ticked, set(value) flips it, and the list
-- stays open, except on value 0 (all), which has no tick.
function ns.ChoiceDropDown(name, parent, width, choices, cur, set, refresh, multi)
    local dd = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate")
    UIDropDownMenu_SetWidth(dd, width)
    UIDropDownMenu_Initialize(dd, function(_, level)
        for _, c in ipairs(choices()) do
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.arg1, info.checked = c.text, c.value, cur() == c.value
            info.tooltipTitle, info.tooltipText, info.tooltipOnButton, info.disabled = c.text, c.tip, true, c.disabled
            info.func = function(_, v)
                set(v)
                if not (multi and v ~= 0) then CloseDropDownMenus() end
                if refresh then refresh() end
            end
            if multi then
                info.checked = cur(c.value)
                info.isNotRadio, info.keepShownOnClick, info.notCheckable = true, c.value ~= 0, c.value == 0
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    return dd
end

local LOG_CHOICES = {
    { value = "off", text = "Off", tip = "Only results, warnings and replies to your commands." },
    { value = "basic", text = "Basic", tip = "Also routine lines: what Draft Pick just did." },
    { value = "verbose", text = "Verbose", tip = "Also detail for chasing problems (developer builds)." },
}

local function LogChoices()
    local list = {}
    for _, c in ipairs(LOG_CHOICES) do
        if c.value ~= "verbose" or ns.VerboseOffered() then list[#list + 1] = c end
    end
    return list
end

local lootButton
local boardCheck, dpCheck, levelCheck, templateBox, msgDropDown, xpDropDown

local MSG_CHOICES = {
    { value = "send", text = "Sends the template", tip = "One click whispers the filled-in template to that player." },
    { value = "edit", text = "Opens the whisper box", tip = "One click opens a whisper to that player with the template in it, for you to edit and send." },
}

-- /draft template <text> and the settings box. An empty text restores the default.
function ns.SetTemplate(text)
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    DraftPickDB.template = (text ~= "" and text ~= ns.DEFAULT_TEMPLATE) and text or nil
    ns.RefreshSettings()
    ns.Print("Msg template: " .. ns.Template())
end

function ns.RefreshSettings()
    if lootButton then lootButton:SetText(ns.LootButtonText()) end
    if boardCheck then boardCheck:SetChecked(ns.BoardEnabled()) end
    if dpCheck then dpCheck:SetChecked(ns.ShortcutOn()) end
    if levelCheck then levelCheck:SetChecked(ns.OnlyMyLevel()) end
    if templateBox and not templateBox:HasFocus() then templateBox:SetText(ns.Template()) end
    if hideDropDown then UIDropDownMenu_SetText(hideDropDown, HIDE_CHOICES[ns.HideOthers() and 2 or 1].text) end
    if xpDropDown then
        for _, c in ipairs(ns.XP_FILTERS) do
            if c.value == ns.XPFilter() then UIDropDownMenu_SetText(xpDropDown, c.text) end
        end
    end
    if msgDropDown then
        for _, c in ipairs(MSG_CHOICES) do
            if c.value == ns.MsgMode() then UIDropDownMenu_SetText(msgDropDown, c.text) end
        end
    end
    if not logDropDown then return end
    for _, c in ipairs(LOG_CHOICES) do
        if c.value == ns.ChatLevel() then UIDropDownMenu_SetText(logDropDown, c.text) end
    end
end

function ns.CreateSettings()
    panel = CreateFrame("Frame")
    panel.name = "Draft Pick"
    ns.DemoMark(panel, "TOPRIGHT", "TOPRIGHT", -16, -16)

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Draft Pick")

    local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -24)
    label:SetText("Chat logging")

    logDropDown = ns.ChoiceDropDown("DraftPickLogDropDown", panel, 140, LogChoices,
        ns.ChatLevel, ns.SetChatLevel, ns.RefreshSettings)
    logDropDown:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -16, -4)
    lootButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    lootButton:SetSize(170, 22)
    lootButton:SetPoint("LEFT", logDropDown, "RIGHT", 40, 2)
    lootButton:SetScript("OnClick", ns.OpenLootPage)
    boardCheck = CreateFrame("CheckButton", "DraftPickBoardCheck", panel, "UICheckButtonTemplate")
    boardCheck:SetPoint("TOPLEFT", logDropDown, "BOTTOMLEFT", 16, -16)
    local boardLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    boardLabel:SetPoint("LEFT", boardCheck, "RIGHT", 4, 0)
    boardLabel:SetText("Show the Draft Pick board beside the Group Finder")
    boardCheck:SetScript("OnClick", function(self)
        DraftPickDB.board = self:GetChecked() and true or false
        if ns.UpdateBoardShown then ns.UpdateBoardShown() end
    end)
    dpCheck = CreateFrame("CheckButton", "DraftPickDpCheck", panel, "UICheckButtonTemplate")
    dpCheck:SetPoint("TOPLEFT", boardCheck, "BOTTOMLEFT", 0, -4)
    local dpLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    dpLabel:SetPoint("LEFT", dpCheck, "RIGHT", 4, 0)
    dpLabel:SetText("/dp shortcut for /draft (skipped if another addon owns /dp)")
    dpCheck:SetScript("OnClick", function(self) ns.SetShortcut(self:GetChecked()) end)
    levelCheck = CreateFrame("CheckButton", "DraftPickLevelCheck", panel, "UICheckButtonTemplate")
    levelCheck:SetPoint("TOPLEFT", dpCheck, "BOTTOMLEFT", 0, -4)
    local levelLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    levelLabel:SetPoint("LEFT", levelCheck, "RIGHT", 4, 0)
    levelLabel:SetText("Dungeon lists: only dungeons for my level (none all gray, none over 2 levels above me)")
    levelCheck:SetScript("OnClick", function(self) ns.SetOnlyMyLevel(self:GetChecked()) end)
    -- The Msg button's message, and whether it sends at once or opens the whisper box.
    local tLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    tLabel:SetPoint("TOPLEFT", levelCheck, "BOTTOMLEFT", 0, -16)
    tLabel:SetText("Msg button template: {name}, {need}, {class}, {level} and {dungeon} are filled in. Enter saves it.")
    templateBox = CreateFrame("EditBox", "DraftPickTemplateBox", panel, "InputBoxTemplate")
    templateBox:SetSize(520, 20)
    templateBox:SetPoint("TOPLEFT", tLabel, "BOTTOMLEFT", 6, -6)
    templateBox:SetAutoFocus(false)
    templateBox:SetMaxLetters(255)
    templateBox:SetScript("OnEnterPressed", function(self)
        ns.SetTemplate(self:GetText())
        self:ClearFocus()
    end)
    templateBox:SetScript("OnEscapePressed", function(self) self:ClearFocus(); ns.RefreshSettings() end)
    -- Filled when it shows (an edit box given its text while hidden can show up empty).
    templateBox:SetScript("OnShow", function(self)
        if not self:HasFocus() then self:SetText(ns.Template()); self:SetCursorPosition(0) end
    end)

    local mLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    mLabel:SetPoint("TOPLEFT", templateBox, "BOTTOMLEFT", -6, -16)
    mLabel:SetText("Msg button")
    msgDropDown = ns.ChoiceDropDown("DraftPickMsgDropDown", panel, 220, function() return MSG_CHOICES end,
        ns.MsgMode, function(v) DraftPickDB.msgMode = v end, ns.RefreshSettings)
    msgDropDown:SetPoint("TOPLEFT", mLabel, "BOTTOMLEFT", -16, -4)

    local xLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    xLabel:SetPoint("TOPLEFT", msgDropDown, "BOTTOMLEFT", 16, -16)
    xLabel:SetText("Hide players too high for kill XP (uses the dungeon's suggested levels)")
    xpDropDown = ns.ChoiceDropDown("DraftPickXPDropDown", panel, 160, function() return ns.XP_FILTERS end,
        ns.XPFilter, function(v) DraftPickDB.xpFilter = v; if ns.RefreshBoard then ns.RefreshBoard() end end, ns.RefreshSettings)
    xpDropDown:SetPoint("TOPLEFT", xLabel, "BOTTOMLEFT", -16, -4)

    local hLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    hLabel:SetPoint("TOPLEFT", xpDropDown, "BOTTOMLEFT", 16, -16)
    hLabel:SetText("While listed, whispers from players who don't fit your group")
    hideDropDown = ns.ChoiceDropDown("DraftPickHideDropDown", panel, 220, function() return HIDE_CHOICES end,
        function() return ns.HideOthers() and "hide" or "show" end,
        function(v) DraftPickDB.hideWhispers = (v == "hide") or nil end, ns.RefreshSettings)
    hideDropDown:SetPoint("TOPLEFT", hLabel, "BOTTOMLEFT", -16, -4)
    panel:SetScript("OnShow", ns.RefreshSettings)
    panel:Hide() -- a new frame starts shown: its OnShow wouldn't run the first time the settings show it

    if Settings and Settings.RegisterCanvasLayoutCategory then
        category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
    -- The pages under Draft Pick, in this order (each file adds its own builder), then the
    -- category itself once it has them.
    for _, key in ipairs({ "CreateGoalsPage", "CreateWishPage", "CreateLootPage", "CreateBlockPage", "CreateAdvancedPage" }) do
        if ns[key] then ns[key]() end
    end
    if category then Settings.RegisterAddOnCategory(category) end
end

-- A page under Draft Pick in the settings. Returns a handle for ns.OpenSettingsPage.
function ns.AddSettingsPage(frame, name)
    ns.DemoMark(frame, "TOPRIGHT", "TOPRIGHT", -16, -16)
    frame.name = name
    frame:Hide() -- so its OnShow fills it in the first time too (see CreateSettings)
    if category and Settings and Settings.RegisterCanvasLayoutSubcategory then
        return Settings.RegisterCanvasLayoutSubcategory(category, frame, name)
    elseif InterfaceOptions_AddCategory then
        frame.parent = panel.name
        InterfaceOptions_AddCategory(frame)
    end
    return frame
end

-- The game blocks addons from opening its settings in a fight (a Lua error): open once it ends.
local later, wanted = CreateFrame("Frame"), nil
later:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    local open = wanted
    wanted = nil
    if open then open() end
end)
local function InFight(open)
    if not (InCombatLockdown and InCombatLockdown()) then return false end
    if not wanted then ns.Print("the game doesn't open settings during a fight: they open when it ends.") end
    wanted = open -- the last page asked for
    later:RegisterEvent("PLAYER_REGEN_ENABLED")
    return true
end

function ns.OpenSettingsPage(page)
    if InFight(function() ns.OpenSettingsPage(page) end) then return end
    if page and page.GetID and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(page:GetID())
    elseif page and InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(page)
        InterfaceOptionsFrame_OpenToCategory(page) -- twice: the first call can land on the wrong page
    else
        ns.OpenSettings()
    end
end

function ns.OpenSettings()
    if InFight(ns.OpenSettings) then return end
    if category and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel) -- twice: the first call can land on the wrong page
    else
        ns.Print("chat logging is " .. ns.ChatLevel() .. "; change it with /draft log off, basic or verbose.")
    end
end
