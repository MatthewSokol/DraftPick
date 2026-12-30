-- Draft Pick: the whole group's goals for a dungeon you pick, in a window: who's after XP and quests, and each item
-- somebody wants with who wants it. It shows what Draft Pick users share with their group (GoalsComm.lua), from
-- whichever goals source each of them picked: Goal Getter's own sharing is separate and can differ.
-- /draft group, or the Group's goals button on the goals editor.
local _, ns = ...

local WIDTH, ROWS, ROW_H, LIST_Y, REST = 560, 14, 18, -124, 0.12
local COLS = { { 22, 196, "Item" }, { 222, 124, "Dropped by" }, { 350, 176, "Wanted by" } }
local win, shown, over, moves = nil, nil, nil, 0 -- shown: the dungeon in the window

local function Short(name) return name:match("^[^-]+") or name end
local function List(names) table.sort(names); return #names > 0 and table.concat(names, ", ") or "nobody" end

-- { items = { { id, name, quality, icon, boss, names, lines, demo } }, xp, quests, waiting = names whose goals aren't known }.
function ns.GroupGoals(key)
    local group, out, about = {}, { items = {}, waiting = {} }, {}
    if ns.IsDemo and ns.IsDemo() then group, out.waiting = ns.DemoGroupGoals()
    else
        for name in pairs(ns.GroupNames()) do
            group[name] = ns.KnownGoals(name, key)
            if not group[name] then out.waiting[#out.waiting + 1] = Short(name) end
        end
    end
    local mine = ns.MyGoals(key) -- for names and bosses; what you want comes from the source in use
    for _, e in ipairs(ns.GoalLoot(key)) do about[e.id] = e end
    for _, e in ipairs(mine and mine.list or {}) do about[e.id] = e end
    local wants
    wants, out.xp, out.quests = ns.WhoWantsWhat(key, group)
    for i, w in ipairs(wants) do
        local a = about[w.id] or {}
        local f = not a.demo and ns.ItemFacts(w.id) or {}
        out.items[i] = { id = w.id, name = f.name or a.name or ("item " .. w.id), quality = f.quality or a.quality, icon = f.icon or a.icon,
            boss = a.boss or "", names = w.names, best = w.names.best, lines = a.lines, demo = a.demo }
    end
    table.sort(out.items, function(a, b) -- what most want first, then the most wanted
        if #a.names ~= #b.names then return #a.names > #b.names end
        if a.best ~= b.best then return a.best < b.best end
        if a.name ~= b.name then return a.name < b.name end
        return a.id < b.id
    end)
    return out
end

local function Refresh()
    if not win or not win:IsShown() then return end
    UIDropDownMenu_SetText(win.dungeon, shown or "No dungeons known yet")
    local g = shown and ns.GroupGoals(shown) or { items = {}, xp = {}, quests = {}, waiting = {} }
    win.xp:SetText("|cffffd100XP:|r " .. List(g.xp))
    win.quests:SetText("|cffffd100Quests:|r " .. List(g.quests))
    local alone = not IsInGroup() and not (ns.IsDemo and ns.IsDemo())
    win.waiting:SetText(alone and "You're not in a group: these are your own goals."
        or #g.waiting > 0 and "No goals from " .. List(g.waiting) .. ": they may not use Draft Pick, or haven't answered yet." or "Everyone's goals are in.")
    win.offset = math.max(0, math.min(win.offset, #g.items - ROWS))
    win.empty:SetShown(#g.items == 0)
    for i, row in ipairs(win.rows) do
        local item = g.items[i + win.offset]
        row.item = item
        row:SetShown(item ~= nil)
        if item then
            local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality or 1]
            row.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            row[1]:SetText(item.name)
            row[1]:SetTextColor(c and c.r or 1, c and c.g or 1, c and c.b or 1)
            row[2]:SetText(item.boss)
            row[3]:SetText(table.concat(item.names, ", "))
        end
    end
    win.busy = true
    win.bar:SetMinMaxValues(0, math.max(0, #g.items - ROWS))
    win.bar:SetValue(win.offset)
    win.bar:SetShown(#g.items > ROWS)
    win.busy = false
end

-- The tooltip opens once the mouse has rested on a row, as in the goals editor.
local function Enter(row)
    moves, over = moves + 1, row
    local move = moves
    C_Timer.After(REST, function()
        local item = row.item
        if move ~= moves or over ~= row or not item or not row:IsVisible() then return end
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        if item.demo then
            GameTooltip:SetText(item.name)
            for _, line in ipairs(item.lines or {}) do GameTooltip:AddLine(line, 1, 1, 1) end
        else GameTooltip:SetHyperlink("item:" .. item.id) end
        GameTooltip:AddLine("Wanted by:", 1, 0.82, 0)
        for _, name in ipairs(item.names) do GameTooltip:AddLine("  " .. name, 1, 1, 1) end
        GameTooltip:Show()
    end)
end
local function Leave(row)
    if over == row then over = nil end
    GameTooltip:Hide()
end
local function Scroll(to)
    if to == win.offset then return end
    win.offset = to
    Refresh()
    if over then GameTooltip:Hide(); Enter(over) end -- another item under the mouse now
end

local function Text(parent, font, x, y, width)
    local fs = parent:CreateFontString(nil, "ARTWORK", font)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetWidth(width)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function Create()
    win = CreateFrame("Frame", "DraftPickGroupGoals", UIParent, "BackdropTemplate")
    win:Hide()
    win:SetSize(WIDTH, -LIST_Y + ROWS * ROW_H + 30)
    local pos = DraftPickDB.groupGoalsPos
    if pos then win:SetPoint("TOPLEFT", UIParent, "TOPLEFT", pos[1], pos[2]) else win:SetPoint("CENTER") end
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetClampedToScreen(true)
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    win:SetBackdropColor(0.03, 0.03, 0.03, 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        DraftPickDB.groupGoalsPos = { self:GetLeft(), self:GetTop() - UIParent:GetTop() }
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "DraftPickGroupGoals") end -- Escape closes it
    ns.DemoMark(win)
    CreateFrame("Button", nil, win, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 0, 0)
    Text(win, "GameFontNormal", 14, -12, 300):SetText("Draft Pick: your group's goals")
    win.dungeon = ns.ChoiceDropDown("DraftPickGroupGoalsDungeon", win, 240, function() return ns.GoalDungeonChoices(shown) end,
        function() return shown end, function(key) ns.ShowGroupGoals(key) end)
    win.dungeon:SetPoint("TOPLEFT", -4, -28)
    win.xp = Text(win, "GameFontHighlightSmall", 14, -62, WIDTH - 28)
    win.quests = Text(win, "GameFontHighlightSmall", 14, -76, WIDTH - 28)
    win.waiting = Text(win, "GameFontDisableSmall", 14, -90, WIDTH - 28)
    win.empty = Text(win, "GameFontDisableSmall", 14, LIST_Y - 4, 400)
    win.empty:SetText("Nobody wants an item here, as far as Draft Pick knows.")
    Text(win, "GameFontDisableSmall", 14, LIST_Y - ROWS * ROW_H - 8, WIDTH - 28):SetText("What Draft Pick users in your group share. Goal Getter shares its own list, which can differ.")
    for _, c in ipairs(COLS) do Text(win, "GameFontNormalSmall", 12 + c[1], LIST_Y + 14, c[2]):SetText(c[3]) end
    win.rows, win.offset = {}, 0
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, win)
        row:SetSize(WIDTH - 46, ROW_H)
        row:SetPoint("TOPLEFT", 12, LIST_Y - (i - 1) * ROW_H)
        row:EnableMouse(true)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(16, 16)
        row.icon:SetPoint("LEFT", 2, 0)
        for n, c in ipairs(COLS) do row[n] = Text(row, n == 2 and "GameFontDisableSmall" or "GameFontHighlightSmall", c[1], -3, c[2]) end
        row:SetScript("OnEnter", Enter)
        row:SetScript("OnLeave", Leave)
        win.rows[i] = row
    end
    win.bar = CreateFrame("Slider", nil, win, "UIPanelScrollBarTemplate")
    win.bar:SetPoint("TOPRIGHT", -12, LIST_Y - 16)
    win.bar:SetHeight(ROWS * ROW_H - 32)
    win.bar:SetMinMaxValues(0, 0)
    win.bar:SetValueStep(1)
    win.bar.scrollStep = 3
    win.bar:SetScript("OnValueChanged", function(_, v) if not win.busy then Scroll(math.floor(v + 0.5)) end end)
    win:EnableMouseWheel(true)
    win:SetScript("OnMouseWheel", function(_, delta) Scroll(win.offset - delta * 3) end)
end

-- Shows a dungeon's goals (default: the one shown before, else the one goals are about) and asks the group for theirs.
function ns.ShowGroupGoals(key)
    if not ns.NeedFeature("goals") then return end
    if not win then Create() end
    key = key or shown or ns.FirstGoalDungeon()
    if key ~= shown then shown, win.offset = key, 0 end
    win:Show()
    if key then ns.AskGroupGoals(key) end
    Refresh()
end
function ns.HideGroupGoals()
    if win then shown = nil; win:Hide() end -- the next look starts on your dungeon again
end

ns.OnGoalsChanged(Refresh)
ns.OnFeature(function(key) if key == "goals" and win and not ns.Feature("goals") then win:Hide() end end)
local f = CreateFrame("Frame")
f:RegisterEvent("GROUP_ROSTER_UPDATE")
f:SetScript("OnEvent", function() -- someone new: ask them too
    if shown and win:IsShown() then ns.AskGroupGoals(shown) end
    Refresh()
end)
