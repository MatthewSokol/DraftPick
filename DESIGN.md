# Draft Pick: design

Draft Pick ranks the solo players in WoW Forever's Group Finder so a leveling
group can fill its last seats fast. Up to 1.x it extends Blizzard's Group
Finder window; from 2.0.0 it opens in its place (section 23). Its Msg and Inv buttons act only on the player's click, one action each.

## 1 Sort order

Each rule only breaks ties left by the rule above it.

- 1.1 Closest first, measured from the meeting point (section 6):
  same zone, then within X minutes' travel, then same continent, then
  anywhere. Zone from `LfgSearchResultPlayerInfo.areaName`, subzones folded
  into their zone.
- 1.2 Unmet dungeon needs from the active profile (section 5).
- 1.3 Utility toggles that are on (section 3).
- 1.4 This character's explicit class list, A > B > C, if set.
- 1.5 Least gear competition (section 2).
- 1.6 Highest level first.
- 1.7 Hidden: players too high to get kill XP from the dungeon's mobs (the
  mobs would be gray to them).

## 2 Least competition: you, then friends, guild, group, players to come

- 2.1 Gear is judged by how a class plays its role: melee (strength and
  agility), ranged (hunters) or caster (intellect, damage or healing). Tanks
  are melee, healers casters. Druid and shaman damage could be either (half
  each) unless a druid also offers to tank (feral). Your own comes from your
  talents when they're clear.
- 2.2 Two characters compete only when they want the same stats: rings,
  necks, cloaks and trinkets 1, the same armor type 2, the same weapon types 1
  (0 to 4). A resto and a feral druid want different leather: 0. A feral tank
  and a feral damage druid want the same: 4.
- 2.3 Whose gear counts, a near-strict order (each tier 25 times the next):
  you, friends (character or Battle.net), guildmates, others already in the
  group, then the players still to come. The last is hardly weighed against
  yours.
- 2.4 "Gear for" (board, per character): put one group member first when
  you're helping them; then yours and the rest as usual. Kept while they're
  in the group.
- 2.5 A second of a class costs like 1.5 points of the top person's gear
  competition (yours, or the "Gear for" member's); half that in a different
  role (a druid tank and a druid healer). So it's taken only when there's no
  choice or every other class is clearly worse for them. It's about loot only:
  it stands in for the class items and set pieces only that class wants, so with
  instance goals known (18.7) it's 0 and the item lists count them. Group makeup
  weighs a duplicate on its own, for the group's makeup.

## 3 Utility toggles (on or off per character)

- 3.1 Water: mages who can conjure water.
- 3.2 Portals: mages level 40 or higher.
- 3.3 Summons: warlocks who have Ritual of Summoning (level 20 in Classic rules).
- 3.4 A player who meets an active toggle moves up, ahead of competition.

## 4 Settings that follow your group

- 4.1 Changes made while grouped are saved under that group's roster: the
  friends and guildmates in it, pugs ignored.
- 4.2 When the same characters group again, those settings load by themselves.
- 4.3 Solo or in a new group, the character's own settings apply.
- 4.4 Saved locally only; no syncing between players in the first version.

## 5 Profiles

- 5.1 A profile has needs (a class, optional minimum level), boosts (classes to
  move up) and a loot weighting.
- 5.2 Built-in loot profiles: least competition (default), no duplicate armor
  type, ignore loot.
- 5.3 Built-in dungeon profiles switch on when you search for that dungeon,
  for example Dire Maul needs a rogue for the locked doors. Door and key rules
  are checked against game data before a profile ships.
- 5.4 A need already met by someone in the party doesn't boost anyone.
- 5.5 Custom profiles: copy a built-in one or start fresh; pick one per
  character or per group roster.
- 5.6 The Group Finder doesn't show profession skill, so a rogue need only
  checks class and level.

## 6 Location preference

- 6.1 Meeting point (dropdown): where you are now (default), or the dungeon's
  entrance.
- 6.2 Prefer (dropdown): same zone, within X minutes, same continent, or
  anywhere. Each tier sorts ahead of the next.
- 6.3 X minutes is a slider. Travel time comes from a built-in table of zone
  to zone times (on foot or mount, flight paths, boats and zeppelins), so it's
  an estimate.
- 6.4 Optional: hide players past the chosen tier instead of sorting them last.
- 6.5 A summon (section 3.3) makes distance matter less: when the group has a
  warlock plus two clickers, the distance rule can relax by one tier.

## 7 Rules

- 7.1 One click, one action: a row's Inv invites that player (Blizzard's own
  invite action), its Msg whispers the template or opens the whisper box with
  it. The Proposed section's Inv next and Msg next act on one proposed player
  per click (the next one not yet invited or whispered). Never several from
  one press (whispering several strangers at once is near the spam rules);
  nothing repeats, retries or runs on its own. Two exceptions the user
  approved on 2026-12-28: Auto Need (18.13) and Draft Pick listings (21).
