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
  let starts = 0, reloads = 0, copied = '', active = '', tick, settle, lookups = 0, subtreeRemoved = false;
  const subtreeIds = new Set(['status','status-splash','status-progress','status-notice','od-loading','od-track','od-milo-runner','od-load-label',
    'od-fail-title','od-fail-reason','od-retry','od-copy','od-copy-status','od-diagnostics']);
  const doc = {getElementById(id) {
    ++lookups;
    // A real DOM does not recreate or return detached descendants after
    // statusOverlay.remove(). Keep retained references only for assertions.
    if (subtreeRemoved && subtreeIds.has(id)) return null;
    if (!ui.has(id)) ui.set(id, {
      hidden:true, style:{setProperty(k,v){this[k]=v;}}, removeAttribute(k){delete this[k];}, classList:{add(){}},
      remove(){this.removed = true; if (id==='status') subtreeRemoved = true;},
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
    assert.equal(starts,1);assert.equal(ui.get('status').removed,true);
    assert.equal(subtreeRemoved,true);
    assert.equal(el('od-track'),null);
    assert.equal(el('od-load-label'),null);
    assert.equal(ui.get('od-copy')?.onclick,undefined);
    const track=ui.get('od-track'), bar=ui.get('status-progress'), label=ui.get('od-load-label');
    const state=()=>[track.style['--od-ratio'],bar.value,bar.max,label.textContent];
    const before=state(), queried=lookups;
    // Retain and invoke the genuine generated callback after the engine's
    // startup promise resolved and its status subtree was removed.
    assert.doesNotThrow(()=>tick(101,100));
    assert.doesNotThrow(()=>tick(0,0));
    assert.equal(lookups, queried, 'late progress cannot query detached DOM');
    assert.deepEqual(state(),before,'late progress cannot mutate retained progress nodes');
    console.log('success: late actual callback after status subtree removal, zero queries/writes PASS');
  } else {
    assert.equal(starts,mode === 'missing' ? 0 : 1);
    assert.equal(el('od-loading').hidden,true);assert.equal(active,'od-fail-title');assert.equal(el('status-notice').style.display,'block');
    assert.match(el('od-fail-reason').textContent,mode==='missing' ? /WebGL 2/ : /Không tải/);
    if (mode==='startfail') {
      const track=ui.get('od-track'), bar=ui.get('status-progress'), label=ui.get('od-load-label');
      const state=()=>[track.style['--od-ratio'],bar.value,bar.max,label.textContent];
      const before=state(), queried=lookups;
      tick(45,100); tick(0,0);
      assert.equal(lookups,queried);assert.deepEqual(state(),before);
      console.log('startfail: late actual callback after failure, zero queries/writes PASS');
    }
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
(async()=>{for(const mode of process.argv[3] ? [process.argv[3]] : ['missing','startfail','success'])await run(mode);})()
  .catch(err=>{console.error(err);process.exitCode=1;});
