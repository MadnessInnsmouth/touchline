// Touchline Leagues: a small client for the league server. No framework, no
// build step. Every bit of text from the server goes in through textContent,
// never innerHTML.
"use strict";

const app = document.getElementById("app");
const store = {
  // { leagueId: { token, name } }
  get leagues() { try { return JSON.parse(localStorage.getItem("tl.leagues") || "{}"); } catch { return {}; } },
  save(id, token, name) { const all = this.leagues; all[id] = { token, name }; localStorage.setItem("tl.leagues", JSON.stringify(all)); },
  forget(id) { const all = this.leagues; delete all[id]; localStorage.setItem("tl.leagues", JSON.stringify(all)); },
  token(id) { return (this.leagues[id] || {}).token; },
};
let catalog = null;
let options = null;

// ---------- helpers ----------

function h(tag, attrs = {}, ...children) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v === false || v == null) continue;
    if (k.startsWith("on")) el.addEventListener(k.slice(2), v);
    else if (k === "text") el.textContent = v;
    else el.setAttribute(k, v === true ? "" : v);
  }
  for (const c of children.flat()) {
    if (c == null || c === false) continue;
    el.append(c instanceof Node ? c : document.createTextNode(String(c)));
  }
  return el;
}

function toast(message) {
  const t = document.getElementById("toast");
  t.textContent = message;
  t.classList.add("show");
  clearTimeout(toast.timer);
  toast.timer = setTimeout(() => t.classList.remove("show"), 3500);
}

async function api(path, { method = "GET", body, leagueId } = {}) {
  const headers = { "Accept": "application/json" };
  const token = leagueId && store.token(leagueId);
  if (token) headers["Authorization"] = "Bearer " + token;
  if (body !== undefined) headers["Content-Type"] = "application/json";
  const res = await fetch(path, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || ("Request failed (" + res.status + ")"));
  return data;
}

function render(...nodes) {
  app.replaceChildren(...nodes.filter(n => n != null && n !== false));
  app.focus();
}

function fail(err) { toast(err.message || String(err)); }

async function loadCatalog() {
  if (!catalog) catalog = await api("/api/catalog");
  return catalog;
}

async function loadOptions() {
  if (!options) options = await api("/api/options");
  return options;
}

// A club picker: a search box that narrows a native select, grouped by league.
function clubPicker(id, labelText) {
  const select = h("select", { id, required: true });
  const search = h("input", { type: "text", id: id + "-search", placeholder: "Search clubs", autocomplete: "off" });
  function fill(filter) {
    const f = (filter || "").toLowerCase();
    const groups = new Map();
    for (const c of catalog) {
      if (f && !(c.name.toLowerCase().includes(f) || c.league.toLowerCase().includes(f) || c.country.toLowerCase().includes(f))) continue;
      const g = c.country + " · " + c.league;
      if (!groups.has(g)) groups.set(g, []);
      groups.get(g).push(c);
    }
    select.replaceChildren(...[...groups].map(([g, clubs]) =>
      h("optgroup", { label: g }, clubs.map(c => h("option", { value: c.key, text: c.name + " (" + c.squadRating + ")" })))));
  }
  search.addEventListener("input", () => fill(search.value));
  fill("");
  return h("div", {},
    h("label", { for: id + "-search", text: labelText + ": search" }), search,
    h("label", { for: id, text: labelText }), select);
}

const nice = s => s.replace(/([A-Z])/g, " $1").replace(/^./, c => c.toUpperCase());

// ---------- home ----------

