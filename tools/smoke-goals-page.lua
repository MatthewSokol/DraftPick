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
LOAD_FILES({ "Settings.lua", "Advanced.lua", "Spec.lua", "Wishlist.lua", "GoalSources.lua", "GoalsPage.lua", "GoalNotice.lua" }, ns)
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
EXPECT("1.1 no goals addon: moved, not installed, where to get it, and what's used until then", Says("Goals have moved to Goal Getter") and Says("isn't installed") and Says("CurseForge") and Says("Forever Leveling BiS") and Says("legacy goals"), p.text:GetText())
EXPECT("1.2 nothing to open", not p.open:IsShown())
state = "DISABLED"
EXPECT("1.3 installed but off: turn it on", Says("turned off") and Says("have moved") and not Says("isn't installed"), p.text:GetText())
state = nil
SlashCmdList.GOALGETTER = function(msg) opened = msg end
EXPECT("1.4 on, but it doesn't share: update it", Says("Update it") and p.open:IsShown(), p.text:GetText())
journal, warning = false, "Not your spec."
EXPECT("1.5 no loot addon and a spec it can't judge: both said", Says("no loot source found") and Says("Not your spec."))
journal, warning = true, nil
GoalGetterAPI = { version = 1, GetGoals = function() return { items = {} } end }
EXPECT("1.6 Goal Getter's goals", Says("come from Goal Getter") and not Says("have moved"))
p.open:GetScript("OnClick")(p.open); p.group:GetScript("OnClick")(p.group)
EXPECT("1.7 the buttons: Goal Getter and the group's goals", opened == "" and group == 1)
DraftPickDB.goalSource = "own"
EXPECT("1.8 your pick of ours: how to switch", Says("Goal Getter is ready") and not Says("have moved"), p.text:GetText())
DraftPickDB.goalSource, GoalGetterAPI = nil, nil

local later, fight, demo = 0, false, false
C_Timer.After, InCombatLockdown, ns.IsDemo = function() later = later + 1 end, function() return fight end, function() return demo end
UISpecialFrames, tinsert, UnitName = {}, table.insert, function() return "Me" end
local on, reloads, pages = nil, 0, 0
C_AddOns.EnableAddOn, ReloadUI, ns.OpenGoalsPage = function(n) on = n end, function() reloads = reloads + 1 end, function() pages = pages + 1 end
UIParent:Show(); state, ns.freshInstall = "MISSING", false
fight = true; ns.GoalNotice(); fight = false
demo = true; ns.GoalNotice(); demo = false
EXPECT("2.1 not in a fight or the tour: later", later == 2 and DraftPickGoalNotice == nil, later)
ns.GoalNotice()
local n = DraftPickGoalNotice
EXPECT("2.2 a popup: moved, not installed", n and n:IsShown() and n.body:GetText():find("isn't installed", 1, true) and DraftPickDB.goalMoved == nil, n and n.body:GetText())
n.go:GetScript("OnClick")(n.go); n:GetScript("OnHide")(n)
EXPECT("2.3 its button opens the goals page; closing it saves it", pages == 1 and not n:IsShown() and DraftPickDB.goalMoved == "missing", DraftPickDB.goalMoved)
ns.GoalNotice()
EXPECT("2.4 once", not n:IsShown())
state = "DISABLED"; ns.GoalNotice()
EXPECT("2.5 again when it's installed but off", n:IsShown() and n.body:GetText():find("turned off", 1, true) and n.go:GetText() == "Turn on and reload", n.body:GetText())
n.go:GetScript("OnClick")(n.go); n:GetScript("OnHide")(n)
EXPECT("2.6 its button turns Goal Getter on and reloads", on == "GoalGetter" and reloads == 1)
state, ns.freshInstall = "MISSING", true; ns.GoalNotice()
EXPECT("2.7 a fresh install: the Welcome popup says it instead", not n:IsShown() and DraftPickDB.goalMoved == "missing")
state, ns.freshInstall, GoalGetterAPI = nil, false, { version = 1, GetGoals = function() return { items = {} } end }
DraftPickDB.goalMoved = nil; ns.GoalNotice()
EXPECT("2.8 never with Goal Getter in use", not n:IsShown() and DraftPickDB.goalMoved == nil)
GoalGetterAPI, state = nil, "MISSING"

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
made = {}; ns.CreateGoalsPage()
local tick, told = nil, 0
for _, f in ipairs(made) do if f:GetScript("OnEnter") then tick = f end end -- the last with a tooltip: the tick box
rawset(tick, "GetChecked", function() return true end)
ns.GoalsChanged = function() told = told + 1 end; tick:GetScript("OnClick")(tick)
EXPECT("3.3 answering players outside your group: saved, and your group is told at once", DraftPickDB.goalsShareOutside == true and told == 1, told)
