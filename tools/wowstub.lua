-- Minimal WoW Forever (16001) stubs for Draft Pick's focused smoke tests. Unlike a full load, a script loads
-- only the files it tests (LOAD_FILES) and fills in the rest of ns itself, so unknown globals read as nil.

KNOWN_EVENTS = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_LOGOUT = true, PLAYER_ENTERING_WORLD = true,
  PLAYER_LEVEL_UP = true, ZONE_CHANGED_NEW_AREA = true, GROUP_ROSTER_UPDATE = true, GET_ITEM_INFO_RECEIVED = true, BAG_UPDATE_DELAYED = true }

local frames = {}
local function stub(name)
  return setmetatable({ __name = name }, { __index = function(t, k)
    return function(self, ...)
      local a = { ... }
      if k == "CreateTexture" or k == "CreateFontString" then return stub(name .. "." .. k) end
      if k == "GetText" then return rawget(t, "__text") end
      if k == "SetText" then rawset(t, "__text", a[1]); return end
      if k == "IsShown" or k == "IsVisible" then return rawget(t, "__shown") or false end
      if k == "Show" then rawset(t, "__shown", true); return end
      if k == "Hide" then rawset(t, "__shown", false); return end
      if k == "SetShown" then rawset(t, "__shown", (...) and true or false); return end
      if k == "GetName" then return name end
      if k == "SetScript" then rawset(t, "__s_" .. a[1], a[2]); return end
      if k == "GetScript" then return rawget(t, "__s_" .. a[1]) end
      if k == "RegisterEvent" then
        if not KNOWN_EVENTS[a[1]] then error("Attempt to register unknown event \"" .. tostring(a[1]) .. "\"", 2) end
        local ev = rawget(t, "__ev") or {}; ev[a[1]] = true; rawset(t, "__ev", ev); return
      end
      return nil
    end
  end })
end

-- Tooltips: SetHyperlink fills the lines ITEM_LINES[id] gives, then runs every item post-call in pcall as the
-- client's securecallfunction does (an error is reported and the next post-call runs). Past 20 nested fills it
-- raises "C stack overflow", as the client does.
ITEM_LINES, POSTCALLS, ERRORS = {}, {}, {}
local depth = 0
local function Tooltip(name)
  local t = stub(name)
  rawset(t, "__lines", {})
  rawset(t, "ClearLines", function(self) rawset(self, "__lines", {}); rawset(self, "__link", nil) end)
  rawset(t, "NumLines", function(self) return #rawget(self, "__lines") end)
  rawset(t, "AddLine", function(self, text) local l = rawget(self, "__lines"); l[#l + 1] = text; _G[name .. "TextLeft" .. #l] = { GetText = function() return text end } end)
  rawset(t, "GetItem", function(self) local link = rawget(self, "__link"); if link then return "Item", link end end)
  rawset(t, "SetHyperlink", function(self, link)
    depth = depth + 1
    if depth > 20 then depth = depth - 1; error("C stack overflow") end
    self:ClearLines()
    rawset(self, "__link", link)
    for _, text in ipairs(ITEM_LINES[tonumber(link:match("item:(%d+)"))] or {}) do self:AddLine(text) end
    for _, fn in ipairs(POSTCALLS) do
      local ok, err = pcall(fn, self)
      if not ok then ERRORS[#ERRORS + 1] = tostring(err) end
    end
    depth = depth - 1
  end)
  _G[name] = t
  return t
end
function CreateFrame(kind, name, parent, template)
  local f = (kind == "GameTooltip") and Tooltip(name or "Tip" .. #frames) or stub(name or kind)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end
for _, n in ipairs({ "GameTooltip", "ItemRefTooltip", "PawnPrivateTooltip1" }) do CreateFrame("GameTooltip", n) end
WorldFrame, UIParent = stub("WorldFrame"), stub("UIParent")
Enum = { TooltipDataType = { Item = 0 } }
TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) if kind == 0 then POSTCALLS[#POSTCALLS + 1] = fn end end }

function FIRE(event, ...)
  for _, f in ipairs(frames) do
    local ev, fn = rawget(f, "__ev"), rawget(f, "__s_OnEvent")
    if ev and ev[event] and fn then
      local ok, err = xpcall(fn, debug.traceback, f, event, ...)
      if not ok then print("ERROR in " .. event .. ": " .. err) end
    end
  end
end
function EXPECT(label, cond, detail)
  print((cond and "ok    " or "FAIL  ") .. label .. ((not cond and detail) and (": " .. tostring(detail)) or ""))
end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end, NewTicker = function() return { Cancel = function() end } end }
function RUN_TIMERS()
  local n = 0
  while #timers > 0 and n < 1000 do
    local fn = table.remove(timers, 1); n = n + 1
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then print("ERROR in timer: " .. err) end
  end
end
GetTime = function() return NOW or 100 end
geterrorhandler = function() return function(err) print("ERROR " .. tostring(err)) end end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
unpack = table.unpack

-- LOAD_FILES({ "Items.lua", ... }, ns): runs those addon files, in order, with (ADDON_NAME, ns).
function LOAD_FILES(names, ns)
  for _, f in ipairs(names) do
    local chunk, err = load(ADDON_SRC[f], "@" .. f)
    if not chunk then print("COMPILE ERROR " .. err)
    else
      local ok, e = xpcall(chunk, debug.traceback, ADDON_NAME, ns)
      if not ok then print("LOAD ERROR " .. f .. ": " .. e) end
    end
  end
  return ns
end
