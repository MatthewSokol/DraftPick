-- The goal rows' item tooltip (GoalsEditor.lua) opens once the mouse has rested on a row. With many addons an item
-- tooltip and its comparisons take about 50 ms, and the game sends a fast mouse through several rows in one frame:
-- opened at once, a sweep over the list built one per row in the same frame (150 to 230 ms).
local now, waiting = 0, {}
C_Timer = { After = function(secs, fn) waiting[#waiting + 1] = { now + secs, fn } end, NewTicker = function() return { Cancel = function() end } end }
GetTime = function() return now end
local function Wait(secs)
    now = now + secs
    local due = waiting
    waiting = {}
    for _, w in ipairs(due) do if w[1] <= now + 0.0001 then w[2]() else waiting[#waiting + 1] = w end end
end
UIDropDownMenu_SetWidth, UIDropDownMenu_Initialize, UIDropDownMenu_SetText = function() end, function() end, function() end
UIDropDownMenu_CreateInfo, UIDropDownMenu_AddButton = function() return {} end, function() end
CloseDropDownMenus, ToggleDropDownMenu = function() end, function() end
hooksecurefunc = function(t, k, fn) local o = t[k]; rawset(t, k, function(...) o(...); fn(...) end) end
UnitClass, UnitLevel = function() return "Rogue", "ROGUE" end, function() return 20 end
C_Item = { GetItemInfoInstant = function(id) return id, "W", "S", "INVTYPE_WEAPON", 1 end }
C_LFGList = { GetActivityFullName = function(id) return id == 7 and "The Deadmines" or nil end }
DraftPickDB, DraftPickCharDB = { features = {} }, {}
local ns = setmetatable({}, { __index = function(_, k) return function() end end })
ns.OnItemsLoaded = function() end
ns.Me = function() return { class = "ROGUE", level = 20, kind = "melee", roles = { "DAMAGER" } } end
ns.Readable = function() return true end
LOAD_FILES({ "Settings.lua", "Advanced.lua", "Spec.lua", "Wishlist.lua", "GoalsEditor.lua", "WishPage.lua", "Demo.lua" }, ns)
ns.GoalKey = function(n) return n end
ns.BoardEnabled, ns.LevelFits, ns.GoalsChanged = function() return true end, function() return true end, function() end
ns.DemoStart() -- the made-up Deadmines goals
local CF = CreateFrame
CreateFrame = function(...) local f = CF(...); rawset(f, "__shown", true); return f end
local e = ns.CreateGoalsEditor(UIParent, 532, 8)

local opened, filled, hidden = {}, {}, 0 -- the rows the tooltip was opened for, the items in it, how often it was hidden
rawset(GameTooltip, "SetOwner", function(_, owner) opened[#opened + 1] = owner end)
rawset(GameTooltip, "Hide", function() hidden = hidden + 1 end)
local fill = ns.GoalItemTooltip
ns.GoalItemTooltip = function(tip, item) filled[#filled + 1] = item.id; return fill(tip, item) end
local function Enter(i) e.rows[i]:GetScript("OnEnter")(e.rows[i]) end
local function Leave(i) e.rows[i]:GetScript("OnLeave")(e.rows[i]) end
local function Reset() Wait(5); opened, filled, hidden = {}, {}, 0 end

EXPECT("0 the list has items to point at", e.rows[8].item ~= nil)
for i = 1, 7 do Enter(i); Leave(i) end
Enter(8)
EXPECT("1.1 a sweep over eight rows in one frame opens no tooltip in it", #opened == 0, #opened)
Wait(1)
EXPECT("1.2 then one, for the row it stopped on", #opened == 1 and opened[1] == e.rows[8] and filled[1] == e.rows[8].item.id, #opened)
Leave(8)
EXPECT("1.3 leaving the row hides it", hidden > 0)

Reset(); Enter(2); Wait(0.05); Leave(2); Wait(1)
EXPECT("2 a row left before the mouse rested opens nothing", #opened == 0, #opened)

Reset(); Enter(3); Wait(0.2)
EXPECT("3 a fifth of a second on a row is enough", #opened == 1 and opened[1] == e.rows[3], #opened)
Leave(3)

Reset(); Enter(4); Wait(0.08); Leave(4); Enter(4); Wait(0.08)
EXPECT("4.1 back on the same row: the wait starts again", #opened == 0, #opened)
Wait(0.1)
EXPECT("4.2 and it opens once", #opened == 1, #opened)
Leave(4)

Reset(); Enter(1); local was = e.rows[1].item.id
e:GetScript("OnMouseWheel")(e, -1); Wait(1)
EXPECT("5 scrolled meanwhile: the tooltip has the item under the mouse now", e.rows[1].item.id ~= was and filled[1] == e.rows[1].item.id, filled[1])
Leave(1)

Reset(); Enter(1); Wait(1); hidden = 0; e:GetScript("OnMouseWheel")(e, -1)
EXPECT("5.1 scrolled with the tooltip open: it closes", hidden == 1 and #opened == 1, hidden)
Wait(1)
EXPECT("5.2 and opens again for the item under the mouse now", #opened == 2 and filled[2] == e.rows[1].item.id and filled[1] ~= filled[2], #opened)
hidden = 0; for _ = 1, 9 do e:GetScript("OnMouseWheel")(e, -1) end
Wait(1); hidden = 0; e:GetScript("OnMouseWheel")(e, -1); Wait(1)
EXPECT("5.3 at the end of the list the wheel leaves it open", hidden == 0 and #opened == 3, #opened)
Leave(1)

Reset(); Enter(5); rawset(e.rows[5], "__shown", false); Wait(1)
EXPECT("6 the page closed meanwhile: nothing opens", #opened == 0, #opened)
rawset(e.rows[5], "__shown", true)

Reset(); local keep = e.rows[6].item; Enter(6); e.rows[6].item = false; Wait(1) -- (a stub reads nil as a function)
EXPECT("7 the row emptied meanwhile: nothing opens, no error", #opened == 0, #opened)
e.rows[6].item = keep

Reset(); Enter(7); e.rows[7]:GetScript("OnMouseUp")(e.rows[7]); Wait(1)
EXPECT("8.1 clicked before it opened: no tooltip over the tier menu", #opened == 0, #opened)
Leave(7); Enter(7); Wait(1)
EXPECT("8.2 back on the row it opens again", #opened == 1, #opened)
Leave(7)
