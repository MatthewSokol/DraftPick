-- Favorites, blocks and remembered guilds by full Forever names, and the one-time conversion (Blocks.lua).
local REALM, TARGET, IGNORED = "", { "Bob", "Stone" }, nil
UnitName = function(u) if u == "target" then return TARGET[1], TARGET[2] end return "Ann", "Lee" end
GetNormalizedRealmName = function() return REALM end
IsInGroup, IsInRaid = function() return false end, function() return false end
local CLOCK, GUILD, VISIBLE = 500, "Stone Guild", true
UnitExists, UnitIsPlayer, UnitIsVisible = function() return true end, function() return true end, function() return VISIBLE end
GetGuildInfo, time = function() return GUILD end, function() return CLOCK end
C_FriendList = { IsIgnored = function(n) return n == IGNORED end }
KNOWN_EVENTS.UPDATE_MOUSEOVER_UNIT, KNOWN_EVENTS.PLAYER_TARGET_CHANGED, KNOWN_EVENTS.NAME_PLATE_UNIT_ADDED, KNOWN_EVENTS.WHO_LIST_UPDATE = true, true, true, true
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
EXPECT("1.3 guilds: the latest news, and nothing for someone in none", b.guildOf.cathill.guild == "New" and Count(b.guildOf) == 1, Count(b.guildOf))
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

-- 4 Remembered guilds don't pile up: forgotten at login when there is none or it's old, unless it's on your lists.
local DAY, OLD = 86400, ns.GUILD_DAYS + 2
REALM, CLOCK = "", 5000 * DAY
local function Met(guild, days) return { guild = guild, at = CLOCK - days * DAY } end
local function Dump(v)
  if type(v) ~= "table" then return tostring(v) end
  local t = {}
  for k, x in pairs(v) do if k ~= "guildOf" then t[#t + 1] = k .. "=" .. Dump(x) end end
  table.sort(t)
  return "{" .. table.concat(t, " ") .. "}"
end
DraftPickDB = { other = { 1, 2 }, blocks = { names = 2, before160 = { favs = { ["a-b"] = { name = "A-B", at = 1 } }, chars = {} },
  favs = { favone = { name = "Fav One", at = 1 } }, chars = { badone = { name = "Bad One", at = 1 } },
  favGuilds = { ["good guild"] = { name = "Good Guild", at = 1 } }, guilds = { ["bad guild"] = { name = "Bad Guild", at = 1 } },
  guildOf = { today = Met("Any", 0), recent = Met("Any", OLD - 2), old = Met("Any", OLD), none = Met(false, 0), notime = { guild = "Any" },
    favone = Met("Any", OLD), badone = Met("Any", OLD), isgood = Met("Good Guild", 900), isbad = Met("Bad Guild", 900) } } }
local saved = Dump(DraftPickDB)
FIRE("PLAYER_LOGIN"); b = DraftPickDB.blocks
EXPECT("4.1 players in no guild are forgotten", b.guildOf.none == nil)
EXPECT("4.2 and players not met for " .. ns.GUILD_DAYS .. " days, no others", not b.guildOf.old and not b.guildOf.notime and ns.GuildOf("Today") == "Any" and ns.GuildOf("Recent") == "Any")
EXPECT("4.3 not the ones on your lists", ns.GuildOf("Fav One") == "Any" and ns.GuildOf("Bad One") == "Any" and ns.IsFavorite("Is Good") and ns.IsBlocked("Is Bad"))
EXPECT("4.4 nothing else that's saved changes", Dump(DraftPickDB) == saved, Dump(DraftPickDB))
local function Target() FIRE("PLAYER_TARGET_CHANGED"); return b.guildOf.bobstone end
local first = Target()
CLOCK = CLOCK + DAY - 1; EXPECT("5.1 met again within a day: not written again", first.guild == "Stone Guild" and Target() == first)
CLOCK = CLOCK + 1; EXPECT("5.2 a day later the date moves on", Target().at == CLOCK and ns.GuildOf("Bob Stone") == "Stone Guild")
GUILD = "Bad Guild"; EXPECT("5.3 another guild at once", Target().guild == "Bad Guild" and ns.IsBlocked("Bob Stone"))
GUILD, VISIBLE = nil, false; EXPECT("5.4 too far away to tell: still that one", Target() ~= nil and ns.IsBlocked("Bob Stone"))
VISIBLE = true; EXPECT("5.5 out of the guild at once, and nothing is saved for it", Target() == nil and not ns.IsBlocked("Bob Stone"))

-- 6. An older version kept a typed name another way: the names are converted before guilds are forgotten.
DraftPickDB = { blocks = { favs = { annlee = { name = "Ann Lee", at = 1 } }, guildOf = { ["ann-lee"] = Met("Any", OLD) } } }
FIRE("PLAYER_LOGIN"); EXPECT("6.1 names first, then forget: a typed favorite's guild stays", ns.GuildOf("Ann Lee") == "Any")