async function home() {
  await loadCatalog();
  const mine = Object.entries(store.leagues);
  const createForm = h("form", { onsubmit: async e => {
      e.preventDefault();
      const f = e.target;
      try {
        const r = await api("/api/leagues", { method: "POST", body: {
          leagueName: f.leagueName.value, managerName: f.managerName.value, clubKey: f.createClub.value,
          legs: Number(f.legs.value), roundDeadlineHours: Number(f.deadline.value) } });
        store.save(r.leagueId, r.token, f.leagueName.value);
        location.hash = "#/league/" + r.leagueId;
      } catch (err) { fail(err); }
    } },
    h("label", { for: "leagueName", text: "League name" }), h("input", { type: "text", id: "leagueName", name: "leagueName", required: true, maxlength: 40 }),
    h("label", { for: "managerName", text: "Your manager name" }), h("input", { type: "text", id: "managerName", name: "managerName", required: true, maxlength: 40 }),
    clubPicker("createClub", "Your club"),
    h("label", { for: "legs", text: "Format" }),
    h("select", { id: "legs", name: "legs" }, h("option", { value: "2", text: "Home and away" }), h("option", { value: "1", text: "Play each club once" })),
    h("label", { for: "deadline", text: "Play a round automatically after" }),
    h("select", { id: "deadline", name: "deadline" },
      h("option", { value: "24", text: "24 hours" }), h("option", { value: "12", text: "12 hours" }),
      h("option", { value: "48", text: "48 hours" }), h("option", { value: "168", text: "a week" }),
      h("option", { value: "0", text: "never: only when everyone is ready" })),
    h("button", { type: "submit", text: "Create league" }));

  const joinForm = h("form", { onsubmit: async e => {
      e.preventDefault();
      const f = e.target;
      try {
        const r = await api("/api/join", { method: "POST", body: {
          inviteCode: f.inviteCode.value, managerName: f.joinName.value, clubKey: f.joinClub.value } });
        store.save(r.leagueId, r.token, "League " + r.inviteCode);
        location.hash = "#/league/" + r.leagueId;
      } catch (err) { fail(err); }
    } },
    h("label", { for: "inviteCode", text: "Invite code" }), h("input", { type: "text", id: "inviteCode", name: "inviteCode", required: true, maxlength: 6, autocapitalize: "characters" }),
    h("label", { for: "joinName", text: "Your manager name" }), h("input", { type: "text", id: "joinName", name: "joinName", required: true, maxlength: 40 }),
    clubPicker("joinClub", "Your club"),
    h("button", { type: "submit", text: "Join league" }));

  render(
    h("h1", { text: "Your leagues" }),
    mine.length ? h("ul", {}, mine.map(([id, l]) => h("li", {}, h("a", { href: "#/league/" + id, text: l.name })))) :
      h("p", { class: "muted", text: "None yet. Create one and send your friends the invite code, or join theirs." }),
    h("h2", { text: "Join a league" }), h("div", { class: "card" }, joinForm),
    h("h2", { text: "Create a league" }), h("div", { class: "card" }, createForm),
    h("p", { class: "muted", text: "Your manager login is kept in this browser. Lose it and you lose your club, so don't clear site data mid-season." }));
}

// ---------- league ----------

let currentTab = "table";

async function league(id) {
  let L;
  try { L = await api("/api/leagues/" + id, { leagueId: id }); } catch (err) { render(h("p", { text: err.message }), h("a", { href: "#/", text: "Back" })); return; }
  if (L.me) store.save(id, store.token(id), L.name);
  const me = L.me;
  const status = L.status === "lobby" ? "Waiting to start" :
    L.status === "finished" ? "Season over" : "Round " + L.currentRound + " of " + L.totalRounds;

  const header = h("div", {},
    h("h1", { text: L.name }),
    h("p", {}, h("span", { class: "pill", text: status }),
      L.roundDeadline ? h("span", { class: "muted", text: "  Plays by " + new Date(L.roundDeadline).toLocaleString() }) : null),
    me && L.inviteCode ? h("p", {}, "Invite code: ", h("span", { class: "code", text: L.inviteCode })) : null);

  const tabs = [["table", "Table"], ["fixtures", "Fixtures"], ["managers", "Managers"]];
  if (me) tabs.splice(1, 0, ["team", "My team"]);
  if (me && me.isHost && L.status === "lobby") tabs.push(["setup", "Setup"]);
  if (!tabs.some(t => t[0] === currentTab)) currentTab = "table";

  const body = h("div", {});
  const tabBar = h("div", { class: "tabs", role: "tablist" }, tabs.map(([k, label]) =>
    h("button", { role: "tab", "aria-selected": String(k === currentTab), type: "button", text: label,
                  onclick: () => { currentTab = k; league(id); } })));

  const actions = h("div", {});
  if (me && L.status === "running") {
    actions.append(h("button", { type: "button", text: me.ready ? "Not ready" : "Ready for round " + L.currentRound,
      class: me.ready ? "secondary" : "", onclick: async () => {
        try { await api("/api/leagues/" + id + "/ready", { method: "POST", body: { ready: !me.ready }, leagueId: id }); league(id); }
        catch (err) { fail(err); } } }));
    if (me.isHost) actions.append(h("button", { type: "button", class: "secondary", text: "Play round now", onclick: async () => {
        if (!confirm("Play round " + L.currentRound + " now, ready or not?")) return;
        try { await api("/api/leagues/" + id + "/play", { method: "POST", leagueId: id }); league(id); } catch (err) { fail(err); } } }));
  }

  render(header, actions, tabBar, body);

  if (currentTab === "table") body.append(tableView(L));
  if (currentTab === "fixtures") body.append(fixturesView(L));
  if (currentTab === "managers") body.append(managersView(L));
  if (currentTab === "team") body.append(await teamView(L));
  if (currentTab === "setup") body.append(await setupView(L));
}

