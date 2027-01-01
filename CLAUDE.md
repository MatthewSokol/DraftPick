# Draft Pick

WoW **Forever** addon (interface 16001). The addon lives in `DraftPick/`; `DESIGN.md` is the feature design, `BACKLOG.md` the order of work.

## Workflow

Follow the `wow-mod-dev` skill after every edit. Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill (`pipeline.js loop` after edits, `candidate` at merge).

- Repo checks: `node tools/check-toc.js DraftPick` (every `.lua` file is listed in the TOC and exists).
- Versions come from the tag (the `.toc` says `@project-version@`); changes go under `## [Unreleased]` in `CHANGELOG.md`.
- One click, one action: every Inv, Msg, Reply and Full button (a row's, the Proposed section's Inv next and Msg next, or the whisper panel's) invites or whispers exactly one player per click. Nothing invites, whispers or applies on its own (no loops, timers or batches). One exception, approved by the user on 2026-12-28 and no wider than this: Draft Pick listings' own hidden channel (only after the one-time notice is closed). Draft Pick never rolls on loot or adds a roll window: that's Goal Getter's (the user, 2026-12-29). It has no goals editor either: goals are chosen in Goal Getter or another goals addon, and Draft Pick's saved ones stay in the saved data, read but not shown (the user, 2026-12-29). A feature whose terms-of-use status is unclear is not built until the user confirms it.
- Every addon Draft Pick listens to, and every one that shows Draft Pick's listings, is named and linked in `README.md` (also the CurseForge description) and on the Listen to page (the user, 2026-12-30; Nokkan's author made it a condition). `tools/check-partners.js` checks it.
- Favorites and blocks come from Memberries when it's installed (`Notes.lua`, its public API only); Draft Pick's own lists stay as a choice, and we encourage Memberries (the user, 2026-12-31). Favorite and Block only open its card: nothing is saved there without the player's Save.
- Group Finder player info (`C_LFGList.GetSearchResultPlayerInfo`) can hold secret values: check fields with `issecretvalue` where it exists.
- 2.0.0 (DESIGN 23, the user, 2026-12-30): Draft Pick opens in place of Blizzard's Group Finder, an option on by default, feature-complete at launch, always with a way back to Blizzard's window. Until then `Finder*.lua` are dev only (the TOC's `#@do-not-package@` block), and the board fills Blizzard's own window (`FinderWindow.lua`), so other addons' tabs attach to it. Never write into Blizzard's Group Finder frames' fields: it taints them.
- Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill. Release checklist: `TESTING.md`.

## Demo

`/draft demo` is the public tour (wow-mod-dev `references/demo.md`): `Demo.lua` holds the made-up Group Finder and the settings swap (in-memory copies of `DraftPickDB` and `DraftPickCharDB`, every Advanced feature on, real tables back at the end or at logout); `DemoTour.lua` holds the steps and the panel. The guard is `ns.DemoBlocks` (Core.lua), first line of every invite, whisper and addon message; `tools/check-demo.js` and `/draft test` check it. `/draft demo shots` (dev only, `DemoShots.lua`) hides the DEMO marks and the panel. Names are plainly fake (Demo Warrior, Test Guild).

Every listing screenshot is staged with `/draft demo <step>` then `/draft demo shots`, on any character (demo.gif: form, join, lists, goals in turn).

| Step | What it shows | Screenshot |
|---|---|---|
| form | Form tab: made-up players ranked, Proposed, Inv next / Msg next | form-board.png |
| target | The target group strip, Need, damage preference, Gear for | form-board.png |
| weights | The Weights radar and Must-haves | weights.png, demo.gif |
| dungeon | The Dungeon list (a dungeon for your level), distance colours, kill XP | - |
| join | Join (solo) or Merge (in a group): made-up groups | join-board.png |
| musts | Join or Merge with Weights open: Disease cure and Lockpicking ticked, a group at 0% | musts-board.png |
| whispers | The whisper panel with four made-up whispers (a fit, too high, far, blocked) | - |
| listing | Explains Draft Pick comment on the listing tab (not opened: Blizzard's tab) | - |
| seen | Draft Pick listings: DP and Bz marks, who sees you | form-board.png |
| lists | Fav/Block tab: made-up favorites and blocks | fav-block.png |
| goals | Goals tab: where your goals come from, and what goals are for | goals.png (out of date: shows the old editor) |
| group | The Group's goals window, made-up members (one shares nothing) | - |
| settings | Draft Pick's settings page (Msg template, /dp, whispers) | msg-template.png |
| start | How to start for real, how to replay | - |
