#!/usr/bin/env python3
"""Render an offline 44px comparison of V12's approved Idle and actual yard Run."""
import argparse, hashlib, json, statistics, subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
PROTO = ROOT / 'prototypes/p0a5-04'
OUT = Path(__file__).resolve().parent
DIRS = ['down', 'left', 'right', 'up']
PX = 44
NEAR = Image.Resampling.NEAREST
ANC = (22, 44*119/128)
SHIFT = PX*.035
VANG_TRACK = (1.25, SHIFT)
FONT_DIR = Path('/usr/share/fonts/truetype/dejavu')
STOCK = {
    'na': '../p0a5-03/na256.png', 'milo': '../p0a5-03/milo256.png',
    **{k:f'art/run/{k}.webp' for k in ('co-vang','golden-retriever','border-collie','dachshund','pug')},
}

def read(p): return json.loads(p.read_text(encoding='utf-8'))
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def checked(path, expected):
    if expected and sha(path)!=expected:
        raise ValueError(f'source hash changed: {path.relative_to(ROOT)}')
    return Image.open(path).convert('RGBA')

def preview(img, pivot, scale, offset=0):
    # Same relative pivot as CSS transform-origin, fixed crop normalized to 44.
    t=1/scale
    mul=img.width/PX
    px,py=map(lambda p:p/mul,pivot)
    return img.transform((PX,PX),Image.Transform.AFFINE,
        (mul*t,0,mul*px*(1-t),0,mul*t,mul*(py*(1-t)-offset*t)),resample=NEAR)

def bounds(im):
    l,t,r,b = im.getchannel('A').point(lambda a:255 if a>=128 else 0).getbbox()
    return {'width':r-l,'height':b-t,'area':sum(im.getchannel('A').histogram()[128:]),
            'lowest':b,'center':round((r+l)/2-ANC[0],2)}

def gather():
    stock_roster=read(PROTO/'art/roster-v003/canonical-manifest.json')
    battle=read(PROTO/'battle/idle-catalog.json')
    pub=read(PROTO/'art/run-v2/published.json')
    assert battle['directions']==DIRS
    css=(PROTO/'style.css').read_text()
    yard=(PROTO/'yard-roam.js').read_text()
    # The only nonidentity world transforms on these unadorned poses at the
    # audit commit. Refuse data if CSS changed until those transforms are reviewed.
    for x in ('scale(.82);transform-origin:50% 92.96875%',
              '--od-live-fit:1.25;--od-live-ground:3.5%',
              'scale(calc(var(--idle-facing-scale,1)*var(--od-live-fit,1)))'):
        assert x in css, f'review current CSS: {x}'
    for x in STOCK.values(): assert x in yard, f'review current yard actor asset {x}'
    roster={d['id']:d for d in stock_roster['roster']+stock_roster['household']}
    assert len(roster)==18 and set(roster)==set(STOCK)|set(pub)|{'vang-puppy'}
    rows=[]
    for key,dog in roster.items():
        run_id='vang-battle' if key=='vang-puppy' else key
        desc='stock yard' if key in STOCK else 'authored yard'
        i=battle['clips'][run_id]
        idle_path=PROTO/i['file'];idle=checked(idle_path,i.get('sha256'))
        if key in STOCK:
            run_path=(PROTO/STOCK[key]).resolve()
            choices=[c for c in dog['clips'] if c['action']=='run'
                     and (PROTO/'art/roster-v003'/c['asset']['file']).resolve()==run_path]
            assert len(choices)==1,key
            run=choices[0]
        else:
            run_path=PROTO/f'art/run-v2/{run_id}.png'
            run=read(run_path.with_suffix('.json'))
            assert run['id']==run_id
            assert run['asset']['sha256']==pub.get(run_id,run['asset']['sha256'])
        atlas=checked(run_path,run['asset']['sha256'])
        assert atlas.size==(run['cellPx']*run['framesPerDirection'],4*run['cellPx']),key
        rendered={};report={}; flags=[]
        for row,d in enumerate(DIRS):
            n = i['cell']
            idle_chip=idle.crop((0,n*row,n,n*(row+1)))
            fit,shift=VANG_TRACK if key=='vang-puppy' else (1,0)
            left_image=preview(idle_chip,i['pivot'],i.get('facingScale',{}).get(d,1)*fit,shift)
            rs=fit*(.82 if key=='milo' and d=='down' else 1)
            frames=[f for f in run['frames'] if f['direction']==d]
            assert [f['index'] for f in frames]==list(range(run['framesPerDirection']))
            pictures=[];measure=[]
            for f in frames:
                x,y,w,h=f['rect']
                clip=atlas.crop((x,y,x+w,y+h))
                # Untransformed legacy CSS backgrounds do not consume manifest pivot.
                # Milo uses the same CSS origin as the normalized anchor.
                pivot=list(f['pivot']) if f['pivot'] else [w/2,w*119/128]
                actual=preview(clip,pivot,rs,shift)
                pictures.append(actual); measure.append(bounds(actual))
            stand=bounds(left_image)
            # Only declared contacts are accepted as contact evidence; for stock,
            # use its lowest silhouette for a visual proxy and mark unknown events.
            contacts=[j for j,f in enumerate(frames) if f.get('event')=='foot-contact']
            chosen=max(contacts or range(len(frames)),key=lambda j:measure[j]['lowest'])
            median=statistics.median(x['height'] for x in measure)
            width=statistics.median(x['width'] for x in measure)
            bottom=measure[chosen]['lowest']-stand['lowest']
            report[d]=dict(idle=stand,
                run=measure, displayFrame=chosen, authoredContacts=contacts,
                runPivot=frames[0]['pivot'], idlePivot=i['pivot'],
                runScale=rs, idleScale=i.get('facingScale',{}).get(d,1)*fit,
                medianHeightDelta=median-stand['height'], medianWidthDelta=width-stand['width'], floorDelta=bottom)
            rendered[d]=(left_image,pictures[chosen])
            if d in ('down','right'):
                if abs(median-stand['height'])>=6: flags.append(f'{d}: cao {median-stand["height"]:+g} px')
                if abs(width-stand['width'])>=8: flags.append(f'{d}: rộng {width-stand["width"]:+g} px')
                if abs(bottom)>=3: flags.append(f'{d}: chân {bottom:+} px')
        rows.append((key,dog['name'],rendered,dict(identity=key,runId=run_id,kind=desc, idleSource=i['file'],
            runSource=str(run_path.relative_to(ROOT)), runHash=sha(run_path), idleHash=sha(idle_path),
            directions=report, flags=flags)))
    return rows

