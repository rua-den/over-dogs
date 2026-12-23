// So nhiều bản vá cùng lúc trên cùng foe_pm: node compare.mjs <cands.json> [--every=1] [--set=tune|hold] [--recalibrate]
// cands.json: {"tên": {"dogs.milo.skill.hit_pm": 1400}, ...}. Đội mạnh nhất chỉ để biết, ngưỡng là số đội sát nó.
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { run, calibrate, teamJobs, summarise, args, DOGS } from "./run.mjs";

const a = args();
const set = a.set ?? "tune";
const every = Number(a.every ?? 1);
const cands = JSON.parse(readFileSync(a._[0], "utf8"));
const pm = a.pm && existsSync(a.pm) ? JSON.parse(readFileSync(a.pm, "utf8")) : await calibrate(set, cands[Object.keys(cands)[0]]);
if (a.pm) writeFileSync(a.pm, JSON.stringify(pm));
const names = Object.keys(cands);
const merged = await run(names.flatMap((name, i) => teamJobs(set, pm, { patch: cands[name], tag: `c${i}`, every })));
names.forEach((name, i) => {
  console.log(`== ${name}`);
  for (const phase of ["early", "late"]) {
    const s = summarise(merged, `c${i}`, phase);
    const near = s.rows.filter((r) => r.rate >= s.rows[0].rate - 0.1);
    const used = new Set(near.flatMap((r) => r.team)).size;
    const over = DOGS.filter((d) => s.share[d] > 0.6).map((d) => `${d} ${Math.round(100 * s.share[d])}`);
    console.log(`  ${phase === "early" ? "đầu " : "cuối"} ${DOGS.map((d) => `${d} ${s.dogs[d].toFixed(1)}/${Math.round(100 * s.share[d])}`).join(" ")}`);
    console.log(`       quá 60% top40: ${over.join(", ") || "không"} | đội mạnh nhất ${Math.round(100 * s.rows[0].rate)}%, ${near.length} đội trong 10 điểm, dùng ${used} cún`);
  }
});
