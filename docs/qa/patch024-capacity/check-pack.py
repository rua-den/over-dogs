"""Actual patch024 PCK structural/encoded parity gate; native decoded mip parity separate."""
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
scope=json.loads((Path(__file__).with_name("frozen-scope.json")).read_text())
textures=json.loads((Path(__file__).with_name("baseline-textures.json")).read_text())
br,b=parse(root/'baseline/index.pck')
assert len(b)==791 and len(br)==23665240
scene='.godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn'; uid='.godot/uid_cache.bin'
canon=lambda x:sha(json.dumps(x,separators=(',',':'),sort_keys=True).encode())
stable=lambda e:{n:sha(e[n]) for n in sorted(e) if n not in {scene,uid}}
assert canon(stable(b))=='4ac5f8d959ecce0b34318b6678a9b88c2bf30154afed15864b918ea0171f987b'
assert canon(uid_cache(b[uid]))=='124b63606b636040b6e5ccc6a3771e9fdd9e37831ee6ee71ca26ffc3cfc5e211'
assert sha(b[scene][:685]+b[scene][689:])=='f755546cf810f8b5011ec97ff71b125c31203e50cbe22e8b2099c28c9ae4d984'
assert set(textures)=={n for n in b if n.endswith('.ctex')} and len(textures)==297
lossy={n for n,meta in textures.items() if meta['mode']==1}; lossless={n for n,meta in textures.items() if meta['mode']==0}
assert len(lossy)==19 and len(lossless)==278
assert all(sha(b[n])==meta['sha256'] and len(b[n])==meta['bytes'] for n,meta in textures.items())
assert all(b[meta['source']+'.import'].find(('path="res://'+n+'"').encode())>=0 for n,meta in textures.items())
bu=uid_cache(b[uid]); assert len(bu)==378
old_v=b'28.12.2026-patch023';new_v=scope['version'].encode()
records={};first=None
for variant in ['candidate','candidate-repeat','candidate-debug']:
    cr,c=parse(root/variant/'index.pck')
    assert set(b)==set(c)
    assert uid_cache(c[uid])==bu
    assert len(c[scene])==861 and b[scene][:685]+b[scene][689:]==c[scene][:685]+c[scene][689:]
    assert b[scene].find(b'node_ids\0')==c[scene].find(b'node_ids\0')==668
    assert struct.unpack_from('<II',b[scene],677)==struct.unpack_from('<II',c[scene],677)==(32,1)
    changed={n for n in b if b[n]!=c[n]}
    assert changed&lossless and not changed&lossy
    assert {'project.binary'}<=changed<=lossless|{'project.binary',scene,uid},changed-(lossless|{'project.binary',scene,uid})
    assert all(c[n]==b[n] for n in lossy)
    assert b['project.binary'].count(old_v)==1 and b['project.binary'].replace(old_v,new_v)==c['project.binary']
    saving=len(br)-len(cr);assert saving>=500000 and 24000000-len(cr)>=250000
    if first is None: first=stable(c);first_size=len(cr)
    else: assert stable(c)==first and len(cr)==first_size,'non-deterministic candidate packed bytes'
    records[variant]={'pck_sha256':sha(cr),'size':len(cr),'saving':saving,'headroom':24000000-len(cr),'usable_above_reserve':23750000-len(cr),'changed_lossless':len(changed&lossless),'unchanged_lossless':len(lossless-changed),'exact_encoded_lossy':len(lossy),'all_paths':len(c),'all_md5_valid':True,'exact_uids':len(bu),'stable_payload_digest':canon(stable(c)),'changed':sorted(changed)}
data={'scope':scope,'published023':{'sha256':'51c2d6aa7a3eff7f155e234f75c669a328e03ead767b02887bf1ebca11cdf10d','size':len(br),'reexport_sha256':sha(br)},'all_candidate_stable_payloads_repeated':True,'all_nontexture_payloads_exact_except_version_generated':True,'all_lossy_bytes_exact':True,'native_full_decoded_mips_required_separately':True,'records':records}
receipt.write_text(json.dumps(data,indent=2)+'\n')
print('PASS exact selective PCK structure, stable repeat, lossy encoded parity',json.dumps(data))
