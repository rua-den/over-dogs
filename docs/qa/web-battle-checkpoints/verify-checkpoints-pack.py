"""Validate the two actual official Web exports; no output pack bytes modified."""
import hashlib
import json
from pathlib import Path
import struct
import sys

root, receipt_path = map(Path, sys.argv[1:3])
debug_only = len(sys.argv)>3 and sys.argv[3]=="--debug"
def sha(raw): return hashlib.sha256(raw).hexdigest()
def parse(p, expected_count=768):
    raw = p.read_bytes()
    magic, fmt, major, minor, patch, flags, data_base, idx = struct.unpack_from('<6I2Q', raw)
    assert (magic, fmt, major, minor, patch, flags) == (0x43504447, 4, 4, 8, 0, 2)
    count, = struct.unpack_from('<I', raw, idx)
    pos, entries = idx+4, {}
    for _ in range(count):
        n, = struct.unpack_from('<I', raw, pos); pos+=4
        name=raw[pos:pos+n].rstrip(b'\0').decode(); pos+=n
        off,size=struct.unpack_from('<2Q',raw,pos); pos+=16
        md5=raw[pos:pos+16];pos+=16
        fileflags,=struct.unpack_from('<I',raw,pos);pos+=4
        assert fileflags==0 and name not in entries and data_base+off+size<=idx
        payload=raw[data_base+off:data_base+off+size]
        assert hashlib.md5(payload).digest()==md5,name
        entries[name]=payload
    assert pos==len(raw) and count==len(entries)
    if expected_count is not None: assert count==expected_count
    assert not any(n.startswith(('tests/','tools/')) for n in entries)
    return raw,entries
def uid_cache(raw):
    count,=struct.unpack_from('<I',raw);pos=4;rows={}
    for _ in range(count):
        uid,n=struct.unpack_from('<QI',raw,pos);pos+=12
        name=raw[pos:pos+n].decode();pos+=n
        assert name.startswith('res://') and name not in rows
        rows[name]=uid
    assert count==len(rows)==len(set(rows.values()))==367 and pos==len(raw)
    return rows

if debug_only:
    raw, entries = parse(root/'trace-debug-staging/index.pck', None)
    report={'debug_pck_sha256':sha(raw),'debug_size':len(raw),'entries_all_md5_valid':len(entries),
            'debug_only_not_production':True,'actual_payload_hashes':{n:sha(v) for n,v in entries.items()}}
    receipt_path.write_text(json.dumps(report,indent=2)+'\n')
    print('PASS actual debug PCK entry integrity',len(entries),sha(raw),len(raw))
    sys.exit(0)
br,b=parse(root/'baseline/index.pck')
cr,c=parse(root/'trace-release/index.pck')
assert set(b)==set(c)
# Independently published patch015 compiled payload fingerprints from original
# release PCK 64c3747abcc5d12f37beb5a4014b20093aaba5f421a73412666b392407a9999b.
published={
    'ui/board.gdc':'3889cf69f27931395019caa506ce02b690c203dbaf9bb7a5d6d60b336e019d55',
    'ui/battle_screen.gdc':'c2b4b621071b13f605d252786cb16aa8e56ae3d64e96977d1869e8c4be553a86',
    'ui/main.gdc':'254fdc640c336150ee62b2dca02c59b15ae53c6315ebf5858687679c96501ff6',
    'ui/screens/map.gdc':'3e0605666903490284f94861e9b8c8b05d3de62d84318799fec324e9e22bf268',
    'ui/ui_theme.gdc':'df02ec496fa3eab49ec67ba6b6a7956db058f850ef1457b5df34e42f96f4675c',
}
for n,want in published.items():
    assert sha(b[n])==want,(n,sha(b[n]),want)
    if n not in ('ui/board.gdc','ui/battle_screen.gdc','ui/main.gdc'): assert c[n]==b[n],n
