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
   const roster=page.locator('#auditDog option');const inventory=await page.evaluate(()=>({dogs:NATIVE_AUDIT.dogs.length,items:NATIVE_AUDIT.items.length,fitted:NATIVE_AUDIT.dogs.reduce((n,d)=>n+Object.keys(d.layers).length,0)}));
   assert.equal(await roster.count(),inventory.dogs);
   let drawn=0;for(const value of await roster.evaluateAll(nodes=>nodes.map(n=>n.value))){
    await page.locator('#auditDog').selectOption(value);
    drawn+=await page.locator('#auditRows td a:text("Mở PNG")').count();
    assert.equal(await page.locator('#auditRows tr').count(),inventory.items);
   }
   assert.equal(drawn,inventory.fitted);
   await page.locator('#UX-001 summary').click();
   if(capture)await page.screenshot({path:path.join(capture,'audit-HTML-'+width+'.png')});
   await page.locator('#UX-001 [data-audit-frame="D5"]').click();assert(!(await dlg.evaluate(n=>n.open)));
   assert.equal(await page.locator('#layers [aria-current=true]').getAttribute('data-go'),'D5');
   await page.locator('#inspect [data-audit-issue="UX-001"]').click();
   assert(await page.locator('#UX-001').evaluate(n=>n.open));
   await page.keyboard.press('Escape');assert(!(await dlg.evaluate(n=>n.open)));
   // Exercise issue permalinks, including shader-free first load, not just modal buttons.
   await page.goto('about:blank');await page.goto(file+'#UX-002');
   assert(await dlg.evaluate(n=>n.open));assert(await page.locator('#UX-002').evaluate(n=>n.open));
   await page.keyboard.press('Escape');
   for(const id of ['ART-001','UX-003','UX-004','UX-005','UX-BATTLE-018']){
    await page.goto('about:blank');await page.goto(file+'#'+id);
    assert(await dlg.evaluate(n=>n.open));assert(await page.locator('#'+id).evaluate(n=>n.open));
    await page.keyboard.press('Escape');
   }
   // New native rows: direct links, status, responsive bounds, and bidirectional frame navigation.
   const nativeCards=[['NATIVE-CANDIDATE-078','P4'],['NATIVE-CANDIDATE-078','W7'],['NATIVE-MAP-060','C1'],['NATIVE-BATTLE-060','C4'],['NATIVE-TOWER-030','E1'],
      ['NATIVE-WEEKLY-001','E2'],['NATIVE-DAILY-001','B3'],['NATIVE-EPILOGUE-060','C5'],['NATIVE-GEAR-BAP','D5'],['NATIVE-LOCALE-001','G1'],['NATIVE-SHOP-001','F1']];
   for(const [id,frame] of nativeCards){
    await page.goto('about:blank'); await page.goto(file+'#'+id);
    assert(await dlg.evaluate(n=>n.open));
    assert(await page.locator('#'+id).evaluate(n=>n.open));
    const horizontal=await dlg.evaluate(n=>n.scrollWidth<=n.clientWidth+2);
    assert(horizontal,'dialog overflow '+id+' width '+width);
    assert(await page.locator('#'+id+' .audit-chip').count()===1);
    await page.locator('#'+id+' [data-audit-frame="'+frame+'"]').click();
    assert(!(await dlg.evaluate(n=>n.open)));
    assert.equal(await page.locator('#layers [aria-current=true]').getAttribute('data-go'),frame);
    await page.locator('#inspect [data-audit-issue="'+id+'"]').click();
    assert(await dlg.evaluate(n=>n.open));
    assert(await page.locator('#'+id).evaluate(n=>n.open));
    await page.keyboard.press('Escape');
    assert(!(await dlg.evaluate(n=>n.open)));
   }
   console.log('PASS HTML native rows '+width+'x'+height+': '+new Set(nativeCards.map(([id])=>id)).size+' audit IDs, '+nativeCards.length+' bidirectional frame jumps and modal bound/status checks; no screenshot claim.');
   assert.deepEqual(errors,[]);await page.close();
   console.log('PASS HTML '+width+'x'+height+': 52 frames, '+inventory.dogs*inventory.items+' cells, '+inventory.fitted+' actual fitted PNG links, frame D5, issue links and keyboard close.');
  }
 } finally{await browser.close();}
})().catch(err=>{console.error(err);process.exitCode=1;});
