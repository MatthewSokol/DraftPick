-- Draft Pick 2.0 (DESIGN 23), dev builds only until it's complete: the bar along the window's bottom
-- edge, on every tab. Category and Search on the left, your own listing in the middle, List or Update,
-- Unlist and the way back to Blizzard's pages on the right. One click, one call to the game.
local _, ns = ...

ns.BAR_HEIGHT = 34
local KEPT = 80
local bar, category, search, status, list, unlist
local note, noteAt -- the last answer worth showing, for a few seconds

local function CharDB() DraftPickCharDB = DraftPickCharDB or {}; return DraftPickCharDB end

-- The category searched and listed in (2: dungeons).
function ns.FinderCategory() return CharDB().category or 2 end
function ns.SetFinderCategory(id)
    if id == ns.FinderCategory() then return end
    CharDB().category = id ~= 2 and id or nil
    if ns.ForgetListTicks then ns.ForgetListTicks() end
end
-- Every activity of the category, for the board's Dungeon list: in the window it offers them before you search.
function ns.WindowActivities()
    if not ns.Embedded() then return nil end
    return C_LFGList.GetAvailableActivities(ns.FinderCategory())
end
function ns.WindowAllText()
    if not ns.Embedded() then return nil end
    return ns.FinderCategory() == 2 and "All dungeons" or "All of them"
end

local function CategoryName(id)
    local info = C_LFGList.GetLfgCategoryInfo and C_LFGList.GetLfgCategoryInfo(id)
    return info and info.name or tostring(id)
end
local function Categories()
    local out = {}
    for _, id in ipairs(C_LFGList.GetAvailableCategories()) do
        if #ns.FinderActivities(id) > 0 then out[#out + 1] = { value = id, text = CategoryName(id) } end
    end
    return out
end

local function Note(text)
    note, noteAt = text, GetTime()
    C_Timer.After(8.5, function() ns.RefreshBar() end)
end

