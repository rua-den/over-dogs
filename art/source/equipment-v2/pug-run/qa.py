#!/usr/bin/env python3
"""Measure all fitted layers and build one side-by-side board from exact files."""
import json
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from scipy.ndimage import distance_transform_edt
import export as e

E=e.HERE/'evidence'
KIT=[
    ['field-vest','soft-paws','cloth-band','red-collar'],
    ['field-vest','leather-paws','blue-band','reed-collar'],
    ['field-vest','runner-paws','guard-band','tin-collar'],
]
def changed(a,b):
    return int((np.abs(np.asarray(a).astype('int16')-np.asarray(b).astype('int16')).max(axis=2)>20).sum())
def render():
    E.mkdir(exist_ok=True)
    c=e.canonical();im=Image.open(e.BASE).convert('RGBA');m=json.loads((e.OUT/'manifest.json').read_text())
    assert m['frames']==c['frames'] and m['identity']==m['saveOwner']==m['ownerId']=='pug' and m['ownerRosterIndex']==14
    assert m['attachmentOrigin']==[0,0] and m['pivot'] is None and set(m['items'])==set(e.art.ITEMS)
    imgs={}
    for item, rec in m['items'].items():
        f=e.OUT/rec['file']; assert e.art.sha(f)==rec['sha256'],item
        imgs[item]=Image.open(f).convert('RGBA')
        assert imgs[item].size==im.size and rec['slot']==e.art.IDSLOT[item]
    board=Image.new('RGB',(557,830),'#20362e');draw=ImageDraw.Draw(board)
    font=lambda n, bold=False:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans'+('-Bold' if bold else '')+'.ttf',n)
    draw.text((13,12),'Bánh Bao  /  Pug Run wardrobe',font=font(20,True),fill='#fee8c1')
    draw.text((13,41),'16 khung chạy gốc  ·  4 góc  ·  10 lớp PNG',font=font(12),fill='#becebe')
    for j,label in enumerate(('Pose 1','Pose 2','Pose 3','Pose 4')):
        draw.text((114+118*j,65),label,font=font(12,True),fill='#e4cb95',anchor='mt')
    detail=Image.new('RGB',(680,620),'#20362e');dd=ImageDraw.Draw(detail)
    dd.text((13,12),'Bánh Bao  /  soi áo, cổ, chân và đuôi',font=font(20,True),fill='#fee8c1')
    dd.text((13,43),'Pose 2 từng hướng; cột cuối dùng bộ canh gác + chân xanh.',font=font(12),fill='#becebe')
    stats={}
    for row,d in enumerate(e.DIRS):
        stats[d]=[]
        y=83+row*180
        draw.text((13,y+4),d,font=font(13,True),fill='#e8d1a6')
        for i,name in enumerate(('Gốc','Vải / đỏ','Da / sậy','Xanh / thiếc')):
            draw.text((14,y+23+35*i),name,font=font(10),fill='#becebe')
        dd.text((12,76+132*row),d,font=font(13,True),fill='#e8d1a6')
        for col in range(4):
            p=(col*128,row*128,(col+1)*128,(row+1)*128)
            a=im.crop(p)
            tiny=lambda img:img.resize((44,44),Image.Resampling.NEAREST)
            dist=distance_transform_edt(~(np.asarray(a.getchannel('A'))>=48))
            out={};cx=59+118*col
            delta={}
            for n,it in imgs.items():
                x=it.crop(p); arr=np.asarray(x)[:,:,3]
                assert arr.max()>90, (n,d,col)
                assert np.all(dist[arr>0]<=1.81),(n,d,col)
                f=e.POINTS[d][col]
                for boundary in (('head',) if e.art.IDSLOT[n] in ('paws','collar') else ('head','tail')):
                    assert not (arr[e.polygon_mask(f.get(boundary))]>0).any(), (n,d,col,boundary)
                changed_px=changed(tiny(a),tiny(Image.alpha_composite(a,x)))
                assert changed_px>=1,(n,d,col)
                delta[n]=changed_px;out[n]=x
            for family in ('collar','band','paws'):
                variants=[out[k].tobytes() for k in out if e.art.IDSLOT[k]==family]
                assert len(set(variants))==3,(family,d,col)
            cards=[a]
            for kit in KIT:
                z=a.copy()
                for n in kit:z.alpha_composite(out[n])
                cards.append(z)
            # Four gait poses per direction; four vertically aligned views of each pose.
            for i,z in enumerate(cards):
                q=tiny(z)
                board.paste(q,(cx+37,y+35*i),q)
            if col==1:
                for i,z in enumerate(cards):
                    detail.paste(z,(56+151*i,57+132*row),z)
            stats[d].append(delta)
    draw.text((13,804),'Khung 44 px. Mõm và đuôi nằm trước các lớp áo.',font=font(12),fill='#becebe')
    detail.save(E/'worn-detail.png',optimize=True)
    assert e.art.sha(e.BASE)==e.BODY
    board.save(E/'worn-44px.png',optimize=True)
    data={'frames':len(c['frames']),'layerFits':len(imgs)*len(c['frames']),'bodySHA256':e.BODY,
          'minimumChangedAt44':min(v for d in stats.values() for j in d for v in j.values()),
          'viewport':'44px native crop; pixel delta >20 per channel','changedAt44':stats,'cadenceMs':m['frameMs']}
    (E/'atlas-qa.json').write_text(json.dumps(data,indent=2)+'\n')
    print(data['frames'],data['layerFits'],data['minimumChangedAt44'])
if __name__=='__main__':render()
