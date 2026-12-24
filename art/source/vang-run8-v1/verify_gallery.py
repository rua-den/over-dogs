"""Exercise the real local review HTML in Chromium. No public deployment."""
from pathlib import Path
import os
from playwright.sync_api import sync_playwright
p=Path(__file__).resolve().parent
with sync_playwright() as pw:
    browser=pw.chromium.launch(headless=True,executable_path=os.environ.get('CHROMIUM_BIN', '/usr/bin/chromium'))
    for width in [390,1280]:
        page=browser.new_page(viewport={'width':width,'height':800},reduced_motion='reduce')
        errors=[]; page.on('pageerror',lambda e:errors.append(str(e)))
        page.goto((p/'review.html').as_uri(),wait_until='load')
        for d in page.locator('#dir option').evaluate_all('(o)=>o.map(e=>e.value)'):
            page.select_option('#dir',d);page.wait_for_function('document.querySelector("#strip").naturalWidth>0')
            for i in list(range(1,12))+[0]:
                page.click('#step')
                assert page.locator('#counter').evaluate('(e)=>e.value') == str(i+1)+'/12'
            page.locator('#idx').evaluate("(e)=>{e.value=7;e.dispatchEvent(new Event('input'))}");page.wait_for_function('document.querySelector("#counter").value==="8/12"')
            assert d.upper() == page.locator('#dir option:checked').inner_text()
            assert page.locator('#src').get_attribute('href').endswith('.png')
            assert page.evaluate('document.documentElement.scrollWidth <= window.innerWidth')
        page.select_option('#dir','se');page.locator('#idx').evaluate("(e)=>{e.value=3;e.dispatchEvent(new Event('input'))}")
        page.wait_for_function('document.querySelector("#counter").value==="4/12"')
        page.screenshot(path=p/'proof'/f'review-{width}.png')
        page.locator('#play').click();page.wait_for_function('document.querySelector("#counter").value!=="4/12"')
        assert not errors,errors
        print(f'PASS Chromium Linux local file:// {width}px: direction select, PNG preview, 12-frame scrub, motion toggle and no horizontal overflow')
        page.close()
    browser.close()