- 7.2 Event strings may be secret values on Forever: check each with
  `issecretvalue` before reading it.
- 7.3 Chat logging is a dropdown (off, basic, verbose) that defaults to off.

## 8 Loot and Group makeup (two radar weights)

- 8.1 Every player is scored both ways; the radar's Loot and Group makeup
  weights say how much each counts (section 11). They replace 1.1's mode
  dropdown (Least competition or Best group) and its Group comp weight: the
  upgrade gives Group comp's weight to the old mode's side and a fifth of it
  to the other. Too high for kill XP: hidden.
- 8.2 Needed roles: the target group's open slots (section 9), or ticked by
  hand on the board ("Auto" goes back).
- 8.3 Loot: section 2 (whose gear: Gear for, on the board). Each player is scored as if they joined
  the target group in the role they'd fill, so the players still to come are
  the target's other open slots.
- 8.4 Group makeup (loot ignored): the dungeon's needs (Dire Maul: a rogue),
  its damage preference (physical or caster, set per dungeon on the board and
  saved; hybrids count half), its creature types (undead: priests, paladins;
  humanoid: mages, rogues for crowd control), then water, portals, summons.
- 8.5 Built-in traits cover well-known Classic dungeons only; Forever's own
  dungeons rely on the per-dungeon damage preference.
