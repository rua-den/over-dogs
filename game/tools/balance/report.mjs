// Các báo cáo của máy cân bằng, mỗi lệnh khoảng một phút:
//   node report.mjs a|b|c|d|e [--set=tune|hold] [--patch=tệp.json] [--jobs=N] [--r=số]
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { run, calibrate, teamJobs, summarise, penalty, line, args, DOGS, SETS, teams } from "./run.mjs";

const a = args();
const set = a.set ?? "tune";
const patch = a.patch ? JSON.parse(readFileSync(a.patch, "utf8")) : {};
const data = (name) => JSON.parse(readFileSync(new URL(`../../data/${name}.json`, import.meta.url), "utf8"));
const pct = (x) => `${(100 * x).toFixed(0)}%`;
const prefFile = new URL("./pref.json", import.meta.url);

// Đội người chơi có ở màn n (Vàng và bốn cún đầu; Bánh Bao từ màn 9, thay một con).
function referenceTeams(n) {
  const base = ["vang", "muc", "milo", "bap", "lap"];
  if (n < 9) return [base];
  return [base, ["vang", "bao", "milo", "bap", "lap"], ["vang", "muc", "milo", "bap", "bao"], ["vang", "muc", "milo", "bao", "lap"]];
}

async function teamReport() {
  const pm = await calibrate(set, patch);
  const merged = await run(teamJobs(set, pm, { patch }));
  return { pm, early: summarise(merged, "", "early"), late: summarise(merged, "", "late") };
}

async function reportA() {
  const { pm, early, late } = await teamReport();
  console.log(`A. Tỉ lệ thắng từng cún (bộ đội hình quái: ${set}; ${early.fights + late.fights} trận)`);
  console.log("foe_pm để trung bình thắng 50%:", JSON.stringify(pm));
  console.log("cún    đầu game  có trong top40 | cuối game  có trong top40");
  for (const d of DOGS)
    console.log(`${d.padEnd(6)} ${early.dogs[d].toFixed(1).padStart(6)}%  ${pct(early.share[d]).padStart(5)} | ${late.dogs[d].toFixed(1).padStart(6)}%  ${pct(late.share[d]).padStart(5)}`);
  console.log("đầu:", line(early));
  console.log("cuối:", line(late));
  console.log("điểm phạt (0 = đạt):", penalty(early, late).toFixed(2));
}

async function reportB() {
  const { early, late } = await teamReport();
  for (const [name, s] of [["Đầu game", early], ["Cuối game", late]]) {
    console.log(`B. ${name}: 40 đội mạnh nhất`);
    s.rows.slice(0, 40).forEach((r, i) => console.log(`${String(i + 1).padStart(3)}. ${pct(r.rate)}  ${r.team.join(" ")}`));
    console.log("10 đội yếu nhất");
    s.rows.slice(-10).forEach((r) => console.log(`     ${pct(r.rate)}  ${r.team.join(" ")}`));
    console.log("phần có mặt trong top 40:", DOGS.map((d) => `${d} ${pct(s.share[d])}`).join(", "));
  }
}

async function reportC() {
  const pm = await calibrate(set, patch, ["late"]);
  const { lineups, formations } = SETS[set];
  const jobs = [];
  for (const dog of DOGS)
    for (const lineup of lineups)
      jobs.push({ task: "gear", dog, lineup, formations: formations.slice(0, 2), every: 8, patch, foe_pm: pm[`late|${lineup}`] });
  const merged = await run(jobs);
  const pref = {};
  console.log(`C. Bộ đồ cho từng cún (cuối game, đồ Quý, bốn bạn mặc đồ trung tính; ${set})`);
  for (const dog of DOGS) {
    const rows = Object.entries(merged).filter(([k]) => k.startsWith(`${dog}|`)).map(([k, v]) => [k.split("|")[1], v[0] / v[1]]);
    rows.sort((x, y) => y[1] - x[1]);
    pref[dog] = rows[0][0];
    console.log(`${dog.padEnd(6)} ${rows.map(([b, r]) => `${b} ${(100 * r).toFixed(1)}`).join("  ")}  | chênh ${(100 * (rows[0][1] - rows.at(-1)[1])).toFixed(1)}`);
  }
  if (set === "tune" && !a.patch) writeFileSync(prefFile, JSON.stringify(pref) + "\n");
}

