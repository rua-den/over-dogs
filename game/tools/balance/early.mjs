// Quét tune_pm: node early.mjs scan 1,2,3 700 2600 100 [--singles=1] [--pick=1]  |  node early.mjs show
import { readFileSync } from "node:fs";
import { run, args } from "./run.mjs";

const a = args();
const campaign = JSON.parse(readFileSync(new URL("../../data/campaign.json", import.meta.url), "utf8"));
const jobs = [];
if (a._[0] === "show") {
  for (const s of campaign.stages.slice(0, 9)) jobs.push({ task: "early", key: `${s.id}:${s.tune_pm}`, n: s.id, tune: s.tune_pm, singles: true });
} else {
  const [, list, from, to, step] = a._;
  const foes = a.foes ? JSON.parse(readFileSync(a.foes, "utf8")) : [];
  for (const n of list.split(",").map(Number))
    for (let tune = +from; tune <= +to; tune += +step) jobs.push({ task: "early", key: `${n}:${tune}`, n, tune, foes, singles: !!a.singles });
}
const out = await run(jobs);
const f = (x) => (x ? `${x[0] ? "W" : "L"}${x[1]}/${x[2]}` : "-");
console.log("màn:tune | cấp | chưa nâng, thường, thường-2 (W/L, số gục/% máu mất) | món ăn (chưa nâng; thường) | một nước thắng (chưa nâng,thường,-2; thường+món)");
for (const job of jobs) {
  const m = out[job.key][0];
  const meals = ["chao", "comnam", "xuong"];
  console.log(`${job.key} | ${m.levels.join("")} | ${f(m.raw)} ${f(m.normal)} ${f(m.minus2)} | ${meals.map((k) => f(m["raw_" + k])).join(" ")}; ${meals.map((k) => f(m["normal_" + k])).join(" ")}` +
    (m.raw_singles !== undefined ? ` | ${m.raw_singles},${m.normal_singles},${m.minus2_singles}; ${meals.map((k) => m[`normal_${k}_singles`]).join(",")}` : ""));
}
if (a.pick) {
  // Màn 10-20: chọn tune gần nhất với số thế một nước thắng mong muốn lúc người chơi mới tới.
  const want = { 10: 20, 11: 30, 12: 28, 13: 24, 14: 18, 15: 20, 16: 18, 17: 16, 18: 14, 19: 12, 20: 10 };
  const best = {};
  for (const job of jobs) {
    const gap = Math.abs(out[job.key][0].normal_singles - want[job.n]);
    if (want[job.n] && (!best[job.n] || gap < best[job.n].gap)) best[job.n] = { gap, tune: job.tune, got: out[job.key][0].normal_singles };
  }
  console.log("chọn", JSON.stringify(best));
}