function tableView(L) {
  return h("table", {},
    h("caption", { class: "muted", text: "League table" }),
    h("thead", {}, h("tr", {}, ["#", "Club", "P", "W", "D", "L", "GD", "Pts"].map(t => h("th", { scope: "col", text: t })))),
    h("tbody", {}, L.table.map((r, i) => h("tr", { class: L.me && r.clubId === L.me.clubId ? "mine" : "" },
      h("td", { text: i + 1 }),
      h("td", {}, r.clubName, r.managerName ? h("span", { class: "muted", text: " (" + r.managerName + ")" }) : null),
      [r.played, r.won, r.drawn, r.lost, (r.goalDifference > 0 ? "+" : "") + r.goalDifference, r.points].map(v => h("td", { text: v }))))));
}

function fixturesView(L) {
  if (!L.fixtures.length) return h("p", { class: "muted", text: "Fixtures are drawn when the host starts the league." });
  const rounds = new Map();
  for (const f of L.fixtures) { if (!rounds.has(f.round)) rounds.set(f.round, []); rounds.get(f.round).push(f); }
  return h("div", {}, [...rounds].map(([round, list]) => h("section", {},
    h("h2", { text: "Round " + round + (round === L.currentRound && L.status === "running" ? " (next)" : "") }),
    h("ul", {}, list.map(f => h("li", {},
      f.homeGoals == null ? f.homeName + " v " + f.awayName :
        h("a", { href: "#/match/" + L.id + "/" + f.id, text: f.homeName + " " + f.homeGoals + "–" + f.awayGoals + " " + f.awayName })))))));
}

function managersView(L) {
  const managed = new Set(L.managers.map(m => m.clubId));
  return h("div", {},
    h("ul", {}, L.managers.map(m => h("li", {}, m.name + " · " + m.clubName + (m.isHost ? " · host" : ""),
      L.status === "running" ? h("span", { class: m.ready ? "ok" : "warn", text: m.ready ? "  ready" : "  not ready" }) : null))),
    h("h2", { text: "Computer clubs" }),
    h("ul", {}, L.clubs.filter(c => !managed.has(c.id)).map(c => h("li", { text: c.name + " · " + c.league }))));
}

