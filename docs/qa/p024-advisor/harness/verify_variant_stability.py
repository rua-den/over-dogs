import pathlib,struct,hashlib,json,sys
def parse(f):
 b=pathlib.Path(f).read_bytes()
 assert struct.unpack_from('<6I',b)==(0x43504447,4,4,8,0,2)
 data,index=struct.unpack_from('<QQ',b,24)
 n,=struct.unpack_from('<I',b,index);p=index+4;m={}
 for _ in range(n):
  l,=struct.unpack_from('<I',b,p);p+=4;k=b[p:p+l].rstrip(b'\0').decode();p+=l
  off,s=struct.unpack_from('<QQ',b,p);p+=16;md=b[p:p+16];p+=16;flags,=struct.unpack_from('<I',b,p);p+=4
  payload=b[off+data:off+data+s];assert flags==0 and hashlib.md5(payload).digest()==md and k not in m
  m[k]=payload
 assert p==len(b) and n==len(m);return b,m
def uid(s):
 n,=struct.unpack_from('<I',s);p=4;r={}
 for _ in range(n):
  k,l=struct.unpack_from('<QI',s,p);p+=12
  path=s[p:p+l].decode();p+=l
  assert path not in r;r[path]=k
 assert n==len(r)==len(set(r.values())) and p==len(s)
 return r
base_raw,base=parse(sys.argv[1])
gen={'.godot/uid_cache.bin',next(k for k in base if k.endswith('-main.scn'))}
scene=next(k for k in gen if k.endswith('main.scn'));u='.godot/uid_cache.bin'
out={"reference":{"path":pathlib.Path(sys.argv[1]).name,"size":len(base_raw),"sha":hashlib.sha256(base_raw).hexdigest()},"variants":[]}
for f in sys.argv[2:]:
 raw,v=parse(f)
 assert set(v)==set(base)
 assert len(raw)==len(base_raw) and len(v)==791
 changed={k for k in base if base[k]!=v[k]}
 assert changed<=gen and uid(base[u])==uid(v[u]) and len(uid(v[u]))==378
 offs=[i for i,(x,y) in enumerate(zip(base[scene],v[scene])) if x!=y]
 assert len(base[scene])==len(v[scene]) and set(offs)<=set(range(685,689))
 out["variants"].append({"file":str(pathlib.Path(f).parent.name),"size":len(raw),"sha":hashlib.sha256(raw).hexdigest(),"stable_payloads_exact":len(base)-len(gen),"uid_matches":len(uid(v[u])),"generated_changed":sorted(changed),"scene_offsets":offs})
print(json.dumps(out,indent=2))
