-- Draft Pick: the demo tour (/draft demo; wow-mod-dev demo.md). One step per feature, in the
-- README's order, on the real board beside the Group Finder, filled with made-up players,
-- groups and whispers (Demo.lua). A small tour panel (Back, Next, End tour, the step count)
-- sits beside the right edge of what the step shows, and can be dragged anywhere. Each step's
-- lines show in the panel and in chat. Nothing of it is saved: End tour, /reload or logging
-- out ends it, and your own settings come back.
local _, ns = ...

local function Say(msg) ns.Print("|cffffd200Tour:|r " .. msg) end -- always prints: the player asked

local function View(v) return function() ns.SetView(v) end end
local STEPS = {
    { key = "form", title = "Form: fill your group", stage = View("form"), lines = {
        "Made-up solo players, ranked by the real rules for your level and zone. The % is how well each fits.",
        "Proposed, at the top: your best pick for each open seat. Inv next and Msg next work through them, one player per click.",
        "Inv and Msg act on one player per click; right-click a row to whisper, invite or message too. In the tour they do nothing." } },
    { key = "target", title = "The target group", stage = View("form"), lines = {
        "Under the list: the class to look for in each open seat, worked out around the players you already have.",
        "Steer it with the damage preference, Gear for and the Need boxes at the top of the board.",
        "Hover a slot to see what it's looking for and how many on the board offer it." } },
    { key = "weights", title = "Weights", weights = true, stage = function() ns.SetView("form"); ns.ShowWeights(true) end, lines = {
        "Drag a handle on the radar (or scroll over it) to change how much level, distance, utility, loot and group makeup count.",
        "The five always add up to 100%. Under the chart, Must-haves: tick what the dungeon needs (water, a disease cure...).",
        "Whatever you change in the tour is the tour's own: your weights come back when it ends." } },
    { key = "dungeon", title = "Dungeon and distance", stage = View("form"), lines = {
        "The Dungeon list narrows the board to the dungeons you tick: kill XP, levels and distance follow them.",
        "Players near you (or near the dungeon's entrance) show green in Zone and rank higher.",
        "Players so high the dungeon gives them no kill XP are hidden; the footer counts them." } },
    { key = "join", title = "Join and Merge", stage = function() ns.SetView(IsInGroup() and "merge" or "join") end, lines = {
        "Join (while you're solo): made-up groups you could join, the best one above the line. Msg whispers the leader your join template.",
        "My role is the Group Finder's own setting (a copy, in the tour). Groups with no seat for you sink to the bottom at 0%.",
        "Merge (while you're in a group): groups whose members would fill your open seats.",
        "Groups can only be whispered: the Group Finder has no invite or apply for them." } },
    { key = "musts", title = "Must-haves", weights = true,
      stage = function() ns.SetView(IsInGroup() and "merge" or "join"); ns.ShowWeights(true) end, lines = {
        "An Advanced feature, on for the tour: Disease cure and Lockpicking are ticked for this dungeon, under the Weights chart.",
        "A group that would leave one uncovered, with no seat left for someone who covers it, drops to 0%; Why says what's missing.",
        "Tick Hide who'd leave one uncovered to take them off the list; Default must-haves clears the ticks." } },
    { key = "whispers", title = "The whisper panel", stage = function() ns.DemoWhispers(); ns.SetView("form") end, lines = {
        "While you're listed, whispers from players outside your group, friends and guild show here, with why they fit or don't.",
        "Hover a row for the whisper and the reply. Inv for a fit, Reply for a line tailored to the reason, x to dismiss.",
        "One player per click: Draft Pick never invites or replies on its own." } },
    { key = "listing", title = "Listing your group", stage = View("form"), lines = {
        "On the Group Finder's listing tab, Draft Pick comment (above the comment box) suggests one from your target group.",
        "Copy it into the comment (Ctrl+C, Ctrl+V), then list with Blizzard's button. Addons can't write the comment themselves.",
        "Have a look there after the tour." } },
    { key = "seen", title = "Draft Pick listings", stage = View("form"), lines = {
        "Other Draft Picks looking for a group show here too, beside the Group Finder's own listings: DP or Bz before the name says which.",
        "They see you the same way while the board is open for a dungeon: name, level, class, roles, dungeon and open seats.",
        "The list at the board's top right changes that: Blizzard only keeps Draft Pick listings out, both ways." } },
    { key = "lists", title = "Favorites and block lists", stage = View("lists"), lines = {
        "An Advanced feature, on for the tour: favorites get a gold star and rank higher; blocked players turn red.",
        "Right-click a row on the board to favorite or block that player or their guild. This tab lists all four lists.",
        "Turn it on for real in /draft advanced." } },
    { key = "goals", title = "Instance goals", stage = View("goals"), lines = {
        "What you still want from a dungeon: XP, quests and a loot wishlist. Each item has a tier, from MS BiS (main spec, best in slot) to Don't care.",
        "The list fills itself in. Click an item to change its tier: Save makes the list manual, and Refresh fills it in again. It also opens beside the listing tab.",
        "Gear competition counts only what someone still wants, and Draft Pick users in a group share lists. These are made up; nothing is saved." } },
    { key = "group", title = "Your group's goals", stage = function() ns.SetView("goals"); ns.ShowGroupGoals() end, lines = {
        "Group's goals on the Goals tab (or /draft group) shows what everyone in your group with Draft Pick wants from a dungeon you pick.",
        "Each row: the item, the highest tier anyone wants it at, who wants it and how much, and what drops it. The two tier lists on top show more or less.",
        "The last line names who hasn't shared. It's what each Draft Pick shares, from whichever goals source that player picked." } },
    { key = "drops", title = "Wishlist drops", stage = function() ns.SetView("goals"); ns.DemoDropsShow() end, lines = {
        "In a dungeon, an item on your wishlist opens a window with its tier, who else wants it, and Need, Greed and Pass.",
        "One a party member wants shows a short blue banner, and when they win it you can congratulate them, one click.",
        "What shows is in /draft wishlist. In the Advanced settings, auto rolls can Need items from a tier you pick, and Greed the rest, after 5 seconds unless you stop them." } },
    { key = "settings", title = "Settings", stage = function() ns.OpenSettings() end, lines = {
        "Draft Pick's settings (the cog on the board, or /draft settings): chat logging, the board and the /dp shortcut.",
        "The Msg template ({name}, {class}, {level} and {dungeon} are filled in), and whether Msg sends it or opens the whisper box.",
        "Also how high is too high for kill XP, and whether whispers from players who don't fit show in chat." } },
    { key = "start", title = "Your turn", stage = View("form"), lines = {
        "That's the tour. Search for your dungeon on the Group Finder's Browse tab: the board opens beside it (/dp opens it too).",
        "Turn on the Advanced features in /draft advanced; /draft help lists the commands.",
        "Replay the tour any time: /draft demo." } },
}
ns.DEMO_STEPS = STEPS

