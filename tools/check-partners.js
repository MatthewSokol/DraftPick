#!/usr/bin/env node
// Every addon Draft Pick listens to (ns.HEAR in Listen.lua) is named and linked in README.md, which is also
// the CurseForge page. Nokkan's Group Finder's author asked for it; the others get the same.
const fs = require("fs");
const lua = fs.readFileSync("DraftPick/Listen.lua", "utf8"), readme = fs.readFileSync("README.md", "utf8");
const list = lua.slice(lua.indexOf("ns.HEAR = {"), lua.indexOf("\nlocal state"));
const addons = [...list.matchAll(/name = "([^"]+)"[\s\S]*?url = "([^"]+)"/g)];
const names = [...list.matchAll(/\{ key = /g)].length;
const missing = addons.filter(([, name, url]) => !readme.includes(`[${name}](${url})`)).map((m) => m[1]);
if (!names || addons.length !== names) missing.push(`(${names} addons, ${addons.length} with a url)`);
if (missing.length) { console.error("FAIL not named and linked in README.md: " + missing.join(", ")); process.exit(1); }
console.log(`OK README.md names and links all ${names} addons Draft Pick listens to`);
