#!/usr/bin/env python3
"""Test one isolated unregistered candidate using the repo's actual Godot import/verify code."""
import argparse,json,shutil,subprocess,sys,tempfile
from pathlib import Path

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('breed');ap.add_argument('output',type=Path);ap.add_argument('--godot',default='godot');args=ap.parse_args()
    folder=ROOT/'tools/godot-yard-run'
    runtime=ROOT/'prototypes/p0a5-04/art/run-v2'
    assert args.breed in ['beagle','siberian-husky','phu-quoc','dalmatian','samoyed'] and (runtime/(args.breed+'.json')).exists()
    args.output.mkdir(parents=True,exist_ok=True)
    assert not args.output.resolve().is_relative_to(ROOT)
    with tempfile.TemporaryDirectory(dir=args.output) as t:
        wd=Path(t)
        # Extend the imported CLI's character allowlist only. Production code, base roster,
        # atlas crops, byte validation and native animation checks all execute unchanged.
        code=(folder/'import_run.py').read_text()
        pivot='choices=["milo","vang-battle"]'
        if pivot in code:
            code=code.replace(pivot,'choices='+repr(['milo','vang-battle',args.breed]),1)
        (wd/'import_run.py').write_text(code)
        shutil.copyfile(folder/'verify_run.gd',wd/'verify_run.gd')
        res=subprocess.run([sys.executable,str(wd/'import_run.py'),str(args.output/'preview'),'--godot',args.godot,'--repository',str(ROOT),'--review',args.breed],capture_output=True,text=True)
        if res.returncode:sys.exit((res.stdout+'\n'+res.stderr)[-3000:])
    data=json.loads((args.output/'preview/run-verdict.json').read_text())
    assert not data['issues'] and data['playedThroughLoop']==data['directionClips']
    print(args.breed,data['godot'],data['directionClips'],data['distinctTransparentCrops'],data['playedThroughLoop'],data['issues'])
if __name__=='__main__':main()
