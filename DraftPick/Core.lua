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

-- The demo tour (Demo.lua). While it's on, ns.DemoBlocks is the one guard every action that
-- reaches another player passes first (invite, whisper, addon message): it refuses them all.
-- quiet: refuse without a chat line (background messages).
function ns.DemoBlocks(what, quiet)
    if not (ns.IsDemo and ns.IsDemo()) then return false end
    if not quiet then ns.Print("Not during the tour: " .. (what or "nothing sent") .. ". The tour never invites or whispers anyone.") end
    return true
end

-- The DEMO marker on each Draft Pick frame: shown while the demo is on, hidden only by the
-- dev-only screenshot mode (DemoShots.lua). The mark's point sits on the frame's relPoint (default
-- just above its top right corner, clear of its own controls).
local marks = {}
local function MarkShown() return (ns.IsDemo and ns.IsDemo() and not ns.demoShots) and true or false end
function ns.DemoMark(frame, point, relPoint, x, y)
    local holder = CreateFrame("Frame", nil, frame) -- above the frame's own pages and rows
    holder:SetAllPoints()
    holder:SetFrameLevel(frame:GetFrameLevel() + 70)
    local mark = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    mark:SetPoint(point or "BOTTOMRIGHT", frame, relPoint or "TOPRIGHT", x or -12, y or 2)
    mark:SetText("|cffff3333DEMO|r")
    mark:SetShown(MarkShown())
    marks[#marks + 1] = mark
    return mark
end
function ns.RefreshDemoMarks()
    for _, mark in ipairs(marks) do mark:SetShown(MarkShown()) end
end

-- Slash command (ui.md 3 and 6): bare /draft opens settings, help lists commands.
local SETTINGS_WORDS = { settings = true, options = true, config = true }

-- Draft Pick's icon (media/Icon.tga, the TOC's IconTexture, made from docs/logo.png by
-- tools/make-icon.ps1) as a round portrait over a window's top-left corner, like the Group
-- Finder's, and the cog that opens the settings.
ns.ICON = "Interface\\AddOns\\DraftPick\\media\\Icon"
ns.COG = "Interface\\Icons\\INV_Misc_Gear_01"
function ns.AddIcon(frame, size)
    local holder = CreateFrame("Frame", nil, frame) -- above the board's covering pages
    holder:SetAllPoints()
    holder:SetFrameLevel(frame:GetFrameLevel() + 60)
    local icon = holder:CreateTexture(nil, "OVERLAY", nil, 7)
    icon:SetSize(size or 56, size or 56)
    icon:SetPoint("CENTER", frame, "TOPLEFT", 16, -14)
    icon:SetTexture(ns.ICON)
    return icon
end

local function PrintHelp()
    ns.Print("commands:")
    print("  /draft - open the Group Finder with the board beside it")
    print("  /draft settings - open the settings (also /draft options, /draft config)")
    print("  /draft board - show or hide the board beside the Group Finder")
    print("  /draft board reset - put the board back beside the Group Finder (drag its edge to move it)")
    print("  /draft template [text||reset] - show or change the Msg button's message")
    print("  /draft form||join||merge - the board's tab: form a group, join one (solo), merge with one (grouped)")
    print("  /draft jointemplate [text||reset] - the whisper to a group's leader ({myclass}, {mylevel}, {role}, {dungeon})")
    print("  /draft scan - count the solo players in the current Group Finder search")
    print("  /draft log off||basic||verbose - how much Draft Pick says in chat")
    print("  /draft listen - choose other group addons whose groups show on your board")
    print("  /draft advanced - the Advanced settings: turn the advanced features on or off")
    if ns.Feature("goals") then
        print("  /draft goals - which goals to use (also /draft wishlist; the board's Goals tab says which are in use)")
        print("  /draft group - your whole group's goals for a dungeon you pick")
        print("  /draft wants - show who still wants what again (inside a dungeon)")
    end
    if ns.Feature("blocks") then
        print("  /draft fav [name] - make a character a favorite (your target without a name); /draft unfav [name] undoes it")
        print("  /draft block [name] - block a character (your target without a name); /draft unblock [name] undoes it")
        print("  /draft favguild <guild> - make a guild a favorite; /draft unfavguild <guild> undoes it")
        print("  /draft blockguild <guild> - block a guild; /draft unblockguild <guild> undoes it")
        print("  /draft blocks - open your favorites and block lists")
    end
    print("  /draft demo - a two-minute tour of every feature, with made-up players (next, back, off, list)")
    print("  /draft whatsnew - what's new in this version")
    print("  /draft test - run Draft Pick's self-test (it changes nothing)")
    print("  /draft help - this list")
    print("  /dp works like /draft (turn the shortcut off in the settings)")
