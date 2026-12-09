# Backlog

Units of work, in order. Each becomes one candidate version. See `DESIGN.md`.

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

## Nice to have (not needed for the first release)

- 10 Seen history: a selected row shows where and when you've seen that
  player, and the dungeons you ran with them (recorded locally, never logged).
- 11 No-fly list: mark players you won't group with; the mark shows on their
  row without selecting it (Blizzard's ignore list counts too).
  - 11.1 Block a character, a whole guild, or (ideally) the player behind them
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
- 12 Hybrid damage dealers' spec: read the listing comment (feral, cat,
  boomkin, enhancement, elemental, shadow) or inspect when nearby, instead of
  half melee and half caster; same for friends' talents.
- 13 Least competition and weak role picks: decide whether a class that plays
  a role poorly (a paladin tank) should lose to a better one (a warrior) when
  the gear difference is small. Today role fit only breaks gear ties.
- 14 Target strip: when the best class for a slot has nobody listed, also show
  the best class that is listed.
- 15 Best group duplicates that pay off (two mages for area pulls): a dungeon
  or profile trait that lifts the variety rule.
- 16 Gear model: class-only items (tier sets, class quest rewards) between two
  of a class in different specs; spell versus melee daggers and maces in
  detail; weights per expansion.
- 17 Joining and merging: done (Join and Merge tabs). Next: a merge template
  of its own, friends and guildmates in a listed group.
- 18 Listing comment: done as a copy box (addons can't write the comment).
- 19 Whisper triage: done (whisper panel). Next: Inv for a whisperer who fits
  but isn't listed relies on their class alone; maybe ask their level.