-- The tour panel, in the board's style: beside the right edge of the rightmost Draft Pick
-- frame on screen (the board, or the Weights or whisper panel beside it), else top centre.
local panel, step
local function BuildPanel()
    local f = CreateFrame("Frame", "DraftPickTour", UIParent, "BackdropTemplate")
    f:SetWidth(300)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    f:SetBackdropColor(0.03, 0.03, 0.03, 1)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() f.dragged = true; f:StartMoving() end)
    f:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("Draft Pick tour")
    f.count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.count:SetPoint("TOPRIGHT", -12, -11)
    ns.DemoMark(f, "BOTTOMRIGHT", "TOPRIGHT", -8, 2)
    f.heading = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.heading:SetPoint("TOPLEFT", 12, -30)
    f.heading:SetWidth(276)
    f.heading:SetJustifyH("LEFT")
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.text:SetPoint("TOPLEFT", f.heading, "BOTTOMLEFT", 0, -6)
    f.text:SetWidth(276)
    f.text:SetJustifyH("LEFT")
    f.text:SetSpacing(3)
    local function Button(text, x, onClick)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(86, 22)
        b:SetPoint("BOTTOMLEFT", x, 10)
        b:SetText(text)
        b:SetScript("OnClick", onClick)
        return b
    end
    f.back = Button("Back", 10, function() ns.DemoGo(step - 1) end)
    f.next = Button("Next", 107, function() ns.DemoGo(step + 1) end)
    Button("End tour", 204, function() ns.DemoEnd() end)
    return f
end

