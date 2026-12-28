import struct,pathlib,hashlib,json,sys
sha=lambda v:hashlib.sha256(v).hexdigest()
def parse(f):
 b=pathlib.Path(f).read_bytes()
 head=struct.unpack_from('<6I2Q',b)
 assert head[:6]==(0x43504447,4,4,8,0,2),head
 data,index=head[6:]
 n,=struct.unpack_from('<I',b,index); p=index+4; rows={}
 for i in range(n):
  l,=struct.unpack_from('<I',b,p);p+=4
  k=b[p:p+l].rstrip(b'\0').decode();p+=l
  off,size=struct.unpack_from('<QQ',b,p); p+=16; md=b[p:p+16];p+=16
  f,=struct.unpack_from('<I',b,p);p+=4
  assert f==0 and k not in rows and data+off+size<=index
  payload=b[data+off:data+off+size];assert hashlib.md5(payload).digest()==md
  rows[k]=payload
 assert n==len(rows) and p==len(b)
 return b,rows
def uid(raw):
 n,=struct.unpack_from('<I',raw);p=4;m={}
 for i in range(n):
  id,l=struct.unpack_from('<QI',raw,p);p+=12
  k=raw[p:p+l].decode();p+=l
  assert k.startswith('res://') and k not in m
  m[k]=id
 assert n==len(set(m.values()))==len(m) and p==len(raw);return m
base,a=parse(sys.argv[1]);cand,b=parse(sys.argv[2]);manifest=json.loads(pathlib.Path(sys.argv[3]).read_text());rows=manifest['rows']
assert len(a)==len(b)==791 and set(a)==set(b)
ct={r['path']:r for r in rows if r['exported']};assert len(ct)==297 and set(ct)=={k for k in a if k.endswith('.ctex')}
lossy={k for k,r in ct.items() if r['mode']==1};lossless={k for k,r in ct.items() if r['selected']};assert len(lossy)==19 and len(lossless)==278 and len(lossy|lossless)==297
changes={k for k in a if a[k]!=b[k]}
assert changes&set(ct)<=lossless and len(changes&lossless)>0
assert all(a[k]==b[k] for k in lossy)
scene=next(k for k in a if k.endswith('-main.scn'))
u='.godot/uid_cache.bin';assert uid(a[u])==uid(b[u])
assert len(uid(a[u]))==378
off=[i for i,(x,y) in enumerate(zip(a[scene],b[scene])) if x!=y]
assert set(off)<=set(range(685,689)) and len(a[scene])==len(b[scene])
assert b['project.binary']==a['project.binary'].replace(b'28.12.2026-patch023',b'28.12.2026-patch024')
assert changes-set(ct)<={scene,u,'project.binary'}
assert all(k not in b for k in ('addons/overdogs_release_lossless/plugin.gd','addons/overdogs_release_lossless/plugin.gdc'))
assert not any(k.startswith(('addons/','tests/','tools/')) for k in b)
assert len(cand)<len(base) and len(cand)<=23_750_000
out={'baseline_sha':sha(base),'candidate_sha':sha(cand),'baseline_size':len(base),'candidate_size':len(cand),'net_saved':len(base)-len(cand),'entries_md5_valid':len(a),'lossy_encoded_exact':len(lossy),'lossless_allowed':len(lossless),'changed_lossless_ctex':len(changes&lossless),'all_ctex_original_set':len(ct),'semantic_uid_pairs_exact':len(uid(a[u])),'generated_scene_only_offsets':off,'nontexture_changed':sorted(changes-set(ct)),'unchanged_payloads':len(a)-len(changes),'project_binary_version_only':True,'new_addons_tests_tools':False,'room_above_250k':24_000_000-250_000-len(cand)}
print(json.dumps(out,indent=2))
