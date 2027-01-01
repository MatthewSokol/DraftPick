-- Draft Pick: the right-click menu on a board or whisper panel row. Whisper opens the
-- conversation with that player (nothing is sent), Invite invites them and Send message
-- whispers the filled-in template: one click, one action, one player. With the favorites and
-- block lists feature it also changes your lists.
local _, ns = ...

local menu, target
local function Item(text, fn, level, more)
    local info = UIDropDownMenu_CreateInfo()
    info.text, info.notCheckable, info.func = text, true, fn
    for k, v in pairs(more or {}) do info[k] = v end
    UIDropDownMenu_AddButton(info, level)
end

-- Favorite or Unfavorite, Block or Unblock each of names (a player, or a group's members),
-- and the same for their guild when it's known. One click changes one name.
local function ListItems(names, level)
    local more = ns.UsingNotes() and "..." or "" -- opens Memberries' card (Notes.lua)
    for _, name in ipairs(names) do
        local full = ns.FullName(name)
        if full then
            local short = name:match("^[^-]+") or name
            if ns.IsFavoriteCharacter(full) then Item("Unfavorite " .. short, function() ns.UnfavoriteCharacter(name) end, level)
            else Item("Favorite " .. short .. more, function() ns.FavoriteCharacter(name) end, level) end
            if ns.IsBlockedCharacter(full) then Item("Unblock " .. short, function() ns.UnblockCharacter(name) end, level)
            else Item("Block " .. short .. more, function() ns.BlockCharacter(name) end, level) end
            local g = ns.GuildOf(full)
            if g then
                if ns.IsFavoriteGuild(g) then Item("Unfavorite guild <" .. g .. ">", function() ns.UnfavoriteGuild(g) end, level)
                else Item("Favorite guild <" .. g .. ">", function() ns.FavoriteGuild(g) end, level) end
                if ns.IsBlockedGuild(g) then Item("Unblock guild <" .. g .. ">", function() ns.UnblockGuild(g) end, level)
                else Item("Block guild <" .. g .. ">", function() ns.BlockGuild(g) end, level) end
            end
        end
    end
end

local function MenuInit(_, level)
    local t = target
    if not t then return end
    Item(t.name:match("^[^-]+") or t.name, nil, level, { isTitle = true })
    Item("Whisper", function() ns.OpenWhisper(t.name) end, level, { disabled = t.off })
    if t.invite then Item("Invite", t.invite, level, { disabled = t.off }) end
    if t.message then
        Item(ns.MsgMode() == "edit" and "Edit message" or "Send message", t.message, level,
            { disabled = t.off, tooltipTitle = "Whisper", tooltipText = t.text, tooltipOnButton = true })
    end
    if ns.Feature("blocks") then ListItems(t.names or { t.name }, level) end
    Item(CANCEL or "Cancel", function() CloseDropDownMenus() end, level)
end

-- t: { name (who Whisper goes to), names (for the lists; default: name), invite and message
-- (one action each, nil to leave out), text (what message whispers), off (blocked: greyed) }.
function ns.ShowRowMenu(t)
    if not t or type(t.name) ~= "string" or not ns.Readable(t.name) then return end
    menu = menu or CreateFrame("Frame", "DraftPickRowMenu", UIParent, "UIDropDownMenuTemplate")
    target = t
    CloseDropDownMenus() -- open on another row: move there, don't just close
    UIDropDownMenu_Initialize(menu, MenuInit, "MENU")
    ToggleDropDownMenu(1, nil, menu, "cursor", 0, 0)
end
