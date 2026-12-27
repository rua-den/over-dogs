import zipfile,struct,hashlib,collections,os,io,sys
from PIL import Image
def pkg(z):
 p=zipfile.ZipFile(z).read("index.pck")
 magic,ver,_,_,_,flags,base,di=struct.unpack_from("<4s5IQQ",p)
 assert magic==b"GDPC" and ver==4 and flags==2
 n=struct.unpack_from("<I",p,di)[0];i=di+4;out={}
 for _ in range(n):
  k,=struct.unpack_from("<I",p,i); i+=4; name=p[i:i+k].rstrip(b'\0').decode();i+=k
  off,sz,md5,ff=struct.unpack_from("<QQ16sI",p,i);i+=36
  d=p[base+off:base+off+sz];assert len(d)==sz and hashlib.md5(d).digest()==md5 and name not in out
  out[name]=d
 return out
old=pkg(sys.argv[1]); new=pkg(sys.argv[2])
def decoded(data):
 assert data[:4]==b"GST2" and data[36:40]==b"\x02\0\0\0"
 count=struct.unpack_from("<I",data,44)[0]+1; i=52
 out=[]
 for j in range(count):
  size=struct.unpack_from("<I",data,i)[0]; i+=4; block=data[i:i+size];i+=size
  assert len(block)==size and block[:4]==b"RIFF" and block[8:12]==b"WEBP"
  assert struct.unpack_from("<I",block,4)[0]+8==size
  with Image.open(io.BytesIO(block)) as im:
   assert im.format=="WEBP"; im.load();rgba=im.convert("RGBA");out.append((rgba.size,hashlib.sha256(rgba.tobytes()).hexdigest()))
 assert i==len(data)
 return tuple(out)
textures=sorted(n for n in old if n.endswith(".ctex"))
missing=[n for n in textures if n not in new]
raw_same=0; replacements=0; mips=0; pixels=0; diffs=[]; ledger=hashlib.sha256()
for n in textures:
 if n in missing: continue
 a,b=old[n],new[n]
 if a==b: raw_same+=1;continue
 replacements+=1
 if a[:52]!=b[:52]:diffs.append([n,"header"]);continue
 aa=decoded(a);bb=decoded(b)
 if aa!=bb:diffs.append([n,"texels"])
 mips+=len(aa);pixels+=sum(x*y for (x,y),_ in aa)
 ledger.update((n+" "+str(aa)+"\n").encode())
print("OLD_TEXTURES",len(textures),"missing",missing,"unchanged_bytes",raw_same,"lossless_reencodes",replacements,"changed_mips_compared",mips,"decoded_RGBA_pixels",pixels,"diffs",diffs,"ledger_sha256",ledger.hexdigest())
assert not missing and not diffs and raw_same+replacements==len(textures)
