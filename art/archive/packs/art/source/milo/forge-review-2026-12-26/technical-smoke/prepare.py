"""Optional regeneration from repository-pinned inputs; standalone smoke needs only the saved two PNGs."""
from pathlib import Path
from PIL import Image
import numpy as np,hashlib,json,argparse
p=argparse.ArgumentParser()
p.add_argument('--repo',type=Path,required=True,help='repo tree holding Milo canonical atlas, SE and E2 sources')
p.add_argument('--diagonal-repo',type=Path,help='optional separate repo tree for v003-diagonals branch')
p.add_argument('--nw',choices=['r1','r2'],required=True,help='recorded NW selection, never automatic')
a=p.parse_args()
repo=a.repo; diag=(a.diagonal_repo or repo)/'art/source/milo/v003-diagonals'
CAN='game/assets/sprites/milo_idle.png'
S='art/source/milo/v003-forge-pilot/attempt-02/generated.png'
E='art/source/milo/forge-e-run-prep/attempt-02/polish/Milo-E-Run12-edge-despill.png'
D='art/source/milo/v003-diagonals'
H=lambda b:hashlib.sha256(b).hexdigest()
def file_hash(f):return H(f.read_bytes())
order=['N','NE','E','SE','S','SW','W','NW']
sources={}
static=Image.new('RGBA',(8*256,256))
canonical=repo/CAN
assert file_hash(canonical)=='3cde1b5cee9eacb7e53a74ae522d117c52a6f1777fd43e4c23d478d69106934d'
atlas=Image.open(canonical).convert('RGBA');assert atlas.size==(512,1024)
for d,i in [('N',3),('S',0),('E',2),('W',1)]:
    card=atlas.crop((0,i*256,256,(i+1)*256))
    name={'N':'back','S':'front','E':'east','W':'west'}[d]
    assert Image.open(diag/f'{name}-source.png').convert('RGBA').tobytes()==card.tobytes()
    sources[d]=dict(status='existing_4_direction',source=CAN,raw_file_sha256=file_hash(canonical),source_rect=[0,i*256,256,256],rgba_sha256=H(card.tobytes()),bbox=card.getbbox())
    static.paste(card,(order.index(d)*256,0))
specs={
 'NE':['ask-ne','b17d91d66615d2e76cd29b759177ba5caccd3afecbe9eddb4bb32344dad8bca9',[42,72,670,944]],
 'SW':['ask-sw','193073867b2db4c84d4b064f5b3e270372f0632a5d1017f5d6b4951f15ed103e',[24,104,681,936]],
 'SE':[None,'8b24976bab14875ce4ba289769b08bfb9cec960173a6e7545f5f97a862e2f41f',[36,72,704,944]],
 'NW': ['ask-nw-r2','ccbe5a46a9e4842fe7f44c6cb00d33c8d61cb368b78505d216795fc9ee1ffc11',[48,72,624,941]] if a.nw=='r2' else ['ask-nw','727d10af65a254726c1aec3060881da31b5f2487607383ac98b15220e4e463ed',[47,74,632,941]]
}
for d in ['NE','SE','SW','NW']:
    folder,expected,bbox=specs[d]
    path=repo/S if folder is None else diag/folder/'generated.png'
    relative=S if folder is None else D+'/'+folder+'/generated.png'
    raw_hash=file_hash(path);assert raw_hash==expected,(d,raw_hash)
    A=np.array(Image.open(path).convert('RGB'));assert A.shape==(1024,1536,3)
    r=A[:,768:].astype(np.int16)
    mask=~((r[:,:,2]>120)&(r[:,:,2]>2*np.maximum(r[:,:,0],r[:,:,1])+25))
    crop=Image.fromarray(np.dstack([r.astype(np.uint8),mask.astype(np.uint8)*255]))
    box=crop.getbbox();assert list(box)==bbox,(d,box);crop=crop.crop(box)
    s=(round(crop.width/4),round(crop.height/4))
    f=Image.new('RGBA',(256,256));f.alpha_composite(crop.resize(s,Image.Resampling.NEAREST),(128-s[0]//2,238-s[1]))
    sources[d]=dict(status='new_raw_candidate_HOLD',source=relative,raw_file_sha256=raw_hash,rgba_sha256=H(f.tobytes()),bbox=f.getbbox(),source_box_right_half=box,scale=0.25)
    static.paste(f,(order.index(d)*256,0))
assert len(set(s['rgba_sha256'] for s in sources.values()))==8
static.save('compass-candidate-only.png')
chosen=repo/E
meta=json.loads((chosen.parent/'despill-receipt.json').read_text())
file_sha=file_hash(chosen)
assert file_sha==meta['outputSHA256']=='ff2e3203260b12c214a20290b352e5898809adec137875ba31173fe0d882ffeb'
duration=meta['durationMs'];assert duration==[34,33,33]*4 and sum(duration)==400
run=Image.open(chosen).convert('RGBA');assert run.size==(1024,768)
frames=[];strip=Image.new('RGBA',(12*256,256))
for i in range(12):
    x=i%4*256;y=i//4*256;f=run.crop((x,y,x+256,y+256))
    assert f.getbbox() is not None and f.getextrema()[3][0]==0
    strip.paste(f,(i*256,0))
    frames.append(dict(index=i,source_index=meta['sourceOrder'][i],source_rect=[x,y,256,256],rgba_sha256=H(f.tobytes()),bbox=f.getbbox(),duration_ms=duration[i]))
assert len(set(f['rgba_sha256'] for f in frames))==12
strip.save('east-run-candidate-only.png')
m=dict(status='DIAGNOSTIC ONLY all new art HOLD, not runtime approved',nw_selection=a.nw.upper(),pivot=[128,238],cell_px=256,order=order,compass=sources,compass_png_sha256=file_hash(Path('compass-candidate-only.png')),east_run_png_sha256=file_hash(Path('east-run-candidate-only.png')),east_source=E,east_source_sha256=file_sha,frames=frames)
Path('manifest.json').write_text(json.dumps(m,indent=2)+'\n')
print('8 unique true static cells; NW',a.nw, '12 unique E2 frames; duration',duration,'source SHA256',file_sha)
