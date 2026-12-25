"""Exercise the actual ODBattleIdle canvas at 4 headings and 2 real playback phases.
Uses a separate compositor as pixel oracle, not label-only checks. No gameplay save changes.
Normal player scene wiring and audio are out of scope for this component harness."""
from pathlib import Path
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
from functools import partial
from playwright.sync_api import sync_playwright
from PIL import Image
import argparse,os,threading,json
p=argparse.ArgumentParser();p.add_argument('out',type=Path);args=p.parse_args()
ROOT=Path(__file__).resolve().parents[1]
HTML='''<!doctype html><html><body style="margin:0;background:#e9e3cb"><main></main><script src="/battle/idle-catalog.js"></script><script src="/battle/idle-renderer.js"></script></body></html>'''.encode()
class Server(SimpleHTTPRequestHandler):
    def log_message(self,*args):pass
    def do_GET(self):
        if self.path=='/proof':
            self.send_response(200);self.send_header('Content-Type','text/html');self.end_headers();self.wfile.write(HTML)
        else:super().do_GET()
srv=ThreadingHTTPServer(('127.0.0.1',0),partial(Server,directory=str(ROOT)));threading.Thread(target=srv.serve_forever,daemon=True).start()
args.out.mkdir(exist_ok=True,parents=True)
items=['field-vest','soft-paws','leather-paws','runner-paws','cloth-band','blue-band','guard-band','red-collar','reed-collar','tin-collar']
kit=['field-vest','runner-paws','guard-band','tin-collar']
rows=['down','left','right','up'];checks=[];errors=[]
def check(name,value):
    if not value:raise AssertionError(name)
    checks.append(name)
