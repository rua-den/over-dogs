import json,sys,hashlib,struct,pathlib
import packed_diff as p
old,oo=p.read(sys.argv[1]);new,nn=p.read(sys.argv[2])
def uid(raw):
    count,=struct.unpack_from('<I',raw);pos=4;rows={}
    for _ in range(count):
        i,n=struct.unpack_from('<QI',raw,pos);pos+=12
        name=raw[pos:pos+n].decode();pos+=n
        assert name.startswith("res://") and name not in rows
        rows[name]=i
    assert pos==len(raw) and count==len(rows)==len(set(rows.values()))
    return rows
scene=next(k for k in oo if k.endswith('-main.scn'))
offsets=[i for i,(a,b) in enumerate(zip(oo[scene],nn[scene])) if a!=b]
assert all(685<=i<689 for i in offsets)
assert len(oo[scene])==len(nn[scene])
assert uid(oo[".godot/uid_cache.bin"])==uid(nn[".godot/uid_cache.bin"])
assert nn["project.binary"]==oo["project.binary"].replace(b"28.12.2026-patch022",b"28.12.2026-patch023")
assert all(oo[k]==nn[k] for k in oo if k.startswith(("battle/","meta/","data/","assets/",".godot/imported/")))
print(json.dumps({"scene_only_serialization_byte_offsets":offsets,"uid_mappings_exact":len(uid(nn[".godot/uid_cache.bin"])),"project_binary_version_only":True,"all_core_data_assets_imports_exact":True}, indent=2))