def board(rows, dest, commit):
    # At 390 CSS px every chip is a real 44px comparison, not stretched to fit a row.
    bg='#142925'; ink='#FFEDD0'; faint='#ACCCC0'; gold='#F4CF7B'; warn='#FEB498'
    image=Image.new('RGB',(390,2022),bg)
    dr=ImageDraw.Draw(image)
    font=lambda n,b=False:ImageFont.truetype(str(FONT_DIR/('DejaVuSans-Bold.ttf' if b else 'DejaVuSans.ttf')),n)
    head,norm,meta,micro=font(22,True),font(14,True),font(12),font(11)
    dr.text((14,13),'Over Dogs  /  18 cún',font=head,fill=ink)
    dr.text((14,45),'Run so với Idle ở 44 px  •  '+commit[:7],font=meta,fill=faint)
    dr.text((14,65),'Cặp trái: chính diện  •  Cặp phải: nhìn sang phải.',font=meta,fill=faint)
    dr.text((14,84),'C / R: chênh cao / rộng trung vị. F: chênh chân.',font=micro,fill=faint)
    dr.text((14,101),'Cỡ ô 44 px, đường xanh = mốc chân chung.',font=micro,fill=faint)
    y=125
    x=(57,124,264,331)
    for i,(k,name,rendered,audit) in enumerate(rows):
        if i in (0,16):
            dr.text((13,y),'16 CÚN TRONG DANH MỤC' if i==0 else '2 CÚN RIÊNG CỦA SÂN',font=norm,fill=gold)
            y+=26
        dr.rounded_rectangle((9,y,381,y+87),radius=8,fill='#1E3730' if i%2==0 else '#203B34')
        dr.text((18,y+5),name,font=norm,fill=ink)
        dr.text((371,y+7),k,anchor='rt',font=micro,fill=faint)
        for j,d in enumerate(('down','right')):
            idle,run=rendered[d]; A=audit['directions'][d]
            for q,pose in enumerate((idle,run)):
                center=x[j*2+q]
                dr.text((center,y+22),'Idle' if q==0 else 'Run',anchor='mt',font=micro,fill=faint)
                dr.line((center-24,y+68,center+24,y+68),fill='#51695C')
                image.paste(pose,(center-22,y+27),pose)
            dg=f'C {A["medianHeightDelta"]:+g}   R {A["medianWidthDelta"]:+g}   F {A["floorDelta"]:+}'
            caution=abs(A['medianHeightDelta'])>=6 or abs(A['medianWidthDelta'])>=8 or abs(A['floorDelta'])>=3
            dr.text(((x[2*j]+x[2*j+1])//2,y+73),dg,anchor='mt',font=micro,fill=warn if caution else faint)
        dr.line((195,y+28,195,y+76),fill='#3C534B')
        y+=95
    image=image.crop((0,0,390,y+3))
    image.save(dest,optimize=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--base',default=None,help='exact input snapshot (defaults to repository HEAD)')
    p.add_argument('--output',type=Path,default=OUT)
    a=p.parse_args()
    ref=a.base or subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT,text=True).strip()
    a.output.mkdir(parents=True,exist_ok=True)
    rows=gather()
    board(rows,a.output/'atlas-review.png',ref)
    (a.output/'atlas-review.json').write_text(json.dumps({'input':ref,'cellPx':PX,'alphaFloor':128,
        'notes':['Yard per-facing scale applied; Vàng yard fit applies to both actions.',
                 'Run image shows lowest authored contact, or lowest legacy silhouette when no contact tag exists.',
                 'Median height and measured foot delta only indicate visual differences; unknown pivots and paws are not certified.'],
        'rows':[a for _,_,_,a in rows]},ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    for key,_,_,a in rows:
        print(key, '; '.join(a['flags']) or 'within audit thresholds')