async function teamView(L) {
  const id = L.id;
  const [squad, opts] = await Promise.all([api("/api/leagues/" + id + "/squad", { leagueId: id }), loadOptions()]);
  const t = squad.tactics;
  const byId = new Map(squad.players.map(p => [p.id, p]));
  const available = squad.players.filter(p => p.available);
  const playerLabel = p => p.shortName + " · " + p.positions.join("/") + " · " + p.overall + " · fit " + p.fitness + "%";

  const form = h("form", {});
  const sel = (name, label, values, current) => h("div", {},
    h("label", { for: "t-" + name, text: label }),
    h("select", { id: "t-" + name, name }, values.map(v => h("option", { value: v, selected: v === current, text: nice(v) }))));

  const formationSelect = sel("formation", "Formation", opts.formations, t.formation);
  // A named style fills in the five instructions; they can still be tuned.
  const styles = opts.playStyles || [];
  const matching = styles.find(s => s.mentality === t.mentality && s.pressing === t.pressing &&
    s.tempo === t.tempo && s.width === t.width && s.passingStyle === t.passingStyle);
  const styleNote = h("p", { class: "hint", text: matching ? matching.summary + " Needs: " + matching.needs : "Custom instructions." });
  const styleSelect = h("div", {},
    h("label", { for: "t-playStyle", text: "Play style" }),
    h("select", { id: "t-playStyle", name: "playStyle" },
      [h("option", { value: "", selected: !matching, text: "Custom" })].concat(
        styles.map(s => h("option", { value: s.id, selected: matching && matching.id === s.id, text: s.name })))),
    styleNote);
  form.append(styleSelect);
  styleSelect.querySelector("select").addEventListener("change", e => {
    const s = styles.find(x => x.id === e.target.value);
    if (!s) { styleNote.textContent = "Custom instructions."; return; }
    for (const key of ["mentality", "pressing", "tempo", "width", "passingStyle"]) form[key].value = s[key];
    styleNote.textContent = s.summary + " Needs: " + s.needs;
  });
  form.append(formationSelect,
    sel("mentality", "Mentality", opts.mentalities, t.mentality),
    sel("pressing", "Pressing", opts.pressing, t.pressing),
    sel("tempo", "Tempo", opts.tempos, t.tempo),
    sel("width", "Width", opts.widths, t.width),
    sel("passingStyle", "Passing", opts.passingStyles, t.passingStyle));

  const xiBox = h("fieldset", {}, h("legend", { text: "Starting eleven" }));
  for (let i = 0; i < 11; i++) {
    const pos = t.positions[i] || "";
    const s = h("select", { id: "xi-" + i, name: "xi" }, available.map(p =>
      h("option", { value: p.id, selected: t.startingXI[i] === p.id, text: playerLabel(p) })));
    xiBox.append(h("div", { class: "slot" }, h("label", { for: "xi-" + i, text: pos }), s));
  }
  const subsBox = h("fieldset", {}, h("legend", { text: "Substitutes (up to 7)" }),
    available.map(p => h("label", { class: "check" },
      h("input", { type: "checkbox", name: "sub", value: p.id, checked: t.substitutes.includes(p.id) }), playerLabel(p))));
  // The slots take the positions of whichever formation is chosen.
  formationSelect.querySelector("select").addEventListener("change", e => {
    const positions = opts.formationPositions[e.target.value] || [];
    xiBox.querySelectorAll(".slot label").forEach((label, i) => { label.textContent = positions[i] || ""; });
  });
  form.append(h("h2", { text: "Lineup" }),
    xiBox, subsBox,
    h("button", { type: "submit", text: "Save team" }));

  form.addEventListener("submit", async e => {
    e.preventDefault();
    const xi = [...form.querySelectorAll("select[name=xi]")].map(s => s.value);
    const subs = [...form.querySelectorAll("input[name=sub]:checked")].map(c => c.value).filter(v => !xi.includes(v));
    try {
      await api("/api/leagues/" + id + "/tactics", { method: "PUT", leagueId: id, body: {
        formation: form.formation.value, mentality: form.mentality.value, pressing: form.pressing.value,
        tempo: form.tempo.value, width: form.width.value, passingStyle: form.passingStyle.value,
        startingXI: xi, substitutes: subs.slice(0, 7) } });
      toast("Team saved.");
      league(id);
    } catch (err) { fail(err); }
  });

  const out = squad.players.filter(p => !p.available);
  const next = squad.nextFixture;
  return h("div", {},
    next ? h("p", {}, "Next: ", h("strong", { text: next.homeName + " v " + next.awayName })) : null,
    form,
    out.length ? h("div", {}, h("h2", { text: "Unavailable" }), h("ul", {}, out.map(p => h("li", { text: p.name + ": " + p.status })))) : null,
    h("h2", { text: "Squad" }),
    h("table", {},
      h("thead", {}, h("tr", {}, ["Player", "Pos", "Ovr", "Age", "Fit", "Apps", "Gls"].map(x => h("th", { scope: "col", text: x })))),
      h("tbody", {}, squad.players.map(p => h("tr", {},
        h("td", { text: p.name }), h("td", { text: p.positions.join("/") }),
        [p.overall, p.age, p.fitness + "%", p.appearances, p.goals].map(v => h("td", { text: v })))))));
}

