-- Draft Pick: the Block list settings page (/draft blocks) and the right-click menu on board
-- and whisper rows (Block or Unblock that player, or their guild once Draft Pick has seen
-- it). Both do nothing while the block lists flag is off (Advanced.lua).
local _, ns = ...

local ROWS, ROW_H = 12, 18
local page, handle, body, offNote
local lists = {}

local function RefreshList(box)
    local entries = ns.BlockList()[box.kind]
    box.offset = math.max(0, math.min(box.offset, #entries - ROWS))
    box.title:SetText(("%s (%d)"):format(box.label, #entries))
    for i, row in ipairs(box.rows) do
        local e = entries[box.offset + i]
        row.entry = e
        row:SetShown(e ~= nil)
        if e then
            local guild = box.kind == "chars" and e.guild
            row.text:SetText(e.name .. (guild and ("  |cff999999<" .. guild .. ">|r") or ""))
        end
    end
    box.empty:SetShown(#entries == 0)
end

local function Refresh()
    if not page then return end
    local on = ns.Feature("blocks")
    body:SetShown(on)
    offNote:SetShown(not on)
    if on then for _, box in ipairs(lists) do RefreshList(box) end end
end

-- One list (characters or guilds), each row with a Remove button, and a box to add one.
local function List(x, kind, label, addText, add, remove)
    local box = CreateFrame("Frame", nil, body, "BackdropTemplate")
    box:SetPoint("TOPLEFT", body, "TOPLEFT", x, 0)
    box:SetSize(290, 30 + ROWS * ROW_H)
    box:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    box:SetBackdropColor(0, 0, 0, 0.5)
    box.kind, box.label, box.offset, box.rows = kind, label, 0, {}
    box.title = box:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    box.title:SetPoint("TOPLEFT", 10, -8)
    box.empty = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    box.empty:SetPoint("TOPLEFT", 10, -30)
    box.empty:SetText("None yet.")
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, box)
        row:SetSize(272, ROW_H)
        row:SetPoint("TOPLEFT", 10, -26 - (i - 1) * ROW_H)
        row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT")
        row.text:SetWidth(200)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        b:SetSize(64, ROW_H - 2)
        b:SetPoint("RIGHT")
        b:SetText("Remove")
        b:SetScript("OnClick", function() if row.entry then remove(row.entry.name) end end)
        box.rows[i] = row
    end
    box:EnableMouseWheel(true)
    box:SetScript("OnMouseWheel", function(self, delta) self.offset = self.offset - delta * 3; RefreshList(self) end)
    local edit = CreateFrame("EditBox", nil, body, "InputBoxTemplate")
    edit:SetSize(200, 20)
    edit:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 8, -8)
    edit:SetAutoFocus(false)
    local addButton = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
    addButton:SetSize(76, 22)
    addButton:SetPoint("LEFT", edit, "RIGHT", 6, 0)
    addButton:SetText(addText)
    local function Add()
        local text = edit:GetText()
        if text:match("%S") then add(text); edit:SetText("") end
        edit:ClearFocus()
    end
    addButton:SetScript("OnClick", Add)
    edit:SetScript("OnEnterPressed", Add)
    edit:SetScript("OnEscapePressed", edit.ClearFocus)
    lists[#lists + 1] = box
end

function ns.CreateBlockPage()
    page = CreateFrame("Frame")
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Block list")
    local note = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    note:SetWidth(600)
    note:SetJustifyH("LEFT")
    note:SetText("Players and guilds you won't group with: marked red on the board and in the Group Finder, never proposed, "
        .. "and their whispers get no Inv or Reply. Players on your ignore list count too. Kept on this computer for all "
        .. "your characters and never sent to anyone. Right-click a row on the board or in the whisper panel to block "
        .. "that player or their guild. A guild is known once you've seen one of its members (target, mouseover, /who).")
    offNote = page:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    offNote:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -16)
    offNote:SetText("Block lists are off: turn them on in the Advanced page (/draft advanced).")
    body = CreateFrame("Frame", nil, page)
    body:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -14)
    body:SetSize(600, 300)
    List(0, "chars", "Characters", "Block", ns.BlockCharacter, ns.UnblockCharacter)
    List(306, "guilds", "Guilds", "Block guild", ns.BlockGuild, ns.UnblockGuild)
    page:SetScript("OnShow", Refresh)
    ns.OnBlocksChanged(Refresh)
    ns.OnFeature(function(key) if key == "blocks" then Refresh() end end)
    handle = ns.AddSettingsPage(page, "Block list")
end

function ns.OpenBlockPage() ns.OpenSettingsPage(handle) end

-- The right-click menu: Favorite or Unfavorite, Block or Unblock each of names (a player, or a
-- group's members), and their guild when it's known. One click changes one name.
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
            if ns.IsFavorite(full) then Item("Unfavorite " .. short, function() ns.UnfavoriteCharacter(full) end, level)
            else Item("Favorite " .. short, function() ns.FavoriteCharacter(full) end, level) end
            if ns.IsBlockedCharacter(full) then Item("Unblock " .. short, function() ns.UnblockCharacter(full) end, level)
            else Item("Block " .. short, function() ns.BlockCharacter(full) end, level) end
            local g = ns.GuildOf(full)
            if g then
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
