from PIL import Image,ImageDraw
from pathlib import Path
import numpy as np, json,hashlib
P=Path(__file__).resolve().parent
src=Image.open(P/'processed/raw-sheet-clean.png').convert('RGBA')
near=Image.Resampling.NEAREST
assert src.size==(1448,1086)
rawcells=[src.crop((i%4*362,i//4*362,(i%4+1)*362,(i//4+1)*362)) for i in range(12)]
# Use previous shared registration and same phase sequence for controlled comparison.
order=[1,2,3,4,5,6,7,0,8,9,10,11]; fs=[]
for i in order:
    x=Image.new('RGBA',(256,256));x.paste(rawcells[i].resize((333,333),near),(-40,-42));fs.append(x)
prev=Image.open(P.parent/'attempt-02/polish/Milo-E-Run12-edge-despill.png').convert('RGBA')
pfs=[prev.crop((i%4*256,i//4*256,(i%4+1)*256,(i//4+1)*256)) for i in range(12)]
refs=P.parent/'references'
old=[Image.open(refs/f'milo-e-run-{i}.png').convert('RGBA') for i in range(4)]
atlas=Image.new('RGBA',(1024,768))
for i,f in enumerate(fs):atlas.paste(f,(i%4*256,i//4*256))
atlas.save(P/'Milo-E-Run12-Take03-candidate.png')
def color(fs):
    records=[]
    for f in fs:
        a=np.array(f.crop((64,160,132,200)));rgb=a[:,:,:3];r,g,b=rgb.astype(np.int16).transpose(2,0,1)
        warm=(a[:,:,3]==255)&(r>g)&(g>b)
        v=rgb[warm]
        records.append({'bbox':f.getbbox(),'warmMedian':np.median(v,0).tolist(),'brightCopperPercent':round(100*float(((v[:,0]>140)&((v[:,0].astype(np.int16)-v[:,1])>40)).mean()),2)})
    return records
def adjacent(fs,n):
    masks=[np.array(f.resize((n,n),near))[:,:,3]>127 for f in fs]
    return [round(float((a^b).sum()/max(1,(a|b).sum())),4) for a,b in zip(masks,masks[1:]+masks[:1])]
def purple(fs,n):
    nbad=0
    for f in fs:
        a=np.array(f.resize((n,n),near));r,g,b=a[:,:,:3].astype(np.int16).transpose(2,0,1)
        nbad+=int(((a[:,:,3]==255)&(r>g+30)&(b>g+30)).sum())
    return nbad
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
report={'status':'HOLD / not approved','rawSHA':sha(P/'raw.png'),'atlasSHA':sha(P/'Milo-E-Run12-Take03-candidate.png'),'sourceOrderOneBased':[i+1 for i in order],'timing':[34,33,33]*4,'fixedTransform':{'scaleTo':[333,333],'offset':[-40,-42]},'coatCanonical':color(old),'coatTake02':color(pfs),'coatTake03':color(fs),'adjacent48':{'take02':adjacent(pfs,48),'take03':adjacent(fs,48)},'purplePixelCount':{str(n):{'take02Despill':purple(pfs,n),'take03RawKeyed':purple(fs,n)} for n in [32,48,64]},'differences':'Near-identical gait/torso to take02, no obvious reduction toward canonical darker mottled coat or shorter silhouette, no improvement in ear-bob demonstrated. Shadows cleaner. New raw may be inspected, not a replacement.'}
(P/'take03-qc.json').write_text(json.dumps(report,indent=2))
board=Image.new('RGB',(780,756),'#23323b');d=ImageDraw.Draw(board);y=0
for n in [32,48,64]:
    for label,items,bg in [('CANON',old,'#ede1cf'),('Take02 polished',pfs,'#ede1cf'),('Take03 candidate',fs,'#ede1cf'),('Take03 dark',fs,'#23323b')]:
        d.rectangle((0,y,780,y+14+n),fill=bg);d.text((4,y+2),f'{n}px · {label}',fill='#e8e8e8' if bg=='#23323b' else '#292223')
        for i,f in enumerate(items):
            f=f.resize((n,n),near);board.paste(f,(4+i*n,y+14),f)
        y+=n+15
# actually 4*(32+48+64+45)=756; redraw expanded if needed
board.save(P/'Milo-E-Run12-Take03-contact.png')
ims=[]
for i,(a,b) in enumerate(zip(pfs,fs)):
    p=Image.new('RGB',(350,220),'#26343c');d=ImageDraw.Draw(p);d.text((4,5),'Take02 polished (left) | Take03 raw-keyed (right)',fill='white')
    for f,x in [(a,8),(b,183)]:
        f=f.resize((150,150),near);p.paste(f,(x,30),f)
    d.text((6,198),'Review only - same 400ms / same source phase order',fill='white');ims.append(p)
ims[0].save(P/'Milo-E-Run12-Take03-compare.gif',save_all=True,append_images=ims[1:],duration=[round((i+1)*40/12)*10-round(i*40/12)*10 for i in range(12)],loop=0,disposal=2)
print(json.dumps(report,indent=2))
