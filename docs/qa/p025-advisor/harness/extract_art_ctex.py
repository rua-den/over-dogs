import sys,pathlib,json,hashlib
# Reuse the read-only PCK4 parser without running its CLI.
def sha(s):return hashlib.sha256(s).hexdigest()
import struct
def parse(f):
 b=pathlib.Path(f).read_bytes()
 magic,fmt,maj,min,patch,flags,data,index=struct.unpack_from('<6I2Q',b)
 assert (magic,fmt,maj,min,patch,flags)==(0x43504447,4,4,8,0,2)
 cnt,=struct.unpack_from('<I',b,index);p=index+4;files={}
 for i in range(cnt):
  n,=struct.unpack_from('<I',b,p);p+=4;k=b[p:p+n].rstrip(b'\0').decode();p+=n
  o,s=struct.unpack_from('<QQ',b,p);p+=16;m=b[p:p+16];p+=16;f,=struct.unpack_from('<I',b,p);p+=4
  assert f==0 and k not in files and data+o+s<=index
  x=b[data+o:data+o+s];assert hashlib.md5(x).digest()==m;k=str(k)
  files[k]=x
 assert p==len(b) and len(files)==cnt
 return files,b
a,ar=parse(sys.argv[1]);b,br=parse(sys.argv[2])
root=pathlib.Path(sys.argv[3]);root.mkdir(parents=True,exist_ok=True)
old=set(k for k in a if k.endswith(".ctex"));new=set(k for k in b if k.endswith(".ctex"))
assert len(old)==297 and len(new)==298 and old<=new
newpath=next(iter(new-old))
stock=pathlib.Path(sys.argv[4]);stockraw=stock.read_bytes()
assert stock.name==pathlib.Path(newpath).name and sha(stockraw)=="2cbef5ce1c110a64cef4070c2347f740181902346c921c630a372e7a25925691"
assert len(stockraw)==99510
assert all(a[k]==b[k] for k in old)
a[newpath]=stockraw
assert len({pathlib.Path(k).name for k in new})==298
for typ,pk in [('base',a),('candidate',b)]:
 d=root/typ;d.mkdir(exist_ok=False)
 for k in sorted(new):
  assert k.startswith('.godot/imported/')
  (d/pathlib.Path(k).name).write_bytes(pk[k])
print(json.dumps({'baseline_sha':sha(ar),'candidate_sha':sha(br),'old_ctex_encoded_exact':len(old),'new_stock_sha':sha(stockraw),'new_candidate_sha':sha(b[newpath]),'new_stock_bytes':len(stockraw),'new_candidate_bytes':len(b[newpath]),'new_path':newpath},indent=2))
