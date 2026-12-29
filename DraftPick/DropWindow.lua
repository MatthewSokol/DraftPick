-- Draft Pick: what wishlist drops look like (Drops.lua decides). The drop window: the item, its
-- tier on your list, who else wants it, and Need, Greed and Pass, until you roll or the time is
-- up. The banner: a few seconds, green for yours and blue for a party member's, always saying
-- which in words. The congratulations window: Party, Whisper or Dismiss. The game's own roll
-- windows stay as they are. The edge of the screen flashes only for main spec items.
local _, ns = ...

local GREEN, BLUE = { 0.2, 1, 0.4 }, { 0.35, 0.65, 1 }
local BACKDROP = { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } }

local flash
local function Flash(c)
    if not flash then
        flash = CreateFrame("Frame", nil, UIParent)
        flash:SetAllPoints()
        flash:SetFrameStrata("FULLSCREEN")
        flash.tex = flash:CreateTexture(nil, "BACKGROUND")
        flash.tex:SetAllPoints()
        flash.tex:SetTexture("Interface\\FullScreenTextures\\LowHealth")
        flash.tex:SetBlendMode("ADD")
        flash:SetScript("OnUpdate", function(self, dt)
            self.t = self.t + dt
            if self.t > 1.6 then return self:Hide() end
            self:SetAlpha(math.abs(math.sin(self.t * math.pi / 0.8)) * 0.8) -- two soft pulses
        end)
    end
    flash.t = 0
    flash.tex:SetDesaturated(true)
    flash.tex:SetVertexColor(c[1], c[2], c[3])
    flash:SetAlpha(0)
    flash:Show()
end

local function Box(name, w, h, c)
    local f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    f:SetSize(w, h)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetBackdrop(BACKDROP)
    f:SetBackdropColor(0.03, 0.03, 0.03, 0.95)
    f:SetBackdropBorderColor(c[1], c[2], c[3])
    f:EnableMouse(true)
    ns.DemoMark(f)
    f:Hide()
    return f
end
local function Text(f, font, x, y, w)
    local t = f:CreateFontString(nil, "OVERLAY", font)
    t:SetPoint("TOPLEFT", x, y)
    t:SetWidth(w)
    t:SetJustifyH("LEFT")
    t:SetWordWrap(false)
    return t
end
local function Button(f, text, w, x, onClick)
    local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    b:SetPoint("BOTTOMLEFT", x, 10)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end
local function Icon(link)
    local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local icon = instant and link and select(5, instant(link))
    return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- The drop windows: one per roll, stacked down from the first, which can be dragged.
local windows = {}
local function Place()
    local n = 0
    for _, w in ipairs(windows) do
        if w.roll then
            local pos = DraftPickDB.dropPos
            w:ClearAllPoints()
            w:SetPoint("TOP", UIParent, "TOP", pos and pos[1] or 0, (pos and pos[2] or -150) - n * 118)
            n = n + 1
        end
    end
end

