#!/usr/bin/env python3
"""Direct actual PCK verifier for one ordinary Cua San Hô art addition. Read-only PCK parsing."""
import hashlib,json,pathlib,re,struct,sys,zipfile
BASE_SHA="f86b430230160ea6c91224cd6af19f00293220384e56caf387548dd1eeedeee3"
BASE_SIZE=23224164
UID=".godot/uid_cache.bin"
SCENE=".godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn"
def sha(x):return hashlib.sha256(x).hexdigest()
def parse(file):
    path=pathlib.Path(file)
    if path.suffix==".zip":raw=zipfile.ZipFile(path).read("index.pck")
    else:raw=path.read_bytes()
    magic,fmt,major,minor,patch,flags,start,table=struct.unpack_from("<6I2Q",raw)
    assert (magic,fmt,major,minor,patch,flags)==(0x43504447,4,4,8,0,2) and 112<=start<table<len(raw)
    count=struct.unpack_from("<I",raw,table)[0];cursor=table+4;rows={}
    for i in range(count):
        ln=struct.unpack_from("<I",raw,cursor)[0];cursor+=4
        assert ln>0 and ln%4==0
        n=raw[cursor:cursor+ln].rstrip(b"\0").decode();cursor+=ln
        assert n and not n.startswith(("/", "tests/","tools/","addons/")) and ".." not in pathlib.PurePosixPath(n).parts and n not in rows
        off,size=struct.unpack_from("<QQ",raw,cursor);cursor+=16
        digest=raw[cursor:cursor+16];cursor+=16
        f=struct.unpack_from("<I",raw,cursor)[0];cursor+=4
        assert f==0 and start+off+size<=table
        payload=raw[start+off:start+off+size]
        assert hashlib.md5(payload).digest()==digest,n
        rows[n]=payload
    assert count==len(rows) and cursor==len(raw)
    return raw,rows
def uids(raw):
    count=struct.unpack_from("<I",raw)[0];pos=4;rows={}
    for _ in range(count):
        uid,n=struct.unpack_from("<QI",raw,pos);pos+=12
        path=raw[pos:pos+n].decode();pos+=n
        assert path.startswith("res://") and path not in rows
        rows[path]=uid
    assert count==len(rows)==len(set(rows.values())) and pos==len(raw)
    return rows
def source_modes(root,ctex):
    found={}
    for f in pathlib.Path(root).rglob("*.import"):
        if ".godot" in f.relative_to(root).parts:continue
        text=f.read_text()
        m=re.search(r'^path="res://([^"]+\.ctex)"$',text,re.M)
        if not m or m[1] not in ctex:continue
        q=re.search(r'^compress/mode=(\d+)$',text,re.M)
        assert q and q[1] in ("0","1") and m[1] not in found
        src=f.relative_to(root).as_posix().removesuffix(".import")
        found[m[1]]={"mode":int(q[1]),"source":src,"source_sha256":sha((pathlib.Path(root)/src).read_bytes()),"metadata_sha256":sha(f.read_bytes())}
    assert set(found)==set(ctex)
    return found
def check_scene(a,b):
    assert len(a)==len(b)
    diff=[i for i,(u,v) in enumerate(zip(a,b)) if u!=v]
    assert all(685<=i<=689 for i in diff),diff[:50]
    return diff
