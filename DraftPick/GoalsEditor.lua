-- Draft Pick: the goals editor (instance goals, the "goals" feature flag). Pick a dungeon,
-- then tick XP and Quests and give the loot a tier (Wishlist.lua): the list follows your gear
-- until you save a pick, then it's manual, with buttons to refresh it. Save keeps your choices until you change them;
-- Save for this session keeps them until you log out (through /reload). The same editor is
-- on the Goals settings page (/draft goals) and on the board's Goals tab.
local _, ns = ...

local ROW_H, LIST_Y = 18, -132 -- a loot row's height, and where the first one starts
local editors, made = {}, 0

local function Val(pending, current)
    if pending ~= nil then return pending end
    return current
end

local function QualityColor(q)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q or 1]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

-- A loot row's tooltip. A demo item (the tour's made-up goals, Demo.lua) is written line by line
-- from its own name, quality and slot: never through the game's item tooltip, where other addons
-- add your own character's data.
function ns.GoalItemTooltip(tip, item)
    if item.link and not item.demo then tip:SetHyperlink(item.link)
    else
        tip:SetText(item.name, QualityColor(item.quality))
        for _, line in ipairs(item.lines or {}) do tip:AddLine(line, 1, 1, 1) end
    end
    tip:AddLine("Draft Pick: " .. ns.Tier(item.tier).text .. ". Automatic: " .. ns.Tier(item.auto).text .. " (" .. item.why .. "). Click to change.", 0.4, 0.8, 1, true)
end

local EDITED = { saved = " [your choice]", session = " [this session]" }

-- A dungeon for your level: its top boss (else its top level) isn't gray for you, and you're
-- no more than 2 below its range. One with no known range always counts.
function ns.DungeonFitsMe(d) return ns.LevelFits(d.min, d.max, ns.GoalTopBossLevel(d.key)) end

