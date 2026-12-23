"""Isolated Godot AnimatedSprite2D preview for the exact Mực stock Run source."""
from pathlib import Path
import argparse,importlib.util,json
from PIL import Image,ImageDraw
from export import art,BASE,OUT,DIRS,S,SHA,ORDER,reference
repo=art.ROOT
tool=repo/'tools/godot-worn-idle'/'import_worn.py'
spec=importlib.util.spec_from_file_location('native_preview',tool);native=importlib.util.module_from_spec(spec);spec.loader.exec_module(native)
p=argparse.ArgumentParser();p.add_argument('out',type=Path);p.add_argument('--godot',default='godot');p.add_argument('--evidence',type=Path);a=p.parse_args()
folder=a.out.resolve();assert not folder.is_relative_to(repo) and (not folder.exists() or not any(folder.iterdir()))
m=json.loads((OUT/'manifest.json').read_text());clip=reference()
assert m['identity']=='border-collie' and m['saveOwner']=='collie' and m['pivot'] is None and m['frames']==clip['frames']
assert m['cell']==[S,S] and m['attachmentOrigin']==[0,0] and m['paintOrder']==ORDER and m['frameMs']==[100]*4
sources={'base':BASE};sha={'base':SHA}
for slot,ids in native.ITEMS.items():
    for id in ids:
        v=m['items'][id];assert v['file']==id+'.png' and v['slot']==slot
        sources[id]=OUT/v['file'];sha[id]=v['sha256']
imgs={}
for id,source in sources.items():
    assert art.sha(source)==sha[id]
    img=Image.open(source).convert('RGBA');assert img.size==(4*S,4*S)
    imgs[id]=img
# Canonical pose has no native pivot. Review-only anchor matches existing Godot
# stock preview's bottom-centre 0.93 frame height, not a retargeted source pivot.
review=[S/2,S*.93]
data={'schema':1,'identity':'border-collie','sourceAge':'adult','action':'run','directions':DIRS,'cell':S,'pivot':review,'canonicalPivot':None,
      'attachmentOrigin':[0,0],'frames':4,'durationMs':{d:m['frameMs'] for d in DIRS},'facingScale':dict.fromkeys(DIRS,1),
      'paintOrder':ORDER,'slots':native.ITEMS,'sourceSHA256':sha,'sourceManifestSHA256':art.sha(OUT/'manifest.json')}
native.prepare(folder,data,sources,imgs)
# Preserve the WebP bytes as an actual WebP Texture in Godot. No PNG transcode
# or texture resizing, and no modifications anywhere outside the temporary preview.
(folder/'atlases/base.png').rename(folder/'atlases/base.webp')
project=folder/'project.godot';project.write_text(project.read_text().replace('Vàng wardrobe','Mực Run wardrobe'))
actor=folder/'wardrobe.gd';r=actor.read_text().replace('StringName("idle_" + facing)','StringName(str(manifest.action) + "_" + facing)')
actor.write_text(r)
b=folder/'build.gd';r=b.read_text().replace('Vector2(2 * cell, 4 * cell)','Vector2(int(data.frames) * cell, 4 * cell)')
r=r.replace('load("res://atlases/%s.png" % layer)','load("res://atlases/%s.%s" % [layer, "webp" if layer == "base" else "png"])')
r=r.replace('StringName("idle_" + facing)','StringName(str(data.action) + "_" + facing)');b.write_text(r)
pv=folder/'preview.gd';pv.write_text(pv.read_text().replace('Thử trang bị cho Vàng','Thử trang bị khi Mực chạy').replace('Chỉ Vàng con • Idle','Chỉ Mực • Run').replace('Chạy Idle','Chạy'))
q=folder/'verify.gd';r=q.read_text()
r=r.replace('FileAccess.get_sha256("res://atlases/%s.png" % id)','FileAccess.get_sha256("res://atlases/%s.%s" % [id, "webp" if id == "base" else "png"])')
r=r.replace('tex.atlas.resource_path == "res://atlases/%s.png" % id','tex.atlas.resource_path == "res://atlases/%s.%s" % [id, "webp" if id == "base" else "png"]')
r=r.replace('StringName("idle_" + direction)','StringName(str(data.action) + "_" + direction)')
r=r.replace('bank.get_frame_count(action) == 2','bank.get_frame_count(action) == int(data.frames)').replace('for pose: int in 2:','for pose: int in int(data.frames):')
r=r.replace('base.offset == Vector2(-64, -119)','base.offset.is_equal_approx(-Vector2(float(data.pivot[0]), float(data.pivot[1])))')
r=r.replace('[["milo","idle",false], ["co-vang","idle",false], ["vang-battle","run",false],\n\t\t["vang-battle","idle",true], ["rat","idle",true], ["vang","idle",false]]',
            '[["milo","run",false], ["co-vang","run",false], ["border-collie","idle",false],\n\t\t["border-collie","run",true], ["rat","run",true], ["collie","run",false]]')