local function Place()
    if not panel or panel.dragged then return end
    -- Under the board, left-aligned: to its right it covered the buffs at the screen's top right.
    panel:ClearAllPoints()
    panel:SetClampedToScreen(true)
    if DraftPickBoard and DraftPickBoard:IsVisible() then
        panel:SetPoint("TOPLEFT", DraftPickBoard, "BOTTOMLEFT", 0, -4)
    else panel:SetPoint("TOP", UIParent, "TOP", 0, -80) end
end

local function Refresh()
    ns.RunFeatureHooks("blocks"); ns.RunFeatureHooks("musthaves")
    ns.RefreshDemoMarks()
    if ns.RefreshSettings then ns.RefreshSettings() end
    ns.RunFeatureHooks("goals") -- last: the tour's made-up goals in, or yours back, then the board is ranked once
    if ns.RefreshWhispers then ns.RefreshWhispers() end
    if ns.ResetGoalEditors then ns.ResetGoalEditors() end
end

function ns.DemoGo(i)
    if i < 1 or i > #STEPS then return end
    if not ns.IsDemo() then
        ns.DemoStart()
        Refresh()
        Say("made-up players, groups and whispers on the real board, marked DEMO. Nothing is saved or sent; "
            .. "End tour, /draft demo off or /reload ends it.")
    end
    step = i
    local s = STEPS[i]
    panel = panel or BuildPanel()
    panel.count:SetText(i .. "/" .. #STEPS)
    panel.heading:SetText(s.title)
    panel.text:SetText(table.concat(s.lines, "\n"))
    panel:SetHeight(30 + (panel.heading:GetStringHeight() or 14) + 6 + (panel.text:GetStringHeight() or 80) + 44)
    panel.back:SetEnabled(i > 1)
    panel.next:SetEnabled(i < #STEPS)
    panel:SetShown(not ns.demoShots)
    if not s.weights then ns.ShowWeights(false) end
    if s.key ~= "drops" then ns.DemoDropsEnd() end
    if s.key ~= "group" then ns.HideGroupGoals() end
    Say("|cffffffff" .. i .. "/" .. #STEPS .. " " .. s.title .. "|r")
    for _, line in ipairs(s.lines) do Say(line) end
    Place()
    ns.OpenBoard() -- the Group Finder with the board beside it (it shows a moment later)
    C_Timer.After(0.2, function()
        if not ns.IsDemo() or step ~= i then return end
        if s.stage then s.stage() end
        Place()
    end)
end

function ns.DemoEnd()
    if not ns.IsDemo() then return end
    local dp = ns.ShortcutOn()
    ns.DemoStop()
    if ns.ShortcutOn() ~= dp then ns.ApplyShortcut() end -- /dp was changed in the tour's settings
    ns.DemoDropsEnd()
    ns.HideGroupGoals()
    if panel then panel:Hide() end
    ns.ShowWeights(false)
    if DraftPickBoard and not ns.BoardEnabled() then ns.UpdateBoardShown() end -- the tour had turned it on
    Refresh()
    if DraftPickBoard and DraftPickBoard:IsShown() then ns.StartListing() end -- it did nothing during the tour
    Say("ended: your own settings, lists and whispers are back.")
end

-- /draft demo [next|back|off|list|<step>]; /draft demo shots in dev builds (DemoShots.lua).
function ns.DemoCommand(arg)
    arg = (arg or ""):lower()
    if arg == "" or arg == "start" or arg == "on" then ns.DemoGo(1)
    elseif arg == "next" then ns.DemoGo(ns.IsDemo() and step + 1 or 1)
    elseif arg == "back" then if ns.IsDemo() then ns.DemoGo(step - 1) end
    elseif arg == "off" or arg == "end" or arg == "stop" then ns.DemoEnd()
    elseif arg == "shots" then
        if ns.DemoShotsToggle then ns.DemoShotsToggle() else ns.Print("screenshot mode is only in dev builds.") end
    elseif arg == "list" then
        for i, s in ipairs(STEPS) do ns.Print(i .. ". " .. s.key .. " - " .. s.title) end
    else
        for i, s in ipairs(STEPS) do
            if s.key == arg then return ns.DemoGo(i) end
        end
        ns.Print("/draft demo, then next, back, off, list, or a step: form, target, weights, dungeon, join, musts, whispers, listing, lists, goals, group, drops, settings, start.")
    end
end
