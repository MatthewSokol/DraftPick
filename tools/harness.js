// Runs smoke scripts against Draft Pick's Lua files in a Lua 5.3 VM (fengari) with stubbed WoW API. Each
// script gets a fresh VM: tools/wowstub.lua runs first, then the script, which loads the files it needs with
// LOAD_FILES({ "Items.lua", ... }, ns) and then fires events and fills tooltips.
//
//   node tools/harness.js tools/smoke-tooltip-reentry.lua
//
// Exits 1 if any line starts with ERROR, FAIL, LOAD ERROR, COMPILE ERROR or HARNESS.
// Setup once: (cd tools && npm install)
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");
const fs = require("fs"), path = require("path");

const root = path.join(__dirname, "..");
const addon = "DraftPick";
const dir = path.join(root, addon);
const BAD = /^(ERROR|FAIL|LOAD ERROR|COMPILE ERROR|HARNESS)/;
let failures = 0, checks = 0;

function out(line) {
  if (BAD.test(line)) failures++;
  if (/^(ok|FAIL)/.test(line)) checks++;
  console.log(line);
}

function runScript(script) {
  console.log(`\n=== ${path.relative(root, script)}`);
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  lua.lua_pushjsfunction(L, (L) => {
    const n = lua.lua_gettop(L), parts = [];
    for (let i = 1; i <= n; i++) { parts.push(to_jsstring(lauxlib.luaL_tolstring(L, i))); lua.lua_pop(L, 1); }
    out(parts.join("\t"));
    return 0;
  });
  lua.lua_setglobal(L, to_luastring("print"));
  // ADDON_SRC["Items.lua"] = "..." for every .lua file in the addon folder
  lua.lua_newtable(L);
  for (const f of fs.readdirSync(dir).filter((f) => f.endsWith(".lua"))) {
    lua.lua_pushstring(L, to_luastring(fs.readFileSync(path.join(dir, f), "utf8")));
    lua.lua_setfield(L, -2, to_luastring(f));
  }
  lua.lua_setglobal(L, to_luastring("ADDON_SRC"));
  lua.lua_pushstring(L, to_luastring(addon));
  lua.lua_setglobal(L, to_luastring("ADDON_NAME"));
  for (const [file, name] of [[path.join(__dirname, "wowstub.lua"), "wowstub"], [script, path.basename(script)]]) {
    const src = fs.readFileSync(file, "utf8");
    if (lauxlib.luaL_loadbuffer(L, to_luastring(src), null, to_luastring("@" + name)) !== 0 || lua.lua_pcall(L, 0, 0, 0) !== 0) {
      out("HARNESS ERROR " + name + ": " + lua.lua_tojsstring(L, -1));
      lua.lua_pop(L, 1);
      return;
    }
  }
}

const scripts = process.argv.slice(2);
if (!scripts.length) { console.error("usage: node tools/harness.js <smoke script>..."); process.exit(2); }
scripts.forEach(runScript);
console.log(`\n${checks} checks, ${failures} failure(s)`);
if (!checks) { console.log("FAIL no checks ran"); process.exit(1); }
process.exit(failures ? 1 : 0);