-- "Only dungeons for my level" (Dungeons.lua, shared with the board's Dungeon list): the
-- Dungeon list leaves out the rest, except keep (the one shown).
local OnlyMine = function() return ns.OnlyMyLevel() end
local function Dungeons(keep)
    local out = {}
    for _, d in ipairs(ns.GoalDungeons()) do
        if d.key == keep or not OnlyMine() or ns.DungeonFitsMe(d) then out[#out + 1] = d end
    end
    return out
end

-- The dungeon to show first: the one goals are about now, else the one for your level whose
-- range is centred nearest it, else the first in the list.
local function FirstDungeon()
    local key = ns.GoalDungeon()
    if key then return key end
    local level, best, bestDist = UnitLevel("player") or 1, nil, nil
    for _, d in ipairs(ns.GoalDungeons()) do
        if d.min and ns.DungeonFitsMe(d) then
            local dist = math.abs((d.min + (d.max or d.min)) / 2 - level)
            if not bestDist or dist < bestDist then best, bestDist = d.key, dist end
        end
    end
    local list = Dungeons()
    return best or (list[1] and list[1].key)
end

local function DungeonText(d) return d.min and ("%s (%d-%d)"):format(d.key, d.min, d.max or d.min) or d.key end

local function Check(parent, label)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    local text = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    text:SetText(label)
    cb.why = parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    cb.why:SetPoint("LEFT", cb, "LEFT", 96, 0)
    return cb
end

local function Button(parent, text, w)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    b:SetText(text)
    return b
end

local function Changes(e, g)
    local n, p = 0, e.pending
    if p.xp ~= nil and p.xp ~= g.xp then n = n + 1 end
    if p.quests ~= nil and p.quests ~= g.quests then n = n + 1 end
    for _, item in ipairs(g.list) do
        if p.items[item.id] ~= nil and p.items[item.id] ~= item.tier then n = n + 1 end
    end
    return n
end

local function Refresh(e)
    if not e:IsVisible() then return end
    local on = ns.Feature("goals")
    e.off:SetShown(not on)
    e.body:SetShown(on)
    if not on then return end
    e.key = e.key or FirstDungeon()
    e.only:SetChecked(OnlyMine())
    local g = e.key and ns.MyGoals(e.key)
    UIDropDownMenu_SetText(e.dungeon, e.key or "No dungeons known yet")
    e.content:SetShown(g ~= nil)
    if not g then return end
    local p = e.pending
    e.xp:SetChecked(Val(p.xp, g.xp))
    e.xp.why:SetText(g.xpWhy .. (EDITED[g.xpEdited] or ""))
    e.quests:SetChecked(Val(p.quests, g.quests))
    e.quests.why:SetText(g.questsWhy .. (EDITED[g.questsEdited] or ""))
    e.empty:SetShown(#g.list == 0)
    local below = math.max(0, #g.list - #e.rows)
    e.offset = math.max(0, math.min(e.offset, below))
    e.count:SetText(#g.list == 0 and "" or ("%s%d-%d of %d"):format(ns.GoalJournal() and "" or "Drops seen so far: ",
        e.offset + 1, math.min(#g.list, e.offset + #e.rows), #g.list))
    if e.bar then
        e.barBusy = true -- setting it isn't you dragging it
        e.bar:SetShown(below > 0)
        e.bar:SetMinMaxValues(0, below)
        e.bar:SetValue(e.offset)
        local up, down = e.bar.ScrollUpButton, e.bar.ScrollDownButton
        if type(up) == "table" then up:SetEnabled(e.offset > 0) end
        if type(down) == "table" then down:SetEnabled(e.offset < below) end
        e.barBusy = false
    end
    for i, row in ipairs(e.rows) do
        local item = g.list[e.offset + i]
        row.item = item
        row:SetShown(item ~= nil)
        if item then
            local tier = Val(p.items[item.id], item.tier)
            row.tier:SetText(ns.TierText(tier))
            row.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.name:SetText(item.name)
            row.name:SetTextColor(QualityColor(item.quality))
            row.boss:SetText(item.boss)
            row.why:SetText(item.why .. (tier ~= item.tier and " *" or (EDITED[item.edited] or "")))
        end
    end
    local n = Changes(e, g)
    UIDropDownMenu_SetText(e.mode, (g.modeOwn and "" or "Default: ") .. (ns.WishModeText(g.mode) or ""))
    UIDropDownMenu_SetText(e.source, ns.WishSourceText())
    UIDropDownMenu_SetText(e.spec, ns.MainSpecText())
    UIDropDownMenu_SetText(e.offSpec, ns.OffSpecText())
    e.warn:SetText(g.mode ~= "manual" and ns.WishSpecWarning() or "")
    e.bis:SetShown(g.mode == "manual"); e.all:SetShown(g.mode == "manual")
    e.status:SetText(n > 0 and ("%d unsaved change%s"):format(n, n == 1 and "" or "s") or "")
    e.save:SetEnabled(n > 0); e.session:SetEnabled(n > 0); e.undo:SetEnabled(n > 0)
end

-- The tier menu: one for all editors, opened at the row clicked.
local menu, menuFor
local function TierMenu(_, level)
    if not menuFor then return end
    local e, item = menuFor[1], menuFor[2]
    for _, t in ipairs(ns.TIERS) do
        local info = UIDropDownMenu_CreateInfo()
        info.text, info.checked = ns.TierText(t.value), Val(e.pending.items[item.id], item.tier) == t.value
        info.tooltipTitle, info.tooltipText, info.tooltipOnButton = t.text, t.tip, true
        info.func = function() e.pending.items[item.id] = t.value; CloseDropDownMenus(); Refresh(e) end
        UIDropDownMenu_AddButton(info, level)
    end
end
local function OpenTierMenu(e, item)
    menu = menu or CreateFrame("Frame", "DraftPickTierMenu", UIParent, "UIDropDownMenuTemplate")
    CloseDropDownMenus()
    menuFor = { e, item }
    UIDropDownMenu_Initialize(menu, TierMenu, "MENU")
    ToggleDropDownMenu(1, nil, menu, "cursor", 0, 0)
end

-- Refresh with BiS (or BiS and upgrades): the automatic list over your picks, unsaved, so Undo
-- brings them back.
local function FillIn(e, bisOnly)
    local g = e.key and ns.MyGoals(e.key)
    if not g then return end
    e.pending.items = {}
    for _, item in ipairs(g.list) do
        local tier = bisOnly and ns.BisOnly(item.auto) or item.auto
        if tier ~= item.tier then e.pending.items[item.id] = tier end
    end
    Refresh(e)
end

local function Row(e, i, width)
    local row = CreateFrame("Frame", nil, e.content)
    row:SetSize(width, ROW_H)
    row:SetPoint("TOPLEFT", e.content, "TOPLEFT", 0, LIST_Y - (i - 1) * ROW_H)
    row:EnableMouse(true)
    row:SetScript("OnMouseUp", function(self) if self.item then OpenTierMenu(e, self.item) end end)
    local glow = row:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(1, 1, 1, 0.08)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 2, 0)
    local function Text(x, w, font)
        local fs = row:CreateFontString(nil, "ARTWORK", font)
        fs:SetPoint("LEFT", x, 0)
        fs:SetWidth(w)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        return fs
    end
    local rest = width - 22
    row.name = Text(22, math.floor(rest * 0.34), "GameFontHighlightSmall")
    row.tier = Text(22 + math.floor(rest * 0.35), math.floor(rest * 0.15), "GameFontHighlightSmall")
    row.boss = Text(22 + math.floor(rest * 0.51), math.floor(rest * 0.21), "GameFontDisableSmall")
    row.why = Text(22 + math.floor(rest * 0.73), math.floor(rest * 0.27), "GameFontDisableSmall")
    row:SetScript("OnEnter", function(self)
        if not self.item then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        ns.GoalItemTooltip(GameTooltip, self.item)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

ns.GOALS_EDITOR_H = 204 -- an editor's height without its loot rows
-- An editor showing rows loot rows, width wide. Returns its frame.
function ns.CreateGoalsEditor(parent, width, rows)
    made = made + 1
    local e = CreateFrame("Frame", nil, parent)
    e:SetSize(width, ns.GOALS_EDITOR_H + rows * ROW_H)
    e.pending, e.offset, e.rows = { items = {} }, 0, {}
    e.off = e:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    e.off:SetPoint("TOPLEFT", 0, -4)
    e.off:Hide()
    e.body = CreateFrame("Frame", nil, e)
    e.body:SetAllPoints()
    local label = e.body:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", 0, -8)
    label:SetText("Dungeon")
    e.dungeonLabel = label
    e.dungeon = ns.ChoiceDropDown("DraftPickGoalsDungeon" .. made, e.body, 240, function()
        local list = {}
        for _, d in ipairs(Dungeons(e.key)) do list[#list + 1] = { value = d.key, text = DungeonText(d) } end
        return list
    end, function() return e.key end, function(v)
        if v ~= e.key then e.key, e.offset, e.pending = v, 0, { items = {} } end
    end, function() Refresh(e) end)
    e.dungeon:SetPoint("LEFT", label, "RIGHT", -8, -2)
    e.only = CreateFrame("CheckButton", nil, e.body, "UICheckButtonTemplate")
    e.only:SetSize(22, 22)
    e.only:SetPoint("LEFT", e.dungeon, "RIGHT", -4, 2)
    local onlyText = e.body:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    onlyText:SetPoint("LEFT", e.only, "RIGHT", 0, 0)
    onlyText:SetText("Only dungeons for my level")
    e.only:SetScript("OnClick", function(self)
        ns.SetOnlyMyLevel(self:GetChecked())
    end)
    e.only:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("The Dungeon list leaves out dungeons where even the last boss would be gray for you, "
            .. "and ones you're more than 2 levels under. The board's Dungeon list follows it too.", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    e.only:SetScript("OnLeave", function() GameTooltip:Hide() end)
    e.content = CreateFrame("Frame", nil, e.body)
    e.content:SetPoint("TOPLEFT", 0, -34)
    e.content:SetSize(width, 164 + rows * ROW_H)
    e.xp = Check(e.content, "XP")
    e.xp:SetPoint("TOPLEFT", 0, 0)
    e.xp:SetScript("OnClick", function(self) e.pending.xp = self:GetChecked() and true or false; Refresh(e) end)
    e.quests = Check(e.content, "Quests")
    e.quests:SetPoint("TOPLEFT", 0, -22)
    e.quests:SetScript("OnClick", function(self) e.pending.quests = self:GetChecked() and true or false; Refresh(e) end)
    e.quests:SetScript("OnEnter", function(self)
        local g = e.key and ns.MyGoals(e.key)
        if not g or #g.questList == 0 then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Quests to do here")
        for _, q in ipairs(g.questList) do GameTooltip:AddLine(q.name or ("Quest " .. q.id), 1, 1, 1) end
        GameTooltip:Show()
    end)
    e.quests:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local loot = e.content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    loot:SetPoint("TOPLEFT", 2, -54)
    loot:SetText("Wishlist")
    -- How the list is made: this dungeon's mode, and what says an item is an upgrade.
    e.mode = ns.ChoiceDropDown("DraftPickWishMode" .. made, e.content, 170, function()
        local list = { { value = "default", text = "Default: " .. ns.WishModeText(ns.WishDefault()), tip = "Follows the default for all dungeons (settings, Drops page)." } }
        for _, m in ipairs(ns.WISH_MODES) do list[#list + 1] = m end
        return list
    end, function() local m, own = ns.WishMode(e.key); return own and m or "default" end,
        function(v) e.pending.items = {}; ns.SetWishMode(e.key, v) end, function() Refresh(e) end)
    e.mode:SetPoint("LEFT", loot, "RIGHT", -8, -2)
    e.source = ns.ChoiceDropDown("DraftPickWishSource" .. made, e.content, 185, ns.WishSourceChoices,
        function() return DraftPickDB.wishSource or "auto" end, ns.SetWishSource, function() Refresh(e) end)
    e.source:SetPoint("LEFT", e.mode, "RIGHT", -24, 0)
    e.spec = ns.ChoiceDropDown("DraftPickWishSpec" .. made, e.content, 130, ns.MainSpecChoices, ns.MainSpecChoice, ns.SetMainSpec, function() Refresh(e) end)
    e.spec:SetPoint("TOPLEFT", e.mode, "BOTTOMLEFT", 0, 6)
    local specText = e.content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    specText:SetPoint("TOPLEFT", 2, -80)
    specText:SetText("Spec")
    local offText = e.content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    offText:SetPoint("LEFT", e.spec, "RIGHT", -10, 2)
    offText:SetText("Off spec")
    e.offSpec = ns.ChoiceDropDown("DraftPickWishOffSpec" .. made, e.content, 150, ns.OffSpecChoices, ns.OffSpec, ns.SetOffSpec, function() Refresh(e) end)
    e.offSpec:SetPoint("LEFT", offText, "RIGHT", -8, -2)
    e.bis = Button(e.content, "Refresh with BiS", 124)
    e.bis:SetPoint("TOPLEFT", 0, -106)
    e.bis:SetScript("OnClick", function() FillIn(e, true) end)
    e.all = Button(e.content, "Refresh with BiS + upgrades", 190)
    e.all:SetPoint("LEFT", e.bis, "RIGHT", 6, 0)
    e.all:SetScript("OnClick", function() FillIn(e, false) end)
    e.count = e.content:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    e.count:SetPoint("TOPRIGHT", -2, -112)
    e.warn = e.content:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    e.warn:SetPoint("TOPLEFT", 2, -106)
    e.warn:SetWidth(width - 180)
    e.warn:SetJustifyH("LEFT")
    e.warn:SetTextColor(1, 0.6, 0.2)
    e.empty = e.content:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    e.empty:SetPoint("TOPLEFT", 4, LIST_Y - 4)
    e.empty:SetText("No loot known for this dungeon yet.")
    for i = 1, rows do e.rows[i] = Row(e, i, width - 22) end -- the scrollbar's room
    local ok, bar = pcall(CreateFrame, "Slider", nil, e.content, "UIPanelScrollBarTemplate")
    if ok and bar then
        bar:SetPoint("TOPRIGHT", 0, LIST_Y - 16) -- its arrows sit above and below it
        bar:SetHeight(rows * ROW_H - 32)
        bar:SetMinMaxValues(0, 0)
        bar:SetValueStep(1)
        bar.scrollStep = 3
        bar:SetScript("OnValueChanged", function(_, v)
            v = math.floor(v + 0.5)
            if not e.barBusy and v ~= e.offset then e.offset = v; Refresh(e) end
        end)
        e.bar = bar
    end
    e:EnableMouseWheel(true)
    e:SetScript("OnMouseWheel", function(self, delta) self.offset = self.offset - delta * 3; Refresh(self) end)
    e.save = Button(e.body, "Save", 70)
    e.save:SetPoint("BOTTOMLEFT", 0, 0)
    e.save:SetScript("OnClick", function() ns.SaveGoals(e.key, e.pending, "saved"); e.pending = { items = {} }; Refresh(e) end)
    e.session = Button(e.body, "Save for this session", 150)
    e.session:SetPoint("LEFT", e.save, "RIGHT", 6, 0)
    e.session:SetScript("OnClick", function() ns.SaveGoals(e.key, e.pending, "session"); e.pending = { items = {} }; Refresh(e) end)
    e.undo = Button(e.body, "Undo", 60)
    e.undo:SetPoint("LEFT", e.session, "RIGHT", 6, 0)
    e.undo:SetScript("OnClick", function() e.pending = { items = {} }; Refresh(e) end)
    local reset = Button(e.body, "Defaults", 76)
    reset:SetPoint("LEFT", e.undo, "RIGHT", 6, 0)
    reset:SetScript("OnClick", function() if e.key then e.pending = { items = {} }; ns.ResetGoals(e.key) end end)
    reset:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Back to the defaults for this dungeon: drops your saved and session choices here.", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    reset:SetScript("OnLeave", function() GameTooltip:Hide() end)
    e.status = e.body:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    e.status:SetPoint("LEFT", reset, "RIGHT", 8, 0)
    e:SetScript("OnShow", function(self) self.key = self.key or FirstDungeon(); Refresh(self) end)
    editors[#editors + 1] = e
    e.key = FirstDungeon()
    Refresh(e) -- made while its parent is shown: no OnShow comes
    return e
end

-- Shows another dungeon in an editor (unsaved picks go).
function ns.SetEditorDungeon(e, key)
    e.key, e.offset, e.pending = key, 0, { items = {} }
    Refresh(e)
end

-- The demo tour swaps in its own dungeon and goals: every editor starts over on the first dungeon.
function ns.ResetGoalEditors()
    for _, e in ipairs(editors) do e.key, e.offset, e.pending = nil, 0, { items = {} }; e.key = FirstDungeon(); Refresh(e) end
end

ns.OnGoalsChanged(function() for _, e in ipairs(editors) do Refresh(e) end end)
ns.OnLevelFilter(function() for _, e in ipairs(editors) do Refresh(e) end end)
ns.OnFeature(function(key) if key == "goals" then for _, e in ipairs(editors) do Refresh(e) end end end)