function ns.ListingSummary()
    if not (C_LFGList and ns.FinderListed()) then return nil end
    local entry = C_LFGList.GetActiveEntryInfo()
    local ids = entry and entry.activityIDs
    if type(ids) ~= "table" or not ns.Readable(ids) or not ids[1] then return "Listed" end
    local name = C_LFGList.GetActivityFullName(ids[1])
    if not ns.Readable(name) then return "Listed" end
    return "Listed: " .. (name or "?") .. (#ids > 1 and " +" .. (#ids - 1) or "")
end

function ns.RefreshBar()
    if not bar then return end
    UIDropDownMenu_SetText(category, CategoryName(ns.FinderCategory()))
    local who = ns.BoardView() == "who" -- its page has its own Search
    category:SetShown(not who); search:SetShown(not who)
    local listed, onPage = ns.FinderListed(), ns.BoardView() == "list"
    list:SetText(listed and (onPage and "Update" or "Edit...") or (onPage and "List" or "List..."))
    unlist:SetEnabled(listed)
    if note and GetTime() - noteAt > 8 then note = nil end
    status:SetText(note or (listed and "|cff66ff66" .. ns.ListingSummary() .. "|r") or "|cff999999Not listed|r")
end

local ANSWER = { failed = "|cffff6060The game refused: %s|r", blocked = "|cffff6060Blocked by the game: %s|r",
    error = "|cffff6060Error: %s|r", ["no answer"] = "|cffff9020No answer: %s|r" }

-- Dev builds: what the game answered, kept for reading after a /reload (no names, no comment text).
local function Save(text)
    local log = DraftPickDB.finderTrial or {}
    DraftPickDB.finderTrial = log
    log[#log + 1] = date("%m-%d %H:%M:%S ") .. text .. (InCombatLockdown() and " (in a fight)" or "")
    while #log > KEPT do table.remove(log, 1) end
end
local function CommentWord()
    local entry = C_LFGList.GetActiveEntryInfo()
    local comment = entry and entry.comment
    if not ns.Readable(comment) then return ", comment unreadable" end
    return (comment and comment ~= "") and ", with a comment" or ", no comment"
end

-- Says why when Draft Pick itself didn't make the call.
local function Try(what, ok, why)
    if not ok and why then Note("|cffff9020" .. why:sub(1, 1):upper() .. why:sub(2) .. ".|r"); Save(what .. " not sent: " .. why) end
    if ok then Note((what == "search" or what == "who") and "Searching..." or "Asking the game...") end
    ns.RefreshBar()
end
ns.FinderTry = Try

ns.OnFinder(function(what, result, detail)
    note = nil
    if ANSWER[result] then Note(ANSWER[result]:format(what)) end
    if result == "ok" and (what == "search" or what == "who") then Note(detail) end
    Save(what .. ": " .. result .. (detail and " (" .. detail .. ")" or "") .. (result == "ok" and (what == "list" or what == "update") and CommentWord() or ""))
    if result == "ok" and what ~= "search" and what ~= "who" then
        if ns.ForgetListTicks then ns.ForgetListTicks() end
        if what == "list" and ns.BoardView() == "list" then return ns.ShowRanking() end -- listed: on to who's there
    end
    ns.RefreshBoard()
end)

local function Button(text, w, right, tip, onClick)
    local b = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    b:SetPoint("RIGHT", bar, "RIGHT", -right, 0)
    b:SetText(text)
    b:SetNormalFontObject("GameFontNormalSmall")
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(tip, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

function ns.CreateBar(board)
    if bar then return bar end
    bar = CreateFrame("Frame", nil, board)
    bar:SetPoint("BOTTOMLEFT", 6, 5)
    bar:SetPoint("BOTTOMRIGHT", -6, 5)
    bar:SetHeight(ns.BAR_HEIGHT - 6)
    bar:SetFrameLevel(board:GetFrameLevel() + 45) -- above the pages that cover the rows
    local line = bar:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 0.82, 0, 0.25)
    line:SetPoint("TOPLEFT", 4, 2)
    line:SetPoint("TOPRIGHT", -4, 2)
    line:SetHeight(1)
    category = ns.ChoiceDropDown("DraftPickCategoryDropDown", bar, 92, Categories, ns.FinderCategory, ns.SetFinderCategory, ns.RefreshBoard)
    category:SetPoint("LEFT", -14, -2)
    search = Button("Search", 66, 0, "Search the Group Finder for the dungeons ticked in the Dungeon list, or all of them.", function()
        Try("search", ns.FinderSearch(ns.FinderCategory(), ns.PickedDungeons()))
    end)
    search:ClearAllPoints()
    search:SetPoint("LEFT", category, "RIGHT", -12, 2)
    Button("Blizzard's", 74, 2, "Show Blizzard's own Group Finder here. Also /draft blizzard. Draft Pick is back the next time you open it.", function() ns.ShowBlizzard() end)
    unlist = Button("Unlist", 54, 80, "Take your listing off the Group Finder.", function() Try("unlist", ns.FinderUnlist()) end)
    list = Button("List...", 58, 138, "List yourself or your group in the Group Finder, or change your listing.", function()
        if ns.BoardView() ~= "list" then return ns.SetView("list") end
        Try(ns.FinderListed() and "update" or "list", ns.FinderList(ns.ListTicks(), ns.ListFriendly()))
    end)
    status = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    status:SetPoint("LEFT", search, "RIGHT", 6, 0)
    status:SetPoint("RIGHT", list, "LEFT", -6, 0)
    status:SetHeight(24)
    status:SetJustifyH("LEFT")
    local watch = CreateFrame("Frame") -- your listing changed, whoever changed it
    watch:RegisterEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    watch:SetScript("OnEvent", function() if bar:IsVisible() then ns.RefreshBoard() end end)
    return bar
end
