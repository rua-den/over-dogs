"""Strict verification-only continuation of one frozen native Godot export.

No export, packaging, source mutation, PCK normalization/write or deployment.
The original failed assertion and its log remain immutable.
"""
import argparse, ast, gzip, hashlib, json, re, struct, subprocess
from pathlib import Path
from zipfile import ZipFile

BASE_PCK="f51fa62b82dd3b7bc5b415949a77270529f66e71f30f3e7ffa682536d9882b62"
CANDIDATE_PCK="8528cb7d14c3dd637805a1763840dfbc0c5d718065e7ee13816cbfaf759fa86c"
CANDIDATE_COMMIT="fe012e94ae6251d4c25490341a3f36c9b305a197"
BASE_COMMIT="5754f6c83a64a5a2abee311cbb767ed123f9b1e3"
SOURCE_RECEIPT="af29b4603c41f2695922c46909cb06aea6c23a92fe66d4d33484dc34eea7960a"
FAILED_LOG="0ff3bee4c39dc1de4ffe852deaba5e970d91e33c039a79afdf453df479d4145c"
SCENE=".godot/exported/133200997/export-e71838b5e531267044f615ce022c4372-main.scn"
SCENE_SOURCE="5e989f26f613c948cfaf4024e25779f3fcc6df01b89b6d33f4f70d59333a4b95"
SCENE_OLD="e2faee014f026a29138de65b247d397d29e13df129ffcd5834e7e53677bf1ebd"
SCENE_NEW="b72dcf4ed6dc9113efb1def4176497dd1dab2e1b40495f38e18a59de1032cb63"
TEMPLATE_SHA="db4f4b1b66353f7e33e0f190dc2e608e50970a1995e8ad9628e8d2852e57105a"
ENGINE_SHA="282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a"
VERSION="26.12.2026-patch010"
OLD_VERSION="26.12.2026-patch009"
TERRAIN_NAMES=(
 "ground-do-thi","ground-dong-nuoc","ground-kho-thoc","ground-lien-vung-ven-bien",
 "ground-lien-vung","ground-mang-tiep-suc","ground-phong-tuyen-quy-dao",
 "ground-quy-dao-vanh-dai","ground-ruong-ngo","ground-tiep-suc-dai-tin-hieu",
 "ground-tiep-suc-tram-bang","map-do-thi","map-dong-nuoc","map-lien-vung",
 "map-mang-tiep-suc",
)
PROOF_SOURCE="https://github.com/godotengine/godot/blob/6b1d9928daae3867beddb1110a99468b4b09cf34/"
PROOF_LINKS={
 "export_repack": PROOF_SOURCE+"editor/export/editor_export_platform.cpp#L993-L1019",
 "text_missing_id": PROOF_SOURCE+"scene/resources/resource_format_text.cpp#L185-L205",
 "generate_id": PROOF_SOURCE+"scene/resources/packed_scene.cpp#L1099-L1123",
 "serialize_id_array": PROOF_SOURCE+"scene/resources/packed_scene.cpp#L1781-L1782",
 "random_id": PROOF_SOURCE+"core/io/resource_uid.cpp#L104-L116",
 "variant_encoding": PROOF_SOURCE+"core/io/resource_format_binary.cpp#L479-L487",
}

def digest(b): return hashlib.sha256(b).hexdigest()
def git_hash(b): return hashlib.sha1(b"blob "+str(len(b)).encode()+b"\0"+b).hexdigest()

def read_pck_entries(pack):
    magic,fmt,major,minor,patch,flags,data_base,directory=struct.unpack_from("<6I2Q",pack)
    assert (magic,fmt,major,minor,patch,flags)==(0x43504447,4,4,8,0,2)
    assert directory<len(pack)
    count=struct.unpack_from("<I",pack,directory)[0]
    cursor=directory+4
    entries={}
    for _ in range(count):
        n=struct.unpack_from("<I",pack,cursor)[0];cursor+=4
        name=pack[cursor:cursor+n].rstrip(b"\0").decode("utf-8");cursor+=n
        off,length=struct.unpack_from("<2Q",pack,cursor);cursor+=16
        md5=pack[cursor:cursor+16];cursor+=16
        flags=struct.unpack_from("<I",pack,cursor)[0];cursor+=4
        assert flags==0 and name not in entries and data_base+off+length<=directory
        payload=pack[data_base+off:data_base+off+length]
        assert len(payload)==length and hashlib.md5(payload).digest()==md5,name
        entries[name]={"size":length,"sha256":digest(payload),"offset":data_base+off}
    assert cursor==len(pack) and not any(n.startswith(("tests/","tools/")) for n in entries)
    return entries

