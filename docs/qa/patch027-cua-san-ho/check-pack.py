"""Strict selective Web art027 actual package scope; native visual/decoded fixture separate."""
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
br,b=parse(root/'baseline/index.pck')
assert len(b)==795 and len(br)==23224164
scene='.godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn'; uid='.godot/uid_cache.bin'
canon=lambda x:sha(json.dumps(x,separators=(',',':'),sort_keys=True).encode())
stable=lambda e:{n:sha(e[n]) for n in sorted(e) if n not in {scene,uid}}
assert canon(stable(b))=='c6d45cc1a418015ebd29dcec734c7d9715234f52b419cce693ed0a27987ac5dc'
assert canon(uid_cache(b[uid]))=='75991229e7c8ece8ec99193399a31883451703ccafe1aa81b43252cb171dc408'
assert sha(b[scene][:685]+b[scene][689:])=='f755546cf810f8b5011ec97ff71b125c31203e50cbe22e8b2099c28c9ae4d984'
assert sum(k.endswith('.ctex') for k in b)==298
bu=uid_cache(b[uid]);assert len(bu)==380
assert sha(b['data/campaign.json'])=='baf6d8a1659c035d1ff9621ca748a1a94d4e3015fda0677dcdd4fbb42518445e'
old_v=b'28.12.2026-patch026';new_v=scope['version'].encode()
asset='assets/sprites/cua-san-ho_idle.png';ctex=scope['ctex_path']
assert ctex.startswith('.godot/imported/cua-san-ho_idle.png-') and ctex.endswith('.ctex')
new_paths={ctex,asset+'.import'}
required={'data/foes.json','assets/sprites/idle-catalog.json','ui/screens/foe_preview.gdc','project.binary'}
records={};first=None
for variant in ['candidate','candidate-repeat','candidate-debug']:
    cr,c=parse(root/variant/'index.pck')
    assert set(b)<=set(c) and set(c)-set(b)==new_paths
    assert len(c)==797
    cu=uid_cache(c[uid]);assert len(cu)==381 and set(cu)-set(bu)=={'res://'+asset}
    assert all(cu[k]==v for k,v in bu.items())
    assert cu['res://'+asset]==int(scope['new_uid'])
    assert len(c[scene])==861 and b[scene][:685]+b[scene][689:]==c[scene][:685]+c[scene][689:]
    assert b[scene].find(b'node_ids\0')==c[scene].find(b'node_ids\0')==668
    assert struct.unpack_from('<II',b[scene],677)==struct.unpack_from('<II',c[scene],677)==(32,1)
    changed={n for n in b if b[n]!=c[n]}
    assert required<=changed<=required|{scene,uid}
    assert all(b[n]==c[n] for n in b if n.endswith('.ctex'))
    expect=json.loads(b['data/foes.json'])
    rows=[r for r in expect['foes'] if r['id']=='cua-san-ho'];assert len(rows)==1 and rows[0]['art']=='kiln-crab'
    rows[0]['art']='cua-san-ho';rows[0]['art_note']=scope['art_note']
    assert expect==json.loads(c['data/foes.json'])
    expect=json.loads(b['assets/sprites/idle-catalog.json'])
    assert 'cua-san-ho' not in expect['foes']
    expect['foes']['cua-san-ho']={'file':'res://'+asset,'cell':128,'pivot':[64,119],'ms':[480,420]}
    assert expect==json.loads(c['assets/sprites/idle-catalog.json'])
    assert b['project.binary'].count(old_v)==1 and b['project.binary'].replace(old_v,new_v)==c['project.binary']
    assert ('path="res://'+ctex+'"').encode() in c[asset+'.import']
    assert ('uid="'+scope['new_uid_text']+'"').encode() in c[asset+'.import']
    assert len(c[ctex])==scope['ctex_bytes'] and sha(c[ctex])==scope['ctex_sha256']
    delta=len(cr)-len(br);assert 0<delta<=150000 and 24000000-len(cr)>=250000 and len(cr)==scope['dry_pck_size']
    if first is None:first=stable(c);first_size=len(cr)
    else:assert stable(c)==first and len(cr)==first_size
    records[variant]={'pck_sha256':sha(cr),'size':len(cr),'delta':delta,'headroom':24000000-len(cr),'usable_above_reserve':23750000-len(cr),'all_paths':len(c),'all_md5_valid':True,'old_exact_uids':len(bu),'new_uid':str(cu['res://'+asset]),'old_ctex_encoded_exact':298,'changed':sorted(changed),'added':sorted(new_paths),'stable_payload_digest':canon(stable(c))}
data={'scope':scope,'published026':{'sha256':'f86b430230160ea6c91224cd6af19f00293220384e56caf387548dd1eeedeee3','size':len(br),'reexport_sha256':sha(br)},'old_all_ctex_encoded_exact':True,'old_foes_except_selected_art_note_exact':True,'old_catalog_except_one_entry_exact':True,'all_candidate_stable_payloads_repeated':True,'records':records}
receipt.write_text(json.dumps(data,indent=2)+'\n')
print('PASS exact selective Cua San Ho PCK scope and old encoded textures',json.dumps(data))
