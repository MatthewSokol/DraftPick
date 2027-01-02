# CurseForge audit

Every change made to this project's CurseForge pages through the browser: the plan, the backup, the approvals, what was done and the review. Append only; entries are kept at least 2 weeks (wow-mod-seo `references/curseforge-ui.md` §5).

## 2026-12-19: gallery, description and listing settings (plan section 7)

- **Plan:** CurseForge update plan page, section 7 (project 1862177):
  - 7.1.1 delete gallery image `form-board-png.png`
  - 7.1.2 delete gallery image `demo-gif.gif`
  - 7.1.3 delete gallery image `weights-png.png`
  - 7.1.4 delete gallery image `musts-board-png.png`
  - 7.1.5 delete gallery image `join-board-png.png`
  - 7.1.6 delete gallery image `goals-png.png`
  - 7.1.7 delete gallery image `fav-block-png.png`
  - 7.1.8 delete gallery image `msg-template-png.png`
  - 7.2.1 upload `01 - form-board.png`: title "Form: the best player for each slot", caption "Draft Pick sorts solo players in the Group Finder and proposes the best one for each open slot, with the reasons in the Why column. Msg next and Inv next contact one player per click.", featured
  - 7.2.2 upload `02 - demo.gif`: title "The tour: the board's tabs", caption "The board's tabs in turn: Form, Join, Fav/Block and Goals, from the built-in tour (/draft demo) with made-up players."
  - 7.2.3 upload `03 - weights.png`: title "Weights: you choose what matters", caption "Drag each factor on the chart (level, distance, utility, loot, group makeup, favorites) to set how players are ranked. The shares add up to 100%. Default weights resets them."
  - 7.2.4 upload `04 - musts-board.png`: title "Must-haves: lockpicking, cures, water", caption "Tick what the dungeon needs (lockpicking, cures, portals, summons, water). Groups that would leave a need uncovered drop to 0%, or are hidden if you choose. You can't tick a need you already cover."
  - 7.2.5 upload `05 - join-board.png`: title "Join: the group where you fit best", caption "Join ranks listed groups by how well you'd fit: the seat you'd take, how fast they'll fill, and how close they are. Msg whispers the leader."
  - 7.2.6 upload `06 - goals.png`: title "Goals: the loot you want", caption "Tick the dungeon loot you want and whether you're after XP or quests. Players and groups heading the same way rank higher. Loot lists come from the Dungeon Journal addon when it's installed."
  - 7.2.7 upload `07 - fav-block.png`: title "Favorites and blocks", caption "Favorite or block players and guilds across all your characters. Favorites move up the list and blocked players are never proposed. Right-click any row to add one."
  - 7.2.8 upload `08 - msg-template.png`: title "Settings: Msg template and /dp", caption "Write your whisper template with {name}, {class}, {level} and {dungeon}, turn on the /dp shortcut, and choose how whispers from players who don't fit are shown."
  - 7.3.1 replace the description with the approved text (23,276 characters; shown as a diff against the live text)
