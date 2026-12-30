-- Favorites, blocks and remembered guilds by full Forever names, and the one-time conversion (Blocks.lua).
local REALM, TARGET, IGNORED = "", { "Bob", "Stone" }, nil
UnitName = function(u) if u == "target" then return TARGET[1], TARGET[2] end return "Ann", "Lee" end
GetNormalizedRealmName = function() return REALM end
IsInGroup, IsInRaid = function() return false end, function() return false end
UnitExists, UnitIsPlayer, UnitIsVisible = function() return true end, function() return true end, function() return true end
GetGuildInfo = function() return "Stone Guild" end
C_FriendList = { IsIgnored = function(n) return n == IGNORED end }
KNOWN_EVENTS.UPDATE_MOUSEOVER_UNIT, KNOWN_EVENTS.PLAYER_TARGET_CHANGED, KNOWN_EVENTS.NAME_PLATE_UNIT_ADDED, KNOWN_EVENTS.WHO_LIST_UPDATE = true, true, true, true
time = time or function() return 500 end
DraftPickDB = { blocks = { guilds = {}, favGuilds = {},
  favs = { ["cat-hill"] = { name = "Cat-Hill", at = 10 }, ["dee"] = { name = "Dee", at = 5 }, ["eve-moor"] = { name = "Eve-Moor", at = 9 }, ["evemoor"] = { name = "EveMoor", at = 3 }, ["fay-low"] = { name = "Fay-Low", at = 1 } },
  chars = { ["gus-pike"] = { name = "Gus-Pike", at = 7 }, ["faylow"] = { name = "FayLow", at = 2 } },
  guildOf = { ["cat-hill"] = { guild = "New", at = 20 }, ["cathill"] = { guild = "Old", at = 10 }, ["dee"] = { guild = false, at = 1 } } } }
local ns = setmetatable({}, { __index = function() return function() end end })
ns.Readable, ns.Feature = function() return true end, function() return true end
local SAID; ns.Print = function(t) SAID = t end
LOAD_FILES({ "Blocks.lua" }, ns)
local function Count(t) local n = 0; for _ in pairs(t) do n = n + 1 end return n end
FIRE("PLAYER_LOGIN")
local b = DraftPickDB.blocks
EXPECT("1.1 every favorite kept, once each", Count(b.favs) == 3 and b.favs.cathill.name == "Cat Hill" and b.favs.dee and b.favs.evemoor.name == "Eve Moor", Count(b.favs))
EXPECT("1.2 on both lists under two spellings: the later choice", Count(b.chars) == 2 and b.chars.faylow and not b.favs.faylow)
EXPECT("1.3 guilds: the latest news", b.guildOf.cathill.guild == "New" and Count(b.guildOf) == 2)
EXPECT("1.4 the lists as they were are kept", b.before160.favs["cat-hill"].name == "Cat-Hill" and Count(b.before160.favs) == 5)
EXPECT("1.5 they match a listing now", ns.IsFavorite("Cat Hill") and ns.IsBlocked("Gus Pike"))
local same = b.favs; FIRE("PLAYER_LOGIN"); EXPECT("1.6 only once", b.favs == same)

local _, written = ns.UnitFull("target")
ns.BlockCharacter(written)
EXPECT("2.1 blocked by target: found by listing, shown as written", ns.IsBlocked("Bob Stone") and ns.IsBlocked("Bob Stone-Any") and b.chars.bobstone.name == "Bob Stone" and SAID:find("Bob Stone is blocked"), SAID)
ns.FavoriteCharacter("bob  stone "); EXPECT("2.2 typed another way: the same player, off the other list", b.favs.bobstone.name == "Bob stone" and not b.chars.bobstone, b.favs.bobstone.name)
ns.UnfavoriteCharacter("Bob Stone"); EXPECT("2.3 removed", not b.favs.bobstone and SAID == "Bob Stone is no longer a favorite.", SAID)
FIRE("PLAYER_TARGET_CHANGED"); EXPECT("2.4 their guild, by their listing's name", ns.GuildOf("Bob Stone") == "Stone Guild")
IGNORED = "Bob Stone"; EXPECT("2.5 the game's ignore list, asked by the name as written", ns.IsBlocked("Bob Stone")); IGNORED = nil

REALM = "Home"; DraftPickDB.blocks = { favs = { ["cat-hill"] = { name = "Cat-Hill", at = 1 } }, chars = {}, guildOf = {}, guilds = {}, favGuilds = {} }
FIRE("PLAYER_LOGIN"); EXPECT("3.1 where names do have realms, nothing is converted", DraftPickDB.blocks.favs["cat-hill"] ~= nil and ns.OldName("Cat-Hill") == "Cat-Hill")
