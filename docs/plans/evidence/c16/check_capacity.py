"""Read-only Godot4.8 PCK payload inventory. No compression or product edits."""
import hashlib, struct, pathlib, sys, collections, json, re
p=pathlib.Path(sys.argv[1]); raw=p.read_bytes()
sha=lambda v:hashlib.sha256(v).hexdigest()
magic,fmt,major,minor,patch,flags,data,index=struct.unpack_from('<6I2Q',raw)
assert (magic,fmt,major,minor,patch,flags)==(0x43504447,4,4,8,0,2)
count,=struct.unpack_from('<I',raw,index);pos=index+4;entries={}
for _ in range(count):
 n,=struct.unpack_from('<I',raw,pos);pos+=4;name=raw[pos:pos+n].rstrip(b'\0').decode();pos+=n
 offset,size=struct.unpack_from('<2Q',raw,pos);pos+=16;md=raw[pos:pos+16];pos+=16;f,=struct.unpack_from('<I',raw,pos);pos+=4
 assert f==0 and name not in entries and data+offset+size<=index
 payload=raw[data+offset:data+offset+size]
 assert hashlib.md5(payload).digest()==md,name
 entries[name]=payload
assert count==len(entries) and pos==len(raw)
groups=collections.defaultdict(list)
for k,v in entries.items():groups[sha(v)].append((k,len(v)))
dup=[{"paths":[k for k,_ in g],"bytes_each":g[0][1],"theoretical_duplicate_bytes":g[0][1]*(len(g)-1)} for g in groups.values() if len(g)>1]
not_exported={}
for id in ["co-vang","cardigan","chihuahua","schnauzer","na"]:
 # SpriteDb uses exact id + _idle/_run etc. Search actual payload path names.
 m=[k for k in entries if re.search(r'(?:/|^)'+re.escape(id)+r'(?:[_\.-]|$)',k)]
 not_exported[id]={"paths":m,"payload_bytes":sum(len(entries[k]) for k in m)}
tex=[v for k,v in entries.items() if k.endswith(".ctex")]
out={"source":"actual official patch022 live PCK exact bytes, not new export","pck_sha256":sha(raw),"size_bytes":len(raw),"paths":len(entries),"ctex_count":len(tex),"ctex_bytes":sum(map(len,tex)),"payload_bytes":sum(map(len,entries.values())),"cap":24000000,"reserve":250000,"available_above_reserve":24000000-250000-len(raw),"duplicate_groups":dup,"duplicate_payload_bytes_sum":sum(x["theoretical_duplicate_bytes"] for x in dup),"dormant_catalog_exact_paths":not_exported,"largest_payloads":[{"path":k,"bytes":len(v)} for k,v in sorted(entries.items(),key=lambda p:len(p[1]),reverse=True)[:12]]}
print(json.dumps(out,ensure_ascii=False,indent=2))
