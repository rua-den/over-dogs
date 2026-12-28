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
assert len(b)==787 and len(c)==789
assert len(br)==23537812,(len(br),'baseline length')
scene='.godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn'
uid='.godot/uid_cache.bin'
norm={n:sha(b[n]) for n in sorted(b) if n not in {scene,uid}}
canon=lambda obj: sha(json.dumps(obj,separators=(',',':'),sort_keys=True).encode())
# Pin every old stable payload to the actual published *release*, not only a few files.
assert canon(norm)=='2475edb79b7f4fa222ebdb647b1fd0cc38dc067d0815a744b76a3b3289a53323'
assert canon(uid_cache(b[uid]))=='63cedafc8c53b5fc0236c4bfe1dfaecd028e682a34eb612fe2c2b68e884bc2ab'
assert sha(b[scene][:685]+b[scene][689:])=='f755546cf810f8b5011ec97ff71b125c31203e50cbe22e8b2099c28c9ae4d984'
assert not set(b)-set(c)
added=set(c)-set(b)
ctex='.godot/imported/chau-chau_idle.png-aabdda8b9095a370518e44d161c9c4c1.ctex'
imp='assets/sprites/chau-chau_idle.png.import'
assert added=={ctex,imp},added
assert len(c[ctex])==97976 and sha(c[ctex])=='f33b7e724a3160994005cf691661e2fdde9a31439958cc467a1db32f79381cc9'
assert b['ui/board.gdc']==c['ui/board.gdc']
df={n for n in b if b[n]!=c[n]}
required={'data/foes.json','assets/sprites/idle-catalog.json','ui/screens/foe_preview.gdc','project.binary',uid}
assert required<=df<=required|{scene},df
assert len(b[scene])==len(c[scene])==861
assert b[scene][:685]+b[scene][689:]==c[scene][:685]+c[scene][689:]
assert b[scene].find(b'node_ids\0')==c[scene].find(b'node_ids\0')==668
assert struct.unpack_from('<II',b[scene],677)==struct.unpack_from('<II',c[scene],677)==(32,1)
bu=uid_cache(b[uid]);cu=uid_cache(c[uid])
assert len(bu)==376 and len(cu)==377
assert set(cu)-set(bu)=={'res://assets/sprites/chau-chau_idle.png'} and not set(bu)-set(cu)
assert all(cu[k]==v for k,v in bu.items())
assert b'uid://5iuy5i08uaam' in c[imp] and ctex.encode() in c[imp]
bf=json.loads(b['data/foes.json'])
cf=json.loads(c['data/foes.json'])
row=next(x for x in bf['foes'] if x['id']=='chau-chau')
assert row['art']=='beetle' and row['hp']==92 and row['power']==15 and row['speed']==120 and row['range']==1 and row['tag']=='shell' and row['pattern']=='weak'
row['art']='chau-chau';row['art_note']='Châu chấu v001 · atlas Idle riêng, 4 hướng × 2 pose; chưa có Run/Bite riêng.'
assert cf==bf
bc=json.loads(b['assets/sprites/idle-catalog.json']);cc=json.loads(c['assets/sprites/idle-catalog.json'])
bc['foes']['chau-chau']={"file":"res://assets/sprites/chau-chau_idle.png","cell":128,"pivot":[64,119],"ms":[480,420]}
assert bc==cc
assert b['project.binary'].count(b'27.12.2026-patch020')==1
assert b['project.binary'].replace(b'27.12.2026-patch020',b'28.12.2026-patch021')==c['project.binary']
delta=len(cr)-len(br)
assert 0<delta<=110000 and 24000000-len(cr)>=250000,(delta,len(cr))
receipt.write_text(json.dumps({"debug":debug_only,"published_pck_size":23537812,"published_pck_sha256":"a1ff112f28354e2fe98fc1cf7a2927d95899204b33a01de054a98c9803dcb753","baseline_size":len(br),"candidate_size":len(cr),"delta":delta,"headroom_soft":24000000-len(cr),"usable_above_250k_reserve":23750000-len(cr),"baseline_pck_sha256":sha(br),"candidate_pck_sha256":sha(cr),"entries_old":len(b),"entries_new":len(c),"baseline_all_stable_payloads_pinned":len(norm),"all_payload_md5_valid":True,"changed":sorted(df),"added":sorted(added),"unchanged_payloads":len(b)-len(df),"old_uid_pairs_exact":376,"one_new_asset_uid":cu['res://assets/sprites/chau-chau_idle.png'],"new_import_ctex_sha256":sha(c[ctex]),"new_import_ctex_size":len(c[ctex]),"raw_packs_not_modified":True},indent=2)+'\n')
print('PASS strict actual PCK and cap',receipt.read_text())
