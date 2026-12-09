# Draft Pick (Group Finder Sorter)

Draft Pick sorts the solo players in WoW Forever's Group Finder so your
leveling group fills its last seats fast: players near you first, the classes
your group wants next, then the highest level that still gets kill XP from the
dungeon.

> Draft Pick is in early development. Forming, joining and merging groups
> work today; the items marked *planned* are coming.

## What makes Draft Pick different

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

## Features

- Sorts Blizzard's own Group Finder list; it doesn't replace the window.
- Shows each solo player's zone so you can see who's close.
- Two modes: least gear competition (yours first, then friends, guild and group; or put a friend you're helping first), or the best group for the dungeon (its damage type, creature types and needs).
- A desirability % for every player, weighted your way on a radar chart, and a Proposed section with your top pick for each open slot: whisper or invite them one click each.
- A target group under the list: which class to look for in each open slot, worked out around the players you already have.
- Per-character settings, plus built-in loot and dungeon profiles.
- One-click Msg and Inv buttons on every row: whisper your template or invite, one player per click.

The board has three tabs: **Form** (fill your group with solo players),
**Join** (you're solo: find a group) and **Merge** (you're in a group: find a
group whose members fill your open seats). `/draft form`, `/draft join` and
`/draft merge` switch too.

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
5. Steer it: the mode (least gear competition, or best group for the
   dungeon), **Gear for** (put a friend you're helping first), the **Need**
   boxes, and **Weights**, a radar chart for how much level, distance,
   utility and group comp count.

**Listing your group** is up to you; Draft Pick doesn't change Blizzard's
listing, and the board works from your search whether or not you're listed.
A listing brings players to you: they can only whisper you (the Group Finder
has no "apply" for groups), so damage dealers may still whisper when you need
a healer. Draft Pick can't stop that. Say what you need in the listing's
comment. *Planned:* that comment filled in from your target group with one
click ("LF2M: mage, warlock"), and whispers from players looking for a group
shown on the board with their %, so you answer the best first. You still
reply yourself, one at a time: Draft Pick never answers for you.

## Joining a group (you're solo)

1. Search for your dungeon, then pick the board's **Join** tab.
2. The group listings are ranked by desirability: they have a seat for a
   role you play (your Group Finder roles, else your talents), their members
   want different gear from you (Least competition) or you round them out
   for the dungeon (Best group), their level is close to yours, and their
   members are near you. Groups whose dungeon gives you no kill XP are hidden.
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
2. Group listings whose members would fill your open seats are ranked: their
   roles must fit your open seats (a second tank may take a damage seat, and
   the row says so); too many members, or no seats for their roles, and
   they're hidden. Then the same desirability: your mode's fit for the whole
   group, level, how many are near you, and what they add.
3. **Msg** whispers their leader; agree between you who invites whom.

`/draft` opens the settings.

## Commands

- `/draft` opens the settings (`/draft settings` and `/draft options` too).
- `/draft board` shows or hides the board beside the Group Finder.
- `/draft template <text>` sets the Msg button's message; `{name}`, `{class}`, `{level}` and `{dungeon}` are filled in.
- `/draft scan` counts the solo players in the current search.
- `/draft log off|basic|verbose` sets how much Draft Pick says in chat.
- `/draft help` lists the commands.

## Game versions

WoW Forever.

## Support

Report bugs and ideas in the CurseForge comments.

## License

MIT. See `LICENSE`.
