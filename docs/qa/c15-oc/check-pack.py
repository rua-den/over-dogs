"""Strict C15 official Web package gate: exact old stable PCK, reviewed scoped source, no new raster."""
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
selected=json.loads((Path(__file__).with_name("C15_SELECTED_ROWS.json")).read_text())
br,b=parse(root/'baseline/index.pck')
cr,c=parse(root/('candidate-debug' if debug_only else 'candidate')/'index.pck')
assert len(b)==789 and len(br)==23636436
scene='.godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn'; uid='.godot/uid_cache.bin'
canon=lambda x:sha(json.dumps(x,separators=(',',':'),sort_keys=True).encode())
assert canon({n:sha(b[n]) for n in sorted(b) if n not in {scene,uid}})=='72536babc7449327ae42665275fc81db5d28f9b5f61dc40f32c13e1904957b4a'
assert canon(uid_cache(b[uid]))=='11faf3c0113f6be7dc042aaf200e3f3c0c397ddebec866ecf893ef1d1a285810'
assert sha(b[scene][:685]+b[scene][689:])=='f755546cf810f8b5011ec97ff71b125c31203e50cbe22e8b2099c28c9ae4d984'
assert not set(b)-set(c)
added=set(c)-set(b);assert added==set(scope['added_payloads']),added
assert all(not k.startswith(('assets/','.godot/imported/')) for k in added)
changed={n for n in b if b[n]!=c[n]}
assert set(scope['required_changed_payloads'])<=changed<=set(scope['required_changed_payloads'])|{scene,uid},changed
assert all(not n.startswith(('assets/','.godot/imported/')) for n in changed)
assert len(b[scene])==len(c[scene])==861 and b[scene][:685]+b[scene][689:]==c[scene][:685]+c[scene][689:]
assert b[scene].find(b'node_ids\0')==c[scene].find(b'node_ids\0')==668
assert struct.unpack_from('<II',b[scene],677)==struct.unpack_from('<II',c[scene],677)==(32,1)
bu=uid_cache(b[uid]);cu=uid_cache(c[uid])
assert len(bu)==377
assert set(cu)-set(bu)==set(scope['added_uid_paths']) and not set(bu)-set(cu)
assert all(cu[k]==v for k,v in bu.items())
# Actual shipped gameplay authored changes are appended only; tests never rewrite existing chapters/stages.
old=json.loads(b['data/campaign.json']);new=json.loads(c['data/campaign.json'])
assert len(old['chapters'])==14 and len(old['stages'])==86
assert len(new['chapters'])==15 and len(new['stages'])==90
expected=json.loads(json.dumps(old));expected['chapters'].append(scope['chapter15'])
rows=selected['rows'];assert [x['id'] for x in rows]==[87,88,89,90]
rows[-1]['first_clear_epilogue']=selected['pending_final_story_epilogue']
expected['stages']+=rows
assert new==expected
assert sha((Path(__file__).with_name("C15_SELECTED_ROWS.json")).read_bytes())=='109b89550a6ffd5123e73229647e72764cb64f63edddd821344644a3a48165d2'
for file in ['foes','dogs','gear','economy']:
    assert b['data/'+file+'.json']==c['data/'+file+'.json'],file
old_v=b'28.12.2026-patch021';new_v=scope['version'].encode()
assert b['project.binary'].count(old_v)==1 and b['project.binary'].replace(old_v,new_v)==c['project.binary']
delta=len(cr)-len(br)
assert 0<delta<=95000 and 24000000-len(cr)>=250000,(delta,len(cr))
data={'scope':scope,'debug':debug_only,'published021_sha256':'ad001b40a92f778d2576c39600274c02f9bdf04e803c303ef81b8db5175e5172','baseline_size':len(br),'candidate_size':len(cr),'delta':delta,'headroom':24000000-len(cr),'usable_above_reserve':23750000-len(cr),'candidate_pck_sha256':sha(cr),'baseline_pck_sha256':sha(br),'old_entries':len(b),'candidate_entries':len(c),'all_payload_md5_valid':True,'old_stable_payloads_pinned':len(b)-2,'changed':sorted(changed),'added':sorted(added),'unchanged_old_payloads':len(b)-len(changed),'exact_old_uids':len(bu),'added_uids':{p:cu[p] for p in set(cu)-set(bu)},'chapters_old':14,'chapters_new':15,'stages_old':86,'stages_new':90,'old_foes_dogs_gear_economy_exact':True,'new_raster_count':0,'raw_packs_unmodified':True}
receipt.write_text(json.dumps(data,indent=2)+'\n')
print('PASS exact C15 PCK budget and authored data',json.dumps(data))
