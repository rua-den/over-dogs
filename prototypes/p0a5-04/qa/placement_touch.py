"""Verify tutorial/earned-party formations through the shipped entry, real touch and reload.
Run: CHROME_BIN=/path/to/chromium python3 qa/placement_touch.py
No save injection, hand-built simulator calls, debug URL or engine time manipulation.
"""
import argparse
import functools
import json
import os
import threading
from http.server import ThreadingHTTPServer
from playwright.sync_api import sync_playwright
from yard_touch import Quiet, ROOT, KEY, finger


def run(url):
    checks = []
    def check(name, condition):
        assert condition, name
        checks.append(name)
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.environ.get("CHROME_BIN", "/usr/bin/chromium"),
            args=["--no-sandbox", "--disable-dev-shm-usage", "--disable-gpu", "--no-zygote", "--renderer-process-limit=2"])
        ctx = browser.new_context(viewport={"width":360, "height":640}, has_touch=True, is_mobile=True)
        p = ctx.new_page()
        failures=[]
        p.on("pageerror",lambda e: failures.append(str(e)))
        p.on("response",lambda r: failures.append(str(r.status)+" "+r.url) if r.status>=400 else None)
        def go(action):
            finger(p,p.locator('[data-a="'+action+'"]'))
        def batt(action):
            finger(p,p.locator('[data-action="'+action+'"]'))
        def position():
            return p.locator('[data-unit="0"]').evaluate("el=>el.style.gridArea")
        def wallet():
            x=p.evaluate("(k)=>JSON.parse(localStorage.getItem(k))",KEY)
            return x['rice'],x['coins']
        def arrive_campaign():
            go("map");go("campaign:trail");go("campaign:stage-0");go("campaign:fight")
        p.goto(url);p.locator("#nickname").fill("Vàng Mơ");go("adopt");go("feed:0");go("map")
        check("tutorial explains elimination before deployment","đẩy lùi 5 quái phá sân" in p.locator(".slab").inner_text())
        go("stage");go("battle");base=position();wallet0=wallet()
        batt("portrait0");batt("cell15");set_pos=position()
        check("actual deployment moved",base!=set_pos)
        batt("back");go("stage");go("battle");check("map/back keeps formation",position()==set_pos)
        p.reload();go("map");go("stage");go("battle")
        check("fresh return restores tutorial formation",position()==set_pos)
        check("formation/reload does not charge rice",wallet()==wallet0)
        batt("reset");check("reset restores default",position()==base)
        batt("start");batt("speed4");batt("pause");clock=p.locator(".od-b-clock")
        frozen=clock.inner_text();p.wait_for_timeout(450)
        check("pause freezes simulation",clock.inner_text()==frozen)
        batt("pause");p.locator("#app[data-scene=result]").wait_for(timeout=45000)
        check("actual tutorial awards only after claim",wallet()==wallet0)
        go("claim");p.reload();check("claim survives reload once",wallet()[0]==wallet0[0]+3)
        go("campaign:team")
        for name in ["collie","milo","golden","dachshund"]:go("campaign:recruit-"+name)
        arrive_campaign();before=wallet()
        check("campaign starts with its own layout",position()==base)
        batt("portrait0");batt("cell20");campaign_pos=position();check("campaign placement changes",campaign_pos!=base)
        p.reload();arrive_campaign();check("same squad restores own campaign formation",position()==campaign_pos)
        check("pre-start moves/reload never incur battle fee",wallet()==before)
        # Return to tutorial via normal map/trail. Tutorial default was explicitly reset above.
        batt("back");go("campaign:trail");go("stage");go("battle")
        check("campaign edits do not replace tutorial formation",position()==base)
        check("no JavaScript/asset errors",not failures)
        print(json.dumps({"passed":len(checks),"checks":checks,"simulator":"Linux Chromium touch, 360x640", "browser":browser.version},ensure_ascii=False))
        ctx.close();browser.close()


if __name__=="__main__":
    ap=argparse.ArgumentParser();ap.add_argument("--base");args=ap.parse_args()
    if args.base:run(args.base)
    else:
        with ThreadingHTTPServer(("127.0.0.1",0),functools.partial(Quiet,directory=str(ROOT))) as srv:
            threading.Thread(target=srv.serve_forever,daemon=True).start()
            try:run("http://127.0.0.1:"+str(srv.server_port)+"/")
            finally:srv.shutdown()
