# Draft Pick (Group Finder Sorter)

Draft Pick sorts the solo players in WoW Forever's Group Finder so your
leveling group fills its last seats fast: players near you first, the classes
your group wants next, then the highest level that still gets kill XP from the
dungeon.

**New here?** Type `/draft demo` for a two-minute tour of every feature, with
made-up players and groups on the real board.

> Draft Pick is in early development. Forming, joining and merging groups
> work today; the items marked *planned* are coming.

## What makes Draft Pick different

- **You choose what matters:** drag the Weights chart to say how much level,
  distance, utility, loot competition and group makeup count, and every
  player's % follows. Each axis shows its share, and the board re-ranks as
  you drag.
- **Must-haves:** tick what the dungeon needs (a disease cure, lockpicking,
  portals...), and anyone who'd leave it uncovered drops to 0% or is hidden.
- **Distance tiers for solo players:** same zone first, then within a travel
  time you choose, then same continent, measured from you or the dungeon
  entrance.
- **No gray-mob recruits:** hides players so high that the dungeon's mobs
  would give them no kill XP.
- **Class priority per character:** set A > B > C, or let the default rank
  classes by how little they compete for your gear, your friends' and your
  guildmates'.
- **Utility on demand:** switches that move mages (water, portals at 40+) and
  warlocks (summons) up the list.
- **Remembers your group:** settings changed while grouped come back the next
  time the same characters group together.
- **Dungeon profiles:** for example a rogue for Dire Maul's locked doors.

<!-- screenshots: GitHub only; CurseForge shows its own gallery, so leave this section out of its description -->
## Screenshots

All from the tour (`/draft demo`): every name is made up.

