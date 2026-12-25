"""Exact-main file audit. Pillow contact sheets are source crops, NOT framebuffer captures."""
import hashlib,json,sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

R=Path(__file__).resolve().parents[3]
OUT=Path(__file__).resolve().parent
def read(p): return json.loads(p.read_text())
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def pix(im): return hashlib.sha256(im.tobytes()).hexdigest()
def need(cond, message):
    if not cond: raise AssertionError(message)
D=R/'game/assets/sprites'
CAT=read(D/'idle-catalog.json')
OLD={'border-collie':115,'golden-retriever':114,'dachshund':113,'pug':113}
DOGS=read(R/'game/data/dogs.json')['dogs']
ROSTER=read(D/'roster-manifest.json')
SOURCE=R/'art/source/run8-expansion-v1'
QUEUE=read(SOURCE/'catalog.json')
MILO={v['action']:v for v in read(R/'art/source/milo/v002/manifest.json')['clips']}
LIVE={}
def audit_grid(id,clip,path,cell,pivot,rows,ms):
    im=Image.open(path).convert('RGBA')
    need(im.size==(cell*len(ms),cell*len(rows)), f'grid {path} {im.size}')
    need(pivot is None or (0<=pivot[0]<cell and 0<=pivot[1]<cell), f'pivot {path}')
    assert all(x>0 for x in ms),path
    frames=[[im.crop((x*cell,y*cell,(x+1)*cell,(y+1)*cell)) for x in range(len(ms))] for y in range(len(rows))]
    hashes=[pix(f) for row in frames for f in row]
    need(all(f.getchannel('A').getbbox() for row in frames for f in row),f'empty {path}')
    # Literal flips only; this does NOT prove independent artistic authorship.
    mirrored=len({pix(ImageOps.mirror(f)) for f in frames[1]} & {pix(f) for f in frames[2]})
    print(f'{id}\t{clip}\t{len(rows)}×{len(ms)}\t{im.width}×{im.height}\t{cell}\t{pivot}\t{len(set(hashes))}/{len(hashes)}\t{mirrored}\t{path.relative_to(R)}\t{sha(path)}')
    return frames
print('NATIVE CLIPS: id | action | rows×frames | atlas | cell | pivot | distinct/total | literal L/R-mirror matches | path | sha256')
for dog in DOGS:
    a=dog['art']; e=CAT['clips'][a]
    LIVE[a]={}
    LIVE[a]['idle']=audit_grid(a,'idle',D/f'{a}_idle.png',e['cell'],e['pivot'],CAT['directions'],e['ms'])
    if a in OLD:
        LIVE[a]['run']=audit_grid(a,'run',D/f'{a}_run.webp',128,[64,OLD[a]],CAT['directions'],[95]*4)
    elif a=='milo':
        for clip in ['run','bite']:
            m=MILO[clip]
            LIVE[a][clip]=audit_grid(a,clip,D/f'{a}_{clip}.png',256,m['frames'][0]['pivot'],m['directions'],[x['ms'] for x in m['frames'][:4]])
    else:
        m=read(D/f'{a}_run.json')
        LIVE[a]['run']=audit_grid(a,'run',D/f'{a}_run.png',m['cellPx'],m['frames'][0]['pivot'],m['directions'],[x['ms'] for x in m['frames'][:m['framesPerDirection']]])
print('\nMILO ARCHIVE')
for name,m in MILO.items():
    audit_grid('Milo archive',name,R/m['atlas'],256,m['frames'][0]['pivot'],m['directions'],[f['ms'] for f in m['frames'][:m['columns']]])
print('\nHTML-ONLY LEGACY RUN (not runtime)')
ar=R/'prototypes/p0a5-04/art'
for id in ['co-vang','na','cardigan','chihuahua','dalmatian','schnauzer']:
    if id=='co-vang':
        audit_grid(id,'run',ar/'run/co-vang.webp',128,None,CAT['directions'],[84,77,84,77])
    elif id=='na':
        audit_grid(id,'run',R/'prototypes/p0a5-03/na256.png',256,[128,238],CAT['directions'],[100]*4)
    else:
        m=read(ar/'run-v2'/f'{id}.json')
        audit_grid(id,'run',ar/'run-v2'/f'{id}.png',m['cellPx'],m['frames'][0]['pivot'],m['directions'],[f['ms'] for f in m['frames'][:4]])
print('\nGEAR FILES (registered native Idle candidates, separate from exact fitted QA)')
for d in DOGS:
    p=R/'game/assets/gear'/d['art']
    print(f'{d["id"]}\t{len(list(p.glob("*.png")))}/12 idle\t{len(list((p/"run").glob("*.png")))}/12 run\t{p.relative_to(R)}')
