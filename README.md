# Draft Pick (Group Finder Sorter)

Draft Pick sorts the solo players in WoW Forever's Group Finder so your
leveling group fills its last seats fast: players near you first, the classes
your group wants next, then the highest level that still gets kill XP from the
dungeon.

**New here?** Type `/draft demo` for a two-minute tour of every feature, with
made-up players and groups on the real board.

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
| ![The Join tab: the group where you fit best, with your seat](docs/screenshots/join-board.png) | ![Favorites and blocks for players and guilds](docs/screenshots/fav-block.png) |
| **Join:** the group where you fit best, with your seat. | **Favorites and blocks,** across your characters. |
| ![Settings: the Msg template and the /dp shortcut](docs/screenshots/msg-template.png) | |
| **Settings:** your Msg template and how whispers show. | |
<!-- /screenshots -->

## Features

- Sorts Blizzard's own Group Finder list; it doesn't replace the window.
- Shows other Draft Pick users looking for a group beside Blizzard's listings, marked DP.
- Shows players and groups from Nokkan's Group Finder, Dicebound Sync and Ultimate Grouper too, each marked with where it's from.
- Ranks by what you still want from each dungeon: from Goal Getter, from Forever Leveling BiS, or worked out by itself.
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
several at once. Tick one dungeon or more on the board and only the players and
groups listed for any of them are shown and ranked (kill XP and levels follow
those dungeons, distance the nearest). **All dungeons** clears the ticks. Tick
**Just this one** (**Just these** with several) to also leave out anyone
listed for others. When someone listed only for other dungeons whispers you,
the reply offered is "We're only doing Wailing Caverns right now."

## Forming a group (you lead)

1. Open the Group Finder's Browse tab and search for your dungeon as usual.
   The Draft Pick board opens beside it, on the Form tab.
