-- Draft Pick 2.0 (DESIGN 23), dev builds only until the window is complete: Blizzard's Group Finder
-- service from Draft Pick's own buttons. Search, list or update, unlist: each runs only from a click,
-- one call per click, and reports how the game answered. Nothing here writes to Blizzard's frames;
-- the comment box is theirs, only shown elsewhere (addons can't put text in it).
local ADDON_NAME, ns = ...

local WAIT = 10 -- seconds without an answer before it's called "no answer"
local finder = { total = 0, results = {} } -- what the last search found
ns.finder = finder

local pending -- the call waiting for the game's answer: { what = "search"/"who"/"list"/"update"/"unlist" }
local listeners = {}
function ns.OnFinder(fn) listeners[#listeners + 1] = fn end

-- result: ok, failed (the game said no), blocked (not allowed from an addon), error, no answer
local function Finish(result, detail)
    local what = pending and pending.what
    if not what then return end
    pending = nil
    for _, fn in ipairs(listeners) do fn(what, result, detail) end
end

local function Call(what, fn, ...)
    if pending then return false, "still waiting for the game's answer" end
    local token = { what = what }
    pending = token
    local ok, err = pcall(fn, ...)
    if not ok then
        if pending == token then Finish("error", tostring(err)) end
        return false, tostring(err)
    end
    C_Timer.After(WAIT, function() if pending == token then Finish("no answer") end end)
    return true
end

-- Blizzard's Group Finder loaded and open to this character? Loads it if the game hasn't yet.
function ns.FinderReady()
    if not LFGListingFrame and GroupFinderVanillaStyle_LoadUI then pcall(GroupFinderVanillaStyle_LoadUI) end
    if not (LFGListingFrame and C_LFGList and C_LFGList.CreateListing) then return false, "the Group Finder isn't loaded" end
    if C_LFGInfo and C_LFGInfo.CanPlayerUsePremadeGroup then
        local can, why = C_LFGInfo.CanPlayerUsePremadeGroup()
        if not can then return false, (type(why) == "string" and why ~= "") and why or "your character can't use the Group Finder yet" end
    end
    return true
end

function ns.FinderListed() return C_LFGList.HasActiveEntryInfo() and true or false end

-- One category's activities, those for your level unless Blizzard's "all level ranges" is on.
function ns.FinderActivities(category)
    if LFGUtil_GetFilteredActivities then return LFGUtil_GetFilteredActivities(category) end
    return C_LFGList.GetAvailableActivities(category)
end

function ns.FinderSearch(category, ids)
    if ns.DemoBlocks("no search") then return false, "not during the tour" end
    local ready, why = ns.FinderReady()
    if not ready then return false, why end
    if #ids == 0 then ids = ns.FinderActivities(category) end -- as Blizzard's: none picked means all of them
    return Call("search", C_LFGList.Search, category, 0, 0, nil, false, nil, ids)
end

-- The game's player search: text as for /who, filters as its own Who page sends them.
function ns.FinderWho(text, filters)
    if ns.DemoBlocks("no search") then return false, "not during the tour" end
    C_FriendList.SetWhoToUi(true)
    return Call("who", C_FriendList.SendWho, text, Enum and Enum.SocialWhoOrigin and Enum.SocialWhoOrigin.Social, filters)
end

local function MaxActivities()
    return Constants and Constants.LFGConstsExposed and Constants.LFGConstsExposed.GROUP_FINDER_MAX_ACTIVITY_CAPACITY
end

-- Why these activities can't be listed now, or nil: the checks Blizzard's List button makes.
function ns.FinderListProblem(ids)
    if LFGListingUtil_CanEditListing and not LFGListingUtil_CanEditListing() then return "only your group's leader can list it" end
    if #ids == 0 then return "pick something to list for" end
    local max = MaxActivities()
    if max and #ids > max then return ("the game lists at most %d at once"):format(max) end
    if IsInGroup() then
        for _, id in ipairs(ids) do
            local info = C_LFGList.GetActivityInfoTable(id)
            local seats = info and info.maxNumPlayers or 0
            if seats ~= 0 and seats <= GetNumGroupMembers() then return ("your group is full for it (%d players)"):format(seats) end
        end
    end
end

-- Lists you, or updates the listing you have. The game takes the comment from its own box.
function ns.FinderList(ids, newPlayerFriendly)
    if ns.DemoBlocks("no listing") then return false, "not during the tour" end
    local ready, why = ns.FinderReady()
    if not ready then return false, why end
    why = ns.FinderListProblem(ids)
    if why then return false, why end
    local data = { activityIDs = ids, newPlayerFriendly = newPlayerFriendly and true or false }
    if ns.FinderListed() then
        local entry = C_LFGList.GetActiveEntryInfo()
        data.voiceMode = entry and entry.voiceMode or nil -- kept: an update without it would turn it off
        return Call("update", C_LFGList.UpdateListing, data)
    end
    return Call("list", C_LFGList.CreateListing, data)
end

function ns.FinderUnlist()
    if ns.DemoBlocks("no unlisting") then return false, "not during the tour" end
    if not ns.FinderListed() then return false, "you aren't listed" end
    if LFGListingUtil_CanEditListing and not LFGListingUtil_CanEditListing() then return false, "only your group's leader can unlist it" end
    return Call("unlist", C_LFGList.RemoveListing)
end

-- Blizzard's comment box, shown in one of our frames and given back where it was.
local home -- { parent, points, width, height } while we have it
local function Comment() return LFGListingFrame and LFGListingFrame.ActivityView and LFGListingFrame.ActivityView.Comment end

function ns.HostComment(parent, point, x, y, width, height)
    local box = Comment()
    if not box then return false end
    if not home then
        home = { parent = box:GetParent(), points = {}, width = box:GetWidth(), height = box:GetHeight() }
        for i = 1, box:GetNumPoints() do home.points[i] = { box:GetPoint(i) } end
    end
    box:SetParent(parent)
    box:ClearAllPoints()
    box:SetPoint(point, parent, point, x, y)
    box:SetSize(width, height)
    box:Show()
    return true
end

function ns.ReturnComment()
    local box = Comment()
    if not (box and home) then return end
    box:SetParent(home.parent)
    box:ClearAllPoints()
    for _, p in ipairs(home.points) do box:SetPoint(unpack(p)) end
    box:SetSize(home.width, home.height)
    home = nil
end

local watch = CreateFrame("Frame")
for _, event in ipairs({ "LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_SEARCH_FAILED", "LFG_LIST_ACTIVE_ENTRY_UPDATE",
    "LFG_LIST_ENTRY_CREATION_FAILED", "WHO_LIST_UPDATE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
    pcall(watch.RegisterEvent, watch, event) -- a client without one still gets the rest
end
watch:SetScript("OnEvent", function(_, event, a, b)
    local what = pending and pending.what
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if what and a == ADDON_NAME then Finish("blocked", tostring(b)) end
    elseif event == "LFG_LIST_SEARCH_RESULTS_RECEIVED" then -- ours or Blizzard's own search
        finder.total, finder.results = C_LFGList.GetFilteredSearchResults()
        if what == "search" then Finish("ok", #(finder.results or {}) .. " found") end
    elseif event == "WHO_LIST_UPDATE" then
        if what == "who" then Finish("ok", (C_FriendList.GetNumWhoResults() or 0) .. " found") end
    elseif event == "LFG_LIST_SEARCH_FAILED" then
        if what == "search" then Finish("failed", ns.Readable(a) and a and tostring(a) or nil) end
    elseif event == "LFG_LIST_ENTRY_CREATION_FAILED" then
        if what == "list" or what == "update" then Finish("failed") end
    elseif what == "unlist" then
        if not ns.FinderListed() then Finish("ok") end
    elseif what == "list" or what == "update" then
        if ns.FinderListed() then Finish("ok") end
    end
end)
