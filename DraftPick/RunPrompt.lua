-- Draft Pick: when your group splits up after an instance, asks whether to favorite or block
-- each player you ran with (RunTrack.lua; the favorites and block lists flag). Each row: their
-- name, level and class, what your other addons know about their run (RunInfo.lua), and three
-- radio buttons: Favorite, No change (the default) and Block. A click saves at once; No change
-- puts them back as they were. Close, the X or Esc ends the question.
local _, ns = ...

local LINES, LINE_H, WIDTH = 7, 38, 620
local CHOICES = { { "fav", "Favorite" }, { "none", "No change" }, { "block", "Block" } }
local frame, players, offset = nil, {}, 0

-- Their own entry, the one the radio buttons change (a guild's isn't touched).
local function Status(full)
    if ns.IsFavoriteCharacter(full) then return "fav" end
    if ns.IsBlockedCharacter(full) then return "block" end
    return "none"
end

-- Where they stood before the question, whatever the entry (Blocks.lua ns.ListStatus).
local function Standing(full)
    local kind, why = ns.ListStatus(full)
    if kind == "fav" then return "  |cffffd100(" .. (why == "favorite" and "favorite" or ("favorite " .. why)) .. ")|r" end
    if kind == "block" then return "  |cffff6060(" .. ((why == "blocked" or why == "ignored") and why or ("blocked " .. why)) .. ")|r" end
    return ""
end

-- Puts a player where the choice says; No change: back to how they were.
local function Apply(p, choice)
    local want = choice == "none" and p.was or choice
    local now = Status(p.name)
    if want == now then return end
    if want == "fav" then ns.FavoriteCharacter(p.name)
    elseif want == "block" then ns.BlockCharacter(p.name)
    elseif now == "fav" then ns.UnfavoriteCharacter(p.name)
    else ns.UnblockCharacter(p.name) end
end

local function Refresh()
    offset = math.max(0, math.min(offset, #players - LINES))
    for i, row in ipairs(frame.rows) do
        local p = players[offset + i]
        row.player = p
        row:SetShown(p ~= nil)
        if p then
            local class = p.class and LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[p.class] or p.class or ""
            row.name:SetText(("%s  |cffbbbbbb%s %s|r%s"):format(ns.DisplayName(p.name), p.level or "", class, p.standing))
            local c = p.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[p.class]
            row.name:SetTextColor(c and c.r or 1, c and c.g or 1, c and c.b or 1)
            row.info:SetText(p.line ~= "" and p.line or "no stats from your addons")
            for j, r in ipairs(row.radios) do r:SetChecked(p.choice == CHOICES[j][1]) end
        end
    end
end

local function Create()
    frame = CreateFrame("Frame", "DraftPickRunPrompt", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, 120 + LINES * LINE_H)
    frame:SetPoint("CENTER", 0, 60)
    frame:SetFrameStrata("DIALOG")
    frame:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", 18, -16)
    frame.title:SetText("Draft Pick: your group split up")
    frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.summary:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -6)
    frame.summary:SetWidth(WIDTH - 40)
    frame.summary:SetJustifyH("LEFT")
    local ask = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ask:SetPoint("TOPLEFT", frame.summary, "BOTTOMLEFT", 0, -6)
    ask:SetText("Favorite or block anyone you ran with? Each click saves. Friends and guildmates aren't listed.")
    frame.rows = {}
    for i = 1, LINES do
        local row = CreateFrame("Frame", nil, frame)
        row:SetSize(WIDTH - 36, LINE_H)
        row:SetPoint("TOPLEFT", 18, -88 - (i - 1) * LINE_H)
        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.name:SetPoint("TOPLEFT", 0, -2)
        row.name:SetWidth(320)
        row.name:SetJustifyH("LEFT")
        row.name:SetWordWrap(false)
        row.info = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.info:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
        row.info:SetWidth(330)
        row.info:SetJustifyH("LEFT")
        row.info:SetWordWrap(false)
        row.radios = {}
        for j, choice in ipairs(CHOICES) do
            local r = CreateFrame("CheckButton", nil, row, "UIRadioButtonTemplate")
            r:SetPoint("LEFT", row, "LEFT", 338 + (j - 1) * 84, 0)
            local label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            label:SetPoint("LEFT", r, "RIGHT", 2, 0)
            label:SetText(choice[2])
            r:SetScript("OnClick", function()
                local p = row.player
                if not p then return end
                p.choice = choice[1]
                Apply(p, choice[1])
                Refresh()
            end)
            row.radios[j] = r
        end
        frame.rows[i] = row
    end
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta; Refresh() end)
    frame.sources = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.sources:SetPoint("BOTTOMLEFT", 18, 20)
    frame.sources:SetWidth(WIDTH - 150)
    frame.sources:SetJustifyH("LEFT")
    local close = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    close:SetSize(96, 22)
    close:SetPoint("BOTTOMRIGHT", -18, 16)
    close:SetText(CLOSE or "Close")
    close:SetScript("OnClick", function() frame:Hide() end)
    local x = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    x:SetPoint("TOPRIGHT", -6, -6)
    x:SetScript("OnClick", function() frame:Hide() end)
    -- Hidden by Close, the X or Esc ends the question; Alt+Z hiding the whole UI doesn't.
    frame:SetScript("OnHide", function() if UIParent:IsShown() then ns.RunAsked() end end)
    if UISpecialFrames then table.insert(UISpecialFrames, "DraftPickRunPrompt") end
end

function ns.ShowRunPrompt(run)
    if not ns.Feature("blocks") or not run or (ns.IsDemo and ns.IsDemo()) then return end -- paused in the demo
    if ns.UsingNotes() then return ns.RunAsked() end -- Memberries asks about them itself
    if not frame then Create() end
    if frame.run ~= run then -- a new question
        frame.run, offset, players = run, 0, {}
        local info = ns.RunInfo(run)
        for _, key in ipairs(run.order) do
            local m = run.met[key]
            m.name = ns.OldName(m.name)
            players[#players + 1] = { key = key, name = m.name, class = m.class, level = m.level, was = Status(m.name), standing = Standing(m.name),
                choice = "none", line = ns.RunLine(info, run, key) }
        end
        frame.summary:SetText(ns.RunSummary(info, run))
        frame.sources:SetText(ns.RunSources())
    end
    Refresh()
    frame:Show()
end