2. **Proposed**, at the top: your best pick for each open seat (four when
   you're solo, two in a group of three). **Inv next** and **Msg next** work
   through them, one player per click; hover to see who's next.
3. **Everyone else** below, by desirability % (or click a header: Name, Lvl,
   Zone). Each row has its own Msg and Inv; right-click it to whisper, invite
   or message that player.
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

1. Search for your dungeon, then pick the board's **Join** tab. Set **My
   role** there: it's the Group Finder's own role setting, so changing either
   one changes the other.
2. **Best group to join**, above the line: the one group to whisper first.
   Below it, the rest. They're ranked by how fast each group will fill and
   by desirability. A group with a tank and a healer fills fast; one still
   needing a healer while no healer is looking hardly fills at all, so it
   sinks. Scarcity comes from the solo players in your search for each
   seat still open after yours. Desirability: their members want different
   gear from you (Loot) and you round them out for the dungeon (Group
   makeup), their level is close to yours, and their members are near
   you. At the bottom, at 0%: groups with no open seat for a role you play
   (your Group Finder roles, else your talents), say one that already has a
   healer when you heal. Hidden: groups whose dungeon gives you no kill XP.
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

## Draft Pick listings

While you have the board open on Form or Join for one dungeon that suits your
level, other players with Draft Pick see you there, and you see them, beside
the Group Finder's own listings. **DP** or **Bz** (Blizzard) before a name says
where it's from; someone in both shows once. They see your name, level, class,
roles, dungeon and open seats, never your wishlist. It ends 2 minutes after you
close the board, and it pauses inside an instance or in a group you don't lead.

Nothing is sent before you've closed a one-time notice. Its **Don't list me**
button, or **Blizzard only** in the list at the board's top right, turns Draft
Pick listings off both ways. If the game refuses Draft Pick's channel, the
board carries on with Blizzard's listings alone.

## Works with other group addons

Players of these addons show on your board too, so everyone's groups fill
faster. You don't need them installed, but they're worth a look:

- [Nokkan's Group Finder](https://www.curseforge.com/wow/addons/ngf) (marked **NGF**): a finder window of its own, which gathers requests from chat and the Group Finder and lets you filter them.
- [Dicebound Sync](https://www.curseforge.com/wow/addons/dicebound-sync) (marked **DS**): its players pass on the Group Finder listings the game doesn't show you.
- [Ultimate Grouper](https://www.curseforge.com/wow/addons/classicgrouper) (marked **UG**): groups its players make in its own finder.

Thanks to the authors of Nokkan's Group Finder and Dicebound Sync for their OK.
Draft Pick only listens: it sends nothing on their channels and saves only how
many messages it heard. It's on by default; untick any of them in
`/draft listen`. This is new in 1.7.0 and we're still confirming it in the
game: if you see a row marked NGF, DS or UG, please tell us.

## Wishlists and goals

**Goals:** what each character still wants from a dungeon: XP, its quests and
its loot. You choose them in
[**Goal Getter**](https://www.curseforge.com/wow/addons/goal-getter), or star items on a wish list in
**Forever Leveling BiS**; Draft Pick ranks by either. Pick which in
`/draft goals`; the board's **Goals** tab says which is in use. Without either,
Draft Pick uses its **legacy goals**: worked out by itself, plus anything you
saved in an older Draft Pick. They can't be changed, and a popup tells you once
that choosing goals has moved to Goal Getter. Each item has a tier:

- **MS BiS** and **MS upgrade:** best in slot, or an upgrade, for your main spec. Recipes for your professions and class items count as MS upgrade.
- **OS BiS** and **OS upgrade:** the same for your off spec. Spec follows your talents, and off spec is every other spec of your class, or your second talents once you have dual spec.
- **Don't care** (also items with only a Use: effect), **Have/had it** and **Can't equip**.
- A recipe for one of your professions is an MS upgrade. If what it makes binds when picked up, the recipe gets that item's tier.

Upgrades come from your gear addon (Forever Leveling BiS, ItemTree, Pawn or
LOF), else item level. Items you have or had, recipes
you know and items you passed on are left out. XP counts until every boss is 3
or more levels below you, and quests until they're done. Loot, boss levels and quests
come from the DungeonJournal addon (ForeverDungeonJournal) when you have it, and
loot also from DungeonMaster, AtlasLoot and AllTheThings: whichever you have are
merged, each adding what the ones before it don't list. Drops Draft Pick has
seen there are on the list too. With none of them, the Goals tab says which to
install.

Goals narrow the competition: only items someone still wants count, so a mage
after a mage-only item doesn't compete with a warlock, but another mage counts
double. With no XP goal in your group, nobody is hidden for kill XP. Draft Pick
users in a group share their goals: they show under each member in a group's
tooltip, in a "who still wants what" list inside the dungeon (`/draft wants`)
and on item tooltips. **Group's goals** on the Goals tab (`/draft group`) shows
everyone's for any dungeon you pick: each item, the highest tier anyone wants it
at, who wants it and how much, and what drops it. Selecting a player's row asks them once for their goals;
they answer only if they ticked **Answer goal requests from players outside my
group** (off by default).

Draft Pick leaves rolling on loot to the game and your
other addons.

## Advanced features (off until you turn them on)

Extra features for players who want more control. Turn each one on in **Settings → Draft Pick →
Advanced** (`/draft advanced`); while one is off it does nothing at all.

**With Memberries (recommended):** [Memberries](https://www.curseforge.com/wow/addons/memberries)
keeps notes on the players you meet: why you liked them or didn't, one-click
tags, and a reminder when you meet them again. With it installed, Draft Pick
uses those notes instead of two bare lists: Friendly or better is a favorite;
Hostile, worse or kill on sight is blocked, and the board says which. Favorite
and Block open its note card with a tag ticked, and nothing is saved until you
click Save there. Players already on Draft Pick's own lists still count; click
one on the **Fav/Block** tab to move them over. Guilds stay on Draft Pick's
lists. Memberries asks about the players you ran with itself, so Draft Pick
doesn't. To keep everything in Draft Pick, pick its own lists on that tab.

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

**Look only:** adds a choice to the board's listing list: see Draft Pick
listings without being listed, for looking ahead or testing. It goes back to
Listed when you log out.

## Commands

- `/draft` (or `/dp`) opens the Group Finder with the board beside it.
- `/draft settings` opens the settings (`/draft options` and `/draft config` too), as does the cog on the board.
- `/draft board` shows or hides the board beside the Group Finder.
- `/draft template <text>` sets the Msg button's message; `{name}`, `{need}`, `{class}`, `{level}` and `{dungeon}` are filled in. `{need}` is what they'd be the only one of in your group: their class ("a Mage"), else their role ("a healer"), else their kind of damage ("a caster DPS"); otherwise "another DPS".
- `/draft scan` counts the solo players in the current search.
- `/draft log off|basic|verbose` sets how much Draft Pick says in chat.
- `/draft listen` opens the Listen to page: which other group addons' players show on your board.
- `/draft advanced` opens the Advanced settings, where the advanced features are turned on or off.
- With favorites and block lists on: `/draft fav [name]` and `/draft block [name]` (your target without a name), `/draft unfav [name]`, `/draft unblock [name]`, `/draft favguild <guild>`, `/draft unfavguild <guild>`, `/draft blockguild <guild>`, `/draft unblockguild <guild>`, and `/draft blocks` for the Favorites and blocks page.
- `/draft goals` (or `/draft wishlist`) opens the Wishlists and goals page, where you pick whose goals to use; `/draft group` shows what your whole group wants from a dungeon; `/draft wants` shows who still wants what again (inside a dungeon).
- `/draft demo` starts a two-minute tour of every feature: made-up players, groups and whispers on the real board, marked DEMO. Back, Next and End tour step through it (or `/draft demo next`, `back`, `off`; `list` names the steps). Nothing is invited, whispered or saved during it.
- `/draft whatsnew` shows what's new in this version.
- `/draft test` runs Draft Pick's self-test.
- `/draft help` lists the commands.
- `/dp` works like `/draft`: on by default, off in the settings. If another addon already uses `/dp`, Draft Pick leaves it alone and says so.

## Game versions

WoW Forever.

<!-- feature-status:start -->
## Feature status

### Released

- **Tour:** `/draft demo` walks you through every feature in two minutes, on the real board with made-up players, groups and whispers, marked DEMO. A small panel steps through it (Back, Next, End tour). It never invites or whispers anyone and saves nothing.
- **Welcome and What's new:** a short popup after you install Draft Pick or update it, with a button for the tour. `/draft whatsnew` shows it again.
- **Board:** Draft Pick's own icon, round, over the top-left corner of the board and the Weights window (and in the addon list), and a cog on the board that opens the settings.
- **Must-haves (Advanced):** tick what a dungeon needs under the Weights chart (water, portals, curse, poison, disease or magic cures, summons, lockpicking). Players and groups who'd leave one uncovered drop to 0% or are hidden, and the target group covers them. One you cover (your class and level, or a cure in your bags) is grayed out. Advanced: how much a missing must-have costs, and filling them from the dungeon's mechanics.
- **Demo mode:** `/draft demo` shows made-up players and groups on the board, and made-up favorites and blocks, so you can take screenshots without anyone's real name. Their Inv and Msg do nothing; type it again to stop.
- **Only dungeons for my level:** Draft Pick's dungeon lists leave out dungeons that would be all gray for you or that you're more than 2 levels under. On by default; untick it on the settings page to list them all.
- **Advanced settings page:** beta features each get a toggle there (`/draft advanced`), off until you turn them on.
- **Favorites and block lists (beta):** favorites are players and guilds you'd group with again; blocked players and guilds, ones you won't (right-click a row, the board's Fav/Block tab, the settings page, or `/draft fav`, `/draft favguild`, `/draft block` and `/draft blockguild`). When entries disagree about a player, a blocked player beats a favorite player, who beats a blocked guild, which beats a favorite guild. Two dropdowns set how they show on the board: blocked players hidden, bumped down by a weight, at the bottom (the default) or only warned of in the tooltip; favorites shown alone, bumped up (the default), at the top or only marked in the tooltip. Blocked players' whispers get no Inv or Reply, and your ignore list counts too. When your group splits up after a dungeon, Draft Pick asks whether to favorite or block each player you ran with, with what Details! and NovaInstanceTracker know about their run. Kept on your computer, never sent.
- **Goals:** Draft Pick ranks by what each character still wants from a dungeon: XP, quests and loot, chosen in Goal Getter or starred in Forever Leveling BiS, else worked out by itself. Gear competition then counts only the items players still want, nobody is hidden for kill XP once your group has no XP goal, and Draft Pick users in a group share their goals (group and item tooltips, a who-wants-what list in the dungeon, and Group's goals for any dungeon). Selecting a player asks for theirs; players outside your group get an answer only if you turn that on.
- **/dp:** a shortcut for `/draft`, on unless you turn it off in the settings. If another addon already owns `/dp`, Draft Pick leaves it alone.
- **Dungeon selector:** tick one dungeon or more on the board and only players and groups listed for any of them are shown and ranked for them (kill XP, levels, distance). Optionally leave out anyone also listed for other dungeons. Whispers from players listed only for other dungeons get a reply naming yours.
- **Zones in the Group Finder:** each solo player's zone shows in the corner of their row, green when they're in your zone.
- **The Draft Pick board:** a compact list of every solo player in your Group Finder search, docked beside it: name, level, zone, roles and why they stand out (same zone, water, portals, summons), players in your zone first, then highest level. Hover a row for the listing details; click it to select that player for Group Invite. `/draft board` or the settings checkbox turns it off.
- **Board layout:** role icons instead of letters, a wider Why column, and the board sits clear of other addons' buttons beside the Group Finder; drag its edge to move it (`/draft board reset` puts it back).
- **Distance from the dungeon:** distance is measured from the searched dungeon's entrance (same zone, neighbouring zone, same continent), or from you when none is selected. With a warlock in your group, "Summons: ignore distance" counts everyone as close.
- **Listing and whispers:** a "Draft Pick comment" button suggests your listing's comment from the target group. While you're listed, a whisper panel beside the board lists who whispered you and why they fit or don't, with one-click Inv, a Reply tailored to the reason (class, role, level, distance), Full once your group fills, and dismiss. Optionally keep non-fits out of your chat window.
- **Form, Join and Merge tabs:** Join (while solo) ranks group listings by how well you'd fit them: a seat for your role, gear competition, level, how many members are near you, what you'd add. Merge (while grouped) ranks groups whose members would fill your open seats. Group rows show the members' level range, class icons and how many are in your zone. Msg whispers the leader (`/draft jointemplate` for the join whisper).
- **Desirability:** every player gets a % from level, distance, utility and group comp (with a bonus for fitting both modes). Set how much each counts on a radar chart (Weights button): drag or scroll each axis, 0 to 100%.
- **Proposed section:** your top pick for each open slot, pinned at the top of the board (four when you're solo, two in a group of three), with **Msg next** and **Inv next** to whisper or invite them one click each, in order.
- **Sortable columns:** click %, Name, Lvl or Zone to sort the list below (again to reverse); % is the default.
- **Least competition, sharper:** gear is judged by how each class plays its role (a resto and a feral druid don't compete; a feral tank and a feral damage dealer do), and in a strict order: yours, then friends' (Battle.net friends too), guildmates', the rest of the group's, then the players still to come. A **Gear for** dropdown puts one member first when you're helping them. A second of a class is taken only when every other class is clearly worse.
- **Smarter target group:** open slots are searched together, every combination, and group members without assigned roles get the slots that suit them (the bear druid tanks, the shaman heals). The board scores each player as if they joined that group.
- **Selectable rows:** click a board row to select it (blue), again to clear; it follows Blizzard's list both ways.
- **Target group strip:** under the board, five slots (tank, healer, three damage) for the current mode, ticked as your group fills them. Your group's members stay as fixed points; in Best group, a slot whose member isn't the dungeon's ideal class shows that ideal faded with a red X, and the open slots are picked around who you have.
- **Two modes on the board:** *Least competition* ranks players who want different gear from you, your friends and your guildmates first; *Best group* ranks for the dungeon: its needs (a rogue for Dire Maul's doors), its damage type (set per dungeon: physical or caster), its creature types (priests and paladins against undead, crowd control against humanoids), then water, portals and summons. Both put players for a role you need first, and hide players too high for kill XP (settings: gray trash, gray bosses or off).
- **Msg and Inv buttons:** every board row gets one-click Msg (whispers your template, or opens the whisper box with it) and Inv (invites that player). Set the template in the settings or with `/draft template`.
- **`/draft scan`:** counts the solo players in the current search and how many are in your zone.
- **Settings and `/draft`:** a Draft Pick page in the game's Options with a chat logging dropdown (off by default), and `/draft`, `/draft help`, `/draft log off|basic|verbose`.

<!-- feature-status:end -->

## Support

Report bugs and ideas in the CurseForge comments.

## License

MIT. See `LICENSE`.