print('\nEXPANSION: id | registered dirs | distinct pixels 128/48 | mirrored counterpart hashes | atlas geometry/pivot/loop | source manifest SHA256')
samples={}
all_masters=set()
for id,_ in QUEUE['new_art_queue']:
    d=SOURCE/id; m=read(d/'manifest.json'); keys=set(); small=set(); by_dir={}
    need(m['id']==id and m['direction_order']==QUEUE['direction_order'] and m['cell']==[128,128] and len(m['timings_ms'])==12 and m['pivot']==[64,116],id)
    for h in m['direction_order']:
        x=m['directions'][h]; master=d/x['master']; atlas=d/'atlas'/f'{h}.png'
        need(sha(master)==x['master_sha256'] and sha(atlas)==x['atlas_sha256'],f'{id}/{h} sha')
        need(sha(master) not in all_masters,f'duplicate master {id}/{h}')
        all_masters.add(sha(master))
        with Image.open(master) as src: need(list(src.size)==x['master_px'],f'{id}/{h} source geometry')
        im=Image.open(atlas).convert('RGBA'); need(im.size==(1536,128),f'{id}/{h} strip')
        fs=[]
        for i,f in enumerate(x['frames']):
            crop=im.crop((i*128,0,(i+1)*128,128)); b=crop.getchannel('A').getbbox()
            low=crop.resize((48,48),Image.Resampling.NEAREST)
            box=f['source_box']
            need(f['i']==i and 0<=box[0]<box[2]<=x['master_px'][0] and 0<=box[1]<box[3]<=x['master_px'][1],f'{id}/{h} source rect {i}')
            need(b is not None and list(b)==f['alpha_bounds'] and b[3]==m['pivot'][1],f'{id}/{h} registration {i}')
            need(pix(crop)==f['sha256_rgba128'] and pix(low)==f['sha256_rgba48'] and f['ms']==m['timings_ms'][i],f'{id}/{h} frame {i}')
            keys.add(pix(crop)); small.add(pix(low)); fs.append(crop)
        need(len(fs)==12,f'{id}/{h} frame count')
        by_dir[h]=fs
    need(len(keys)==len(small)==96 and m['loop_ms']==sum(m['timings_ms']),f'{id} unique/loop')
    mirror=sum(len({pix(ImageOps.mirror(f)) for f in by_dir[a]} & {pix(f) for f in by_dir[b]}) for a,b in [('e','w'),('ne','nw'),('se','sw')])
    samples[id]=by_dir
    print(f'{id}\t8/8\t{len(keys)}/96 {len(small)}/96\t{mirror}\t8 strips 1536×128; pivot {m["pivot"]}; {m["loop_ms"]}ms\t{sha(d/"manifest.json")}')
need(len(all_masters)==160,'all 20 independent-direction source files')
print('\nVANG RUN8 WIP:')
v=R/'art/source/vang-run8-v1'; m=read(v/'manifest.json'); frames={}; all_hash=set(); lower=set()
for h in m['facing_order']:
    e=m['directions'][h]; path=v/e['atlas']
    need(sha(v/e['source'])==e['source_sha256'] and sha(path)==e['atlas_sha256'],f'Vang {h} digest')
    im=Image.open(path).convert('RGBA'); need(im.size==(1536,128),f'Vang {h} geometry')
    frames[h]=[im.crop((i*128,0,(i+1)*128,128)) for i in range(12)]
    for im1,f in zip(frames[h],e['frames']):
        need(pix(im1)==f['sha256_rgba'] and list(im1.getchannel('A').getbbox())==f['alpha_bounds'],f'Vang {h} pose')
        d48=im1.resize((48,48),Image.Resampling.NEAREST);need(pix(d48)==f['actual48_sha256_rgba'],f'Vang {h}48')
        all_hash.add(pix(im1));lower.add(pix(d48))
print('8 dirs; distinct frames',len(all_hash),len(lower),'manifest',sha(v/'manifest.json'),'status',m['status'])
print('Vang native runtime separate from WIP; no approval inferred.')
# Exact source frames only; NO synthesized diagonals, mirrored fake directions, scene claim or new artwork.
headings=['n','ne','e','se','s','sw','w','nw']
W=918; H=56+7*90
sheet=Image.new('RGB',(W,H),'#162c33'); draw=ImageDraw.Draw(sheet)
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',13)
title=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',17)
draw.text((10,7),'Source crop audit • same 64px pose size • NOT live gameplay',font=title,fill='white')
for i,h in enumerate(headings): draw.text((250+i*80+23,34),h.upper(),font=font,fill='#8ae2d1')
rows=[('Milo native (4 dirs)',{'s':LIVE['milo']['run'][0],'w':LIVE['milo']['run'][1],'e':LIVE['milo']['run'][2],'n':LIVE['milo']['run'][3]}),
      ('Vàng candidate (WIP)',frames)]+[(i+' (source)',samples[i]) for i in ['whippet','basset-hound','boxer','afghan-hound','shar-pei']]
for j,(name,dirs) in enumerate(rows):
 y=55+j*90; draw.text((10,y+28),name,font=font,fill='white')
 for i,h in enumerate(headings):
  x=250+i*80; draw.rounded_rectangle((x,y,x+72,y+72),radius=5,fill='#29454c',outline='#58747b')
  if h not in dirs: draw.text((x+10,y+28),'MISSING',font=font,fill='#ffc49b');continue
  fs=dirs[h];crop=fs[min(6,len(fs)-1)].resize((64,64),Image.Resampling.NEAREST)
  sheet.paste(crop,(x+4,y+4),crop)
sheet.save(OUT/'source-crop-comparison.png',optimize=True)
print('PASS file/cell/digest audit; static crops not artistic/gait certification')
