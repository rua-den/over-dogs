// Dò từng cần một: mỗi vòng thử mọi thay đổi một bước cho các cún lệch ngưỡng, giữ thay đổi tốt nhất.
// node search.mjs --rounds=8 --state=<tệp.json>   (tệp trạng thái giữ patch và foe_pm)
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { run, calibrate, teamJobs, summarise, penalty, line, args, DOGS } from "./run.mjs";

const a = args();
const stateFile = a.state;
const every = Number(a.every ?? 3);
const state = existsSync(stateFile) ? JSON.parse(readFileSync(stateFile, "utf8")) : { patch: {} };
const base = Object.fromEntries(JSON.parse(readFileSync(new URL("../../data/dogs.json", import.meta.url), "utf8")).dogs.map((d) => [d.id, d]));

// [khóa, bước (dương = mạnh hơn), thấp nhất, cao nhất]. Cần hành vi trước, chỉ số gốc sau.
const L = (key, step, min, max) => ({ key, step, min, max });
const LEVERS = {
  vang: [L("skill.shield_pm", 200, 1000, 2400), L("skill.self_pm", 200, 100, 1500), L("skill.below_pm", 100, 300, 700), L("skill.hit_pm", 100, 800, 1500)],
  muc: [L("skill.cut", 100, 200, 700), L("skill.hit_pm", 150, 900, 1800), L("skill.every", -1, 2, 4)],
  tuyet: [L("skill.heal_pm", 150, 600, 1800), L("skill.need_pm", 100, 650, 950), L("skill.reach", 1, 1, 2), L("skill.every", -1, 2, 4)],
  milo: [L("skill.hit_pm", 100, 1300, 2000), L("skill.cut", 100, 200, 700), L("skill.first", -1, 1, 4)],
  lap: [L("skill.hit_pm", 150, 1200, 2200), L("skill.every", -1, 3, 5), L("skill.first", -1, 2, 5)],
  xoay: [L("skill.hit_pm", 150, 1300, 2200), L("skill.kill_gauge", 100, 100, 600), L("skill.reach", 1, 2, 5), L("skill.first", -1, 2, 5)],
  bap: [L("skill.splash_pm", 100, 200, 900), L("skill.hit_pm", 100, 800, 1500), L("skill.fetch_pm", 200, 200, 1400), L("skill.first", -1, 2, 4)],
  dau: [L("skill.mark_pm", 50, 1100, 1400), L("skill.hit_pm", 150, 900, 1800), L("skill.every", -1, 2, 4), L("skill.first", -1, 1, 3), L("skill.turns", 1, 2, 5)],
  xu: [L("skill.cut", 100, 350, 900), L("skill.targets", 1, 1, 3), L("skill.every", -1, 2, 4), L("skill.first", -1, 1, 3)],
  may: [L("skill.gauge", 50, 350, 750), L("skill.reach", 1, 1, 3), L("skill.first", -1, 1, 3)],
  bao: [L("skill.heal_pm", 150, 900, 2000), L("skill.need_pm", 50, 700, 950), L("skill.reach", 1, 1, 3), L("skill.every", -1, 2, 4)],
  bong: [L("skill.shield_pm", 150, 800, 1800), L("skill.reach", 1, 1, 3), L("skill.first", -1, 1, 3), L("skill.every", -1, 2, 4)],
};
for (const dog of DOGS)
  LEVERS[dog].push(L("power", Math.max(1, Math.round(base[dog].power * 0.04)), Math.round(base[dog].power * 0.85), Math.round(base[dog].power * 1.18)),
    L("hp", Math.round(base[dog].hp * 0.05), Math.round(base[dog].hp * 0.85), Math.round(base[dog].hp * 1.18)),
    L("speed", 3, base[dog].speed - 9, base[dog].speed + 9));

function value(patch, dog, key) {
  const path = `dogs.${dog}.${key}`;
  if (path in patch) return patch[path];
  if (key === "skill.first") return base[dog].skill.first ?? value(patch, dog, "skill.every");
  return key.split(".").reduce((o, k) => o[k], base[dog]);
}

