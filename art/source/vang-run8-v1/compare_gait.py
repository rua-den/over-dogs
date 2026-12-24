"""QC discriminator only; compare existing authored pixels, never generate painted poses."""
import io, json, subprocess
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

R=Path(__file__).resolve().parent
FREEZE='d9507b5437bb5a815d7e53cfa60cc9b3e46d0a2d'
PREFIX='art/source/vang-run8-v1'
def frozen_atlas(d):
    raw=subprocess.check_output(['git','-C',str(R),'show',f'{FREEZE}:{PREFIX}/atlas/{d}.png'])
    return Image.open(io.BytesIO(raw)).convert('RGBA')
def analyze(im):
    cells=[im.crop((128*i,0,128*(i+1),128)) for i in range(12)]
    small=[c.resize((48,48),Image.Resampling.NEAREST) for c in cells]
    aa=[np.asarray(c.getchannel('A'))>0 for c in small]
    deltas=[round(100*float(np.count_nonzero(a^b))/np.count_nonzero(a|b),2) for a,b in zip(aa,aa[1:]+aa[:1])]
    collar=[]
    for c in cells:
        r,g,b,a=np.asarray(c).astype(int).transpose(2,0,1);ys,xs=np.where((a>0)&(r>80)&(g<r*.35)&(b<r*.39));collar.append([round(float(xs.mean()),1),round(float(ys.mean()),1)])
    return {'xor_over_union_at48_pct':deltas,'max_pct':max(deltas),'max_from_frame':deltas.index(max(deltas))+1,'red_collar_proxy_xy128':collar}
def contact_pair(old,new):
    cols=[(8,9),(9,10),(10,11),(11,12),(0,1),(1,2)]
    im=Image.new('RGB',(90+6*64,142),'#25313a');d=ImageDraw.Draw(im)
    for idx,(k,label) in enumerate(cols):
        d.text((96+idx*64,5),str(label),fill='#fce18d')
        for y,img in ((24,old),(82,new)):
            tile=img.crop((k*128,0,(k+1)*128,128)).resize((48,48),Image.Resampling.NEAREST)
            im.paste(tile,(90+idx*64,y),tile)
    d.text((4,44),'d9507b5',fill='white');d.text((4,99),'SE03 trial',fill='white')
    im.save(R/'proof'/'se03-before-after-48.png')
def main():
    old=frozen_atlas('se');p=R/'proof'/'se03-trial-atlas.png'
    if not p.is_file(): raise SystemExit('Build SE03 trial first')
    new=Image.open(p).convert('RGBA');contact_pair(old,new)
    data={'frozen':FREEZE,'method':'XOR/nonempty union of alpha>0 at exact 48px nearest, adjacent cyclic; not a standalone motion gate.',
       'old':analyze(old),'SE03_trial':analyze(new),
       'all_frozen':{d:analyze(frozen_atlas(d)) for d in ['s','sw','w','nw','n','ne','e','se']}}
    (R/'proof'/'qc-se03-compare.json').write_text(json.dumps(data,indent=2)+'\n')
    for tag in ['old','SE03_trial']:
        a=data[tag]; print(tag,'10-11,11-12,12-1:',a['xor_over_union_at48_pct'][9:12], 'y11/12', [v[1] for v in a['red_collar_proxy_xy128'][10:]])
if __name__=='__main__': main()
