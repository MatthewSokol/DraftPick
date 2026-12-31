-- Draft Pick 2.0 (DESIGN 23), dev builds only until it's complete: the board in place of Blizzard's
-- Group Finder. The game still opens and closes its own window (LFGParentFrame): the key, the minimap
-- button, Escape and fights all work as they always did. The board fills that window; Blizzard's pages
-- stay shown underneath, see-through, so tabs and panels other addons attach to the window attach to
-- ours, and what they look up in it is still there. Nothing is written into Blizzard's tables (that
-- would taint its reading of the listings): only sizes, places and see-through.
local _, ns = ...

local PAGES = { "LFGListingFrame", "LFGBrowseFrame", "LFGWhoListFrame", "LFGParentFramePortrait" }
local ABOVE = 600 -- Blizzard's window frames go up to level 510
local SIDE = 52 -- room for the tabs on the window's right edge, Blizzard's and other addons'

local board, window, close, back
local mode, reason = "ours", nil -- "theirs": Blizzard's own pages, until the window closes (reason "who": only for its Who list)
local native -- Blizzard's own measures, put back in "theirs"
local openedAt, asked, waiting

function ns.ReplaceOn() return not (DraftPickDB and DraftPickDB.replace == false) end -- on by default (23.1)
function ns.Embedded() return board ~= nil and mode == "ours" and ns.ReplaceOn() end
-- Whether the board shows: nil when it isn't in the window (1.x: docked beside Blizzard's Browse page).
function ns.WindowWants()
    if not board or not ns.ReplaceOn() then return nil end
    return mode == "ours" and window:IsVisible()
end
-- Our side panels (Weights, whispers) open clear of the tabs on the window's edge.
function ns.SideGap() return ns.Embedded() and SIDE or nil end

local function Points(f)
    local p = {}
    for i = 1, f:GetNumPoints() do p[i] = { f:GetPoint(i) } end
    return p
end
local function SetPoints(f, points)
    f:ClearAllPoints()
    for _, p in ipairs(points) do f:SetPoint(unpack(p)) end
end

-- Blizzard's own X: it closes through the game's panel code, in a fight too.
local function FindClose()
    if window.CloseButton then return window.CloseButton end
    for _, child in ipairs({ window:GetChildren() }) do
        if child:GetObjectType() == "Button" and not child:GetName() and child:GetNumPoints() > 0
            and (child:GetPoint(1)) == "TOPRIGHT" and (child:GetWidth() or 99) <= 40 then return child end
    end
end

local function Apply()
    if not board then return end
    if InCombatLockdown() and window:IsProtected() then waiting = true; return end -- another addon may have made it so
    waiting = false
    local ours = ns.Embedded()
    for _, name in ipairs(PAGES) do if _G[name] then _G[name]:SetAlpha(ours and 0 or 1) end end
    ns.LayoutBoard(ours)
    if ns.CreateBar then ns.CreateBar(board):SetShown(ours) end
    if DraftPickWhispers then
        DraftPickWhispers:ClearAllPoints()
        DraftPickWhispers:SetPoint("TOPLEFT", board, "TOPRIGHT", ours and SIDE or 4, 0)
    end
    if ours then
        board:ClearAllPoints()
        board:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
        window:SetSize(board:GetWidth(), board:GetHeight())
        window:SetHitRectInsets(0, 0, 0, 0)
        if close then
            close:SetFrameLevel(board:GetFrameLevel() + 80)
            close:ClearAllPoints()
            close:SetPoint("TOPRIGHT", board, "TOPRIGHT", 0, 0)
        end
    else
        window:SetSize(native.width, native.height)
        window:SetHitRectInsets(unpack(native.insets))
        if close then
            close:SetFrameLevel(native.closeLevel)
            SetPoints(close, native.close)
        end
        if not ns.ReplaceOn() then ns.DockBoard() end
    end
    back:SetShown(not ours and ns.ReplaceOn())
    ns.UpdateBoardShown()
end

-- The escape hatch (23.2): Blizzard's own pages in the same window, and back. It opens on Draft Pick again next time.
function ns.ShowBlizzard(why)
    if not board then return false end
    mode, reason = "theirs", why
    Apply()
    return true
