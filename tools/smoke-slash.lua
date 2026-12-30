-- /draft form, join and merge (Core.lua) open the board on that tab when it's closed.
DraftPickDB, SlashCmdList = {}, {}
local VIEW, OPENED, SHOWN = nil, 0, false
local ns = setmetatable({}, { __index = function() return function() end end })
LOAD_FILES({ "Core.lua" }, ns)
ns.SetView = function(v) VIEW = v end
ns.OpenBoard = function() OPENED = OPENED + 1 end
ns.HandleSlash("form"); EXPECT("1 no board yet: opened, on that tab", VIEW == "form" and OPENED == 1)
DraftPickBoard = { IsVisible = function() return SHOWN end }
ns.HandleSlash("join"); EXPECT("2 closed: opened", VIEW == "join" and OPENED == 2)
SHOWN = true; ns.HandleSlash("merge"); EXPECT("3 already open: only the tab changes", VIEW == "merge" and OPENED == 2)
