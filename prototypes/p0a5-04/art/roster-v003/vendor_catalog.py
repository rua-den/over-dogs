#!/usr/bin/env python3
"""Vendor exact published exports; do not download/upload prompts, raw photos, ORA, or the Godot project.

Requires the four pinned commits in the local Git object database; see CATALOG.md.
"""
from __future__ import annotations
import hashlib, io, json, os, subprocess
from pathlib import Path, PurePosixPath
from PIL import Image

P = Path(__file__).resolve().parent
ROOT = P.parents[3]
LOCK = '48af5ffe0e355eb8279c163ddf53e2c32e76aca2'
MILO = '9c5671c51994b79ee4f465a27f39a81467d01612'
CLASSIC = 'c4ef6c4bace5a79a5173887abcb5ec3fe558183f'
MAIN = '54fd39cb42e454d52a9af2a8877a3bea4fb221e5'
YARD = 'prototypes/p0a5-03'
WEB = 'prototypes/p0a5-04'
LAB = 'prototypes/asset-lab-v002/overdogs_dogs'
DIRS = ('down','left','right','up')
LIVE_RUNS = {
    'milo': [100,100,100,100], 'co-vang': [84,77,84,77],
    'golden-retriever': [84,77,84,77], 'border-collie': [100,100,100,100],
    'dachshund': [95,95,105,105], 'pug': [95,95,105,105],
}

def git(*args):
    return subprocess.check_output(['git','-C',str(ROOT),*args])

def blob(ref, path):
    return git('rev-parse', ref + ':' + path).decode('ascii').strip()

def contents(ref, path):
    return git('show', ref + ':' + path)

def original_json(ref,path):
    return json.loads(contents(ref,path))

def digest(data):
    return hashlib.sha256(data).hexdigest()

def oid(data):
    return hashlib.sha1(b'blob '+str(len(data)).encode('ascii')+b'\0'+data).hexdigest()

def dump(p,data):
    p.write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')

def relative(f):
    return PurePosixPath(*Path(os.path.relpath(f,P)).parts).as_posix()

def asset(ref, src, target, *, vendored=False, expected_sha=None):
    # Use already-wired outputs if present, but prove their exact upstream Git object identity.
    # For new files download only the requested positive list of known exported textures.
    expected_blob=blob(ref,src)
    if vendored:
        if not target.is_file():
            target.parent.mkdir(parents=True,exist_ok=True)
            target.write_bytes(contents(ref,src))
    data=target.read_bytes()
    actual=oid(data)
    assert actual==expected_blob, (target,actual,expected_blob)
    sha=digest(data)
    if expected_sha:
        assert sha==expected_sha,(target,sha,expected_sha)
    im=Image.open(io.BytesIO(data))
    im.load()
    assert im.mode=='RGBA',target
    return {'file':relative(target),'size':list(im.size),'sha256':sha,'bytes':len(data),
            'source':{'commit':ref,'path':src,'gitBlob':expected_blob}}

def frame(direction,index,rect,pivot,ms,event=None,pose=None):
    return {'direction':direction,'index':index,'rect':list(rect),'pivot':pivot,'ms':ms,'event':event,'pose':pose}

def grid(n,cell,ms,pivot):
    return [frame(d,i,[i*cell,r*cell,cell,cell],pivot,ms[i] if ms else None)
            for r,d in enumerate(DIRS) for i in range(n)]

def clip(id,kind,scope,a,frames,cell,n,loop,*,canonical,usage,label):
    assert len(frames)==len(DIRS)*n,(id,len(frames),n)
    assert a['size']==[cell*n,cell*4],a
    assert [(f['direction'],f['index'],f['rect']) for f in frames] == [
        (d,i,[cell*i,cell*r,cell,cell]) for r,d in enumerate(DIRS) for i in range(n)]
    for f in frames:
        assert f['ms'] is None or type(f['ms']) is int and 50<=f['ms']<=5000
        assert f['pivot'] is None or len(f['pivot'])==2 and all(0<=x<=cell for x in f['pivot'])
    return {'id':id,'label':label,'action':kind,'scope':scope,'asset':a,'directions':list(DIRS),
            'framesPerDirection':n,'cellPx':cell,'frames':frames,'loop':loop,'canonical':canonical,'usage':usage}

