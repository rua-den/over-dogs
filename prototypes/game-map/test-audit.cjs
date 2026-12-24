// Playwright UI smoke for the repo-local design board, not a Godot screenshot test.
// Optional: PLAYWRIGHT_MODULE, CHROMIUM_BINARY, AUDIT_CAPTURE_DIR (kept private).
const {chromium}=require(process.env.PLAYWRIGHT_MODULE || 'playwright');
const path=require('node:path'),{mkdirSync}=require('node:fs'),{pathToFileURL}=require('node:url'),assert=require('node:assert/strict');
(async()=>{
 const file=pathToFileURL(path.join(__dirname,'index.html')).href;
 const options={headless:true}; if(process.env.CHROMIUM_BINARY)options.executablePath=process.env.CHROMIUM_BINARY;
 const browser=await chromium.launch(options);
 const capture=process.env.AUDIT_CAPTURE_DIR;if(capture)mkdirSync(capture,{recursive:true});
 try {
  for(const [width,height] of [[320,568],[390,844],[1280,720]]){
   const page=await browser.newPage({viewport:{width,height}}),errors=[];
   page.on('pageerror',err=>errors.push(err.message));
   await page.goto(file,{waitUntil:'load'});
   assert.equal(await page.locator('#frames .frame').count(),52,'existing design frames');
   await page.locator('#openAudit').click();const dlg=page.locator('#nativeAudit');
   assert(await dlg.evaluate(n=>n.open));
   const roster=page.locator('#auditDog option');assert.equal(await roster.count(),12);
   let drawn=0;for(const value of await roster.evaluateAll(nodes=>nodes.map(n=>n.value))){
    await page.locator('#auditDog').selectOption(value);
    drawn+=await page.locator('#auditRows td a:text("Mở PNG")').count();
    assert.equal(await page.locator('#auditRows tr').count(),12);
   }
   assert.equal(drawn,60);
   await page.locator('#UX-001 summary').click();
   if(capture)await page.screenshot({path:path.join(capture,'audit-HTML-'+width+'.png')});
   await page.locator('[data-audit-frame]').click();assert(!(await dlg.evaluate(n=>n.open)));
   assert.equal(await page.locator('#layers [aria-current=true]').getAttribute('data-go'),'D5');
   await page.locator('#inspect [data-audit-issue]').click();
   assert(await page.locator('#UX-001').evaluate(n=>n.open));
   await page.keyboard.press('Escape');assert(!(await dlg.evaluate(n=>n.open)));
   // Exercise issue permalinks, including shader-free first load, not just modal buttons.
   await page.goto('about:blank');await page.goto(file+'#UX-002');
   assert(await dlg.evaluate(n=>n.open));assert(await page.locator('#UX-002').evaluate(n=>n.open));
   await page.keyboard.press('Escape');await page.goto('about:blank');await page.goto(file+'#ART-001');
   assert(await dlg.evaluate(n=>n.open));assert(await page.locator('#ART-001').evaluate(n=>n.open));
   assert.deepEqual(errors,[]);await page.close();
   console.log('PASS HTML '+width+'x'+height+': 52 frames, 144 cells, 60 actual fitted PNG links, frame D5, issue links and keyboard close.');
  }
 } finally{await browser.close();}
})().catch(err=>{console.error(err);process.exitCode=1;});