def payload(pack,entries,name):
    r=entries[name]; return pack[r["offset"]:r["offset"]+r["size"]]

def key_value(s,name,kind):
    # Pinned binary resource format: type 5 (String), NUL-terminated
    # UTF-8 byte length, then serialized value type and payload.
    name=name.encode()+b"\0"
    header=struct.pack("<II",5,len(name))+name+struct.pack("<I",kind)
    assert s.count(header)==1
    at=s.index(header)+len(header)
    return at,struct.unpack_from("<I",s,at)[0]

def one_node_scene(old,new):
    assert len(old)==len(new)==861 and old[:4]==new[:4]==b"RSRC"
    assert digest(old)==SCENE_OLD and digest(new)==SCENE_NEW
    for s in (old,new):
        for key,kind,value in (
            ("node_count",3,1),("node_ids",32,1),("conn_count",3,0),
            ("conns",32,0),("node_paths",30,0),("id_paths",30,0),
            ("editable_instances",30,0)):
            assert key_value(s,key,kind)[1]==value,(key,kind,value)
    a=key_value(old,"node_ids",32)[0]+4
    b=key_value(new,"node_ids",32)[0]+4
    assert a==b==685
    oi,ni=struct.unpack_from("<I",old,a)[0],struct.unpack_from("<I",new,b)[0]
    assert (oi,ni)==(1369416945,193529588) and 0<oi<2**31 and 0<ni<2**31
    assert [i for i,(x,y) in enumerate(zip(old,new)) if x!=y]==[685,686,687,688]
    # Verification compares slices only. Do not normalize a file or alter PCK.
    assert old[:a]==new[:b] and old[a+4:]==new[b+4:]
    return {"path":SCENE,"size_bytes":861,"field":"_bundled.node_ids PackedInt32Array[0]",
            "offset":[685,688],"old_id":oi,"new_id":ni,"outside_field_equal":True,
            "old_sha256":digest(old),"new_sha256":digest(new),"pinned_engine_source":PROOF_LINKS}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--base",required=True,type=Path)
    p.add_argument("--candidate",required=True,type=Path)
    p.add_argument("--failed-log",required=True,type=Path)
    p.add_argument("--qa-scene-proof",required=True,type=Path)
    p.add_argument("--template",required=True,type=Path)
    p.add_argument("--output",required=True,type=Path)
    a=p.parse_args()
    assert not a.output.exists(),"new independent evidence directory required"
    a.output.mkdir()
    b,c=a.base.resolve(),a.candidate.resolve()
    assert (c/"SOURCE_COMMIT").read_text().strip()==CANDIDATE_COMMIT
    assert digest(a.failed_log.read_bytes())==FAILED_LOG
    assert "AssertionError: Unexpected PCK resource diff:" in a.failed_log.read_text()
    receipt=(c/"source-verification.log").read_bytes()
    assert digest(receipt)==SOURCE_RECEIPT
    text=receipt.decode()
    assert f"Exact game tree of {CANDIDATE_COMMIT}; 1032 verified tracked blob hashes." in text
    changes=ast.literal_eval(text.split("Changed paths: ",1)[1].splitlines()[0])
    imports={"game/assets/bg/"+name+".webp.import" for name in TERRAIN_NAMES}
    assert set(changes)==imports|{"game/assets/SOURCES.md","game/project.godot",
        "game/tools/web/README.md","game/tools/web/package_web.py","game/tools/web/test_package_web.py"}
    paths={}
    for line in text.splitlines():
        m=re.fullmatch(r"([0-9a-f]{40}) (game/.*)",line)
        if m:
            h,path=m.groups()
            assert path not in paths and git_hash((c/path).read_bytes())==h,path
            paths[path]=h
    assert len(paths)==1032
    print("PASS all 1032 tracked candidate source hashes reverified post-export")
    # Re-check unchanged original raster and exact metadata delta on every
    # approved terrain, not just the fact that a ctex changed size.
    from PIL import Image
    from io import BytesIO
    ctex=set()
    for path in sorted(imports):
        source=path[:-len(".import")]
        old_source=(b/source).read_bytes(); new_source=(c/source).read_bytes()
        assert old_source==new_source
        im=Image.open(BytesIO(new_source))
        assert im.size==(640,640) and im.convert("RGBA").getchannel("A").getextrema()==(255,255)
        old=(b/path).read_text(); new=(c/path).read_text()
        assert "compress/mode=0\n" in old and "mipmaps/generate=true" in old
        q=re.findall(r"^compress/lossy_quality=(0\.98|1(?:\.0)?)$",new,re.M)
        assert len(q)==1 and "compress/mode=1\n" in new
        want=re.sub(r"^compress/lossy_quality=[0-9.]+$","compress/lossy_quality="+q[0],old.replace("compress/mode=0\n","compress/mode=1\n",1),count=1,flags=re.M)
        assert want==new,path
        remap=re.findall(r'^path="res://(\.godot/imported/[^"]+\.ctex)"$',new,re.M)
        assert len(remap)==1, path
        ctex.add(remap[0])
    assert len(ctex)==15
    assert (b/"game/project.godot").read_bytes().replace(OLD_VERSION.encode(),VERSION.encode(),1)==(c/"game/project.godot").read_bytes()
    assert digest((b/"game/ui/main.tscn").read_bytes())==digest((c/"game/ui/main.tscn").read_bytes())==SCENE_SOURCE
    src=(c/"game/ui/main.tscn").read_text()
    assert re.findall(r"^\[node.*$",src,re.M)==['[node name="Main" type="Control"]'] and "unique_id" not in src
    assert (b/"game/ui/main.gd").read_bytes()==(c/"game/ui/main.gd").read_bytes()
    bp=(b/"web-dist/index.pck").read_bytes();cp=(c/"web-dist/index.pck").read_bytes()
    assert digest(bp)==BASE_PCK and digest(cp)==CANDIDATE_PCK and len(cp)==23_881_088
    be,ce=read_pck_entries(bp),read_pck_entries(cp)
    assert len(be)==len(ce)==765 and be.keys()==ce.keys()
    diff={n for n in be if (be[n]["size"],be[n]["sha256"])!=(ce[n]["size"],ce[n]["sha256"])}
    assert diff==ctex|{"project.binary",SCENE},diff
    assert payload(bp,be,"project.binary").replace(OLD_VERSION.encode(),VERSION.encode(),1)==payload(cp,ce,"project.binary")
    assert cp.count(VERSION.encode())==1 and OLD_VERSION.encode() not in cp
    old_scene=payload(bp,be,SCENE);new_scene=payload(cp,ce,SCENE)
    scene=one_node_scene(old_scene,new_scene)
    # QA loaded the exact same raw bytes through pinned native ResourceLoader.
    q=a.qa_scene_proof.resolve()
    assert (q/"old.scn").read_bytes()==old_scene and (q/"new.scn").read_bytes()==new_scene
    log=(q/"probe.log").read_text()
    assert "4.8.stable.official.6b1d9928d" in log and "SCENE_EQUIVALENCE actual_packed_scene_decode failures=0" in log
    records=[json.loads(l.removeprefix("ACTUAL_NODE ")) for l in log.splitlines() if l.startswith("ACTUAL_NODE ")]
    assert len(records)==2 and [r["node_id"] for r in records]==[scene["old_id"],scene["new_id"]]
    assert records[0]["fields"]==records[1]["fields"] and records[0]["props"]==records[1]["props"]
    fields=records[0]["fields"]
    assert fields["node_count"]==1 and fields["conn_count"]==0 and fields["id_paths"]==fields["node_paths"]==fields["editable_instances"]==[]
    assert len(records[0]["props"])==7 and records[0]["props"]["script"]["resource_path"]=="res://ui/main.gd"
    scene["actual_native_scene_state_equal"]=True
    scene["qa_probe_log_sha256"]=digest((q/"probe.log").read_bytes())
    scene["explanation"]="Exporter repacks the one-node source scene; absent source unique_id becomes unassigned, packing obtains a random positive 31-bit ID and stores it separately. In this exact one-root scene no connections or ID paths exist. Everything except the single typed integer is byte-identical."
    print("PASS 765/765 MD5 entries in both PCKs; 748 unchanged payloads, 15 approved ctex, version-only project, one proven generated scene ID")
    # Finish the validation steps skipped by first wrapper, using actual files
    # with no repack or write into either artifact directory.
    dist=c/"web-dist"
    files={f.name:f for f in dist.iterdir()}
    expected={"engine.bin","index.apple-touch-icon.png","index.audio.position.worklet.js","index.audio.worklet.js","index.html","index.icon.png","index.js","index.pck","index.png","milo-run.png"}
    assert set(files)==expected and all(f.is_file() and not f.is_symlink() for f in files.values())
    before={n:{"sha256":digest(f.read_bytes()),"size":f.stat().st_size} for n,f in files.items()}
    assert before["index.pck"]["size"]<=24_000_000 and all(v["size"]<=26_214_400 for v in before.values())
    raw={}
    for line in (c/"raw-export.sha256").read_text().splitlines():
        h,path=line.split("  ",1);raw[Path(path).name]=h
    assert raw["index.pck"]==before["index.pck"]["sha256"]==CANDIDATE_PCK
    assert digest(a.template.read_bytes())==TEMPLATE_SHA
    with ZipFile(a.template) as z:
        assert z.testzip() is None
        wasm=z.read("godot.wasm")
    assert gzip.decompress(files["engine.bin"].read_bytes())==wasm and digest(wasm)==raw["index.wasm"]
    node=subprocess.run(["node","-e","const fs=require('fs'),z=require('zlib');const b=z.gunzipSync(fs.readFileSync(process.argv[1]));if(!WebAssembly.validate(b))throw Error('invalid WASM binary');console.log('PASS Node WebAssembly.validate '+b.length)",str(files["engine.bin"])],capture_output=True,text=True,check=True)
    (a.output/"wasm-validate.log").write_text(node.stdout+node.stderr)
    assert node.stdout.startswith("PASS Node WebAssembly.validate")
    assert "4.8.stable.official.6b1d9928d"==(c/"godot-version.log").read_text().strip()
    assert "Ran 18 tests" in (c/"package-tests.log").read_text() and "\nOK\n" in (c/"package-tests.log").read_text()
    assert "PASS Site release sizes: index.pck=23,881,088 bytes" in (c/"packaging.log").read_text()
    assert all(line in (c/"shell-tests.log").read_text() for line in ("missing: PASS","startfail: PASS","success: PASS"))
    html=files["index.html"].read_text()
    assert re.findall(r'<meta name="overdogs-version" content="([^"]+)">',html)==[VERSION]
    assert files["milo-run.png"].read_bytes()==(c/"game/assets/sprites/milo_run.png").read_bytes()
    assert files["index.png"].read_bytes()==(c/"game/assets/icon.png").read_bytes()
    assert "fetch('engine.bin')" in files["index.js"].read_text()
    assert "overdogs-startup-help:v1" in html and "overdogs-milo-runner:v1" in html
    assert before=={n:{"sha256":digest(f.read_bytes()),"size":f.stat().st_size} for n,f in files.items()}
    assert digest(a.failed_log.read_bytes())==FAILED_LOG
    result={"source_commit":CANDIDATE_COMMIT,"base_commit":BASE_COMMIT,"version":VERSION,
        "verification_only":True,"site_size_gate":"PASS","site_file_cap":26_214_400,"site_pck_target":24_000_000,
        "pck_entries":len(ce),"pck_entry_hashes":"PASS","pck_resource_differential":"PASS_EXACT_SCENE_ID_ONLY",
        "pck_changed_resources":sorted(diff),"unchanged_payloads":len(ce)-len(diff),"scene_metadata":scene,
        "all_tracked_game_files":len(paths),"changes_since_previous":changes,"official_web_zip_sha256":TEMPLATE_SHA,
        "engine":"4.8.stable.official.6b1d9928d","engine_binary_sha256":ENGINE_SHA,
        "raw_wasm_sha256":digest(wasm),"static_binary_validation":"PASS","tests_excluded":True,
        "files":before,"total_bytes":sum(v["size"] for v in before.values()),"original_failed_log_sha256":FAILED_LOG,
        "raw_export_pck_unchanged":True,"browser_playtest":"NOT_RUN","physical_android":"NOT_RUN","deployment":"NOT_RUN"}
    (a.output/"pck-entries.json").write_text(json.dumps(ce,indent=2)+"\n")
    (a.output/"pck-resource-differential.json").write_text(json.dumps({n:{"prior":be[n],"candidate":ce[n]} for n in sorted(diff)},indent=2)+"\n")
    (a.output/"scene-metadata.json").write_text(json.dumps(scene,indent=2)+"\n")
    (a.output/"release-verification.json").write_text(json.dumps(result,indent=2)+"\n")
    (a.output/"packaged.sha256").write_text("".join(f"{v['sha256']}  web-dist/{n}\n" for n,v in sorted(before.items())))
    print(node.stdout.strip())
    print(f"PASS verify-only package {CANDIDATE_COMMIT}: {len(cp):,} PCK bytes, {len(files)} files; no bytes rewritten")

if __name__=="__main__":
    main()
