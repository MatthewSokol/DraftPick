# Next-release checklist

Standing list of everything the next release needs. Each unit of work adds its
group under 2. Tags: `[beta]` must pass before a Beta (the minimum bar: clean install,
upgrade, one core row, the new features), `[release]` before a Release, `[backlog]`
is offered by Mod Todo while you play. Rows are ticked by the user in game unless marked auto.

1.4.1 shipped as a Release before its rows were played (the user's call): they are known issues
in its notes and moved to `[backlog]`, offered by Mod Todo. Every row is `[backlog]` until the next unit of work.

## 1 Standing rows

- [ ] 1.1 [backlog] [P2] Clean install loads with no Lua errors (`/console scriptErrors 1`).
- [ ] 1.2 [backlog] [P3] Bare command and help: `/draft` opens the settings; `/draft help` lists the commands; `/draft xyz` says "Unknown command".
- [ ] 1.3 [backlog] [P3] `/draft settings` and `/draft options` both open the settings.
- [ ] 1.5 [backlog] [P2] Upgrade from 1.4.0 (install over it, restart the game): your weights, must-haves, favorites and goals are kept, no Lua errors, and the What's new popup shows 1.4.1's highlight with Take the tour.
- [ ] 1.4 [backlog] [P3] Chat logging: the dropdown shows Off by default on a fresh install; `/draft log basic` changes it and the dropdown follows; the choice survives `/reload`.

## 2 Units of work

### 2.1 Skeleton (TOC, settings panel, /draft)

- [ ] 2.1.1 [backlog] [P3] Esc > Options > AddOns lists Draft Pick with a Chat logging dropdown.
- [ ] 2.1.2 [backlog] [P3] Rows 1.1 to 1.4 pass on this build.

### 2.2 Solo players' zones in the Group Finder

- [x] 2.2.1 [backlog] Open the Group Finder and search for a dungeon: solo players' rows show their zone at the right, green for players in your zone.
- [ ] 2.2.2 [backlog] [P3] The zone text doesn't cover the row's name, level or role icons.
  - Problem [P2]: "Hillsbrad Foothills" runs into the role icon (screenshot, 2026-12-09).
  - [ ] 2.2.2.a Fix: zone text moved to the bottom-right corner of the row. `auto executed`
  - [ ] 2.2.2.b [backlog] [P2] Re-test: long zone names stay clear of the role icons.
- [ ] 2.2.3 [backlog] [P3] `/draft scan` prints how many solo players there are and how many are in your zone, matching the list.
- [ ] 2.2.4 [backlog] [P3] Blizzard's own buttons on the Group Finder (select, invite, apply) still work, with no "blocked" or "interface action failed" message.

### 2.3 The Draft Pick board

- [ ] 2.3.1 [backlog] [P2] Search in the Group Finder: the Draft Pick board shows beside it, listing every solo player with name (class colour), level, zone, roles and why they stand out; your zone's players first, then highest level.
- [ ] 2.3.2 [backlog] [P3] The mouse wheel scrolls the board; the footer counts match the list.
- [ ] 2.3.3 [backlog] [P3] Hovering a board row shows Blizzard's listing tooltip beside it.
- [ ] 2.3.4 [backlog] [P3] Clicking a board row selects that player in Blizzard's list; Group Invite then invites them, with no "blocked" or "interface action failed" message.
- [ ] 2.3.5 [backlog] [P3] `/draft board` and the settings checkbox both turn the board off and on, and the choice survives `/reload`.
- [ ] 2.3.6 [backlog] [P3] The board closes with the Group Finder and hides on its Listing tab.
- [ ] 2.3.7 [backlog] [P3] No other addon's buttons cover the board's left edge; role icons show instead of T/H/D; dragging the top edge moves the board and `/draft board reset` puts it back.

### 2.4 Msg and Inv buttons, message template

- [ ] 2.4.1 [backlog] [P3] Hover a board row's Msg button: the tooltip shows the filled-in template ({name}, {class}, {level}, {dungeon} replaced).
- [ ] 2.4.2 [backlog] [P3] Click Msg once: exactly one whisper goes to that player, with the filled-in template; the button greys out briefly.
- [ ] 2.4.3 [backlog] [P3] Switch the settings' Msg button dropdown to "Opens the whisper box": Msg now opens a whisper to that player with the template in it, unsent.
- [ ] 2.4.4 [backlog] [P3] Click Inv once: that player gets one group invite. Not leader: a "can't invite" line instead, no error.
- [ ] 2.4.5 [backlog] [P3] Change the template in the settings (Enter saves) and with `/draft template <text>`; `/draft template reset` restores the default; the change survives `/reload`.

### 2.5 Modes: least competition and best group

- [ ] 2.5.1 [backlog] [P3] The board's mode dropdown switches between Least competition and Best group; the order and the Why column change; the choice is per character and survives `/reload`.
- [ ] 2.5.2 [backlog] [P3] Least competition: classes sharing your armor type and main stat rank lower, with "wants your gear"; cloth casters for a leather wearer show "no gear overlap".
- [ ] 2.5.3 [backlog] [P3] Need: with group roles assigned, the Tank/Healer/Damage boxes tick themselves ("automatic"); ticking one yourself says "set by you" and moves that role's players to the top; Auto goes back.
- [ ] 2.5.4 [backlog] [P3] Best group: set the dungeon's damage preference to Physical: warriors, rogues and hunters move up ("physical"); Caster moves mages and warlocks up; the choice is remembered for that dungeon.
- [ ] 2.5.5 [backlog] [P3] Best group in an undead dungeon (Stratholme, Scholomance, Razorfen Downs): priests and paladins show "vs undead"; in Dire Maul a rogue shows "for the locked doors" unless your group has one.
- [ ] 2.5.6 [backlog] [P3] Kill XP filter: players far above the dungeon disappear and the footer counts them as hidden; the settings dropdown (gray trash, gray bosses, off) changes how many.
- [ ] 2.5.7 [backlog] [P3] Someone joining or leaving your group re-ranks the board.

### 2.6 Target group strip

- [ ] 2.6.1 [backlog] [P3] Under the board's list, five slots (tank, healer, three damage) show role icons, class icons and "N here"; the label says which mode and how many are filled.
- [ ] 2.6.2 [backlog] [P3] In a group with assigned roles, each member's slot is ticked with their class and "(you)", "(friend)", "(guild)" or "(group)".
- [ ] 2.6.3 [backlog] [P3] Best group: a member who isn't the dungeon's ideal class for their slot keeps it, with the ideal class faded and a red X beside them; hovering explains it.
- [ ] 2.6.4 [backlog] [P3] Open slots change with the mode and with the group (e.g. no second mage once one joins); hovering one says what to look for and how many on the board offer it.

### 2.7 Selectable rows, least competition order, Gear for

- [ ] 2.7.1 [backlog] [P3] Click a board row: it turns blue (and is selected in Blizzard's list); click it again: cleared. Selecting a solo player in Blizzard's list turns their board row blue.
- [ ] 2.7.2 [backlog] [P3] In your group with no roles assigned (bear druid, shaman, you): the strip puts the druid at tank and the shaman at healer, and Need ticks Damage by itself ("automatic").
- [ ] 2.7.3 [backlog] [P3] Least competition: players tagged "wants your gear" sort below those tagged "wants a friend's gear" or "no gear overlap"; a second of your own class sorts near the bottom ("same class").
- [ ] 2.7.4 [backlog] [P3] Gear for (beside the mode in Least competition): pick a group member; it reads "Gear: <name> first" and players who want their gear drop; back to "you first" when they leave the group.
- [ ] 2.7.5 [backlog] [P3] The strip's open damage slots show different classes unless nothing else fits.

### 2.8 Desirability, radar weights, Proposed section

- [ ] 2.8.1 [backlog] [P3] The board's first column shows a % per player; the list below "Everyone else" is sorted by it, highest first.
- [ ] 2.8.2 [backlog] [P3] Solo: the Proposed section at the top shows four players, one per open slot (tank, healer, two damage... as the strip needs); in a group of three, two.
- [ ] 2.8.3 [backlog] [P3] Inv next invites one proposed player per click, in order (the tooltip names who's next); Msg next whispers one per click; neither ever acts on two players from one click.
- [ ] 2.8.4 [backlog] [P3] Weights opens the radar beside the board: dragging a handle along its axis (or scrolling over it) changes its % (0 to 100), and the order changes when you let go; Defaults resets it; the weights survive `/reload`.
- [ ] 2.8.5 [backlog] [P3] Clicking %, Name, Lvl or Zone sorts the list below (clicking again reverses it); the Proposed rows stay pinned.

### 2.9 Form, Join and Merge tabs

- [ ] 2.9.1 [backlog] [P3] Three tabs sit on the board's top edge; Join is greyed while you're in a group, Merge while you're solo; /draft join, merge and form switch too.
- [ ] 2.9.2 [backlog] [P3] Join (solo): group listings show the leader "+N", the members' level range, class icons and "N/M in your zone"; tags say which seat they'd give you.
- [ ] 2.9.3 [backlog] [P3] Join: Msg whispers the leader your join template with your class, level and role; there's no Inv on group rows.
- [ ] 2.9.4 [backlog] [P3] Merge (in a group with open seats): only groups that fit your open seats show; a spare tank or healer is tagged "would deal damage"; too-big groups are counted as hidden.
- [ ] 2.9.5 [backlog] [P3] On Join and Merge, the Need row and the target strip are hidden; back on Form they return.

### 2.10 Listing comment and whisper panel

- [ ] 2.10.1 [backlog] [P3] Group Finder's listing tab: "Draft Pick comment" above the comment box opens a copy box with "LF<n>M <dungeon>: ..."; Ctrl+C, Ctrl+V into the comment and listing works with no error.
- [ ] 2.10.2 [backlog] [P4] While listed, a whisper from a non-friend (a second character or a helper) shows in the panel beside the board with a reason; hover shows their whisper and the reply.
- [ ] 2.10.3 [backlog] [P3] Reply whispers the tailored line once and the button goes; Inv on a fit invites once; x removes the row.
- [ ] 2.10.4 [backlog] [P3] With the group full, rows show Full, which whispers "we just filled up" once each.
- [ ] 2.10.5 [backlog] [P3] Setting "Only in the whisper panel": a non-fit's whisper doesn't show in chat but is in the panel; a friend's whisper still shows.

### 2.11 Distance from the dungeon

- [ ] 2.11.1 [backlog] [P3] Search a dungeon away from you: players in its entrance zone are green and rank higher; the footer says "near <dungeon>".
- [ ] 2.11.2 [backlog] [P3] Clear the dungeon selection: the footer says "in your zone" and your own zone is green again.
- [ ] 2.11.3 [backlog] [P3] With a warlock in your group (or on a warlock), "Summons: ignore distance" appears; ticking it makes every zone close and the footer says distance is ignored. Without a warlock it's hidden.

### 2.12 Real tabs, best group, fill

- [ ] 2.12.1 [backlog] [P3] Form, Join and Merge look like Blizzard tabs on the board's top edge: the current one raised, the unusable one greyed.
- [ ] 2.12.2 [backlog] [P3] Join (solo): one group above the line ("Best group to join") with a Msg button; the rest below.
- [ ] 2.12.3 [backlog] [P3] Join: a group still needing a role nobody is looking for is tagged "still needs a <role> (0 looking)" and ranks low; a tank+healer group says "fills fast".
- [ ] 2.12.4 [backlog] [P3] Join and Merge group rows show class icons and the full level range (e.g. 31-34); hovering a group adds a Draft Pick tooltip under Blizzard's, with each member's match %, your seat and the fill.
- [ ] 2.12.5 [backlog] [P3] Solo, the Merge tab is greyed; clicking it says Merge is for groups. No Lua error when switching tabs.
- [ ] 2.12.6 [backlog] [P3] Join as damage only: a 4/5 group of three damage dealers and a healer is at the bottom at 0% with "no damage seat", and the footer counts it ("with no seat for your role, at the bottom").

### 2.13 Dungeon selector

- [ ] 2.13.1 [backlog] [P3] Search several dungeons (or the whole category): the board's Dungeon dropdown lists each one with a count; picking one leaves only players and groups listed for it, and the footer says how many are "listed for other dungeons".
- [ ] 2.13.2 [backlog] [P3] With a dungeon picked, tick "Only listed for just this one": players also listed for other dungeons drop out. Untick: they're back.
- [ ] 2.13.3 [backlog] [P3] Picked dungeon: kill XP, distance ("near <dungeon>") and the Msg template's dungeon follow the pick. All dungeons: back to the search.
- [ ] 2.13.4 [backlog] [P3] Join and Merge tabs follow the pick too; no Lua error switching tabs or picks; the board's rows sit below the new Dungeon row without overlap.
- [ ] 2.13.5 [backlog] [P3] Join a few levels above a dungeon's minimum (e.g. 24 for Wailing Caverns): its groups are listed, not hidden for kill XP; the footer counts "too high for kill XP" apart from "no seat for your role, at the bottom".
- [ ] 2.13.6 [backlog] [P3] On a character too high for the dungeon (its mobs gray for you): nothing is hidden for kill XP on Form or Join.
- [ ] 2.13.7 [backlog] [P3] On a character under the dungeon's suggested level: higher players and groups rank first; a group with a member high enough to make the mobs gray is hidden.

### 2.14 /dp shortcut

- [ ] 2.14.1 [backlog] [P3] `/dp help` lists the commands, like `/draft help`.
- [ ] 2.14.2 [backlog] [P3] Untick "/dp shortcut" in the settings: `/dp` is no longer a command; tick it: `/dp` works again, also after /reload.

### 2.18 Advanced page and feature flags (#18)

- [ ] 2.18.1 [backlog] [P3] Upgrade from 1.0.0 (your own saved settings): no Lua error at login; the board, Msg template and chat log level are as before. Settings → Draft Pick → Advanced lists "Instance goals (beta)" and "Favorites and block lists (beta)", both unticked; `/draft advanced` opens it.
- [ ] 2.18.2 [backlog] [P3] With both off: the board has only Form, Join and Merge; `/draft goals` and `/draft block` say the feature is off and where to turn it on.

### 2.19 Favorites and block lists (#19, #26 to #30)

- [ ] 2.19.1 [backlog] [P3] Tick "Favorites and block lists" (Advanced). Right-click a player's row on the board, Block: the row turns red with "BLOCKED (blocked)" in Why and moves to the bottom, Msg and Inv are greyed, they leave Proposed, and their Group Finder row says "Blocked: <name> (blocked)". Right-click, Unblock: back to normal.
- [ ] 2.19.2 [backlog] [P3] Mouse over a guilded player, then `/draft blockguild <their guild>`: their rows, and any group they're in, say "guild <name>"; Join's best group skips a group with a blocked member.
- [ ] 2.19.3 [backlog] [P3] Settings → Favorites and blocks: the four lists show their entries, each with an X; typing a name and Block adds one; the X takes it off. A player on your ignore list is marked "ignored".
- [ ] 2.19.4 [backlog] [P3] A blocked player whispers you while you're listed: the whisper panel says "blocked (...)" in red, with no Inv or Reply. A blocked player joining your group prints a red warning once.
- [ ] 2.19.5 [backlog] [P3] Right-click a player's row, Favorite: a gold star and tint, "FAVORITE" first in Why, 15% more, and their Group Finder row has a star before their zone; hovering the row says "One of your favorites". Unfavorite: back to normal.
- [ ] 2.19.6 [backlog] [P3] The board's Fav/Block tab sits beside Goals: Favorite players, Favorite guilds, Blocked players and Blocked guilds side by side, each entry with an X (hover one for its whole name and guild), a box to add one, and a dropdown above each pair ("Favorites on the board", "Blocked on the board"), the same as on Settings → Favorites and blocks and kept in step.
- [ ] 2.19.7 [backlog] [P3] With a favorite and a blocked player in a search, try each "Blocked on the board" choice: Hide (gone, counted in the footer), Bump down (their % drops; Weights shows a fifth axis, Fav/Block), Bottom of the list (last, whichever column you sort by, either direction), Warn in the tooltip only (no red; hovering says "Blocked"). Then each favorites choice: Show only favorites, Bump up, Top of the list, Mark in the tooltip only.
- [ ] 2.19.8 [backlog] [P3] Run a dungeon with a pickup group (Details! on), then leave the group: a window lists the players you ran with (not friends or guildmates), each with a line (place among the damage dealers, healing or damage taken, deaths) and the run's summary (time inside if NovaInstanceTracker is on, bosses, wipes, deaths). Favorite or Block saves at once (chat says so) and No change undoes it; /reload before closing brings the window back, and Close ends it.
- [ ] 2.19.9 [backlog] [P4] A player who left mid-run and was replaced is listed with "left early"; a /reload inside the dungeon doesn't bring up the window.
- [ ] 2.19.10 [backlog] [P3] Mouse over a guilded player who's listed, then on the Fav/Block tab type their guild and click Fav guild: it's under Favorite guilds, their row gets a star and "FAVORITE (guild <name>)", and hovering says "A favorite (guild <name>)". Right-click them, Block: red, "BLOCKED (blocked)" (a blocked player beats a favorite guild). Unblock them, then Block guild with the same name: it moves to Blocked guilds (chat: "no longer a favorite") and their row says "BLOCKED (guild <name>)". Right-click them, Favorite: a star and "FAVORITE" (a favorite player beats a blocked guild).

### 2.20 Instance goals (#20)

- [ ] 2.20.3 [backlog] [P3] Search one dungeon on Form and hover a player's row: "Goals: select this row to ask for them (answered if they share)". Selecting rows and switching tabs with goals on gives no Lua error; unticking the flag removes the Goals tab.
- [ ] 2.20.4 [backlog] [P3] Enter a dungeon (solo is fine): a "Who still wants what" list shows your XP and Quests goals and the items you want, each with "you"; their item tooltips say "Draft Pick: wanted by you". Its X hides it for that dungeon; `/draft wants` brings it back.
- [ ] 2.20.5 [backlog] [P4] With another Draft Pick user (goals on) in your group: their goals show under their line in a group's tooltip, in the who-wants-what list and on item tooltips.
- [ ] 2.20.6 [backlog] [P4] A Draft Pick user outside your group with "Answer goal requests…" on: selecting their row shows their goals in the row tooltip within a few seconds; with it off, nothing comes back.
- [ ] 2.20.7 [backlog] [P3] Loot an item you wanted, or pass on one: it unticks ("you have or had it", "you passed on it"). On a character whose level is 3 or more above every boss, XP unticks by itself; with nobody in the group wanting XP, nobody is hidden for kill XP.
- [ ] 2.20.8.retest [beta] [P1] Re-test (1.4.2 fix): turn Instance goals on, /reload just outside Wailing Caverns, then enter it: no new Draft Pick Lua error (no "C stack overflow", nothing from GameTooltip.lua). Hover one of its items in your bags: "Draft Pick: wanted by you" shows once. Then /reload so LagLens saves its log.

### 2.25 Listing comment copy box (#25)

- [ ] 2.25.1 [backlog] [P3] Group Finder, creating a listing: click "Draft Pick comment" beside the comment box: the copy box has a dark background and a border, with the suggested comment selected.

### 2.26 Goals: duplicates cost only loot, picks follow goals

- [ ] 2.26.2 [backlog] [P3] Tick only two strength items your class can't use (mail or plate) and Save for this session: warrior and paladin rows lose "no gear overlap" and drop below players of your class. Defaults puts it all back.

### 2.27 Demo mode for screenshots

- [ ] 2.27.1 [backlog] [P3] Group Finder open, `/draft demo`: Form shows 13 made-up players (Aldren, Brisa, Corvel...) around your level, the footer says 1 hidden, Aldren and Nyssa carry the favorite star and Galwyn is blocked. `/draft demo` again brings the real list back.
- [ ] 2.27.2 [backlog] [P3] In demo, Msg and Inv on a row (and Msg next, Inv next) only print "demo player: ...": no whisper, no invite. Hovering Msg shows the filled template. Join lists 4 made-up groups.
- [ ] 2.27.3 [backlog] [P3] In demo, the Fav/Block tab shows Aldren and Nyssa, Ember Watch, Galwyn and Gloomhollow; after `/draft demo` again your own lists are back, unchanged.

### 2.28 Goals tab: a starting dungeon, only dungeons for your level

- [ ] 2.28.3 [backlog] [P3] Search several dungeons around your level: the board's Dungeon dropdown leaves out the ones all gray for you or more than 2 levels above you (a picked one stays). Settings → Draft Pick has "Dungeon lists: only dungeons for my level", ticked; unticking it there brings them back, also in the Group goals window's list.

### 2.29 Weights as shares of 100%

- [ ] 2.29.1 [backlog] [P3] Open Weights: with the defaults the axes read Level 20%, Distance 27%, Utility 13%, Loot 33%, Group makeup 7% (100% together). Drag one out: its % rises and the others fall, always adding to 100%. Drag all five to the centre: the last one stays above 0. With favorites or blocks set to Bump, Fav/Block reads "+/-15" and hovering it says how many points it moves. Defaults puts them back.

### 2.30 Loot and Group makeup weights (no mode dropdown)

- [ ] 2.30.1 [backlog] [P3] Upgrade: before /reload, note your mode (top left of the board). After: no mode dropdown; the damage dropdown and Gear for sit side by side there. Weights shows Loot and Group makeup instead of Group comp: Least competition before → Loot large, Group makeup a fifth of it; Best group → the reverse.
- [ ] 2.30.2 [backlog] [P3] Solo, a dungeon picked: drag Group makeup to the centre: the strip's label reads Group makeup 0% and its picks avoid your gear (as Least competition did). Drag Loot to the centre and Group makeup out: picks follow the dungeon (as Best group did; a red X beside a member who isn't the dungeon's best class). In between, the picks and the Why column mix both kinds of reasons (wants your gear, water, summons).
- [ ] 2.30.3 [backlog] [P3] Join and Merge tabs: moving Loot or Group makeup changes the groups' order. Defaults puts the weights back (Loot 100, Group makeup 20).

### 2.31 Must-haves

- [ ] 2.31.1 [backlog] [P3] Advanced page: turn on Must-haves. The penalty slider and the auto-fill box appear under it. Open Weights: a Must-haves section sits under the chart, with 8 boxes and "Hide who'd leave one uncovered". Ones your class and level cover are grayed (a level 30 priest: Disease cure, Magic dispel); hover one: "Covered by you".
- [ ] 2.31.2 [backlog] [P3] Form, with 4 in your group and none who cures disease: tick Disease cure. Everyone who can't cure it drops to 0% with "no disease cure" in Why; priests, paladins and shamans stay. The target group's open slot shows a class that cures it. Tick Hide: they disappear and the footer counts them. Untick: back.
- [ ] 2.31.3 [backlog] [P3] Join and Merge: with a must-have ticked that you don't cover, a group with no seat left after you (or after merging) and nobody who covers it drops to 0% (Hide: hidden, footer says "missing a must-have").
- [ ] 2.31.4 [backlog] [P3] Bags: with a Jungle Remedy, anti-venom or Purification Potion in your bags, the matching box grays out ("Covered by your <item>"). Tell me if an item that should count doesn't (item IDs to check).
- [ ] 2.31.5 [backlog] [P3] Advanced: set the penalty to 50%: the 0% rows show half their %. Tick auto-fill and pick a dungeon you haven't set (Stratholme or Ruins of Lordaeron): Disease cure comes ticked. Turn the flag off: the section is gone and nothing drops.

### 2.32 Demo rows' tooltips (1.2.1)

- [ ] 2.32.1 [backlog] [P3] `/draft demo`, open the Group Finder: hover several made-up players on Form, a group on Join, and a row's Msg button. Draft Pick's tooltip shows, and BugSack gets no new "GetSearchResultInfo" error. `/draft demo` again, then hover a real player: Blizzard's listing tooltip still appears beside the row.
- [ ] 2.32.2 [backlog] [P3] `/draft demo`: every made-up player and group leader shows two plainly fake words (Demo Warrior, Sample Priest...), like the real rows' first name and surname. Favorite marks show on Demo Warrior, Sample Druid and Demo Druid (guild), and Demo Warlock is blocked; the Fav/Block tab lists the full names.

### 2.33 Board icon, cog, /dp and the two resets

- [ ] 2.33.1 [backlog] [P3] Open the board: the Draft Pick logo, round with a gold ring, sits over its top-left corner like the Group Finder's eye, with the title beside it; no tab or dropdown is covered (tabs on top too). The Weights window has a smaller one. The addon list shows the same logo.
- [ ] 2.33.2 [backlog] [P3] Click the cog left of Weights: Draft Pick's settings open.
- [ ] 2.33.3 [backlog] [P3] Right after logging in, and again in demo mode, with the Group Finder closed: type `/dp`. No Lua error; the Group Finder opens with the board beside it (on the Listing tab, chat says to click Browse). Then `/dp settings`, `/dp options` and `/dp config` each open the settings. (If the Group Finder doesn't open, chat says how; tell me.)
- [ ] 2.33.4 [backlog] [P3] Weights: tick a must-have, move a weight. Default must-haves clears the ticks (or puts back the dungeon's mechanics with auto-fill on) and leaves the weights; Default weights resets the radar and leaves the ticks.
- [ ] 2.33.5 [backlog] [P3] Goals and Fav/Block tabs: the page is solid black, with none of the board's rows, dropdowns, cog or footer showing through, and the round icon still on top. Weights: Default weights sits right under the chart, above the must-haves.
- [ ] 2.33.6 [backlog] [P3] Open the Group Finder before picking a Category: the board's Dungeon list says "Pick Dungeons first" in orange, and its tooltip says to set Category to Dungeons. Pick Dungeons: the list fills with All dungeons and each dungeon.
- [ ] 2.33.7 [backlog] [P3] Goals: "Dungeon" sits right of the round icon. Fav/Block: the four lists and the add box fit inside the page, none running off the right edge.

### 2.34 Demo mode's Dungeon list

- [ ] 2.34.1 [backlog] [P3] `/draft demo` with the Group Finder's Category not picked: the board's Dungeon list shows All dungeons and a dungeon for your level (with a count), not "Pick Dungeons first". Pick that dungeon: the demo rows stay. `/draft demo` again to turn it off: the warning is back until you pick Dungeons.

### 2.35 Demo tour and What's new (1.4.0)

Restart the game fully first (not /reload): the game only loads new files after a restart.

- [ ] 2.35.1 [backlog] [P3] After the restart, about 6 seconds after login: the What's new popup (Draft Pick 1.4.0, two lines, Take the tour and Close, the round icon). Close it and `/reload`: it doesn't come back. `/draft whatsnew` shows it again; Escape closes it.
- [ ] 2.35.2 [backlog] [P3] Take the tour (or `/draft demo`): the Group Finder opens with the board, a red DEMO above its top right, and the tour panel beside it at 1/10, its lines repeated in chat. Next through all 10 steps: Weights opens at 3, Join (Merge in a group) at 5, the whisper panel at 6, Fav/Block at 8, Goals at 9; Back goes back. Drag the panel: it stays where you put it.
- [ ] 2.35.3 [backlog] [P3] During the tour nothing reaches anyone: click a row's Inv and Msg, Inv next, Msg next, and a whisper row's Inv and Reply. Each says "Not during the tour" in chat, and nobody gets an invite or a whisper.
- [ ] 2.35.4 [backlog] [P3] In the tour, move a weight, tick a Need box and change the damage preference; then End tour. The board shows your real Group Finder again, with your own weights, Need boxes, tab and Advanced features. `/reload`: still yours. Start the tour again and `/reload` mid-way: it's gone, nothing changed.
- [ ] 2.35.5 [backlog] [P3] `/draft test`: "self-test: N passed, 0 failed. All good." `/draft help` lists demo, whatsnew and test.
- [ ] 2.35.6 [backlog] [P2] Clean install (no saved Draft Pick data): the Welcome popup shows once after login; Take the tour starts the tour.

### 2.36 Tour panel spot, blocked tag

- [ ] 2.36.1 [backlog] [P2] `/draft demo`, then `/draft demo weights`: the tour panel sits under the board, not over your buffs at the top right, and stays on screen. A blocked demo player's Why starts "BLOCKED," with no "(blocked)" after it.
- [ ] 2.36.2 [backlog] [P2] Stand near an NPC with its nameplate and health showing, open the board and Weights: nothing from the world (nameplates, health numbers, HUD icons) shows through either window, the whisper panel or the tour panel.
- [ ] 2.36.3 [backlog] [P2] `/draft demo join`, open Weights, tick Lockpicking: the Trial group at 0% reads "no lockpicking, ..." at the start of Why.
- [ ] 2.36.4 [backlog] [P2] `/draft demo join`: the four-member Trial group's class icons all sit inside the Roles column, clear of its Why text.
- [ ] 2.36.6 [backlog] [P2] `/draft demo weights`: Disease cure and Lockpicking are ticked under the chart (unless your class covers one: then it's grey); on Join the Trial group drops to 0% with "no lockpicking" first. End the tour: your own must-have ticks are as before.
- [ ] 2.36.7 [backlog] [P2] Open the settings (`/dp settings`): the Msg template box shows the template, not an empty box.
- [ ] 2.36.5 [backlog] [P2] In a group with a tank and a healer (or Need: only Damage ticked), Form: tanks and healers who don't offer damage show a few % at most, below everyone who fits, with "no open seat for their role" in Why. Tank/damage or healer/damage players still rank as damage.

### 2.39 Right-click menu and the need text (1.5.0)

- [x] 2.39.1 [beta] [P1] On Form, right-click a player: the menu has their name, Whisper, Invite, Send message (hover: the text) and Cancel, plus Favorite and Block when that feature is on. No Lua errors.
- [x] 2.39.2 [beta] [P1] Whisper opens the whisper box to that player with nothing in it, and sends nothing.
- [ ] 2.39.3 [beta] [P1] Send message whispers the text its tooltip showed, once; Invite invites that player once.
- [ ] 2.39.4 [release] [P2] The message names a class nobody in your group has ("we need a Mage"). For a class you already have, it says the role if nobody fills it ("a healer"), else "a caster DPS" or "a melee DPS" if they'd be the only one, else "another DPS".
- [ ] 2.39.5 [backlog] [P3] Right-click a group on Join or Merge: Whisper and Send message (to the leader), no Invite.
- [ ] 2.39.6 [backlog] [P3] Right-click a row in the whisper panel: Whisper and Invite, and Send message (the tailored reply) when its Reply button shows.
- [ ] 2.39.7 [backlog] [P3] A blocked player at the bottom of the list: Whisper, Invite and Send message are greyed; Unblock works.
- [ ] 2.39.8 [backlog] [P3] `/draft demo`, right-click a made-up player, Whisper: chat says it's the demo and no whisper box opens.

### 2.38 Join: my role, and groups with no seat for it (1.5.0)

- [x] 2.38.1 [beta] [P1] Solo, on Join with only Healer ticked: groups that already have a healer are at the bottom at 0%, Why starts "no healer seat", and none of them is "Best group to join". No Lua errors.
- [ ] 2.38.2 [release] [P2] The same with only Tank, then only Damage: the 0% groups are those with a tank, then those with their damage seats full.
- [ ] 2.38.3 [beta] [P1] On Join, tick and untick Tank, Healer and Damage under My role: the list re-ranks at once, and the Group Finder's listing tab shows the same boxes ticked. No Lua errors.
- [ ] 2.38.4 [beta] [P1] Change a role on the Group Finder's listing tab, go back to Browse: My role on Join shows it.
- [ ] 2.38.5 [backlog] [P3] After /reload My role is as you left it. With none ticked it says "none: going by your talents".
- [ ] 2.38.6 [backlog] [P3] `/draft demo join`: change My role, then end the tour: your own Group Finder roles are unchanged.

### 2.37 Tour: made-up goals, Must-haves and Settings steps

Any character can play these (no items, profession or level needed). Restart the game fully first.

- [ ] 2.37.2 [beta] `/draft demo musts`: Join (Merge in a group) with Weights open beside it, Disease cure and Lockpicking ticked, and at least one group at 0% with "no lockpicking" in Why.
- [ ] 2.37.3 [beta] `/draft demo settings`: Draft Pick's settings open with a red DEMO at their top right; Next goes on to Your turn, step 14/14.
  - Failed 2026-12-25 ("only outputs a list to chat"): the installed build didn't have the step yet.
- [x] 2.37.3.retest [beta] [P1] Re-test: `/draft demo settings` opens Draft Pick's settings with a red DEMO at their top right, instead of a list in chat.
- [ ] 2.37.4 [beta] `/draft test`: "self-test: N passed, 0 failed. All good."

### 2.40 Wishlists (1.5.0)

- [x] 2.40.1 [beta] [P1] `/draft goals`: a dungeon for your level lists its loot with a tier per item, and the tiers make sense for your spec. No Lua errors.
- [x] 2.40.2 [beta] [P1] Click an item, pick another tier, Save: the list says manual. Refresh with BiS + upgrades, Save: it's filled in again.
- [x] 2.40.3 [beta] [P1] Not in a group (or as its leader), Group Finder's listing tab, Dungeons, tick one dungeon: your wishlist for it shows right of the window, above any other addon's panel. Untick it: the panel goes.

- [x] 2.40.5 [beta] [P1] `/draft goals` after a full restart: Spec and Off spec show under Wishlist, every choice has an icon, and nothing overlaps or is cut off. Spec's Auto is the spec you play; Off spec's is All other specs. No Lua errors.
- [x] 2.40.6 [beta] [P1] Pick another spec, then Auto again: the tiers change and change back.
- [x] 2.40.7 [beta] [P1] A dungeon with more items than fit: the scrollbar shows, dragging it, its arrows and the mouse wheel all move the list, and the count (1-12 of 31) follows.
- [x] 2.40.9 [beta] [P1] `/draft goals`: Item, Tier, Dropped by and Why head the list and nothing overlaps. Until a header is clicked the list is by tier, best first, with an arrow on Tier. Click Tier: the other way round; again: best first. Change an item's tier: it stays where it is. Save: the list sorts again.
- [x] 2.40.11 [beta] [P1] Click a Have/had it item, Want it again: it gets a normal tier at once, nothing to save, and the list mode doesn't change. Click it, Have/had it: back.
- [ ] 2.40.12 [backlog] [P2] A recipe for one of your professions that makes a bind-on-pickup item you can wear: Why says "makes <item>: ..." and the tier is that item's.
- [x] 2.40.13 [beta] [P1] `/draft goals`, Wailing Caverns, on a priest: Spec on Holy, then Shadow: some MS tiers change (healing items against shadow damage), and no orange line says Forever Leveling BiS isn't set up.
- [x] 2.40.14 [beta] [P1] Want it again on an item you wear: MS BiS when no drop beats it, else MS upgrade; never Don't care.
- [x] 2.40.15 [beta] [P1] `/draft goals`, Only dungeons for my level ticked, at level 20: the Dungeon list ends with dungeons for your level; no Cozy Sleeping Bag, Tier 0.5, raids or Scarlet Monastery. Unticked: Scarlet Monastery (30-46) and the raids (60) are there, the quest chains still aren't.
- [ ] 2.40.16 [backlog] [P2] Retake the listing screenshots for 1.5.0, from `/draft demo <step>` then `/draft demo shots`: join, musts, settings, form, weights, and demo.gif with form, join and lists (no Goals). Wishlist pictures (goals.png, drop-window.png) stay out: goals are moving to their own addon.
- [ ] 2.40.8 [backlog] [P2] Needs dual spec: Off spec's Auto names your second talents, and swapping talents swaps the two.

### 2.41 Drop window, auto rolls, Congratulate (1.5.0; removed in 1.6.0, open rows dropped)

- [x] 2.41.1 [beta] [P1] `/draft demo drops`: a roll window, a blue banner that goes away by itself, and a Congratulate window. The buttons do nothing but say it's the tour. This is the first screenshot.
- [x] 2.41.2 [beta] [P1] In a dungeon, an item on your wishlist drops: the window shows its tier, and Need, Greed or Pass rolls that once and closes it. No Lua errors.
- [x] 2.41.6 [beta] [P1] `/draft advanced` shows the minimum tier dropdown and the Greed toggle, nothing overlaps, and both keep their setting after /reload. No Lua errors.

### 2.42 Draft Pick listings (1.5.0)

- [x] 2.42.1 [beta] [P1] Open the board for the first time: the notice shows once. After OK and a dungeon picked on Form, the footer says "You're listed with Draft Pick." within 30 seconds, and no new channel shows in chat. No Lua errors.
- [x] 2.42.2 [beta] [P1] Blizzard's listings carry Bz before the name, and Inv and Msg still work on them.
- [ ] 2.42.3 [backlog] [P2] With another Draft Pick user (planned for 2026-12-29), before you group up: same faction, both boards on Form with the same dungeon picked, one that suits both levels, notice closed. Within a minute each shows on the other's board as DP, once, and Msg and Inv reach them. Not blocking; a known issue until it passes.
- [ ] 2.42.4 [release] [P2] Blizzard only: the footer line goes and DP rows go. After /reload the choice is kept.

### 2.43 No freeze on picking a dungeon (1.5.0)

- [x] 2.43.1 [beta] [P1] With 60 or more Dungeons results (`/run print(#LFGBrowseFrame.results)`): `/laglens snap before`, pick a dungeon on the board, wait 3 s, click Join, Form, Join, Form, refresh the Group Finder 3 times, `/laglens snap after`, `/reload`. No visible freeze.
- [x] 2.43.2 [beta] [P1] The Dungeon list still works: its counts look right, picking one shows only that dungeon's listings, and All dungeons brings everyone back.

### 2.46 Fixes in 1.6.0: the tour, the closed board, settings in a fight (no 1.5.1: folded in)

- [ ] 2.46.3 [beta] [P2] Open the Group Finder once and close it, wait 35 seconds, `/draft demo`: no half-second freeze as it starts.
- [x] 2.46.4 [beta] [P1] Solo, Group Finder closed: change an item's tier in Goal Getter and save. Open the Group Finder, search, note the first rows on Form, click Join, then Form: the same rows. No Lua errors. (Passed 2026-12-30.)
- [ ] 2.46.5 [release] [P2] Leave the board open, `/draft demo settings`, untick /dp there, `/draft demo off`: `/dp` still opens the board.
- [x] 2.46.6 [beta] [P1] In a fight, type `/dp settings`: a chat line says they open when it ends, and they do. No Lua errors. (Passed 2026-12-30.)

### 2.44 Loot from DungeonMaster (1.6.0)

- [x] 2.44.1 [release] [P1] `tools/smoke-loot-sources.lua`: both addons, DungeonMaster alone, neither. `auto validated`
- [ ] 2.44.3 [beta] [P2] With DungeonJournal off: the Dungeon list and each dungeon's loot come from DungeonMaster.
- [ ] 2.44.4 [beta] [P2] With all four loot addons off: with goals not from another addon, the Goals tab has a red error that names the addons.
- [x] 2.44.5 [release] [P1] `tools/smoke-loot-merge.lua`: AtlasLoot and AllTheThings merged in, whole instances shared out over wings. `auto validated`
- [x] 2.44.7 [beta] [P1] Right after a `/reload`, `/dp settings`, the Loot sources button (it was empty on 2026-12-29; fixed, re-test): DungeonJournal, DungeonMaster, AtlasLoot and AllTheThings all say Read in green, with a number of drops each. The text fits the page. (Passed 2026-12-29; the page is Goal Getter's since.)

### 2.45 Several dungeons on the board (1.6.0)

- [x] 2.45.1 [release] [P1] `tools/smoke-multi-dungeon.lua`: ticks, filter, Just these, distance, upgrade from one pick. `auto validated`
- [x] 2.45.2 [beta] [P1] After a Dungeons search, tick two dungeons in the board's Dungeon list: it stays open, the board shows listings for either, and the list's name ends in +1. No Lua errors. (Passed 2026-12-30.)
- [ ] 2.45.3 [beta] [P2] Just these leaves out anyone also listed for a third dungeon. All dungeons clears the ticks and closes the list.
- [ ] 2.45.4 [release] [P2] Your picks are kept after `/reload`, and a dungeon picked in 1.5.0 is still ticked after the upgrade.

### 2.47 Goals from another addon (1.6.0)

- [x] 2.47.1 [release] [P1] `tools/smoke-goal-source.lua`: Goal Getter, Forever Leveling BiS, our own; defaults, wings, an addon that isn't ready. `auto validated`
- [ ] 2.47.2 [beta] [P1] In Forever Leveling BiS, star an item from a dungeon near your level that isn't an upgrade for you. `/draft goals`, Goals used to rank groups: pick Forever Leveling BiS. The text under it changes at once and says your goals come from Forever Leveling BiS. No Lua errors.
- [ ] 2.47.3 [beta] [P1] Search for that dungeon and hover a few groups on the board: it ranks as usual, no Lua errors. Star or unstar an item: nothing hitches.
- [ ] 2.47.4 [beta] [P1] Inside the dungeon, `/draft wants` lists your starred items from it as "you (MS upgrade)", and none from other dungeons.
- [ ] 2.47.5 [beta] [P2] Set it back to Auto: `/draft goals` names Goal Getter, or Draft Pick's legacy goals without it, and `/draft wants` follows.
- [x] 2.47.6 [release] [P1] With a Goal Getter that shares its goals: Auto uses it, and `/draft wants` shows its items. (Passed 2026-12-30.)

### 2.48 Your group's goals (1.6.0)

- [x] 2.48.1 [release] [P1] `tools/smoke-group-goals.lua`: requests, who wants what, who hasn't shared, Goal Getter's messages ignored. `auto validated`
- [x] 2.48.2 [beta] [P1] `/draft demo group`: the window lists The Deadmines' items with you, Demo Rogue and Demo Priest, and the bottom line names Demo Hunter as not sharing. Names are in class colour. Setting "Items someone wants at least as" to OS upgrade adds rows; MS BiS only leaves fewer. Text fits, rows line up with their headers. Next closes it. No Lua errors. (Passed 2026-12-30.)
- [x] 2.48.3 [beta] [P1] Solo: `/draft goals`, Group's goals: the window opens with your own goals and says you're not in a group. Its Dungeon list changes it; Escape closes it. `/draft group` opens it on Auto: the dungeon you're in or picked on the board. (Passed 2026-12-30.)
- [ ] 2.48.4 [release] [P1] In a group with another Draft Pick user (two players): their goals show within a few seconds, for the dungeon you pick, and match what their own Draft Pick is set to use.

### 2.49 No roll window in Draft Pick (1.6.0)

- [x] 2.49.1 [beta] [P1] In a dungeon, a wishlist item goes to a roll: only the game's own roll window (or another addon's) shows. No Draft Pick window, banner, countdown or Congratulate, and nothing is rolled for you. No Lua errors. (Passed 2026-12-30.)
- [ ] 2.49.2 [beta] [P1] `/draft advanced` has no auto roll settings and what's left lines up. `/draft demo` goes from the group's goals straight to Settings.

### 2.55 Rogues and one-handed axes

- [ ] 2.55.1 [backlog] [P2] On a class that uses axes (warrior, hunter, shaman, paladin): rogues on the Form tab still rank as before, with no Lua error. The weapon rule itself is proven by `tools/smoke-wield.lua`.
### 2.54 2.0's window (dev only)

What the game answers is also saved, so after a `/reload` Claude reads it from disk. New files: needs a full restart first. List only for something you'd really run: the listing is real.

- [ ] 2.54.1 [backlog] [P1] The Group Finder key opens Draft Pick's board in place of Blizzard's window; pressing it again, Escape and the X close it. The minimap button too.
- [ ] 2.54.2 [backlog] [P1] Other addons' tabs sit on the board's right edge and work. The Weights panel opens clear of them.
- [ ] 2.54.3 [backlog] [P1] Tick a dungeon in the Dungeon list before searching, then Search (bottom left): the bar says how many it found and the board fills.
- [ ] 2.54.4 [backlog] [P1] List...: the List tab opens with that dungeon ticked and Blizzard's comment box. Type a comment, List: the bar shows "Listed: ..." and the Form tab comes back.
- [ ] 2.54.5 [backlog] [P1] Edit..., change the comment, Update; then Unlist: the bar follows both.
- [ ] 2.54.6 [backlog] [P1] Blizzard's (bottom right): its own window, with your listing, comment box and tabs as always. Back to Draft Pick returns. No Lua errors while clicking through its pages.
- [ ] 2.54.7 [backlog] [P1] In a fight: the key opens and closes the window.
- [ ] 2.54.8 [backlog] [P2] Blizzard's side tabs: Create Listing opens List, the browser opens Form, Who opens Who (2.58).
- [ ] 2.54.9 [backlog] [P2] Category Raids: Search answers.
- [ ] 2.54.10 [backlog] [P2] `/draft replace`: Blizzard's window is back with the board beside it; again: Draft Pick. `/draft blizzard` opens Blizzard's.

### 2.59 Favorites and blocks from Memberries

New file: needs a full restart first.

- [ ] 2.59.1 [release] [P1] With Memberries on, the board's Fav/Block tab shows "Memberries (recommended)" and Open Memberries opens its notebook. Your old entries are still listed. No Lua errors.
- [ ] 2.59.2 [release] [P1] Right-click a player on Form, Block...: Memberries' card opens with "won't group again" ticked. Close it: nothing changed. Again, and Save: the row turns red and says Hostile (Memberries).
- [ ] 2.59.3 [release] [P1] Click a player on the Fav/Block tab's lists, Save on the card: they leave that list and still count.
- [ ] 2.59.4 [release] [P2] Pick Draft Pick's own lists: only those count, and Block saves at once as before. Pick Memberries again.
- [ ] 2.59.5 [release] [P2] Memberries turned off (AddOns list, reload): the tab says so, your own lists work.
- [ ] 2.59.6 [backlog] [P2] After a dungeon, Memberries asks about the players and Draft Pick doesn't.

### 2.58 2.0's Who tab (dev only)

- [ ] 2.58.1 [backlog] [P1] The Who tab (top strip, or Blizzard's Who tab on the right edge): same look as Form. Pick a class, Search: rows with class icon, level, race, zone and guild; the bar says how many were found. No "blocked" message.
- [ ] 2.58.2 [backlog] [P1] Type `15-20`, pick a zone (Zone, a continent, a zone), Search: only players of those levels in that zone. The game's own filter leaves out what isn't picked; if the rows are the opposite, the filters are the wrong way round.
- [ ] 2.58.3 [backlog] [P2] Click Lvl, Zone and Guild: the rows sort, again reverses.
- [ ] 2.58.4 [backlog] [P2] Msg opens the whisper box with nothing sent; Inv invites that one player; right-click shows the menu.
- [ ] 2.58.5 [backlog] [P2] Close the window, type `/who 20`: many answers open the window on Who. Close it and press the key: it opens on the ranking.

### 2.53 Your own name and group (1.7.0)

- [ ] 2.53.1 [backlog] [P1] Alone, listed for one dungeon: you aren't on Form's list. Chat says "Draft Pick's listing channel works: your own message came back." once per session (chat logging on basic), and after 30 seconds the footer has no "may not be reaching anyone".
- [ ] 2.53.2 [backlog] [P2] In a group you lead and list: neither the group nor its members show on Form or Merge.
- [ ] 2.53.3 [backlog] [P2] Two players with Draft Pick, both with surnames: each sees the other's goals in Group's goals. Needs a second player.

- [ ] 2.53.4 [backlog] [P1] After the first login with this build, the Fav/Block tab still lists everyone it did, as "First Surname", each once.
- [ ] 2.53.5 [backlog] [P1] Target a player with a surname, `/draft fav`: chat and the tab say "First Surname". `/draft unfav` with them targeted removes them.
- [ ] 2.53.6 [backlog] [P2] Right-click a listed player with a surname and block them, then target them: `/draft unblock` finds them.

### 2.52 Listen to other group addons (1.7.0)

- [ ] 2.52.1 [backlog] [P1] After a full restart, `/draft listen`: the page shows Ultimate Grouper ticked, the text says you don't need it, and nothing overlaps. No Lua errors.
- [ ] 2.52.2 [backlog] [P1] Within 40 seconds of logging in (with the board's notice closed before) it says "Listening." and no new channel shows in chat. General and Trade keep their numbers.
- [ ] 2.52.3 [backlog] [P1] Play about 30 minutes: a group someone lists in Ultimate Grouper shows on Join, or on Form for a player alone, marked UG. The page's count says whether any was heard.
- [ ] 2.52.4 [backlog] [P1] +1 integration shows a window with that addon's link, already selected to copy. Close and Escape both close it.
- [ ] 2.52.7 [backlog] [P1] After a /reload, Escape opens the game menu and closes windows as usual, also after opening and closing a +1 integration window. No ADDON_ACTION_FORBIDDEN error.
- [ ] 2.52.8 [backlog] [P1] `/draft listen` shows Dicebound Sync ticked, and only ForeverForge under Waiting for the author's OK. Within a few minutes it says how many groups it heard.
- [ ] 2.52.9 [backlog] [P1] A row marked DS shows on Form, Join or Merge for a dungeon you searched, with a zone; its tooltip says it was passed on by Dicebound Sync, and nobody is on the list twice.
- [ ] 2.52.10 [backlog] [P2] With Dicebound Sync installed too: no Lua errors, and its groups are on the board soon after a /reload.
- [ ] 2.52.11 [backlog] [P1] `/draft listen` shows Nokkan's Group Finder ticked and "Listening."; within about 5 minutes it counts messages from other players. Each addon you don't have shows Get it, which opens a window with its link. Nothing overlaps.
- [ ] 2.52.12 [backlog] [P1] A row marked NGF shows on Form, Join or Merge for a dungeon you searched, with the right dungeon, level and class; its tooltip names Nokkan's Group Finder, and nobody is on the list twice.
- [x] 2.52.13 [release] [P1] The live CurseForge description names and links Nokkan's Group Finder (its author's condition), Dicebound Sync and Ultimate Grouper.
- [ ] 2.52.14 [backlog] [P2] Screenshot listen.png, a still, not from the tour: `/draft demo off`, the board's one-time notice closed, `/reload`, wait about 10 minutes, `/draft listen`, Print Screen. Shows the three ticks, each with "Listening.", its count and Get it, and +1 integration for ForeverForge. Dicebound Sync and Nokkan's Group Finder are swapped out for the shot, or Get it is hidden; afterwards the same copies go back (Nokkan's in the game is a test copy, not the published one). Crop out chat, unit frames and nameplates.
- [ ] 2.52.5 [backlog] [P2] Untick it: UG rows go and the channel is left. After /reload it's still unticked. With the board on Blizzard only, the page says Paused.
- [x] 2.52.6 [release] [P1] Before the buttons ship, each of the three authors has had a message from us.

### 2.51 The listing channel's echo (1.7.0)

- [ ] 2.51.1 [backlog] [P1] Alone, with the board on Form and one dungeon ticked that suits your level: within 30 seconds chat says "Draft Pick's listing channel works: your own message came back." and the footer says "You're listed with Draft Pick." If the footer says "may not be reaching anyone", hidden channels don't deliver on Forever: Draft Pick listings and listening to other addons both depend on them.

### 2.50 No goals editor in Draft Pick (1.6.0)

- [x] 2.50.1 [release] [P1] `tools/smoke-goals-page.lua`: what the Goals tab says for each state of Goal Getter, the popup once, the pages build. `auto validated`
- [x] 2.50.2 [beta] [P1] With Goal Getter on: the board's Goals tab and `/draft goals` say your goals come from Goal Getter, with no list to edit. Text fits, and both buttons work. (Passed 2026-12-30.)
- [x] 2.50.3 [beta] [P1] Without Goal Getter in the AddOns folder, log in: after about 10 seconds (and after What's new is closed) a popup says goals have moved to Goal Getter, that it isn't installed and where to get it. Text fits. Goals settings opens the goals page. After `/reload` it doesn't come back. (Passed 2026-12-30.)
- [x] 2.50.8 [beta] [P1] Still without it: `/draft goals` and the board's Goals tab have the orange headline "Goals have moved to Goal Getter" and the same advice, and nothing overlaps. The board still ranks. (Passed 2026-12-30.)
- [ ] 2.50.9 [beta] [P2] Goal Getter installed but turned off: the popup comes once more and says so. Turn on and reload turns it on for this character, and the goals page then says Goal Getter.
- [x] 2.50.4 [beta] [P1] The Group Finder's listing tab, a dungeon ticked: no wishlist beside it, no Lua errors. (Passed 2026-12-30.)
- [x] 2.50.5 [beta] [P1] `/dp settings`: under Draft Pick there's one Wishlists and goals page, no Goals and no Loot sources page, and no Loot sources button on the main page. The page has one dropdown (Auto, Goal Getter, Forever Leveling BiS, Draft Pick's legacy goals), the text under it, two buttons and one tick box; nothing overlaps. `/draft goals` and `/draft wishlist` both open it. (Passed 2026-12-30.)
- [x] 2.50.7 [beta] [P1] Pick Draft Pick's legacy goals: the text says they can't be changed and how to go back to Goal Getter. Pick Auto: it says Goal Getter again. `/draft demo goals` still shows its text. (Passed 2026-12-30.)
- [x] 2.50.6 [beta] [P1] Goal Getter's build with the goals window is out and its CurseForge page is listed (not Unlisted): the popup sends players there. (Goal Getter 1.0.0 and 1.1.0 on its public page, 2026-12-30.)
