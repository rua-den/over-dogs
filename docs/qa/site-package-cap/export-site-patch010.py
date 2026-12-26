"""Isolated release assembly, no push/deploy. Requires exact verified Git tree and official template."""
import hashlib
import subprocess
from pathlib import Path
import os, sys, gzip, re, struct, json
from zipfile import ZipFile
# Reproduce the exact committed patch010 native Web export for Site.
# Local release assembly only; no upload or Git writes.
import argparse, shutil
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--repo', required=True, type=Path)
parser.add_argument('--sha', required=True)
parser.add_argument('--output', required=True, type=Path, help='existing parent for new immutable commit directory')
parser.add_argument('--template', required=True, type=Path, help='verified 4.8.stable web_nothreads_release.zip')
parser.add_argument('--import-file', required=True, action='append', help='one exact reviewed game/assets/bg/*.webp.import path per approved texture')
parser.add_argument('--source-doc', action='store_true', help='allow reviewed game/assets/SOURCES.md note only')
parser.add_argument('--verified-game-dir', type=Path, help='candidate game directory; use only when its file hash equals tracked Git blob, else explicit cat-file')
parser.add_argument('--prior-dist', required=True, type=Path, help='exact frozen patch009 web-dist, mandatory PCK differential')
args=parser.parse_args()
root=args.output.resolve()
repo=args.repo.resolve()
sha=args.sha
reference_sha='5754f6c83a64a5a2abee311cbb767ed123f9b1e3'
expected_version='26.12.2026-patch010'
assert re.fullmatch('[a-f0-9]{40}',sha) and sha!=reference_sha
assert root.is_dir()
dest=root/f'commit-{sha}'
assert not dest.exists()
prev=args.prior_dist.resolve()
prior_pck=(prev/'index.pck').read_bytes()
assert hashlib.sha256(prior_pck).hexdigest()=='f51fa62b82dd3b7bc5b415949a77270529f66e71f30f3e7ffa682536d9882b62', 'Not exact frozen patch009 PCK'
verified_game_dir=args.verified_game_dir.resolve() if args.verified_game_dir else None
if verified_game_dir is not None: assert verified_game_dir.is_dir()
template=args.template.resolve()
assert template.is_file() and hashlib.sha256(template.read_bytes()).hexdigest()=='db4f4b1b66353f7e33e0f190dc2e608e50970a1995e8ad9628e8d2852e57105a'
godot=Path(shutil.which('godot') or '').resolve()
assert godot.is_file() and hashlib.sha256(godot.read_bytes()).hexdigest()=='282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a'
def tree(commit):
    cmd=['git','-C',str(repo),'ls-tree','-r','-z',commit,'game']
    result={}
    for raw in subprocess.check_output(cmd).split(b'\0'):
        if not raw: continue
        meta,path=raw.split(b'\t')
        mode,typ,h=meta.decode().split()
        assert typ=='blob' and mode in ('100644','100755')
        result[os.fsdecode(path)]=(mode,h)
    return result
def digest(x):return hashlib.sha256(x).hexdigest()
def git_hash(x):return hashlib.sha1(b'blob '+str(len(x)).encode()+b'\0'+x).hexdigest()
old=tree(reference_sha); new=tree(sha)
changed=sorted(p for p in old.keys() | new.keys() if old.get(p)!=new.get(p))
print("Candidate vs exact main base changed tracked game paths:",changed,flush=True)
approved=set(args.import_file)
assert len(approved)==len(args.import_file) and approved
assert all(re.fullmatch(r'game/assets/bg/[a-z0-9-]+\.webp\.import',p) for p in approved), 'Need exact individual reviewed terrain import paths'
allowed={'game/project.godot','game/tools/web/package_web.py','game/tools/web/test_package_web.py','game/tools/web/README.md'} | approved
if args.source_doc: allowed.add('game/assets/SOURCES.md')
assert set(changed)==allowed, 'Unexpected source scope'
assert subprocess.check_output(['git','-C',str(repo),'merge-base',sha,reference_sha]).decode().strip()==reference_sha, 'Candidate not derived from reviewed base'
def blob(entry, path):
    mode, h = entry
    if verified_game_dir is not None:
        src=verified_game_dir/Path(path).relative_to('game')
        if src.is_file():
            data=src.read_bytes()
            if git_hash(data)==h: return data
    data=subprocess.check_output(['git','-C',str(repo),'cat-file','blob',h],timeout=45)
    assert git_hash(data)==h,path
    return data
