# Draft Pick

WoW **Forever** addon (interface 16001). The addon lives in `DraftPick/`; `DESIGN.md` is the feature design, `BACKLOG.md` the order of work.

## Workflow

Follow the `wow-mod-dev` skill after every edit. Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill (`pipeline.js loop` after edits, `candidate` at merge).

- Repo checks: `node tools/check-toc.js DraftPick` (every `.lua` file is listed in the TOC and exists).
- Versions come from the tag (the `.toc` says `@project-version@`); changes go under `## [Unreleased]` in `CHANGELOG.md`.
- One click, one action: every Inv, Msg, Reply and Full button (a row's, the Proposed section's Inv next and Msg next, or the whisper panel's) invites or whispers exactly one player per click. Nothing invites, whispers or applies on its own (no loops, timers or batches). A feature whose terms-of-use status is unclear is not built until the user confirms it.
- Group Finder player info (`C_LFGList.GetSearchResultPlayerInfo`) can hold secret values: check fields with `issecretvalue` where it exists.
- Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill. Release checklist: `TESTING.md`.
