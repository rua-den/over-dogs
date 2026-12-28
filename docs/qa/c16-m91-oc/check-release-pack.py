"""Strict selective C16 official Web package scope; no new raster, exact old data."""
import hashlib,json,struct,sys
from pathlib import Path
root,receipt=map(Path,sys.argv[1:3])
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
scope=json.loads((Path(__file__).with_name("frozen-release-scope.json")).read_text())
br,b=parse(root/'baseline/index.pck')
assert len(b)==793 and len(br)==23201560
scene='.godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn'; uid='.godot/uid_cache.bin'
canon=lambda x:sha(json.dumps(x,separators=(',',':'),sort_keys=True).encode())
stable=lambda e:{n:sha(e[n]) for n in sorted(e) if n not in {scene,uid}}
assert canon(stable(b))=='8353297518b36b0361619349127fbdb9a039ae9c13cc964feb716aaed33ad0fa'
assert canon(uid_cache(b[uid]))=='efaf1876f6b59058e8ddb88a12f6844c62db17bab11a2aa7d2e9b611d82707a8'
assert sha(b[scene][:685]+b[scene][689:])=='f755546cf810f8b5011ec97ff71b125c31203e50cbe22e8b2099c28c9ae4d984'
assert sum(k.endswith('.ctex') for k in b)==298
bu=uid_cache(b[uid]);assert len(bu)==379
old_v=b'28.12.2026-patch025';new_v=scope['version'].encode()
assert sha(b['data/campaign.json'])=='557a0874ea14c43b85ef02454230065413d4ce393d2b482368daf36534f88418'
old=json.loads(b['data/campaign.json'])
assert len(old['stages'])==90 and len(old['chapters'])==15
assert [s['id'] for s in scope['stages']] in ([91],[91,92])
expected=json.loads(json.dumps(old));expected['chapters'].append(scope['chapter16']);expected['stages']+=scope['stages']
required=set(scope['required_changed_payloads']);new_paths=set(scope['added_payloads'])
assert 'data/campaign.json' in required and 'project.binary' in required
assert all(not k.startswith(('assets/','.godot/imported/')) for k in required|new_paths)
records={};first=None
for variant in ['candidate','candidate-repeat','candidate-debug']:
    cr,c=parse(root/variant/'index.pck')
    assert set(b)<=set(c) and set(c)-set(b)==new_paths
    assert len(c)==793+len(new_paths)
    cu=uid_cache(c[uid]);assert set(cu)-set(bu)==set(scope['added_uids']) and set(bu)<=set(cu)
    assert len(cu)==379+len(scope['added_uids'])
    assert all(cu[k]==v for k,v in bu.items())
    assert all(cu[p]==int(v) for p,v in scope['added_uids'].items())
    assert len(b[scene])==len(c[scene])==861 and b[scene][:685]+b[scene][689:]==c[scene][:685]+c[scene][689:]
    assert b[scene].find(b'node_ids\0')==c[scene].find(b'node_ids\0')==668
    assert struct.unpack_from('<II',b[scene],677)==struct.unpack_from('<II',c[scene],677)==(32,1)
    changed={n for n in b if b[n]!=c[n]}
    assert required<=changed<=required|{scene,uid},changed
    assert all(b[n]==c[n] for n in b if n.endswith('.ctex') or n.startswith(('assets/','.godot/imported/')))
    assert sum(k.endswith('.ctex') for k in c)==298
    assert json.loads(c['data/campaign.json'])==expected
    for filename in ('foes','dogs','gear','economy'):
        assert b['data/'+filename+'.json']==c['data/'+filename+'.json'],filename
    assert b['project.binary'].count(old_v)==1 and b['project.binary'].replace(old_v,new_v)==c['project.binary']
    delta=len(cr)-len(br);assert 0<delta<=50000 and 24000000-len(cr)>=250000 and len(cr)==scope['dry_pck_size'],(delta,len(cr))
    if first is None:first=stable(c);first_size=len(cr)
    else:assert stable(c)==first and len(cr)==first_size
    records[variant]={'pck_sha256':sha(cr),'size':len(cr),'delta':delta,'headroom':24000000-len(cr),'usable_above_reserve':23750000-len(cr),'all_paths':len(c),'all_md5_valid':True,'old_exact_uids':len(bu),'new_uids':{p:str(cu[p]) for p in scope['added_uids']},'old_ctex_encoded_exact':298,'changed':sorted(changed),'added':sorted(new_paths),'stable_payload_digest':canon(stable(c))}
data={'scope':scope,'published025':{'sha256':'4f7fd56cd6fd1b3f5c45e90fd70fc2851e3c254373002ea0fab4a63349f3c595','size':len(br),'reexport_sha256':sha(br)},'all_old_ctex_encoded_exact':True,'old_stages90_chapters15_exact':True,'old_foes_dogs_gear_economy_exact':True,'new_raster_count':0,'all_candidate_stable_payloads_repeated':True,'records':records}
receipt.write_text(json.dumps(data,indent=2)+'\n')
print('PASS exact C16 selective PCK scope, innate old asset bytes and appended canonical rows',json.dumps(data))