try:
 with sync_playwright() as w:
    br=w.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
    ctx=br.new_context(viewport={'width':640,'height':480},reduced_motion='no-preference');pg=ctx.new_page();pg.on('pageerror',lambda err:errors.append(str(err)))
    pg.goto('http://127.0.0.1:'+str(srv.server_port)+'/proof');pg.clock.install()
    pg.evaluate("""async items=>{
      const load = async url=>{ const i=new Image();i.src=url;await i.decode();return i;};
      const master=await load('/art/battle-idle-v1/vang-battle.png');
      const layers=new Map(await Promise.all(items.map(async id=>[id,await load('/art/gear-vang-idle-v1/'+id+'.png')])));
      const dirs=ODBattleIdleCatalog.directions;const cache=new Map();
      function expected(ids,face,f){
        const k=ids+'|'+face+'|'+f;if(cache.has(k))return cache.get(k);
        const c=document.createElement('canvas');c.width=c.height=128;const cx=c.getContext('2d');const row=dirs.indexOf(face);
        for(const l of [master,...ids.map(x=>layers.get(x))])cx.drawImage(l,f*128,row*128,128,128,0,0,128,128);
        const pixels=cx.getImageData(0,0,128,128).data; cache.set(k,pixels);return pixels;
      }
      let board=null;const stages=new Map();
      function subject(key,ids,identity='vang-battle',battle=false,opposed=false){
        const host=document.createElement('span');host.id=key;document.querySelector('main').append(host);let sel;
        // All intended subjects use id 0 for identical time origins on separate board instances.
        const b=ODBattleIdle.create();if(battle){b.add(host,{id:0,art:identity,foe:opposed,dir:1,pos:12},false,ids);}
        else sel=b.actor(host,0,identity,'down',ids);
        stages.set(key,{b,sel,ids,host});return host;
      }
      function test(key,face,frame){
        const s=stages.get(key), cv=s.host.querySelector('canvas');if(!cv || cv.hidden || cv.dataset.facing!==face||cv.dataset.frame!==String(frame))return 'wait';
        const ids=s.ids, labels=cv.dataset.equippedItems||'';
        if(labels!==ids.join(' ')||cv.dataset.equippedFrames!=='idle:'+face+':'+frame)return 'wait';
        const a=cv.getContext('2d').getImageData(0,0,128,128).data, b=expected(ids,face,frame), n=expected([],face,frame);
        let changed=0;for(let i=0;i<a.length;i+=4){
            if(a[i]!==b[i]||a[i+1]!==b[i+1]||a[i+2]!==b[i+2]||a[i+3]!==b[i+3])return 'wrong composite';
            if(a[i]!==n[i]||a[i+1]!==n[i+1]||a[i+2]!==n[i+2]||a[i+3]!==n[i+3])changed++;
        }
        return changed;
      }
      window.S={subject,stages,test,select:key=>stages.get(key),clear:()=>{for(const v of stages.values()){v.b.destroy();v.host.remove();}stages.clear();}};
    }""",items)
    for id in items:pg.evaluate('id=>{S.subject(id,[id]);}',id)
    pg.evaluate('ids=>{S.subject("kit",ids);S.subject("normal",ids,"vang",true,false);S.subject("adult",ids,"co-vang");S.subject("named",ids,"na");S.subject("bad",ids,"vang-battle",true,true);}',kit)
    pg.wait_for_selector('#kit canvas[data-equipped-items]',state='attached');pg.wait_for_selector('#normal canvas[data-equipped-items]',state='attached')
    pg.wait_for_selector('#adult canvas:not([hidden]),#named canvas:not([hidden])',state='attached')
    check('authored battle Vàng alias receives gear',pg.locator('#normal canvas').get_attribute('data-equipped-items')==' '.join(kit))
    check('adults, Na and false opposing Vàng never receive puppy equipment',pg.locator('#adult [data-equipped-items],#named [data-equipped-items],#bad [data-equipped-items]').count()==0)
    native=[];cover=[]
    for face in rows:
        pg.evaluate('(face)=>{for(const [k,v] of S.stages)if(v.sel)v.sel(face,true);}',face)
        got={};captures={}
        for _ in range(110):
            result=pg.evaluate('([keys,face])=>Object.fromEntries(keys.flatMap(key=>[0,1].map(i=>[key+":"+i,S.test(key,face,i)])))',[items+['kit'],face])
            for k,val in result.items():
                if isinstance(val,int):got[k]=val
                elif val!='wait':raise AssertionError((face,k,val))
            for f in [0,1]:
                if f not in captures and ('kit:'+str(f)) in result and isinstance(result['kit:'+str(f)],int):
                    # Capture drawn canvas bytes immediately; normal locator screenshots may advance clock a frame.
                    import base64,io
                    pixels=pg.locator('#kit canvas').evaluate('e=>e.toDataURL().split(",")[1]')
                    captures[f]=Image.open(io.BytesIO(base64.b64decode(pixels))).convert('RGBA')
            if len(got)==2*(len(items)+1) and len(captures)==2:break
            pg.clock.run_for(35)
        for key in items+['kit']:
            for frame in [0,1]:
                n=got.get(key+':'+str(frame),0);check(f'{key} {face} {frame} exact composite, visible difference',n>3)
                cover.append({'item':key,'direction':face,'frame':frame,'differentPixels':n})
        native.extend(captures[f] for f in [0,1])
    pg.evaluate("()=>S.stages.get('kit').sel('up',false)");check('real Run path suppresses Idle canvas',pg.locator('#kit canvas').evaluate('e=>e.hidden'))
    pg.evaluate("()=>S.stages.get('kit').sel('up',true)");pg.emulate_media(reduced_motion='reduce');pg.clock.run_for(100)
    pg.wait_for_function("""()=>window.matchMedia('(prefers-reduced-motion: reduce)').matches && document.querySelector('#kit canvas').dataset.frame==='0'""",polling=50,timeout=2500)
    check('reduced motion retains correct fitted frame 0',isinstance(pg.evaluate("()=>S.test('kit','up',0)"),int))
    pg.evaluate('()=>S.clear()');br.close()
    board=Image.new('RGB',(256,512),'#e3dec9')
    for i,im in enumerate(native):board.paste(im,((i%2)*128,(i//2)*128),im)
    board.save(args.out/'chromium-fitted-8.webp',lossless=True)
    check('no browser errors',not errors)
finally:
 srv.shutdown();(args.out/'browser-checks.json').write_text(json.dumps({'checks':checks,'visualCoverage':locals().get('cover',[]),'errors':errors},indent=2)+'\n')
print(f'{len(checks)} checks, {len(cover)} exact rendered composites.')