r=r.replace('actor.set_context("vang-battle", "idle")','actor.set_context("border-collie", "run")').replace('juvenile clothing','Mực Run clothing').replace('drop or replace Vàng','drop or replace Mực').replace('clothing on Vàng','clothing on Mực')
start=r.index('\tfor direction: String in data.directions:\n\t\tactor.equip')
finish=r.index('\n\tfor ctx:',start)
r=r[:start]+'''	var native_loops: Dictionary = {}
	# Let the expensive synchronous oracle audit clear the previous engine
	# frame delta before timing live playback against monotonic wall time.
	await process_frame
	await process_frame
	for direction: String in data.directions:
		actor.equip(case_data["full-one"].chosen)
		actor.set_facing(direction)
		var observed: Array[int] = [0]
		var ticks: Array[int] = [Time.get_ticks_msec()]
		var exact := [true]
		var row: int = data.directions.find(direction)
		var sync := func() -> void:
			observed.append(base.frame)
			ticks.append(Time.get_ticks_msec())
			for slot: String in data.paintOrder:
				var layer: Sprite2D = actor.layers[slot]
				var tex := layer.texture as AtlasTexture
				if not (layer.visible and tex and tex.region == Rect2(base.frame * 128, row * 128, 128, 128)):
					exact[0] = false
		base.frame_changed.connect(sync)
		actor.set_playing(true)
		var started := Time.get_ticks_msec()
		while observed.size() < 9 and Time.get_ticks_msec() - started < 2100:
			await process_frame
		var elapsed := ticks[8] - ticks[4] if ticks.size() >= 9 else -1
		var first := ticks[4] - ticks[0] if ticks.size() >= 5 else -1
		require(base.is_playing() and observed.slice(0,9) == [0,1,2,3,0,1,2,3,0] and exact[0], "Native loop/gear mismatch " + direction + " " + str(observed))
		require(elapsed >= 345 and elapsed < 650, "Cycle received wrong physical cadence: " + str(elapsed))
		base.frame_changed.disconnect(sync)
		actor.set_playing(false)
		native_loops[direction] = {"observed":observed,"initial_elapsed_ms":first,"steady_elapsed_ms":elapsed,"aligned":exact[0]}
		counters.facing_playbacks += 1'''+r[finish:]
r=r.replace('"source_manifest_sha256": data.sourceManifestSHA256, "issues": issues}', '"source_manifest_sha256": data.sourceManifestSHA256, "loops": native_loops, "issues": issues}')
q.write_text(r)
native.run(a.godot,folder,['--editor','--import'],'editor.log')
native.run(a.godot,folder,['--script','res://build.gd'],'banks.log')
print(native.run(a.godot,folder,['--script','res://verify.gd'],'verification.log'),end='')
native.run(a.godot,folder,['--quit-after','12'],'preview.log')
result=json.loads((folder/'wardrobe-verdict.json').read_text())
c=result['checks']
assert not result['issues'] and result['max_channel_drift']<=3
assert c['facing_playbacks']==4 and c['native_regions']==176 and c['banks']==11 and c['rgba_composites']==224
if a.evidence:
    e=a.evidence;e.mkdir(exist_ok=True,parents=True);result['canonicalPivot']=None;result['previewOnlyPivot']=review;result['WebPEngineSource']=sha['base']
    (e/'godot-run-proof.json').write_text(json.dumps(result,indent=2)+'\n')
    chip=Image.new('RGB',(384,400),'#e9dec7');draw=ImageDraw.Draw(chip)
    for i,face in enumerate(DIRS):
        for f in range(4):
            tile=Image.open(folder/'verification'/f'native-{face}-{f}.png').convert('RGBA').resize((86,86),Image.Resampling.NEAREST)
            chip.paste(tile,(96*f+5,99*i+4),tile)
        draw.text((12,99*i+90),face,fill='#342119')
    chip.save(e/'Muc-four-native-Run-loops.webp',lossless=True)
