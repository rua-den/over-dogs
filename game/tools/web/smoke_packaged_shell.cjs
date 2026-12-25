// Offline control-flow test on a real packaged shell; fake DOM/Engine, not GPU/device QA.
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const page = fs.readFileSync(process.argv[2], 'utf8');
const version = page.match(/<meta name="overdogs-version" content="([0-9]{2}\.[0-9]{2}\.[0-9]{4}-patch[0-9]{3}|unknown)">/)[1];
assert.equal(page.split('Bản tải web: ' + version).length - 1, 2);
const scripts = [...page.matchAll(/<script>([\s\S]*?)<\/script>/g)]
  .map(x => x[1]).filter(x => x.includes('new Engine(GODOT_CONFIG)'));
assert.equal(scripts.length, 1);
async function run(mode) {
  const ui = new Map();
  let starts = 0, reloads = 0, copied = '', active = '', tick, settle;
  const doc = {getElementById(id) {
    if (!ui.has(id)) ui.set(id, {
      hidden:true, style:{setProperty(k,v){this[k]=v;}}, removeAttribute(k){delete this[k];}, classList:{add(){}}, remove(){this.removed = true;},
      focus(){active = id;}, select(){this.selected = true;}
    });
    return ui.get(id);
  }};
  const env = {document:doc, console:{error(){}}, WebAssembly, DecompressionStream,
    navigator:{clipboard:{async writeText(s){copied=s;}}},
    window:{location:{reload(){++reloads;}}},
    Engine:class {
      static getMissingFeatures() {return mode === 'missing' ? ['WebGL2 test'] : [];}
      startGame(options) {
        ++starts; tick=options.onProgress;
        return new Promise((resolve,reject)=>{settle = mode==='startfail' ? ()=>reject(new Error('SECRET_TOKEN')) : resolve;});
      }
    }};
  vm.runInNewContext(scripts[0],env);
  const el = id => doc.getElementById(id);
  if (mode !== 'missing') {
    assert.equal(el('od-loading').hidden,false);
    const track=el('od-track'), bar=el('status-progress'), label=el('od-load-label');
    for (const [current,total,ratio] of [[0,0,0],[0,100,0],[15,100,.15],[NaN,100,0],[50,100,.5],[100,100,1],[120,100,1]]) {
      tick(current,total);
      assert.equal(track.style['--od-ratio'],String(ratio));
      if(total<=0 || !Number.isFinite(current)) {
        assert.equal(bar.value,undefined); assert.equal(bar.max,undefined);
        assert.equal(label.textContent,'Đang tải…');
      } else {
        assert.equal(bar.value,Math.min(current,total));assert.equal(bar.max,total);
        assert.match(label.textContent,new RegExp(Math.floor(ratio*100)+'%'));
      }
    }
    console.log(mode+': real callback unknown→0→15→50→100/clamp PASS');
    settle();
  }
  await new Promise(setImmediate);
  if (mode === 'success') {
    assert.equal(starts,1);assert.equal(el('status').removed,true);
    assert.equal(el('od-copy').onclick,undefined);
  } else {
    assert.equal(starts,mode === 'missing' ? 0 : 1);
    assert.equal(el('od-loading').hidden,true);assert.equal(active,'od-fail-title');assert.equal(el('status-notice').style.display,'block');
    assert.match(el('od-fail-reason').textContent,mode==='missing' ? /WebGL 2/ : /Không tải/);
    await el('od-copy').onclick();
    assert.equal(copied,'OverDogs Web | loader='+version+' | phase='+(mode==='missing'?'features':'start')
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
