// Chạy máy cân bằng: node game/tools/balance/run.mjs <lệnh> [--jobs=N] [--set=tune|hold] [--patch=tệp.json]
// GODOT=<đường dẫn godot> nếu không có sẵn trong PATH.
import { spawn } from "node:child_process";
import { readFileSync, writeFileSync, mkdirSync, rmSync, existsSync } from "node:fs";
import { availableParallelism, tmpdir, setPriority, constants } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const game = join(here, "..", "..");
const godot = process.env.GODOT || "Godot_v4.8-stable_win64_console.exe";
export const DOGS = ["vang", "muc", "tuyet", "milo", "lap", "xoay", "bap", "dau", "xu", "may", "bao", "bong"];
export const lineups = JSON.parse(readFileSync(join(here, "lineups.json"), "utf8"));
export const SETS = {
  tune: { lineups: lineups.tune.map((l) => l.name), formations: [0, 3, 4] },
  hold: { lineups: lineups.hold.map((l) => l.name), formations: [1, 2, 5] },
};

export const teams = [];
for (let a = 0; a < 12; a++)
  for (let b = a + 1; b < 12; b++)
    for (let c = b + 1; c < 12; c++)
      for (let d = c + 1; d < 12; d++)
        for (let e = d + 1; e < 12; e++) teams.push([a, b, c, d, e].map((i) => DOGS[i]));

export const jobsDefault = Number(args().jobs) || Math.max(1, availableParallelism() - 4);

export async function run(jobs, parts = jobsDefault) {
  const dir = join(tmpdir(), `overdogs-balance-${process.pid}-${Math.floor(performance.now())}`);
  mkdirSync(dir, { recursive: true });
  const spec = join(dir, "spec.json");
  writeFileSync(spec, JSON.stringify({ jobs }));
  const count = Math.min(parts, jobs.length);
  const outputs = await Promise.all(
    Array.from({ length: count }, (_, i) => {
      const out = join(dir, `part${i}.json`);
      const args = ["--headless", "--path", game, "--script", "res://tools/balance/worker.gd", "--",
        `--spec=${spec}`, `--part=${i}/${count}`, `--out=${out}`];
      return new Promise((resolve, reject) => {
        const child = spawn(godot, args, { stdio: ["ignore", "pipe", "pipe"] });
        // Nhường máy cho việc khác đang chạy.
        if (child.pid) try { setPriority(child.pid, constants.priority.PRIORITY_BELOW_NORMAL); } catch {}
        let log = "";
        child.stdout.on("data", (d) => (log += d));
        child.stderr.on("data", (d) => (log += d));
        child.on("error", reject);
        child.on("close", () => {
          // Godot đôi khi in lỗi dọn bộ nhớ lúc thoát; chỉ lỗi script hoặc thiếu kết quả mới là hỏng.
          if (/SCRIPT ERROR|Parse Error/.test(log) || !existsSync(out)) reject(new Error(log.slice(0, 3000)));
          else resolve(JSON.parse(readFileSync(out, "utf8")));
        });
      });
    }),
  );
  rmSync(dir, { recursive: true, force: true });
  const merged = {};
  for (const part of outputs)
    for (const [key, values] of Object.entries(part)) {
      if (!merged[key]) merged[key] = values;
      else values.forEach((v, i) => (merged[key][i] += v));
    }
  return merged;
}

export async function calibrate(set, patch = {}, phases = ["early", "late"]) {
  const { lineups: names, formations } = SETS[set];
  const jobs = [];
  for (const phase of phases)
    for (const lineup of names) jobs.push({ task: "calibrate", phase, lineup, formations, patch, every: 8 });
  const out = await run(jobs);
  return Object.fromEntries(Object.entries(out).map(([k, v]) => [k, v[0]]));
}

export function teamJobs(set, foePm, { patch = {}, tag = "", every = 1, phases = ["early", "late"], formations = SETS[set].formations } = {}) {
  const { lineups: names } = SETS[set];
  const jobs = [];
  for (const phase of phases)
    for (const lineup of names)
      jobs.push({ task: "teams", phase, lineup, formations, patch, tag, every, foe_pm: foePm[`${phase}|${lineup}`] });
  return jobs;
}

export function summarise(merged, tag, phase) {
  const rows = [];
  let wins = 0, fights = 0, acts = 0, cut = 0;
  teams.forEach((team, i) => {
    const r = merged[`${tag}|${phase}|${i}`];
    if (!r) return;
    wins += r[0]; fights += r[1]; acts += r[2]; cut += r[3];
    rows.push({ team, rate: r[0] / r[1], lost: r[3] / 1000 / (r[2] + r[3] / 1000) });
  });
  const mean = wins / fights;
  const dogs = {};
  for (const dog of DOGS) {
    const mine = rows.filter((r) => r.team.includes(dog));
    // Lệch so với trung bình chung, quy về mốc 50%.
    dogs[dog] = 100 * (mine.reduce((s, r) => s + r.rate, 0) / mine.length - mean + 0.5);
  }
  rows.sort((a, b) => b.rate - a.rate);
  const share = {};
  const top = Math.round((rows.length * 40) / teams.length);
  for (const dog of DOGS) share[dog] = rows.slice(0, top).filter((r) => r.team.includes(dog)).length / top;
  const distinct = [];
  for (const row of rows) {
    if (row.rate <= 0.58) break;
    if (distinct.every((d) => d.team.filter((x) => row.team.includes(x)).length <= 3)) distinct.push(row);
  }
  return { mean, dogs, share, rows, distinct: distinct.length, fights,
    lost: cut / 1000 / (acts + cut / 1000), worstLost: Math.max(...rows.map((r) => r.lost)) };
}

/** Điểm phạt: 0 khi đạt mọi ngưỡng cân bằng. */
export function penalty(early, late) {
  let p = 0;
  for (const dog of DOGS) {
    p += Math.max(0, early.dogs[dog] - 51.5, 48.5 - early.dogs[dog]) * 1.0;
    p += Math.max(0, late.dogs[dog] - 53, 48 - late.dogs[dog]) * 0.7;
    for (const s of [early, late]) p += Math.max(0, s.share[dog] - 0.57) * 30;
  }
  for (const s of [early, late]) {
    p += Math.max(0, s.rows[0].rate - 0.74) * 40;
    p += Math.max(0, 6 - s.distinct) * 1;
  }
  return p;
}

export function line(s) {
  const dogs = DOGS.map((d) => `${d} ${s.dogs[d].toFixed(1)}/${Math.round(s.share[d] * 100)}`).join("  ");
  return `${dogs}\n  cao nhất ${(100 * s.rows[0].rate).toFixed(0)}% thấp nhất ${(100 * s.rows.at(-1).rate).toFixed(0)}% | đội khác nhau >58%: ${s.distinct} | quái mất lượt ${(100 * s.lost).toFixed(1)}% (đội nhiều nhất ${(100 * s.worstLost).toFixed(1)}%)`;
}

export function args() {
  const out = { _: [] };
  for (const a of process.argv.slice(2)) {
    const m = a.match(/^--([^=]+)=(.*)$/);
    if (m) out[m[1]] = m[2];
    else out._.push(a);
  }
  return out;
}
