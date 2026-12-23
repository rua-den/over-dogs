"""Packaged prototype audio regression on HTTP and direct file paths.
Requires Chromium + Playwright; no external network or file-origin overrides.
Usage: python tools/original-media-v1/verify-levels.py --browser /path/to/chromium [--report report.json]
"""
import argparse, functools, http.server, json, os, pathlib, subprocess, tempfile, threading
from playwright.sync_api import sync_playwright

ROOT=pathlib.Path(__file__).resolve().parents[2]
ap=argparse.ArgumentParser()
ap.add_argument('--browser',default=os.environ.get('CHROME_BIN','/usr/bin/chromium'))
ap.add_argument('--report',type=pathlib.Path)
args=ap.parse_args(); checks=[]; evidence={}
def ck(label,cond):
    if not cond: raise AssertionError(label)
    checks.append(label);print('PASS:',label,flush=True)

# Probe the native nodes, not the app's claimed settings. HTTP still uses the
# original Web Audio route and file playback only creates native Audio elements.
js="""(() => {
 const m=window.audioProbe={file:[],web:[],play:[]};
 const NativeAudio=window.Audio, create=BaseAudioContext.prototype.createGain;
 window.Audio=function(...args){const a=new NativeAudio(...args);m.file.push(a);
   a.addEventListener('playing',()=>m.play.push(a.currentSrc.split('/').pop()));return a};
 window.Audio.prototype=NativeAudio.prototype;
 BaseAudioContext.prototype.createGain=function(...args){const a=create.apply(this,args);m.web.push(a);return a};
})()"""
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a):pass

