#!/usr/bin/env python3
"""Independent native viewport-free Godot 4 importer and loop verification; uses shipped checker unchanged."""
import json,sys,shutil,tempfile,subprocess,importlib.util
from pathlib import Path
sys.dont_write_bytecode=True
r=Path(__file__).resolve().parents[3];ident=sys.argv[1];proto=r/'prototypes/p0a5-04';tool=r/'tools/godot-yard-run';folder=r/'art/source'/(ident+'-run-v1');p=Path(tempfile.mkdtemp(prefix='overdogs-native-'));(p/'atlases').mkdir();(p/'sprites').mkdir()
s=importlib.util.spec_from_file_location('stock',tool/'import_run.py');m=importlib.util.module_from_spec(s);s.loader.exec_module(m)
c=json.loads((proto/'art/run-v2'/(ident+'.json')).read_text());src=proto/'art/run-v2'/c['asset']['file'];entry=m.prepare_clip(proto,ident,c,src,c['asset']['sha256'],'review')
(p/'run_manifest.json').write_text(json.dumps({'schema':1,'directions':m.DIRECTIONS,'entries':[entry]}));shutil.copy(src,p/'atlases'/src.name);shutil.copy(tool/'verify_run.gd',p/'verify_run.gd');(p/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Over Dogs native run test"\nrun/main_scene="res://preview.tscn"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n');(p/'preview.tscn').write_text('[gd_scene format=3]\n\n[node name="Preview" type="Node2D"]\n')
for args in [['--editor','--import'],['--fixed-fps','60','-s','res://verify_run.gd']]:
 cp=subprocess.run(['godot','--headless','--path',str(p),*args],capture_output=True,text=True,timeout=90);assert not cp.returncode and not any(line.startswith(('ERROR:','SCRIPT ERROR:')) for line in (cp.stdout+cp.stderr).splitlines()),(cp.stdout+cp.stderr)
v=json.loads((p/'run-verdict.json').read_text());assert v['directionClips']==4 and v['distinctTransparentCrops']==16 and v['playedThroughLoop']==4 and not v['issues'];print(json.dumps(v,ensure_ascii=False));(folder/'godot-linux.json').write_text(json.dumps(v,indent=2,ensure_ascii=False)+'\n')
