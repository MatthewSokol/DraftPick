// The approval page for a CurseForge description update: the live text (HTML, as the site stores it) against the
// README, one row per changed section. Writes index.html (the page) and new.md (the text to paste).
//   node tools/cf-desc-plan.js <live.html> <out dir> <plan id> <"read at" time>
const fs = require("fs"), path = require("path"), crypto = require("crypto");
const [live, out, planId, readAt] = process.argv.slice(2);
const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
const flat = s => s.replace(/\s+/g, " ").replace(/…/g, "...").trim();

// Both sides become blocks, { h: heading level or 0, t: Markdown }: one per paragraph, heading and list item.
function fromHtml(html) {
    const blocks = [], lists = []; let cur = "", h = 0, mark = "";
    const flush = () => { const t = flat(cur); if (t) blocks.push({ h, t: h ? "#".repeat(h) + " " + t : mark + t }); if (t && !h) mark = ""; cur = ""; h = 0; };
    const ent = s => s.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, "&");
    for (const m of html.matchAll(/<(\/?)([a-z0-9]+)([^>]*)>|([^<]+)/g)) {
        if (m[4]) { cur += ent(m[4]); continue; }
        const end = m[1] === "/", tag = m[2];
        if (tag === "strong") cur += "**"; else if (tag === "em") cur += "*"; else if (tag === "code") cur += "`";
        else if (tag === "a") cur += end ? "](" + lists.link + ")" : (lists.link = (m[3].match(/href="([^"]*)"/) || [])[1], "[");
        else if (/^h[1-6]$/.test(tag)) { if (end) { h = +tag[1]; flush(); } else flush(); }
        else if (tag === "ul" || tag === "ol") { flush(); if (end) lists.pop(); else lists.push({ ol: tag === "ol", n: 0 }); }
        else if (tag === "li") { flush(); if (!end) { const l = lists[lists.length - 1]; mark = "   ".repeat(lists.length - 1) + (l.ol ? ++l.n + ". " : "- "); } }
        else if (tag === "p") flush();
        else if (tag === "blockquote") { flush(); if (!end) mark = "> "; }
        else throw Error("unexpected tag " + tag);
    }
    flush(); return blocks;
}
function fromReadme(md) {
    md = md.replace(/\r\n/g, "\n").replace(/^# .*\n/, "").replace(/<!-- screenshots:[\s\S]*?<!-- \/screenshots -->\n?/, "").replace(/<!--[\s\S]*?-->\n?/g, "");
    const blocks = []; let cur = null, inList = false;
    for (const line of md.split("\n")) {
        const head = line.match(/^(#+) /), item = line.match(/^(\s*)(?:- |\d+\. |> )/);
        if (!line.trim()) { cur = null; }
        else if (head) { blocks.push({ h: head[1].length, t: flat(line) }); cur = null; inList = false; }
        else if (item) { cur = { h: 0, t: item[1] + line.trim() }; blocks.push(cur); inList = true; }
        else if (cur) cur.t += " " + line.trim();
        else { cur = { h: 0, t: (inList && /^\s/.test(line) ? "   " : "") + line.trim() }; if (!/^\s/.test(line)) inList = false; blocks.push(cur); }
    }
    return blocks.map(b => ({ h: b.h, t: b.t.match(/^\s*/)[0] + flat(b.t) }));
}
const key = b => flat(b.t);
function lcs(a, b, eq) { // [kind, item]: " " both, "-" old only, "+" new only
    const L = Array.from({ length: a.length + 1 }, () => new Uint16Array(b.length + 1)), o = [];
    for (let i = a.length - 1; i >= 0; i--) for (let j = b.length - 1; j >= 0; j--) L[i][j] = eq(a[i], b[j]) ? L[i + 1][j + 1] + 1 : Math.max(L[i + 1][j], L[i][j + 1]);
    let i = 0, j = 0;
    while (i < a.length || j < b.length) {
        if (i < a.length && j < b.length && eq(a[i], b[j])) { o.push([" ", b[j]]); i++; j++; }
        else if (i < a.length && (j >= b.length || L[i + 1][j] >= L[i][j + 1])) o.push(["-", a[i++]]);
        else o.push(["+", b[j++]]);
    }
    return o;
}
function sections(blocks) {
    const s = [{ name: "Opening", blocks: [] }];
    for (const b of blocks) { if (b.h === 2) s.push({ name: b.t.slice(3), blocks: [] }); s[s.length - 1].blocks.push(b); }
    return s;
}
const words = s => s.split(/(\s+)/).filter(Boolean);
function mark(oldT, newT) {
    const d = lcs(words(oldT), words(newT), (x, y) => x === y);
    const side = (k, tag) => { let h = "", on = false; for (const [c, w] of d) { if (c !== " " && c !== k) continue; if ((c === k) !== on) { h += on ? `</${tag}>` : `<${tag}>`; on = !on; } h += esc(w); } return h + (on ? `</${tag}>` : ""); };
    return [side("-", "del"), side("+", "ins")];
}
const like = (a, b) => { const x = new Set(words(a).filter(w => w.trim())), y = words(b).filter(w => w.trim()); return y.filter(w => x.has(w)).length / Math.max(x.size, y.length); };

const oldS = sections(fromHtml(fs.readFileSync(live, "utf8"))), newB = fromReadme(fs.readFileSync("README.md", "utf8")), newS = sections(newB);
const rows = [];
for (const name of [...new Set([...newS, ...oldS].map(s => s.name))]) {
    const o = oldS.find(s => s.name === name), n = newS.find(s => s.name === name);
    const d = lcs(o ? o.blocks : [], n ? n.blocks : [], (a, b) => key(a) === key(b));
    if (!d.some(([c]) => c !== " ")) continue;
    const pairs = []; let gone = [], added = [];
    const close = () => {
        for (const a of added) { const i = gone.findIndex(g => like(g.t, a.t) > 0.35); pairs.push(i < 0 ? ["", a.t] : [gone.splice(i, 1)[0].t, a.t]); }
        for (const g of gone) pairs.push([g.t, ""]);
        gone = []; added = [];
    };
    for (const [c, b] of d) c === " " ? close() : (c === "-" ? gone : added).push(b);
    close();
    rows.push({ id: "1." + (rows.length + 1), name, kind: !o ? "New section" : !n ? "Removed" : `${pairs.length} change${pairs.length > 1 ? "s" : ""}`, pairs, v: crypto.createHash("sha256").update(JSON.stringify(pairs)).digest("hex").slice(0, 10) });
}
const text = newB.map((b, i) => (i && !(/^\s*(- |\d+\. )/.test(b.t) && /^\s*(- |\d+\. )/.test(newB[i - 1].t)) ? "\n" : "") + b.t).join("\n") + "\n";
const cell = (label, cls, html) => html ? `<div class="ol">${label}</div><pre class="${cls}">${html}</pre>` : "";
const body = rows.map(r => `<tr data-id="${r.id}" data-v="${r.v}"><td class="tick"><input type="checkbox" id="t${r.id.replace(".", "_")}" aria-label="Approve ${r.id}"></td><td class="id">${r.id}<span>${esc(r.name)}</span><i>${r.kind}</i></td><td class="what">${r.pairs.map(([o, n]) => {
    const [a, b] = o && n ? mark(o, n) : [esc(o), esc(n)];
    return `<div class="pair">${cell(o && n ? "Live now" : "Live now, removed", "old", a)}${cell(o ? "New" : "Added", "new", b)}</div>`; }).join("")}<span class="err" hidden>Not saved yet: retrying</span></td></tr>`).join("\n");
const page = fs.readFileSync(path.join(__dirname, "cf-desc-plan.tpl.html"), "utf8");
const fill = { ROWS: body, IDS: rows.map(r => r.id).join(","), PLAN: planId, READ: esc(readAt), COUNT: String(rows.length), FULL: esc(text) };
fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, "index.html"), page.replace(/\{\{(\w+)\}\}/g, (_, k) => fill[k]));
fs.writeFileSync(path.join(out, "new.md"), text);
for (const r of rows) console.log(r.id, r.name, "|", r.kind, r.v);
console.log("new text", text.length, "characters");