| | |
|---|---|
| ![The board on the Form tab: the best player for each open slot, with why](docs/screenshots/form-board.png) | ![The board's tabs in turn: Form, Join, Fav/Block and Goals](docs/screenshots/demo.gif) |
| **Form:** the best player for each open slot, with why. | **The tour:** Form, Join, Fav/Block and Goals in turn. |
| ![The Weights chart with its shares, and must-haves under it](docs/screenshots/weights.png) | ![A group with no lockpicker drops to 0% when Lockpicking is a must-have](docs/screenshots/musts-board.png) |
| **Weights and must-haves:** the shares add up to 100%. | **Must-haves:** a group with no lockpicker drops to 0%. |
| ![The Join tab: the group where you fit best, with your seat](docs/screenshots/join-board.png) | ![The Goals tab: the loot you want from a dungeon](docs/screenshots/goals.png) |
| **Join:** the group where you fit best, with your seat. | **Goals:** tick the loot you want. |
| ![Favorites and blocks for players and guilds](docs/screenshots/fav-block.png) | ![Settings: the Msg template and the /dp shortcut](docs/screenshots/msg-template.png) |
| **Favorites and blocks,** across your characters. | **Settings:** your Msg template and how whispers show. |
<!-- /screenshots -->

## Features

- Sorts Blizzard's own Group Finder list; it doesn't replace the window.
- Shows each solo player's zone so you can see who's close.
- Weigh loot against group makeup: least gear competition (yours first, then friends, guild and group; or put a friend you're helping first) and the best group for the dungeon (its damage type, creature types and needs), as much of each as you like.
- A desirability % for every player, weighted your way on a radar chart, and a Proposed section with your top pick for each open slot: whisper or invite them one click each.
- A target group under the list: which class to look for in each open slot, worked out around the players you already have.
- Per-character settings, plus built-in loot and dungeon profiles.
- One-click Msg and Inv buttons on every row: whisper your template or invite, one player per click.

The board has three tabs: **Form** (fill your group with solo players),
**Join** (you're solo: find a group) and **Merge** (you're in a group: find a
group whose members fill your open seats). `/draft form`, `/draft join` and
`/draft merge` switch too.

**Distance** is measured from the dungeon you searched for (its entrance
zone): in that zone counts as close, a neighbouring zone partly, the same
continent a little. With no dungeon selected it's measured from you. With a
warlock in your group, tick **Summons: ignore distance** and everyone counts
as close.

**Dungeon:** a search can cover several dungeons, and players often list for
several at once. Pick one dungeon on the board and only the players and groups
listed for it are shown and ranked (kill XP, levels and distance follow that
dungeon). Tick **Only listed for just this one** to also leave out anyone
listed for others. When someone listed only for other dungeons whispers you,
the reply offered is "We're only doing <dungeon> right now."

## Forming a group (you lead)

1. Open the Group Finder's Browse tab and search for your dungeon as usual.
   The Draft Pick board opens beside it, on the Form tab.
2. **Proposed**, at the top: your best pick for each open seat (four when
   you're solo, two in a group of three). **Inv next** and **Msg next** work
   through them, one player per click; hover to see who's next.
3. **Everyone else** below, by desirability % (or click a header: Name, Lvl,
   Zone). Each row has its own Msg and Inv.
4. **The target group** under the list shows which class to look for in each
   open seat, and ticks the seats your group fills.
5. Steer it: the damage preference for the dungeon, **Gear for** (put a
   friend you're helping first), the **Need** boxes, and **Weights**, a
   radar chart for how much level, distance, utility, loot (least gear
   competition) and group makeup (the best group for the dungeon) count:
   each axis shows its share, and the five always add up to 100%. With the
   Must-haves flag on, tick what the dungeon needs under the chart (water,
   a disease cure, lockpicking...): anyone who'd leave one uncovered drops
   to 0%, or is hidden.

**Listing your group** is up to you; the board works from your search
whether or not you're listed. A listing brings players to you, and they can
only whisper you (the Group Finder has no "apply" for groups).

1. **Draft Pick comment**, above the listing's comment box, suggests one from
   your target group ("LF2M Wailing Caverns: mage, warlock") in a copy box:
   Ctrl+C, Ctrl+V into the comment, then list with Blizzard's button. (Addons
   can't write the listing's comment themselves.)
2. While you're listed, everyone outside your group, friends and guild who
   whispers you shows in the **whisper panel** beside the board, with why
   they fit or don't. Hover a row for their whisper and the reply.
3. A fit gets **Inv**. Anyone else gets **Reply**, a line tailored to the
   reason, ending "I'll let you know if things change":
   - not the class you want: "We're hoping for a mage or warlock right now."
   - no seat for their roles: "We're looking for a damage dealer right now."
   - too low: "We're aiming for level 17+ for Wailing Caverns."
   - too high: "Wailing Caverns would be gray for you at 40, so no kill XP."
   - far away (a fit, so you choose Inv or Reply): "We're gathering in the
     Barrens, a bit far from you."

   Or **x** to dismiss without a reply. Someone you replied to who fits later
   (a seat opened) shows "now fits!".
4. When your group fills, each player not yet told gets a **Full** button:
   "Sorry, we just filled up. Thanks for the whisper, I'll let you know if a
   spot opens."
5. Optional (settings): keep whispers from players who don't fit out of your
   chat window, in the panel only. Friends, guild and your group always show.

Every button is one invite or one whisper to one player, when you click it:
Draft Pick never invites or replies on its own, since automatic replies and
invites count as botting under Blizzard's terms.

## Joining a group (you're solo)

1. Search for your dungeon, then pick the board's **Join** tab.
2. **Best group to join**, above the line: the one group to whisper first.
   Below it, the rest. They're ranked by how fast each group will fill and
   by desirability. A group with a tank and a healer fills fast; one still
   needing a healer while no healer is looking hardly fills at all, so it
   sinks. Scarcity comes from the solo players in your search for each
   seat still open after yours. Desirability: their members want different
   gear from you (Loot) and you round them out for the dungeon (Group
   makeup), their level is close to yours, and their members are near
   you. Hidden: groups with no open seat for a role you play (your Group
   Finder roles, else your talents), say a group of three damage dealers and
   a healer when you only deal damage, and groups whose dungeon gives you no
   kill XP.
3. A group row sums up its members: the leader's name and how many others,
   level as the members' range (sorted and weighed by the average), class
   icons, and how many of them are in your zone (weighed by that share).
4. **Msg** whispers the leader your join template ("Hi! Level 30 mage here,
   I can DPS for Wailing Caverns. Room for me?"); `/draft jointemplate`
   changes it. Groups can't be invited into or applied to, only whispered.

Listing yourself as solo with your roles lets leaders, and Draft Pick users
forming groups, find and invite you.

## Merging groups (you're in a group)

1. With seats still open (say you're a tank, a healer and a damage dealer),
   search, then pick the **Merge** tab.
2. Group listings whose members would fill your open seats are ranked (the
   best one above the line, and how fast the seats still open would fill
   counts as in Join): their
   roles must fit your open seats (a second tank may take a damage seat, and
   the row says so); too many members, or no seats for their roles, and
   they're hidden. Then the same desirability: loot and group makeup for the
   whole group, level, how many are near you, and what they add.
3. **Msg** whispers their leader; agree between you who invites whom.

`/draft` (or `/dp`) opens the Group Finder with the board beside it; the
board's cog, or `/draft settings`, opens the settings.

## Advanced features (off until you turn them on)

Extra features for players who want more control. Turn each one on in **Settings → Draft Pick →
Advanced** (`/draft advanced`); while one is off it does nothing at all.

**Favorites and block lists:** favorites are players and guilds you'd group
with again; blocked ones, ones you won't. Right-click a row on the board (or in
the whisper panel) to favorite or block that player or their guild, or use the
board's **Fav/Block** tab or the **Favorites and blocks** settings page: all
four lists side by side (favorite players and guilds, blocked players and
guilds), an X to take one off, and a box to add one. When entries disagree
about a player, the first that applies wins: a blocked player, a favorite
player, a blocked guild, a favorite guild. So a favorite in a blocked guild
stays a favorite, and a blocked player in a favorite guild stays blocked. A
group goes by its highest-ranked member, and its tooltip names each listed
member. Two dropdowns set how each shows on the board:

- Blocked players, and groups with one: hidden, bumped down by the Fav/Block
  weight in Weights, at the bottom of the list (the default: never proposed,
  Msg and Inv off) or only warned of in the tooltip.
- Favorites, and groups with one: shown alone, bumped up by the Fav/Block
  weight (the default), at the top of the list or only marked in the tooltip.

Unless set to the tooltip only, favorites get a gold star and blocked players
turn red, on the board and on Blizzard's Group Finder rows; hovering a row says
so on every tab. A favorite in your group (a member of a favorite guild
too) counts like a friend for gear.
Blocked players' whispers get no Inv or Reply, and one joining your group
prints a warning. Players on your ignore list count as blocked. The Group
Finder doesn't show guilds, so a guild is known once you've seen one of its
members (target, mouseover, your group, `/who`). The game doesn't tell addons
which characters belong to one player, so block alts one by one.

When your group splits up after a dungeon or raid, Draft Pick asks about the
players you ran with, including any who left early and were replaced (not
friends or guildmates): Favorite, No change (the default) or Block each, saved
as you click. Each player's line shows what your other addons already know:
Details! for their place among the damage dealers (by DPS), their healing or
damage taken, deaths, and a boss they finished as the last one standing, plus
the run's bosses, wipes and deaths; NovaInstanceTracker for the time inside.
Draft Pick records no combat data of its own. The lists stay on your computer,
for all your characters, and are never sent to anyone.

**Instance goals:** what each character still wants from a dungeon: XP, its
quests and a checklist of its loot. See and change them on the board's
**Goals** tab or the **Goals** settings page (`/draft goals`), for any dungeon.
It opens on the dungeon you're likely to run. "Only dungeons for my level" (on
by default, on the settings page and the Goals tab) keeps this Dungeon list and
the board's to ones that aren't gray for you and that you're no more than 2
levels under.
Ticked by default: items your gear addon (Forever Leveling BiS or Pawn) rates as
an upgrade, class items, set pieces and items with a Use: effect, and recipes
for your professions. Unticked: items you have or had, recipes you know and
items you passed on. XP unticks itself once every boss is 3 or more levels
below you, and Quests once its quests are done. Change any tick, then **Save**,
or **Save for this session** (until you log out). Loot, boss levels and quests
come from the DungeonJournal addon (ForeverDungeonJournal) when you have it;
without it, the list holds the drops Draft Pick has seen there.

Goals narrow the competition: only items someone still wants count, so a mage
after a mage-only item doesn't compete with a warlock, but another mage counts
double. With no XP goal in your group, nobody is hidden for kill XP. Draft Pick
users in a group share their goals: they show under each member in a group's
tooltip, in a "who still wants what" list inside the dungeon (`/draft wants`)
and on item tooltips. Selecting a player's row asks them once for their goals;
they answer only if they ticked **Answer goal requests from players outside my
group** (off by default).

## Commands

- `/draft` (or `/dp`) opens the Group Finder with the board beside it.
- `/draft settings` opens the settings (`/draft options` and `/draft config` too), as does the cog on the board.
- `/draft board` shows or hides the board beside the Group Finder.
- `/draft template <text>` sets the Msg button's message; `{name}`, `{class}`, `{level}` and `{dungeon}` are filled in.
- `/draft scan` counts the solo players in the current search.
- `/draft log off|basic|verbose` sets how much Draft Pick says in chat.
- `/draft advanced` opens the Advanced settings, where the advanced features are turned on or off.
- With favorites and block lists on: `/draft fav [name]` and `/draft block [name]` (your target without a name), `/draft unfav [name]`, `/draft unblock [name]`, `/draft favguild <guild>`, `/draft unfavguild <guild>`, `/draft blockguild <guild>`, `/draft unblockguild <guild>`, and `/draft blocks` for the Favorites and blocks page.
- With instance goals on: `/draft goals` opens the Goals page; `/draft wants` shows who still wants what again (inside a dungeon).
- `/draft demo` starts a two-minute tour of every feature: made-up players, groups and whispers on the real board, marked DEMO. Back, Next and End tour step through it (or `/draft demo next`, `back`, `off`; `list` names the steps). Nothing is invited, whispered or saved during it.
- `/draft whatsnew` shows what's new in this version.
- `/draft test` runs Draft Pick's self-test.
- `/draft help` lists the commands.
- `/dp` works like `/draft`: on by default, off in the settings. If another addon already uses `/dp`, Draft Pick leaves it alone and says so.

## Game versions

WoW Forever.

## Support

Report bugs and ideas in the CurseForge comments.

## License

MIT. See `LICENSE`.