async function evaluate(patches, pm) {
  const jobs = patches.flatMap((patch, i) => teamJobs("tune", pm, { patch, tag: `c${i}`, every, formations: [0, 3] }));
  const merged = await run(jobs);
  return patches.map((_, i) => {
    const early = summarise(merged, `c${i}`, "early"), late = summarise(merged, `c${i}`, "late");
    return { early, late, score: penalty(early, late) };
  });
}

const rounds = Number(a.rounds ?? 6);
const started = Date.now();
if (!state.pm || a.recalibrate) state.pm = await calibrate("tune", state.patch);
let [current] = await evaluate([state.patch], state.pm);
console.log(`bắt đầu: phạt ${current.score.toFixed(2)}`);
for (let round = 1; round <= rounds && current.score > 0; round++) {
  const candidates = [];
  for (const dog of DOGS) {
    const gap = (s, low, high) => (s.dogs[dog] < low ? low - s.dogs[dog] : s.dogs[dog] > high ? high - s.dogs[dog] : 0);
    let want = gap(current.early, 49, 51) + gap(current.late, 48.5, 52.5);
    const over = Math.max(current.early.share[dog], current.late.share[dog]) - 0.55;
    if (over > 0) want -= over * 20;
    if (Math.abs(want) < 0.3) continue;
    for (const lever of LEVERS[dog]) {
      const now = value(state.patch, dog, lever.key);
      const next = now + Math.sign(want) * lever.step;
      if (next < lever.min || next > lever.max) continue;
      const patch = { ...state.patch, [`dogs.${dog}.${lever.key}`]: next };
      // first không được muộn hơn every.
      candidates.push({ patch, what: `${dog}.${lever.key} ${now}->${next}`, cost: ["power", "hp", "speed"].includes(lever.key) ? 0.25 : 0 });
    }
  }
  if (!candidates.length) break;
  const scores = await evaluate(candidates.map((c) => c.patch), state.pm);
  const ranked = scores.map((s, i) => ({ ...s, ...candidates[i], total: s.score + candidates[i].cost })).sort((x, y) => x.total - y.total);
  if (ranked[0].score >= current.score - 0.1 && ranked.every((r) => r.score >= current.score)) {
    console.log("không còn bước nào giảm phạt");
    break;
  }
  // Ghép nhiều bước của các cún khác nhau: cộng dồn độ lệch đã đo rồi đo lại cả cụm.
  const pred = { early: { ...current.early.dogs }, late: { ...current.late.dogs } };
  const used = [];
  const names = [];
  const merged = { ...state.patch };
  const bandScore = (p) => DOGS.reduce((sum, d) => sum + Math.max(0, p.early[d] - 51.5, 48.5 - p.early[d]) + 0.7 * Math.max(0, p.late[d] - 53, 48 - p.late[d]), 0);
  while (used.length < 6) {
    let best = null;
    for (const c of ranked) {
      const dog = c.what.split(".")[0];
      if (used.includes(dog)) continue;
      const trial = { early: {}, late: {} };
      for (const phase of ["early", "late"])
        for (const d of DOGS) trial[phase][d] = pred[phase][d] + c[phase].dogs[d] - current[phase].dogs[d];
      const value = bandScore(trial) + c.cost;
      if (value < bandScore(pred) - 0.5 && (!best || value < best.value)) best = { c, dog, trial, value };
    }
    if (!best) break;
    used.push(best.dog);
    names.push(best.c.what);
    Object.assign(pred, best.trial);
    for (const [k, v] of Object.entries(best.c.patch)) if (state.patch[k] !== v) merged[k] = v;
  }
  let pick = ranked[0], what = ranked[0].what;
  if (names.length > 1) {
    const [both] = await evaluate([merged], state.pm);
    if (both.score < pick.score) { pick = { ...both, patch: merged }; what = names.join(" + "); }
  }
  state.patch = pick.patch;
  current = pick;
  writeFileSync(stateFile, JSON.stringify(state));
  console.log(`vòng ${round}: ${what} => phạt ${current.score.toFixed(2)} (${((Date.now() - started) / 1000).toFixed(0)}s)`);
}
writeFileSync(stateFile, JSON.stringify(state));
console.log("early", line(current.early));
console.log("late", line(current.late));
console.log(JSON.stringify(state.patch));
