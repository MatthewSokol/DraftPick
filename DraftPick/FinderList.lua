-- Draft Pick 2.0 (DESIGN 23), dev builds only until it's complete: the List tab. What you list for
-- (starting from the dungeons ticked on the board, or your listing's), your roles, new player friendly
-- and the comment. The comment box is Blizzard's own, shown here: the game lets no addon write in it.
-- List, Update and Unlist are on the bar (FinderBar.lua).
local _, ns = ...

local ROWS, COLS, ROW_H = 9, 2, 22
local ROLES = { { "tank", "Tank" }, { "healer", "Healer" }, { "dps", "Damage" } }
local cover, note, roleNote, friendly
local boxes, roleBoxes = {}, {}
local ticks, touched, offset, isFriendly = {}, false, 0, false

local function Name(id)
    local n = C_LFGList.GetActivityFullName(id)
    return ns.Readable(n) and n or ("Activity " .. id)
end

local function Entry()
    local entry = ns.FinderListed() and C_LFGList.GetActiveEntryInfo()
    return entry and ns.Readable(entry.activityIDs) and type(entry.activityIDs) == "table" and entry or nil
end

-- Until you change something here: your listing's ticks, else the board's.
local function Follow()
    if touched then return end
    ticks = {}
    local entry = Entry()
    if entry then isFriendly = ns.Readable(entry.newPlayerFriendly) and entry.newPlayerFriendly == true end
    for _, id in ipairs(entry and entry.activityIDs or ns.PickedDungeons()) do ticks[id] = true end
end
function ns.ForgetListTicks() touched, offset = false, 0; Follow() end
function ns.ListFriendly() return isFriendly end
function ns.ListTicks()
    Follow()
    local out = {}
    for id in pairs(ticks) do out[#out + 1] = id end
    table.sort(out)
    return out
end

local function Choices()
    local ids, seen = {}, {}
    for _, id in ipairs(ns.FinderActivities(ns.FinderCategory())) do ids[#ids + 1] = id; seen[id] = true end
    for id in pairs(ticks) do if not seen[id] then ids[#ids + 1] = id end end -- ticked, but not for your level
    table.sort(ids, function(a, b) return Name(a) < Name(b) end)
    return ids
end

local function Refresh()
    if not (cover and cover:IsShown()) then return end
    Follow()
    local ids = Choices()
    local most = math.max(0, math.ceil(#ids / COLS) - ROWS)
    offset = math.max(0, math.min(offset, most))
    for i, box in ipairs(boxes) do
        local id = ids[offset * COLS + i]
        box.id = id
        box:SetShown(id ~= nil); box.label:SetShown(id ~= nil)
        if id then box:SetChecked(ticks[id] == true); box.label:SetText(Name(id)) end
    end
    local problem = ns.FinderListProblem(ns.ListTicks())
    note:SetText((most > 0 and "Scroll for more.  " or "") .. (problem and "|cffff9020" .. problem:sub(1, 1):upper() .. problem:sub(2) .. ".|r"
        or ("%d picked. The %s button below puts it up."):format(#ns.ListTicks(), ns.FinderListed() and "Update" or "List")))
    local solo, roles = not IsInGroup(), ns.ListedRoles()
    for k, cb in pairs(roleBoxes) do
        cb:SetShown(solo); cb.label:SetShown(solo)
        cb:SetChecked(roles ~= nil and roles[k] == true)
        cb:SetEnabled(roles ~= nil)
    end
    roleNote:SetText(solo and "My role:" or "In a group, the listing shows each member's group role.")
    friendly:SetChecked(isFriendly)
end

local function Check(x, y, text, onClick)
    local cb = CreateFrame("CheckButton", nil, cover, "UICheckButtonTemplate")
    cb:SetSize(20, 20)
    cb:SetPoint("TOPLEFT", x, y)
    cb.label = cover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    cb.label:SetText(text)
    cb:SetScript("OnClick", onClick)
    return cb
end
local function Heading(y, text)
    local fs = cover:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", 14, y)
    fs:SetText(text)
    return fs
end

local COMMENT_Y = -346
local function Host() ns.HostComment(cover, "TOPLEFT", 20, COMMENT_Y - 20, cover:GetWidth() - 60, 60) end

local function Create(board)
    cover = ns.BoardCover(board, "List yourself or your group")
    note = cover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", cover.title, "BOTTOMLEFT", 0, -4)
    Heading(-46, "What for")
    local wide = (board:GetWidth() - 36) / COLS
    for i = 1, ROWS * COLS do
        local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
        boxes[i] = Check(14 + col * wide, -62 - row * ROW_H, "", function(self)
            touched = true
            ticks[self.id] = self:GetChecked() and true or nil
            Refresh()
        end)
        boxes[i].label:SetWidth(wide - 30)
        boxes[i].label:SetJustifyH("LEFT")
        boxes[i].label:SetWordWrap(false)
    end
    cover:EnableMouseWheel(true)
    cover:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta; Refresh() end)
    roleNote = Heading(-276, "My role:")
    for i, r in ipairs(ROLES) do
        roleBoxes[r[1]] = Check(76 + (i - 1) * 74, -272, r[2], function(self)
            if not ns.SetListedRole(r[1], self:GetChecked()) then ns.Print("the game didn't change your role.") end
            Refresh()
        end)
    end
    friendly = Check(14, -304, "New player friendly", function(self) touched = true; isFriendly = self:GetChecked() and true or false; Refresh() end)
    Heading(COMMENT_Y, "Comment")
    local suggest = CreateFrame("Button", nil, cover, "UIPanelButtonTemplate")
    suggest:SetSize(150, 20)
    suggest:SetPoint("TOPRIGHT", -18, COMMENT_Y + 5)
    suggest:SetText("Suggest a comment")
    suggest:SetNormalFontObject("GameFontNormalSmall")
    suggest:SetScript("OnClick", ns.CopyListingComment)
    cover:SetScript("OnShow", function() Host(); Refresh() end)
    cover:SetScript("OnHide", ns.ReturnComment)
    -- Blizzard's page puts its box back in place whenever it shows, seen or not: take it again.
    local view = LFGListingFrame and LFGListingFrame.ActivityView
    if view then view:HookScript("OnShow", function() if cover:IsVisible() then Host() end end) end
    Host()
end

function ns.ShowBoardList(board, show)
    if not show then
        if cover then cover:Hide() end
        return
    end
    if not cover then Create(board) end
    cover:Show()
    Refresh()
end
