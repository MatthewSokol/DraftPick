// The check page after a CurseForge update (wow-mod-seo curseforge-ui.md, section 4): rows proved on the live page are
// ticked already, the rest are the user's. Writes docs/cf-check/index.html. The rows are this update's.
const fs = require("fs"), path = require("path");
const URL_ = "https://www.curseforge.com/wow/addons/draft-pick";
const rows = [
    ["1 Your approved changes (already checked on the public page)"],
    ["1.1", 1, "<b>Opening:</b> the early development note is gone."],
    ["1.2", 1, "<b>Features:</b> DP listings, ranking by goals, several dungeons. The reply example says \"We're only doing Wailing Caverns right now.\""],
    ["1.3", 1, "<b>Forming a group:</b> right-click a row to whisper, invite or message."],
    ["1.4", 1, "<b>Joining a group:</b> My role, and groups with no seat for you at the bottom."],
    ["1.5", 1, "<b>Draft Pick listings:</b> the new section shows."],
    ["1.6", 1, "<b>Wishlists and goals:</b> the new section shows, and Goal Getter is a link."],
    ["1.7", 1, "<b>Advanced features:</b> Look only is there; the old goals editor's text is gone."],
    ["1.8", 1, "<b>Commands:</b> <code>/draft group</code>, <code>/draft wishlist</code> and <code>{need}</code>."],
    ["1.9", 1, "<b>Feature status:</b> goals and dungeon lists."],
    ["2 For you, in an incognito window"],
    ["2.1", 0, `Open <a href="${URL_}" target="_blank" rel="noopener">${URL_}</a>. The description reads well from top to bottom: headings, bold text, lists and commands, with no stray symbols such as ** or ##.`],
    ["2.2", 0, "In Wishlists and goals, the <b>Goal Getter</b> link opens Goal Getter's page."],
    ["2.3", 0, "The Files tab lists <b>Draft Pick 1.6.0</b> as a Release."],
];
const body = rows.map(r => r.length === 1 ? `<tr class="head"><td colspan="3"><h2>${r[0]}</h2></td></tr>` : `<tr data-id="${r[0]}"><td class="tick"><input type="checkbox" id="c${r[0]}" aria-label="Checked ${r[0]}"${r[1] ? " checked" : ""}></td><td class="id">${r[0]}${r[1] ? "<span>Checked by Claude</span>" : ""}</td><td class="what">${r[2]}
<div class="fb">${[["", "No problem"], ["fixed", "Manually fixed"], ["again", "Try again"]].map(([v, t]) => `<label><input type="radio" name="r${r[0]}" value="${v}"${v ? "" : " checked"}> ${t}</label>`).join("")}</div>
<textarea id="n${r[0]}" rows="1" aria-label="Notes for ${r[0]}" placeholder="Notes: what you saw, or how you fixed it"></textarea><span class="err" hidden>Not saved yet: retrying</span></td></tr>`).join("\n");
const out = path.join(__dirname, "../docs/cf-check/index.html");
fs.writeFileSync(out, fs.readFileSync(path.join(__dirname, "cf-check.tpl.html"), "utf8").replace("{{ROWS}}", () => body));