- 8.6 Kill XP filter (settings): gray trash (the middle of the dungeon's
  suggested level range: most of its mobs gray), gray bosses (its suggested
  maximum) or off. Players and groups use the same test (groups: their own
  dungeon's range); the Join footer counts hidden groups by reason.
- 8.7 Your own level decides how the rule applies:
  - 8.7.1 Too high (the mobs are gray for you): the rule is skipped
    everywhere, since you're not there for the XP.
  - 8.7.2 Too low (under the dungeon's suggested minimum): the Level weight
    counts double, and Join's level factor favours higher groups, up to the
    highest level the mobs aren't gray for. Players and groups above that
    stay hidden, since a mob gray for the group's highest member gives
    nobody XP. Join judges each group by its highest member.
  - 8.7.3 In range: as 8.6.

## 9 Target group (strip under the board)

- 9.1 Five slots: tank, healer, three damage. Each shows a tick when your group
  fills it, the role icon, the class, and how many on the board offer it.
- 9.2 Fixed points: your group's members keep their assigned role. Members
  without one get the free slots that fit them best together (a bear druid
  tanks and the shaman heals), away from roles you ticked as needed, and for
  you toward your Group Finder roles and talents. Never swapped out.
- 9.3 While Group makeup outweighs Loot, each slot also has the ideal class for the dungeon (picked as
  if the group were empty). A member who isn't it keeps the slot; the ideal
  shows faded with a red X beside them.
- 9.4 Open slots: every combination of classes is tried together for the
  best set around the group you have (Group makeup: the dungeon's needs,
  damage, creature types, utility the group lacks, how well the class plays
  the role, a second of a class 1.5 less; Loot: section 2).
- 9.5 The two costs don't share a scale (loot tiers are 25 times apart), so
  each set is ranked on each (how many sets beat it), and the set with the
  lowest weighted ranks wins. With one weight at 0 the picks are that side's
  alone. The strip's label shows the two shares.

## 10a Board window

- 10a.1 Draft Pick's icon (media/Icon.tga, drawn from docs/logo.png by
  tools/make-icon.ps1; also the TOC's IconTexture) is a round portrait over
  the top-left corner of the board and of the Weights window, like the Group
  Finder's. Tabs on top start clear of it.
- 10a.2 A cog beside Weights opens the settings.
- 10a.3 `/draft` or `/dp` with nothing after it opens the Group Finder, with
  the board beside it (turning the board on if it was off). It opens on the
  tab you last used; on another tab chat says to click Browse (clicking its
  tabs from code breaks Blizzard's tab handler). `settings`, `options` or
  `config` after it open the settings.
- 10a.4 The Weights window, top to bottom: the chart, Default weights, the
  must-haves and Default must-haves (this dungeon's ticks: none,
  or its mechanics with auto-fill on).

## 10 Board rows

- 10.1 Click a row to select it (blue), again to clear. The same listing is
  selected in Blizzard's list, and a selection made there shows on the board.

## 11 Desirability and the Proposed section

- 11.1 Each player gets a desirability, 0 to 100%: a weighted average of
  level (among the players shown), distance (in your zone), utility (what
  they bring that your group lacks: dungeon needs, water and portals,
  summons, help against its creatures, its damage preference), loot (how
  they rank on Loot's cost among the players shown) and group makeup (how
  they rank on Group makeup's). Players who don't offer a needed role (no open
  seat for any role they listed) count a tenth, with "no open seat for their
  role" in Why. The Why column gives the reasons of each side with a weight.
- 11.2 Weights: a radar chart (board, Weights), one axis per factor, each 0
  to 100%; drag a handle along its axis or scroll over it. Defaults: level
  60, distance 80, utility 40, loot 100, group makeup 20.
- 11.2.a Each axis is labelled with its share of a player's %: its weight
  over the five's total, in whole percents that always add up to 100
  (largest remainder). Pulling one out takes share from the others. The
  five can't all be 0. Fav/Block isn't a share: it's labelled with the
  points it moves a favorite or blocked player (1 per 2 of its weight).
- 11.3 Proposed, pinned at the top: your top choice for each open slot of
  the target group (solo: four; a group of three: two). The most desirable
  player offering that role, each once; tank and healer slots pick first.
  Msg next and Inv next work through them, one per click (7.1).
- 11.4 Everyone else below a line, sorted by a column header: %, Name, Lvl,
  Zone (click again to reverse). Default: % (desirability).

## 12 Form, Join and Merge tabs

- 12.1 Form: solo players for your group (sections 8 to 11). Join: only while
  you're solo. Merge: only while you're in a group. Also /draft form, join,
  merge.
- 12.2 Group rows sum up their members: level is the average (shown as the
  range), distance the share of members in your zone, the leader's zone or
  "2/3 in your zone". Sorting by Lvl uses the average.
- 12.3 Join: your roles (My role on the board, which reads and sets the Group
  Finder's own through C_LFGListRoles and follows LFG_LIST_ROLE_UPDATE; else talents, else what your
  class plays). Open seats: a tank and a healer if they have none, damage
  while there's a seat beyond those; nobody's role assigned: any. Loot: what
  their members want of your gear, plus 1.5 per member of your class. Group
  makeup: what you add to them for the dungeon. Both blend by the weights. No
  open seat for any role you play: 0% and at the bottom whatever the sort
  (only blocked groups go lower), Why starts "no healer seat". A member's role
  is the assigned one, else the only one they listed for; the game's own
  remaining-seat counts close a role too. A priest (healer) or warrior (tank)
  with no role set halves the %. Hidden: no kill XP for you in their dungeon
  (the kill XP setting).
- 12.4 Merge: their members must seat in your open slots (assigned roles in
  that role, a spare tank or healer in a damage seat if their class deals
  damage, others where their class fits best); otherwise hidden. Scored on
  both costs of adding them all to your group, blended by the weights.
- 12.6 Fill: seats still open after yours (Join) or after theirs (Merge).
  Each costs 1/(solo players offering that role + 1), counting the level-
  appropriate solo players in your search (the k-th seat of a role counts
  one fewer). fill = e^(-2 x sum); desirability x (0.25 + 0.75 x fill). Tags:
  "fills fast" (fill 0.6+), else "still needs a <scarcest role> (n looking)".
  Unknown roles count tank and healer as half open.
- 12.8 Group tooltip, under Blizzard's listing tooltip: each member's class,
  level, role, zone and match with you (half gear overlap, a quarter level
  within 8, a quarter closeness), your seat, the fill.
- 12.7 Above the line: the one best group (Join: to join; Merge: to merge
  with), with one Msg button. The tabs are Blizzard's top tabs where the client has them, else its bottom tabs on the board's bottom edge; an unusable tab is greyed but clickable (it says why).
- 12.5 Msg whispers the leader: the join template (Join) or your template.
  No Inv on group rows, no Proposed section, no target strip.

## 13 Listing and whispers

- 13.1 Listing comment: Blizzard's listing reads its comment box itself, and
  addons may not write it, so "Draft Pick comment" opens a copy box with
  "LF<n>M <dungeon>: <pick per open slot>" (class, plus the role for tank and
  healer picks; the role alone without a pick).
- 13.2 Whispers are kept while you have a listing, from anyone not in your
  group, a friend or a guildmate (GM whispers never); 30 minutes, until
  dismissed, or until they join.
- 13.3 Judgement, first match: group full; too high for kill XP (their solo
  listing's level); more than 2 levels under the dungeon's suggested minimum;
  no open seat for their roles (listing roles, else any role their class
  plays); fits (an open slot of a role they offer whose pick is their class,
  or no pick; or they're in Proposed), tagged far when their zone isn't
  yours; otherwise not the class you want.
- 13.4 Buttons (one action each): Inv for a fit; Reply for a non-fit or a
  far fit, not yet answered; Full once full, for anyone not yet told; x
  dismisses. Replies follow the Msg mode (send, or open the whisper box).
- 13.5 Optional chat filter: whispers judged not a fit stay out of the chat
  window while listed (panel only). Nothing is sent.

## 14 Distance

- 14.1 From the searched dungeon's entrance zone (the first searched dungeon
  Draft Pick knows), else from your zone. Closeness: 1 same zone or inside
  the dungeon, 0.6 a neighbouring zone, 0.25 same continent or an unknown
  zone, 0 the other continent. English zone names.
- 14.2 Used by the desirability distance factor, "close" (Zone column colour,
  footer counts, Blizzard row zone colour), group rows (members' average),
  and whispers ("far" under 0.6; the reply names the dungeon and its zone).
- 14.3 Summons: with a warlock in your group (you included), a per-character
  checkbox makes everyone count as close.

## 15 Dungeon selector

- 15.1 A board dropdown (every tab, per character): All dungeons, or one of
  the dungeons listed in the current results, with how many listings include
  it. Saved; ignored while that dungeon isn't in the results.
- 15.2 Picked: only listings that include it are read (Form, Join, Merge,
  and the role supply behind fill), and ranking treats it as the only
  searched dungeon: kill XP, level, distance from its entrance, traits,
  {dungeon} in templates. The footer counts the listings left out.
- 15.3 "Only listed for just this one" (per character, shown with a pick):
  also leave out listings for several dungeons.
- 15.3.a "Only dungeons for my level" (account-wide, on by default; the main
  settings page): the dropdown leaves out dungeons whose
  last boss (Dungeon Journal, else the suggested top level) is gray for you
  and ones you're more than 2 levels under. The picked one always stays;
  listings for the others still show under All dungeons.
- 15.4 Whispers from a player whose listing is for other dungeons only are
  judged "listed for other dungeons"; the reply: "We're only doing
  {dungeon} right now."

## 16 Feature flags (Advanced settings)

- 16.1 New features ship behind a flag: a toggle on the Advanced settings
  page (`/draft advanced`), account-wide, off by default. While a flag is off
  its feature does nothing: no frames, scans, messages or ranking changes,
  and its commands say where to turn it on.
- 16.2 Flags: Favorites and block lists (17), Auto Need (18.13), Look only
  (21.4) and Must-haves (20). Instance goals (18) are on for everyone since 1.5.0. Full features since 1.2.0, no longer labelled beta; they
  stay advanced: on this page, off until turned on.
- 16.3 Settings pages under Draft Pick, in this order: Goals, Favorites and blocks,
  Advanced.

## 17 Favorites and block lists (flag: Favorites and block lists)

- 17.1 Account-wide lists of favorite and blocked characters (Name-Realm)
  and favorite and blocked guilds, kept in `DraftPickDB.blocks`, never sent.
  Blizzard's ignore list counts as blocked. A character or a guild is never
  both a favorite and blocked: adding one takes the other off.
  - 17.1.a Precedence (the user's order): when entries disagree about a
    player, the first that applies wins: a blocked character (or the ignore
    list) > a favorite character > a blocked guild > a favorite guild. A
    group goes by the highest-ranked entry among its members, so a favorite
    player outranks another member's blocked guild; its tooltip lists every
    listed member, the deciding one first.
- 17.2 Guilds: Group Finder results give no guild, so Draft Pick remembers
  each player's guild when it sees them as a unit (target, mouseover, group,
  nameplates) or in `/who`; a guild entry catches a player once seen.
- 17.3 The player behind several characters can't be blocked: addons get a
  character's Battle.net account only for your own Battle.net friends.
- 17.4 How each shows on the board (Form, Join, Merge): a dropdown each,
  kept in `DraftPickDB.listModes`.
  - 17.4.a Blocked players, and groups with a blocked member: Hide them;
    Bump down (desirability minus the Fav/Block weight / 2, proposed like
    anyone); Bottom of the list (the default: last whatever the sort, never
    proposed or the best group, Msg and Inv off); Warn in the tooltip only
    (ranked like anyone).
  - 17.4.b Favorites, and groups with one: Show only favorites; Bump up (the
    default: plus the weight / 2, and favorites win ties); Top of the list
    (first whatever the sort, so proposed first); Mark in the tooltip only.
  - 17.4.c Except in the tooltip-only modes: a red row with "BLOCKED (why)"
    first in Why, or a gold star and tint with "FAVORITE" ("FAVORITE (guild
    X)" for a favorite guild's member); Blizzard's Group
    Finder rows say "Blocked: name (why)", or put a star before the zone
    ("Favorite: name" for a group). In every mode, the row's tooltip on the
    board and in the Group Finder has a line saying so. The footer counts
    blocked players hidden, bumped or at the bottom, and others hidden by
    Show only favorites.
  - 17.4.d The Fav/Block weight (default 30%: 15 points) is a fifth axis on
    the Weights radar while either list is set to Bump.
- 17.5 A favorite in your group (a favorite guild's member too, unless an
  entry above it says otherwise) counts like a friend for gear. Whispers from
  a blocked player, in every mode: reason "blocked", no Inv, no Reply. A
  blocked player in your group: a red chat warning, once per session.
- 17.6 Managing: the board's Fav/Block tab (beside Goals) and the Favorites
  and blocks settings page show the four lists side by side (favorite
  players, favorite guilds, blocked players, blocked guilds), each entry with
  an X and its whole name and guild on hover, a dropdown above each pair and
  a box to add a player or a guild; the right-click menu on board and whisper
  rows (Favorite or Unfavorite, Block or Unblock the player, and the same for
  their guild once known); the commands.
- 17.7 End of a run: while you're in a dungeon or raid with a group, Draft
  Pick notes its members (name, class, level, role, when they joined or left;
  not friends or guildmates). When the group splits up, a window lists them,
  players who left early too, each with radio buttons Favorite, No change (the
  default) and Block, saved on click (No change puts them back as they were).
  The buttons change the player's own entry only; the name shows where they
  stood before, guild entries included ("favorite guild X").
  It stays until closed, over a reload or a logout; a reload with the group
  not loaded yet waits 10 seconds before asking. Nothing is noted or asked
  while the flag is off.
- 17.8 Each player's line reads other addons only, no combat data of its own.
  Details! (its fights since the run began, in the run's instances): place
  among the damage dealers by DPS over the fights they were in, healing or
  damage taken by role, deaths, "last one standing" on a killed boss where
  everyone else in the fight died, "left early" when someone joined after
  they left or the group fought on; the run's bosses, wipes and deaths.
  NovaInstanceTracker: minutes inside. Roles: as assigned, else healer if
  they healed more than they hit, tank if they took the most damage. Body
  pulls and similar fumbles aren't recorded by either addon.

## 17b Right-click menu

A board or whisper panel row's right-click menu (RowMenu.lua), always on: Whisper (the game's
own whisper box, nothing sent), Invite (not for groups), Send message (the template, or the
whisper panel's tailored reply), then the favorites and block entries when that feature is on.
Blizzard's own Group Browser rows keep Blizzard's menu.

## 18 Instance goals and wishlists

- 18.0 From 1.6.0 there is no goals editor (GoalSources.lua, GoalsPage.lua).
  Goals come from Goal Getter, else Draft Pick's legacy goals, or from Forever
  Leveling BiS when picked. The legacy goals are automatic; what 1.5.x saved
  (picks, modes, specs, upgrade source) is still read, can't be changed, and
  is never deleted, so Goal Getter can import it. One settings page,
  Wishlists and goals, has one dropdown: the source. The list of loot addons
  read is Goal Getter's page. The Goals tab says
  which source is in use and what to do. Without Goal Getter, a popup
  (GoalNotice.lua) says once per state (not installed, off, too old) that
  goals have moved there; a fresh install reads it in the Welcome popup.
- 18.1 Per character and dungeon: XP, Quests and Loot (a checklist). Saved
  in `DraftPickCharDB.goals` only where they differ from the defaults;
  choices "for this session" end at the next login.
- 18.2 Data, read at run time and never copied: loot, boss levels and quests
  from DungeonJournal (ForeverDungeonJournal). Without it: the drops Draft
  Pick has seen there (bind on pickup, green or better, and recipes) and the
  Group Finder's level range.
- 18.3 Default loot ticks, the first match wins: still loading; you have or
  had it (gear and recipes seen in your bags, on you or in your bank, kept
  for good); you passed on it; a recipe (your profession, not yet known); a
  class item; an upgrade (Forever Leveling BiS for any spec line, now or
  later, or Pawn; without them, your class's fit and a higher item level
  than you wear there); a set piece or a Use: effect your class can use;
  else not an upgrade.
- 18.4 XP unticks itself once every boss is 3 or more levels below you;
  Quests once none of its quests for your faction, class and level is left.
- 18.5 Which dungeon: the one you're in; else, in a group, your group's
  listing when it's for one dungeon; else the one dungeon picked or searched.
  "Only dungeons for my level" (on by default) leaves
  out of the Group goals window's list dungeons whose last boss (else top level) is gray for you
  and ones you're more than 2 levels under; one with no known range stays.
- 18.6 Sharing: in a group, over the addon channel (party or raid), when
  goals change, someone joins or a member asks; at most once per 2 seconds.
  Outside the group: selecting a row sends that one player one request (at
  most once per player and dungeon in 5 minutes). Their Draft Pick answers
  only with "Answer goal requests from players outside my group" on (off by
  default), once per 30 seconds per asker, never to a blocked player; a
  leader passes on members' goals only when they allow it too. Answers count
  only within 2 minutes of the request and are kept 15 minutes.
- 18.7 Competition (2) in the goal dungeon: both lists known, 1.5 per item
  both want (class items double), at most 4; only yours known, how well
  their class fits the items you want, times 1.5, at most 4. A second of a
  class then adds nothing more (2.5). The target group's picks are worked out
  again whenever goals change.
- 18.8 Kill XP (8.7): with no XP goal in the group (yours and each member's
  that's known; a member whose goals aren't known counts as wanting XP),
  nobody is hidden for kill XP.
- 18.9 Showing: each member's goals under their line in a group's tooltip,
  the row tooltip, a "who still wants what" frame inside the dungeon
  (movable; its X hides it for that dungeon; `/draft wants`), and "wanted
  by" on item tooltips.
- 18.10 Not built: quest drops as gentle competition (BACKLOG 20.2.f); no
  data says which quest items drop for one player only.

- 18.14 Specs (Spec.lua, per character): main spec auto (active talents, the
  tree with the most points) or picked; off spec auto (the inactive talents
  with dual spec, else all other specs), all, none or picked. Each source is
  asked for those specs; when it can't judge your main spec, the list says so.
- 18.11 Wishlist tiers (1.5.0; replaces the ticks of 18.3): MS BiS, MS
  upgrade, OS BiS, OS upgrade, Don't care, Have/had it, Can't equip. They weigh 1, 0.75,
  0.15 and 0.1 in the competition (18.7). BiS is the source's best item for a
  slot among dungeon drops for your level. Each dungeon is automatic (BiS and
  upgrades, or BiS only) or manual; an edit makes it manual.
- 18.12, 18.13 Removed in 1.6.0: the roll window, banner, Congratulate and auto
  rolls. Rolls are Goal Getter's; the TOC says `## X-Roll-Window: none`.

## 19 Demo mode (`/draft demo`)

- 19.1 For screenshots with no real player's name: the Form, Join and Merge
  boards show 14 made-up players and 4 made-up groups, levels and zones
  around yours (one too high for kill XP), ranked by the real rules.
- 19.2 Made-up Fav/Block lists (two favorites, a favorite guild, a blocked
  player and guild), so the tab and the board's marks show too.
- 19.3 Nothing goes out: Inv and Msg print that it's a demo player, and
  selecting a row sends no goals request. Off at every login; not saved.
- 19.4 Not covered: the end-of-run prompt, the whisper panel and Blizzard's
  own list stay real.

## 20 Must-haves (flag: Must-haves)

- 20.1 Under the Weights radar: Water, Portals, Curse removal, Poison cure,
  Disease cure, Magic dispel, Summons, Lockpicking. Ticks are saved per
  dungeon (the board's searched dungeon; none picked: one shared set).
- 20.2 Who covers each: a class from the level it learns the spell (water:
  mage 4; portals: mage 40; curse: mage 18, druid 24; poison: paladin 8,
  druid 14, shaman 16; disease: paladin 8, priest 14, shaman 22; magic:
  priest 18, paladin 42; summons: warlock 20; lockpicking: rogue 16). You
  also cover one with an item in your bags (anti-venoms, Elixir of Poison
  Resistance, Jungle Remedy, Purification and Restorative Potions, skeleton
  keys). Item IDs and levels to check in game (TESTING 2.31.4).
- 20.3 Covered by you, an item of yours or a group member: the box is grayed
  out, its tooltip says who. A grayed must-have counts as met.
- 20.4 Missing: a player (Form) or group (Join, Merge) who'd leave a ticked
  must-have uncovered: with them, the seats still open can't hold enough
  players to cover the rest (the fewest classes that would). Their % drops
  to 0 and the Why column says "no disease cure"; or, with "Hide who'd leave
  one uncovered", they're hidden and the footer counts them.
- 20.5 The target group's search keeps to sets of classes that cover every
  must-have, when any set does.
- 20.6 Advanced page, under the flag: the penalty (0 to 100% off their %,
  default 100%: to 0%), and auto-fill: a dungeon you haven't set yet starts
  with its mechanics (Ruins of Lordaeron, Stratholme, Razorfen Downs:
  disease; Scholomance: disease, curse; Maraudon: poison; Dire Maul:
  lockpicking). Your own ticks for a dungeon replace its mechanics.

## 21 Draft Pick listings

- 21.1 Beside the Group Finder's listings on Form and Join, never instead:
  DP or Bz marks each row, and a player in both shows once. Not on Merge (a
  Draft Pick listing doesn't say who the other members are).
- 21.2 You're listed while all hold: solo or leading a group with a seat
  left, the board on Form or Join with one dungeon that suits your level, not
  in an instance. It ends 2 minutes after the board closes.
- 21.3 Sent: level, class, roles, dungeon, group size and open seats (the
  game adds the name). Never the wishlist. Nothing before the one-time notice
  is closed.
- 21.4 Listed (default), Blizzard only, or Look only (flag; ends at logout).
- 21.5 A hidden channel. A message on opening, on a change (10 seconds apart
  at least) and once a minute. If the server refuses: wait 15 minutes, then
  30, then stop until the next login.

## 22. Listen to other group addons (1.7.0, planned)

Some group addons share their users' listings with each other over a hidden
chat channel. Draft Pick can join such a channel and show those listings on the
board. The player doesn't need the other addon.

- 22.1 Settings: a "Listen to" checklist, one tick per addon, all on at first
  (the user, 2026-12-30). Nothing is joined before the one-time notice is
  closed, or while the board is set to Blizzard only.
  Each line says whether that addon is installed, and what listening costs: one
  of the player's few chat channels.
- 22.2 Rows carry a mark of their own beside DP and Bz. A player seen in more
  than one place shows once, Blizzard's listing first.
- 22.3 Listen only. Draft Pick never sends on another addon's channel, never
  answers its requests and never poses as its user.
- 22.4 All the time while ticked, not only while the board is open: Ultimate
  Grouper sends a group once, when it's made or changed, and doesn't repeat it.
  Heard groups are kept in memory for 15 minutes, never saved, passed on, or
  used outside the board.
- 22.5 Never: channels with a password, messages made unreadable on purpose, or
  private whispers.
- 22.6 Everything heard is untrusted: checked for shape, length and range, and
  dropped when it doesn't fit. A format we don't know turns that source off
  quietly.
- 22.7 Our own parser for each format, written from how the messages look. No
  code copied, whatever the license.
- 22.8 If the server refuses a channel, that source stops, as in 21.5.
- 22.9 Addons with all rights reserved: a license doesn't forbid listening, but
  nothing is built until the author agrees. The page names them, with a +1
  integration button that shows the addon's page link to copy.
- 22.10 Every addon we listen to, and every one that shows our listings, is
  named and linked on Draft Pick's page (README.md, also the CurseForge
  description) and on the Listen to page (the user, 2026-12-30; Nokkan's author
  asked for it). `tools/check-partners.js` checks the first part.

What each addon does, from its public page, or its published files where noted
(2026-12-30):

| Addon | Shares over | License | Can we listen? |
|---|---|---|---|
| Ultimate Grouper | hidden channel (files read) | MIT | Yes, built first |
| Dungeon Mates | hidden channel (files read) | MIT | Later: it never sends a player's class, which our ranking needs |
| ReLayer | hidden channel (files read) | MIT | No: it passes on public chat lines, not group listings |
| BayzUI Group Finder | hidden channel (files read) | GPL v3 | No: it shares quest and item data, not groups |
| ForeverForge LFG Bulletin Board | plain chat posts over its core addon's whispers; a hidden channel only without the core (files read) | All rights reserved | Ask the author; needs a hand-off from their side |
| Nokkan's Group Finder | hidden channel, every 2 minutes, with class, level and roles (files read) | All rights reserved | Yes: its author agreed on 2026-12-30 and asked to be named in Draft Pick's listing. Built: its players' own listings, and the Group Finder listings they pass on (kept under the leader's name, never over the leader's own word). What it passes on from chat isn't read: those players use neither addon |
| Dicebound Sync | hidden channel, every 2 minutes, with activity ids, class, level and roles; has a public API (files read) | All rights reserved on its page, MIT in its .toc | Yes: its author agreed on 2026-12-30. Built. Its rows are Group Finder listings passed on; with the addon installed, what it already heard is read through its API |
| PartyFill | its own network, route not stated | All rights reserved | Check, then ask |
| OpenGroup | private whispers (source read) | MIT | No: only its users get them |
| PartyLens | guild, group and whispers (source read) | MIT on GitHub, all rights reserved on CurseForge | No, the same |
| ZENIAL Community | a Battle.net lounge | All rights reserved | No |
| Guild boards (Herold, Brazug, RUIN Finder, GuildHelper) | the guild | varies | No: private to the guild |

Most other group addons only show Blizzard's Group Finder or public chat, so
there's nothing of theirs to hear.

## 23 The Group Finder window (2.0.0, in progress)

Draft Pick opens in place of Blizzard's Group Finder and does everything it
does. Blizzard's search and listing service stays underneath, so players
without Draft Pick see your listing as before, and you see theirs. (The user,
2026-12-30: on by default, feature-complete at launch, better than the game's.)

- 23.1 An option, on by default: your Group Finder key (I) and the minimap
  button open Draft Pick. Off: both open Blizzard's window, with the board
  beside it as in 1.x.
- 23.2 Escape hatch, whatever the settings: a button that opens Blizzard's own
  window, one there that comes back, and a slash command in case ours breaks.
- 23.3 One window, and it is Blizzard's: the board fills the game's own Group
  Finder window instead of opening another (the user, 2026-12-31: Draft Pick's
  own look, and other addons' tabs must attach to it). Blizzard's pages stay
  shown underneath, see-through. So tabs and panels other addons attach to that
  window sit on ours, the key, Escape and the minimap button work as the game
  made them, in a fight too, and nothing needs intercepting. Blizzard's side
  tabs open our List tab, the ranking and our Who tab.
  The board grows a List tab on its strip and a bar along the bottom, on every
  tab: category, Search, your listing, List or Update, Unlist, Blizzard's.
- 23.4 One click, one action, as everywhere: a click searches, or lists, or
  updates, or unlists. The game itself allows these calls only from a click or
  a key press. (After you list, Blizzard's own hidden window searches again by
  itself, as it always has.)
- 23.5 Never written over: Blizzard's functions, its frames' fields and key
  bindings. The takeover only sets sizes, places and see-through, and reads
  clicks; writing its fields would taint how it reads the listings.
- 23.6 The comment box is Blizzard's, shown inside our window: the game doesn't
  let an addon write in it. It goes back whenever Blizzard's window opens.
- 23.7 Only the group's leader can list; others see the listing, not the
  controls. The game's own popups (too many players, listing timed out) stay.

What the game's window does, and where it goes:

| Blizzard's window | Draft Pick 2.0 |
|---|---|
| Browse: category, activities, all level ranges | one search row on top, every category; your last search is kept |
| Browse: solo players and groups in one list | Form and Join or Merge, ranked; other categories get the same rows without dungeon scoring |
| Row tooltip, invite, message, report a group or an advertisement, delist | the row's buttons and right-click menu |
| List: categories, activities, comment, new player friendly, voice chat, playstyle where the game has it | List tab, starting from the dungeons you searched |
| List: your roles, your group role, role check | List tab; your roles are the ones the board already shows |
| List: post, update, unlist, edit | one List or Update button and one Unlist button, on every tab |
| Who list: search, filters (class, race, zone), sort, invite | Who tab: the board's rows, class, race and zone dropdowns, sorted by clicking a header; your favorites and blocks are marked; Msg only opens the whisper box |
| Minimap button: open, your listing's tooltip, edit and unlist menu | the same, opening Draft Pick |

Better than the game's (to settle with the user as each is built):

- 23.8 Listing what you searched for takes one click: no second pick of the
  same dungeons.
- 23.9 Pressing the key opens the window on your last search and dungeon.
- 23.10 Your listing, its age and Unlist stay in view while you browse.

Order of work: BACKLOG 23. Dev builds only until it's complete. It is also the
trial: the documentation marks search, list and update as restricted without
saying to what, so the bar's answers show whether the game takes them from our
buttons. If it refuses them, the plan stops there.
