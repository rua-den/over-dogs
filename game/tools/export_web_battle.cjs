// Sinh game/data/stages.json và game/tests/golden/traces.json từ bản web. Không sửa tệp web.
// Chạy: node game/tools/export_web_battle.cjs
'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const crypto = require('node:crypto');

const root = path.resolve(__dirname, '../..');
const web = path.join(root, 'prototypes/p0a5-04/campaign');
const context = vm.createContext({ console });
const load = (file, patch = (s) => s) =>
  vm.runInContext(patch(fs.readFileSync(path.join(web, file), 'utf8')), context, { filename: file });
load('economy.js');
// Chỉ sửa bản trong bộ nhớ: lộ các hàm nội bộ để đọc trạng thái sau từng nhịp.
load('battle.js', (source) => {
  const marker = 'globalThis.ODMVPBattle=';
  assert.equal(source.split(marker).length, 2, 'không tìm thấy điểm xuất trong battle.js');
  return source.replace(marker, 'globalThis.__internal={createMatch,step,getStage,validateSquad,resultData};' + marker);
});
const B = context.ODMVPBattle;
const I = context.__internal;
const E = context.OverDogsMVP;
const plain = (x) => JSON.parse(JSON.stringify(x));
const inRealm = (x) => vm.runInContext('(' + JSON.stringify(x) + ')', context);
const stages = plain(B.stages);
const sideStage = plain(B.sideStage);
const allStages = [...stages, sideStage];

// Đội mẫu: năm cún đầu của sổ đàn, chỉ số thật trong trận (gồm nét riêng, chưa tập, chưa đồ).
const starters = E.ROSTER.slice(0, 5);
const fresh = { owned: starters.map((d) => d.id), dogs: {}, gear: {} };
for (const d of starters) fresh.dogs[d.id] = { food: 55, training: 0 };
const demoSquad = starters.map((d) => ({
  id: d.id, name: d.name, breed: d.breed, art: d.art, ...plain(E.stats(inRealm(fresh), d.id)),
}));

const sha = (text) => crypto.createHash('sha256').update(text, 'utf8').digest('hex');
const eventLine = (e) =>
  [e.tick, e.actor, e.target ?? -1, e.damage, e.type, e.splash.map((s) => s.join(':')).join(';'), e.text].join('|') + '\n';
const stateLine = (m) =>
  [m.tick, m.hold.join(','),
    m.units.map((u) => [u.hp, u.pos, u.atb, u.windup ? 1 : 0, u.acts, u.dir].join(',')).join(';'),
    m.stakes.map((s) => (s.owner ?? '-') + (s.contested ? '!' : '')).join(',')].join('|');

const COVERAGE = [
  'target-unit-0', 'target-on-cell-0', 'step-into-cell-0',
  'both-sides-advance-same-tick', 'hold-target-draw', 'hold-timeout-draw', 'hold-timeout-90s', 'duration-guard-600',
  'boss-windup', 'windup-kept-out-of-range', 'splash', 'splash-after-kept-windup',
  'death-mid-tick', 'ready-turn-lost-to-death',
];

