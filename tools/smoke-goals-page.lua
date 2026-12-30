-- No goals editor: the Goals tab and page say where goals come from and where to choose them (GoalSources.lua,
-- GoalsPage.lua), once in chat too; the settings pages build; lists saved by older versions still count.
local menus, labels, items = {}, {}, {}
UIDropDownMenu_SetWidth = function() end
UIDropDownMenu_Initialize = function(dd, fn) menus[dd] = fn end
UIDropDownMenu_CreateInfo = function() return {} end
UIDropDownMenu_SetText = function(dd, t) labels[dd] = t end
UIDropDownMenu_AddButton = function(info) items[#items + 1] = info end
CloseDropDownMenus = function() end
C_Timer = { After = function() end }
UnitClass, UnitLevel = function() return "Rogue", "ROGUE" end, function() return 20 end
C_Item = { GetItemInfoInstant = function(id) return id, "W", "S", "INVTYPE_WEAPON", 1 end }
local state = "MISSING" -- Goal Getter's, as the game's AddOns list has it
C_AddOns = { GetAddOnInfo = function(n) return n, n, "", false, n == "GoalGetter" and state or "MISSING" end, IsAddOnLoaded = function(n) return n == "GoalGetter" and state == nil end }
SlashCmdList = {}
DraftPickDB, DraftPickCharDB = { features = {} }, {}
local said, opened, group = {}, nil, 0
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Me = function() return { class = "ROGUE", level = 20, kind = "melee", roles = { "DAMAGER" } } end
ns.Readable, ns.IsDemo = function() return true end, function() return false end
ns.Print = function(m) said[#said + 1] = m end
local listeners = {}
ns.OnGoalsChanged = function(fn) listeners[#listeners + 1] = fn end
ns.GoalsChanged = function() for _, fn in ipairs(listeners) do fn() end end
LOAD_FILES({ "Settings.lua", "Advanced.lua", "Spec.lua", "Wishlist.lua", "GoalSources.lua", "GoalsPage.lua" }, ns)
ns.AddSettingsPage = function(f, name) return name end
local journal, warning = true, nil
ns.GoalJournal, ns.WishSpecWarning = function() return journal end, function() return warning end
ns.ShowGroupGoals = function() group = group + 1 end
local cover
ns.BoardCover = function() cover = CreateFrame("Frame"); return cover end

local made, CF = {}, CreateFrame
CreateFrame = function(...) local f = CF(...); made[#made + 1] = f; rawset(f, "__shown", true); return f end
local board = CF("Frame"); rawset(board, "GetWidth", function() return 560 end)
ns.ShowBoardGoals(board, true)
local p
for _, f in ipairs(made) do if rawget(f, "title") and rawget(f, "group") then p = f end end
local function Says(text) ns.GoalsChanged(); return p.title:GetText():find(text, 1, true) or p.text:GetText():find(text, 1, true) end
EXPECT("1.1 no goals addon: automatic, and where to choose", Says("legacy goals") and Says("get Goal Getter") and Says("Forever Leveling BiS"), p.text:GetText())
EXPECT("1.2 nothing to open", not p.open:IsShown())
state = "DISABLED"
EXPECT("1.3 installed but off: turn it on", Says("turned off") and not Says("get Goal Getter"), p.text:GetText())
state = nil
SlashCmdList.GOALGETTER = function(msg) opened = msg end
EXPECT("1.4 on, but it doesn't share: update it", Says("Update it") and p.open:IsShown(), p.text:GetText())
journal, warning = false, "Not your spec."
EXPECT("1.5 no loot addon and a spec it can't judge: both said", Says("no loot source found") and Says("Not your spec."))
journal, warning = true, nil
GoalGetterAPI = { version = 1, GetGoals = function() return { items = {} } end }
EXPECT("1.6 Goal Getter's goals", Says("come from Goal Getter"))
p.open:GetScript("OnClick")(p.open); p.group:GetScript("OnClick")(p.group)
EXPECT("1.7 the buttons: Goal Getter and the group's goals", opened == "" and group == 1)
DraftPickDB.goalSource = "own"
EXPECT("1.8 your pick of ours: how to switch", Says("Goal Getter is ready"), p.text:GetText())
DraftPickDB.goalSource, GoalGetterAPI = nil, nil

ns.GoalNotice(); ns.GoalNotice()
EXPECT("2.1 in chat once", #said == 1 and said[1]:find("Update it", 1, true) ~= nil, said[1])
state = "DISABLED"; ns.GoalNotice()
EXPECT("2.2 again only when it changes", #said == 2 and said[2]:find("turned off", 1, true) ~= nil, said[2])
state = "MISSING"; ns.IsDemo = function() return true end; ns.GoalNotice()
EXPECT("2.3 not during the tour", #said == 2)

ns.CreateGoalsPage(); ns.CreateAdvancedPage()
items = {}; menus[DraftPickGoalSource](DraftPickGoalSource, 1)
local texts = {}
for _, i in ipairs(items) do texts[#texts + 1] = i.text end
local all = table.concat(texts, ", ")
EXPECT("3.1 one dropdown, for whose goals", DraftPickWishOption1 == nil and all == "Auto: Draft Pick's legacy goals, Goal Getter (not installed), Forever Leveling BiS (not installed), Draft Pick's legacy goals", all)
GoalGetterAPI = { version = 1, GetGoals = function() return { items = {} } end }
items = {}; menus[DraftPickGoalSource](DraftPickGoalSource, 1)
items[#items].func(nil, "own")
EXPECT("3.1b picking one shows and saves it", DraftPickDB.goalSource == "own" and labels[DraftPickGoalSource] == "Draft Pick's legacy goals", labels[DraftPickGoalSource])
DraftPickDB.goalSource, GoalGetterAPI = nil, nil
local keys = {}
for _, f in ipairs(ns.FEATURES) do keys[#keys + 1] = f.key end
EXPECT("3.2 Advanced: no auto rolls", table.concat(keys, " ") == "blocks lookonly musthaves", table.concat(keys, " "))
