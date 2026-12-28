import struct,pathlib,hashlib,json,sys
sha=lambda v:hashlib.sha256(v).hexdigest()
def parse(f):
 b=pathlib.Path(f).read_bytes()
 head=struct.unpack_from('<6I2Q',b);assert head[:6]==(0x43504447,4,4,8,0,2)
 data,index=head[6:];n,=struct.unpack_from('<I',b,index);p=index+4;rows={}
 for i in range(n):
  l,=struct.unpack_from('<I',b,p);p+=4
  k=b[p:p+l].rstrip(b'\0').decode();p+=l
  off,size=struct.unpack_from('<QQ',b,p);p+=16;md=b[p:p+16];p+=16
  f,=struct.unpack_from('<I',b,p);p+=4
  assert f==0 and k not in rows and data+off+size<=index
  payload=b[data+off:data+off+size];assert hashlib.md5(payload).digest()==md
  rows[k]=payload
 assert n==len(rows) and p==len(b)
 return b,rows
def uid(raw):
 n,=struct.unpack_from('<I',raw);p=4;m={}
 for _ in range(n):
  id,l=struct.unpack_from('<QI',raw,p);p+=12
  k=raw[p:p+l].decode();p+=l
  assert k.startswith('res://') and k not in m;m[k]=id
 assert len(m)==len(set(m.values()))==n and p==len(raw);return m

a,ao=parse(sys.argv[1]);b,bo=parse(sys.argv[2])
assert len(ao)==795 and len(bo)==795 and set(ao)==set(bo)
ct_old={k for k in ao if k.endswith('.ctex')}
assert len(ct_old)==298 and all(ao[k]==bo[k] for k in ct_old)
u='.godot/uid_cache.bin'
assert ao[u]==bo[u] and len(uid(ao[u]))==380
changed={k for k in ao if ao[k]!=bo[k]}
expected={'meta/player.gdc','ui/battle_screen.gdc','ui/i18n/catalog_yard.gdc','ui/main.gdc','ui/screens/team.gdc','project.binary'}
scene='.godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn'
assert changed==expected|{scene},(changed,expected)
# Source main.tscn is independently unchanged; the generated PackedScene
# has a nondeterministic four-byte field also observed across repeat/debug.
assert len(ao[scene])==len(bo[scene])==861
scene_diffs=[i for i,(a,b) in enumerate(zip(ao[scene],bo[scene])) if a!=b]
assert set(scene_diffs)<=set(range(685,689)),scene_diffs
assert len(b)<=23750000
out={'baseline_sha':sha(a),'candidate_sha':sha(b),'baseline_size':len(a),'candidate_size':len(b),'delta':len(b)-len(a),'softHeadroom':24000000-len(b),'protectedReserveAdditional':23750000-len(b),'entries_MD5_exact_integrity':len(bo),'changed':sorted(changed),'generatedMainSceneDifferentByteOffsets':scene_diffs,'encodedTexturesExact':len(ct_old),'unchanged_UID':len(uid(bo[u]))}
print(json.dumps(out,indent=2))
