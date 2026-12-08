#!/usr/bin/env node
// Checks an addon folder's TOC: the interface number is set, every file it lists
// exists, and every .lua/.xml file in the folder is listed (an unlisted file never loads).
// Usage: node tools/check-toc.js <AddonFolder>
const fs = require("fs");
const path = require("path");

const dir = process.argv[2];
if (!dir) { console.error("usage: check-toc.js <AddonFolder>"); process.exit(2); }
const name = path.basename(path.resolve(dir));
const tocPath = path.join(dir, name + ".toc");
if (!fs.existsSync(tocPath)) { console.error("FAIL missing " + tocPath); process.exit(1); }

const lines = fs.readFileSync(tocPath, "utf8").split(/\r?\n/);
const problems = [];
if (!lines.some((l) => /^## Interface:\s*\d+/.test(l))) problems.push("no ## Interface line");

const listed = lines.map((l) => l.trim()).filter((l) => l && !l.startsWith("#"))
  .map((l) => l.replace(/\\/g, "/"));
for (const f of listed) {
  if (!fs.existsSync(path.join(dir, f))) problems.push("listed but missing: " + f);
}

function walk(d, rel) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const r = rel ? rel + "/" + e.name : e.name;
    if (e.isDirectory()) walk(path.join(d, e.name), r);
    else if (/\.(lua|xml)$/i.test(e.name) && !listed.includes(r)) problems.push("not in TOC: " + r);
  }
}
walk(dir, "");

if (problems.length) { problems.forEach((p) => console.error("FAIL " + p)); process.exit(1); }
console.log("OK " + tocPath + ": " + listed.length + " files");
