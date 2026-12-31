-- Draft Pick: the Welcome and What's new popups (wow-mod-dev whats-new.md). Once after a fresh
-- install (Welcome) or an upgrade with highlights (What's new), after login settles and out of
-- combat; /draft whatsnew shows it again. The highlights, newest first: a version's lines are
-- added when its candidate is made, from its changelog's Added/Changed bullets (a fix-only patch
-- adds none). lastSeenVersion is saved in DraftPickDB when the popup closes.
local ADDON, ns = ...

ns.WhatsNew = {
    { v = "1.7.0",
        "New: also shows groups from Nokkan's Group Finder, Dicebound Sync and Ultimate Grouper.",
        "It's on by default and only listens. Untick any of them in /draft listen.",
        "Fixed: favorites, blocks and shared goals now work for players with surnames." },
    { v = "1.6.0",
        "Goals and loot rolls have moved to Goal Getter, an addon of its own.",
        "New: Group's goals (/draft group) shows what your whole group wants.",
        "New: tick several dungeons at once in the board's Dungeon list." },
    { v = "1.5.0",
        "New: a wishlist per dungeon that fills itself in, and a roll window when one drops.",
        "New: Draft Pick users see each other on the board, beside Blizzard's listings.",
        "Right-click a player to whisper or invite; set My role on Join; smarter Msg text." },
    { v = "1.4.2",
        "Fixed: entering a dungeon with Instance goals on no longer causes Lua errors or a hitch." },
    { v = "1.4.1",
        "Tour: every dungeon starts with two must-haves ticked, so you see them at work." },
    { v = "1.4.0",
        "New: /draft demo, a two-minute tour of every feature with made-up players.",
        "This popup: what's new after each update, with a button for the tour." },
}

local function Parse(v)
    local a, b, c = tostring(v or ""):match("(%d+)%.(%d+)%.(%d+)")
    if not a then return nil end
    return { tonumber(a), tonumber(b), tonumber(c) }
end
function ns.VersionNewer(a, b) -- is X.Y.Z a newer than b? (nil b: yes)
    local x, y = Parse(a), Parse(b)
    if not x then return false end
    if not y then return true end
    for i = 1, 3 do
        if x[i] ~= y[i] then return x[i] > y[i] end
    end
    return false
end

-- The version the popups go by: the TOC's X.Y.Z part. A dev build (v1.3.0-3-gabc1234, or the
-- unfilled token) previews the newest highlights once, so they can be tried before the release.
local Meta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
function ns.RunningVersion()
    local xyz = (Meta(ADDON, "Version") or ""):match("%d+%.%d+%.%d+")
    local newest = ns.WhatsNew[1] and ns.WhatsNew[1].v
    if ns.IsDevBuild() and newest and (not xyz or ns.VersionNewer(newest, xyz)) then return newest end
    return xyz or newest
end

-- The highlights since a version, newest first: at most three a version and eight in all.
function ns.WhatsNewSince(last, running)
    local lines, more = {}, false
    for _, e in ipairs(ns.WhatsNew) do
        if ns.VersionNewer(e.v, last) and not ns.VersionNewer(e.v, running) then
            for i = 1, math.min(#e, 3) do
                if #lines < 8 then lines[#lines + 1] = { v = e.v, text = e[i] } else more = true end
            end
            if #e > 3 then more = true end
        end
    end
    return lines, more
end

-- The popup, in the board's style, with Draft Pick's round icon.
local popup
local function Build()
    local f = CreateFrame("Frame", "DraftPickWhatsNew", UIParent, "BackdropTemplate")
    f:SetSize(400, 250)
    f:SetPoint("CENTER", 0, 80)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    f:SetBackdropColor(0, 0, 0, 0.95)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "DraftPickWhatsNew") -- Escape closes it
    ns.AddIcon(f, 48)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("TOPLEFT", 50, -10)
    f.heading = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.heading:SetPoint("TOPLEFT", 50, -32)
    f.body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.body:SetPoint("TOPLEFT", 18, -62)
    f.body:SetWidth(364)
    f.body:SetJustifyH("LEFT")
    f.body:SetSpacing(4)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    local function Button(text, point, x, onClick)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(120, 24)
        b:SetPoint(point, x, 14)
        b:SetText(text)
        b:SetScript("OnClick", onClick)
    end
    Button("Take the tour", "BOTTOMLEFT", 16, function() f:Hide(); ns.DemoGo(1) end)
    Button("Close", "BOTTOMRIGHT", -16, function() f:Hide() end)
    f:SetScript("OnHide", function() if f.onClose then f.onClose() end end)
    return f
end

-- kind: "welcome" or "whatsnew". onClose runs once when it closes (saves lastSeenVersion).
function ns.ShowWhatsNew(kind, lines, more, onClose)
    popup = popup or Build()
    popup.title:SetText("Draft Pick " .. (ns.RunningVersion() or ""))
    if kind == "welcome" then
        popup.heading:SetText("Welcome to Draft Pick")
        local state, advice = ns.GoalAdvice()
        popup.body:SetText("Draft Pick ranks the solo players and groups in the Group Finder, so your leveling "
            .. "group fills fast: players near you, the classes your group needs, and kill XP for the dungeon.\n\n"
            .. "Open it with |cffffd200/dp|r (or |cffffd200/draft|r). New here? Take the two-minute tour."
            .. (state and "\n\nChoosing what you want from each dungeon is a separate addon's job. " .. advice or ""))
    else
        local out, last = {}, nil
        for _, l in ipairs(lines) do
            if l.v ~= last then out[#out + 1] = "|cffffd200" .. l.v .. "|r"; last = l.v end
            out[#out + 1] = "- " .. l.text
        end
        if more then out[#out + 1] = "|cffbbbbbband more: see the changelog|r" end
        if #out == 0 then out[1] = "Nothing new to show for this version." end
        popup.heading:SetText("What's new")
        popup.body:SetText(table.concat(out, "\n"))
    end
    popup:SetHeight(62 + (popup.body:GetStringHeight() or 100) + 56)
    popup.onClose = function()
        popup.onClose = nil
        if onClose then onClose() end
    end
    popup:Show()
end

-- /draft whatsnew: the latest highlights, up to this version.
function ns.WhatsNewCommand()
    local lines, more = ns.WhatsNewSince("0.0.0", ns.RunningVersion())
    ns.ShowWhatsNew("whatsnew", lines, more)
end

-- At login: Welcome on a fresh install, What's new after an upgrade with highlights, else nothing.
-- ns.freshInstall is set by Core.lua when there was no saved data at all.
local function Maybe()
    if ns.IsDemo() or (DraftPickWhatsNew and DraftPickWhatsNew:IsShown()) or not DraftPickDB then return end
    local running = ns.RunningVersion()
    if not running then return end
    local last = DraftPickDB.lastSeenVersion
    local function Seen() if not ns.IsDemo() then DraftPickDB.lastSeenVersion = running end end
    if ns.freshInstall then return ns.ShowWhatsNew("welcome", {}, false, Seen) end
    if not ns.VersionNewer(running, last) then return end
    local lines, more = ns.WhatsNewSince(last or "0.0.0", running)
    if #lines == 0 then return Seen() end
    ns.ShowWhatsNew("whatsnew", lines, more, Seen)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    if event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(6, function()
            if InCombatLockdown() then self:RegisterEvent("PLAYER_REGEN_ENABLED") else Maybe() end
        end)
    else
        Maybe()
    end
end)