def main():
    base_path,game,stock_new,config_path,out_dir,*candidate_files=sys.argv[1:]
    assert len(candidate_files)==3
    cfg=json.loads(pathlib.Path(config_path).read_text())
    new=cfg["new_ctex"];source=cfg["new_source"];new_sha=cfg["new_source_sha"]
    assert re.fullmatch(r"\.godot/imported/[A-Za-z0-9_.-]+\.ctex",new)
    assert re.fullmatch(r"assets/sprites/[A-Za-z0-9_.-]+\.png",source)
    assert sha((pathlib.Path(game)/source).read_bytes())==new_sha
    import_text=(pathlib.Path(game)/(source+".import")).read_text()
    assert 'compress/mode=0' in import_text and 'mipmaps/generate=true' in import_text and f'path="res://{new}"' in import_text
    uid_text=re.search(r'^uid="([^"]+)"$',import_text,re.M)[1]
    out=pathlib.Path(out_dir);out.mkdir(parents=True,exist_ok=True)
    base_raw,base=parse(base_path);assert len(base_raw)==BASE_SIZE and sha(base_raw)==BASE_SHA and len(base)==795
    old_ctex={p for p in base if p.endswith(".ctex")};assert len(old_ctex)==298 and new not in old_ctex
    all_ctex=old_ctex|{new};modes=source_modes(game,all_ctex)
    assert sum(v["mode"]==0 for v in modes.values())==280 and sum(v["mode"]==1 for v in modes.values())==19
    assert modes[new]["source"]==source and modes[new]["mode"]==0
    before_foes=json.loads(base["data/foes.json"]);old_uid=uids(base[UID]);assert len(old_uid)==380
    stock=pathlib.Path(stock_new).read_bytes();assert stock[:4]==b"GST2"
    rows=[];variants=[]
    required={"data/foes.json","assets/sprites/idle-catalog.json","ui/screens/foe_preview.gdc","project.binary"}
    allowed=required|{UID,SCENE}
    added={new,source+".import"}
    for i,p in enumerate(candidate_files):
        raw,ep=parse(p);variants.append(ep)
        assert len(ep)==797 and set(ep)-set(base)==added and set(base)<=set(ep)
        nu=uids(ep[UID]);assert len(nu)==381 and {k:v for k,v in nu.items() if k in old_uid}==old_uid and set(nu)-set(old_uid)=={"res://"+source} and nu["res://"+source]==int(cfg["new_uid"])
        diffs={k for k in base if base[k]!=ep[k]}
        assert required<=diffs<=allowed,diffs
        check_scene(base[SCENE],ep[SCENE])
        assert all(base[p]==ep[p] for p in old_ctex)
        text=ep[source+".import"].rstrip(b"\0").decode()
        assert f'path="res://{new}"' in text and f'uid="{uid_text}"' in text
        new_foes=json.loads(ep["data/foes.json"]);old_rows=before_foes["foes"];new_rows=new_foes["foes"]
        assert len(old_rows)==len(new_rows)==42
        old_copy=json.loads(json.dumps(before_foes))
        chosen=[x for x in old_copy["foes"] if x["id"]=="cua-san-ho"]
        assert len(chosen)==1 and chosen[0]["art"]=="kiln-crab"
        chosen[0]["art"]="cua-san-ho";chosen[0]["art_note"]="Cua San Hô v001 · atlas Idle riêng, 4 hướng × 2 pose; chưa có Run/Bite riêng."
        assert old_copy==new_foes
        old_catalog=json.loads(base["assets/sprites/idle-catalog.json"])
        new_catalog=json.loads(ep["assets/sprites/idle-catalog.json"])
        assert "cua-san-ho" not in old_catalog["foes"]
        old_catalog["foes"]["cua-san-ho"]=cfg["idle_row"];assert cfg["idle_row"]["file"]=="res://"+source and cfg["idle_row"]["cell"]==128 and cfg["idle_row"]["pivot"]==[64,119]
        assert old_catalog==new_catalog
        for id in ["cua-gom","cua-da","cua-sat"]:
            assert [x for x in new_rows if x["id"]==id][0]["art"]=="kiln-crab"
        assert len(raw)==int(cfg["pck_size"]) and len(ep[new])==int(cfg["new_ctex_size"]) and sha(ep[new])==cfg["new_ctex_sha"]
        delta=len(raw)-len(base_raw)
        assert 0<delta<=int(cfg["max_pck_delta"]) and 24000000-len(raw)>=250000
        rows.append({"index":i+1,"pack_sha":sha(raw),"size":len(raw),"net_delta":delta,"headroom":24000000-len(raw),"old_ctex_encoded_exact":298,"old_lossy_exact":19,"new_texture_encoded_sha":sha(ep[new]),"new_texture_size":len(ep[new]),"new_stock_sha":sha(stock),"new_stock_size":len(stock),"old_uids_exact":380,"new_uid_count":1,"new_paths":sorted(added),"changed_old":sorted(diffs)})
    first=variants[0]
    for ep in variants[1:]:
        assert uids(first[UID])==uids(ep[UID])
        check_scene(first[SCENE],ep[SCENE])
        assert all(first[k]==ep[k] for k in first if k not in (UID,SCENE))
    # Native decode compares actual old PCK payloads plus independently stock-
    # imported new CTEX to every actual candidate selected-lossless PCK payload.
    paths=[("base",{**{p:base[p] for p in old_ctex},new:stock})]+[(f"candidate-{i+1}",v) for i,v in enumerate(variants)]
    for tag,ep in paths:
        folder=out/"decode"/tag;folder.mkdir(parents=True,exist_ok=True)
        for p in sorted(all_ctex):(folder/pathlib.PurePosixPath(p).name).write_bytes(ep[p])
    tex=[]
    for p in sorted(all_ctex):
        row={"path":p,**modes[p],"new":p==new,"baseline_encoded":sha(stock if p==new else base[p]),"candidate_encoded":[sha(v[p]) for v in variants]}
        tex.append(row)
    (out/"receipt.json").write_text(json.dumps({"baseline_sha":sha(base_raw),"baseline_size":len(base_raw),"old_paths":795,"new_paths":797,"old_uids":380,"new_uids":381,"old_ctex":298,"new_ctex":new,"new_source":source,"new_source_sha":new_sha,"candidate":rows,"textures":tex},indent=2)+"\n")
    print("PATCH027_STATIC_EXACT_795_OLD_PATHS_PLUS2_380_OLD_UIDS_PLUS1_298_OLD_CTEX_ENCODED_19_LOSSY_EXACT")
    print(json.dumps(rows))
if __name__=="__main__":main()
