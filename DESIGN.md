# Draft Pick: design

Draft Pick ranks the solo players in WoW Forever's Group Finder so a leveling
group can fill its last seats fast. It extends Blizzard's Group Finder window:
it never replaces it. Its Msg and Inv buttons act only on the player's click, one action each.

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

## 2 Least competition: you, then friends, then guildmates

- 2.1 Each class gets an overlap score against each party member, from armor
  type, main stat and weapon types.
- 2.2 Weights: you x3, friends x2, guildmates x1, everyone else x0. The lowest
  total ranks highest.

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

- 7.1 One click, one action: each board row's Inv button invites that player
  (Blizzard's own invite action) and its Msg button whispers the template or
  opens the whisper box with it. Nothing repeats, queues or runs on its own.
- 7.2 Event strings may be secret values on Forever: check each with
  `issecretvalue` before reading it.
- 7.3 Chat logging is a dropdown (off, basic, verbose) that defaults to off.

## 8 Modes (per character, on the board)

- 8.1 Order in both modes: players offering a role you need, then your zone,
  then the mode's score, then highest level. Too high for kill XP: hidden.
- 8.2 Needed roles: worked out from assigned roles (1 tank, 1 healer, the rest
  damage), or ticked by hand on the board ("Auto" goes back).
- 8.3 Least competition: gear overlap (armor type 2, main stat 1, weapons 1)
  with each member, weighted you x3, friends x2, guildmates x1.
- 8.4 Best group (loot ignored): the dungeon's needs (Dire Maul: a rogue),
  its damage preference (physical or caster, set per dungeon on the board and
  saved; hybrids count half), its creature types (undead: priests, paladins;
  humanoid: mages, rogues for crowd control), then water, portals, summons.
- 8.5 Built-in traits cover well-known Classic dungeons only; Forever's own
  dungeons rely on the per-dungeon damage preference.
- 8.6 Kill XP filter (settings): gray trash (the dungeon's suggested minimum
  level), gray bosses (its suggested maximum) or off.

## 9 Target group (strip under the board)

- 9.1 Five slots: tank, healer, three damage. Each shows a tick when your group
  fills it, the role icon, the class, and how many on the board offer it.
- 9.2 Fixed points: your group's members keep their assigned role (no role:
  the free role their class plays best). They are never swapped out.
- 9.3 Best group: each slot also has the ideal class for the dungeon (picked as
  if the group were empty). A member who isn't it keeps the slot; the ideal
  shows faded with a red X beside them.
- 9.4 Open slots: the best class around the group you have (Best group: the
  dungeon's needs, damage, creature types, utility the group lacks, how well
  the class plays the role; Least competition: the least gear overlap). A
  class already in the group counts less (variety).