local function NewWindow()
    local w = Box(nil, 380, 112, GREEN)
    w.roll = false
    w:SetMovable(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", w.StartMoving)
    w:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x = self:GetCenter()
        DraftPickDB.dropPos = { x - UIParent:GetWidth() / 2, self:GetTop() - UIParent:GetTop() }
        Place()
    end)
    w.icon = w:CreateTexture(nil, "ARTWORK")
    w.icon:SetSize(40, 40)
    w.icon:SetPoint("TOPLEFT", 12, -12)
    local hover = CreateFrame("Frame", nil, w)
    hover:SetAllPoints(w.icon)
    hover:EnableMouse(true)
    hover:SetScript("OnEnter", function(self)
        if not w.roll or w.roll.demo then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetLootRollItem(w.roll.id)
        GameTooltip:Show()
    end)
    hover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    w.name = Text(w, "GameFontNormal", 60, -12, 306)
    w.why = Text(w, "GameFontHighlight", 60, -28, 306)
    w.wants = Text(w, "GameFontHighlightSmall", 60, -44, 306)
    w.note = Text(w, "GameFontNormalSmall", 12, -60, 354)
    w.need = Button(w, NEED or "Need", 84, 10, function() ns.Roll(w.roll, 1) end)
    w.greed = Button(w, GREED or "Greed", 84, 98, function() ns.Roll(w.roll, 2) end)
    w.pass = Button(w, PASS or "Pass", 84, 186, function() ns.Roll(w.roll, 0) end)
    w.stop = Button(w, "Stop", 84, 284, function() w.roll.auto, w.roll.note = nil, "Auto roll stopped: your call."; ns.RefreshDrop(w.roll) end)
    w.bar = CreateFrame("StatusBar", nil, w)
    w.bar:SetPoint("BOTTOMLEFT", 6, 5)
    w.bar:SetPoint("BOTTOMRIGHT", -6, 5)
    w.bar:SetHeight(3)
    w.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    w.bar:SetStatusBarColor(GREEN[1], GREEN[2], GREEN[3])
    w:SetScript("OnUpdate", function(self)
        local r = self.roll
        if not r then return self:Hide() end
        local left = r.ends - GetTime()
        self.bar:SetValue(math.max(0, left / r.total))
        if left < -2 then ns.HideDrop(r.id) end -- the game never said it ended
    end)
    w.bar:SetMinMaxValues(0, 1)
    windows[#windows + 1] = w
    return w
end

local function WindowOf(id) for _, w in ipairs(windows) do if w.roll and w.roll.id == id then return w end end end

function ns.RefreshDrop(r)
    local w = WindowOf(r.id)
    if not w then return end
    w.icon:SetTexture(r.icon or Icon(r.link))
    w.name:SetText(r.link)
    w.why:SetText((r.tier <= 4 and "On your wishlist: " or "Not on your wishlist: ") .. ns.TierText(r.tier))
    w.wants:SetText(#r.wants > 0 and ("|cff66aaffAlso wanted by|r " .. ns.WantsText(r.wants)) or (r.bop and "Binds when picked up" or ""))
    w.note:SetText(r.auto and ("Rolling %s in %d..."):format(r.autoKind == 2 and "Greed" or "Need", r.auto) or r.note or "")
    w.need:SetEnabled(r.need and true or false)
    w.greed:SetEnabled(r.greed and true or false)
    w.stop:SetShown(r.auto ~= nil)
end

function ns.ShowDrop(r)
    local w
    for _, x in ipairs(windows) do if not x.roll then w = x; break end end
    w = w or NewWindow()
    w.roll, r.total = r, math.max(1, r.ends - GetTime())
    w:Show()
    Place()
    ns.RefreshDrop(r)
    if r.tier <= 2 then Flash(GREEN) end
    if PlaySound and SOUNDKIT and SOUNDKIT.UI_EPICLOOT_TOAST and r.tier <= 2 then PlaySound(SOUNDKIT.UI_EPICLOOT_TOAST) end
end
function ns.HideDrop(id)
    local w = WindowOf(id)
    if w then w.roll = false; w:Hide(); Place() end
end

-- The banner: mine (green, "On your wishlist") or a party member's (blue, who wants it). It
-- goes away by itself; several at once wait their turn.
local banner, queue, busy = nil, {}, false
local function Next()
    local b = table.remove(queue, 1)
    if not b then busy = false; return banner:Hide() end
    busy = true
    local c = b.mine and GREEN or BLUE
    banner:SetBackdropBorderColor(c[1], c[2], c[3])
    banner.icon:SetTexture(b.icon or Icon(b.link))
    banner.name:SetText(b.link .. " dropped")
    banner.who:SetText((b.mine and "|cff33ff66On your wishlist:|r " or "|cff66aaffParty member wants it:|r ") .. b.text)
    banner:Show()
    if b.main then Flash(c) end
    C_Timer.After(#queue > 0 and 3 or 6, Next)
end
function ns.ShowDropBanner(link, text, mine, main, icon)
    if not banner then
        banner = Box("DraftPickDropBanner", 380, 52, BLUE)
        banner:SetPoint("TOP", UIParent, "TOP", 0, -90)
        banner:EnableMouse(false)
        banner.icon = banner:CreateTexture(nil, "ARTWORK")
        banner.icon:SetSize(32, 32)
        banner.icon:SetPoint("LEFT", 10, 0)
        banner.name = Text(banner, "GameFontNormal", 50, -10, 320)
        banner.who = Text(banner, "GameFontHighlight", 50, -28, 320)
    end
    queue[#queue + 1] = { link = link, text = text, mine = mine, main = main, icon = icon }
    if not busy then Next() end
end

-- "Bob won [item]. Congratulate?" One click, one message; it leaves by itself after 20 seconds.
local grats, waiting = nil, {}
local function NextGrats()
    grats.win = table.remove(waiting, 1) or false
    local w = grats.win
    if not w then return grats:Hide() end
    grats:Show()
    grats.name:SetText((w.name:match("^[^-]+") or w.name) .. " won " .. w.link)
    grats.why:SetText("On their wishlist: " .. ns.TierText(w.tier) .. ". Congratulate?")
    C_Timer.After(20, function() if grats.win == w then NextGrats() end end)
end
function ns.ShowGrats(w)
    if not grats then
        grats = Box("DraftPickGrats", 380, 84, BLUE)
        grats.win = false
        grats:SetPoint("TOP", UIParent, "TOP", 0, -30)
        grats.name = Text(grats, "GameFontNormal", 14, -12, 352)
        grats.why = Text(grats, "GameFontHighlight", 14, -30, 352)
        local function Say(channel) return function() local g = grats.win; NextGrats(); ns.Congratulate(g.name, g.link, channel) end end
        Button(grats, PARTY or "Party", 100, 12, Say("PARTY"))
        Button(grats, WHISPER or "Whisper", 100, 118, Say("WHISPER"))
        Button(grats, "Dismiss", 100, 224, NextGrats)
    end
    waiting[#waiting + 1] = w
    if not grats.win then NextGrats() end
end

-- The tour's made-up drops: a window, a banner and a win (Demo.lua's names and items).
function ns.DemoDrops(link, icon, other, otherIcon, who)
    ns.DemoDropsEnd()
    ns.ShowDrop({ id = "demo", demo = true, link = link, icon = icon, item = 0, tier = 1, bop = true, need = true, greed = true,
        ends = GetTime() + 600, wants = { { name = who, tier = 4 } } })
    ns.ShowDropBanner(other, who .. " (MS BiS)", false, false, otherIcon)
    ns.ShowGrats({ name = who, link = other, tier = 1 })
end
function ns.DemoDropsEnd()
    ns.HideDrop("demo")
    wipe(queue); wipe(waiting)
    if banner then banner:Hide() end
    if grats then grats.win = false; grats:Hide() end
end
