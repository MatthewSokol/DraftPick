-- The right-click menu (RowMenu.lua): its entries, and that each does one action for one player.
local shown, sent, told, invited, demo = {}, {}, {}, {}, false
UIDropDownMenu_CreateInfo = function() return {} end
UIDropDownMenu_AddButton = function(info) shown[#shown + 1] = info; shown[info.text] = info end
local init
UIDropDownMenu_Initialize = function(_, fn) init = fn end
ToggleDropDownMenu = function(level, _, menu) shown = {}; init(menu, level) end
CloseDropDownMenus = function() end
ChatFrame_SendTell = function(name) told[#told + 1] = name end
SendChatMessage = function(text, kind, _, name) sent[#sent + 1] = kind .. " " .. name .. ": " .. text end
InviteUnit = function(name) invited[#invited + 1] = name end
LFGBrowseUtil_GetInviteActionForResult = function(id) return "x", function() invited[#invited + 1] = id end end
C_LFGList = { GetSearchResultInfo = function() return { leaderName = "Bob-Realm" } end }
UnitClass = function() return "Priest", "PRIEST" end
DraftPickDB = {}
local blocks = false
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Readable = function() return true end
ns.Feature = function() return blocks end
ns.DemoBlocks = function() return demo end
ns.FullName = function(n) return n end
ns.NeedText = function() return "a Mage" end
LOAD_FILES({ "Actions.lua", "RowMenu.lua" }, ns)

local function Labels()
  local out = {}
  for i, info in ipairs(shown) do out[i] = info.text end
  return table.concat(out, ", ")
end
local bob = { id = 5, name = "Bob-Realm", class = "MAGE", level = 20, dps = true }
local function Open(more)
  local t = { name = bob.name, text = "hi", message = function() ns.Message(bob) end, invite = function() ns.Invite(bob) end }
  for k, v in pairs(more or {}) do t[k] = v end
  if t.group then t.invite = nil end
  ns.ShowRowMenu(t)
end
local function Counts() return #told .. " " .. #sent .. " " .. #invited end

Open()
EXPECT("1.1 a player's entries, lists feature off", Labels() == "Bob, Whisper, Invite, Send message, Cancel", Labels())
EXPECT("1.2 opening it does nothing by itself", Counts() == "0 0 0", Counts())
shown["Whisper"].func()
EXPECT("2.1 Whisper opens one conversation, sends nothing", Counts() == "1 0 0" and told[1] == "Bob-Realm", Counts())
shown["Invite"].func()
EXPECT("2.2 Invite invites once", Counts() == "1 0 1", Counts())
shown["Send message"].func()
EXPECT("2.3 Send message whispers the template once", Counts() == "1 1 1"
  and sent[1] == "WHISPER Bob-Realm: Hi Bob! We're heading to a dungeon and we need a Mage. Want an invite?", sent[1])
DraftPickDB.msgMode = "edit"
Open(); shown["Edit message"].func()
EXPECT("2.4 Msg set to edit: opens the box instead", Counts() == "2 1 1", Counts())
DraftPickDB.msgMode = nil
Open({ group = true })
EXPECT("3.1 a group: no Invite", Labels() == "Bob, Whisper, Send message, Cancel", Labels())
Open({ off = true })
EXPECT("3.2 blocked: all three greyed", shown["Whisper"].disabled and shown["Invite"].disabled and shown["Send message"].disabled)
blocks = true
Open({ names = { "Ann", "Cy" } })
EXPECT("3.3 the lists feature adds each name", Labels() == "Bob, Whisper, Invite, Send message, Favorite Ann, Block Ann, Favorite Cy, Block Cy, Cancel", Labels())
demo = true
local before = Counts()
for _, k in ipairs({ "Whisper", "Invite", "Send message" }) do shown[k].func() end
EXPECT("4 the demo refuses all three", Counts() == before, Counts())
