# Changelog

All notable changes to Draft Pick. Versions follow SemVer.

## [Unreleased]

### Changed
- **Smaller saved file:** with favorites and block lists on (Advanced), Draft Pick remembers the guild of players you meet, so it can recognize favorite and blocked guilds in the Group Finder. That list only grew. Players in no guild aren't saved any more, and the guild of a player you haven't met for 14 days is forgotten when you log in. Your favorite and blocked players and guilds, and what Draft Pick knows about them, are kept.

### Fixed
- **Rogues and axes:** Draft Pick treated one-handed axes as something a rogue can't use. WoW Forever's rogues can, so rogues now count as wanting them.
- **Pawn:** with Pawn as the upgrade addon, Draft Pick waited for it for ever and never marked an item as an upgrade. It now uses Pawn's answers.
- **New drops:** a drop that none of your loot addons list wasn't on your goals until something else changed, so your group didn't hear that you want it. It's there now as soon as it drops, or right after the fight.
- **Slow upgrade addons:** when the addon that tells what's an upgrade was still loading for more than a few seconds, tiers could stay wrong until your gear or level changed. Draft Pick now asks it again for a minute and a half.
- **Group's goals on Auto:** with the window open, it didn't always follow when your group was listed for another dungeon or you picked one on the board. It does now, within a second.
- **Items that aren't in WoW Forever:** AtlasLoot lists some items the game doesn't have. Once your goals were in use, Draft Pick kept asking the server for them, and worked your goals out again after every answer, also in fights, for as long as you played. It now stops after a few tries and leaves them off the lists.
- **Goals from Goal Getter:** while your goals come from Goal Getter, Draft Pick no longer works out its own legacy goals in the background too. That was wasted work at every change, above all in a group.
- **Goals in a fight:** Draft Pick no longer works your goals out again while you fight. They stay as they were when the fight began, and your group gets what changed right after it. If someone asks for your goals during the fight, they still get an answer at once.
- **Recipes:** Draft Pick read the tooltip of every recipe for your professions again each time it worked out its legacy goals, to see whether you know it. It now keeps the answer until you learn a recipe or a skill goes up.
- **Shorter hitch on the open board:** when you pick a dungeon, change a weight or your group changes, Draft Pick looks for the best classes for your open seats. That usually takes less than half the work now when you're alone. The picks are the same.
- **Your goals in your group:** your group's Draft Picks now get them at once when your group is listed for another dungeon or you pick one on the board. A new group always gets them, also when you did the same dungeon with another group before. And your group knows at once when you turn "Answer goal requests from players outside my group" on or off.

## [1.7.0] - 2026-12-31

