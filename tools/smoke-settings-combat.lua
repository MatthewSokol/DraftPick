-- Settings pages asked for in a fight (Settings.lua): the game blocks opening them then (ADDON_ACTION_BLOCKED,
-- OpenSettingsPanel), so they open once the fight ends, and only the last one asked for.
KNOWN_EVENTS.PLAYER_REGEN_ENABLED = true
DraftPickDB, DraftPickCharDB = {}, {}
local fight, opened, said = false, {}, {}
InCombatLockdown = function() return fight end
Settings = { OpenToCategory = function(id) if fight then error("ADDON_ACTION_BLOCKED") end opened[#opened + 1] = id end }
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Print = function(m) said[#said + 1] = m end
LOAD_FILES({ "Settings.lua" }, ns)
local function Page(id) return { GetID = function() return id end } end
local function Opened() return table.concat(opened, " ") end

ns.OpenSettingsPage(Page(1))
EXPECT("1 out of a fight: opens at once, says nothing", Opened() == "1" and #said == 0, Opened())
fight = true; ns.OpenSettingsPage(Page(2))
EXPECT("2 in a fight: not opened, says when", Opened() == "1" and #said == 1 and said[1]:find("when it ends") ~= nil, Opened())
ns.OpenSettingsPage(Page(3))
EXPECT("3 asked again: said once", #said == 1, #said)
EXPECT("4 the main page waits too, without an error", pcall(ns.OpenSettings) and #said == 1)
ns.OpenSettingsPage(Page(4))
fight = false; FIRE("PLAYER_REGEN_ENABLED")
EXPECT("5 the fight ends: the last page asked for opens, once", Opened() == "1 4", Opened())
FIRE("PLAYER_REGEN_ENABLED")
EXPECT("6 the next fight's end opens nothing", Opened() == "1 4", Opened())

-- A new frame starts shown, so its OnShow (which fills the page in) wouldn't run the first time the settings show it.
local seen = {}
Settings.RegisterCanvasLayoutCategory = function(f) seen[#seen + 1] = f; return Page(10) end
Settings.RegisterCanvasLayoutSubcategory = function(_, f) seen[#seen + 1] = f; return Page(11) end
Settings.RegisterAddOnCategory = function() end
local make = CreateFrame
CreateFrame = function(...) local f = make(...); f:Show(); return f end
UIDropDownMenu_SetWidth, UIDropDownMenu_Initialize, UIDropDownMenu_SetText = function() end, function() end, function() end
ns.CreateGoalsPage = function() ns.AddSettingsPage(CreateFrame("Frame"), "Goals") end
ns.CreateWishPage, ns.CreateLootPage, ns.CreateBlockPage, ns.CreateAdvancedPage = nil, nil, nil, nil
ns.CreateSettings()
EXPECT("7 the main page and the pages under it start hidden", #seen == 2 and not seen[1]:IsShown() and not seen[2]:IsShown(), #seen)