with tempfile.TemporaryDirectory() as tmp:
    pkg=pathlib.Path(tmp)/'public'
    subprocess.run(['python3',str(ROOT/'tools/package-xom-nho.py'),str(pkg)],check=True)
    srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(pkg)))
    threading.Thread(target=srv.serve_forever,daemon=True).start()
    prefix='http://127.0.0.1:'+str(srv.server_port)+'/'
    with sync_playwright() as pl:
        b=pl.chromium.launch(executable_path=args.browser,headless=True,ignore_default_args=['--mute-audio'],
                             args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--autoplay-policy=user-gesture-required'])
        evidence['chromium']=b.version
        def page(width,height):
            ctx=b.new_context(is_mobile=True,viewport={'width':width,'height':height},device_scale_factor=1,has_touch=True)
            ctx.add_init_script(js);p=ctx.new_page();p.set_default_timeout(6000)
            errors=[];p.on('pageerror',lambda e:errors.append(str(e)))
            return ctx,p,errors
        def click(p,k):
            p.locator('[data-a="'+k+'"]:visible').first.tap()
        def toggle(p,k):
            p.locator('[data-od-sound='+k+']').first.tap()
        def read(p):
            return p.evaluate("JSON.parse(localStorage.getItem('overdogs.presentation.v1'))")
        def key(p,k,keys):
            slider=p.locator('[data-od-level='+k+']');slider.focus()
            for k in keys: slider.press(k)
        def near(a,b):
            return abs(a-b)<.0002
        def gains(p):
            return p.evaluate('audioProbe.web.slice(0,3).map(n=>n.gain.value)')
        ctx,p,errors=page(320,568)
        # Seed original persisted schema *once*. No init script resets it on reload.
        p.goto(prefix);p.wait_for_selector('#adoption-form')
        p.evaluate("""localStorage.setItem('overdogs.presentation.v1',JSON.stringify({mute:false,music:false,sfx:true}))""")
        p.reload();p.wait_for_selector('#adoption-form')
        ck('HTTP: no audio playback or graph before first gesture',p.evaluate('!audioProbe.file.length&&!audioProbe.web.length'))
        p.keyboard.press('Tab')
        ck('HTTP: Tab focus navigation alone never starts audio',p.evaluate('!audioProbe.file.length&&!audioProbe.web.length'))
        click(p,'settings');p.get_by_role('slider',name='Âm lượng nhạc nền',exact=True).wait_for()
        music=p.get_by_role('slider',name='Âm lượng nhạc nền',exact=True)
        sfx=p.get_by_role('slider',name='Âm lượng hiệu ứng',exact=True)
        ck('HTTP: preserves legacy booleans and defaults volume only',music.input_value()==sfx.input_value()=='100'
           and p.locator('[data-od-sound=music]').get_attribute('aria-pressed')=='false')
        ck('320×568: sliders at least 44px tall, inside viewport and distinct',
           p.locator('.od-media-prefs').evaluate("""(el)=>{let last=0; return [...el.querySelectorAll('input')].every(i=>{
               const r=i.getBoundingClientRect(), previous=last;last=r.bottom;
               return r.x>=0&&r.right<=innerWidth&&r.y>=previous&&r.height>=44&&r.bottom<=innerHeight
           })}"""))
        toggle(p,'music')
        w=music.bounding_box()
        music.tap(position={'x':w['width']*.5,'y':w['height']*.5})
        ck('320×568: native touch changes the volume',40<=int(music.input_value())<=60)
        key(p,'music',['Home','ArrowRight','ArrowRight','ArrowRight','ArrowRight','ArrowRight'])
        key(p,'sfx',['End','ArrowLeft','ArrowLeft','ArrowLeft','ArrowLeft','ArrowLeft','ArrowLeft','ArrowLeft','ArrowLeft'])
        p.wait_for_timeout(150);m=gains(p)
        ck('HTTP: keyboard and accessible percentage at 25 and 60',
           (music.input_value(),sfx.input_value(),music.get_attribute('aria-valuetext'),sfx.get_attribute('aria-valuetext'))
           ==('25','60','25 phần trăm','60 phần trăm'))
        ck('HTTP: actual independent gain nodes 0.08 / 0.30',len(m)==3 and near(m[0],1) and near(m[1],.08) and near(m[2],.30))
        evidence['web_audio_25_60']=m
        toggle(p,'mute');p.wait_for_timeout(100)
        ck('HTTP: master mute preserves per-channel user levels',near(gains(p)[0],0) and music.input_value()=='25' and sfx.input_value()=='60')
        ck('HTTP: levels have persisted with legacy buttons',
           read(p)==dict(mute=True,music=True,sfx=True,musicLevel=25,sfxLevel=60))
        p.reload();click(p,'settings')
        ck('HTTP: reload restores mute and chosen levels',music.input_value()=='25' and sfx.input_value()=='60'
           and p.locator('[data-od-sound=mute]').get_attribute('aria-pressed')=='true')
        toggle(p,'mute');key(p,'music',['Home']);p.wait_for_timeout(130)
        ck('HTTP: zero music silences only music',near(gains(p)[1],0) and near(gains(p)[2],.30)
           and p.locator('[data-od-sound=music]').get_attribute('aria-pressed')=='true')
        ck('HTTP: uses Web Audio, no direct media fallback',p.evaluate('audioProbe.file.length===0'))
        ck('HTTP: no JS errors',not errors);ctx.close()

        fctx,p,errors=page(390,844)
        requests=[];p.on('request',lambda r:requests.append((r.resource_type,r.url)))
        p.goto((pkg/'index.html').as_uri());p.wait_for_selector('#adoption-form')
        ck('file: silent and no media request before first gesture',p.evaluate('!audioProbe.file.length&&!audioProbe.web.length'))
        click(p,'adopt')
        p.wait_for_function("""()=>audioProbe.file.some(a=>a.loop&&!a.paused&&a.readyState>=2&&a.currentTime>.1)""")
        ck('file: native local yard Ogg really plays',p.evaluate(
            """audioProbe.file.some(a=>a.loop&&a.currentSrc.endsWith('/yard.ogg')&&a.duration>22&&a.currentTime>.1)"""))
        click(p,'feed:0');p.wait_for_function('audioProbe.play.includes("feed.ogg")')
        click(p,'ball');p.wait_for_function('audioProbe.play.includes("ball.ogg")')
        click(p,'map');p.wait_for_function('audioProbe.play.includes("map.ogg")')
        ck('file: feed and ball events play Ogg, and map replaces yard',p.evaluate(
            """['feed.ogg','ball.ogg'].every(x=>audioProbe.play.includes(x))&&
                audioProbe.file.filter(a=>a.loop&&!a.paused).map(a=>a.currentSrc.split('/').pop()).join()==='map.ogg'"""))
        click(p,'stage');click(p,'battle')
        p.wait_for_function('audioProbe.play.includes("battle.ogg")')
        p.locator('[data-od-sound=mute]').tap()
        ck('file: battle quick mute stops all native elements',p.evaluate('audioProbe.file.every(a=>a.paused)'))
        p.locator('[data-od-sound=mute]').tap()
        ck('file: works without any fetch/XHR for local Oggs or Web Audio graph',not any(
            kind in ('fetch','xhr') and u.endswith('.ogg') for kind,u in requests) and p.evaluate('audioProbe.web.length===0'))
        p.locator('[data-action=back]').tap();click(p,'settings')
        key(p,'music',['Home','ArrowRight','ArrowRight','ArrowRight','ArrowRight','ArrowRight'])
        key(p,'sfx',['Home','ArrowRight','ArrowRight','ArrowRight','ArrowRight'])
        p.wait_for_function('audioProbe.file.filter(a=>a.loop&&!a.paused).length===1')
        fm=p.evaluate('audioProbe.file.find(a=>a.loop&&!a.paused).volume')
        ck('file: setting music level updates actual native media volume',near(fm,.08))
        # Trigger legitimate sound cue from current game adapter and sample its native level.
        p.evaluate("OverDogsSound.cue('ball')")
        p.wait_for_function("audioProbe.file.some(a=>!a.paused&&a.currentSrc.endsWith('/ball.ogg')&&a.currentTime>0)")
        fs=p.evaluate("audioProbe.file.find(a=>!a.paused&&a.currentSrc.endsWith('/ball.ogg')).volume")
        ck('file: SFX level applies independently on native cue',near(fs,.10))
        evidence['file_audio_25_20']=[fm,fs]
        ck('file: effects and track use only packaged file media',all(u.startswith('file:') for kind,u in requests if u.endswith('.ogg')))
        ck('file: no JS errors',not errors);fctx.close();b.close()
    srv.shutdown()
print(f'PASS: {len(checks)} audio-level checks; Chromium {evidence["chromium"]}')
if args.report: args.report.write_text(json.dumps(dict(checks=checks,evidence=evidence),indent=2)+'\n')