assert all(c[n]!=b[n] for n in ('ui/board.gdc','ui/battle_screen.gdc','ui/main.gdc'))
diff={n for n in b if b[n]!=c[n]}
scene=next(n for n in b if n.endswith('-main.scn'))
allowed={'ui/board.gdc','ui/battle_screen.gdc','ui/main.gdc',scene,'.godot/uid_cache.bin'}
assert {'ui/board.gdc','ui/battle_screen.gdc','ui/main.gdc'}<=diff<=allowed, diff
# Only already-established engine-generated unreferenced single editor node
# ID, exactly bytes685..688 in the unchanged scene; no blanket exemptions.
assert len(b[scene])==len(c[scene])==861
assert b[scene][:685]+b[scene][689:]==c[scene][:685]+c[scene][689:]
assert b[scene].find(b'node_ids\0')==c[scene].find(b'node_ids\0')==668
a_type,a_len,a_id=struct.unpack_from('<III',b[scene],677)
c_type,c_len,c_id=struct.unpack_from('<III',c[scene],677)
assert (a_type,a_len,c_type,c_len)==(32,1,32,1)
bu=uid_cache(b['.godot/uid_cache.bin']);cu=uid_cache(c['.godot/uid_cache.bin'])
assert bu==cu
version_diff='project.binary' in diff
if version_diff:
    # exact release-only version bump; preview remains patch015.
    assert b['project.binary'].replace(b'26.12.2026-patch015',b'26.12.2026-patch016')==c['project.binary']
assert len(cr)<=24_000_000
dr,d=parse(root/'trace-direct/index.pck')
assert set(b)==set(d)
ddiff={n for n in b if b[n]!=d[n]}
assert {'ui/board.gdc','ui/battle_screen.gdc','ui/main.gdc'}<=ddiff<=allowed,ddiff
assert c['ui/main.gdc']==d['ui/main.gdc']
assert c['ui/board.gdc']!=d['ui/board.gdc'] and c['ui/battle_screen.gdc']!=d['ui/battle_screen.gdc']
assert len(d[scene])==861 and d[scene][:685]+d[scene][689:]==b[scene][:685]+b[scene][689:]
d_type,d_len,d_id=struct.unpack_from('<III',d[scene],677)
assert (d_type,d_len)==(32,1) and bu==uid_cache(d['.godot/uid_cache.bin'])
assert len(dr)<=24_000_000
receipt={
    'baseline_pck_sha256':sha(br),'candidate_pck_sha256':sha(cr),
    'direct_trace_pck_sha256':sha(dr),'direct_trace_size':len(dr),'direct_trace_entries_all_md5_valid':len(d),
    'direct_trace_changed_payloads':sorted(ddiff),'direct_trace_compiled':{n:sha(d[n]) for n in ('ui/main.gdc','ui/board.gdc','ui/battle_screen.gdc')},'direct_trace_same_main_as_original_trace':True,'direct_scene_generated_node_id':d_id,
    'baseline_size':len(br),'candidate_size':len(cr),
    'baseline_published_compiled_payloads_match':published,
    'candidate_changed_board_sha256':sha(c['ui/board.gdc']),
    'candidate_changed_battle_screen_sha256':sha(c['ui/battle_screen.gdc']),
    'candidate_changed_main_sha256':sha(c['ui/main.gdc']),
    'baseline_entries_all_md5_valid':len(b),'candidate_entries_all_md5_valid':len(c),
    'added':[],'removed':[],'changed_payloads':sorted(diff),
    'unchanged_payloads':len(b)-len(diff),'scene_single_generated_node_id':[a_id,c_id],
    'uid_complete_mapping_pairs_equal':367,'uid_order_changes':sum(x!=y for x,y in zip(bu.items(),cu.items())),
    'version_only_project_change':version_diff,'raw_packs_not_modified':True,
}
assert sha((root/'baseline/index.pck').read_bytes())==receipt['baseline_pck_sha256']
assert sha((root/'trace-release/index.pck').read_bytes())==receipt['candidate_pck_sha256']
assert sha((root/'trace-direct/index.pck').read_bytes())==receipt['direct_trace_pck_sha256']
receipt_path.write_text(json.dumps(receipt,indent=2)+'\n')
print('PASS genuine PCK A/B static',json.dumps(receipt))
