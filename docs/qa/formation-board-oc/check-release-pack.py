"""Strict official Team board PCK scope and frozen baseline, no new art or gameplay."""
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
scope=json.loads((Path(__file__).with_name('frozen-scope.json')).read_text())
br,b=parse(root/'baseline/index.pck')
scene='.godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn'; uid='.godot/uid_cache.bin'
canon=lambda x:sha(json.dumps(x,separators=(',',':'),sort_keys=True).encode())
stable=lambda e:{n:sha(e[n]) for n in sorted(e) if n not in {scene,uid}}
assert len(br)==23224164 and len(b)==795
assert canon(stable(b))=='c6d45cc1a418015ebd29dcec734c7d9715234f52b419cce693ed0a27987ac5dc'
bu=uid_cache(b[uid]);assert len(bu)==380 and canon(bu)=='75991229e7c8ece8ec99193399a31883451703ccafe1aa81b43252cb171dc408'
assert sha(b[scene][:685]+b[scene][689:])=='f755546cf810f8b5011ec97ff71b125c31203e50cbe22e8b2099c28c9ae4d984'
assert sha(b['data/campaign.json'])=='baf6d8a1659c035d1ff9621ca748a1a94d4e3015fda0677dcdd4fbb42518445e'
assert len(json.loads(b['data/campaign.json'])['stages'])==91
assert sum(k.endswith('.ctex') for k in b)==298
required=set(scope['required_changed_payloads']);added=set(scope['added_payloads']);uidkeys=set(scope['added_uidpaths'])
assert {'project.binary','ui/screens/team.gdc'}<=required
assert all(n=='project.binary' or (n.endswith('.gdc') and n.startswith(('ui/','meta/'))) for n in required),required
assert all(n.startswith('ui/') and n.endswith(('.gd.remap','.gdc')) for n in added),added
assert all(n.startswith(('res://ui/','res://tests/')) for n in uidkeys),uidkeys
old_version=b'28.12.2026-patch026';new_version=b'28.12.2026-patch027'
first=None;records={}
for variant in ['candidate','candidate-repeat','candidate-debug']:
    cr,c=parse(root/variant/'index.pck')
    assert set(b)<=set(c) and set(c)-set(b)==added,(variant,set(c)-set(b),added)
    assert len(c)==795+len(added)
    cu=uid_cache(c[uid]);assert set(cu)-set(bu)==uidkeys and set(bu)<=set(cu),(variant,set(cu)-set(bu),uidkeys)
    assert len(cu)==380+len(uidkeys) and all(cu[k]==v for k,v in bu.items())
    assert len(b[scene])==len(c[scene])==861 and b[scene][:685]+b[scene][689:]==c[scene][:685]+c[scene][689:]
    assert b[scene].find(b'node_ids\0')==c[scene].find(b'node_ids\0')==668
    assert struct.unpack_from('<II',b[scene],677)==struct.unpack_from('<II',c[scene],677)==(32,1)
    changed={k for k in b if b[k]!=c[k]}
    assert required<=changed<=required|{scene,uid},(variant,sorted(changed),sorted(required))
    assert b['project.binary'].count(old_version)==1 and b['project.binary'].replace(old_version,new_version)==c['project.binary']
    assert all(b[n]==c[n] for n in b if n.startswith(('battle/','sim/','assets/','data/','.godot/imported/')))
    delta=len(cr)-len(br)
    assert len(cr)<=23750000 and delta<=100000,(variant,delta,len(cr))
    if first is None:first=stable(c);first_size=len(cr);first_uids=cu
    else:assert stable(c)==first and len(cr)==first_size and cu==first_uids
    records[variant]={'pck_sha256':sha(cr),'bytes':len(cr),'delta':delta,'soft_headroom':24000000-len(cr),'usable_over_250k_reserve':23750000-len(cr),'entries_md5_checked':len(c),'old_texture_payloads_identical':298,'old_uid_paths_unchanged':380,'new_uid_values':{k:str(cu[k]) for k in uidkeys},'changed':sorted(changed),'added':sorted(added),'stable_digest':canon(stable(c))}
data={'base':{'version':old_version.decode(),'bytes':len(br),'official_reexport':sha(br),'live_primary':'f86b430230160ea6c91224cd6af19f00293220384e56caf387548dd1eeedeee3','stable_digest':canon(stable(b))},'scope':scope,'all_old_texture_bytes_identical':True,'all_91_stages_and_battle_source_payloads_exact':True,'records':records}
receipt.write_text(json.dumps(data,indent=2)+'\n')
print('PASS actual build differential; candidate, repeat, debug; receipts:',json.dumps(data))