end
function ns.ShowOurs()
    mode, reason = "ours", nil
    Apply()
end

function ns.SetReplace(on)
    if on then DraftPickDB.replace = nil else DraftPickDB.replace = false end
    ns.ShowOurs()
    if ns.RefreshBoard then ns.RefreshBoard() end
end

-- The ranking tab last used, for Blizzard's Browse tab.
local function Ranking()
    local v = DraftPickCharDB and DraftPickCharDB.lastRanking or "form"
    if v == "join" and IsInGroup() then return "merge" elseif v == "merge" and not IsInGroup() then return "join" end
    return v
end
function ns.ShowRanking() ns.SetView(Ranking()) end

-- What Blizzard's tabs on the right edge open. Read from clicks, never by touching its tab code.
local function Go(tab)
    if not ns.ReplaceOn() or (mode == "theirs" and reason ~= "who") then return end
    if tab == 3 then return ns.ShowBlizzard("who") end -- 23.3: its own page until ours is built
    if mode == "theirs" then ns.ShowOurs() end
    if tab == 1 then ns.SetView("list") else ns.ShowRanking() end
end

local function CloseWindow()
    if InCombatLockdown() then window:Hide() else HideUIPanel(window) end
end

function ns.EmbedBoard(made, parent)
    if board or not (made and parent and parent == LFGParentFrame) then return end
    board, window = made, parent
    close = FindClose()
    native = { width = window:GetWidth(), height = window:GetHeight(), insets = { window:GetHitRectInsets() },
        close = close and Points(close), closeLevel = close and close:GetFrameLevel() }
    back = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    back:SetSize(150, 22)
    back:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", -4, 2)
    back:SetText("Back to Draft Pick")
    back:SetScript("OnClick", ns.ShowOurs)
    board:SetFrameLevel(window:GetFrameLevel() + ABOVE)

    window:HookScript("OnShow", function() openedAt = GetTime(); ns.UpdateBoardShown() end)
    window:HookScript("OnHide", function() if mode == "theirs" then ns.ShowOurs() end end)
    for i, key in ipairs({ "ListingTab", "BrowsingTab", "WhoListingTab" }) do
        local tab = window[key]
        if tab then
            tab:HookScript("OnMouseUp", function(self, click) if click == "LeftButton" and self:IsMouseOver() then Go(i) end end)
        end
    end
    -- Something asked for one page (the minimap menu's Edit, another addon's search): go there. The key
    -- also asks for Blizzard's first page: that only means open, and pressing it again means close.
    if LFGVanilla_ShowFrame then
        hooksecurefunc("LFGVanilla_ShowFrame", function(tab)
            if not tab then return end
            asked = tab
            C_Timer.After(0, function() if asked then local t = asked; asked = nil; Go(t) end end)
        end)
    end
    if LFGVanilla_ToggleFrame then
        hooksecurefunc("LFGVanilla_ToggleFrame", function(tab)
            asked = nil
            if tab and ns.Embedded() and window:IsShown() and openedAt ~= GetTime() then CloseWindow() end
        end)
    end
    Apply()
end

-- /draft blizzard: Blizzard's pages, in case ours breaks; /draft replace: whether Draft Pick takes the window.
function ns.BlizzardCommand()
    if not ns.FinderReady() then return ns.Print("the Group Finder isn't available right now.") end
    ns.ShowBlizzard()
    if not LFGParentFrame:IsShown() then ShowUIPanel(LFGParentFrame) end
end
function ns.ReplaceCommand()
    ns.SetReplace(not ns.ReplaceOn())
    ns.Print(ns.ReplaceOn() and "opens in place of Blizzard's Group Finder. /draft blizzard shows Blizzard's."
        or "Blizzard's Group Finder is back, with the board beside it. /draft replace changes it.")
end

local watch = CreateFrame("Frame")
watch:RegisterEvent("PLAYER_LOGIN")
watch:RegisterEvent("PLAYER_REGEN_ENABLED")
watch:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" and DraftPickBoard then ns.EmbedBoard(DraftPickBoard, LFGParentFrame) end
    if waiting then Apply() end
end)