function fight(stageId, formation, squad) {
  const m = I.createMatch(I.getStage(stageId), inRealm(formation), I.validateSquad(inRealm(squad)));
  const seen = Object.fromEntries(COVERAGE.map((k) => [k, 0]));
  const kept = new Set();
  let chain = '';
  let ticks = '';
  while (!m.outcome) {
    const before = m.units.map((u) => ({ hp: u.hp, pos: u.pos, atb: u.atb, acts: u.acts }));
    const hold = [...m.hold];
    const logged = m.logs.length;
    I.step(m);
    chain = sha(chain + stateLine(m)).slice(0, 8);
    ticks += chain;
    m.units.forEach((u, i) => {
      const was = before[i];
      if (u.pos === 0 && was.pos !== 0) seen['step-into-cell-0']++;
      if (was.hp > 0 && u.hp === 0) {
        seen['death-mid-tick']++;
        if (u.acts === was.acts && was.atb + u.spd >= 1000) seen['ready-turn-lost-to-death']++;
      }
    });
    if (m.hold[0] > hold[0] && m.hold[1] > hold[1]) seen['both-sides-advance-same-tick']++;
    for (const e of m.logs.slice(logged)) {
      if (e.type === 'hit' || e.type === 'splash') {
        const targets = [e.target, ...e.splash.map((s) => s[0])];
        if (targets.includes(0)) seen['target-unit-0']++;
        if (targets.some((id) => before[id].pos === 0 && m.units[id].pos === 0)) seen['target-on-cell-0']++;
      }
      if (e.type === 'windup') seen['boss-windup']++;
      if (e.type === 'splash') {
        seen.splash++;
        if (kept.delete(e.actor)) seen['splash-after-kept-windup']++;
      }
      if (m.units[e.actor].windup && e.type !== 'windup') {
        seen['windup-kept-out-of-range']++;
        kept.add(e.actor);
      }
    }
  }
  if (m.reason === 'hold-target' && m.outcome === 'draw') seen['hold-target-draw']++;
  if (m.reason === 'hold-timeout' && m.outcome === 'draw') seen['hold-timeout-draw']++;
  if (m.reason === 'hold-timeout') seen['hold-timeout-90s']++;
  if (m.reason === 'duration-guard') seen['duration-guard-600']++;
  return { result: plain(I.resultData(m, inRealm(formation))), events: plain(m.logs), ticks, seen };
}