- **Approved:** 17 of 17 rows ticked on the plan page and "Proceed with UI driven update" clicked 2026-12-19 18:53 UTC (ticked content matched each row's hash). Then every row of sections 3-15 was approved in chat: "Ok all are approved, run them all then give me the validation page".
- **Backup:** `docs/curseforge-backup/2026-12-19/`: the live description, gallery (images, titles, captions, featured), relations and general settings as read at 19:33 UTC, before any change.
- **Done (2026-12-19, after the backup above; finished by 20:10 UTC):** signed in and on project 1862177 checked first; then:
  - 7.1.1-7.1.8 deleted 8
  - 7.2.1-7.2.8 uploaded 8 (02 - demo.gif went through only on a retry and landed last; moved to place 2 with Reorder gallery); titles, captions, featured read back
  - 7.3.1 description saved; words match after reload
- **Not done:** nothing skipped.
- **Note:** Pre-existing: the text says "We're only doing <dungeon> right now." outside backticks; CurseForge treats <dungeon> as an HTML tag and adds </dungeon>, so the public page likely drops the word. It was the same before this update. Fix in the repo source (backticks or &lt;dungeon&gt;) and approve it as its own row.
- **Validation:** pending: the validation page, checked in incognito.

## 2026-12-20: GitHub social link and source (plan section 16)

- **Plan:** CurseForge update plan page, section 16 "GitHub links" (project 1862177): General → Social Links → Add Socials → Github: https://github.com/MatthewSokol/DraftPick; Source → Source Code: GitHub, https://github.com/MatthewSokol/DraftPick; Automatic Packaging stays "No automatic packaging". The repo was private; it was made public 2026-12-20 on the user's go-ahead in chat ("Yes, make public"), after a privacy scan of its files, full history, issues, PRs and every committed image (Windows OCR) found no real names, emails, paths or secrets.
- **Approved:** all 15 rows of section 16 ticked and "Proceed with UI driven update" clicked 2026-12-20 17:58 UTC (ticked content matched each row's hash).
- **Backup:** `docs/curseforge-backup/2026-12-20/links.json`: social links and source settings as read at 17:58 UTC, before the change (no social links; source not public).
- **Done (2026-12-20, finished by 18:07 UTC):** sign-in checked first; social link added and General saved ("Changes saved successfully"); source set to GitHub with the repo URL and saved. Read back: social link GitHub (type 13) https://github.com/MatthewSokol/DraftPick; source host GitHub, https://github.com/MatthewSokol/DraftPick, no automatic packaging.
- **Not done:** nothing.
- **Validation:** pending: the validation page, checked in incognito.

## 2026-12-22: slug to the brand alone (project 1862177)

- **Plan:** one row, approved in chat. 1.1 General settings: Slug `draft-pick-group-finder-sorter` -> `draft-pick` (checked free first: 404 on www.curseforge.com/wow/addons/draft-pick and on cfwidget). 1.2 Links: none to update. The TOC's X-Website is https://www.curseforge.com/projects/1862177, which doesn't depend on the slug; no README, description or other repo links the old URL (only this audit's backup does).
- **Approved:** the user picked "Proceed with 1.1" in chat, 2026-12-23 01:04 UTC (UTC date; the user's local date was 2026-12-22).
- **Backup:** `docs/curseforge-backup/2026-12-22/general.json`: name, slug, summary, main category and wiki URL, read at 01:04:54 UTC, before the change.
- **Done:** signed in, on project 1862177, checked first. Only the slug field changed; General saved at 01:05:15 UTC ("Changes saved successfully"). After a reload: name, summary and category unchanged; slug `draft-pick`; the Project Page link points at /wow/addons/draft-pick.
- **Old URL:** https://www.curseforge.com/wow/addons/draft-pick-group-finder-sorter redirects to https://www.curseforge.com/wow/addons/draft-pick, which serves the project page.
- **Not done:** nothing.
- **Validation:** pending: the "Draft Pick CurseForge slug: check" page, checked in incognito.

## 2026-12-30: description for 1.6.0 (project 1862177)

- **Plan:** "Draft Pick CurseForge description" page (https://claude.ai/artifact/6Qt44jTCH4gjdgrynM3ZCy), rows 1.1-1.9, one per changed section. The new text is `docs/cf-desc-plan/new.md`, made from the README by `tools/cf-desc-plan.js`.
- **Backup:** `docs/curseforge-backup/2026-12-30/description.html`: the live description as the site stores it, read at 20:11 UTC. It was from before 1.5.0.
- **Approved:** 9 of 9 rows ticked and "Proceed with UI driven update" clicked 2026-12-30 20:17 UTC (ticked content matched each row's hash).
- **Stopped before saving (20:18 UTC):** a paste into the editor lost the backticks around commands, seen by comparing the editor with the approved text. The page was reloaded without saving; the live description read back unchanged (same SHA-256 as the backup).
- **Cause, found after:** the page holds two editors; the script had pasted into a hidden rich-text one, not the visible Markdown one.
- **Second try:** approved in chat ("Yes, try again"). The text was set in the visible editor with its own setContent command, one paragraph per line; all 173 lines matched before Save.
- **Done (saved by 20:20:59 UTC):** rows 1.1-1.9. Read back from the server: every word matches the approved text (4,321). All nine changes also show on the public page (read at 20:21 UTC in the signed-in browser pane).
- **Not done:** nothing.
- **Validation:** pending: "Draft Pick CurseForge check" page (https://claude.ai/artifact/UUMU7V7skAc8KFuuXKG1wE), section 2 is the user's, in incognito.

## 2026-12-31: description for 1.7.0 (project 1862177)

- **Plan:** "Draft Pick 1.7.0 CurseForge description" page (https://claude.ai/artifact/VRrjan9ua2n61zdJTyUBTK), rows 1.1-1.3, one per changed section. The new text is `docs/cf-desc-plan/new.md`. Row 1.2 names Nokkan's Group Finder, its author's condition, so it goes live before the release.
- **Backup:** `docs/curseforge-backup/2026-12-31/description.html`: the live description as the site stores it, read at 04:50 UTC.
- **Approved:** 3 of 3 rows ticked and "Proceed with UI driven update" clicked 2026-12-31 04:52:35 UTC (each tick matched its row's hash).
- **Done (saved by 04:53:38 UTC):** rows 1.1-1.3. All 185 lines matched in the editor before Save; read back from the server, all 4,661 words and the four links match. The three changes also show on the public page (read at 04:53:49 UTC in the signed-in browser pane).
- **Not done:** nothing.
- **Validation:** pending: the user's, in incognito.

## 2027-01-02: gallery (project 1862177)

- **Plan:** https://claude.ai/artifact/7HSTQCUjorZvWipuGTATEA, rows 8.1, 8.2:
  - 8.1 delete the "Goals" picture (2438669)
  - 8.2 replace the tour GIF (2438675) with `02 - demo.gif`, which has no Goals tab open
- **Approved:** every row ticked and "Proceed with UI driven update" clicked 2027-01-02 02:16:32 UTC; what was ticked matched each row.
- **Backup:** `docs/curseforge-backup/2027-01-02/`: description, summary, relations and newest files, the gallery list and both removed pictures, read 02:35:51 UTC, before any change.
- **Done (project id and sign-in checked first):**
  - 8.1 deleted 02:43:22 UTC.
  - 8.2 the new GIF (2586691, sha256 0f6c7dbf0494) was uploaded first with its title and caption; the old one was deleted 02:43:54 UTC; the new one was moved to position 2 at 02:45:04 UTC. 7 pictures, "Form" still featured.
- **Not done:** nothing in the plan. The "Goals" tab label can still be seen in the new GIF's frames; it was approved that way. The Reorder window first showed another project's pictures, so it was cancelled and the page reloaded; the other project was not changed.
- **Public pages:** at 02:54 UTC, signed out, the gallery showed the 7 pictures in order, with the new GIF second and without Goals.
- **Validation:** https://claude.ai/artifact/PixM95DRUgK2aeUt25GbRp, section 9, pending the user's check.
