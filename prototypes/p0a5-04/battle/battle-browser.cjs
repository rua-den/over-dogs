const assert=require('node:assert/strict'),{chromium}=require('playwright'),{pathToFileURL}=require('node:url'),path=require('node:path'),fs=require('node:fs');
const executable=process.env.OD_BROWSER;
const out=process.argv[2]||__dirname;
const url=pathToFileURL(path.join(__dirname,'battle-harness.html')).href;
(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:executable,args:['--no-sandbox','--disable-dev-shm-usage','--allow-file-access-from-files']});
 try {
  const cases=[[360,640,1,'standard'],[320,568,2,'standard'],[390,844,4,'standard'],[320,568,4,'loss-demo']];
  const results=await Promise.all(cases.map(async ([width,height,speed,scenario],i)=>{
   const ctx=await browser.newContext({viewport:{width,height},isMobile:true,hasTouch:true,deviceScaleFactor:1});
   const page=await ctx.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
   try{
    await page.goto(url+'?scenario='+scenario);
    await page.locator('.od-b-board').waitFor({state:'visible'});
    await page.locator('.od-b-dog').last().evaluate(img=>img.decode());
    const geometry=await page.evaluate(()=>{
      const box=e=>{const b=e.getBoundingClientRect();return{left:b.left,top:b.top,right:b.right,bottom:b.bottom,width:b.width,height:b.height};};
      const tiles=Array.from(document.querySelectorAll('.od-b-tile'));const b=document.querySelector('.od-b-board'),g=getComputedStyle(b);
      return {tiles:tiles.map(box),board:box(b),scene:box(document.querySelector('.od-b-scene')),dock:box(document.querySelector('.od-b-dock')),
        cols:g.gridTemplateColumns.split(' ').length,rows:g.gridTemplateRows.split(' ').length,
        portraits:document.querySelectorAll('.od-b-portrait').length,
        assets:Array.from(document.images).every(x=>x.complete&&x.naturalWidth===64),scroll:[document.documentElement.scrollWidth,document.documentElement.scrollHeight]};
    });
    assert.equal(geometry.tiles.length,30);assert.equal(geometry.cols,5);assert.equal(geometry.rows,6);
    assert.ok(geometry.tiles.every(t=>Math.abs(t.width-t.height)<1));
    assert.ok(geometry.tiles.slice(15).every(t=>t.width>=44&&t.height>=44));
    assert.equal(geometry.portraits,5);assert.ok(geometry.assets);assert.deepEqual(geometry.scroll,[width,height]);
    assert.ok(geometry.board.height<=height*.60+2.1);assert.ok(geometry.board.top>=geometry.scene.top-1);assert.ok(geometry.board.bottom<=geometry.scene.bottom+1);assert.ok(geometry.dock.bottom<=height+1);
    if(i===0||i===1)await page.screenshot({path:path.join(out,'battle-formation-'+width+'x'+height+'.png')});
    if(i===0){
      const slot=page.locator('[data-action=cell22]');await page.locator('[data-action=portrait0]').tap();assert.equal(await slot.getAttribute('aria-pressed'),'true');
      await page.locator('[data-action=cell23]').tap();assert.match(await page.locator('[data-action=cell23]').getAttribute('aria-label'),/Vàng/);
      await page.locator('[data-action=reset]').tap();assert.match(await slot.getAttribute('aria-label'),/Vàng/);
    }
    await page.locator('[data-action=start]').tap();
    await page.locator('[data-action=speed'+speed+']').tap();
    if(i===0||i===1){
      await page.waitForTimeout(700);
      await page.locator('[data-action=pause]').tap();
      const saved=await page.locator('.od-b-clock').innerText();
      await page.waitForTimeout(400);
      assert.equal(await page.locator('.od-b-clock').innerText(),saved);
      await page.screenshot({path:path.join(out,'battle-combat-'+width+'x'+height+'.png')});
      await page.locator('[data-action=pause]').tap();
    }
    await page.waitForFunction(()=>!!window.lastBattle,{},{timeout:35000});
    const result=await page.evaluate(()=>lastBattle);
    assert.deepEqual(errors,[]);
    return {width,height,speed,scenario,cell:geometry.tiles[0].width,result};
   }finally{await ctx.close();}
  }));
  for(const r of results.slice(0,3)){assert.equal(r.result.outcome,'won');assert.deepEqual(r.result.detail,results[0].result.detail);}
  assert.equal(results[3].result.outcome,'lost');
  fs.writeFileSync(path.join(out,'battle-browser-results.json'),JSON.stringify(results,null,2));
  console.log(JSON.stringify(results.map(({result:{outcome,rounds,turns},...v})=>({...v,outcome,rounds,turns}))));
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});

