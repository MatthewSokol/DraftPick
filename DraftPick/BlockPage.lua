-- Draft Pick: the favorites and block lists (the "blocks" feature flag): a settings page
-- (/draft blocks), the board's Fav/Block tab, and the right-click menu on board and whisper
-- rows (Favorite or Block the player, or their guild once Draft Pick has seen it). All do nothing
-- while the flag is off (Advanced.lua).
local _, ns = ...

local ROWS, ROW_H, TOP = 12, 18, 50 -- TOP: room above the lists for the two dropdowns
local page, handle, body, offNote, cover
local lists, modes, made = {}, {}, 0

local function ModeText(kind)
    for _, c in ipairs(ns.LIST_MODES[kind]) do if c.value == ns.ListMode(kind) then return c.text end end
end

local function RefreshList(box)
    local entries = ns.BlockList()[box.kind]
    box.offset = math.max(0, math.min(box.offset, #entries - #box.rows))
    box.title:SetText(("%s (%d)"):format(box.label, #entries))
    for i, row in ipairs(box.rows) do
        local e = entries[box.offset + i]
        row.entry = e
        row:SetShown(e ~= nil)
        if e then
            local guild = (box.kind == "chars" or box.kind == "favs") and e.guild
            row.text:SetText(ns.DisplayName(e.name) .. (guild and ("  |cff999999<" .. guild .. ">|r") or ""))
        end
    end
    box.empty:SetShown(#entries == 0)
end

local function Refresh()
    local on = ns.Feature("blocks")
    if page then body:SetShown(on); offNote:SetShown(not on) end
    if not on then return end
    for _, box in ipairs(lists) do RefreshList(box) end
    for _, m in ipairs(modes) do UIDropDownMenu_SetText(m.dd, ModeText(m.kind)) end
end

-- One list (kind: favs, favGuilds, chars or guilds) at x in parent, w wide with n rows, each row with a
-- button that takes that entry off the list.
local function List(parent, x, w, n, kind, label, remove)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -TOP)
    box:SetSize(w, 30 + n * ROW_H)
    box:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    box:SetBackdropColor(0, 0, 0, 0.5)
    box.kind, box.label, box.offset, box.rows = kind, label, 0, {}
    box.title = box:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    box.title:SetPoint("TOPLEFT", 10, -8)
    box.empty = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    box.empty:SetPoint("TOPLEFT", 10, -30)
    box.empty:SetText("None yet.")
    local function Wheel(_, delta) box.offset = box.offset - delta * 3; RefreshList(box) end
    for i = 1, n do
        local row = CreateFrame("Frame", nil, box)
        row:SetSize(w - 16, ROW_H)
        row:SetPoint("TOPLEFT", 10, -26 - (i - 1) * ROW_H)
        row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT")
        row.text:SetWidth(w - 40)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row:EnableMouse(true) -- the whole entry, for one too long for its column
        row:SetScript("OnEnter", function(self)
            if not self.entry then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.entry.name, 1, 1, 1)
            if self.entry.guild then GameTooltip:AddLine("<" .. self.entry.guild .. ">", 0.6, 0.6, 0.6) end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:EnableMouseWheel(true) -- scrolls the list, as the rest of the box does
        row:SetScript("OnMouseWheel", Wheel)
        local b = CreateFrame("Button", nil, row, "UIPanelCloseButton")
        b:SetSize(18, 18)
        b:SetPoint("RIGHT", 2, 0)
        b:SetScript("OnClick", function() if row.entry then remove(row.entry.name) end end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(("Take %s off %s"):format(row.entry and row.entry.name or "this", label:lower()), 1, 1, 1)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        box.rows[i] = row
    end
    box:EnableMouseWheel(true)
    box:SetScript("OnMouseWheel", Wheel)
    lists[#lists + 1] = box
    return box
end

-- Favorite players, favorite guilds, blocked players and blocked guilds side by side in parent
-- (width wide, n rows each): above each pair, how it shows on the board; under them, one box
-- to add a player or a guild.
local function Lists(parent, width, n)
    local w = math.floor((width - 30) / 4)
    for i, kind in ipairs({ "favs", "blocks" }) do
        local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        label:SetPoint("TOPLEFT", parent, "TOPLEFT", (i - 1) * 2 * (w + 10), 0)
        label:SetText(kind == "favs" and "Favorites on the board:" or "Blocked on the board:")
        made = made + 1
        local dd = ns.ChoiceDropDown("DraftPickListMode" .. made, parent, math.min(170, 2 * w - 20),
            function() return ns.LIST_MODES[kind] end, function() return ns.ListMode(kind) end,
            function(v) ns.SetListMode(kind, v) end)
        dd:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -16, -2)
        modes[#modes + 1] = { dd = dd, kind = kind }
    end
    local first
    for i, l in ipairs({ { "favs", "Favorite players", ns.UnfavoriteCharacter }, { "favGuilds", "Favorite guilds", ns.UnfavoriteGuild },
        { "chars", "Blocked players", ns.UnblockCharacter }, { "guilds", "Blocked guilds", ns.UnblockGuild } }) do
        local box = List(parent, (i - 1) * (w + 10), w, n, l[1], l[2], l[3])
        first = first or box
    end
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", first, "BOTTOMLEFT", 2, -8)
    label:SetText("Add a player (Name or Name-Realm) or a guild:")
    local edit = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    edit:SetSize(160, 20)
    edit:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 6, -4)
    edit:SetAutoFocus(false)
    edit:SetScript("OnEnterPressed", edit.ClearFocus)
    edit:SetScript("OnEscapePressed", edit.ClearFocus)
    local prev = edit
    for _, b in ipairs({ { "Favorite", 72, ns.FavoriteCharacter }, { "Fav guild", 76, ns.FavoriteGuild },
        { "Block", 60, ns.BlockCharacter }, { "Block guild", 86, ns.BlockGuild } }) do
        local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        button:SetSize(b[2], 22)
        button:SetPoint("LEFT", prev, "RIGHT", 6, 0)
        button:SetText(b[1])
        button:SetScript("OnClick", function()
            local text = edit:GetText()
            if text:match("%S") then b[3](text); edit:SetText("") end
            edit:ClearFocus()
        end)
        prev = button
    end
end

local ABOUT = "Favorites are players and guilds you'd group with again; blocked players and guilds, ones you "
    .. "won't (players on your ignore list count as blocked). When entries disagree about a player, a blocked "
    .. "player beats a favorite player, who beats a blocked guild, which beats a favorite guild. The dropdowns set how each shows on the board and in the Group "
    .. "Finder: hidden (or only favorites shown), bumped by the Fav/Block weight in Weights, last (or first) in "
    .. "the list, or only in the tooltip. Blocked players' whispers get no Inv or Reply. When your group splits up "
    .. "after a dungeon, Draft Pick asks about the players you ran with. Kept on this computer for all your "
    .. "characters and never sent to anyone."
local HOW = "Right-click a row on Form, Join or Merge, or in the whisper panel, to favorite or block that player "
    .. "or their guild. A guild is known once you've seen one of its members (target, mouseover, /who)."

function ns.CreateBlockPage()
    page = CreateFrame("Frame")
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Favorites and blocks")
    local note = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    note:SetWidth(600)
    note:SetJustifyH("LEFT")
    note:SetText(ABOUT .. " " .. HOW)
    offNote = page:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    offNote:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -16)
    offNote:SetText("Favorites and block lists are off: turn them on in the Advanced page (/draft advanced).")
    body = CreateFrame("Frame", nil, page)
    body:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -14)
    body:SetSize(600, 360)
    Lists(body, 600, ROWS)
    page:SetScript("OnShow", Refresh)
    ns.OnBlocksChanged(Refresh)
    ns.OnFeature(function(key) if key == "blocks" then Refresh() end end)
    handle = ns.AddSettingsPage(page, "Favorites and blocks")
end

function ns.OpenBlockPage() ns.OpenSettingsPage(handle) end

-- The board's Fav/Block tab: the same lists on a cover over the board's rows.
function ns.ShowBoardLists(board, show)
    if not show then
        if cover then cover:Hide() end
        return
    end
    if not cover then
        cover = ns.BoardCover(board, "Draft Pick: favorites and blocks (all your characters)")
        local note = cover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        note:SetPoint("TOPLEFT", cover.title, "BOTTOMLEFT", 0, -4)
        note:SetWidth(board:GetWidth() - 28 - 36) -- the title starts right of the icon
        note:SetJustifyH("LEFT")
        note:SetText(HOW)
        local holder = CreateFrame("Frame", nil, cover)
        holder:SetPoint("TOPLEFT", note, "BOTTOMLEFT", -36, -10) -- under the icon, the full width
        holder:SetSize(board:GetWidth() - 28, 10)
        Lists(holder, board:GetWidth() - 28, math.max(6, math.floor((board:GetHeight() - 160 - TOP) / ROW_H)))
    end
    cover:Show()
    Refresh()
end

-- The right-click menu: Favorite or Unfavorite, Block or Unblock each of names (a player, or a
-- group's members), and the same for their guild when it's known. One click changes one name.
local menu, menuNames
local function Item(text, fn, level)
    local info = UIDropDownMenu_CreateInfo()
    info.text, info.notCheckable, info.func = text, true, fn
    UIDropDownMenu_AddButton(info, level)
end

local function MenuInit(_, level)
    for _, name in ipairs(menuNames or {}) do
        local full = ns.FullName(name)
        if full then
            local short = full:match("^[^-]+") or full
            if ns.IsFavoriteCharacter(full) then Item("Unfavorite " .. short, function() ns.UnfavoriteCharacter(full) end, level)
            else Item("Favorite " .. short, function() ns.FavoriteCharacter(full) end, level) end
            if ns.IsBlockedCharacter(full) then Item("Unblock " .. short, function() ns.UnblockCharacter(full) end, level)
            else Item("Block " .. short, function() ns.BlockCharacter(full) end, level) end
            local g = ns.GuildOf(full)
            if g then
                if ns.IsFavoriteGuild(g) then Item("Unfavorite guild <" .. g .. ">", function() ns.UnfavoriteGuild(g) end, level)
                else Item("Favorite guild <" .. g .. ">", function() ns.FavoriteGuild(g) end, level) end
                if ns.IsBlockedGuild(g) then Item("Unblock guild <" .. g .. ">", function() ns.UnblockGuild(g) end, level)
                else Item("Block guild <" .. g .. ">", function() ns.BlockGuild(g) end, level) end
            end
        end
    end
    Item(CANCEL or "Cancel", function() CloseDropDownMenus() end, level)
end

function ns.ShowBlockMenu(names)
    if not ns.Feature("blocks") or not names or #names == 0 then return end
    menu = menu or CreateFrame("Frame", "DraftPickBlockMenu", UIParent, "UIDropDownMenuTemplate")
    menuNames = names
    UIDropDownMenu_Initialize(menu, MenuInit, "MENU")
    ToggleDropDownMenu(1, nil, menu, "cursor", 0, 0)
end