async function stageTable(extra = {}) {
  const jobs = [];
  for (let n = 1; n <= 20; n++)
    jobs.push({ task: "stage", n, key: `s${n}`, teams: referenceTeams(n), level: extra.level ?? 10, formations: [0, 1, 3, 4], patch });
  for (const tier of [2, 3, 4])
    for (const n of [11, 13, 17, 19])
      jobs.push({ task: "stage", n, key: `t${tier}-${n}`, teams: referenceTeams(n), level: 10, skill_tier: tier, formations: [0, 1, 3, 4], patch });
  const merged = await run(jobs);
  const stages = [];
  for (let n = 1; n <= 20; n++) {
    const [pm50, power, tune] = merged[`s${n}`];
    stages.push({ n, pm50, power, tune });
  }
  // Hệ số sức mạnh đo được của bậc chiêu 1..4.
  const skill = [1];
  for (const tier of [2, 3, 4]) {
    const ratios = [11, 13, 17, 19].map((n) => merged[`t${tier}-${n}`][0] / merged[`s${n}`][0]);
    skill.push(ratios.reduce((s, x) => s + x, 0) / ratios.length);
  }
  const ratios = stages.slice(10).map((s) => (s.power / s.pm50) * (s.tune / 1000)).sort((x, y) => x - y);
  return { stages, skill, needRatio: (ratios[4] + ratios[5]) / 2 };
}

/** Từng màn với người chơi bình thường lúc mới tới (early.gd): cấp, thắng thua ở thế mặc định, số nước đi thắng. */
async function reportD() {
  const campaign = data("campaign");
  const jobs = campaign.stages.map((s) => ({ task: "early", key: `${s.id}`, n: s.id, tune: s.tune_pm, singles: true, patch }));
  const out = await run(jobs);
  const f = (x) => `${x[0] ? "thắng" : "thua"} ${x[1]} gục`;
  console.log("D. Độ khó từng màn. 'một nước' = số trong 60 cách dời/đổi một con từ thế mặc định mà thắng.");
  console.log("màn  tune  cấp đội | chưa nâng | bình thường | thấp 2 cấp | một nước thắng (chưa nâng / thường / thấp 2)");
  for (const s of campaign.stages) {
    const m = out[s.id][0];
    console.log(`${String(s.id).padStart(3)}  ${String(s.tune_pm).padStart(4)}  ${m.levels.join(",").padEnd(10)} | ${f(m.raw)} | ${f(m.normal)} | ${f(m.minus2)} | ${m.raw_singles} / ${m.normal_singles} / ${m.minus2_singles}`);
  }
}

async function reportE() {
  const { skill, needRatio } = await stageTable();
  // Màn 21+: sức mạnh cần = need_ratio x foe_pm, lấy trung vị từ màn 11-20.
  const pref = existsSync(prefFile) ? JSON.parse(readFileSync(prefFile, "utf8")) : {};
  const seeds = Number(a.seeds ?? 8);
  const first = Number(a.seed ?? 1);
  const jobs = [];
  for (const perDay of [10, 20, 40])
    for (let seed = first; seed < first + seeds; seed++)
      jobs.push({ task: "player", key: `${perDay}-${seed}`, per_day: perDay, seed, pref, skill, need_ratio: needRatio, patch });
  const merged = await run(jobs);
  console.log(`E. Nhịp (màn đã qua cuối ngày; ${seeds} người chơi mỗi mức; màn 21-60 theo đường khớp)`);
  console.log("trận/ngày  d1  d3  d7  d14  d21  ngày xong(giữa/tệ nhất)  tường lâu nhất(ngày@màn)  trống lâu nhất  kẹt  dư sức màn 60");
  for (const perDay of [10, 20, 40]) {
    const list = Object.entries(merged).filter(([k]) => k.startsWith(`${perDay}-`)).map(([, v]) => v[0]);
    const mid = (key) => list.map((p) => p[key]).sort((x, y) => x - y)[Math.floor(list.length / 2)];
    const worst = (key) => Math.max(...list.map((p) => p[key]));
    const wall = list.reduce((w, p) => (p.wall > w.wall ? p : w));
    console.log(`${String(perDay).padStart(6)}    ${[1, 3, 7, 14, 21].map((d) => String(mid(`d${d}`)).padStart(3)).join(" ")}   ${mid("clear_day")}/${worst("clear_day")}   ${wall.wall}@${wall.wall_stage}   ${worst("gap")}   ${list.filter((p) => p.stuck).length}   x${mid("margin").toFixed(2)} (lúc xong: cấp ${mid("at60_level")}, ${mid("at60_star")} sao, rãnh ${mid("at60_slot")})`);
  }
  if (a.trace) console.log("ngày:màn:sức/cần", merged["20-" + first][0].trace.map((t) => `${t[0]}:${t[1]}:${t[2]}/${t[3]}`).join(" "), "| need_ratio", needRatio);
  const lost = {};
  for (const [, v] of Object.entries(merged))
    for (const [n, c] of Object.entries(v[0].losses)) lost[n] = (lost[n] ?? 0) + c / Object.keys(merged).length;
  console.log("số lần thua trung bình theo màn:", Object.entries(lost).map(([n, c]) => `${n}:${c.toFixed(1)}`).join(" "));
}

const reports = { a: reportA, b: reportB, c: reportC, d: reportD, e: reportE };
const chosen = a._[0];
if (!reports[chosen]) {
  console.error("dùng: node report.mjs a|b|c|d|e");
  process.exit(1);
}
const started = Date.now();
await reports[chosen]();
console.log(`(${((Date.now() - started) / 1000).toFixed(0)} giây)`);
