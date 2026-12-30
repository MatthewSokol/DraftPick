-- The wishlist screens (GoalsEditor.lua, WishPage.lua) build and answer clicks without a Lua error: the tier menu,
-- list mode, Refresh with BiS, Undo, Save, and the panel beside the Group Finder's listing tab.

local menus, labels = {}, {}
UIDropDownMenu_SetWidth = function() end
UIDropDownMenu_Initialize = function(dd, fn) menus[dd] = fn end
UIDropDownMenu_CreateInfo = function() return {} end
UIDropDownMenu_SetText = function(dd, t) labels[dd] = t end
local items = {}
UIDropDownMenu_AddButton = function(info) items[#items + 1] = info end
CloseDropDownMenus, ToggleDropDownMenu = function() end, function() end
hooksecurefunc = function(t, k, fn) local o = t[k]; rawset(t, k, function(...) o(...); fn(...) end) end
local function Open(dd) items = {}; menus[dd](dd, 1); return items end
local function Pick(dd, text) for _, i in ipairs(Open(dd)) do if (i.text or ""):find(text, 1, true) and (text == "Auto" or not i.text:find("^Auto: ")) then i.func(i, i.arg1); return true end end end
UnitClass = function() return "Rogue", "ROGUE" end
UnitLevel = function() return 20 end
C_Item = { GetItemInfoInstant = function(id) return id, "W", "S", "INVTYPE_WEAPON", 1 end }
C_LFGList = { GetActivityFullName = function(id) return id == 7 and "The Deadmines" or nil end }
DraftPickDB, DraftPickCharDB = { features = {} }, {}
local ns = setmetatable({}, { __index = function(_, k) return function() end end })
ns.OnItemsLoaded = function() end
ns.Me = function() return { class = "ROGUE", level = 20, kind = "melee", roles = { "DAMAGER" } } end
ns.Readable = function() return true end
LOAD_FILES({ "Settings.lua", "Advanced.lua", "Spec.lua", "Wishlist.lua", "GoalsEditor.lua", "WishPage.lua", "Demo.lua" }, ns)
ns.AddSettingsPage = function() end
ns.WISH_OPTIONS[1][3]()
ns.GoalKey = function(n) return n end
ns.BoardEnabled = function() return true end
ns.LevelFits = function() return true end
ns.GoalsChanged = function() end
ns.DemoStart() -- the made-up Deadmines goals
DraftPickDB.goalSort = { key = "boss" } -- the cases below name items by their place in the dungeon's order

local CF, last = CreateFrame, nil
CreateFrame = function(...) local f = CF(...); rawset(f, "__shown", true); return f end
local e = ns.CreateGoalsEditor(UIParent, 532, 14)
EXPECT("1.1 the editor shows the dungeon's items", e.rows[1].item ~= nil and e.key == "The Deadmines", e.key)
EXPECT("1.2 each with its tier", e.rows[5].tier:GetText():find("MS upgrade") ~= nil, e.rows[5].tier:GetText())
e.rows[1]:GetScript("OnMouseUp")(e.rows[1])
EXPECT("1.3 clicking a row offers the six tiers and Have/had it", #Open(DraftPickTierMenu) == 7, #items)
local had = {}
ns.SetHad = function(id, v) had[#had + 1] = id .. tostring(v) end
Pick(DraftPickTierMenu, "Have/had it")
EXPECT("1.3b Have/had it counts at once, nothing to save", had[1] == "872true" and next(e.pending.items) == nil, had[1])
local first = e.rows[1].item
local tier = first.tier; first.tier = 7
EXPECT("1.3c on one you had: Want it again too", #Open(DraftPickTierMenu) == 8 and Pick(DraftPickTierMenu, "Want it again") and had[2] == "872false", had[2])
first.tier = tier
Pick(DraftPickTierMenu, "MS BiS")
EXPECT("1.4 the pick shows, unsaved", e.rows[1].tier:GetText():find("MS BiS") and e.pending.items[872] == 1)
e.undo:GetScript("OnClick")()
EXPECT("1.5 Undo", next(e.pending.items) == nil)
Pick(DraftPickTierMenu, "OS BiS"); e.save:GetScript("OnClick")()
EXPECT("1.6 Save makes the list manual", ns.MyGoals(e.key).mode == "manual" and ns.MyGoals(e.key).list[1].tier == 3)
e.bis:GetScript("OnClick")()
EXPECT("1.7 Refresh with BiS: picks off, upgrades off, BiS kept", e.pending.items[872] == 5 and e.pending.items[5444] == 5 and e.pending.items[2169] == nil)
e.undo:GetScript("OnClick")(); e.all:GetScript("OnClick")()
EXPECT("1.8 Refresh with BiS + upgrades keeps the upgrades", e.pending.items[872] == 5 and e.pending.items[5444] == nil)
Pick(e.mode, "BiS only")
EXPECT("1.9 back to an automatic list", ns.MyGoals(e.key).mode == "bis" and ns.MyGoals(e.key).list[5].tier == 5)
EXPECT("1.10 the source list has Item level", Pick(e.source, "Item level") and DraftPickDB.wishSource == "ilvl")

EXPECT("1.11 a main spec and an off spec can be picked, with icons", Pick(e.spec, "Combat") and DraftPickCharDB.mainSpec == "combat"
    and Pick(e.offSpec, "Subtlety") and DraftPickCharDB.offSpec == "subtlety" and labels[e.spec]:find("|T", 1, true) ~= nil, labels[e.spec])
Pick(e.spec, "Auto"); Pick(e.offSpec, "Auto")
EXPECT("1.12 and set back to auto", DraftPickCharDB.mainSpec == nil and DraftPickCharDB.offSpec == nil)
local g = ns.MyGoals(e.key)
EXPECT("1.13 how much of the list shows", e.count:GetText() == ("1-%d of %d"):format(math.min(14, #g.list), #g.list) or e.count:GetText():find("Drops seen so far: 1%-"), e.count:GetText())
e.bar:GetScript("OnValueChanged")(e.bar, 3)
EXPECT("1.14 the scrollbar moves the list", e.offset == math.min(3, math.max(0, #g.list - 14)) and e.rows[1].item.id == g.list[e.offset + 1].id, e.offset)
e.bar:GetScript("OnValueChanged")(e.bar, 0)
local function Names() local t = {}; for i = 1, 14 do t[i] = e.rows[i].item.id end return table.concat(t, " ") end
local function Head(i) e.heads[i]:GetScript("OnClick")(e.heads[i]) end
local function Sorted(field, down)
  for i = 2, 14 do
    local a, b = e.rows[i - 1].item[field], e.rows[i].item[field]
    if type(a) == "string" then a, b = a:lower(), b:lower() end
    if down and a < b or not down and a > b then return false end
  end
  return true
end
local boss = Names()
Head(1); EXPECT("1.15 the Item header sorts by name", Sorted("name") and DraftPickDB.goalSort.key == "name" and Names() ~= boss)
Head(1); EXPECT("1.16 again: the other way round", Sorted("name", true))
Head(2); EXPECT("1.17 the Tier header: best first", Sorted("tier") and e.rows[1].item.tier < e.rows[14].item.tier)
local held, moved = Names(), e.rows[1].item.id
e.rows[1]:GetScript("OnMouseUp")(e.rows[1]); Pick(DraftPickTierMenu, "Don't care")
EXPECT("1.18 changing a tier moves nothing", Names() == held and e.pending.items[moved] == 5)
e.undo:GetScript("OnClick")(); Pick(e.mode, "BiS + upgrades")
EXPECT("1.19 nor does Undo or another list mode", Names() == held)
e.rows[1]:GetScript("OnMouseUp")(e.rows[1]); Pick(DraftPickTierMenu, "Don't care"); e.save:GetScript("OnClick")()
EXPECT("1.20 Save sorts again", Names() ~= held and Sorted("tier") and e.rows[1].item.id ~= moved)
Head(3); EXPECT("1.21 Dropped by: the dungeon's boss order", Names() == boss)
DraftPickDB.goalSort = nil; e:GetScript("OnShow")(e)
EXPECT("1.22 no header clicked yet: by tier, most wanted first", Sorted("tier") and Names() ~= boss)
local order, ranking, sorted = ns.TierOrder, true, Names()
local function Upside(t) return -order(t) end
ns.WishRanking, ns.TierOrder = function() return ranking end, Upside
e:GetScript("OnShow")(e)
EXPECT("1.23 opened while best in slot is being worked out", Names() ~= sorted)
ranking, ns.TierOrder = false, order; e:GetScript("OnMouseWheel")(e, 0)
EXPECT("1.24 when that's done it sorts once more", Names() == sorted)
ns.TierOrder = Upside; e:GetScript("OnMouseWheel")(e, 0)
EXPECT("1.25 and then it holds", Names() == sorted)
ns.TierOrder = order

-- No addon to say what drops where: an error where the loot list goes.
EXPECT("1.26 with a loot source, no error", not e.noSource:IsShown())
local journal, mine = ns.GoalJournal, ns.MyGoals
ns.GoalJournal = function() return nil end
local few = { key = e.key, mode = "both", items = {}, list = {}, questList = {}, xpWhy = "", questsWhy = "" }
ns.MyGoals = function() return few end
e:GetScript("OnShow")(e)
EXPECT("1.27 none and no drops seen: the error, not \"no loot known\"", e.noSource:IsShown() and not e.empty:IsShown() and e.noSource:GetText():find("^Error: no loot source") ~= nil)
few.list = { g.list[1], g.list[2] }; e:GetScript("OnShow")(e)
EXPECT("1.28 with drops seen here: they stay, the error under them", e.noSource:IsShown() and e.rows[2].item ~= nil and e.count:GetText():find("Drops seen so far", 1, true) ~= nil)
ns.MyGoals = function() return nil end; e:GetScript("OnShow")(e)
EXPECT("1.29 no dungeon to show at all: the error too", e.noSource:IsShown() and not e.content:IsShown())
ns.GoalJournal, ns.MyGoals = journal, mine; e:GetScript("OnShow")(e)

ns.CreateWishPage()
EXPECT("2 the settings page builds", true)
local tier = 0
ns.AUTO_NEED_CHOICES = { { value = 0, text = "Off" }, { value = 2, text = "MS upgrade" } }
ns.AutoNeedTier, ns.SetAutoNeedTier = function() return tier end, function(v) tier = v end
ns.CreateAdvancedPage()
EXPECT("2.1 Advanced: the minimum tier is a dropdown", Pick(DraftPickAdvanced2, "MS upgrade") and tier == 2 and labels[DraftPickAdvanced2] == "MS upgrade", labels[DraftPickAdvanced2])
CreateFrame = CF
LFGListingFrame = CreateFrame("Frame", "LFGListingFrame"); LFGListingFrame:Show()
rawset(LFGListingFrame, "GetFrameLevel", function() return 1 end)
rawset(LFGListingFrame, "activities", { [7] = true, [8] = false })
CreateFrame = function(...) local f = CF(...); rawset(f, "__shown", true); return f end
FIRE("PLAYER_LOGIN"); ns.UpdateListingWishlist()
EXPECT("3.1 a dungeon ticked to list for: its wishlist beside it", DraftPickListingWishlist and DraftPickListingWishlist.editor.key == "The Deadmines")
rawset(LFGListingFrame, "activities", {}); ns.UpdateListingWishlist()
EXPECT("3.2 nothing ticked: hidden", not DraftPickListingWishlist:IsShown())
