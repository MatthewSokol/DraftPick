-- Draft Pick: who still wants what (instance goals, the "goals" feature flag). Inside a
-- dungeon, a small frame lists the XP and Quests goals and each item still wanted, with who
-- wants it (you and members who share goals). Item tooltips say who in your group wants an
-- item. Close the frame with its X; /draft wants shows it again.
local _, ns = ...

local LINES = 12
local frame, closedFor

-- { { id, names = { "you (MS BiS)", "Bob" }, best = tier } } for the dungeon, main spec wants
-- first, and who wants XP and quests. group: { [name] = goals } to use instead of what members shared.
function ns.WhoWantsWhat(key, group)
    local items, xp, quests, order = {}, {}, {}, {}
    local function Add(name, k)
        if k.xp then xp[#xp + 1] = name end
        if k.quests then quests[#quests + 1] = name end
        for id, tier in pairs(k.items or {}) do
            if not items[id] then items[id] = { best = 6 }; order[#order + 1] = id end
            local n = tier == true and 2 or tier
            table.insert(items[id], tier == true and name or ("%s (%s)"):format(name, ns.Tier(tier).text))
            items[id].best = math.min(items[id].best, n)
        end
    end
    local mine = ns.GoalsInUse(key)
    if mine then Add("you", mine) end
    for name in pairs(group or ns.GroupNames()) do
        local k = group and group[name] or not group and ns.KnownGoals(name, key)
        if k then Add(name:match("^[^-]+") or name, k) end
    end
    table.sort(order, function(a, b)
        if items[a].best ~= items[b].best then return items[a].best < items[b].best end
        return a < b
    end)
    local list = {}
    for _, id in ipairs(order) do list[#list + 1] = { id = id, names = items[id] } end
    return list, xp, quests
end

local function Refresh()
    if not frame then return end
    local key = ns.Feature("goals") and ns.CurrentDungeonKey()
    if not key or closedFor == key then return frame:Hide() end
    local list, xp, quests = ns.WhoWantsWhat(key)
    local lines = {}
    if #xp > 0 then lines[#lines + 1] = "|cffffd100XP:|r " .. table.concat(xp, ", ") end
    if #quests > 0 then lines[#lines + 1] = "|cffffd100Quests:|r " .. table.concat(quests, ", ") end
    for _, e in ipairs(list) do
        local f = ns.ItemFacts(e.id)
        lines[#lines + 1] = ((f and f.link) or ("item " .. e.id)) .. " - " .. table.concat(e.names, ", ")
    end
    if #lines == 0 then lines[1] = "Nobody has goals here." end
    for i = 1, LINES do
        local text = lines[i]
        if i == LINES and #lines > LINES then text = ("+%d more"):format(#lines - LINES + 1) end
        frame.lines[i]:SetText(text or "")
    end
    frame.title:SetText("Who still wants what: " .. key)
    frame:SetHeight(30 + math.min(#lines, LINES) * 14)
    frame:Show()
end

local function Create()
    frame = CreateFrame("Frame", "DraftPickWants", UIParent, "BackdropTemplate")
    frame:SetSize(300, 60)
    local pos = DraftPickDB.wantsPos
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", pos and pos[1] or 20, pos and pos[2] or -200)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    frame:SetBackdropColor(0.03, 0.03, 0.03, 1)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        DraftPickDB.wantsPos = { self:GetLeft(), self:GetTop() - UIParent:GetTop() }
    end)
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.title:SetPoint("TOPLEFT", 8, -8)
    frame.title:SetWidth(260)
    frame.title:SetJustifyH("LEFT")
    ns.DemoMark(frame)
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", 0, 0)
    close:SetScript("OnClick", function() closedFor = ns.CurrentDungeonKey(); frame:Hide() end)
    frame.lines = {}
    for i = 1, LINES do
        local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", 8, -24 - (i - 1) * 14)
        fs:SetWidth(284)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        frame.lines[i] = fs
    end
    frame:Hide()
end

-- /draft wants: show the frame again in this dungeon.
function ns.ShowWants()
    if not ns.NeedFeature("goals") then return end
    if not ns.CurrentDungeonKey() then return ns.Print("who still wants what shows inside a dungeon.") end
    closedFor = nil
    Refresh()
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event)
    if not frame then Create() end
    if event ~= "GROUP_ROSTER_UPDATE" and ns.CurrentDungeonKey() ~= closedFor then closedFor = nil end
    Refresh()
end)
ns.OnGoalsChanged(Refresh)
ns.OnFeature(function(key) if key == "goals" then Refresh() end end)

-- Item tooltips: who in your group wants this item (in the dungeon goals are about).
local function OnItem(tip)
    -- Only the tooltips players see. Hidden scans (Draft Pick's own, Pawn's...) run every item post-call
    -- too, and answering them re-entered this hook through MyGoals until the C stack overflowed.
    if tip ~= GameTooltip and tip ~= ItemRefTooltip and tip ~= AtlasLootTooltip then return end
    if not ns.Feature("goals") or not tip or not tip.GetItem then return end
    local _, link = tip:GetItem()
    local id = type(link) == "string" and ns.Readable(link) and tonumber(link:match("item:(%d+)"))
    local key = id and (IsInGroup() or ns.CurrentDungeonKey()) and ns.GoalDungeon()
    if not key then return end
    for _, e in ipairs((ns.WhoWantsWhat(key))) do
        if e.id == id then return tip:AddLine("Draft Pick: wanted by " .. table.concat(e.names, ", "), 0.4, 0.8, 1, true) end
    end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItem)
elseif GameTooltip and GameTooltip.HookScript then
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", OnItem)
    if ItemRefTooltip then pcall(ItemRefTooltip.HookScript, ItemRefTooltip, "OnTooltipSetItem", OnItem) end
end
