#!/usr/bin/env python3
"""Independent qualification of actual stock Godot PCK output; never repacks or rewrites."""
import hashlib,json,pathlib,re,struct,sys,zipfile
BASE_SHA="51c2d6aa7a3eff7f155e234f75c669a328e03ead767b02887bf1ebca11cdf10d"
BASE_SIZE=23665240
UID=".godot/uid_cache.bin"
SCENE=".godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn"
PROJECT="project.binary"
def sha(data): return hashlib.sha256(data).hexdigest()
def load_pck(file):
    fp=pathlib.Path(file)
    if fp.suffix==".zip":
        with zipfile.ZipFile(fp) as z: raw=z.read("index.pck")
    else: raw=fp.read_bytes()
    magic,fmt,major,minor,patch,flags,start,table=struct.unpack_from("<6I2Q",raw)
    assert (magic,fmt,major,minor,patch,flags)==(0x43504447,4,4,8,0,2)
    assert 112<=start<table<len(raw)
    count=struct.unpack_from("<I",raw,table)[0]; cursor=table+4; result={}
    for i in range(count):
        ln=struct.unpack_from("<I",raw,cursor)[0];cursor+=4
        assert ln>0 and ln%4==0
        n=raw[cursor:cursor+ln].rstrip(b"\0").decode();cursor+=ln
        assert n and not n.startswith(("/", "tests/","tools/","addons/")) and ".." not in pathlib.PurePosixPath(n).parts and n not in result
        pos,sz=struct.unpack_from("<QQ",raw,cursor);cursor+=16
        digest=raw[cursor:cursor+16];cursor+=16
        entryflags=struct.unpack_from("<I",raw,cursor)[0];cursor+=4
        assert entryflags==0 and start+pos+sz<=table
        data=raw[start+pos:start+pos+sz]
        assert hashlib.md5(data).digest()==digest, n
        result[n]=data
    assert count==791==len(result) and cursor==len(raw)
    return raw,result
def uids(raw):
    count=struct.unpack_from("<I",raw)[0];pos=4;result={}
    for i in range(count):
        uid,n=struct.unpack_from("<QI",raw,pos);pos+=12
        path=raw[pos:pos+n].decode();pos+=n
        assert path.startswith("res://") and path not in result
        result[path]=uid
    assert count==len(result)==len(set(result.values()))==378 and pos==len(raw)
    return result
def import_modes(game,ctex):
    found={}
    for f in pathlib.Path(game).rglob("*.import"):
        if ".godot" in f.relative_to(game).parts: continue
        txt=f.read_text()
        m=re.search(r'^path="res://([^"]+\.ctex)"$',txt,re.M)
        if not m or m[1] not in ctex: continue
        mode=re.search(r'^compress/mode=(\d+)$',txt,re.M);assert mode and mode[1] in ("0","1")
        n=m[1]
        assert n not in found,n
        source=f.relative_to(game).as_posix().removesuffix(".import")
        found[n]={"mode":int(mode[1]),"source":source,"import_meta_sha":sha(f.read_bytes()),"source_sha":sha((pathlib.Path(game)/source).read_bytes())}
    assert set(found)==set(ctex)
    assert sum(v["mode"]==0 for v in found.values())==278
    assert sum(v["mode"]==1 for v in found.values())==19
    return found
def scene_only(a,b):
    assert len(a)==len(b)
    positions=[i for i,(x,y) in enumerate(zip(a,b)) if x!=y]
    assert all(685<=p<=689 for p in positions),positions[:100]
    return positions
def main():
    base_path,game,out,*candidates=sys.argv[1:]
    assert len(candidates)>=2
    out=pathlib.Path(out);out.mkdir(parents=True,exist_ok=True)
    base_raw,base=load_pck(base_path)
    assert len(base_raw)==BASE_SIZE and sha(base_raw)==BASE_SHA
    ctex={p for p in base if p.endswith(".ctex")}
    assert len(ctex)==297 and len({pathlib.PurePosixPath(p).name for p in ctex})==297
    modes=import_modes(game,ctex)
    base_uids=uids(base[UID]); out_rows=[];packs=[]
    (out/"decode").mkdir(exist_ok=True)
    names=["base"]+[f"candidate-{i+1}" for i in range(len(candidates))]
    allpacks=[base]
    for i,file in enumerate(candidates):
        raw,ep=load_pck(file);packs.append(ep);allpacks.append(ep)
        assert set(ep)==set(base) and uids(ep[UID])==base_uids
        diffs={p for p in ep if ep[p]!=base[p]};non=diffs-ctex
        assert non<={UID,SCENE,PROJECT} and PROJECT in non
        scene_positions=scene_only(base[SCENE],ep[SCENE])
        changed=diffs&ctex
        assert changed and all(modes[p]["mode"]==0 for p in changed)
        assert all(base[p]==ep[p] for p,x in modes.items() if x["mode"]==1)
        savings=BASE_SIZE-len(raw)
        assert savings>=400000 and 24000000-len(raw)>=250000
        out_rows.append({"index":i+1,"input_file":pathlib.Path(file).name,"pck_bytes":len(raw),"sha256":sha(raw),"path_count":len(ep),"uids_equal":len(base_uids),"changed_lossless":len(changed),"lossy_encoded_exact":19,"changed_non_ctex":sorted(non),"generated_scene_byte_positions":scene_positions,"savings":savings,"headroom":24000000-len(raw)})
    stable=0
    first=packs[0]
    for other in packs[1:]:
        assert set(first)==set(other) and uids(first[UID])==uids(other[UID])
        scene_only(first[SCENE],other[SCENE])
        assert all(first[p]==other[p] for p in first if p not in (UID,SCENE))
    stable=len(first)-2
    for name,ep in zip(names,allpacks):
        dir=out/"decode"/name; dir.mkdir(exist_ok=True)
        for p in sorted(ctex):
            dest=dir/pathlib.PurePosixPath(p).name;dest.write_bytes(ep[p]);assert sha(dest.read_bytes())==sha(ep[p])
    records=[]
    for p in sorted(ctex):
        rec={"path":p,**modes[p]}
        for name,ep in zip(names,allpacks): rec[name]={"size":len(ep[p]),"encoded_sha":sha(ep[p])}
        records.append(rec)
    (out/"encoded-receipt.json").write_text(json.dumps({"baseline":{"size":len(base_raw),"sha256":sha(base_raw)},"candidates":out_rows,"all_paths":791,"all_uid":378,"stable_payloads":stable,"textures":records,"encoded_lossy_exact":19},indent=2)+"\n")
    print("INDEPENDENT_STATIC_GO entries791 uid378 textures297 mode0=278 mode1=19 encoded_lossy_exact19 stable_payloads",stable)
    print(json.dumps(out_rows))
if __name__=="__main__":main()
