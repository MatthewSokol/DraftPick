-- Draft Pick 2.0 (DESIGN 23), dev builds only until it's complete: the Who tab. The game's own player
-- search (/who) with the board's rows: who's online, by name, level, class, race or zone. One click, one
-- search; Msg only opens the whisper box (these players aren't looking for a group), Inv invites one.
local _, ns = ...

local COLS = { { "Class", 8, 36, "class" }, { "Name", 46, 112, "name" }, { "Lvl", 160, 28, "level" }, { "Race", 190, 62, "race" },
    { "Zone", 254, 102, "zone" }, { "Guild", 358, 102, "guild" } }
local TOP, ROW_H, MOST = 92, 18, 50 -- the game gives at most 50 players
local cover, note, empty, edit, zones
local rows, heads, drops, players, offset, total, asked = {}, {}, {}, {}, 0, 0, false
local sort = { key = "level", reverse = true }
local picked = { class = {}, race = {}, zone = {} } -- what to search for; none picked: all

local function Classes()
    local out = {}
    for _, id in ipairs(C_SpecializationInfo and C_SpecializationInfo.GetAllClassIDs and C_SpecializationInfo.GetAllClassIDs() or {}) do
        local name = GetClassInfo(id)
        if name then out[#out + 1] = { value = id, text = name } end
    end
    return out
end
local function Races()
    local out = {}
    for _, r in ipairs(C_FriendList.GetWhoRaceFilters and C_FriendList.GetWhoRaceFilters() or {}) do out[#out + 1] = { value = r.ID, text = r.name } end
    return out
end
-- The world's continents with their zones, as the game's own Who filter offers them: { name, { { value, text } } }.
local function Zones()
    if zones then return zones end
    local function Kids(map)
        local out = {}
        for _, c in ipairs(C_Map.GetMapChildrenInfo(map) or {}) do if C_Map.IsMapValidForNavBarDropdown(c.mapID) then out[#out + 1] = c end end
        return out
    end
    local function Leaves(map, into)
        for _, c in ipairs(Kids(map)) do
            if #Kids(c.mapID) > 0 then Leaves(c.mapID, into) else into[#into + 1] = { value = c.mapID, text = c.name } end
        end
    end
    local here = C_Map.GetBestMapForUnit("player") or C_Map.GetFallbackWorldMapID()
    local world = here and MapUtil.GetMapParentInfo(here, Enum.UIMapType.World, true)
    if not world then return {} end
    zones = {}
    for _, c in ipairs(Kids(world.mapID)) do
        local list = {}
        Leaves(c.mapID, list)
        if #list == 0 then list[1] = { value = c.mapID, text = c.name } end
        zones[#zones + 1] = { c.name, list }
    end
    for _, z in ipairs(zones) do table.sort(z[2], function(a, b) return a.text < b.text end) end
    return zones
end

-- What the game wants: the classes and races to leave out, and the zones to look in.
local function Filters()
    local out = { classIDs = {}, raceIDs = {}, uiMapIDs = {} }
    for key, all in pairs({ class = Classes, race = Races }) do
        if next(picked[key]) then
            local into = key == "class" and out.classIDs or out.raceIDs
            for _, c in ipairs(all()) do if not picked[key][c.value] then into[#into + 1] = c.value end end
        end
    end
    for id in pairs(picked.zone) do out.uiMapIDs[#out.uiMapIDs + 1] = id end
    return out
end
ns.WhoFilters = Filters

-- A class, race or zone to search for, on or off; id 0: all of them.
function ns.ToggleWhoPick(kind, id)
    if id == 0 then picked[kind] = {} else picked[kind][id] = not picked[kind][id] or nil end
end

local ALL = { class = "All classes", race = "All races", zone = "All zones" }
local function PickText(kind)
    local n, one = 0, nil
    local function Count(list) for _, c in ipairs(list) do if picked[kind][c.value] then n, one = n + 1, c.text end end end
    if kind == "zone" then for _, z in ipairs(next(picked.zone) and Zones() or {}) do Count(z[2]) end
    else Count(kind == "class" and Classes() or Races()) end
    return n == 0 and ALL[kind] or n == 1 and one or (n .. " picked")
end

local SORTS = { name = "name", class = "class", race = "race", zone = "zone", guild = "guild", level = "level" }
local function Sort()
    local key = SORTS[sort.key]
    table.sort(players, function(a, b)
        local x, y = a[key], b[key]
        if x == y then return a.name < b.name end
        if x == "" or y == "" then return y == "" end -- no guild: last, either way
        if sort.reverse then return x > y end
        return x < y
    end)
end

local function Text(v) return ns.Readable(v) and type(v) == "string" and v or "" end
local function Read()
    players = {}
    local n, all = C_FriendList.GetNumWhoResults()
    total = all or n or 0
    for i = 1, n or 0 do
        local w = C_FriendList.GetWhoInfo(i)
        local name = type(w) == "table" and Text(w.fullName) or ""
        if name ~= "" then
            players[#players + 1] = { name = name, class = Text(w.filename), className = Text(w.classStr), level = ns.Readable(w.level) and w.level or 0,
                race = Text(w.raceStr), zone = Text(w.area), guild = Text(w.fullGuildName) }
        end
    end
    Sort()
end
function ns.WhoPlayers() return players end

local function Draw()
    if not (cover and cover:IsShown()) then return end
    offset = math.max(0, math.min(offset, #players - #rows))
    local keep = ns.ListMode("blocks")
    for i, row in ipairs(rows) do
        local p = players[offset + i]
        row.player = p
        row:SetShown(p ~= nil)
        if p then
            local kind = ns.ListStatus(p.name)
            local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[p.class]
            local tc = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[p.class]
            row.icon:SetShown(tc ~= nil)
            if tc then row.icon:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
            row.cells[1]:SetText(tc and "" or p.className)
            row.cells[2]:SetText((kind == "fav" and ns.STAR or "") .. ns.DisplayName(p.name))
            row.cells[2]:SetTextColor(c and c.r or 1, c and c.g or 1, c and c.b or 1)
            row.cells[3]:SetText(p.level)
            row.cells[4]:SetText(p.race)
            row.cells[5]:SetText(p.zone)
            row.cells[6]:SetText(p.guild)
            row.blocked:SetShown(kind == "block")
            row.fav:SetShown(kind == "fav")
            local me = ns.IsMe(p.name)
            local off = kind == "block" and (keep == "bottom" or keep == "hide") -- as on the board: nothing to send
            row.msg:SetShown(not me); row.inv:SetShown(not me)
            row.msg:SetEnabled(not off); row.inv:SetEnabled(not off)
            row.off = off
        end
    end
    for _, col in ipairs(COLS) do
        local on = col[4] == sort.key
        heads[col[4]].text:SetText(col[1] .. (on and (sort.reverse and " ^" or " v") or ""))
        if on then heads[col[4]].text:SetTextColor(1, 1, 1) else heads[col[4]].text:SetTextColor(1, 0.82, 0) end
    end
    note:SetText(#players == 0 and "Everyone online, whether or not they're looking for a group."
        or total > #players and ("%d players online match, the game shows %d. Narrow the search to see the others."):format(total, #players)
        or ("%d players online match."):format(#players))
    empty:SetShown(#players == 0)
    empty:SetText(asked and "Nobody found." or "Type a name, a level range (15-20) or a guild, or pick a class or zone, then Search.")
    for kind, dd in pairs(drops) do UIDropDownMenu_SetText(dd, PickText(kind)) end
end

local function Search()
    edit:ClearFocus()
    ns.FinderTry("who", ns.FinderWho(edit:GetText() or "", Filters()))
end

local function Cell(parent, col, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("LEFT", parent, "LEFT", col[2], 0)
    fs:SetWidth(col[3])
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function Tint(row, r, g, b, a)
    local t = row:CreateTexture(nil, "BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(r, g, b, a)
    return t
end

local function MakeRow(i, width)
    local row = CreateFrame("Button", nil, cover)
    row:SetSize(width, ROW_H)
    row:SetPoint("TOPLEFT", 4, -TOP - (i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.blocked, row.fav = Tint(row, 0.8, 0.1, 0.1, 0.25), Tint(row, 1, 0.82, 0, 0.12)
    row.cells = {}
    for c, col in ipairs(COLS) do row.cells[c] = Cell(row, col, "GameFontHighlightSmall") end
    row.icon = row:CreateTexture(nil, "OVERLAY")
    row.icon:SetSize(14, 14)
    row.icon:SetPoint("LEFT", 14, 0)
    row.icon:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
    local function Act(label, x, tip, fn)
        local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        b:SetSize(38, ROW_H - 2)
        b:SetPoint("LEFT", x, 0)
        b:SetText(label)
        b:SetNormalFontObject("GameFontHighlightSmall")
        b:SetScript("OnClick", function(self)
            if not row.player then return end
            fn(row.player.name)
            self:Disable()
            C_Timer.After(1.5, Draw) -- a short lockout stops a double click
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(tip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    row.msg = Act("Msg", 464, "Open a whisper to this player. Nothing is sent until you do.", function(name) ns.OpenWhisper(name) end)
    row.inv = Act("Inv", 504, "Invite this player to your group.", ns.InviteName)
    row:RegisterForClicks("RightButtonUp")
    row:SetScript("OnClick", function(self)
        local p = self.player
        if p then ns.ShowRowMenu({ name = p.name, off = self.off or nil, invite = not ns.IsMe(p.name) and function() ns.InviteName(p.name) end or nil }) end
    end)
    row:SetScript("OnEnter", function(self)
        local p = self.player
        if not p then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.DisplayName(p.name), 1, 1, 1)
        GameTooltip:AddLine(("Level %d %s %s"):format(p.level, p.race, p.className))
        if p.guild ~= "" then GameTooltip:AddLine("<" .. p.guild .. ">", 0.6, 0.6, 0.6) end
        GameTooltip:AddLine(p.zone, 0.7, 0.7, 0.7)
        local _, lines = ns.ListsOf({ p.name })
        ns.ListTooltipLines(GameTooltip, lines)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:Hide()
    return row
end

-- All, then a tick for each; zones one level down, under their continent.
local function Menu(kind)
    return function(_, level, continent)
        local function Add(c, all)
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.func = c.text, function()
                ns.ToggleWhoPick(kind, c.value)
                if all then CloseDropDownMenus() end
                Draw()
            end
            info.isNotRadio, info.keepShownOnClick, info.notCheckable, info.checked = true, not all, all or false, picked[kind][c.value] == true
            UIDropDownMenu_AddButton(info, level)
        end
        if level == 2 then
            for _, z in ipairs(Zones()) do if z[1] == continent then for _, c in ipairs(z[2]) do Add(c) end end end
            return
        end
        Add({ value = 0, text = ALL[kind] }, true)
        for _, c in ipairs(kind == "class" and Classes() or kind == "race" and Races() or {}) do Add(c) end
        if kind ~= "zone" then return end
        for _, z in ipairs(Zones()) do
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.hasArrow, info.menuList, info.notCheckable, info.keepShownOnClick = z[1], true, z[1], true, true
            UIDropDownMenu_AddButton(info, level)
        end
    end
end

local function Create(board)
    cover = ns.BoardCover(board, "Who's online")
    note = cover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", cover.title, "BOTTOMLEFT", 0, -4)
    edit = CreateFrame("EditBox", nil, cover, "InputBoxTemplate")
    edit:SetSize(140, 20)
    edit:SetPoint("TOPLEFT", 16, -46)
    edit:SetAutoFocus(false)
    edit:SetScript("OnEnterPressed", Search)
    edit:SetScript("OnEscapePressed", edit.ClearFocus)
    local prev = edit
    for i, d in ipairs({ { "class", "Class", 84 }, { "race", "Race", 76 }, { "zone", "Zone", 84 } }) do
        local dd = CreateFrame("Frame", "DraftPickWho" .. d[2] .. "DropDown", cover, "UIDropDownMenuTemplate")
        UIDropDownMenu_SetWidth(dd, d[3])
        UIDropDownMenu_Initialize(dd, Menu(d[1]))
        dd:SetPoint("LEFT", prev, "RIGHT", i == 1 and -8 or -28, i == 1 and -2 or 0)
        drops[d[1]], prev = dd, dd
    end
    local go = CreateFrame("Button", nil, cover, "UIPanelButtonTemplate")
    go:SetSize(62, 22)
    go:SetPoint("TOPRIGHT", -8, -45)
    go:SetText("Search")
    go:SetNormalFontObject("GameFontNormalSmall")
    go:SetScript("OnClick", Search)
    local width = board:GetWidth() - 16
    local head = CreateFrame("Frame", nil, cover)
    head:SetSize(width, ROW_H)
    head:SetPoint("TOPLEFT", 4, -TOP + ROW_H)
    for _, col in ipairs(COLS) do
        local h = CreateFrame("Button", nil, head)
        h:SetPoint("LEFT", col[2], 0)
        h:SetSize(col[3], ROW_H)
        h.text = Cell(head, col, "GameFontNormalSmall")
        h:SetScript("OnClick", function()
            sort = { key = col[4], reverse = sort.key == col[4] and not sort.reverse or false }
            Sort(); Draw()
        end)
        heads[col[4]] = h
    end
    for i = 1, math.min(MOST, math.floor((board:GetHeight() - ns.BAR_HEIGHT - TOP - 14) / ROW_H)) do rows[i] = MakeRow(i, width) end
    empty = cover:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    empty:SetPoint("TOP", 0, -TOP - 40)
    empty:SetWidth(width - 60)
    cover:EnableMouseWheel(true)
    cover:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta * 3; Draw() end)
    -- While this is open, answers come here rather than to chat, as on Blizzard's page.
    cover:SetScript("OnShow", function() C_FriendList.SetWhoToUi(true) end)
    cover:SetScript("OnHide", function() C_FriendList.SetWhoToUi(false) end)
    C_FriendList.SetWhoToUi(true)
end

function ns.ShowBoardWho(board, show)
    if not show then
        if cover then cover:Hide() end
        return
    end
    if not cover then Create(board); Read() end
    cover:Show()
    Draw()
end

local watch = CreateFrame("Frame")
watch:RegisterEvent("WHO_LIST_UPDATE")
watch:SetScript("OnEvent", function()
    if not ns.Embedded() then return end
    asked, offset = true, 0
    Read()
    Draw()
    -- /who in chat with many answers: the game opens its window for them. Show them there.
    C_Timer.After(0, function() if ns.WindowWants() and ns.BoardView() ~= "who" then ns.SetView("who") end end)
end)
