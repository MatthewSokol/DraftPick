# Backlog

Units of work, in order. Each becomes one candidate version. See `DESIGN.md`.
Open items carry a priority (P0 to P5, the user's scale). Finished items are under Done. 11 and 20 are
built; their P5 is for what is left (11.1, the player behind a character; 20.2.f, quest drops).

## Done

- 1 Skeleton: TOC, settings panel, `/draft` commands, logging dropdown
- 2 Read solo players from the Group Finder: class, level, zone
- 3 Sort same zone first, then highest level; hide gray-XP players
- 3.1 Location tiers: same continent, within X minutes (travel-time table), meeting point
- 4 Per-character class priority (A > B > C) and least-competition default
- 5 Utility toggles: water, portals, summons
- 6 Friends and guildmates weighting
- 7 Settings remembered per group roster
- 8 Profiles: built-in loot profiles, then dungeon profiles (Dire Maul first)
- 9 CurseForge listing, screenshots with names hidden, first Beta
- 18 Listing comment: done as a copy box (addons can't write the comment).
- 22 Weights instead of modes: done (Loot and Group makeup weights; DESIGN 8,
  9.5). Asked for during the polish series, so it ships with the next Beta.
  - 22.1 Drop the Least competition / Best group mode. Its two scores
    become two radar weights beside Level, Distance and Utility, replacing
    Group comp: Loot (least competition with you, friends and guild; the
    tier order of whose gear counts stays inside it) and Group makeup
    (needs, damage type, utility, no duplicate classes).
  - 22.2 The target group's picks (strip, Proposed slots): the two raw
    scores don't share a scale (loot tiers are 25 times apart), so rank
    each, weight the ranks and search on that.
  - 22.3 Join and Merge move over the same way. "Gear for" and the Why
    column stay; Why shows both kinds of reasons.
  - 22.4 Saved settings: Mode goes away; the migration sets the weights
    from it (Least competition: Loot 100, Group makeup 20; Best group the
    reverse).
  - 22.5 Size: about 150 to 250 lines, two or three stacked PRs.

## Fixes

- 27 P1 Instance goals: C stack overflow on entering a goal dungeon (1.4.1;
  the item tooltip hook answered hidden scans and re-entered itself). Fixed
  on fix/tooltip-reentry; waits for the in-game test, then a patch Beta.
- 28 P3 LagLens integration (its API.md; a patch after 27 ships): OptionalDeps
  LagLens; Count and Time only in the item tooltip post-call and the item scans;
  the ranking board and goal state through Provide (read only at a snapshot or
  /laglens api). Guard every call; no names in keys or values.

## Nice to have (not needed for the first release)

- 10 P3 Seen history: a selected row shows where and when you've seen that
  player, and the dungeons you ran with them (recorded locally, never logged).
- 11 P5 No-fly list: mark players you won't group with; the mark shows on their
  row without selecting it (Blizzard's ignore list counts too). Built as
  Favorites and block lists (characters and guilds, four ways each to show
  on the board, and a question when a group splits up) behind the Advanced
  flag (DESIGN 17);
  11.1's player behind the characters stays out (11.2.c).
  - 11.1 P5 Block a character, a whole guild, or (ideally) the player behind them
    (their Battle.net account, so their alts too).
  - 11.2 Feasibility notes (from Blizzard's UI code and API, not yet tried
    in game):
    - 11.2.a Characters: feasible. Store name-realm and GUID; match search
      results, whisperers and party members. Blizzard's ignore list
      (`C_FriendList.IsIgnored`) can count too.
    - 11.2.b Guilds: partly. Group Finder results don't give a player's guild;
      `GetGuildInfo(unit)` needs a unit (target, mouseover, party member). So
      Draft Pick can learn a character's guild when you meet them that way
      and keep GUID-to-guild in its saved data; an unseen character of a
      blocked guild isn't caught until then. Guild block: add the guild name
      from a seen member, or type it.
    - 11.2.c The player behind a character (Real ID / BattleTag): not
      feasible for strangers. The game only tells addons a character's
      Battle.net account for your own Battle.net friends
      (`C_BattleNet.GetGameAccountInfoByGUID` returns nothing otherwise), so
      alts can't be linked to one player. Workaround: block alts by hand and
      note them as one entry ("same player as ..."), or block a Battle.net
      friend's account in Blizzard's own friends list.
    - 11.2.d Never shared: block lists stay in your saved variables; Draft
      Pick doesn't send them to anyone.
- 12 P3 Hybrid damage dealers' spec: read the listing comment (feral, cat,
  boomkin, enhancement, elemental, shadow) or inspect when nearby, instead of
  half melee and half caster; same for friends' talents.
- 13 P4 Least competition and weak role picks: decide whether a class that plays
  a role poorly (a paladin tank) should lose to a better one (a warrior) when
  the gear difference is small. Today role fit only breaks gear ties.
- 14 P4 Target strip: when the best class for a slot has nobody listed, also show
  the best class that is listed.
- 15 P4 Best group duplicates that pay off (two mages for area pulls): a dungeon
  or profile trait that lifts the variety rule.
- 16 P4 Gear model: class-only items (tier sets, class quest rewards) between two
  of a class in different specs; spell versus melee daggers and maces in
  detail; weights per expansion.
- 17 P4 Joining and merging: done (Join and Merge tabs). Next: a merge template
  of its own, friends and guildmates in a listed group.
- 19 P4 Whisper triage: done (whisper panel). Next: Inv for a whisperer who fits
  but isn't listed relies on their class alone; maybe ask their level.
- 20 P5 Instance goals, per character (built behind the Advanced flag, DESIGN 18;
  the user's notes, verbatim, then an interpretation).
  - 20.0 Built: 20.2.a to 20.2.e, 20.4 and 20.5. Not built: 20.2.f, since no
    data says which quest items drop for one player only. 20.3 answered:
    goals pass by addon message, always in the group and outside it only on
    request to players who opt in; loot, boss levels and quests come from
    DungeonJournal (ForeverDungeonJournal) at run time, gear ratings from
    Forever Leveling BiS or Pawn.
  - 20.1 The user's words:

    > For the backlog, instance goals, per character. This warrants it's own settings section or tab in the UI. By default every dungeon is: "XP, Quests, and Loot". Once the dungeon is entirely green or gray, that dungeon automatically drops XP. Once the quests are all done there (optional dungeon quest integration?), drop Quests. And for loot, it should be checkboxes of every unique green/blue/purple/recipe item tied to the dungeon (not world drops). The default value for all the checkboxes is every item any of the bis calculators you have installed suggest as good (not necessarily bis) for any spec of your class + any class specific items + equipable novelty items (e.g. the axe that lets you skin a humanoid or the snake-druid set in WC) + any recipes matching your professions...UNLESS the item is/has been observed in your inventory (so you have it) or the recipe is already in your professions list. Additionally if you are observed passing on it, it should auto uncheck. Users can edit the list at any time and can make edits that persist only for the session or permanently (So a save and save for this session only).
    >
    > NOTE for default bis(ish) item selection. It doesn't need to be a perfect flawless starting list or worry if you're over/under that particular item. it just needs to be reasonable
    >
    > Still on that same backlog item...why do we care about goals? well it can help to be more flexible about "no competition". For example, I only want a class restricted item, and am a Mage. Normally, I would count a warlock as competition, but not now; now i should be even more strict about not doubling up on my own class. We can take this 1 step further and "OR" together the whole parties goal list to make a "party goals" collection, if they are also using draft pick. Additionally, we can check our goals against potential party members goals (if they use draftpick and if they set the option to on) for level of competition. Along the sense of "goals" as well we can gently consider competition from drop/loot quests. Gently because most dungeons give enough drops for all 5 characters to complete the drop. If possible that should only be considered for dungeons/quests known NOT to behave this way.
    >
    > That's a really long way of saying "especially at 60, we will run the same dungeon multiple times. and we will have differing and diminishing goals. for the sake of optimizing group structure, it's great if we can open the party up to more people by considering the narrowed competition field"

  - 20.2 Interpretation:
    - 20.2.a Each character has goals per dungeon: XP, Quests, Loot (all on by
      default), edited in a Goals tab or settings section.
    - 20.2.b XP drops itself when every mob there is green or gray for you
      (the gray-level rule Draft Pick already uses, plus the green one).
      Quests drop when the dungeon's quests are done (a quest list per
      dungeon; maybe a quest addon's data).
    - 20.2.c Loot is a checklist of the dungeon's own drops (green, blue,
      purple, recipes; no world drops). Ticked by default: items a BiS or
      gear-scoring addon you have installed rates well for any spec of your
      class ("reasonable", not perfect), class-only items, usable novelty
      items, and recipes for your professions. Unticked: items seen in your
      bags (ever), recipes you know, and items you've been seen passing on.
      Edits can be saved, or kept for this session only.
    - 20.2.d Goals narrow competition: competition counts only for the
      items you still want. A mage after one mage-only item doesn't compete
      with a warlock, but a second mage counts double.
    - 20.2.e The group's goals are the union of every member's that runs
      Draft Pick. A candidate who runs Draft Pick and opts in to share goals
      is scored against them directly.
    - 20.2.f Quest drops count as competition only gently, and only for
      quests known not to drop for everyone.
    - 20.2.g Why: at 60 you rerun the same dungeons with narrower goals each
      time, so fewer players compete and more can join.
  - 20.4 Showing goals (user, later note): where a group's members share
    their goals, show them in the group tooltip (the party preview, beside
    each member's match %) and during the instance (a small list of who
    still wants what).
  - 20.5 The gray mob rule follows XP goals (user, verbatim): "when XP is no
    longer a goal, ignore the gray mob rule". Today the rule is skipped only
    when your own level is too high for the dungeon (DESIGN 8.7); with goals,
    dropping XP as a goal (yours, or 20.2.b's automatic drop) would skip it
    too, and a group's members without XP as a goal wouldn't hide it.
  - 20.3 Open questions: how goals pass between Draft Pick users (an addon
    message in the group, opt-in, never shared outside it); where dungeon
    loot and quest lists come from (bundled data per expansion, or another
    addon's); which BiS or gear-scoring addons to read.
- 21 P2 Goals blurb in whispers: next once instance goals (20) ships (the
  user's words, verbatim, then an interpretation).
  - 21.1 The user's words:

    > Implement as soon as the goals feature is released. Add option to add a blurb to say something like: "If you use Draft Pick, you can click [this link] to share your goals and see our % match" (shares both ways letting both parties see their own, different match % based on their rules)

  - 21.2 Interpretation:
    - 21.2.a An option, off by default, adds one short line to the whisper
      Draft Pick writes for Msg: "If you use Draft Pick, click [Draft Pick:
      compare goals] to see our match." It rides on that one whisper (one
      click, one whisper; no extra messages). Players without Draft Pick
      see plain text.
    - 21.2.b The receiving Draft Pick makes the bracketed text clickable
      with a chat filter: the server may strip custom links from whispers,
      so the text goes out plain.
    - 21.2.c One click there sends one addon message with the clicker's
      goals for that dungeon and asks for the sender's (GoalsComm, DESIGN
      18). The sender's Draft Pick answers once, since adding the blurb is
      their opt-in to share with that player.
    - 21.2.d Each side scores the other with its own rules (its goals,
      weights and comp), so the two match % differ; each shows on that
      player's row and tooltip.
    - 21.2.e To confirm before building: that the blurb's line and the
      automatic answer sit within the game's terms of use (CLAUDE.md: unclear
      features wait for the user), and the line's exact wording.
- 24 P3 Must-haves: done behind a flag (DESIGN 20). Next: more of Forever's own
  dungeons in the mechanics list (which need what), and checking the item
  IDs and spell levels in game.
- 25 P3 Msg template: {reason} instead of {class} in the default. The new
  default reads like "Hi {name}! We're heading to {dungeon} and {reason}.
  Want an invite?", where {reason} is the one standout that made them the
  pick. This touches the same message as 21 (the goals blurb); two changes
  to it are fine.
  - 25.1 What they get: they'd be the only one of their class or archetype
    (only plate wearer, only caster, only one who can use the cloth or
    leather that drops). Said as a fact ("you'd be our only caster"), not
    as a loot promise; a loot claim follows 25.3.
  - 25.2 What they bring: something the group has none of: a role ("we need
    a tank"), a cure or dispel ("we need a decurser"), lockpicking, portals,
    summons, water, a must-have (DESIGN 20) only they cover.
  - 25.3 Never distance or level ("you're close" isn't a reason). Those
    still rank them; they just aren't said. Don't make it about gear by
    default either. A gear reason ("nobody here needs your loot") is
    allowed only when both hold:
    - 25.3.a The group's goal lists confirm it: every member's goals were
      read (item 21's addon messages) and none wants what this player
      would; a member without Draft Pick, or goals not shared, means no.
    - 25.3.b You approve that whisper: it's shown to you with the gear
      reason and sent only on your click (one click, one whisper);
      otherwise the next reason, or the bare slot, is used.
  - 25.4 Nothing unique: fall back to the bare slot: "need a DPS", "need a
    healer", "need an OT".
  - 25.5 Pick one reason, what they bring first when it covers a missing
    role or must-have, else what they get; keep it short enough for one
    whisper. {class} still works in custom templates.
  - 25.6 Saved templates: only players still on the old default move to the
    new one; a template someone wrote stays as it is.
  - 25.7 Built first, by the user's rules: {need} in the default (Need.lua),
    the only one of their class, else role, else kind of damage. Left: 25.2's
    extras (a cure, lockpicking...) and 25.3's gear reasons.
- 26 P3 Gaps against other Group Finder addons (from their CurseForge pages,
  2026-12-13; none tried in game). Mainly LFG Forever (Artefius, the most
  downloaded); also LFGForever (Pinta365) and LFG – How It Should Be.
  - 26.1 P4 Other languages: Blizzard's search only returns your game's
    language; LFG Forever finds groups and players in others. Check first
    whether Forever's API lets an addon search other languages.
  - 26.2 P4 Translations: Draft Pick is English only; LFG Forever has nine
    language packs. Needs every chat line and label routed through one
    strings table first.
  - 26.3 P3 Hard filters: show only a class, a level range or a playstyle,
    next to the ranking (Draft Pick only hides for kill XP, must-haves and
    blocks). Playstyle needs Forever's listing field.
  - 26.4 P3 Friends and guildmates first in the list: item 6 counts them for
    gear only; add a "friends and guild first" choice like favorites'.
  - 26.5 P3 Display, as LFGForever does it: the listing comment on the row,
    real zone names instead of "12 activities" coloured by your level,
    and class icons and level colours in the Who list.
  - 26.6 P5 Gamepad support (LFG – How It Should Be, in beta there).
  - 26.7 P5 Raids (LFG Forever's raid planner: loot rules, raid placement, role
    assignment, templates): out of scope until Draft Pick covers raids.
    Its automatic replies stay out for good: nothing invites or whispers
    on its own (CLAUDE.md).
- 29 P3 Listing audit (CurseForge SEO, 2026-12-21: 61 downloads, not in the
  top 20 for "group finder"). CurseForge changes go through the approval
  checklist; the TOC and docs changes ride a patch.
  - 29.1 P3 Name "Draft Pick: LFG Group Finder Sorter" (slug stays draft-pick)
    and the same ## Title.
  - 29.2 P3 Summary and ## Notes: "Sorts solo players in the Group Finder
    (LFG) by distance, class and level, so your leveling group fills fast."
  - 29.4 P3 The "different" section: the best 6 of its 8 bullets.
  - 29.5 P3 TOC ## Category "Quests" (a Blizzard name) instead of "Quests &
    Leveling". Ask first: "Quests & Leveling" was set on purpose in 1.4.1.
  - 29.6 P3 A "More by ViperXpyro" footer.
  - 29.7 P4 Wago and WoWInterface listings.
- 30 P2 Wishlists per dungeon (built for 1.5.0, not yet played; approved by the user 2026-12-28; builds on 20).
  - 30.1 Decided: each dungeon is auto BiS + upgrades, auto BiS only, or
    manual, with a global default. Any edit switches it to manual; a manual
    dungeon gets "Refresh with BiS" and "Refresh with BiS + upgrades".
  - 30.2 Decided: a choice of BiS/upgrade source, as in Bargain Basement.
  - 30.3 Decided: six tiers per item: MS BiS, MS upgrade, OS BiS, OS upgrade,
    don't care, can't equip. OS counts only as a very soft loot conflict.
    Off specs: every other spec of the class until a second one is chosen.
  - 30.4 Decided: shown when you list, not on entering the dungeon.
  - 30.5 To settle: what counts as BiS (Forever Leveling BiS's API gives gains,
    not a BiS flag); where recipes, class and Use: items fit; the default.
- 31 P2 Drop window (built for 1.5.0, not yet played; approved 2026-12-28; after 30).
  - 31.1 Decided: a prominent notice, dismissed on its own, when an item on
    your wishlist or a group member's drops.
  - 31.2 Decided: for your own, a better roll window by default: "on your
    wishlist as <tier>" with Need, Greed and Pass.
  - 31.3 Decided: an advanced option rolls by itself, only on items you could
    still trade after a mistake. An option shares the reason ("MS BiS") with
    the group's Draft Picks, as Smart Quest does.
  - 31.4 Decided: when someone wins a wishlist item, ask "Congratulate?" (party
    or whisper) instead of sending by itself; perhaps only for non-friends.
  - 31.5 To check in game: whether RollOnLoot works without a click, when
    CONFIRM_LOOT_ROLL shows, whether party chat from an addon is allowed, and
    whether a drop's trade window can be known before you win it.
- 32 P2 Draft Pick listings (built for 1.5.0, not yet played; approved 2026-12-28; after 30).
  - 32.1 Decided: Draft Pick users looking at the board are listed to each other
    over a hidden channel, blended with the Group Finder's listings. A
    one-time notice says where to change it.
  - 32.2 Decided: looking without being listed is an Advanced setting (working
    name: Look only), meant for looking ahead or testing.
  - 32.3 To settle: when you count as looking, and whether wishlists go out too.
  - 32.4 Blizzard blocked such channels in Classic (2019), and Forever refused
    them around 2026-11-09: when refused, stop sending and carry on with the
    Group Finder's listings alone.
- 33 P3 Streamline the wishlist handshake: see what a Draft Pick user wants
  without selecting their row first (the user: "can come later").
- 34 P4 AtlasBIStooltips' lists as a wishlist source at level 60.
- 35 P2 Freeze on picking a dungeon with many listings: each listing was read
  hundreds of times per refresh. Fixed for 1.5.0 (the count is kept for the
  frame), not yet played.
- 36 P3 Rank once per frame. Built, ships in 1.6.0, as a P2 (Perf Tuning, 2026-12-29):
  a hidden board isn't ranked, and opening it ranks once. Left: several changes
  in one frame while the board is open still rank once each.
- 37 P2 Listen to other addons' group listings (1.7.0; the user, 2026-12-30).
  Design and the list of addons: DESIGN.md 22.
  - 37.1 Done: a hidden channel delivers on Forever (tested in game 2026-12-30: SENT 0,
    then the message came back). Not yet tried between two players.
  - 37.2 Built: Ultimate Grouper, the Listen to page, +1 integration buttons.
  - 37.3 Dungeon Mates: rows for players whose class isn't known.
  - 37.9 Built: Dicebound Sync; its author said yes on 2026-12-30. Their side (showing
    our listings) is a patch for them to review, tried in game by one player on
    2026-12-30. Not tried between two players.
  - 37.10 Built: Nokkan's Group Finder; its author said yes on 2026-12-30, if we name it in our
    listing. Their side (showing our listings) is a patch for them to review, not yet run in game.
  - 37.11 Done: the CurseForge description names and links all three (2026-12-31), before 1.7.0 went out.
  - 37.13 P1 Prove it works: nobody has yet seen another player's group from any of the three on the
    board. Read DraftPickDB.heardCounts after a longer session. Nokkan's channel delivers (24 messages
    from 3 players, none a listing); nothing was heard from the other two.
  - 37.12 P2 When Dicebound Sync or Nokkan's Group Finder ships our listings, say so in README.md
    and on the Listen to page.
  - 37.4 All three authors were asked on 2026-12-30 (ForeverForge on Discord, the other
    two by CurseForge private message). Waiting for ForeverForge: build nothing for an addon
    before its author says yes.
  - 37.7 Built: favorites, blocks, remembered guilds and the run prompt use full
    names. Remove blocks.before160 (the copy from before) after 1.8.0.
  - 37.8 P3 Forget remembered guilds not seen for 90 days: the list only grows
    (over 20,000 entries on one account).
  - 37.6 P3 A tour step for it, with made-up groups.
  - 37.5 Not planned: sending to other addons' networks.
- 38 P3 Shared upgrade code (sources, spec and off spec, their dropdowns) for
  Draft Pick and Bargain Basement. Approved by the user 2026-12-29, to start
  once the 1.5.0 Beta is out and 2.40.5 to 2.40.7 have passed in game.
  - 38.1 One master copy, a private copy in each addon, and a check that fails
    when a copy was edited by hand. Tiers and best in slot stay in Draft Pick.
  - 38.2 Bargain Basement gets the off spec logic from it, not by a hand port.
  - 38.3 Ask first: where the master copy lives (private repo or offline), one
    Auto order for both, whether choices are shared, the name.
  - 38.4 Then: the master copy with offline tests, Draft Pick, Bargain Basement.
- 40 P2 Short hitches on the Goals page and in dungeons (Perf Tuning,
  2026-12-29). Built, ships in 1.6.0, to be measured in game (TESTING 2.46): tooltips
  opening on every row the mouse crosses, the closed board being ranked, and the
  tour's start (probably the half-second frame too). Still open: four frames of
  52 to 65 ms in Wailing Caverns, perhaps the closed board as well.
- 41 P2 Dungeons with wings: one entry that expands (Scarlet Monastery, Dire
  Maul, Stratholme, Blackrock Spire). Asked for by the user 2026-12-29, to be
  built right after the 1.5.0 Beta ships (approved the same day). Also a
  fix: inside one, the game names only the whole dungeon, so the wishlist you
  set for a wing isn't the one the drop window reads.
  - 41.1 Picks are only ever stored on a wing. The whole dungeon is a view of
    its wings, so the two can't disagree.
  - 41.2 The whole dungeon's list is its wings' lists together, each item once,
    with its wing beside the boss. An item two wings rate differently shows the
    better tier; changing it changes it in both.
  - 41.3 Wishlist (automatic, best in slot only, manual), XP and Quests: set on
    the whole dungeon, they go to every wing; "Mixed" when the wings differ.
    Changing an item makes only the wings that drop it manual. Defaults and
    Undo work the same way.
  - 41.4 Drops seen so far, and any picks saved, under the whole dungeon's name
    move to the wings that drop them. One no wing is known for stays on the
    whole dungeon.
  - 41.5 Inside, tell the wing by its map, then the subzone. When it can't be
    told, use the whole dungeon, so every wing's wishlist counts.
  - 41.6 Sharing: ask and answer by wing; a player on an older version, or
    whose wing isn't known, is matched by the whole dungeon.
  - 41.7 The Dungeon list: an arrow opens the wings under the dungeon. With
    "Only dungeons for my level", it shows while any wing fits, with those
    wings only.
  - 41.8 Tests: a wing pick seen from the whole dungeon and back, mixed modes,
    the move of old picks, a drop inside with and without a known wing.
- 42 P2 Goals as an addon of their own: Goal Getter (its own repo and session).
  Asked for by the user 2026-12-29. Changed the same day, relayed by its
  session; where the lines below differ, these win:
  - 42.0.e For 1.6.0 (the user, 2026-12-29; wins over 42.0.a, 42.0.d and 42.7):
    goals come from another addon, and Draft Pick's own go as soon as Goal
    Getter is ready.
    - 42.0.e.1 Two sources, one in use at a time: Goal Getter and Forever
      Leveling BiS (its published wish lists: `GetWishLists`,
      `OnWishListChanged`, API version 6). More after 2.0.0.
    - 42.0.e.2 A dropdown picks it. With both installed, Goal Getter is the
      default.
    - 42.0.e.3 Saved goals are never deleted here, so Goal Getter can copy them
      over by itself once a player has both.
    - 42.0.e.4 A notice when Goal Getter isn't there: one text to get it when
      it isn't installed, another to turn it on when it's installed but off.
    - 42.0.e.5 Ready (proposed) means Goal Getter has: its goals and tiers, the
      window to edit them, the copy of Draft Pick's goals, the drop window, and
      a read API (`GetGoals`, `OnGoalsChanged`). Its CurseForge page must be
      listed before the notice sends anyone there.
    - 42.0.e.6 Proposed: an item starred in Forever Leveling BiS counts as an
      upgrade, from the open list, in the dungeon its `GetSources` names.
    - 42.0.e.7 The TOC then says `## X-Goals: external` (Goal Getter reads it).
    - 42.0.e.8 Merging loot addons and scoring upgrades (PRs 86, 94, 95) move
      to Goal Getter with the goals. Before closing them, check whether
      anything left in Draft Pick needs them. PR 87 (several dungeons) stays.
  - 42.0.a Draft Pick keeps its own goals until Goal Getter 1.0.0 is a Release
    (not from 1.6.0). Then goals are optional, with several goals addons as
    possible sources, not only Goal Getter.
  - 42.0.b Sharing after that: Draft Pick shares goals with Draft Pick users,
    only for forming groups. Goal Getter shares with Goal Getter users, only
    for congratulating, under its own message prefix.
  - 42.0.c Decided by the user 2026-12-29: Draft Pick has no roll window from
    1.6.0 on; rolls are Goal Getter's. The TOC says `## X-Roll-Window: none`.
    In 1.5.x the window is on unless DraftPickDB.dropWindow is "off".
  - 42.0.d Its API is a draft: build nothing on it yet.
  - 42.1 Build, use or enhance (checked 2026-12-29 from CurseForge pages;
    nothing installed or read in code; Wago and WoWInterface not searched well):
    - 42.1.a Forever Loot Planner (24,000 downloads, all rights reserved, no API
      mentioned): the closest. Lists per spec, wings, group sharing, a drop popup
      with rolls. Nothing about lists that follow your gear, XP or quests.
    - 42.1.b Lootwise (4,600, GPL-2.0): lists, alerts, who in the group needs a
      drop. Lists are filled by hand.
    - 42.1.c GearFinder Forever (139,000, GPL-2.0): upgrades per dungeon from your
      gear and talents. No wishlist, sharing or drop window mentioned.
    - 42.1.d Spoots Loots (72,000, all rights reserved): roll window and wishlist.
      Dungeon Quest (6,100, all rights reserved): quests per dungeon.
    - 42.1.e None combines a list that fills itself, main and off spec tiers, XP
      and quest goals, and an answer for Draft Pick's ranking. Recommended: build
      (extract), and not grow into another loot browser. The user 2026-12-29:
      build it, and connect it with the ones we can (42.10).
  - 42.2 Moves out: about 3,100 lines in 13 files (GoalData, Wishlist, Goals,
    GoalsEditor, GoalsPage, WishPage, GoalsComm, GoalsUse, GoalsFrame, Drops,
    DropWindow, Spec, Items). Draft Pick keeps ranking, Listings and the board.
  - 42.3 Draft Pick then asks it through a small API: your goals, a player's
    goals, competition, whether the group wants XP, "goals changed". Without it,
    Draft Pick ranks as it did before goals.
  - 42.4 Saved goals are copied over once, at login with both loaded; Draft Pick
    keeps its copy for a version. 41's storage by wing is built there, so the
    data moves only once.
  - 42.5 Draft Pick's sharing keeps today's messages (see 42.0.b).
  - 42.6 The auto roll exception moved to Goal Getter with its limits unchanged;
    Draft Pick's was removed (42.0.c).
  - 42.7 Order: Goal Getter 1.0.0 first, then the Draft Pick version without its
    own goals (42.0.a), so nobody loses them in between.
  - 42.8 With 38: the upgrade sources and specs would live there; settle how
    Bargain Basement gets them before starting.
  - 42.9 Still to ask, after a go: private repo or offline; name, slug and
    commands (collision check); required or optional for Draft Pick.
  - 42.10 Connections, each as an "Integration: A + B" addon listed in
    Integrations, over a small public API in the goals addon (read goals, add a
    list or an upgrade source, hand the drop window over). Copy no code; call
    only what an addon offers, and ask its author first where it offers nothing.
    - 42.10.a AtlasLoot (installed; GPL-2.0): its favourites as picks. Its
      functions for that are in its files; not tried in game.
    - 42.10.b Any addon that exports a list as text or Wowhead links (Lootwise
      says it does): paste it in. In the goals addon itself, no bridge.
    - 42.10.c GearFinder Forever (GPL-2.0): an upgrade source, as Forever
      Leveling BiS is. Its files not looked at yet.
    - 42.10.d Spoots Loots, Forever Loot Planner: only one drop window at a time.
      A setting of ours, needing nothing from them.
    - 42.10.e Forever Loot Planner's lists and group sharing: ask the author (all
      rights reserved, no API mentioned). Lootwise's live lists: ask too (its
      repo is private).
    - 42.10.f Order: a and b with the first version, then c, d; e on an answer.
- 43 P3 Don't care because what you wear is better: say so ("MS downgrade: you
  wear better"), so it doesn't read as a mistake. From the user's litmus notes
  2026-12-29, for 1.6.0.
- 44 P3 "Only dungeons for my level": treat a dungeon whose bosses give you no XP
  (3 or more levels below you) as too low, and consider two boxes instead of
  one: include higher level, include lower level. From the user's litmus notes
  2026-12-29, for 1.6.0.

- 45 P2 After 1.6.0 (uploaded and promoted to Release 2026-12-30, file
  10748344):
  - 45.1 Done: the CurseForge description is the 1.6.0 README (2026-12-30).
  - 45.2 P2 Play the 1.6.0 rows still open: TESTING 2.44 to 2.50.
  - 45.3 P2 Gallery: goals.png shows the editor 1.6.0 removed (screenshot
    sitting).
- 46 P2 After 1.7.0 (a full Release 2026-12-31, CurseForge file 10759336, no Beta:
  a focused release, the user's rule):
  - 46.1 P2 Play the 1.7.0 rows still open: TESTING 2.51 to 2.53.
  - 46.2 P2 #screenshot-retake listen.png, the Listen to page (`/draft listen`): added to the
    pending screenshot sitting.

## Version 2.0 (approved by the user 2026-12-28, after 1.5.0 ships)

- 23 P2 Replace the Group Finder window: Draft Pick opens in its place.
  Blizzard's search and listing service stays underneath. (Replaces PR #38's
  exploration notes.)
  - 23.1 Decided: an escape hatch, as profession windows have: a button that
    opens Blizzard's own Group Finder, always there, whatever the settings,
    and one back to Draft Pick. A slash command too, in case our window breaks.
  - 23.2 In-game trial first: search, list, update and unlist from our own
    buttons (one click each); Blizzard's comment box shown in our window
    (addons can't write in it); taking over the key and minimap button, also
    in combat. If listing fails, stop there.
  - 23.3 Then search and results in our own window, no longer read from
    Blizzard's.
  - 23.4 Then a List tab: dungeons, roles, comment and the wishlist.
  - 23.5 Then the key and minimap button: an option, off at first, the default
    once it has held up.
  - 23.6 Raids, other categories and the Who tab stay in Blizzard's window at
    first. Every call stays one click, one action.
