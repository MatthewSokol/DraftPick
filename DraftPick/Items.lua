-- Draft Pick: what an item is, for instance goals. Its slot, armor or weapon type, main stats
-- and item level, and from its tooltip whether it's a class item, has a Use: effect, belongs
-- to a set or binds on pickup. How much a class wants it (by how it plays, Data.lua's GEAR),
-- which narrows gear competition to the items players still want. Whether it's an upgrade
-- for you is Wishlist.lua's.
local _, ns = ...

local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local Stats = (C_Item and C_Item.GetItemStats) or GetItemStats
local Here = (C_Item and C_Item.IsItemDataCachedByID) or function() return false end -- told without asking the server

local WEAPON = { [0] = "axe", [1] = "axe", [2] = "bow", [3] = "gun", [4] = "mace", [5] = "mace", [6] = "polearm",
    [7] = "sword", [8] = "sword", [10] = "staff", [13] = "fist", [15] = "dagger", [16] = "thrown", [18] = "crossbow", [19] = "wand" }
local ARMOR = { [1] = "cloth", [2] = "leather", [3] = "mail", [4] = "plate", [6] = "shield", [7] = "libram", [8] = "idol", [9] = "totem" }
local STAT = { ITEM_MOD_STRENGTH_SHORT = "STR", ITEM_MOD_AGILITY_SHORT = "AGI", ITEM_MOD_INTELLECT_SHORT = "INT",
    ITEM_MOD_SPIRIT_SHORT = "SPI", ITEM_MOD_STAMINA_SHORT = "STA" }

function ns.IsRecipe(id)
    if type(id) ~= "number" or not Instant then return false end
    return select(6, Instant(id)) == 9
end

-- One of the game's format strings ("Classes: %s") as a pattern.
local function Pattern(fmt)
    if type(fmt) ~= "string" then return nil end
    fmt = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. fmt .. "$"
end
ns.FormatPattern = Pattern
local CLASSES, SET = Pattern(ITEM_CLASSES_ALLOWED), Pattern(ITEM_SET_NAME)
local SKILL = Pattern(ITEM_MIN_SKILL) -- "Requires %s (%d)"
local USE, BOP, KNOWN = ITEM_SPELL_TRIGGER_ONUSE, ITEM_BIND_ON_PICKUP, ITEM_SPELL_KNOWN

local function ClassTokens(text)
    local names, out = {}, {}
    for _, t in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
        for token, name in pairs(type(t) == "table" and t or {}) do names[name] = token end
    end
    text = tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") -- class names may come colored
    for part in text:gmatch("[^,]+") do
        local token = names[(part:gsub("^%s+", ""):gsub("%s+$", ""))]
        if token then out[token] = true end
    end
    return next(out) and out or nil
end

local scan
-- An item's tooltip lines, readable ones only. The tooltip data API is read without a frame, so no
-- addon's item post-calls run on these scans; the hidden scan tooltip is only for clients without it.
local function TipLines(id)
    local API = C_TooltipInfo and C_TooltipInfo.GetHyperlink
    if API then
        local out = {}
        local ok, data = pcall(API, "item:" .. id)
        local lines = ok and type(data) == "table" and ns.Readable(data) and data.lines
        if type(lines) ~= "table" or not ns.Readable(lines) then return out end
        local Surface = TooltipUtil and TooltipUtil.SurfaceArgs
        for _, line in ipairs(lines) do
            if type(line) == "table" and ns.Readable(line) then
                if Surface and line.leftText == nil and line.args then pcall(Surface, line) end
                local t = line.leftText
                if type(t) == "string" and ns.Readable(t) then out[#out + 1] = t end
            end
        end
        return out
    end
    scan = scan or CreateFrame("GameTooltip", "DraftPickScanTip", nil, "GameTooltipTemplate")
    scan:SetOwner(WorldFrame, "ANCHOR_NONE")
    scan:ClearLines()
    scan:SetHyperlink("item:" .. id)
    local out = {}
    for i = 1, scan:NumLines() do
        local fs = _G["DraftPickScanTipTextLeft" .. i]
        local t = fs and fs:GetText()
        if type(t) == "string" and ns.Readable(t) then out[#out + 1] = t end
    end
    scan:Hide()
    return out
end

local cache, pending, loaded = {}, {}, {}
-- Loot lists name items this game doesn't have. One the server says no to, or that two questions bring nothing for, isn't
-- asked for again until you log in or /reload: each answer refreshes everything, which would ask again, without end.
-- One that comes after all, or drops, counts again at once.
local asks, missing, vain = {}, {}, {} -- questions, false in missing once it dropped, and late answers that brought nothing
function ns.ItemMissing(id) return missing[id] == true end
local function GaveUp(id) return missing[id] or (asks[id] or 0) > 2 end
-- It dropped, so this game has it, whatever the server says. True when it counted as missing until now.
function ns.ItemDropped(id)
    local was = ns.ItemMissing(id)
    if was then asks[id], vain[id] = nil, nil end
    missing[id] = false
    return was
end

local waiting = false
local function Loaded()
    if waiting then return end
    waiting = true -- one refresh for a burst of items
    C_Timer.After(0.5, function()
        waiting = false
        for _, fn in ipairs(loaded) do fn() end
    end)
end

-- { id, name, link, quality, ilvl, minLevel, slot (equip location), icon, weapon ("sword"...),
-- armor ("cloth"... "shield", "libram"...), stats { STR, AGI, INT, SPI, STA }, recipe (its
-- profession), skill (the rank it takes), classes ({ MAGE = true } for a class item), use, set, bop }. nil until the game
-- has the item: it's asked for then, and ns.OnItemsLoaded's functions run when it comes or turns out missing.
function ns.ItemFacts(id)
    if type(id) ~= "number" or not Info then return nil end
    if cache[id] then return cache[id] end
    if missing[id] and not Here(id) then return nil end
    local name, link, quality, ilvl, minLevel, _, _, _, slot, icon, _, classID, subclassID = Info(id)
    if not name then
        if GaveUp(id) then return nil end
        if not pending[id] then asks[id] = (asks[id] or 0) + 1 end
        if GaveUp(id) then
            if missing[id] == nil then missing[id] = true; Loaded() end
            return nil
        end
        pending[id] = true
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
        return nil
    end
    if GaveUp(id) then missing[id], asks[id] = nil, nil; Loaded() end -- it came after all: back on the lists
    local f = { id = id, name = name, link = link, quality = quality, ilvl = ilvl, minLevel = minLevel, slot = slot,
        icon = icon, stats = {} }
    if classID == 2 then f.weapon = WEAPON[subclassID] or "other"
    elseif classID == 4 then f.armor = ARMOR[subclassID] -- nil for rings, necks, trinkets and held off-hands
    elseif classID == 9 then f.recipe = Instant and select(3, Instant(id)) or "?" end
    local s = Stats and link and Stats(link)
    for k, v in pairs(type(s) == "table" and s or {}) do if STAT[k] then f.stats[STAT[k]] = v end end
    for _, line in ipairs(TipLines(id)) do
        local classes = CLASSES and line:match(CLASSES)
        if classes then f.classes = ClassTokens(classes) end
        if USE and line:sub(1, #USE) == USE then f.use = true end
        if SET and line:match(SET) then f.set = true end
        if BOP and line == BOP then f.bop = true end
        if f.recipe and SKILL and not f.skill then f.skill = tonumber(select(2, line:match(SKILL)) or nil) end
    end
    cache[id] = f
    return f
end

function ns.OnItemsLoaded(fn) loaded[#loaded + 1] = fn end

local knows = {} -- which recipes you know (RecipeKnown)
local ev = CreateFrame("Frame")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
for _, e in ipairs({ "NEW_RECIPE_LEARNED", "SKILL_LINES_CHANGED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event, id, success)
    if event ~= "GET_ITEM_INFO_RECEIVED" then knows = {}; return end
    if not pending[id] then -- late: is it here after all? Not without end: looking can ask the server again
        if GaveUp(id) and success ~= false and (vain[id] or 0) < 9 and not ns.ItemFacts(id) then vain[id] = (vain[id] or 0) + 1 end
        return
    end
    pending[id] = nil
    if success == false and missing[id] == nil then missing[id] = true end
    Loaded()
end)

-- Whether you know a recipe: kept until you learn one or a skill changes, as the game makes its whole tooltip to tell.
function ns.RecipeKnown(id)
    if not KNOWN then return false end
    if knows[id] ~= nil then return knows[id] end
    local lines, known = TipLines(id), false
    for _, line in ipairs(lines) do known = known or line == KNOWN end
    if #lines > 1 then knows[id] = known end -- a line or none: the game doesn't have the item yet
    return known
end

-- The item a recipe teaches you to make, or nil when nothing says. The game's own data first, by
-- the spell the recipe teaches; AtlasLoot, when you have it, for what the game leaves out.
local makes = {} -- false: its spell makes no item
function ns.RecipeProduct(id)
    if makes[id] ~= nil then return makes[id] or nil end
    local GetSpell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
    local Schematic = C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic
    local data = type(AtlasLoot) == "table" and type(AtlasLoot.Data) == "table" and AtlasLoot.Data or {}
    local spells = {}
    pcall(function() spells[#spells + 1] = select(2, GetSpell(id)) end)
    pcall(function() spells[#spells + 1] = data.Recipe.GetRecipeData(id)[3] end)
    for _, spell in ipairs(spells) do
        local item
        pcall(function() item = Schematic(spell, false).outputItemID end)
        if type(item) ~= "number" or item <= 0 then item = nil; pcall(function() item = data.Profession.GetCreatedItemID(spell) end) end
        if type(item) == "number" and item > 0 and item ~= id then makes[id] = item; return item end
    end
    if #spells > 0 then makes[id] = false end -- no spell: the game doesn't have the recipe yet
end

-- Your professions and secondary skills by name, as recipes name them ("Leatherworking"), with
-- your rank (true when it isn't known). Forever has GetProfessions; older clients a skill list.
function ns.MyProfessions()
    local out = {}
    pcall(function()
        local list = { GetProfessions() } -- two professions, archaeology, fishing, cooking, first aid: any may be nil
        for i = 1, 6 do
            if list[i] then
                local name, _, rank = GetProfessionInfo(list[i])
                if type(name) == "string" then out[name] = tonumber(rank) or true end
            end
        end
    end)
    if next(out) then return out end
    pcall(function()
        for i = 1, GetNumSkillLines() do
            local name, header = GetSkillLineInfo(i)
            if type(name) == "string" and not header then out[name] = true end
        end
    end)
    return out
end

local SHIELD = { WARRIOR = true, PALADIN = true, SHAMAN = true }
local RELIC = { libram = "PALADIN", idol = "DRUID", totem = "SHAMAN" }
local RANGED_SLOT = { WARRIOR = true, ROGUE = true } -- bows, guns, crossbows and thrown, for their stats
local NOT_GEAR = { [""] = true, INVTYPE_BAG = true, INVTYPE_BODY = true, INVTYPE_TABARD = true, INVTYPE_QUIVER = true, INVTYPE_AMMO = true }

-- How well an item's main stats suit a way of playing (0 to 1); 0.5 without main stats.
local function StatFit(stats, want)
    local total = (stats.STR or 0) + (stats.AGI or 0) + (stats.INT or 0)
    if total == 0 then
        if (stats.SPI or 0) > 0 then return want.INT and 1 or 0 end
        return 0.5
    end
    local fit = 0
    for stat, w in pairs(want) do fit = fit + math.min(w, (stats[stat] or 0) / total) end
    return math.min(fit, 1)
end

-- How much a player of a class wants an item, 0 to 1. kinds: how they play ({ melee = 0.5,
-- caster = 0.5 }); nil or empty for the best of their ways. nil for recipes (up to professions).
function ns.ClassWants(class, level, kinds, f)
    local gear = ns.GEAR[class]
    if not gear or type(f) ~= "table" then return 0 end
    if f.recipe then return nil end
    if f.classes then return f.classes[class] and 1 or 0 end
    if NOT_GEAR[f.slot or ""] then return 0 end
    if f.armor == "shield" and not SHIELD[class] then return 0 end
    if RELIC[f.armor or ""] then return RELIC[f.armor] == class and 1 or 0 end
    local anyArmor = f.slot == "INVTYPE_CLOAK" or f.armor == "shield" or f.armor == nil
    if not anyArmor and f.armor ~= ns.Armor(class, level) then return 0 end
    local byKind = type(kinds) == "table" and next(kinds) ~= nil
    local total, best = 0, 0
    for kind, g in pairs(gear) do
        local fit = StatFit(f.stats or {}, g.stats)
        if f.weapon then
            local ranged = f.weapon == "bow" or f.weapon == "gun" or f.weapon == "crossbow" or f.weapon == "thrown"
            if not (g.weapons[f.weapon] or (ranged and RANGED_SLOT[class])) then fit = 0 end
        end
        if byKind then total = total + (kinds[kind] or 0) * fit else best = math.max(best, fit) end
    end
    return byKind and math.min(total, 1) or best
end

local SLOTS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
    INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
    INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 },
    INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 } }

function ns.WearableSlot(slot) return not NOT_GEAR[slot or ""] end

-- Whether a class can ever wear an item: its armor type (heavier armor comes at 40) and weapon
-- skills, whatever its stats. Rogues use one-handed axes in WoW Forever, unlike in Classic.
local RANK = { cloth = 1, leather = 2, mail = 3, plate = 4 }
local WIELDS = {
    WARRIOR = "axe bow gun mace polearm sword staff fist dagger thrown crossbow", PALADIN = "axe mace polearm sword",
    HUNTER = "axe bow gun polearm sword staff fist dagger thrown crossbow", ROGUE = "axe bow gun mace sword fist dagger thrown crossbow",
    PRIEST = "mace staff dagger wand", SHAMAN = "axe mace staff fist dagger", MAGE = "sword staff dagger wand",
    WARLOCK = "sword staff dagger wand", DRUID = "mace staff fist dagger",
}
local ONE_HAND_ONLY = { MAGE = true, WARLOCK = true, PRIEST = true, ROGUE = true } -- no two-handers but staves
function ns.CanEquip(class, f)
    if f.weapon and f.weapon ~= "other" then
        if f.slot == "INVTYPE_2HWEAPON" and f.weapon ~= "staff" and ONE_HAND_ONLY[class] then return false end
        return WIELDS[class] == nil or (" " .. WIELDS[class] .. " "):find(" " .. f.weapon .. " ", 1, true) ~= nil
    end
    if f.armor == "shield" then return SHIELD[class] == true end
    if RELIC[f.armor or ""] then return RELIC[f.armor] == class end
    local rank, mine = RANK[f.armor or ""], RANK[ns.Armor(class, 60)]
    return not (rank and mine) or rank <= mine
end

-- What an item would replace on you: a list of choices, each the links worn there together ({} for
-- an empty slot). A two-hander replaces both hands, and a two-hander you wear gives way whole.
function ns.WornChoices(slot, dual)
    local function Link(s) return GetInventoryItemLink("player", s) end
    local main, off = Link(16), Link(17)
    local mainSlot = main and Instant and select(4, Instant(main))
    if slot == "INVTYPE_2HWEAPON" then return { { main, off or nil } } end
    local out = {}
    for _, s in ipairs(SLOTS[slot or ""] or {}) do
        if s == 17 and slot == "INVTYPE_WEAPON" and not dual then break end
        if (s == 16 or s == 17) and mainSlot == "INVTYPE_2HWEAPON" then return { { main } } end
        out[#out + 1] = { Link(s) }
    end
    return out
end
function ns.IsWorn(id)
    for s = 1, 19 do if GetInventoryItemID("player", s) == id then return true end end
    return false
end

-- The lowest item level you wear in an item's slots (0 for an empty one).
function ns.WornLevel(slot)
    local low
    for _, s in ipairs(SLOTS[slot or ""] or {}) do
        local link = GetInventoryItemLink("player", s)
        local lvl = link and select(4, Info(link)) or 0
        low = math.min(low or lvl, lvl)
    end
    return low or 0
end
