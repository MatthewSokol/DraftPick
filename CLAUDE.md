# Draft Pick

WoW **Forever** addon (interface 16001). The addon lives in `DraftPick/`; `DESIGN.md` is the feature design, `BACKLOG.md` the order of work.

## Workflow

Follow the `wow-mod-dev` skill after every edit. Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill (`pipeline.js loop` after edits, `candidate` at merge).

- Repo checks: `node tools/check-toc.js DraftPick` (every `.lua` file is listed in the TOC and exists).
- Versions come from the tag (the `.toc` says `@project-version@`); changes go under `## [Unreleased]` in `CHANGELOG.md`.
- One click, one action: the board's Inv and Msg buttons invite or whisper one player per click. Nothing invites, whispers or applies on its own (no loops, timers or batches).
- Group Finder player info (`C_LFGList.GetSearchResultPlayerInfo`) can hold secret values: check fields with `issecretvalue` where it exists.
- Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill. Release checklist: `TESTING.md`.
