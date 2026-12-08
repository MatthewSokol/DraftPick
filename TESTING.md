# Next-release checklist

Standing list of everything the next release needs. Each unit of work adds its
group under 2. Tags: `[beta]` must pass before a Beta, `[release]` before a
Release. Rows are ticked by the user in game unless marked auto.

Waiting since the last release: 1 group (2.1).

## 1 Standing rows

- 1.1 [beta] Clean install loads with no Lua errors (`/console scriptErrors 1`).
- 1.2 [beta] Bare command and help: `/draft` opens the settings; `/draft help` lists the commands; `/draft xyz` says "Unknown command".
- 1.3 [beta] `/draft settings` and `/draft options` both open the settings.
- 1.4 [beta] Chat logging: the dropdown shows Off by default on a fresh install; `/draft log basic` changes it and the dropdown follows; the choice survives `/reload`.

## 2 Units of work

### 2.1 Skeleton (TOC, settings panel, /draft)

- 2.1.1 [beta] Esc > Options > AddOns lists Draft Pick with a Chat logging dropdown.
- 2.1.2 [beta] Rows 1.1 to 1.4 pass on this build.
