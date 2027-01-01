#!/usr/bin/env node
// Offline checks for the demo tour and What's new (the in-game /draft test checks the same):
// 1. Every action that reaches another player starts with the demo guard (ns.DemoBlocks), and
//    nothing else calls the game's invite, whisper, addon-message, search or listing functions.
// 2. WhatsNew.lua: versions X.Y.Z, newest first, lines of 90 characters at most, and the newest
//    not newer than CHANGELOG.md's newest version (or its Unreleased section).
// 3. The screenshot mode (DemoShots.lua) loads only from the TOC's #@do-not-package@ block.
// 4. Demo items' tooltips are written line by line, never through the game's item tooltip.
// Usage: node tools/check-demo.js [AddonFolder]   (default DraftPick)
const fs = require("fs"), path = require("path");
const dir = process.argv[2] || "DraftPick";
const read = (f) => fs.readFileSync(path.join(dir, f), "utf8");
const problems = [];

const GUARDED = { "Actions.lua": ["ns.OpenWhisper", "ns.Invite", "ns.Message", "ns.Whisper", "ns.InviteName"], "GoalsComm.lua": ["SendMsg"], "Listings.lua": ["ns.JoinHidden", "JoinList", "SendList"], "Finder.lua": ["ns.FinderSearch", "ns.FinderList", "ns.FinderUnlist", "ns.FinderWho"] };
for (const [file, fns] of Object.entries(GUARDED)) {
  const lines = read(file).split(/\r?\n/);
  for (const fn of fns) {
    const i = lines.findIndex((l) => new RegExp(`^(local )?function ${fn.replace(".", "\\.")}\\(`).test(l));
    if (i < 0) problems.push(`${file}: ${fn} not found`);
    else if (!/ns\.DemoBlocks\(/.test(lines[i + 1] || "")) problems.push(`${file}: ${fn} doesn't start with ns.DemoBlocks`);
  }
}
const CALLS = /\b(SendChatMessage|SendAddonMessage|InviteUnit|LFGBrowseUtil_GetInviteActionForResult|ApplyToGroup|SendTell|ChatFrame_SendTell|RollOnLoot|ConfirmLootRoll|SendWho|JoinTemporaryChannel)\b|C_LFGList\.(Search|CreateListing|UpdateListing|RemoveListing)\b/;
for (const f of fs.readdirSync(dir).filter((n) => n.endsWith(".lua"))) {
  if (GUARDED[f]) continue;
  read(f).split(/\r?\n/).forEach((l, i) => {
    if (CALLS.test(l.replace(/--.*$/, ""))) problems.push(`${f}:${i + 1}: an invite or message outside the guarded actions`);
  });
}

// Assigning one of the game's globals, even to itself, taints it (Escape stops working): add your own key instead.
for (const f of fs.readdirSync(dir).filter((n) => n.endsWith(".lua")))
  read(f).split(/\r?\n/).forEach((l, i) => {
    const m = l.match(/^\s*([A-Za-z_]\w*)\s*=\s*\1\s+or\b/);
    if (m && /^[A-Z]/.test(m[1]) && !/^DraftPick/.test(m[1])) problems.push(`${f}:${i + 1}: assigns the game's global ${m[1]}`);
  });

const ver = (v) => v.split(".").map(Number);
const newer = (a, b) => { const x = ver(a), y = ver(b); for (let i = 0; i < 3; i++) if (x[i] !== y[i]) return x[i] > y[i]; return false; };
const wn = read("WhatsNew.lua");
const entries = [...wn.matchAll(/\{\s*v\s*=\s*"([^"]*)",([\s\S]*?)\}/g)].map((m) => ({ v: m[1], lines: [...m[2].matchAll(/"((?:[^"\\]|\\.)*)"/g)].map((x) => x[1]) }));
if (!entries.length) problems.push("WhatsNew.lua: no entries");
entries.forEach((e, i) => {
  if (!/^\d+\.\d+\.\d+$/.test(e.v)) problems.push(`WhatsNew.lua: version ${e.v} isn't X.Y.Z`);
  if (i && !newer(entries[i - 1].v, e.v)) problems.push(`WhatsNew.lua: ${e.v} isn't older than ${entries[i - 1].v}`);
  e.lines.forEach((l) => { if (l.length > 90) problems.push(`WhatsNew.lua ${e.v}: line over 90 characters: ${l}`); });
});
const changelog = fs.readFileSync(path.join(dir, "..", "CHANGELOG.md"), "utf8");
const released = (changelog.match(/^## \[(\d+\.\d+\.\d+)\]/m) || [])[1];
const unreleased = /^## \[Unreleased\]\s*\n\s*###/m.test(changelog);
if (entries[0] && released && newer(entries[0].v, released) && !unreleased)
  problems.push(`WhatsNew.lua: ${entries[0].v} is newer than the changelog's ${released} and nothing is unreleased`);

// 4. Demo items never reach the game's item tooltip (other addons add the player's own data there):
//    the demo files call no item-tooltip setter, and the Group goals window's tooltip skips SetHyperlink for them.
const ITEM_TIP = /:(SetHyperlink|SetItemByID|SetBagItem)\(/;
for (const f of ["Demo.lua", "DemoTour.lua"]) {
  read(f).split(/\r?\n/).forEach((l, i) => {
    if (ITEM_TIP.test(l.replace(/--.*$/, ""))) problems.push(`${f}:${i + 1}: a demo tooltip through the game's item tooltip`);
  });
}
if (!/about\.demo then[\s\S]*?else GameTooltip:SetHyperlink/.test(read("GroupWindow.lua"))) problems.push("GroupWindow.lua: the tooltip must write demo items itself (no SetHyperlink)");
const toc = read(path.basename(path.resolve(dir)) + ".toc");
const outside = toc.replace(/#@do-not-package@[\s\S]*?#@end-do-not-package@/g, "");
if (/DemoShots/.test(outside)) problems.push("TOC: DemoShots.lua outside the #@do-not-package@ block");

for (const p of problems) console.log("FAIL " + p);
console.log(problems.length ? "check-demo: NOT OK" : `check-demo: OK (${Object.values(GUARDED).flat().length} guarded actions, ${entries.length} What's new entries)`);
process.exit(problems.length ? 1 : 0);
