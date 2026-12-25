"""Fresh save to boss using the shipped HTML UI, tap input and natural ×4 playback.

CHROME_BIN=/path/to/chromium python3 qa/campaign_touch.py --output /tmp/overdogs-campaign
"""
import argparse
import functools
import json
import os
import tempfile
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path
from playwright.sync_api import sync_playwright
from yard_touch import ROOT,KEY,Quiet,finger

def run(url, out):
    report={'result':'RUNNING','actions':'actual DOM tap; no save injection; partial automation does not measure human pacing','stages':[]}
    with sync_playwright() as pw:
        browser=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),
            args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--renderer-process-limit=2','--no-zygote'])
        report['browser']=browser.version
        ctx=browser.new_context(viewport={'width':390,'height':844},is_mobile=True,has_touch=True,device_scale_factor=1,reduced_motion='reduce')
        p=ctx.new_page();p.set_default_timeout(45000)
        errors=[]
        p.on('pageerror',lambda e:errors.append(str(e)));p.on('response',lambda r:errors.append(f'{r.status} {r.url}') if r.status>=400 else None)
        def go(key):
            finger(p,p.locator('[data-a="'+key+'"]'))
        def c(key):
            go('campaign:'+key)
        def in_battle(key):
            try:finger(p,p.locator('[data-action="'+key+'"]'))
            except Exception:
                print('BATTLE VIEW',key, p.locator('body').inner_text(), 'PAGE ERRORS',errors,flush=True)
                raise
        def scene(key):
            p.locator('#app[data-scene="'+key+'"]').wait_for(timeout=60000)
        def saved():
            return p.evaluate('(k)=>JSON.parse(localStorage.getItem(k))',KEY)
        def screenshot(name):
            p.screenshot(path=str(out/(name+'.png')),animations='disabled')
        p.goto(url);scene('welcome');p.locator('#nickname').fill('Vàng Mơ');go('adopt');go('feed:0');go('map');go('stage');go('battle')
        assert p.locator('[data-unit]').count()==10 and saved()['owned']==[0]
        in_battle('start');in_battle('speed4');scene('result')
        assert saved()['rice']==0 and saved()['award']
        go('claim');scene('home');p.reload()
        assert saved()['rice']==3 and saved()['owned']==[0] and not saved()['award']
        c('team')
        for friend in ('collie','milo','golden','dachshund'):
            c('recruit-'+friend)
        assert len(saved()['campaign']['team'])==5 and len(saved()['owned'])==5
        ids=['ngo-tre','san-phoi-giu-co','bo-muong','ben-nuoc','dau-lang']
        for i,id_ in enumerate(ids):
            c('trail');c('stage-'+str(i));c('fight');scene('campaignFight')
            p.locator('.od-mvp-battle[data-stage="'+id_+'"]').wait_for()
            assert p.locator('[data-unit]').count()==10
            before=time.monotonic()
            in_battle('start');in_battle('speed4')
            if i==1:screenshot('campaign-three-stakes')
            if i==4:screenshot('campaign-boss')
            scene('campaignReward')
            row=saved()['campaign']['pendingStage']
            assert row and row['id']==id_,(id_,saved()['campaign'],p.locator('body').inner_text())
            old_cash=saved()['coins']
            p.reload();scene('home');c('reward')
            if i==4:screenshot('campaign-boss-reward')
            c('claim');scene('map')
            x=saved()
            assert x['campaign']['cleared']==ids[:i+1] and not x['campaign']['pendingStage']
            assert x['coins']==old_cash+row['coins']
            report['stages'].append({'id':id_,'wall_seconds_from_start_through_reload_claim':round(time.monotonic()-before,2),'cleared':len(x['campaign']['cleared']),'rice':x['rice'],'coins':x['coins']})
            print('PASS',id_,report['stages'][-1],flush=True)
            go('lineup');scene('campaignTeam')
            if i==0:
                c('recruit-pug')
            if i<4:
                subject,gear=[('vang','red-collar'),('golden','cloth-band'),('milo','soft-paws'),('vang','guard-band')][i]
                c('care-'+subject);c('gear');c('equip-'+gear);c('team')
            if 0<i<4:
                for member in saved()['campaign']['team']:
                    c('care-'+member)
                    if i==3 and p.locator('[data-a="campaign:meal"]').is_enabled():c('meal')
                    if p.locator('[data-a="campaign:train"]').is_enabled():c('train')
                    c('team')
        p.reload();scene('home');last=saved()
        assert len(last['owned'])==6 and len(last['yard'])==6 and len(last['campaign']['team'])==5
        assert last['campaign']['cleared']==ids and last['campaign']['land'] and not errors,errors
        go('map');c('trail');screenshot('campaign-complete')
        assert p.locator('.book').inner_text().count('Đã qua')==5
        ctx.close();browser.close()
    report.update(result='PASS',errors=errors,not_tested=['physical mobile device','human pacing/aesthetic'])
    (out/'campaign-touch.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
    print('PASS all 5 real stages via controls, plus original guest tutorial, recruitment, care, claims/reloads and six earned dogs.',out)

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--output',type=Path);p.add_argument('--base');a=p.parse_args()
    out=a.output or Path(tempfile.mkdtemp(prefix='overdogs-campaign-'));out.mkdir(parents=True,exist_ok=True)
    if a.base:run(a.base,out)
    else:
        with ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(ROOT))) as server:
            threading.Thread(target=server.serve_forever,daemon=True).start()
            try:run(f'http://127.0.0.1:{server.server_port}/prototypes/p0a5-04/index.html',out)
            finally:server.shutdown()