def literal_frames(original):
    return [frame(f['direction'],f['index'],f['rect'],f.get('pivot'),f.get('ms'),f.get('event'),f.get('pose')) for f in original]

def run_asset(path,timing,*,entry_id,scope,label,pivot=None,pin=MAIN,cell=128):
    a=asset(pin,path,ROOT/path)
    return clip(entry_id,'run',scope,a,grid(4,cell,timing,pivot),cell,4,True,
                canonical=False,usage='existing yard playback, not a production approval',label=label)

def house_run(name,scope,label):
    src=f'{YARD}/{name}256.json'
    o=original_json(CLASSIC,src)
    assert o['size']==256
    a=asset(CLASSIC,f'{YARD}/{name}256.png',ROOT/YARD/f'{name}256.png')
    f=literal_frames([dict(f,rect=[f['x'],f['y'],256,256]) for f in o['frames']])
    return clip('classic-run','run',scope,a,f,256,4,True,canonical=False,usage='existing four-direction prototype-supper atlas',label=label)

def main():
    lock=original_json(LOCK,'docs/visual/dog-roster-lock-v003/manifest.json')
    lab=original_json(LOCK,f'{LAB}/roster.json')
    milo=original_json(MILO,'art/source/milo/v002/manifest.json')
    assert lock['asset_count']==16 and len(lab)==10 and len(milo['clips'])==5
    assert lock['status']=='owner-confirmed'
    dogs=[]
    for p in lock['assets']:
        id=p['id']
        a=asset(LOCK,p['file'],P/Path(p['file']).name,expected_sha=p['sha256'])
        assert a['size']==[p['width'],p['height']]
        a.update(direction='right', approval='owner-confirmed static appearance only')
        dogs.append({'id':id,'name':p['name'],'type':'individual' if id=='milo' else 'breed',
                     'age':'adult-reference','version':p['chosen_version'].upper(),'portrait':a,'clips':[]})
    by={x['id']:x for x in dogs}
    for e in lab:
        id=e['id'];n=e['frames_per_direction'];scope='lab-idle' if n==2 else 'lab-stand'
        path=f"{LAB}/{id}/{Path(e['atlas']).name}"
        raw=original_json(LOCK,f'{LAB}/{id}/manifest.json')
        fr=literal_frames(raw['clips'][0]['frames'] if n==2 else raw['frames'])
        a=asset(LOCK,path,P/'atlas/lab'/f'{id}.png',vendored=True)
        by[id]['clips'].append(clip(scope,e['mode'],scope,a,fr,256,n,n>1,canonical=False,
                                     usage='Godot Asset Lab candidate; facing/idle only; not gait, production or equipped preview',
                                     label='Asset Lab · Đứng chớp mắt' if n==2 else 'Asset Lab · Bốn dáng đứng tĩnh'))
    action_vi={'idle':'Đứng thở','walk':'Đi','run':'Chạy','bite':'Cắn','mark':'Đánh dấu'}
    for e in milo['clips']:
        a=e['action'];n=e['columns'];atlas=asset(MILO,e['atlas'],P/'atlas/milo'/f'{a}.png',vendored=True)
        by['milo']['clips'].append(clip('milo-'+a,a,'milo-v002',atlas,literal_frames(e['frames']),256,n,e['loop'],
                                       canonical=False,usage='published Milo v002 motion candidate; visual events, not gameplay attachment or approval',
                                       label='Milo v002 · '+action_vi[a]))
    for id,t in LIVE_RUNS.items():
        by[id]['clips'].append(run_asset(f'{WEB}/art/run/{id}.webp',t,entry_id='yard-run',scope='shipped-yard-run',label='Chạy sân hiện tại'))
    by['milo']['clips'].append(house_run('milo','prototype-supper','Milo · Chạy sân gốc'))
    na=house_run('na','prototype-supper','Na · Chạy bốn hướng')
    vp=asset(CLASSIC,f'{YARD}/dogs.png',ROOT/YARD/'dogs.png')
    vp['rect']=[0,0,313,313]
    vp['approval']='original prototype puppy image, independent of co-vang adult reference'
    home=[
        {'id':'na','name':'Na','type':'yard-story','age':'character','portrait':None,'clips':[na]},
        {'id':'vang-puppy','name':'Vàng con','type':'yard-story','age':'puppy','portrait':vp,'clips':[]},
    ]
    for d in dogs:
        d['availability']='four-direction' if d['clips'] else 'portrait-only'
    a={};p={}
    for e in dogs+home:
        if e['portrait']:
            a[e['portrait']['file']]=e['portrait']
        for v in e['clips']:
            p[v['asset']['file']]=v['asset']
    refs={i['file']:i for i in list(a.values())+list(p.values())}
    for x in refs.values():
        x['role']='portrait' if x['file'] in a else 'direction-atlas'
    status={
        'approvedPortraits':len(dogs),
        'rosterWithFourDirections':sum(bool(d['clips']) for d in dogs),
        'rosterPortraitOnly':sum(not d['clips'] for d in dogs),
        'portraitOnlyIds':[d['id'] for d in dogs if not d['clips']],
        'labIdleBreeds':sum(any(c['id']=='lab-idle' for c in d['clips']) for d in dogs),
        'labStandBreeds':sum(any(c['id']=='lab-stand' for c in d['clips']) for d in dogs),
        'miloV002Frames':sum(len(c['frames']) for c in by['milo']['clips'] if c['scope']=='milo-v002'),
        'existingYardRunBreeds':len(LIVE_RUNS),
    }
    assert status=={'approvedPortraits':16,'rosterWithFourDirections':12,
                     'rosterPortraitOnly':4,'portraitOnlyIds':['dalmatian','samoyed','poodle','schnauzer'],
                     'labIdleBreeds':5,'labStandBreeds':5,'miloV002Frames':72,'existingYardRunBreeds':6},status
    out={'schemaVersion':1,'catalogVersion':'roster-v003.1','context':'P0A.5-04 prototype visual library; read-only',
         'galleryHref':'gallery.html','directions':list(DIRS),'summary':status,'roster':dogs,'household':home,
         'sources':{'visualLock':LOCK,'miloV002':MILO,'prototypeSupper':CLASSIC,'preservedMain':MAIN},
         'approvalScope':lock['scope'],
         'sourcePolicy':'First-party published OverDogs assets only. No private source, no new generation or relicensing.'}
    dump(P/'canonical-manifest.json',out)
    payload=json.dumps(out,ensure_ascii=False,separators=(',',':')).replace('</','<\\/')
    (P/'canonical-manifest.js').write_text('/* Generated from canonical-manifest.json by vendor_catalog.py. */\n'
        '(() => {\n  const data = '+payload+';\n'
        '  const base = new URL(".", document.currentScript.src);\n'
        '  data.galleryHref = new URL(data.galleryHref, base).href;\n'
        '  const byId = Object.freeze(Object.fromEntries([...data.roster, ...data.household].map(d => [d.id, d])));\n'
        '  window.OverDogsCanonicalArt = Object.freeze({...data, byId, assetHref: path => new URL(path, base).href});\n'
        '})();\n',encoding='utf-8')
    with (P/'upstream-blobs.tsv').open('w',encoding='utf-8',newline='\n') as f:
        f.write('destination\tgit_blob_oid\tsha256\tbytes\tsource_commit\tsource_path\n')
        for row in sorted(refs.values(),key=lambda it:it['file']):
            s=row['source']; target=(P/row['file']).resolve().relative_to(ROOT).as_posix()
            f.write(f"{target}\t{s['gitBlob']}\t{row['sha256']}\t{row['bytes']}\t{s['commit']}\t{s['path']}\n")
    print(json.dumps(status,ensure_ascii=False))
if __name__=='__main__':
    main()
