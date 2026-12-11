-- Draft Pick: the target group strip under the board's list. One slot per role: a tick when
-- your group fills it, the role icon, the class (your member, or the one to look for), and
-- while Group makeup leads, the ideal class faded with a red X when your member isn't it.
local _, ns = ...

ns.COMP_HEIGHT = 54
local SLOT_W = 108
local ROLE = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }
local ROLE_NAME = { TANK = "Tank", HEALER = "Healer", DAMAGER = "Damage" }
local RELATION = { self = "you", friend = "friend", favorite = "favorite", guild = "guild", party = "group" }
local strip, slots = nil, {}

local function ClassName(class) return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class end

local function SetClassIcon(tex, class)
    local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if not c then tex:Hide(); return end
    tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
    tex:SetTexCoord(c[1], c[2], c[3], c[4])
    tex:Show()
end

local function Icon(parent, size, x)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetSize(size, size)
    tex:SetPoint("TOPLEFT", parent, "TOPLEFT", x, 0)
    return tex
end

local function Tip(sl)
    local role = ROLE_NAME[sl.role]
    if sl.member then
        local who = ("%s: %s (%s)."):format(role, ClassName(sl.member.class), RELATION[sl.member.relation] or "group")
        if sl.ideal and sl.ideal ~= sl.member.class then
            return who .. "\nBest for this dungeon: " .. ClassName(sl.ideal) .. ". Your group keeps its own player; the open slots make up for it."
        end
        return who .. (sl.ideal and "\nThe best class for this slot here." or "")
    end
    local sh = ns.WeightShares()
    local why = ("weighing Loot %d%% (the least gear competition) and Group makeup %d%% (the best fit for the dungeon)"):format(sh.loot, sh.makeup)
    return ("%s: look for a %s, %s.\n%d on the board offer this role."):format(role, ClassName(sl.pick), why, sl.count or 0)
end

function ns.CreateCompStrip(board, y)
    strip = CreateFrame("Frame", nil, board)
    strip:SetSize(5 * SLOT_W, ns.COMP_HEIGHT)
    strip:SetPoint("TOPLEFT", board, "TOPLEFT", 12, y)
    strip.label = strip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    strip.label:SetPoint("TOPLEFT", 0, 0)
    for i = 1, 5 do
        local f = CreateFrame("Frame", nil, strip)
        f:SetSize(SLOT_W - 4, 36)
        f:SetPoint("TOPLEFT", strip, "TOPLEFT", (i - 1) * SLOT_W, -16)
        f.box = Icon(f, 16, 0)
        f.box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
        f.tick = Icon(f, 16, 0)
        f.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        f.role = Icon(f, 16, 18)
        f.class = Icon(f, 18, 37)
        f.ideal = Icon(f, 16, 59)
        f.ideal:SetAlpha(0.35)
        f.ideal:SetDesaturated(true)
        f.cross = Icon(f, 16, 59)
        f.cross:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady")
        f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f.text:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -20)
        f.text:SetWidth(SLOT_W - 6)
        f.text:SetJustifyH("LEFT")
        f.text:SetWordWrap(false)
        f:EnableMouse(true)
        f:SetScript("OnEnter", function(self)
            if not self.slot then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(Tip(self.slot), 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        slots[i] = f
    end
end

function ns.RefreshCompStrip(comp)
    if not strip then return end
    local filled = 0
    for i, sl in ipairs(comp.slots) do
        local f = slots[i]
        f.slot = sl
        local atlas = ns.ROLE_ATLAS[ROLE[sl.role]]
        if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then f.role:SetAtlas(atlas) end
        f.tick:SetShown(sl.member ~= nil)
        local crossed = sl.member and sl.ideal and sl.ideal ~= sl.member.class
        SetClassIcon(f.class, sl.member and sl.member.class or sl.pick)
        f.class:SetAlpha(sl.member and 1 or 0.8)
        if crossed then SetClassIcon(f.ideal, sl.ideal) else f.ideal:Hide() end
        f.cross:SetShown(crossed and true or false)
        if sl.member then
            filled = filled + 1
            f.text:SetText(ClassName(sl.member.class) .. " (" .. (RELATION[sl.member.relation] or "group") .. ")")
            f.text:SetTextColor(0.4, 1, 0.4)
        else
            f.text:SetText(("%s: %d here"):format(ClassName(sl.pick or "?"), sl.count or 0))
            f.text:SetTextColor(1, 1, 1)
        end
    end
    local sh = ns.WeightShares()
    strip.label:SetText(("Target group (Loot %d%%, Group makeup %d%%): %d of 5"):format(sh.loot, sh.makeup, filled))
end

-- Hidden on the Join and Merge tabs, which rank groups instead.
function ns.ShowCompStrip(show)
    if strip then strip:SetShown(show) end
end
