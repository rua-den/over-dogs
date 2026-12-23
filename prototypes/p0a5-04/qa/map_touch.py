"""Map-only browser checks. Fresh tutorial and first campaign victory are played on real touch input;
no injected save, new balance, or simulated touchscreen perception. CHROME_BIN is optional."""
import argparse
import functools
import http.server
import json
import os
from pathlib import Path
import threading

from playwright.sync_api import sync_playwright

from yard_touch import finger


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('evidence', type=Path)
    parser.add_argument('--repo', type=Path, default=Path(__file__).resolve().parents[3])
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)

    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *_):
            pass

    server = http.server.ThreadingHTTPServer(('127.0.0.1', 0),
        functools.partial(Quiet, directory=args.repo.resolve()))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    checks, errors, bounds = [], [], []

    def check(name, result):
        assert result, name
        checks.append(name)
        print(name, flush=True)

    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path=os.environ.get('CHROME_BIN', '/usr/bin/chromium'),
            args=['--no-sandbox', '--disable-dev-shm-usage', '--disable-gpu'])
        page = browser.new_page(viewport={'width':320,'height':568}, has_touch=True, is_mobile=True,
            device_scale_factor=1, reduced_motion='reduce')
        page.on('pageerror', lambda error: errors.append(str(error)))
        page.on('response', lambda response: errors.append(f'{response.status} {response.url}') if response.status >= 400 else None)
        tap = lambda selector: finger(page, page.locator(selector))
        act = lambda action: tap(f'[data-a="{action}"]:visible')
        cp = lambda action: act('campaign:'+action)
        go = lambda: act('map')
        state = lambda:page.evaluate('state')
        saved = lambda:page.evaluate("localStorage.getItem('overdogs.p0a5.home.v004')")
        root = page.locator('#app')
        deck = page.locator('.od-map-deck')
        def shot(name):
            page.wait_for_function("()=>!document.querySelector('#live')?.textContent")
            page.screenshot(path=str(args.evidence/(name+'.png')), animations='disabled')
        def map_fit(name):
            result = page.evaluate("""()=>{const page=document.querySelector('#app'),world=document.querySelector('.od-map-world');
              const nodes=[...document.querySelectorAll('.od-map-world h1,.od-map-pin,.od-map-deck .od-map-btn')];
              const r=e=>e.getBoundingClientRect(); const d=[...document.querySelectorAll('.od-map-btn,.od-map-pin:is(button)')];
              return {view:[innerWidth,innerHeight],worldHeight:r(world).height,
                clip:Math.max(document.documentElement.scrollWidth,page.scrollWidth)>innerWidth,
                viewsOverlap:nodes.some((a,i)=>nodes.slice(i+1).some(b=>{const A=r(a),B=r(b);return A.left<B.right-1&&A.right>B.left+1&&A.top<B.bottom-1&&A.bottom>B.top+1})),
                minTap:Math.min(...d.map(e=>Math.min(r(e).width,r(e).height))),
                buttonBottom:Math.max(...d.map(e=>r(e).bottom))}}""")
            bounds.append({'name':name, **result})
            check(name+' map visible, ≥44px touch targets and no overlapping/overflowing controls',
                  result['worldHeight']>120 and not result['clip'] and not result['viewsOverlap'] and result['minTap']>=44 and result['buttonBottom']<=result['view'][1]+1)

        try:
            page.goto(f'http://127.0.0.1:{server.server_port}/')
            page.locator('#nickname').fill('Vàng QA')
            act('adopt'); act('feed:0'); go()
            check('actual first entry leads to shared campaign art with three map regions', page.locator('.od-map-pins li').count()==3 and
                  page.locator('[data-region="xom-nho"][data-state="next"]').count()==1 and
                  page.locator('.od-map-pins [data-state="locked"]').count()==2)
            before = saved(); map_fit('320 fresh'); shot('01-320-fresh-map')
            tap('.od-map-deck [data-a="stage"]'); check('tutorial objective, free entry and first reward are explicit',
                 'Đẩy lùi 5 quái' in root.inner_text() and 'Tập miễn phí' in root.inner_text() and '3 cơm' in root.inner_text())
            check('opening map and briefing never writes the live save', before==saved()); shot('02-320-tutorial-brief')
            act('battle'); tap('[data-action="start"]'); tap('[data-action="speed4"]'); act('claim')
            go()
            check('first claim updates exactly to 3 rice and first region still needs team',
                  state()['rice']==3 and '1/5' in deck.inner_text() and 'Tập hợp đàn' in deck.inner_text())
            cp('trail')
            check('3 original regions/5 canonical rows + distinct locked optional Sân lò gốm; four canonical locks explain the next step',
                  page.locator('.od-map-region:not([aria-label="Ngoại truyện"])').count()==3 and page.locator('.od-map-stop:not([data-stage="san-lo-gom"])').count()==5 and
                  page.locator('.od-map-region[aria-label="Ngoại truyện"] [data-stage="san-lo-gom"] .od-map-lock').count()==1 and
                  page.locator('[data-stage="san-lo-gom"] [data-a]').count()==0 and
                  page.locator('.od-map-stop[data-state="locked"]').count()==4 and
                  page.locator('.od-map-stop[data-state="locked"] [data-a]').count()==0 and 'Cần nhận thưởng Ngõ tre' in root.inner_text())
            shot('03-320-route'); go(); cp('team')
            for dog in ['collie','milo','golden','dachshund']:
                cp('recruit-'+dog)
            go(); tap('.od-map-deck [data-a="campaign:stage-0"]')
            check('direct map objective chooses actual Ngõ tre, with entry cost/reward and five dogs',
                  'Ngõ tre' in root.inner_text() and '1 cơm/lượt' in root.inner_text() and '4 cơm · 12 xu' in root.inner_text() and '5/5' in root.inner_text())
            before = saved(); cp('fight'); check('entering Ngõ tre setup leaves wallet and save unchanged', before==saved())
            tap('[data-action="start"]'); check('real Start debits exactly the existing single rice fee', state()['rice']==2)
            tap('[data-action="speed4"]')
            page.locator('[data-a="campaign:claim"]').wait_for(timeout=70000)
            go(); check('returning to map with campaign prize shows waiting notice and not credited',
                  state()['rice']==2 and deck.locator('[data-state="pending"]').count()==1 and 'Nhận thưởng' in deck.inner_text())
            shot('04-320-prize-pending'); cp('trail')
            check('victory awaiting claim does not yet unlock next fight', page.locator('[data-stage="ngo-tre"][data-state="pending"]').count()==1 and
                  page.locator('[data-stage="san-phoi-giu-co"][data-state="locked"]').count()==1)
            tap('[data-stage="ngo-tre"] [data-a="campaign:reward"]'); cp('claim')
            check('one claim adds exactly 4 rice + 12 coins and unlocks next', state()['rice']==6 and state()['coins']==12 and state()['campaign']['cleared']==['ngo-tre'])
            page.set_viewport_size({'width':390,'height':844}); page.reload(); go()
            map_fit('390 resumed'); shot('05-390-campaign-map')
            check('returning map highlights actual next Giữ sân phơi and retains reward once', 'Giữ sân phơi' in deck.inner_text() and
                  state()['rice']==6 and state()['coins']==12 and state()['campaign']['pendingStage'] is None)
            before = saved(); cp('trail')
            check('returning route marks previous done and next ready', page.locator('[data-stage="ngo-tre"][data-state="done"]').count()==1 and
                  page.locator('[data-stage="san-phoi-giu-co"][data-state="next"]').count()==1)
            shot('06-390-route'); cp('stage-0'); check('replay first reward cannot be mistaken for a repeat payout',
                  'Đã nhận · Đấu lại không cộng thêm' in root.inner_text())
            cp('trail'); cp('stage-1')
            check('hold objective distinguishes stage 2 from prologue; draw refund and save safe',
                  '2/3 cọc' in root.inner_text() and '20 giây' in root.inner_text() and 'Hòa hoàn lại cơm' in root.inner_text() and before==saved())
            shot('07-390-hold-brief')
            check('no page or HTTP errors', not errors)
        except BaseException as error:
            errors.append(repr(error))
            shot('failure')
            raise
        finally:
            result={'browser':browser.version,'device':'Linux Chromium, emulated phone-size touch', 'checks':checks,'errors':errors,'bounds':bounds}
            (args.evidence/'results.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
            browser.close()
            server.shutdown()


if __name__=='__main__':
    main()
