"""Optional integration check: point -- candidate Milo atlas (not the private photo).
Usage: CHROME_BIN=/path/chrome python3 qa/milo-idle.py /path/to/assets/milo/v002/idle.png
Checks old package alone; tests actual alternate bytes only inside an isolated temporary checkout.
"""
import sys,tempfile,shutil,os,hashlib,json
from pathlib import Path
from PIL import Image,ImageChops
from playwright.sync_api import sync_playwright
D=Path(__file__).resolve().parents[1];atlas=Path(sys.argv[1])
if not atlas.is_file():raise SystemExit('Provide dedicated idle.png (512 × 1024).')
im=Image.open(atlas).convert('RGBA');assert im.size==(512,1024);assert ImageChops.difference(im.crop((0,0,256,256)),im.crop((256,0,512,256))).convert('RGB').getbbox()
runs=[]
with tempfile.TemporaryDirectory() as tmp:
 root=Path(tmp);proto=root/'prototypes'/D.name;proto.mkdir(parents=True);(root/'prototypes/p0a5-03').symlink_to(D.parent/'p0a5-03',target_is_directory=True)
 for f in ['app.js','style.css','index.html']:shutil.copy2(D/f,proto/f)
 (proto/'battle').symlink_to(D/'battle',target_is_directory=True)
 shutil.copytree(D/'art',proto/'art');dest=root/'assets/milo/v002/idle.png';dest.parent.mkdir(parents=True);shutil.copy2(atlas,dest)
 with sync_playwright() as pl:
  br=pl.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--in-process-gpu','--no-zygote'])
  for fixture in ['legacy','correct','wrong-size']:
   override=(('miloIdle:null') if fixture=='legacy' else ('miloIdle:"../../assets/milo/v002/idle.png"'))
   (proto/'art/asset-set.js').write_text('window.OverDogsArtSet={'+override+'};')
   if fixture=='wrong-size':shutil.copy2(D.parent/'p0a5-03/milo256.png',dest)
   for motion in ['reduce','no-preference']:
    ctx=br.new_context(viewport={'width':360,'height':640},has_touch=True,is_mobile=True,reduced_motion=motion,device_scale_factor=1)
    p=ctx.new_page();req=[];p.on('request',lambda r:req.append(r.url));p.goto((proto/'index.html').as_uri()+'?scene=profile');p.wait_for_selector('.profile');p.locator('[data-a=kennel]').first.tap();p.locator('[data-a="pick:2"]').tap();p.locator('[data-a=profile]').tap();m=p.locator('.profile .pup.milo');m.wait_for()
    if fixture=='correct':p.wait_for_function('document.querySelector("#app").dataset.miloAtlas==="idle-v002"')
    value=m.evaluate("""e=>{const st=()=>getComputedStyle(e);const a=e.getAnimations().find(x=>x.animationName==='od-milo-idle');let samples=[];for(const t of [0,419,420,839,840]){if(a){a.pause();a.currentTime=t}samples.push(st().backgroundPositionX)}return{samples,size:st().backgroundSize,ym:st().backgroundPositionY,source:st().backgroundImage.split('/').at(-1).split('"')[0],animation:st().animationName}}""")
    if fixture=='correct':
     assert value['size']=='200% 400%' and value['ym']=='0%' and value['source']=='idle.png',value
     assert value['samples']==(['0%','0%','100%','100%','0%'] if motion=='no-preference' else ['0%']*5),value
     assert value['animation']==('od-milo-idle' if motion=='no-preference' else 'none'),value
    else:
     assert value['size']=='400% 400%' and value['source']=='milo256.png' and all(abs(float(s[:-1])-33.3333)<.001 for s in value['samples']),value
     assert not p.locator('#app[data-milo-atlas="idle-v002"]').count()
     if fixture=='legacy':assert not any('assets/milo/v002' in u for u in req)
    runs.append({'package':fixture,'motion':motion,'verified':value});ctx.close()
  br.close()
(D/'qa/milo-idle-results.json').write_text(json.dumps({'temporary_fixture_only':True,'candidate_atlas_sha256':hashlib.sha256(atlas.read_bytes()).hexdigest(),'pass':len(runs),'cases':runs},indent=2))
print(len(runs),'PASS idle binding')