assert blob(new['game/project.godot'],'game/project.godot')==blob(old['game/project.godot'],'game/project.godot').replace(b'26.12.2026-patch009',expected_version.encode(),1), 'Version-only project change'
# Only these exact opaque 640px terrain imports may change. No source/WebP
# replacement, resize, mipmap, UID, path, sampling, or other import settings.
from PIL import Image
from io import BytesIO
approved_ctex=set()
for path in sorted(approved):
    assert path in old and path in new
    source=path[:-len('.import')]
    assert old[source]==new[source]
    im=Image.open(BytesIO(blob(new[source],source)))
    assert im.size==(640,640) and im.convert('RGBA').getchannel('A').getextrema()==(255,255), source
    before=blob(old[path],path).decode('utf-8')
    after=blob(new[path],path).decode('utf-8')
    assert 'compress/mode=0\n' in before and 'mipmaps/generate=true' in before
    assert re.search(r'^compress/mode=1$',after,re.M), path
    q=re.findall(r'^compress/lossy_quality=(0\.98|1(?:\.0)?)$',after,re.M)
    assert len(q)==1,path
    expected=before.replace('compress/mode=0\n','compress/mode=1\n',1)
    expected=re.sub(r'^compress/lossy_quality=[0-9.]+$', 'compress/lossy_quality='+q[0],expected,count=1,flags=re.M)
    assert expected==after,path+' unexpected metadata drift'
    ctex=re.findall(r'^path="res://(\.godot/imported/[^"]+\.ctex)"$',after,re.M)
    assert len(ctex)==1,path
    approved_ctex.add(ctex[0])
# Extract literal Git objects, verify every tracked game file; no uncommitted input.
blobs=[]
for path,(mode,h) in new.items():
    data=blob((mode,h),path)
    assert git_hash(data)==h, path
    blobs.append((path,mode,h,data))
dest.mkdir()
for path,mode,h,data in blobs:
    p=dest/path
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_bytes(data); p.chmod(int(mode[-3:],8))
(dest/'SOURCE_COMMIT').write_text(sha+'\n')
(dest/'source-verification.log').write_text(f'Exact game tree of {sha}; {len(blobs)} verified tracked blob hashes.\nPrevious exported tip {reference_sha}. Changed paths: {changed!r}\n'+''.join(f'{h} {path}\n' for path,mode,h,data in blobs))
print(f'PASS verified all {len(blobs)} tracked game files',flush=True)
env=os.environ.copy()
data_home=dest/'data'
tpl=data_home/'godot/export_templates/4.8.stable/web_nothreads_release.zip'
tpl.parent.mkdir(parents=True)
shutil.copyfile(template,tpl)
env.update(XDG_DATA_HOME=str(data_home), XDG_CONFIG_HOME=str(dest/'config'), XDG_CACHE_HOME=str(dest/'cache'), GODOT_SILENCE_ROOT_WARNING='1')
def cmd(args,log,timeout=300):
    print('RUN',args,flush=True)
    with (dest/log).open('wb') as out:
        subprocess.run(args,cwd=dest,env=env,stdout=out,stderr=subprocess.STDOUT,timeout=timeout,check=True)
    print('PASS',log,flush=True)
cmd(['godot','--version'],'godot-version.log')
assert (dest/'godot-version.log').read_text().strip()=='4.8.stable.official.6b1d9928d'
out=dest/'web-dist';out.mkdir()
cmd(['godot','--headless','--path','game','--editor','--import'],'import.log')
cmd(['godot','--headless','--path','game','--export-release','Web Playtest',str(out/'index.html')],'export.log')
for name in ('import.log','export.log'):
    assert not re.search(r'SCRIPT ERROR|ERROR:',(dest/name).read_text(errors='replace')),name
rawhash={f.name:digest(f.read_bytes()) for f in out.iterdir()}
(dest/'raw-export.sha256').write_text(''.join(f'{h}  web-dist/{f}\n' for f,h in sorted(rawhash.items())))
assert digest(tpl.read_bytes())=='db4f4b1b66353f7e33e0f190dc2e608e50970a1995e8ad9628e8d2852e57105a'
with ZipFile(tpl) as z:
    assert z.testzip() is None
    wasm=z.read('godot.wasm')
