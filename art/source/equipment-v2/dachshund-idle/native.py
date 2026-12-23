"""Use the unchanged reusable Godot wardrobe node in an isolated Lạp Xưởng scene."""
from pathlib import Path
import argparse,importlib.util,json
from PIL import Image,ImageDraw
from export import HERE,BASE,OUT,art,DIRS,S,SHA,ORDER
repo=art.ROOT
engine_dir=repo/'tools/godot-worn-idle'
spec=importlib.util.spec_from_file_location('godot_wardrobe_fixture',engine_dir/'import_worn.py')
native=importlib.util.module_from_spec(spec);spec.loader.exec_module(native)
p=argparse.ArgumentParser();p.add_argument('out',type=Path);p.add_argument('--godot',default='godot');p.add_argument('--evidence',type=Path)
args=p.parse_args();folder=args.out.resolve()
assert not folder.is_relative_to(repo) and (not folder.exists() or not any(folder.iterdir())),'Use a new, empty destination outside this repository'
m=json.loads((OUT/'manifest.json').read_text())
assert m['identity']==m['saveOwner']=='dachshund' and m['age']=='adult' and m['actions']==['idle']
assert m['cell']==[S,S] and m['pivot']==[64,119] and m['directions']==DIRS and m['frameMs']==[1060,160] and m['attachmentOrigin']==[0,0] and m['paintOrder']==ORDER
assert set(m['items'])=={x for ids in native.ITEMS.values() for x in ids}
sources={'base':BASE};values={'base':SHA}
for slot,ids in native.ITEMS.items():
    for id in ids:
        item=m['items'][id];assert item['file']==id+'.png' and item['slot']==slot
        sources[id]=OUT/item['file'];values[id]=item['sha256']
images={}
for k,file in sources.items():
    # Preserve all PNG bytes; only the independent pixel oracle decodes transparency.
    assert art.sha(file)==values[k]
    o=Image.open(file).convert('RGBA');assert o.size==(2*S,4*S)
    for r in range(4):
        for i in (0,1):
            box=o.getchannel('A').crop((i*S,r*S,(i+1)*S,(r+1)*S))
            bounds=box.getextrema();assert bounds[0]==0 and bounds[1]>0
    images[k]=o
meta={'schema':1,'identity':'dachshund','sourceAge':'adult','action':'idle','directions':DIRS,'cell':S,'pivot':m['pivot'],'attachmentOrigin':[0,0],
      'frames':2,'durationMs':{f:m['frameMs'] for f in DIRS},'facingScale':dict.fromkeys(DIRS,1),
      'paintOrder':ORDER,'slots':native.ITEMS,'sourceSHA256':values,'sourceManifestSHA256':art.sha(OUT/'manifest.json')}
native.prepare(folder,meta,sources,images)
# Change only the temporary Vàng-labelled QA scene and the identity test corpus.
# The shared renderer (wardrobe.gd) and bank generator (build.gd) stay exact.
verify=folder/'verify.gd';s=verify.read_text()
s=s.replace('"vang-battle"', '"dachshund"').replace('juvenile clothing','adult Dachshund clothing').replace('Vàng or','Lạp Xưởng or').replace('on Vàng','on Lạp Xưởng')
s=s.replace('["milo","idle",false]', '["vang-battle","idle",false]')
before='\t\tactor.set_playing(false)\n\t\tcounters.facing_playbacks += 1'
assert s.count(before)==1
s=s.replace(before,'''		await create_timer(float(data.durationMs[direction][1]) / 1000.0 + 0.036).timeout
		require(base.frame == 0 and base.is_playing(), "Native animation did not wrap to frame zero for " + direction)
		for slot: String in data.paintOrder:
			var layer: Sprite2D = actor.layers[slot]
			var tex := layer.texture as AtlasTexture
			require(layer.visible and tex and tex.region.position.x == 0, "Native layer did not wrap with its actor: " + direction)
		actor.set_playing(false)
		counters.facing_playbacks += 1''')
verify.write_text(s)
scene=folder/'preview.gd';scene.write_text(scene.read_text().replace('Vàng con','Lạp Xưởng').replace('cho Vàng','cho Lạp Xưởng'))
native.run(args.godot,folder,['--editor','--import'],'editor.log')
native.run(args.godot,folder,['--script','res://build.gd'],'banks.log')
print(native.run(args.godot,folder,['--script','res://verify.gd'],'verification.log'),end='')
native.run(args.godot,folder,['--quit-after','12'],'preview.log')
result=json.loads((folder/'wardrobe-verdict.json').read_text())
c=result['checks']
assert not result['issues'] and result['max_channel_drift']<=1 # independently rounded integer source-over
assert c['facing_playbacks']==4 and c['native_regions']==88 and c['banks']==11
if args.evidence:
    e=args.evidence;e.mkdir(exist_ok=True,parents=True)
    result['scope']='Exact adult Dachshund isolated Godot 4.8 wardrobe; native frame 0 → authored frame 1 → wrap frame 0 on all four headings. Not the browser runtime or GPU gameplay.'
    result['sourceSHA256']=values
    (e/'godot-idle-proof.json').write_text(json.dumps(result,indent=2)+'\n')
    q=Image.new('RGB',(352,200),'#e9dec7');d=ImageDraw.Draw(q)
    for n,face in enumerate(DIRS):
        for i in (0,1):
            im=Image.open(folder/'verification'/f'native-{face}-{i}.png').convert('RGBA')
            im=im.resize((78,78),Image.Resampling.NEAREST)
            x=n*88+5;y=88*i+8;q.paste(im,(x,y),im)
        d.text((n*88+12,180),face,fill='#342119')
    q.save(e/'Lap-Xuong-native-Godot.webp',lossless=True)
