// Test the real mount/DOM event wiring and frame accumulator with a deterministic minimal DOM.
// This is not a browser layout or real touch test.
'use strict';
const assert=require('node:assert/strict');
const path=require('node:path');
class El{
  constructor(tag){this.tag=tag;this.children=[];this.dataset={};this.style={setProperty:(k,v)=>{this.style[k]=v;}};this.attrs={};this.className='';this.events={};
    this.classList={toggle:(k,on)=>{let ks=new Set(this.className.split(' ').filter(Boolean));if(on)ks.add(k);else ks.delete(k);this.className=[...ks].join(' ');}};
  }
  get firstChild(){return this.children[0];}
  append(...els){for(const e of els){e.parentNode=this;this.children.push(e);}}
  replaceChildren(...els){for(const e of this.children)e.parentNode=null;this.children=[];this.append(...els);}
  replaceWith(e){const p=this.parentNode,i=p.children.indexOf(this);p.children[i]=e;e.parentNode=p;this.parentNode=null;}
  setAttribute(k,v){this.attrs[k]=v;}
  remove(){const p=this.parentNode;if(!p)return;p.children=p.children.filter(a=>a!==this);this.parentNode=null;}
  addEventListener(n,cb){this.events[n]=cb;}
  focus(){this.focussed=true;}
  querySelector(s){
    const match=e=>s[0]==='.'?e.className.split(' ').includes(s.slice(1)):
      /^\[data-action=".*"\]$/.test(s)?e.dataset.action===s.slice(14,-2):e.tag===s;
    for(const e of this.children){if(match(e))return e;const below=e.querySelector(s);if(below)return below;}
    return null;
  }
  click(){this.events.click?.();}
}
let clock=0,n=0,pending=new Map();
global.document={createElement:tag=>new El(tag),hidden:false,currentScript:{src:'file://'+path.join(__dirname,'battle.js')}};
global.performance={now:()=>clock};
global.requestAnimationFrame=cb=>{pending.set(++n,cb);return n;};
global.cancelAnimationFrame=id=>pending.delete(id);
require('./battle.js');
const b=global.OverDogsBattle;
const click=(host,a)=>{const node=host.querySelector('[data-action="'+a+'"]');assert.ok(node,'missing '+a);node.click();};
function frames(ms,hidden=false){document.hidden=hidden;for(let t=0;t<ms;t+=10){clock+=10;const cur=[...pending.values()];pending.clear();cur.forEach(f=>f(clock));}document.hidden=false;}
function run(scenario,speed,exercise){
  const host=new El('main'),calls=[],forms=[];
  const h=b.mount(host,{playerName:'Vàng',scenario,battleKey:'sample',onResult:x=>calls.push(x),onFormationChange:x=>forms.push(x)});
  const board=host.querySelector('.od-b-board');
  assert.equal(board.children.length,40);
  assert.equal(board.children[h.getFormation()[0]].style.gridArea,board.children[30].style.gridArea);
  assert.equal(new Set(board.children.slice(0,30).map(c=>c.style.gridArea)).size,30);
  if(exercise){
    click(host,'portrait0');click(host,'cell23');assert.equal(forms.at(-1)[0],23);
    click(host,'portrait0');click(host,'cell16');assert.deepEqual(forms.at(-1).slice(0,2),[16,23]);
    click(host,'reset');assert.deepEqual(h.getFormation(),b.standard);
  }
  click(host,'start');click(host,'speed'+speed);
  if(exercise){
    frames(750);click(host,'pause');let time=host.querySelector('.od-b-clock').textContent;
    frames(2500);assert.equal(host.querySelector('.od-b-clock').textContent,time);
    click(host,'pause');frames(800,true);assert.equal(host.querySelector('.od-b-clock').textContent,time);
  }
  frames(60000);assert.equal(calls.length,1);
  assert.equal(calls[0].battleKey,'sample');
  h.destroy();assert.equal(host.children.length,0);
  return calls[0];
}
const results=[1,2,4].map((speed,i)=>run('standard',speed,i===1));
const baseline=b.simulate(b.standard);
for(const r of results){assert.equal(r.outcome,baseline.outcome);assert.equal(r.rounds,baseline.rounds);assert.equal(r.turns,baseline.turns);assert.deepEqual(r.detail,baseline.detail);}
const loss=run('loss-demo',4,false);
assert.equal(loss.outcome,'lost');assert.deepEqual(loss.detail,b.simulate(b.loss).detail);
const host=new El('main');let backs=0;b.mount(host,{onBack:()=>backs++});click(host,'start');frames(200);click(host,'retreat');click(host,'stay');click(host,'retreat');click(host,'leave');assert.equal(backs,1);assert.equal(host.children.length,0);
console.log(JSON.stringify({standard:results.map((r,i)=>[1<<i,r.outcome,r.rounds,r.turns]),loss:[loss.outcome,loss.rounds,loss.turns],checks:['30 exact cells / 10 layered dogs','select/move/swap/reset','3 frame-loop rates preserve full trace','pause','visibility pause','one result callback','retreat/stay/leave','cleanup']}));