assert wasm==(out/'index.wasm').read_bytes()
cmd([sys.executable,'game/tools/web/package_web.py','web-dist','--site-release'],'packaging.log')
cmd([sys.executable,'-m','unittest','discover','-s','game/tools/web','-v'],'package-tests.log')
cmd(['node','game/tools/web/smoke_packaged_shell.cjs','web-dist/index.html'],'shell-tests.log')
files={f.name:f for f in out.iterdir()}
expected={'engine.bin','index.apple-touch-icon.png','index.audio.position.worklet.js','index.audio.worklet.js','index.html','index.icon.png','index.js','index.pck','index.png','milo-run.png'}
assert set(files)==expected
assert files['index.pck'].stat().st_size<=24_000_000 and all(f.stat().st_size<=26_214_400 for f in files.values()), 'Site size gate'
assert gzip.decompress(files['engine.bin'].read_bytes())==wasm and rawhash['index.wasm']==digest(wasm)
pack=files['index.pck'].read_bytes()
assert pack[:4]==b'GDPC' and struct.unpack('<III',pack[8:20])==(4,8,0)
assert digest(pack)==rawhash['index.pck']
assert pack.count(expected_version.encode())==1 and b'26.12.2026-patch009' not in pack and b'26.12.2026-patch008' not in pack and b'26.12.2026-patch007' not in pack and b'26.12.2026-patch006' not in pack and b'26.12.2026-patch005' not in pack and b'26.12.2026-patch004' not in pack and b'26.12.2026-patch003' not in pack and b'26.12.2026-patch002' not in pack and b'26.12.2026-patch001' not in pack and b'25.12.2026-patch012' not in pack
assert all(name in pack for name in (b'yard_dog.gdc',b'dog_battle.gdc',b'battle_screen.gdc',b'board.gdc')) and b'test_yard_arrival_facing' not in pack
# Decode both actual PCK v4 directories; check every resource MD5. Compare
# payloads (not offsets, which move as texture byte counts change).
def read_pck_entries(pack):
    magic,fmt,major,minor,patch,flags,data_base,directory=struct.unpack_from('<6I2Q',pack)
    assert (magic,fmt,major,minor,patch,flags)==(0x43504447,4,4,8,0,2)
    count=struct.unpack_from('<I',pack,directory)[0];cursor=directory+4;entries={}
    for _ in range(count):
        n=struct.unpack_from('<I',pack,cursor)[0];cursor+=4
        name=pack[cursor:cursor+n].rstrip(b'\0').decode('utf-8');cursor+=n
        off,length=struct.unpack_from('<2Q',pack,cursor);cursor+=16
        md5=pack[cursor:cursor+16];cursor+=16
        flags=struct.unpack_from('<I',pack,cursor)[0];cursor+=4
        assert flags==0 and name not in entries and data_base+off+length<=directory
        payload=pack[data_base+off:data_base+off+length]
        assert hashlib.md5(payload).digest()==md5
        entries[name]={'size':length,'sha256':digest(payload),'offset':data_base+off}
    assert cursor==len(pack) and not any(name.startswith(('tests/','tools/')) for name in entries)
    return entries
entries=read_pck_entries(pack)
prior_entries=read_pck_entries(prior_pck)
count=len(entries)
assert entries.keys()==prior_entries.keys(),'Unexpected PCK resource addition/removal'
diff=sorted(name for name in entries if (entries[name]['sha256'],entries[name]['size'])!=(prior_entries[name]['sha256'],prior_entries[name]['size']))
required=approved_ctex | {'project.binary'}
allowed_pck=required | {path.removeprefix('game/') for path in approved}
assert required.issubset(diff) and set(diff).issubset(allowed_pck), f'Unexpected PCK resource diff: {diff}'
delta={name:{'prior':prior_entries[name],'candidate':entries[name]} for name in diff}
(dest/'pck-resource-differential.json').write_text(json.dumps(delta,indent=2)+'\n')
(dest/'pck-entries.json').write_text(json.dumps(entries,indent=2)+'\n')
print(f'PASS {count} PCK entry MD5s, {len(diff)} approved resource payload changes; all other payloads byte-identical (offset-independent)',flush=True)
html=files['index.html'].read_text()
assert re.findall(r'<meta name="overdogs-version" content="([^"]+)">',html)==[expected_version]
assert files['milo-run.png'].read_bytes()==(dest/'game/assets/sprites/milo_run.png').read_bytes()
assert files['index.png'].read_bytes()==(dest/'game/assets/icon.png').read_bytes()
assert "fetch('engine.bin')" in files['index.js'].read_text()
assert 'overdogs-startup-help:v1' in html and 'overdogs-milo-runner:v1' in html
cmd(['node','-e',"const fs=require('fs'),z=require('zlib');const b=z.gunzipSync(fs.readFileSync('web-dist/engine.bin'));if(!WebAssembly.validate(b))throw Error('invalid WASM binary');console.log('PASS Node WebAssembly.validate '+b.length)"],'wasm-validate.log')
hashes={f.name:{'sha256':digest(f.read_bytes()),'size':f.stat().st_size} for f in sorted(files.values())}
byte_equal={f.name:(prev/f.name).is_file() and digest((prev/f.name).read_bytes())==hashes[f.name]['sha256'] for f in sorted(files.values())}
verification={'source_commit':sha,'base_commit':reference_sha,'version':expected_version,'engine':'4.8.stable.official.6b1d9928d','tests_excluded':True,'pck_entries':len(entries),'pck_entry_hashes':'PASS','pck_resource_differential':'PASS','pck_changed_resources':diff,'all_tracked_game_files':len(blobs),'changes_since_previous':changed,'official_web_zip_sha256':digest(tpl.read_bytes()),'raw_wasm_sha256':digest(wasm),'static_binary_validation':'PASS','site_size_gate':'PASS','site_file_cap':26_214_400,'site_pck_target':24_000_000,'files':hashes,'total_bytes':sum(n['size'] for n in hashes.values()),'matches_prior_export':byte_equal,'browser_playtest':'NOT_RUN','physical_android':'NOT_RUN','deployment':'NOT_RUN'}
(dest/'release-verification.json').write_text(json.dumps(verification,indent=2)+'\n')
(dest/'packaged.sha256').write_text(''.join(f"{n['sha256']}  web-dist/{name}\n" for name,n in hashes.items()))
print(json.dumps(verification,indent=2),flush=True)
