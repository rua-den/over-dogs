#!/usr/bin/env python3
"""Standalone native verifier using the unmodified shipped Pug WebP."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

import export as e

c=e.canonical()
with tempfile.TemporaryDirectory(prefix='pug-run-godot-') as temp:
    p=Path(temp)
    shutil.copyfile(e.BASE,p/'body.webp')
    manifest=e.OUT/'manifest.json'
    shutil.copyfile(manifest,p/'contract.json')
    m=json.loads(manifest.read_text())
    assert m['frames']==c['frames'] and m['pivot'] is None and m['attachmentOrigin']==[0,0]
    for id,entry in m['items'].items():
        f=e.OUT/entry['file']
        assert e.art.sha(f)==entry['sha256'],id
        shutil.copyfile(f,p/f.name)
    shutil.copyfile(e.HERE/'native.gd',p/'contract.gd')
    (p/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Over Dogs Pug Run layers QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
    cmd=[os.getenv('GODOT_BIN','godot'),'--headless','--path',str(p)]
    for args in (['--editor','--import'],['--fixed-fps','60','-s','res://contract.gd']):
        r=subprocess.run(cmd+args,timeout=60,capture_output=True,text=True)
        assert r.returncode==0 and not any(x.startswith(('ERROR:', 'SCRIPT ERROR:'))
                for x in (r.stdout+r.stderr).splitlines()),r.stdout+r.stderr
    v=json.loads(next(x for x in r.stdout.splitlines() if x.startswith('{')))
    assert v['compatible'] and not v['issues'] and v['nativeBodyAndLayerLoops']==44 and v['nativeCrops']==176
    v.update(sourceSHA256=e.BODY,registrationOrigin=[0,0],referencePivot=None)
    vpath=e.HERE/'evidence'
    vpath.mkdir(exist_ok=True)
    (vpath/'godot.json').write_text(json.dumps(v,indent=2)+'\n')
    print(json.dumps(v))
