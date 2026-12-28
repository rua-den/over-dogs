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
paths=set(x for x in a if x.endswith('.ctex'));assert paths==set(x for x in b if x.endswith('.ctex')) and len(paths)==297
assert len({pathlib.Path(k).name for k in paths})==297
for typ,pk in [('base',a),('candidate',b)]:
 d=root/typ;d.mkdir(exist_ok=False)
 for k in sorted(paths):
  assert k.startswith('.godot/imported/')
  (d/pathlib.Path(k).name).write_bytes(pk[k])
res={'base':{'size':len(ar),'sha':sha(ar),'entries':len(a)},'candidate':{'size':len(br),'sha':sha(br),'entries':len(b)},'changed_ctex':[{'path':k,'baseline_sha':sha(a[k]),'candidate_sha':sha(b[k]),'old_bytes':len(a[k]),'new_bytes':len(b[k])} for k in sorted(paths) if a[k]!=b[k]],'changed_nontexture':[k for k in sorted(a.keys()&b.keys()-paths) if a[k]!=b[k]],'added':sorted(b.keys()-a.keys()),'deleted':sorted(a.keys()-b.keys())}
print(json.dumps(res,indent=2))
