"""Exact native report pairing. No invented frame, no claim of identical full pixels.
The decoded terrain bytes, texture sampling, geometry, actual input and setup
must match across paired independent framebuffers. Native visual QA examines PNGs.
"""
import hashlib,json,sys
from pathlib import Path
a,b=map(Path,sys.argv[1:])
reports=[json.loads((p/'terrain-report.json').read_text()) for p in (a,b)]
assert all(r['native_framebuffer'] and r['failures']==0 and len(r['routes'])==8 and len(r['frames'])==18 for r in reports)
assert reports[0]['mode']=='baseline' and reports[1]['mode']=='candidate'
assert reports[0]['routes']==reports[1]['routes']
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
r0={f['file']:f for f in reports[0]['frames']};r1={f['file']:f for f in reports[1]['frames']}
assert r0.keys()==r1.keys()
pairs=[]
for name,old in r0.items():
    new=r1[name]
    assert (a/name).is_file() and (b/name).is_file()
    assert sha(a/name)==old['sha256'] and sha(b/name)==new['sha256']
    assert old['driver']!='headless' and new['driver']!='headless'
    # The same texture is loaded via one of two canonical paths. Board path stays exact.
    if old['phase'] in ('map','fallback'):
        chapter=old['chapter'] if old['phase']=='map' else 2
        assert old['loaded_path']==f'res://assets/bg/map-{chapter}.webp'
        assert new['loaded_path']=='res://assets/bg/'+['ground-ngo-tre','ground-bo-muong'][chapter-1]+'.webp'
    else:
        assert old['phase']=='setup' and old['loaded_path']==new['loaded_path']
    # Do not compare rendered hashes to claim a pixel-identical whole UI; natural
    # animation/timing may differ. All presentation-critical native metadata exact.
    ignore={'file','sha256','sampled_colors','loaded_path'}
    assert {k:v for k,v in old.items() if k not in ignore}=={k:v for k,v in new.items() if k not in ignore},(name,old,new)
    assert old['mipmaps'] and new['mipmaps']
    pairs.append({'file':name,'before_png':old['sha256'],'after_png':new['sha256'],'texture_sha256':new['decoded_texture_sha256'],'native_geometry_parity':'PASS','whole_frame_sha_equal':old['sha256']==new['sha256']})
print(json.dumps({'pairs':pairs,'actual_png_pairs':len(pairs),'decoded_terrain_and_geometry_parity':'PASS','whole_frame_identity_not_required':True},indent=2))
