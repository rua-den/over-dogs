"""Deliberately seeded edge fixtures. Unlike placement_touch, these are not fresh-player playthroughs.
    CHROME_BIN=/path/to/chromium python3 qa/account_return_touch.py [--base http://localhost:8000/]
Checks older/malformed/forward-version saved slots without overwriting them. No screenshots contain user data.
"""
import argparse,functools,json,os,threading
from http.server import ThreadingHTTPServer
from playwright.sync_api import sync_playwright
from yard_touch import Quiet,ROOT,KEY,finger

def run(url):
    passed=[]
    def check(k,ok):
        assert ok,k
        passed.append(k)
    legacy={"v":1,"adopted":True,"name":"Bắp Mỡ","rice":7,"coins":13,"food":{"0":68},"owned":[0],"yard":[0],"fed":True,"mature":False,"previousBattleWon":False,"award":False,"away":None,"firstBattleClaimed":False}
    no_touch="{not valid json"
    with sync_playwright() as pw:
        b=pw.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--no-zygote','--renderer-process-limit=2'])
        def setup(raw):
            c=b.new_context(viewport={"width":360,"height":640},has_touch=True,is_mobile=True)
            c.add_init_script("if(!sessionStorage.getItem('fixture-loaded')){localStorage.setItem("+json.dumps(KEY)+","+json.dumps(raw)+");sessionStorage.setItem('fixture-loaded','1');}")
            p=c.new_page();p.goto(url);return c,p
        def action(p,key):finger(p,p.locator('[data-a="'+key+'"]'))
        def rawsave(p):return p.evaluate("k=>localStorage.getItem(k)",KEY)
        def scene(p,s):p.locator('#app[data-scene="'+s+'"]').wait_for()
        # A successful migration must retain the owner's household and money.
        c,p=setup(json.dumps(legacy,ensure_ascii=False));scene(p,'home')
        old=json.loads(rawsave(p))
        data=lambda s: {k:s[k] for k in ('name','rice','coins','owned','yard','food','fed','firstBattleClaimed')}
        check("v1 exact wallet/pack/name/meal survive migration",data(old)==data(legacy))
        check("legacy account creates no free recruits or unlocks",old['campaign']['team']==['vang'] and old['campaign']['cleared']==[] and not old['campaign']['activeRun'] and old['campaign']['pendingStage'] is None)
        c.close()
        for label,raw in [('malformed-json',no_touch),('unknown-home-version',json.dumps({**legacy,'v':999}))]:
            c,p=setup(raw);scene(p,'saveError')
            check(label+": original bytes retained at startup",rawsave(p)==raw)
            with p.expect_navigation():action(p,'reload')
            scene(p,'saveError');check(label+": retry does not overwrite",rawsave(p)==raw)
            action(p,'guest');scene(p,'welcome');action(p,'adopt');action(p,'feed:0')
            check(label+": temporary play does not overwrite",rawsave(p)==raw);c.close()
        future=json.dumps({**old,'firstBattleClaimed':True,'campaign':{'future-version':999}})
        c,p=setup(future);scene(p,'home');action(p,'map')
        check("unknown campaign extension shows recovery message",'Chưa đọc được chương' in p.locator('.book').inner_text())
        check("unknown campaign bytes preserved on open/navigation",rawsave(p)==future);c.close()
        # An invalid optional layout discards that layout only, not the household.
        for label,record in [
            ('out-of-range',{'members':['vang','guest-collie','guest-husky','guest-golden','guest-pembroke'],'cells':[88,16,18,25,29]}),
            ('wrong-squad',{'members':['unrelated']*5,'cells':[15,16,18,25,29]})]:
            c,p=setup(json.dumps({**old,'deployments':{'tutorial':record}},ensure_ascii=False))
            scene(p,'home');action(p,'map');action(p,'stage');action(p,'battle')
            check(label+": invalid saved layout falls back to correct Vàng starting square",p.locator('[data-unit="0"]').evaluate("e=>e.style.gridArea")=='5 / 3')
            check(label+": load does not clear household",data(json.loads(rawsave(p)))==data(legacy))
            c.close()
        print(json.dumps({"passed":len(passed),"checks":passed,"browser":b.version,"note":"deliberately seeded compatibility/error fixtures, not live owner saves"},ensure_ascii=False));b.close()
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('--base');args=ap.parse_args()
    if args.base:run(args.base)
    else:
        with ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(ROOT))) as srv:
            threading.Thread(target=srv.serve_forever,daemon=True).start()
            try:run(f'http://127.0.0.1:{srv.server_port}/')
            finally:srv.shutdown()
