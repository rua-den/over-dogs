"""Strict actual PCK delta: one existing foe visual only, no binary patching."""
import hashlib,json,struct,sys
from pathlib import Path
root,receipt=map(Path,sys.argv[1:3])
debug_only=len(sys.argv)>3 and sys.argv[3]=="--debug"
def sha(raw):return hashlib.sha256(raw).hexdigest()
def parse(p):
    raw=p.read_bytes()
    magic,fmt,major,minor,patch,flags,data,idx=struct.unpack_from('<6I2Q',raw)
    assert (magic,fmt,major,minor,patch,flags)==(0x43504447,4,4,8,0,2)
    count,=struct.unpack_from('<I',raw,idx);pos=idx+4;entries={}
    for _ in range(count):
        n,=struct.unpack_from('<I',raw,pos);pos+=4
        name=raw[pos:pos+n].rstrip(b'\0').decode();pos+=n
        off,size=struct.unpack_from('<2Q',raw,pos);pos+=16
        md=raw[pos:pos+16];pos+=16
        f,=struct.unpack_from('<I',raw,pos);pos+=4
        assert f==0 and name not in entries and data+off+size<=idx
        payload=raw[data+off:data+off+size]
        assert hashlib.md5(payload).digest()==md,name
        entries[name]=payload
    assert pos==len(raw) and len(entries)==count
    assert not any(n.startswith(('tests/','tools/')) for n in entries)
    return raw,entries
def uid_cache(raw):
    count,=struct.unpack_from('<I',raw);pos=4;rows={}
    for _ in range(count):
        uid,n=struct.unpack_from('<QI',raw,pos);pos+=12
        name=raw[pos:pos+n].decode();pos+=n
        assert name.startswith('res://') and name not in rows
        rows[name]=uid
    assert count==len(rows)==len(set(rows.values())) and pos==len(raw)
    return rows
br,b=parse(root/'baseline/index.pck')
cr,c=parse(root/('candidate-debug' if debug_only else 'candidate')/'index.pck')
assert len(b)==768 and len(c)==770
assert len(br)==23115928,(len(br),'baseline length')
published={'ui/board.gdc':'8a89a1d4de0f082bc9b69e75fd96a5b6fc007378468133dccf6063a6752edf83',
'ui/screens/foe_preview.gdc':'67ab49d7234d6969cceb7ee306fc91c4e56fa8bf15ee21a7ff6c831388c12889',
'data/foes.json':'2b550a37d6a81dff33fcaaffc97a239f63f9a07e49d3ea1b88ed8f383110286f',
'assets/sprites/idle-catalog.json':'bd8b9632360febca62d96bf1bd2405c82870ce7c5d3f7d8ef684bbda9e3c1225',
'project.binary':'5e46c386da321ea82a1d3eaea1b39826a119b5fdab6e1adbe42c5cdc63702bea'}
for k,h in published.items():assert sha(b[k])==h,k
assert not set(b)-set(c)
added=set(c)-set(b)
ctex='.godot/imported/oc-buou_idle.png-c3d254a6b9909fb325a62933491491a9.ctex'
imp='assets/sprites/oc-buou_idle.png.import'
assert added=={ctex,imp},added
assert b['ui/board.gdc']==c['ui/board.gdc']
df={n for n in b if b[n]!=c[n]}
scene=next(n for n in b if n.endswith('-main.scn'))
required={'data/foes.json','assets/sprites/idle-catalog.json','ui/screens/foe_preview.gdc','project.binary','.godot/uid_cache.bin'}
assert required<=df<=required|{scene},df
assert len(b[scene])==len(c[scene])==861
assert b[scene][:685]+b[scene][689:]==c[scene][:685]+c[scene][689:]
assert b[scene].find(b'node_ids\0')==c[scene].find(b'node_ids\0')==668
assert struct.unpack_from('<II',b[scene],677)==struct.unpack_from('<II',c[scene],677)==(32,1)
bu=uid_cache(b['.godot/uid_cache.bin']);cu=uid_cache(c['.godot/uid_cache.bin'])
assert len(bu)==367 and len(cu)==368
assert set(cu)-set(bu)=={'res://assets/sprites/oc-buou_idle.png'} and not set(bu)-set(cu)
assert all(cu[k]==v for k,v in bu.items())
assert b'uid://cgpxja0yqnhxu' in c[imp] and ctex.encode() in c[imp]
bf=json.loads(b['data/foes.json'])
cf=json.loads(c['data/foes.json'])
row=next(x for x in bf['foes'] if x['id']=='oc-buou')
assert row['art']=='beetle'
row['art']='oc-buou';row['art_note']='Ốc bươu v001 · atlas Idle riêng, 4 hướng × 2 pose; chưa có Run/Bite riêng.'
assert cf==bf
bc=json.loads(b['assets/sprites/idle-catalog.json']);cc=json.loads(c['assets/sprites/idle-catalog.json'])
bc['foes']['oc-buou']={"file":"res://assets/sprites/oc-buou_idle.png","cell":128,"pivot":[64,119],"ms":[480,420]}
assert bc==cc
assert b['project.binary'].count(b'27.12.2026-patch016')==1
assert b['project.binary'].replace(b'27.12.2026-patch016',b'27.12.2026-patch017')==c['project.binary']
delta=len(cr)-len(br)
assert 0<delta<=180000 and len(cr)<=24000000,(delta,len(cr))
data={"debug":debug_only,"baseline_size":len(br),"candidate_size":len(cr),"delta":delta,"baseline_pck_sha256":sha(br),"candidate_pck_sha256":sha(cr),"entries_old":len(b),"entries_new":len(c),"all_payload_md5_valid":True,"changed":sorted(df),"added":sorted(added),"unchanged_payloads":len(b)-len(df),"old_uid_pairs_exact":367,"one_new_asset_uid":cu['res://assets/sprites/oc-buou_idle.png'],"new_import_ctex_sha256":sha(c[ctex]),"new_import_ctex_size":len(c[ctex]),"pinned_baseline_compiled_fingerprints":published,"raw_packs_not_modified":True}
receipt.write_text(json.dumps(data,indent=2)+'\n')
print('PASS exact scoped PCK and cap',json.dumps(data))