let seed = 0x0d065;
const rand = () => { // mulberry32
  seed = (seed + 0x6d2b79f5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
const int = (lo, hi) => lo + Math.floor(rand() * (hi - lo + 1));

const squadOf = (stats) => demoSquad.map((d, i) => ({ ...d, ...(typeof stats === 'function' ? stats(i) : stats) }));
const squads = {
  demo: demoSquad,
  weak: squadOf({ health: 40, power: 6, speed: 70 }),
  strong: squadOf({ health: 600, power: 90, speed: 180 }),
  ranges: squadOf((i) => ({ range: [1, 2, 3, 4, 2][i], health: 220, power: 34 })),
  ties: squadOf({ health: 150, power: 25, speed: 100, range: 1 }),
  sprint: squadOf((i) => ({ speed: i < 3 ? 1000 : 999, health: 90, power: 11 })),
  crawl: squadOf({ speed: 1, health: 2000, power: 1 }),
  wall: squadOf({ speed: 60, health: 2000, power: 1, range: 1 }),
  titan: squadOf((i) => ({ health: 2000, power: 300, speed: i ? 1 : 1000, range: 4 })),
  glass: squadOf({ health: 1, power: 300, speed: 500, range: 4 }),
  // Tên, giống, art và mã số bất thường để so phần chuẩn hóa đầu vào.
  odd: squadOf((i) => ({
    id: i + 1, name: '  Cún số ' + (i + 1) + ' tên rất dài '.repeat(i) + '  ',
    breed: i ? 'Giống lạ '.repeat(8) : '', art: ['husky', 'pembroke', 'không-có', 'na', 'cardigan'][i],
    health: 180, power: 29, speed: 104, range: 1 + (i % 4),
  })),
};
const randomSquad = () => squadOf(() => ({
  health: int(20, 420), power: int(3, 70), speed: int(30, 320), range: int(1, 4),
}));
const home = Array.from({ length: 15 }, (_, i) => 15 + i);
const randomFormation = () => {
  const pool = [...home];
  return Array.from({ length: 5 }, () => pool.splice(int(0, pool.length - 1), 1)[0]);
};
const fixedFormations = [
  [...B.standard], [15, 16, 17, 18, 19], [25, 26, 27, 28, 29], [15, 20, 25, 19, 29], [29, 25, 19, 15, 22],
];

const cases = [];
const covered = Object.fromEntries(COVERAGE.map((k) => [k, 0]));
const add = (stageId, squadName, squad, formation, got = fight(stageId, formation, squad)) => {
  const { result, events, ticks, seen } = got;
  // Đối chiếu vòng chạy từng nhịp với simulate() nguyên bản.
  assert.deepEqual(result, plain(B.simulate(stageId, inRealm(squad), inRealm(formation))));
  squads[squadName] = squad;
  const { trace, ...detail } = result.detail;
  for (const k of COVERAGE) covered[k] += seen[k];
  cases.push({
    name: stageId + '/' + squadName + '/' + formation.join('-'),
    stage: stageId, squad: squadName, formation, events,
    result: { ...result, detail }, hash: sha(events.map(eventLine).join('')), ticks,
  });
};

const baseSquads = Object.entries(squads);
for (const stage of allStages) {
  baseSquads.forEach(([name, squad], n) => {
    add(stage.id, name, squad, fixedFormations[n % fixedFormations.length]);
    for (let i = 0; i < 3; i++) add(stage.id, name, squad, randomFormation());
  });
  for (let i = 0; i < 16; i++) add(stage.id, 'r-' + stage.id + '-' + i, randomSquad(), randomFormation());
}

// Tìm thêm trận cho các trường hợp hiếm chưa gặp.
const holdKey = (r) => r.reason + '/' + r.outcome;
const wantedHold = ['hold-target/won', 'hold-target/lost', 'hold-timeout/won', 'hold-timeout/lost', 'hold-timeout/draw'];
const haveHold = new Set(cases.map((c) => holdKey(c.result)));
const searchable = COVERAGE.filter((k) => k !== 'both-sides-advance-same-tick' && k !== 'hold-target-draw');
const bossStage = stages.find((s) => s.boss).id;
for (let i = 0; i < 30000; i++) {
  const missing = searchable.filter((k) => !covered[k]);
  const missingHold = wantedHold.filter((k) => !haveHold.has(k));
  if (!missing.length && !missingHold.length) break;
  const speed = [1, 20, 60, 100, 200][int(0, 4)];
  const stageId = i % 3 === 0 ? stages[1].id : i % 3 === 1 ? bossStage : allStages[int(0, allStages.length - 1)].id;
  const squad = i % 3 === 0
    ? squadOf(() => ({ health: int(1, 2000), power: int(1, 60), speed, range: int(1, 4) }))
    : randomSquad();
  const formation = randomFormation();
  const got = fight(stageId, formation, squad);
  const key = holdKey(got.result);
  if (missing.some((k) => got.seen[k]) || missingHold.includes(key)) {
    haveHold.add(key);
    add(stageId, 's-' + i, squad, formation, got);
  }
}

// Giữ trọn sự kiện cho trận ngắn nhất của mỗi (màn, lý do, kết quả, có quét lan); còn lại chỉ giữ hash.
const full = new Map();
for (const c of cases) {
  const key = [c.stage, c.result.reason, c.result.outcome, c.events.some((e) => e.type === 'splash')].join('/');
  if (!full.has(key) || c.events.length < full.get(key).events.length) full.set(key, c);
}
const keep = new Set(full.values());

const counts = { outcome: {}, reason: {}, events: {} };
const bump = (o, k) => { o[k] = (o[k] || 0) + 1; };
for (const c of cases) {
  bump(counts.outcome, c.result.outcome);
  bump(counts.reason, c.result.reason);
  for (const e of c.events) bump(counts.events, e.type);
}

const write = (relative, text) => {
  const file = path.join(root, relative);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text);
  console.log(relative + ' ' + Buffer.byteLength(text) + ' bytes');
};
write('game/data/stages.json', JSON.stringify({ stages, side_stage: sideStage, demo_squad: demoSquad }, null, 2) + '\n');
const out = cases.map((c) => {
  const { events, ...rest } = c;
  return JSON.stringify(keep.has(c) ? { ...rest, events } : rest);
});
write('game/tests/golden/traces.json',
  '{"coverage":' + JSON.stringify(covered) + ',\n"squads":' + JSON.stringify(squads) +
  ',\n"cases":[\n' + out.join(',\n') + '\n]}\n');
console.log('cases=' + cases.length + ' full=' + keep.size + ' ' + JSON.stringify(counts));
console.log('coverage ' + JSON.stringify(covered));
