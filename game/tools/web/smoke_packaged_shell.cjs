// Offline control-flow test on a real packaged shell; fake DOM/Engine, not GPU/device QA.
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const page = fs.readFileSync(process.argv[2], 'utf8');
const scripts = [...page.matchAll(/<script>([\s\S]*?)<\/script>/g)]
  .map(x => x[1]).filter(x => x.includes('new Engine(GODOT_CONFIG)'));
assert.equal(scripts.length, 1);
async function run(mode) {
  const ui = new Map();
  let starts = 0, reloads = 0, copied = '', active = '';
  const doc = {getElementById(id) {
    if (!ui.has(id)) ui.set(id, {
      hidden:true, style:{}, classList:{add(){}}, remove(){this.removed = true;},
      focus(){active = id;}, select(){this.selected = true;}
    });
    return ui.get(id);
  }};
  const env = {document:doc, console:{error(){}}, WebAssembly, DecompressionStream,
    navigator:{clipboard:{async writeText(s){copied=s;}}},
    window:{location:{reload(){++reloads;}}},
    Engine:class {
      static getMissingFeatures() {return mode === 'missing' ? ['WebGL2 test'] : [];}
      startGame() {++starts; return mode === 'startfail' ? Promise.reject(new Error('SECRET_TOKEN')) : Promise.resolve();}
    }};
  vm.runInNewContext(scripts[0],env);
  await new Promise(setImmediate);
  const el = id => doc.getElementById(id);
  if (mode === 'success') {
    assert.equal(starts,1);assert.equal(el('status').removed,true);
    assert.equal(el('od-copy').onclick,undefined);
  } else {
    assert.equal(starts,mode === 'missing' ? 0 : 1);
    assert.equal(active,'od-fail-title');assert.equal(el('status-notice').style.display,'block');
    assert.match(el('od-fail-reason').textContent,mode==='missing' ? /WebGL 2/ : /Không tải/);
    await el('od-copy').onclick();
    assert.equal(copied,'OverDogs Web | phase='+(mode==='missing'?'features':'start')
      +' | WebGL2='+(mode==='missing'?'unavailable':'not-reported-missing')
      +' | WebAssembly=present | gzip-stream=present');
    env.navigator.clipboard=undefined;
    await el('od-copy').onclick();
    assert.equal(el('od-diagnostics').value,copied);
    assert.equal(el('od-diagnostics').selected,true);
    assert.equal(el('od-diagnostics').hidden,false);
    el('od-retry').onclick();assert.equal(reloads,1);
  }
  console.log(mode+': PASS');
}
(async()=>{for(const mode of ['missing','startfail','success'])await run(mode);})()
  .catch(err=>{console.error(err);process.exitCode=1;});
