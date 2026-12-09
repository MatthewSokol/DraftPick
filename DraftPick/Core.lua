-- Draft Pick: core. Saved data, chat output, chat logging levels and the /draft command.
local ADDON_NAME, ns = ...

local PREFIX = "|cff66ccffDraft Pick|r: "
function ns.Print(msg) print(PREFIX .. msg) end

-- Chat logging (wow-mod-dev ui.md 5). ns.Log("basic", ...) for routine lines,
-- ns.Log("verbose", ...) for debugging detail. Features, warnings and replies use ns.Print.
local LEVEL = { off = 0, basic = 1, verbose = 2 }
ns.LEVELS = LEVEL
local Meta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata

function ns.IsDevBuild()
    if Meta(ADDON_NAME, "X-Dev-Build") then return true end
    local v = Meta(ADDON_NAME, "Version") or ""
    return v:match("^v?%d+%.%d+%.%d+$") == nil -- only a clean release tag is a release
end

function ns.ChatLevel() return (DraftPickDB and DraftPickDB.chatLog) or "off" end
function ns.SetChatLevel(level)
    if not LEVEL[level] then return false end
    DraftPickDB.chatLog = level -- an explicit choice, never reset
    return true
end
function ns.VerboseOffered() return ns.IsDevBuild() or ns.ChatLevel() == "verbose" end

function ns.Log(level, msg)
    if LEVEL[ns.ChatLevel()] >= LEVEL[level] then ns.Print(msg) end
end

-- Slash command (ui.md 3 and 6): bare /draft opens settings, help lists commands.
local SETTINGS_WORDS = { settings = true, options = true, config = true }

local function PrintHelp()
    ns.Print("commands:")
    print("  /draft settings - open the settings (also /draft options)")
    print("  /draft board - show or hide the board beside the Group Finder")
    print("  /draft board reset - put the board back beside the Group Finder (drag its edge to move it)")
    print("  /draft template [text||reset] - show or change the Msg button's message")
    print("  /draft form||join||merge - the board's tab: form a group, join one (solo), merge with one (grouped)")
    print("  /draft jointemplate [text||reset] - the whisper to a group's leader ({myclass}, {mylevel}, {role}, {dungeon})")
    print("  /draft scan - count the solo players in the current Group Finder search")
    print("  /draft log off||basic||verbose - how much Draft Pick says in chat")
    print("  /draft help - this list")
end

function ns.HandleSlash(msg)
    local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    if cmd == "" or SETTINGS_WORDS[cmd] then return ns.OpenSettings() end
    if cmd == "help" or cmd == "?" then return PrintHelp() end
    if cmd == "scan" then return ns.PrintScan() end
    if cmd == "board" then return ns.ToggleBoard(rest:lower()) end
    if cmd == "form" or cmd == "join" or cmd == "merge" then return ns.SetView(cmd) end
    if cmd == "jointemplate" then
        if rest == "" then return ns.Print("Join template: " .. ns.JoinTemplate() .. " (/draft jointemplate <text> changes it, reset restores it)") end
        DraftPickDB.joinTemplate = (rest:lower() ~= "reset" and rest ~= ns.DEFAULT_JOIN_TEMPLATE) and rest or nil
        return ns.Print("Join template: " .. ns.JoinTemplate())
    end
    if cmd == "template" then
        if rest == "" then return ns.Print("Msg template: " .. ns.Template() .. " (/draft template <text> changes it, /draft template reset restores it)") end
        return ns.SetTemplate(rest:lower() == "reset" and "" or rest)
    end
    if cmd == "log" then
        rest = rest:lower()
        if rest == "" then return ns.Print("chat logging is " .. ns.ChatLevel() .. ".") end
        if ns.SetChatLevel(rest) then
            if ns.RefreshSettings then ns.RefreshSettings() end
            return ns.Print("chat logging set to " .. rest .. ".")
        end
        return ns.Print("Use /draft log off, basic or verbose.")
    end
    ns.Print(("Unknown command '%s': /draft help lists them."):format(cmd))
end

SLASH_DRAFTPICK1, SLASH_DRAFTPICK2 = "/draft", "/draftpick"
SlashCmdList.DRAFTPICK = function(msg) ns.HandleSlash(msg) end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    DraftPickDB = DraftPickDB or {}
    if ns.CreateSettings then ns.CreateSettings() end
    ns.Log("basic", "loaded. /draft help lists the commands.")
end)
