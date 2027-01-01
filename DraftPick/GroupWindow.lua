-- Draft Pick: the Group goals window (/draft group, or Group's goals on the Goals tab). One row per item your
-- group wants in a dungeon: the item, the highest tier anyone wants it at, who wants it and how much, and what drops
-- it. Three dropdowns: the dungeon, the lowest "highest tier" that still gets a row, and the lowest tier a person is
-- still named for. Laid out like Goal Getter's window.
local _, ns = ...

local ROWS, ROW_H, WIDTH, TOP, REST = 16, 18, 760, -112, 0.12
local COLS = { { "Item", 8, 210 }, { "Highest", 224, 74 }, { "Who wants it", 304, 246 }, { "Source", 556, 176 } }
local win, drop, over, moves = nil, {}, nil, 0
local picked, asked, offset, rows = nil, nil, 0, {} -- picked: from the dropdown, until the window closes; nil: auto
local shown, watching = nil, false -- the dungeon it was last filled for, and whether Watch runs

local function Threshold(field, default)
    local v = DraftPickDB[field]
    return type(v) == "number" and v >= 1 and v <= 4 and v or default
end
local function AtLeast() return Threshold("groupAtLeast", 2) end
local function ShowTier() return Threshold("groupShow", 4) end
local function Set(field, default) return function(v) DraftPickDB[field] = v ~= default and v or nil end end
local function TierChoices(tip)
    return function()
        local out = {}
        for i = 1, 4 do out[i] = { value = i, text = ns.TierText(i) .. (i > 1 and " or higher" or " only"), tip = tip } end
        return out
    end
end
local function DungeonChoices()
    local out = { { value = "auto", text = "Auto: " .. (ns.AutoGoalDungeon() or "no dungeon picked"),
        tip = "The dungeon you're in, else the one in your group's listing or picked on the board." } }
    for _, c in ipairs(ns.GoalDungeonChoices(picked)) do out[#out + 1] = c end
    return out
end

local function Colored(p, text)
    local c = p.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[p.class]
    return c and ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, text) or text
end
local function Names(list)
    local out = {}
    for i, p in ipairs(list) do out[i] = Colored(p, p.name) end
    return table.concat(out, ", ")
end
local function Wants(who)
    local out = {}
    for i, p in ipairs(who) do out[i] = Colored(p, p.name) .. " " .. ns.TierText(p.tier) end
    return #out > 0 and table.concat(out, ", ") or "|cff909090nobody at this tier|r"
end

-- A row's item: { name, icon, quality }. The tour's made-up items never ask the game.
local function Facts(d)
    local a = d.about or {}
    local f = not a.demo and ns.ItemFacts(d.id) or {}
    return f.name or a.name or ("item " .. d.id), f.icon or a.icon, f.quality or a.quality or 1
end

-- The tooltip opens once the mouse has rested on a row, a tooltip can take 50 ms with many addons.
local function Enter(row)
    moves, over = moves + 1, row
    local move = moves
    C_Timer.After(REST, function()
        local d = row.data
        if move ~= moves or over ~= row or not d or not row:IsVisible() then return end
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        if d.about and d.about.demo then
            GameTooltip:SetText((Facts(d)))
            for _, line in ipairs(d.about.lines or {}) do GameTooltip:AddLine(line, 1, 1, 1) end
        else GameTooltip:SetHyperlink("item:" .. d.id) end
        for _, p in ipairs(d.who) do GameTooltip:AddLine(Colored(p, p.name) .. ": " .. ns.TierText(p.tier)) end
        GameTooltip:AddLine("Dropped by: " .. d.source .. (d.from and (", according to " .. d.from) or ""), 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
end
local function Leave() over = nil; GameTooltip:Hide() end

local function Draw()
    offset = math.max(0, math.min(offset, #rows - ROWS))
    for i, row in ipairs(win.rows) do
        local d = rows[offset + i]
        row.data = d
        row:SetShown(d ~= nil)
        if d then
            local name, icon, quality = Facts(d)
            local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
            row.cells[1]:SetText((icon and "|T" .. icon .. ":16:16|t " or "") .. name)
            row.cells[1]:SetTextColor(c and c.r or 1, c and c.g or 1, c and c.b or 1)
            row.cells[2]:SetText(ns.TierText(d.best))
            row.cells[3]:SetText(Wants(d.who))
            row.cells[4]:SetText(d.source)
        end
    end
    win.busy = true
    win.bar:SetMinMaxValues(0, math.max(0, #rows - ROWS))
    win.bar:SetValue(offset)
    win.busy = false
    win.bar:SetShown(#rows > ROWS)
end

local function Label(dd, cur)
    for _, c in ipairs(dd.choices()) do if c.value == cur then UIDropDownMenu_SetText(dd, c.text) end end
end

local function Refresh()
    if not win or not win:IsShown() then return end
    local key = picked or ns.AutoGoalDungeon()
    shown = key
    Label(drop.dungeon, picked or "auto")
    Label(drop.atLeast, AtLeast())
    Label(drop.show, ShowTier())
    local note, silent, xp, quests = "Pick a dungeon above, or go into one.", {}, {}, {}
    rows = {}
    if key then
        if key ~= asked then asked = key; ns.AskGroupGoals(key) end
        rows, silent, xp, quests = ns.GroupGoals(key, AtLeast(), ShowTier())
        note = #rows == 0 and "Nobody wants an item here at this tier, as far as Draft Pick knows." or ""
    end
    win.note:SetText(note)
    local line = {}
    if #xp > 0 then line[#line + 1] = "|cffffd100XP:|r " .. Names(xp) end
    if #quests > 0 then line[#line + 1] = "|cffffd100Quests:|r " .. Names(quests) end
    win.goals:SetText(table.concat(line, "     "))
    local foot = #rows == 1 and "1 item." or #rows .. " items."
    if not IsInGroup() and not (ns.IsDemo and ns.IsDemo()) then foot = foot .. " You're not in a group: only your own goals show."
    elseif #silent > 0 then foot = foot .. " No goals from " .. Names(silent) .. ": no Draft Pick, Instance goals turned off, or no answer yet." end
    win.foot:SetText(foot)
    Draw()
end

-- On Auto, once a second while it's open: your group may be listed for another dungeon by now, or you picked one on the board.
local function Watch()
    watching = win:IsShown()
    if not watching then return end
    C_Timer.After(1, Watch)
    if (picked or ns.AutoGoalDungeon()) ~= shown then Refresh() end
end

local function Text(parent, font, x, y, w)
    local fs = parent:CreateFontString(nil, "ARTWORK", font)
    fs:SetPoint("TOPLEFT", x, y)
    if w then fs:SetWidth(w); fs:SetJustifyH("LEFT"); fs:SetWordWrap(false) end
    return fs
end

local function Create()
    win = CreateFrame("Frame", "DraftPickGroupGoals", UIParent, "BackdropTemplate")
    win:Hide()
    win:SetSize(WIDTH, -TOP + ROWS * ROW_H + 44)
    local pos = DraftPickDB.groupGoalsPos
    if pos then win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pos[1], pos[2]) else win:SetPoint("CENTER") end
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    win:SetBackdropColor(0.03, 0.03, 0.03, 0.96)
    win:SetFrameStrata("HIGH")
    win:SetToplevel(true)
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        DraftPickDB.groupGoalsPos = { self:GetLeft(), self:GetTop() }
    end)
    local title = Text(win, "GameFontNormalLarge", 12, -12)
    title:SetText("Draft Pick: group goals")
    if GoalGetterAPI or GoalGetterDB then
        local note = win:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        note:SetPoint("LEFT", title, "RIGHT", 12, 0)
        note:SetText("What Draft Pick users share. Goal Getter shares its own list, which can differ.")
    end
    ns.DemoMark(win)
    CreateFrame("Button", nil, win, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 0, 0)
    local function Dropdown(field, x, w, label, choices, cur, set)
        Text(win, "GameFontNormalSmall", x, -36):SetText(label)
        local dd = ns.ChoiceDropDown("DraftPickGroup" .. field, win, w, choices, cur, set, function() offset = 0; Refresh() end)
        dd:SetPoint("TOPLEFT", x - 18, -48)
        dd.choices, drop[field] = choices, dd
    end
    Dropdown("dungeon", 12, 230, "Dungeon", DungeonChoices, function() return picked or "auto" end, function(v) picked = v ~= "auto" and v or nil end)
    Dropdown("atLeast", 286, 170, "Items someone wants at least as", TierChoices("Items nobody wants this much are left out."),
        AtLeast, Set("groupAtLeast", 2))
    Dropdown("show", 500, 170, "Name people who want it at least as", TierChoices("People who want an item less than this aren't named on its row."),
        ShowTier, Set("groupShow", 4))
    win.goals = Text(win, "GameFontHighlightSmall", 12, -80, WIDTH - 24)
    for _, c in ipairs(COLS) do Text(win, "GameFontNormalSmall", c[2], TOP + 15, c[3]):SetText(c[1]) end
    win.note = Text(win, "GameFontDisable", 12, TOP - 6, WIDTH - 40)
    win.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, win)
        row:SetSize(WIDTH - 30, ROW_H)
        row:SetPoint("TOPLEFT", 0, TOP - (i - 1) * ROW_H)
        row:EnableMouse(true)
        row:SetScript("OnEnter", Enter)
        row:SetScript("OnLeave", Leave)
        row.cells = {}
        for n, c in ipairs(COLS) do row.cells[n] = Text(row, "GameFontHighlightSmall", c[2], -3, c[3]) end
        win.rows[i] = row
    end
    local bar = CreateFrame("Slider", nil, win, "UIPanelScrollBarTemplate")
    bar:SetPoint("TOPRIGHT", -8, TOP - 16) -- its arrows sit above and below it
    bar:SetHeight(ROWS * ROW_H - 32)
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    bar.scrollStep = 3
    bar:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v + 0.5)
        if not win.busy and v ~= offset then offset = v; Draw() end
    end)
    win.bar = bar
    win:EnableMouseWheel(true)
    win:SetScript("OnMouseWheel", function(_, delta) Leave(); offset = offset - delta * 3; Draw() end)
    win.foot = Text(win, "GameFontDisableSmall", 12, TOP - ROWS * ROW_H - 10, WIDTH - 24)
    win:SetScript("OnShow", Refresh)
    win:SetScript("OnHide", function(self)
        Leave()
        if not self:IsShown() then picked, asked, offset = nil, nil, 0 end -- closed, not just the whole screen hidden
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "DraftPickGroupGoals") end -- Escape closes it
end

-- Opens the window on a dungeon (without one: auto).
function ns.ShowGroupGoals(key)
    if not ns.NeedFeature("goals") then return end
    if not win then Create() end
    picked, asked, offset = key, nil, 0
    win:Show()
    Refresh()
    if not watching then Watch() end
end
function ns.HideGroupGoals() if win then win:Hide() end end
-- /draft group: opens it, or closes it when it's open.
function ns.ToggleGroupGoals()
    if win and win:IsShown() then win:Hide() else ns.ShowGroupGoals() end
end

ns.OnGoalsChanged(Refresh)
ns.OnFeature(function(key) if key == "goals" and win and not ns.Feature("goals") then win:Hide() end end)
local f = CreateFrame("Frame")
f:RegisterEvent("GROUP_ROSTER_UPDATE")
f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
f:SetScript("OnEvent", function(_, event)
    if event == "GROUP_ROSTER_UPDATE" then asked = nil end -- someone new: ask again
    Refresh()
end)