async function setupView(L) {
  await loadCatalog();
  const id = L.id;
  const managed = new Set(L.managers.map(m => m.clubId));
  const picker = clubPicker("aiClub", "Add a computer club");
  return h("div", {},
    h("p", { text: "Send your friends the invite code. Fill the rest of the league with clubs the computer runs, then start." }),
    h("p", { class: "muted", text: L.clubs.length + " clubs so far (at most 24)." }),
    h("ul", {}, L.clubs.filter(c => !managed.has(c.id)).map(c => h("li", {}, c.name + " ",
      h("button", { type: "button", class: "danger", text: "Remove", "aria-label": "Remove " + c.name, onclick: async () => {
        try { await api("/api/leagues/" + id + "/clubs/" + c.id, { method: "DELETE", leagueId: id }); league(id); } catch (err) { fail(err); } } })))),
    picker,
    h("button", { type: "button", class: "secondary", text: "Add club", onclick: async () => {
      try { await api("/api/leagues/" + id + "/clubs", { method: "POST", leagueId: id, body: { clubKeys: [document.getElementById("aiClub").value] } }); league(id); }
      catch (err) { fail(err); } } }),
    h("h2", { text: "Ready?" }),
    h("button", { type: "button", text: "Start the league", onclick: async () => {
      if (!confirm("Start now? Nobody can join once it starts.")) return;
      try { await api("/api/leagues/" + id + "/start", { method: "POST", leagueId: id }); currentTab = "fixtures"; league(id); }
      catch (err) { fail(err); } } }));
}

// ---------- match ----------

async function match(leagueId, fixtureId) {
  let m;
  try { m = await api("/api/leagues/" + leagueId + "/matches/" + fixtureId, { leagueId }); } catch (err) { fail(err); return; }
  const f = m.fixture;
  const back = h("a", { href: "#/league/" + leagueId, text: "Back to the league" });
  if (!m.played) { render(back, h("h1", { text: f.homeName + " v " + f.awayName }), h("p", { text: "Not played yet." })); return; }
  const s = (k, label, fmt = v => v) => h("tr", {}, h("td", { text: fmt(m.homeStats[k]) }), h("th", { scope: "row", text: label }), h("td", { text: fmt(m.awayStats[k]) }));
  render(back,
    h("h1", { text: f.homeName + " v " + f.awayName }),
    h("p", { class: "score", text: f.homeGoals + " – " + f.awayGoals }),
    m.shootout ? h("p", { text: m.shootout }) : null,
    m.manOfTheMatch ? h("p", { text: "Player of the match: " + m.manOfTheMatch }) : null,
    h("h2", { text: "Stats" }),
    h("table", { class: "stats" },
      h("thead", {}, h("tr", {}, h("th", { scope: "col", text: f.homeName }), h("th", { scope: "col", text: "" }), h("th", { scope: "col", text: f.awayName }))),
      h("tbody", {}, s("possession", "Possession", v => Math.round(v) + "%"), s("shots", "Shots"), s("shotsOnTarget", "On target"),
        s("xG", "xG"), s("corners", "Corners"), s("fouls", "Fouls"))),
    h("h2", { text: "Match report" }),
    h("ol", { class: "events" }, m.events.filter(e => e.type !== "commentary" || e.text.length < 140).map(e =>
      h("li", {}, h("strong", { text: e.minute + "' " }), e.text, e.detail && e.detail !== e.text ? h("div", { class: "muted", text: e.detail }) : null))),
    h("h2", { text: "Ratings" }),
    h("ul", {}, m.ratings.slice(0, 22).map(r => h("li", { text: r.name + " (" + (r.isHome ? f.homeName : f.awayName) + "): " + r.rating.toFixed(1) }))));
}

// ---------- router ----------

async function route() {
  const parts = location.hash.replace(/^#\/?/, "").split("/");
  try {
    if (parts[0] === "league" && parts[1]) await league(parts[1]);
    else if (parts[0] === "match" && parts[1] && parts[2]) await match(parts[1], parts[2]);
    else await home();
  } catch (err) { fail(err); }
}
window.addEventListener("hashchange", route);
route();
