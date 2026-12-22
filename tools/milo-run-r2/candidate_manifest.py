"""Portable Godot compatible descriptor for optional review, never loaded by shipped prototype."""
import json,hashlib
from pathlib import Path
P=Path(__file__).resolve().parent
im=P.parents[1]/'prototypes/p0a5-04/art/run-v2/milo.png'
origin=json.loads((P/'authorship.json').read_text())
D=['down','left','right','up']
ms=[60,70,65,60,75,70]
labels=['extension_air','fore_support','fore_load','gather_air','hind_support','push_release']
contacts={
 ('down',1):('viewer-left near forepaw',[53.67,111.11],116),
 ('down',2):('viewer-left near forepaw',[53.74,110.67],116),
 ('left',1):('visible near lead forepaw',[37.45,110.21],116),
 ('left',2):('visible near lead forepaw',[51.66,111.63],116),
 ('right',1):('visible near lead forepaw',[88.20,111.54],116),
 ('right',2):('visible near lead forepaw',[70.55,112.35],116),
 ('left',4):('visible near trailing hindpaw',[81.67,113.36],116),
 ('right',4):('visible near trailing hindpaw',[39.07,113.07],117)
}
doc={'version':1,'id':'milo','action':'run','loop':True,
 'directions':D,'asset':{'file':im.name,'sha256':hashlib.sha256(im.read_bytes()).hexdigest()},
 'cellPx':128,'framesPerDirection':6,
 'status':'experimental-review-not-selected; preserve shipped dog',
 'referenceCommit':origin['base'],'frames':[],
 'footContactScope':'Anatomical visible toe centroids in asset cell. Ground origin y=119; white sole mask bottom <=3 source px from pivot in annotated contact. World contact under moving runtime speed not measured. Rear paw orientation ambiguous; no mechanical foot-event on those frames.'}
for ri,d in enumerate(D):
 for i,k in enumerate(labels):
  ev=contacts.get((d,i))
  row={'direction':d,'index':i,'rect':[i*128,ri*128,128,128],'pivot':[64,119],'ms':ms[i],
       'phase':k,'event':'foot-contact' if ev and i in [1,4] else None}
  if ev:row['observedSupport']={'anatomicalReference':ev[0],'whiteSoleCenterPx':ev[1],'lastWhiteSoleYPx':ev[2]}
  doc['frames'].append(row)
im.with_suffix('.json').write_text(json.dumps(doc,indent=2)+'\n')