end

function ns.HandleSlash(msg)
    local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    if cmd == "" then return ns.OpenBoard() end
    if SETTINGS_WORDS[cmd] then return ns.OpenSettings() end
    if cmd == "help" or cmd == "?" then return PrintHelp() end
    if cmd == "scan" then return ns.PrintScan() end
    if cmd == "advanced" then return ns.OpenAdvanced() end
    if cmd == "listen" then return ns.OpenListenPage() end
    if cmd == "goals" or cmd == "wishlist" then return ns.NeedFeature("goals") and ns.OpenGoalsPage() end
    if cmd == "wants" then return ns.ShowWants() end
    if cmd == "group" then return ns.ToggleGroupGoals() end
    if cmd == "demo" then return ns.DemoCommand(rest) end
    if cmd == "whatsnew" then return ns.WhatsNewCommand() end
    if cmd == "test" then return ns.RunTests() end
    if cmd == "blizzard" and ns.BlizzardCommand then return ns.BlizzardCommand() end -- dev builds: 2.0's window (FinderWindow.lua)
    if cmd == "replace" and ns.ReplaceCommand then return ns.ReplaceCommand() end
    local block = { block = ns.BlockCharacter, unblock = ns.UnblockCharacter, blockguild = ns.BlockGuild, unblockguild = ns.UnblockGuild,
        fav = ns.FavoriteCharacter, unfav = ns.UnfavoriteCharacter, favguild = ns.FavoriteGuild, unfavguild = ns.UnfavoriteGuild }
    if block[cmd] then
        if not ns.NeedFeature("blocks") then return end
        if rest == "" and UnitIsPlayer("target") and not cmd:find("guild") then
            rest = select(2, ns.UnitFull("target")) or ""
        end
        return block[cmd](rest)
    end
    if cmd == "blocks" then return ns.NeedFeature("blocks") and ns.OpenBlockPage() end
    if cmd == "board" then return ns.ToggleBoard(rest:lower()) end
    if cmd == "form" or cmd == "join" or cmd == "merge" then
        ns.SetView(cmd)
        if not (DraftPickBoard and DraftPickBoard:IsVisible()) then ns.OpenBoard() end
        return
    end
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

-- The optional /dp shortcut (on unless turned off in the settings). Set up once every
-- addon has loaded: if another addon already owns /dp, Draft Pick leaves it alone.
function ns.ShortcutOn() return not (DraftPickDB and DraftPickDB.dp == false) end
local function DpOwner()
    for key in pairs(SlashCmdList) do
        if key ~= "DRAFTPICKDP" then
            for i = 1, 20 do
                local v = _G["SLASH_" .. key .. i]
                if type(v) ~= "string" then break end
                if v:lower() == "/dp" then return key end
            end
        end
    end
end
function ns.ApplyShortcut()
    if hash_SlashCmdList then hash_SlashCmdList["/DP"] = nil end
    SlashCmdList.DRAFTPICKDP, SLASH_DRAFTPICKDP1 = nil, nil
    if not ns.ShortcutOn() then return end
    local owner = DpOwner()
    if owner then
        return ns.Print(("/dp already belongs to another addon (%s); use /draft."):format(owner))
    end
    SLASH_DRAFTPICKDP1 = "/dp"
    SlashCmdList.DRAFTPICKDP = function(msg) ns.HandleSlash(msg) end
end
function ns.SetShortcut(on)
    if on then DraftPickDB.dp = nil else DraftPickDB.dp = false end
    ns.ApplyShortcut()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGIN" then return ns.ApplyShortcut() end
    if name ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    ns.freshInstall = DraftPickDB == nil and DraftPickCharDB == nil -- the Welcome popup (WhatsNew.lua)
    DraftPickDB = DraftPickDB or {}
    if ns.CreateSettings then ns.CreateSettings() end
    ns.Log("basic", "loaded. /draft help lists the commands.")
end)