### Added
- **What it hears:** the Listen to page counts the messages and players heard from each addon, so you can tell a quiet channel from one that isn't working.
- **Listen to other group addons:** groups that Ultimate Grouper's players list can show on your board too, marked UG. You don't need that addon. It's on by default: untick it on the new Listen to page (`/draft listen`). Every row is marked with where it's from (Bz for Blizzard's Group Finder). Draft Pick only listens: it sends nothing there and saves only how many messages it heard.
- **Dicebound Sync too:** the same page has a tick for Dicebound Sync, added with its author's OK. The game's Group Finder shows at most 99 listings; Dicebound Sync's players pass theirs on, so the ones you'd miss show on your board, marked DS, with each player's zone for the distance ranking.
- **Nokkan's Group Finder too:** added with its author's OK, marked NGF. You see the players and groups listed with it, and the Group Finder listings its players pass on. The Listen to page also has a Get it button for each addon, with the link to its page.
- **+1 integration:** the same page lists an addon Draft Pick would need its author's OK for, with a link to the addon's page.

### Fixed
- **Favorites and blocks with surnames:** a player with a surname whom you added by targeting them, or after a run, wasn't recognized in the Group Finder, so a blocked player could still be proposed. Names you already saved are converted the first time you log in.
- **You on your own board:** your own listing, your group and its members no longer show among the players and groups to pick.
- **Group goals with surnames:** Draft Pick didn't recognize a group member who has a surname, so it ignored the goals they shared.
- `/draft form`, `/draft join` and `/draft merge` did nothing you could see while the board was closed. They open it now.
- **Draft Pick listings:** the board said "You're listed with Draft Pick" as soon as the game took the message. It now checks that the message really comes back from the channel, and says so when it doesn't.

### Known issues
- New, and not yet seen working from start to finish: messages from Nokkan's Group Finder arrive, but we haven't yet seen another player's group from Nokkan's Group Finder, Dicebound Sync or Ultimate Grouper show on the board. If you see one marked NGF, DS or UG, or `/draft listen` keeps saying nothing was heard, tell us.
- Not yet tested between two players: seeing the goals of a group member who has a surname.

## [1.6.0] - 2026-12-30

### Added
- **Several dungeons at once:** the board's Dungeon list now has tick boxes. Tick as many as you like: the board shows players and groups listed for any of them, and distance counts from the nearest. All dungeons clears the ticks. With more than one ticked you aren't listed with Draft Pick; the footer says so.
- **DungeonMaster as a loot source:** goals and wishlists now also read which dungeon has which loot from the DungeonMaster addon. With DungeonJournal installed too, DungeonMaster only adds the items DungeonJournal doesn't list, and an item's tooltip says so. On its own it fills the lists without DungeonJournal.
- **Your group's goals:** a window with what everyone in your group with Draft Pick wants from a dungeon you pick: XP, quests and each item with the highest tier anyone wants it at, who wants it and how much, and what drops it. Two lists set how wanted an item must be to show, and who gets named. Open it with Group's goals on the Goals tab, or `/draft group`.
- **Goals from another addon:** rank groups by the wish list you keep in Forever Leveling BiS, or by your goals in Goal Getter. Pick it on the Wishlists and goals page; your group sees the same goals.
- **AtlasLoot and AllTheThings too:** goals and wishlists now merge the loot of all four addons (whichever you have): each adds only what the ones before it don't list, and the tooltip says where such an item comes from. AtlasLoot's raids that aren't in the game stay out.
- With none of them installed, the Goals tab says so and which addons to install.

### Changed
- **One Wishlists and goals page:** the settings have one page for goals instead of two, with one choice: whose goals to use. It and the board's Goals tab say what that means, and have a button for your group's goals. Without Goal Getter, both say in orange that goals have moved there, and a popup tells you once.

### Removed
- **The goals editor:** Draft Pick no longer has its own list to edit, on the Goals tab, in the settings or beside the Group Finder's listing tab. Choose goals in Goal Getter, or star items in Forever Leveling BiS. Without either, Draft Pick uses its legacy goals: worked out by itself, plus what you saved before. They can't be changed.
- **Settings for the goals editor:** what your lists hold, what says an item is an upgrade, main spec and off spec. What you had picked still counts for the legacy goals.
- **The roll window, auto rolls and Congratulate:** Draft Pick no longer shows its own window or banner when something drops, rolls Need or Greed for you, or offers to congratulate. The game's own roll windows work as always. Goal Getter has these now.

### Fixed
- Draft Pick's settings pages now fill in the first time you open them after logging in, not only from the second time.
- A Lua error when you opened Draft Pick's settings during a fight: the game doesn't allow it, so they now open when the fight ends.
- After the demo tour, plain upgrades could count as MS BiS when your gear, level, spec or wishlist source changed during it. Your lists are now ranked again once the tour ends.
- Starting the demo tour no longer freezes the game for half a second.
- A short hitch after a skill-up, quest turn-in, gear change or change of goals is gone while the Group Finder is closed: the board is ranked when you open it. The best group shown for a dungeon now follows the must-haves you tick.
- Demo tour leftovers: with the board left open you're listed again, `/dp` works again if you unticked it in the tour, and a board you keep turned off closes.
- Msg to someone listed for several dungeons names one you picked on the board, not the first one they listed for.

### Known issues
- Not yet tested between two players: seeing another Draft Pick user's goals in the Group's goals window. If you try it with a friend, tell us how it went.
- Not yet tested in a dungeon: ranking by a Forever Leveling BiS wish list, and goals with only some of the loot addons installed.

## [1.5.0] - 2026-12-30

### Added
- **Wishlists:** each dungeon has a loot wishlist that fills itself in, and every item has a tier: MS BiS, MS upgrade, OS BiS, OS upgrade, Don't care, Have/had it or Can't equip (MS is your main spec, OS your other specs). Choose per dungeon, or for all: best in slot and upgrades, best in slot only, or manual. Changing an item makes that dungeon's list manual; Refresh with BiS and Refresh with BiS + upgrades fill it in again, with an Undo. `/draft wishlist` has the settings, including which addon judges upgrades.
- **Spec and off spec:** choose which specs your wishlists are for, on the Goals tab and in the settings. Spec follows your talents; off spec is every other spec of your class, or your second talents once you have dual spec. Forever Leveling BiS judges any spec you pick, also ones you haven't set up in it. The lists of specs and upgrade addons show their icons.
- **Have/had it:** items you have or had and recipes you know get a tier of their own. Click one and choose "Want it again" to put it back on your wishlist until you get another; the list stays automatic.
- **Wishlist beside your listing:** your wishlist for the dungeon shows next to the Group Finder's listing tab, before you list.
- **Drop window:** when an item on your wishlist is up for a roll, a window shows its tier, who else wants it, and Need, Greed and Pass. An item a party member wants shows a short banner that goes away by itself.
- **Congratulate:** when a party member wins an item on their wishlist, a small window offers Party, Whisper or Dismiss. One click sends one message. By default it leaves friends out.
- **Auto rolls (Advanced, off by default):** pick a minimum tier, and Draft Pick rolls Need on wishlist items of that tier or better after 5 seconds, unless you press Stop or a Draft Pick user in your group wants it more. A separate toggle rolls Greed on Don't care and Can't equip items the same way. If the game asks to confirm a bind, that's left for you.
- **Draft Pick listings:** players with the board open for a dungeon see each other on Form and Join, beside the Group Finder's own listings. DP or Bz before a name says which it is. Others see your name, level, class, roles, dungeon and open seats, never your wishlist. Nothing is sent before you've closed a one-time notice, and "Don't list me" or Blizzard only turns it off.
- **Look only (Advanced, off by default):** see Draft Pick listings without being listed, until you log out.
- **My role on Join:** Tank, Healer and Damage boxes on the board, in step both ways with the Group Finder's own role boxes.
- **Right-click menu:** right-click a player on the board for Whisper (opens the conversation, nothing sent), Invite and Send message (your template; hover it to read it first). On Join and Merge it whispers or messages the group's leader; in the whisper panel, Send message is the tailored reply. Favorite and Block stay below when that feature is on.

### Changed
- **Goals:** the item list has a scrollbar, says how many items there are, and is sorted by tier, most wanted first; click a column header to sort by item, tier, boss or why. The order stays put while you change tiers, until you save or click a header.
- **Goals:** on for everyone, no longer an Advanced feature. Gear competition follows the tiers: a best-in-slot item counts most, an off-spec one very little.
- **Join:** a group that already has your role (a healer when you heal, a tank when you tank, a full set of damage dealers) goes to the bottom at 0%, and Why says "no healer seat". It used to be hidden, or listed as if it had room when its healer's role wasn't set. If a priest or warrior with no role set might have your seat, the group's % is halved.
- **Msg:** the default message names what your group really lacks: "we need a Mage" only when they'd be your only one, else their role ("a healer"), else their kind of damage ("a caster DPS"), else "another DPS". It's `{need}` in templates; a template you wrote stays as it is, and `{class}` still works.
- **Tour:** the Goals step shows made-up goals for The Deadmines on any character, instead of your own; hover an item to see what it is. Two new steps: Must-haves at work on the Join tab, and the settings (Msg template, the /dp shortcut, how whispers show).

### Fixed
- **Recipes:** recipes for your own professions no longer say "not your profession". One that makes a bind-on-pickup item gets that item's tier, and Why says the skill it takes when yours is too low.
- **Goals:** the Dungeon list has only dungeons and raids, no quest chains, and "Only dungeons for my level" now leaves out raids and Scarlet Monastery when they're not for your level.
- **Board:** picking a dungeon, or switching tabs with one picked, no longer freezes the game for up to a second when there are many listings.

### Known issues
- Not yet tested between two players: Draft Pick users seeing each other as DP on the board, and the banner and Congratulate window for a party member's wishlist item. If you try them with a friend, tell us how it went.

## [1.4.2] - 2026-12-23

### Fixed
- **Instance goals:** entering a dungeon with Instance goals on no longer overflows the C stack (Lua errors, and a long frame on entering). Item facts are read from tooltip data, without filling a hidden tooltip, and class items whose class names show coloured are recognised.

## [1.4.1] - 2026-12-19

### Changed
- **Tour:** every dungeon starts with Disease cure and Lockpicking ticked, so the must-haves show at work. Your own ticks are untouched.

### Fixed
- **Form:** a tank or healer you have no seat for (your tank and healer are in, and they don't offer damage) drops to a few %, and Why says "no open seat for their role".
- **Join and Merge:** a group of four's class icons no longer run into the Why text.
- **See-through windows:** the board, Weights, the whisper panel and the wants list are solid, so the game world no longer shows through.
- **Must-haves:** a missing one ("no lockpicking") comes first in Why, so it isn't cut off.
- **Settings:** the Msg template box shows the template instead of opening empty.
- **Whisper panel:** a player you blocked reads "blocked", not "blocked (blocked)".

### Known issues
- **Not yet played in game:** these fixes passed the automated checks but were released before their in-game test: solid windows, must-have reason first, class icons in the Roles column, the tour's two pre-ticked must-haves, the template box, and the no-seat drop. Also untested: upgrading from 1.4.0, and the Welcome popup on a clean install.

## [1.4.0] - 2026-12-13

### Added
- **Tour:** `/draft demo` walks you through every feature in two minutes, on the real board with made-up players, groups and whispers, marked DEMO. A small panel steps through it (Back, Next, End tour). It never invites or whispers anyone and saves nothing.
- **Welcome and What's new:** a short popup after you install Draft Pick or update it, with a button for the tour. `/draft whatsnew` shows it again.

### Changed
- **Demo mode is the tour:** `/draft demo` starts the tour instead of switching the board to made-up players, and the made-up names are plainly fake (Demo Warrior, Sample Priest).

### Fixed
- **Blocked players:** their tag reads BLOCKED, not "BLOCKED (blocked)".
- **Demo mode:** the Dungeon list shows a dungeon for your level instead of Pick Dungeons first.

### Known issues
- **Welcome popup:** not yet tested on a clean install (no saved Draft Pick data). The What's new popup after an update is tested.

## [1.3.0] - 2026-12-11

### Added
- **Board:** Draft Pick's own icon, round, over the top-left corner of the board and the Weights window (and in the addon list), and a cog on the board that opens the settings.

### Changed
- **`/dp` (and `/draft`) opens the board:** the Group Finder opens with the board beside it. `/dp settings`, `/dp options` and `/dp config` open the settings.
- **Two resets in Weights:** Default weights resets the radar; the new Default must-haves resets this dungeon's must-haves.

### Fixed
- **Dungeon list before a category:** says Pick Dungeons first (set the Group Finder's Category to Dungeons) instead of an All dungeons you couldn't change.
- **Goals and Fav/Block tabs:** the board's rows no longer show through the page.
- **Demo mode:** hovering a made-up player or group (or its Msg button) no longer raises a Lua error.
- **Demo mode:** made-up players have a surname too, like Forever's real characters.

## [1.2.0] - 2026-12-11

### Added
- **Must-haves (Advanced):** tick what a dungeon needs under the Weights chart (water, portals, curse, poison, disease or magic cures, summons, lockpicking). Players and groups who'd leave one uncovered drop to 0% or are hidden, and the target group covers them. One you cover (your class and level, or a cure in your bags) is grayed out. Advanced: how much a missing must-have costs, and filling them from the dungeon's mechanics.
- **Demo mode:** `/draft demo` shows made-up players and groups on the board, and made-up favorites and blocks, so you can take screenshots without anyone's real name. Their Inv and Msg do nothing; type it again to stop.
- **Only dungeons for my level:** the board's Dungeon dropdown and the Goals tab's leave out dungeons that would be all gray for you or that you're more than 2 levels under. On by default; untick it on the settings page or the Goals tab to list them all.

### Changed
- **Out of beta:** Instance goals, Favorites and block lists, and Must-haves are full features now. They stay on the Advanced page, off until you turn them on.
- **Loot and Group makeup weights replace the mode:** the board's Least competition / Best group dropdown is gone. The radar's Group comp axis becomes two, Loot (least gear competition) and Group makeup (the best group for the dungeon), so you can weigh as much of each as you like; the target group, Join and Merge follow both. Your saved mode carries over (its side keeps Group comp's weight, the other gets a fifth). The damage preference and Gear for dropdowns are always on the board.
- **Weights:** each axis of the radar shows its share of a player's %, and they always add up to 100%. Fav/Block shows the points it moves favorites and blocked players.
- **Instance goals (Advanced):** with goals on, a second of your class costs only what you'd both want from the dungeon's loot, so a player of your class ranks like anyone else once you want nothing they'd want. Best group still weighs a duplicate class for the group's makeup.

### Fixed
- **Instance goals (Advanced):** the target group's picks under the board follow a goals change right away, not after a /reload.
- **Instance goals (Advanced):** the Goals tab no longer opens blank: it starts on the dungeon you're likely to run, and its Dungeon list shows only dungeons for your level.

## [1.1.0] - 2026-12-11

### Added
- **Advanced settings page:** beta features each get a toggle there (`/draft advanced`), off until you turn them on.
- **Favorites and block lists (beta):** favorites are players and guilds you'd group with again; blocked players and guilds, ones you won't (right-click a row, the board's Fav/Block tab, the settings page, or `/draft fav`, `/draft favguild`, `/draft block` and `/draft blockguild`). When entries disagree about a player, a blocked player beats a favorite player, who beats a blocked guild, which beats a favorite guild. Two dropdowns set how they show on the board: blocked players hidden, bumped down by a weight, at the bottom (the default) or only warned of in the tooltip; favorites shown alone, bumped up (the default), at the top or only marked in the tooltip. Blocked players' whispers get no Inv or Reply, and your ignore list counts too. When your group splits up after a dungeon, Draft Pick asks whether to favorite or block each player you ran with, with what Details! and NovaInstanceTracker know about their run. Kept on your computer, never sent.
- **Instance goals (beta):** each character's goals per dungeon: XP, quests and a loot checklist, ticked by default from your gear addon, class, professions and what you have or had. Change them on the board's Goals tab or the Goals settings page, saved or for this session. Gear competition then counts only the items players still want, nobody is hidden for kill XP once your group has no XP goal, and Draft Pick users in a group share their goals (group and item tooltips, and a who-wants-what list in the dungeon). Selecting a player asks for theirs; players outside your group get an answer only if you turn that on.

### Fixed
- **Listing comment:** the copy box now draws its dark background and border (its texture paths were written wrong).

## [1.0.0] - 2026-12-11

### Changed
- **First full release:** the same features as 0.4.0 (the dungeon selector, the kill XP changes and the /dp shortcut), now as 1.0.0.

## [0.4.0] - 2026-12-10

### Added
- **/dp:** a shortcut for `/draft`, on unless you turn it off in the settings. If another addon already owns `/dp`, Draft Pick leaves it alone.
- **Dungeon selector:** pick one dungeon on the board and only players and groups listed for it are shown and ranked for it (kill XP, levels, distance). Optionally leave out anyone also listed for other dungeons. Whispers from players listed only for other dungeons get a reply naming your dungeon.

### Fixed
- **Kill XP:** "gray trash" now hides a dungeon only once most of its mobs are gray (the middle of its level range), not its lowest: a level 24 no longer loses every Wailing Caverns group. Groups also follow the "gray bosses" setting, and the Join footer says how many groups were hidden for kill XP and how many for no seat.
- **Kill XP, your own level:** when the dungeon is too low for you, the gray mob rule is skipped (you're not there for the XP). When you're under its suggested level, higher players and groups count double, up to the level where its mobs would turn gray for them. Join checks a group's highest member, since mobs gray for them give nobody XP.

## [0.3.1] - 2026-12-10

### Fixed
- **Join:** a group with no open seat for your roles (three damage dealers and a healer when you only deal damage) is hidden instead of ranked, and no longer shows "fills fast" for a seat it still needs.

## [0.3.0] - 2026-12-10

### Changed
- **Join and Merge:** the one best group sits above the line, and groups are ranked by how fast they'll fill: a seat nobody in your search can fill (no healer looking, say) sinks a group, while a group with a tank and a healer rises. Form, Join and Merge are real tabs now.

## [0.2.0] - 2026-12-09

### Added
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

## [0.1.0] - 2026-12-08

### Added
- **Settings and `/draft`:** a Draft Pick page in the game's Options with a chat logging dropdown (off by default), and `/draft`, `/draft help`, `/draft log off|basic|verbose`.
