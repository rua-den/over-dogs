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
a,ao=parse(sys.argv[1]);b,bo=parse(sys.argv[2]);ma=json.load(open(sys.argv[3]));mb=json.load(open(sys.argv[4]))
assert len(ao)==791 and len(bo)==793
assert set(ao)<=set(bo)
ct_old={k for k in ao if k.endswith(".ctex")};ct_new={k for k in bo if k.endswith(".ctex")}
assert len(ct_old)==297 and len(ct_new)==298 and ct_old<=ct_new
assert all(ao[k]==bo[k] for k in ct_old),"old encoded textures not exact"
newct=next(iter(ct_new-ct_old));newmeta='assets/sprites/cua-dong_idle.png.import'
assert set(bo)-set(ao)=={newct,newmeta}
assert newct.startswith('.godot/imported/cua-dong_idle.png-') and newct.endswith('.ctex')
assert f'res://{newct}'.encode() in bo[newmeta]
u='.godot/uid_cache.bin';old_uid,new_uid=uid(ao[u]),uid(bo[u])
assert len(old_uid)==378 and len(new_uid)==379 and all(new_uid[k]==v for k,v in old_uid.items())
assert set(new_uid)-set(old_uid)=={'res://assets/sprites/cua-dong_idle.png'}
scene=next(k for k in ao if k.endswith('-main.scn'))
off=[i for i,(x,y) in enumerate(zip(ao[scene],bo[scene])) if x!=y]
assert len(ao[scene])==len(bo[scene]) and set(off)<=set(range(685,689))
assert bo['project.binary']==ao['project.binary'].replace(b'28.12.2026-patch024',b'28.12.2026-patch025')
changed={k for k in ao if ao[k]!=bo[k]}
expect={'project.binary','ui/screens/foe_preview.gdc','data/foes.json','assets/sprites/idle-catalog.json',u,scene}
assert changed<=expect and {'project.binary','ui/screens/foe_preview.gdc','data/foes.json','assets/sprites/idle-catalog.json',u}<=changed
# Exact data semantic diff.
f1,f2=[json.loads(x['data/foes.json']) for x in (ao,bo)]
assert f1.keys()==f2.keys() and len(f1['foes'])==len(f2['foes'])
for i,j in zip(f1['foes'],f2['foes']):
 if i['id']=='cua-dong':
  assert i['art']=='kiln-crab' and j['art']=='cua-dong'
  assert {k:v for k,v in i.items() if k not in ('art','art_note')}=={k:v for k,v in j.items() if k not in ('art','art_note')}
 else:assert i==j
for k in f1:
 if k!='foes':assert f1[k]==f2[k]
c1,c2=[json.loads(x['assets/sprites/idle-catalog.json']) for x in (ao,bo)]
assert set(c2)==set(c1) and set(c2['foes'])-set(c1['foes'])=={'cua-dong'}
assert all(c2['foes'][k]==v for k,v in c1['foes'].items())
assert all(c2[k]==v for k,v in c1.items() if k!='foes')
# Manifest exact old membership, old rows unchanged, only selected new source.
r1={r['source']:r for r in ma['rows']};r2={r['source']:r for r in mb['rows']}
assert len(r1)==299 and len(r2)==300 and all(r2[k]==v for k,v in r1.items())
assert set(r2)-set(r1)=={'res://assets/sprites/cua-dong_idle.png'}
assert r2['res://assets/sprites/cua-dong_idle.png']=={'source':'res://assets/sprites/cua-dong_idle.png','path':newct,'mode':0,'selected':True,'exported':True}
assert sum(r['mode']==1 for r in r2.values())==19 and sum(r['selected'] for r in r2.values())==279 and sum(r['exported'] for r in r2.values())==298
assert all(mb[k]==v for k,v in ma.items() if k!='rows')
new_delta=len(b)-len(a)
assert 0<new_delta<=150000 and len(b)<=23700000 # 250k reserve plus separate <=50k C16 envelope
out={'baseline_sha':sha(a),'candidate_sha':sha(b),'baseline_size':len(a),'candidate_size':len(b),'art_net_delta':new_delta,'old_encoded_CTEX_exact':len(ct_old),'old_UID_pairs_exact':len(old_uid),'new_UID_count':len(new_uid),'new_native_ctex':{'path':newct,'size':len(bo[newct]),'sha':sha(bo[newct])},'new_meta':newmeta,'added':sorted(set(bo)-set(ao)),'changed_old_payloads':sorted(changed),'nonart_foe_data_exact':True,'old_catalog_exact':True,'old_manifest_rows_exact':len(r1),'new_selected_lossless':279,'encoded_lossy_unchanged':19,'room_above_250k':24000000-250000-len(b),'room_after_c16_50k_reservation':24000000-250000-50000-len(b)}
print(json.dumps(out,indent=2))
