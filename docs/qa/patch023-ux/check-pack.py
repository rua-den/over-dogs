"""Strict patch023 UI-only PCK compare to exact live022 stable payloads."""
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
scope=json.loads((Path(__file__).with_name("frozen-scope.json")).read_text())
br,b=parse(root/'baseline/index.pck')
cr,c=parse(root/('candidate-debug' if debug_only else 'candidate')/'index.pck')
assert len(b)==791 and len(br)==23663112
scene='.godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn'; uid='.godot/uid_cache.bin'
canon=lambda x:sha(json.dumps(x,separators=(',',':'),sort_keys=True).encode())
assert canon({n:sha(b[n]) for n in sorted(b) if n not in {scene,uid}})=='9178f09cffb1291592bc10ce1e7a957184f438c1255cb9f66d87570b97b2b08d'
assert canon(uid_cache(b[uid]))=='124b63606b636040b6e5ccc6a3771e9fdd9e37831ee6ee71ca26ffc3cfc5e211'
assert sha(b[scene][:685]+b[scene][689:])=='f755546cf810f8b5011ec97ff71b125c31203e50cbe22e8b2099c28c9ae4d984'
assert set(b)==set(c),{'added':set(c)-set(b),'removed':set(b)-set(c)}
changed={n for n in b if b[n]!=c[n]}
required=set(scope['required_changed_payloads'])
assert required<={'project.binary','ui/board.gdc','ui/screens/reward.gdc','ui/i18n/catalog.gdc'} and {'project.binary','ui/board.gdc','ui/screens/reward.gdc'}<=required
assert required<=changed<=required|{scene,uid},changed
assert all(not k.startswith(('assets/','.godot/imported/','data/','battle/','meta/')) for k in changed)
assert len(b[scene])==len(c[scene])==861 and b[scene][:685]+b[scene][689:]==c[scene][:685]+c[scene][689:]
assert b[scene].find(b'node_ids\0')==c[scene].find(b'node_ids\0')==668
assert struct.unpack_from('<II',b[scene],677)==struct.unpack_from('<II',c[scene],677)==(32,1)
bu=uid_cache(b[uid]);cu=uid_cache(c[uid])
assert len(bu)==378 and bu==cu
old_v=b'28.12.2026-patch022';new_v=scope['version'].encode()
assert b['project.binary'].count(old_v)==1 and b['project.binary'].replace(old_v,new_v)==c['project.binary']
delta=len(cr)-len(br)
assert delta<=15000 and 24000000-len(cr)>=250000,(delta,len(cr))
data={'scope':scope,'debug':debug_only,'published022_sha256':'843824f96964a6974b15c276ddaa5c76fd724dd2c2a0d74f2af0fb06c562c6a2','baseline_size':len(br),'candidate_size':len(cr),'delta':delta,'headroom':24000000-len(cr),'candidate_pck_sha256':sha(cr),'baseline_pck_sha256':sha(br),'all_payload_md5_valid':True,'identical_paths':len(b),'changed':sorted(changed),'unchanged_payloads':len(b)-len(changed),'exact_uids':len(bu),'all_campaign_sim_save_economy_data_assets_exact':True,'new_raster_count':0}
receipt.write_text(json.dumps(data,indent=2)+'\n')
print('PASS exact patch023 UI-only PCK budget and unchanged gameplay/assets',json.dumps(data))
