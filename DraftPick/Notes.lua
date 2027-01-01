-- Draft Pick: favorites and blocks from Memberries, an addon for notes on players (BACKLOG 47). With it
-- installed, a player's standing there decides who counts as a favorite or blocked; Draft Pick's own lists are
-- the other choice (the Fav/Block tab). Read through its public API only, and nothing is saved there by
-- itself: Favorite and Block open its note card with a tag ticked, and you click Save.
-- Draft Pick's own entries count either way, and guilds stay on Draft Pick's lists: that API has no guild notes.
local _, ns = ...

ns.NOTES_URL = "https://www.curseforge.com/wow/addons/memberries"
-- Its tags for the two buttons. They weigh enough to still count months later, as notes there fade with time.
local TAGS = { fav = { key = "dpagain", text = "would group again", w = 3 }, block = { key = "dpnever", text = "won't group again", w = -5 } }
local KIND = { Hated = "block", Hostile = "block", Friendly = "fav", Honored = "fav", Revered = "fav", Exalted = "fav" }

local function API()
    local m = _G.Memberries
    return type(m) == "table" and type(m.API) == "number" and type(m.GetPerson) == "function" and type(m.SuggestNote) == "function" and m or nil
end
-- "on", "old" (loaded without the API), "off" (installed, turned off) or "missing".
function ns.NotesState()
    if API() then return "on" end
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if loaded and loaded("Memberries") then return "old" end
    local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local ok, name, _, _, _, reason = pcall(info, "Memberries")
    return (ok and name and reason ~= "MISSING") and "off" or "missing"
end

-- Whether players come from Memberries: when it's there, unless you chose Draft Pick's own lists. Not in the tour.
function ns.UsingNotes()
    return DraftPickDB ~= nil and DraftPickDB.playerLists ~= "own" and API() ~= nil and not ns.IsDemo()
end
ns.LIST_SOURCES = {
    { value = "notes", text = "Memberries (recommended)", tip = "Your notes there decide: Friendly or better is a favorite; Hostile, worse or kill on sight is blocked." },
    { value = "own", text = "Draft Pick's own lists", tip = "Only the players you put on the lists here." },
}
function ns.PlayerLists() return ns.UsingNotes() and "notes" or "own" end

local EMPTY = 30 -- seconds "nothing noted" is kept: Memberries also says that during its tour, and tells nobody when it ends
local seen = {} -- by name: { kind, why }, or when it said nothing; their API reads every note for some names, and the board asks a lot
function ns.SetPlayerLists(v)
    if v == "notes" and ns.NotesState() ~= "on" then return end
    DraftPickDB.playerLists = v == "own" and "own" or nil
    if v == "own" then ns.SetFeature("blocks", true) end -- it was on by itself for Memberries
    seen = {}
    ns.BlocksChanged()
end

local function Identity(name)
    local n, realm = name:match("^(.-)%-([^%-]+)$")
    n = n or name
    local first, surname = n:match("^(%S+)%s+(.+)$")
    local mine = ns.MyRealm()
    return { first = first or n, surname = surname, realm = realm or (mine ~= "" and mine) or "Forever" } -- Forever has no realms; Memberries wants a word there
end

local function Judge(name)
    local who = Identity(name)
    local ok, p = pcall(API().GetPerson, who)
    if not ok or type(p) ~= "table" then return false end
    -- noted under a first name alone: may be someone else
    if (p.surname or ""):lower() ~= (who.surname or ""):lower() then return false end
    if p.kos then return { "block", "kill on sight (Memberries)" } end
    local kind = KIND[p.standing]
    for _, item in ipairs(p.items or {}) do -- your own word on it beats the sum of the notes
        if item.label == TAGS.block.text then kind = "block" break elseif item.label == TAGS.fav.text then kind = "fav" end
    end
    return kind and { kind, (p.standing or "noted") .. " (Memberries)" } or false
end

-- "block" or "fav" and why, from your notes; nil without any that count.
function ns.NoteStatus(name)
    if not ns.UsingNotes() or type(name) ~= "string" or not ns.Readable(name) then return nil end
    local s = seen[name]
    if s == nil or (type(s) == "number" and GetTime() - s > EMPTY) then
        s = Judge(name) or GetTime()
        seen[name] = s
    end
    if type(s) == "table" then return s[1], s[2] end
end

-- Favorite or Block with Memberries: its card for this player, with our tag ticked. Nothing is saved until you do.
local asked = {} -- players whose card we opened: once noted, they come off Draft Pick's own list
function ns.NotePlayer(name, kind)
    local m, tag = API(), TAGS[kind]
    if m.RegisterTag then m.RegisterTag("Draft Pick", tag.key, tag.text, tag.w) end
    if not m.SuggestNote(Identity(name), tag.key, "group") then return ns.Print("Memberries can't open its card right now.") end
    asked[name] = kind
    ns.Print("Memberries' card for " .. name .. " is open with \"" .. tag.text .. "\" ticked. Save there keeps it.")
end

local waiting = false
local function Changed()
    waiting, seen = false, {}
    for name, kind in pairs(asked) do
        if ns.NoteStatus(name) == kind then
            asked[name] = nil
            ns.DropOwnEntry(name)
        end
    end
    ns.BlocksChanged()
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    local m = API()
    if not (m and m.RegisterCallback) then return end
    m.RegisterCallback(function() -- notes shared by your group come in by the dozen: one refresh
        if waiting then return end
        waiting = true
        C_Timer.After(0.3, Changed)
    end)
end)

-- For the Fav/Block tab and page: where players come from, and what to do about it.
function ns.NotesText()
    if ns.UsingNotes() then
        return "Friendly or better there is a favorite; Hostile, worse or kill on sight is blocked. Entries below still count: click a player to move them over."
    end
    local state = ns.NotesState()
    if state == "on" then return "Memberries is ready: pick it to use the notes you keep there, with the reasons, instead of two bare lists." end
    if state == "off" then return "|cffff9933Memberries is installed but turned off.|r Turn it on to use your notes on players instead of these lists." end
    if state == "old" then return "|cffff9933Update Memberries|r to use your notes on players instead of these lists." end
    return "|cffff9933Better with Memberries:|r notes on why, one-click tags, and a reminder when you meet them again. Draft Pick then uses those."
end

-- Once, after a favorite or block of your own: there's a better place for it.
function ns.NotesTip()
    if DraftPickDB.notesTip or ns.IsDemo() or ns.NotesState() ~= "missing" then return end
    DraftPickDB.notesTip = true
    ns.Print("tip: Memberries, a free addon, keeps the reason too and reminds you when you meet them again. Draft Pick can use it instead of its own lists (/draft blocks).")
end
