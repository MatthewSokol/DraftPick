# Next-release checklist

Standing list of everything the next release needs. Each unit of work adds its
group under 2. Tags: `[beta]` must pass before a Beta, `[release]` before a
Release. Rows are ticked by the user in game unless marked auto.

Waiting since the last release: 2 groups (2.1, 2.2).

## 1 Standing rows

- 1.1 [beta] Clean install loads with no Lua errors (`/console scriptErrors 1`).
- 1.2 [beta] Bare command and help: `/draft` opens the settings; `/draft help` lists the commands; `/draft xyz` says "Unknown command".
- 1.3 [beta] `/draft settings` and `/draft options` both open the settings.
- 1.4 [beta] Chat logging: the dropdown shows Off by default on a fresh install; `/draft log basic` changes it and the dropdown follows; the choice survives `/reload`.

## 2 Units of work

### 2.1 Skeleton (TOC, settings panel, /draft)

- 2.1.1 [beta] Esc > Options > AddOns lists Draft Pick with a Chat logging dropdown.
- 2.1.2 [beta] Rows 1.1 to 1.4 pass on this build.

### 2.2 Solo players' zones in the Group Finder

- 2.2.1 [beta] Open the Group Finder and search for a dungeon: solo players' rows show their zone at the right, green for players in your zone.
- 2.2.2 [beta] The zone text doesn't cover the row's name, level or role icons.
- 2.2.3 [beta] `/draft scan` prints how many solo players there are and how many are in your zone, matching the list.
- 2.2.4 [beta] Blizzard's own buttons on the Group Finder (select, invite, apply) still work, with no "blocked" or "interface action failed" message.
