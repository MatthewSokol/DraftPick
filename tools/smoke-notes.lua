-- Favorites and blocks from Memberries (Notes.lua with the real Blocks.lua and Advanced.lua): its standing decides, your own
-- entries still count, and Favorite or Block only open its card.
UnitName = function() return "Ann", "Lee" end
GetNormalizedRealmName = function() return "" end
IsInGroup, IsInRaid = function() return false end, function() return false end
GetNumSubgroupMembers = function() return 0 end
UnitExists = function() return false end
C_FriendList = { IsIgnored = function() return false end }
for _, e in ipairs({ "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "NAME_PLATE_UNIT_ADDED", "WHO_LIST_UPDATE", "GROUP_ROSTER_UPDATE" }) do KNOWN_EVENTS[e] = true end
time = function() return 500 end
local INSTALLED = false
C_AddOns = { IsAddOnLoaded = function() return false end, GetAddOnInfo = function(n) return n, n, "", false, INSTALLED and "DISABLED" or "MISSING" end }
local NOTED, CARD, TAG, ASKED, ONCHANGE = {}, nil, nil, 0, nil
local M = { API = 1,
  GetPerson = function(who) ASKED = ASKED + 1; return NOTED[who.first] end,
  SuggestNote = function(who, tag) CARD = who.first .. " " .. (who.surname or "-") .. " " .. tag; return true end,
  RegisterTag = function(_, key, text, w) TAG = { key, text, w }; return true end,
  RegisterCallback = function(fn) ONCHANGE = fn end }
DraftPickDB = {}
local CLOCK = 1; GetTime = function() return CLOCK end
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Readable = function() return true end
ns.IsDemo = function() return DEMO end
local SAID = {}; ns.Print = function(t) SAID[#SAID + 1] = t end
LOAD_FILES({ "Advanced.lua", "Blocks.lua", "Notes.lua" }, ns)

EXPECT("1.1 without it: the lists are off until you turn them on", not ns.Feature("blocks") and ns.NotesState() == "missing" and ns.PlayerLists() == "own")
ns.SetFeature("blocks", true)
ns.BlockCharacter("Bob Stone"); EXPECT("1.2 Draft Pick's own list as before, and a tip", ns.BlockedWhy("Bob Stone") == "blocked" and SAID[#SAID]:find("^tip: Memberries"), SAID[#SAID])
local n = #SAID; ns.BlockCharacter("Cat Hill"); EXPECT("1.3 the tip comes once", #SAID == n + 1)
INSTALLED = true; EXPECT("1.4 turned off: said so", ns.NotesText():find("turned off") ~= nil)

Memberries = M; DraftPickDB.features = nil; FIRE("PLAYER_LOGIN")
EXPECT("2.1 installed: on by itself, from your notes", ns.Feature("blocks") and ns.UsingNotes() and ns.PlayerLists() == "notes")
NOTED.Dee = { surname = "Moor", standing = "Hostile", items = {} }
NOTED.Eve = { surname = "Low", standing = "Friendly", items = {} }
NOTED.Fay = { surname = "Ray", standing = "Unfriendly", items = { { label = "bad dps", s = -1 } } }
NOTED.Gus = { surname = "Pike", standing = "Unfriendly", items = { { label = "won't group again", s = -1 }, { label = "great tank", s = 1 } } }
NOTED.Hal = { standing = "Hated", items = {} }
NOTED.Ivy = { surname = "Oak", standing = "Exalted", kos = true, items = {} }
EXPECT("2.2 Hostile is blocked, and says why", ns.BlockedWhy("Dee Moor") == "Hostile (Memberries)", ns.BlockedWhy("Dee Moor"))
EXPECT("2.3 Friendly is a favorite", ns.IsFavorite("Eve Low") and not ns.IsBlocked("Eve Low"))
EXPECT("2.4 one small complaint is neither", ns.ListStatus("Fay Ray") == nil)
EXPECT("2.5 your own word counts however long ago", ns.IsBlocked("Gus Pike"))
EXPECT("2.6 a first name alone may be someone else", ns.ListStatus("Hal Berry") == nil)
EXPECT("2.7 kill on sight is blocked, whatever the standing", ns.BlockedWhy("Ivy Oak") == "kill on sight (Memberries)")
EXPECT("2.8 your own entries still count", ns.BlockedWhy("Bob Stone") == "blocked")
local before = ASKED; for _ = 1, 50 do ns.ListStatus("Dee Moor"); ns.ListStatus("Nobody Here") end
EXPECT("2.9 each player is looked up once", ASKED == before + 1, ASKED - before)

ns.BlockCharacter("Jon Snow")
EXPECT("3.1 Block opens its card with the tag ticked, and saves nothing", CARD == "Jon Snow dpnever" and TAG[2] == "won't group again" and not ns.IsBlocked("Jon Snow") and not ns.IsBlockedCharacter("Jon Snow"), CARD)
ns.BlockCharacter("Bob Stone"); ONCHANGE(); ONCHANGE(); RUN_TIMERS()
EXPECT("3.2 something else was saved: the own entry stays", ns.IsBlockedCharacter("Bob Stone"))
NOTED.Bob = { surname = "Stone", standing = "Hostile", items = {} }; ONCHANGE(); RUN_TIMERS()
EXPECT("3.3 saved there: it comes off our list, still blocked", not ns.IsBlockedCharacter("Bob Stone") and ns.BlockedWhy("Bob Stone") == "Hostile (Memberries)")
local tour = M.GetPerson; M.GetPerson = function() end; ns.SetPlayerLists("notes"); ns.ListStatus("Dee Moor"); M.GetPerson = tour
CLOCK = CLOCK + 60; EXPECT("3.5 asked during Memberries' tour: right again after it", ns.IsBlocked("Dee Moor"))
DEMO = true; EXPECT("3.4 never in the tour", not ns.UsingNotes()); DEMO = nil

ns.SetPlayerLists("own"); EXPECT("4.1 your choice: only our lists, still on", ns.Feature("blocks") and not ns.IsBlocked("Dee Moor") and ns.IsBlocked("Cat Hill"))
ns.SetPlayerLists("notes"); ns.SetFeature("blocks", false); EXPECT("4.2 turned off stays off", not ns.Feature("blocks") and ns.ListStatus("Dee Moor") == nil)
M.GetPerson = function() error("broken") end; ns.SetFeature("blocks", true); ns.SetPlayerLists("notes")
EXPECT("4.3 an error there doesn't stop the board", ns.ListStatus("Dee Moor") == nil)
