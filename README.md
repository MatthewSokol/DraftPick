# Draft Pick (Group Finder Sorter)

Draft Pick sorts the solo players in WoW Forever's Group Finder so your
leveling group fills its last seats fast: players near you first, the classes
your group wants next, then the highest level that still gets kill XP from the
dungeon.

> Draft Pick is in early development. The features below are the plan; the
> current build adds the settings page and the `/draft` command.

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
- A desirability % for every player, weighted your way on a radar chart, and a Proposed section with your top pick for each open slot: whisper or invite them all in one click.
- A target group under the list: which class to look for in each open slot, worked out around the players you already have.
- Per-character settings, plus built-in loot and dungeon profiles.
- One-click Msg and Inv buttons on every row: whisper your template or invite, one player per click.

## How to use it

Open the Group Finder and search for your dungeon as usual; Draft Pick orders
the solo players. `/draft` opens the settings.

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
