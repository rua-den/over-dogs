import pathlib,hashlib,struct,json,sys
sha=lambda x:hashlib.sha256(x).hexdigest()
def read(f):
 b=pathlib.Path(f).read_bytes()
 magic,fmt,maj,min,patch,flags,data,index=struct.unpack_from('<6I2Q',b)
 assert (magic,fmt,maj,min,patch,flags)==(0x43504447,4,4,8,0,2)
 count,=struct.unpack_from('<I',b,index); pos=index+4; files={}
 for i in range(count):
  n,=struct.unpack_from('<I',b,pos);pos+=4
  key=b[pos:pos+n].rstrip(b'\0').decode();pos+=n
  off,sz=struct.unpack_from('<QQ',b,pos);pos+=16;md5=b[pos:pos+16];pos+=16
  flags,=struct.unpack_from('<I',b,pos);pos+=4
  assert flags==0 and key not in files and data+off+sz<=index
  payload=b[data+off:data+off+sz]
  assert hashlib.md5(payload).digest()==md5
  files[key]=payload
 assert len(files)==count and pos==len(b)
 return b,files
a,aa=read(sys.argv[1]);b,bb=read(sys.argv[2])
res={"baseline":{"sha":sha(a),"bytes":len(a),"entries":len(aa)},"candidate":{"sha":sha(b),"bytes":len(b),"entries":len(bb)},"unchanged":sum(aa[k]==v for k,v in bb.items() if k in aa),"changed":[{"path":k,"old":len(aa[k]),"new":len(bb[k]),"old_sha":sha(aa[k]),"new_sha":sha(bb[k])} for k in sorted(aa.keys() & bb.keys()) if aa[k]!=bb[k]],"added":sorted(bb.keys()-aa.keys()),"deleted":sorted(aa.keys()-bb.keys())}
print(json.dumps(res,indent=2))
