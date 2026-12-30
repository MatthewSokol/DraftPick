-- Draft Pick: one-click invite and message for a solo player on the board.
-- Each click does exactly one thing for the player who clicked: one invite (Blizzard's own
-- invite action for that listing) or one whisper. Nothing repeats, queues or runs on its own.
local _, ns = ...

ns.DEFAULT_TEMPLATE = "Hi {name}! We're heading to {dungeon} and we need {need}. Want an invite?"

-- A real Group Finder listing's info, or nil (demo rows have ids below 1, which the game's
-- API rejects with an error).
function ns.SearchInfo(id)
    if type(id) ~= "number" or not ns.Readable(id) or id < 1 then return nil end
    return C_LFGList.GetSearchResultInfo(id)
end

local function Leader(id)
    local info = ns.SearchInfo(id)
    if type(info) ~= "table" or not ns.Readable(info) then return nil end
    local name = info.leaderName
    if not ns.Readable(name) or type(name) ~= "string" or name == "" then return nil end
    return name, info
end

-- Who a whisper to a listing goes to (with their realm, when it has one).
function ns.WhisperTarget(s) return Leader(s.id) or s.name end
local function DraftOnly(s) return s.dp == "only" end -- a Draft Pick listing (Listings.lua): no Group Finder listing behind it

local function Dungeon(info)
    local ids = type(info) == "table" and ns.Readable(info) and info.activityIDs
    local first = type(ids) == "table" and ns.Readable(ids) and ids[1]
    if not first or not ns.Readable(first) then return "a dungeon" end
    for _, id in ipairs(ids) do -- of several, one you ticked on the board
        if ns.Readable(id) and ns.DungeonPicked(id) then first = id; break end
    end
    local name = C_LFGList.GetActivityFullName and C_LFGList.GetActivityFullName(first)
    return (ns.Readable(name) and type(name) == "string" and name ~= "") and name or "a dungeon"
end

function ns.Template() return (DraftPickDB and DraftPickDB.template) or ns.DEFAULT_TEMPLATE end
-- Joining: the whisper to a group's leader. {role} is the seat you'd take.
ns.DEFAULT_JOIN_TEMPLATE = "Hi {name}! {mylevel} {myclass} here, I can {role} for {dungeon}. Room for me?"
function ns.JoinTemplate() return (DraftPickDB and DraftPickDB.joinTemplate) or ns.DEFAULT_JOIN_TEMPLATE end
local ROLE_WORD = { TANK = "tank", HEALER = "heal", DAMAGER = "DPS" }

-- Fill {name}, {need} (Need.lua), {class}, {level} and {dungeon} for one listing (a group: its leader), and
-- for the join template also {myclass}, {mylevel} and {role} (the seat you would take).
function ns.FillTemplate(s, info)
    local short = (s.name or ""):match("^[^-]+") or "there"
    local _, myClass = UnitClass("player")
    local out = (s.group and ns.JoinTemplate() or ns.Template()):gsub("{(%a+)}", function(k)
        if k == "myclass" then return ns.ClassWord(myClass) end
        if k == "mylevel" then return tostring(UnitLevel("player")) end
        if k == "role" then return ROLE_WORD[s.role or ""] or "join" end
        if k == "name" then return short end
        if k == "class" then return ns.ClassWord(s.class) end
        if k == "need" and not s.group then return ns.NeedText(s) end
        if k == "level" then return tostring(s.level) end
        if k == "dungeon" then return Dungeon(info or (DraftOnly(s) and { activityIDs = s.activities } or nil)) end
    end)
    return out
end

-- How the Msg button works (a dropdown in the settings): "send" whispers the filled
-- template at once; "edit" opens the whisper box with it, for you to change and send.
function ns.MsgMode() return (DraftPickDB and DraftPickDB.msgMode) or "send" end

-- Opens the whisper box to a player (as the game's own Whisper does), with text in it if
-- given. Sends nothing.
function ns.OpenWhisper(name, text)
    if ns.DemoBlocks("no whisper opened") then return end
    local tell = (ChatFrameUtil and ChatFrameUtil.SendTell) or ChatFrame_SendTell
    tell(name)
    local box = text and ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if box then box:Insert(text) end
end

function ns.Invite(s)
    if ns.DemoBlocks("nobody invited") then return end
    if DraftOnly(s) then return ns.InviteName(s.name) end
    local _, invite = LFGBrowseUtil_GetInviteActionForResult(s.id)
    if not invite then
        return ns.Print("can't invite: the listing is gone, or you aren't the group's leader or assistant.")
    end
    invite()
    ns.Log("basic", "invited a " .. s.class:lower() .. ".")
end

function ns.Message(s)
    if ns.DemoBlocks("nothing whispered") then return end
    local name, info = Leader(s.id)
    if DraftOnly(s) then name = s.name end
    if not name then return ns.Print("can't message: the listing is gone.") end
    local text = ns.FillTemplate(s, info)
    if ns.MsgMode() == "edit" then return ns.OpenWhisper(name, text) end
    SendChatMessage(text, "WHISPER", nil, name)
end

-- One whisper to a player by name (the whisper panel's Reply), as the Msg mode says.
function ns.Whisper(name, text)
    if ns.DemoBlocks("nothing whispered") then return end
    if ns.MsgMode() == "edit" then return ns.OpenWhisper(name, text) end
    SendChatMessage(text, "WHISPER", nil, name)
end

-- One roll on one item: 1 Need, 2 Greed, 0 Pass (Drops.lua).
function ns.RollLoot(id, kind)
    if ns.DemoBlocks("nothing rolled") then return end
    RollOnLoot(id, kind)
end

-- One congratulation, in party chat or as a whisper: a click on the congratulations window.
function ns.Congratulate(name, link, channel)
    if ns.DemoBlocks("nothing said") then return end
    local text = ("Grats on %s, %s!"):format(link, name:match("^[^-]+") or name)
    SendChatMessage(text, channel, nil, channel == "WHISPER" and name or nil)
end

-- One invite to a player by name (the whisper panel's Inv).
function ns.InviteName(name)
    if ns.DemoBlocks("nobody invited") then return end
    local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
    invite(name)
    ns.Log("basic", "invited " .. name .. ".")
end
