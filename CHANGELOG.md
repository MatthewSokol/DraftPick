# Changelog

All notable changes to Draft Pick. Versions follow SemVer.

## [Unreleased]

### Added
- **Zones in the Group Finder:** each solo player's zone shows in the corner of their row, green when they're in your zone.
- **The Draft Pick board:** a compact list of every solo player in your Group Finder search, docked beside it: name, level, zone, roles and why they stand out (same zone, water, portals, summons), players in your zone first, then highest level. Hover a row for the listing details; click it to select that player for Group Invite. `/draft board` or the settings checkbox turns it off.
- **Board layout:** role icons instead of letters, a wider Why column, and the board sits clear of other addons' buttons beside the Group Finder; drag its edge to move it (`/draft board reset` puts it back).
- **Target group strip:** under the board, five slots (tank, healer, three damage) for the current mode, ticked as your group fills them. Your group's members stay as fixed points; in Best group, a slot whose member isn't the dungeon's ideal class shows that ideal faded with a red X, and the open slots are picked around who you have.
- **Two modes on the board:** *Least competition* ranks players who want different gear from you, your friends and your guildmates first; *Best group* ranks for the dungeon: its needs (a rogue for Dire Maul's doors), its damage type (set per dungeon: physical or caster), its creature types (priests and paladins against undead, crowd control against humanoids), then water, portals and summons. Both put players for a role you need first, and hide players too high for kill XP (settings: gray trash, gray bosses or off).
- **Msg and Inv buttons:** every board row gets one-click Msg (whispers your template, or opens the whisper box with it) and Inv (invites that player). Set the template in the settings or with `/draft template`.
- **`/draft scan`:** counts the solo players in the current search and how many are in your zone.

## [0.1.0] - 2026-12-08

### Added
- **Settings and `/draft`:** a Draft Pick page in the game's Options with a chat logging dropdown (off by default), and `/draft`, `/draft help`, `/draft log off|basic|verbose`.
