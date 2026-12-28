#!/usr/bin/env python3
"""Direct actual PCK verifier for one ordinary Cua đồng art addition. Read-only PCK parsing."""
import hashlib,json,pathlib,re,struct,sys,zipfile
BASE_SHA="4f7fd56cd6fd1b3f5c45e90fd70fc2851e3c254373002ea0fab4a63349f3c595"
BASE_SIZE=23201560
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
def main():
    base_path,prior_game,new_game,config_path,out_dir,*candidate_paths=sys.argv[1:]
    cfg=json.loads(pathlib.Path(config_path).read_text());expected_size=int(cfg["pck_size"])
    assert len(candidate_paths)==3
    old_raw,old=parse(base_path)
    assert sha(old_raw)==BASE_SHA and len(old_raw)==BASE_SIZE and len(old)==793
    out=pathlib.Path(out_dir);out.mkdir(parents=True,exist_ok=True)
    old_uid=uids(old[UID]);assert len(old_uid)==379
    ct={p for p in old if p.endswith(".ctex")};assert len(ct)==298
    manifest=json.loads((pathlib.Path(prior_game)/"tools/web/lossless_cache_manifest.json").read_text())
    assert (pathlib.Path(prior_game)/"tools/web/lossless_cache_manifest.json").read_bytes()==(pathlib.Path(new_game)/"tools/web/lossless_cache_manifest.json").read_bytes()
    rows=manifest["rows"];assert len(rows)==300 and sum(r["selected"] for r in rows)==279 and sum(r["exported"] for r in rows)==298 and sum(r["mode"]==1 for r in rows)==19
    modes={r["path"]:r["mode"] for r in rows if r["exported"]};assert set(modes)==ct
    required={"battle/dog_battle.gdc","battle/late_terrain.gdc","data/campaign.json","meta/game_data.gdc","meta/player.gdc","meta/progression.gdc","project.binary","ui/battle_fx/director.gdc","ui/battle_screen.gdc","ui/board.gdc","ui/i18n/catalog.gdc","ui/main.gdc","ui/screens/home.gdc","ui/screens/map.gdc","ui/screens/reward.gdc"}
    added={"ui/gate_display.gd.remap","ui/gate_display.gdc"}
    packs=[];receipt=[]
    for i,f in enumerate(candidate_paths):
        raw,ep=parse(f);packs.append(ep)
        assert len(raw)==expected_size and 0<len(raw)-len(old_raw)<=50000 and 24000000-len(raw)>=250000
        assert len(ep)==795 and set(ep)-set(old)==added and set(old)<=set(ep)
        nu=uids(ep[UID]);assert len(nu)==380 and nu=={**old_uid,"res://ui/gate_display.gd":7427409913079994154}
        diffs={p for p in old if old[p]!=ep[p]}
        assert required<=diffs<=required|{UID,SCENE},diffs
        assert len(ep[SCENE])==len(old[SCENE])
        assert all(685<=k<=689 for k,(u,v) in enumerate(zip(old[SCENE],ep[SCENE])) if u!=v)
        assert all(old[p]==ep[p] for p in ct),[p for p in ct if old[p]!=ep[p]]
        # Require exact complete old authored campaign + only approved append.
        a=json.loads(old["data/campaign.json"]);b=json.loads(ep["data/campaign.json"])
        assert len(a["stages"])==90 and len(b["stages"])==91 and a["stages"]==b["stages"][:90]
        assert len(a["chapters"])==15 and len(b["chapters"])==16 and a["chapters"]==b["chapters"][:15]
        assert b==json.loads((pathlib.Path(new_game)/"data/campaign.json").read_text())
        assert b["stages"][-1]["id"]==91 and b["stages"][-1]["first_clear_epilogue"]["id"]=="loi-xom-mo-lai"
        a.pop("stages");b.pop("stages");a.pop("chapters");b.pop("chapters");assert a==b
        receipt.append({"variant":i+1,"size":len(raw),"sha":sha(raw),"delta":len(raw)-len(old_raw),"reserve":24000000-len(raw),"old_paths_exact":793,"new_paths":sorted(added),"changed_old_payloads":sorted(diffs),"old_uid_pairs_exact":379,"new_uid":{"res://ui/gate_display.gd":nu["res://ui/gate_display.gd"]},"old298_encoded_exact":298,"old19_lossy_exact":19})
    for ep in packs[1:]:
        assert all(ep[p]==packs[0][p] for p in ep if p not in {UID,SCENE})
    for tag,ep in [("base",old)]+[(f"candidate-{i+1}",ep) for i,ep in enumerate(packs)]:
        folder=out/"decode"/tag;folder.mkdir(parents=True,exist_ok=True)
        for p in sorted(ct):(folder/pathlib.PurePosixPath(p).name).write_bytes(ep[p])
    texture_rows=[{"path":p,"mode":modes[p],"base":sha(old[p]),"candidate":[sha(ep[p]) for ep in packs]} for p in sorted(ct)]
    (out/"receipt.json").write_text(json.dumps({"prior_pck":BASE_SHA,"prior_size":BASE_SIZE,"official":receipt,"all_textures":texture_rows},indent=2)+"\n")
    print("PATCH026_EXACT_793_OLD_PATHS_PLUS2_ALL_OLD298_ENCODED_19_LOSSY_379_UIDS_PLUS1")
    print(json.dumps(receipt))
if __name__=="__main__":main()
