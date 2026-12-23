"""Package only the public HTML prototype runtime; no repository listing, originals, QA or private refs.
Usage: python3 tools/package-xom-nho.py /path/to/new-or-empty-destination
"""
from pathlib import Path
import argparse
import hashlib
import json
import re
import runpy
import shutil
root=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('destination',type=Path)
args=parser.parse_args()
dest=args.destination.resolve()
if dest==root or root in dest.parents or (dest.exists() and (not dest.is_dir() or any(dest.iterdir()))):
    raise SystemExit('Use an empty destination outside the repository.')
files=[Path('index.html')]
legacy=Path('prototypes/p0a5-03');play=Path('prototypes/p0a5-04')
files += [legacy/f'{name}.png' for name in ('yard','scenes','dogs','pack','milo256','na256')]
files += [play/'ui'/name for name in ('dog-detail.css','dog-detail.js','polish.css','map.css','type.css','fonts/regular.woff','fonts/bold.woff','fonts/OFL.txt')]
files += [play/name for name in ('index.html','style.css','app.js','yard-roam.js','motion-preview.js','art/asset-set.js','art/rice-bowl-v001.svg','art/veranda-planter-v001.svg','battle/battle.js','battle/battle.css','campaign/battle.js','campaign/battle.css','campaign/panels.js','campaign/panels.css','campaign/economy.js','battle/assets/od-san-phoi_v001-play.webp')]
files += [play/'battle'/name for name in ('idle-catalog.js','idle-catalog.json','idle-renderer.js')]
# Explicit runtime bank; exclude source generator, QA files and private material.
files += [play/'presentation'/name for name in ('media.css','media.js')]
files += [play/'presentation/audio'/(name+'.ogg') for name in ('yard','map','battle','feed','equip','ball','hit','windup','victory','defeat')]
# Vàng's one handoff-reviewed Run: intentionally do not glob the review atlas folder.
vang=runpy.run_path(str(root/'tools/export-vang-run-catalog.py'))
if (root/vang['BROWSER']).read_text()!=vang['build_vang_catalog'](root):
    raise SystemExit('Regenerate stale Vàng Run browser metadata.')
files += [vang['SHEET'],vang['BROWSER']]
yard_runs=runpy.run_path(str(root/'tools/yard-runs/catalog.py'))
data,sheets=yard_runs['export'](root)
if data!=(root/yard_runs['BROWSER']).read_text():raise SystemExit('Regenerate the authored yard Run catalog.')
files += [yard_runs['BROWSER'],*sheets]
files += [play/'compare'/name for name in ('index.html','compare.css','compare.js')]
# Export only handoff-approved public battle sheets named in the shared Godot/browser catalog.
battle_catalog=json.loads((root/play/'battle/idle-catalog.json').read_text())
files.append(play/'battle/assets/unknown-foe.svg')
if set(battle_catalog['foes']) & set(battle_catalog['clips']):raise SystemExit('Duplicate identity across factions.')
for ident,clip in (battle_catalog['clips'] | battle_catalog['foes']).items():
    path=clip['file']
    if not re.fullmatch(r'art/(?:battle-idle-v1/[a-z0-9-]+|roster-v003/atlas/(?:milo/idle|lab/[a-z0-9-]+))\.png',path):
        raise SystemExit('Invalid battle Idle runtime path: '+path)
    files.append(play/path)
roster=Path('art/roster-v003')
files += [play/roster/name for name in ('gallery.html','gallery.js','gallery.css','canonical-manifest.js')]
catalog=json.loads((root/play/roster/'canonical-manifest.json').read_text())
if len(catalog['roster'])!=16:
    raise SystemExit('The roster manifest must contain 16 approved portraits.')
# The gallery is the only new runtime consumer. Follow its exact proven files,
# never copy arbitrary PNGs or private reference material from the working tree.
for dog in catalog['roster']+catalog['household']:
    entries=([dog['portrait']] if dog.get('portrait') else [])+[clip['asset'] for clip in dog['clips']]
    for item in entries:
        rel=(root/play/roster/item['file']).resolve().relative_to(root)
        p=rel.as_posix()
        if not re.fullmatch(r'prototypes/(?:p0a5-03/(?:dogs|na256|milo256)\.png|p0a5-04/art/(?:run/[a-z-]+\.webp|roster-v003/(?:[a-z0-9-]+\.webp|atlas/(?:lab|milo)/[a-z-]+\.png)))',p):
            raise SystemExit('Unapproved roster runtime path: '+p)
        if not (root/rel).is_file() or hashlib.sha256((root/rel).read_bytes()).hexdigest()!=item['sha256']:
            raise SystemExit('Roster source does not match manifest: '+p)
        files.append(rel)
for glob in ('art/run/*.webp','battle/assets/dog-*.png','art/generated-dogs/gear/*.webp','art/generated-dogs/portraits/*.webp','art/generated-dogs/pose/*.webp','art/generated-dogs/review.html','art/generated-dogs/review.js','art/generated-dogs/manifest.js','art/generated-yard/ngo-tre.webp','art/generated-yard/san-phoi-giu-co.webp','art/generated-yard/bo-muong.webp','art/generated-yard/ben-nuoc.webp','art/generated-yard/dau-lang.webp'):
    files+=sorted(x.relative_to(root) for x in (root/play).glob(glob))
# Never ship editing masters: resident profiles and optional kiln have fixed runtime names.
files += [play/'art/generated-yard'/name for name in ('san-lo-gom.webp','kiln-crab.webp')]
files += [play/'art/gear-fit-v2'/name for name in ('manifest.json','vang.png','collie.png','milo.png','golden.png','dachshund.png','pug.png')]
# Authored Idle layer exports only, never include the source master or the rest of the folder.
files += [play/'art/gear-vang-idle-v1'/name for name in ('manifest.json','field-vest.png','soft-paws.png','leather-paws.png','runner-paws.png','cloth-band.png','blue-band.png','guard-band.png','red-collar.png','reed-collar.png','tin-collar.png')]
files += [play/'art/gear-milo-idle-v1'/name for name in ('manifest.json','field-vest.png','soft-paws.png','leather-paws.png','runner-paws.png','cloth-band.png','blue-band.png','guard-band.png','red-collar.png','reed-collar.png','tin-collar.png')]
# Exact named owners and authoring references of the new Idle outfits.
wear_ids=('field-vest','soft-paws','leather-paws','runner-paws','cloth-band','blue-band','guard-band','red-collar','reed-collar','tin-collar')
for folder,identity,owner in (
    ('gear-collie-idle-v1','border-collie','collie'),('gear-golden-idle-v1','golden-retriever','golden'),
    ('gear-dachshund-idle-v1','dachshund','dachshund'),('gear-pug-idle-v1','pug','pug'),
):
    bank=play/'art'/folder
    manifest=json.loads((root/bank/'manifest.json').read_text())
    clip=battle_catalog['clips'][identity]
    if (manifest['identity']!=identity or manifest.get('ownerId',manifest.get('saveOwner'))!=owner
        or manifest['actions']!=['idle'] or manifest['directions']!=battle_catalog['directions']
        or manifest['cell']!=[clip['cell']]*2 or manifest['frames']!=len(clip['ms'])
        or manifest['pivot']!=clip['pivot'] or manifest.get('frameMs',clip['ms'])!=clip['ms']
        or manifest['attachmentOrigin']!=[0,0] or manifest['paintOrder']!=['vest','paws','band','collar']
        or manifest['sourceSHA256']!=hashlib.sha256((root/play/clip['file']).read_bytes()).hexdigest()
        or set(manifest['items'])!=set(wear_ids)):
        raise SystemExit('Invalid exact adult Idle outfit registration: '+folder)
    files.append(bank/'manifest.json')
    for item in wear_ids:
        rel=bank/(item+'.png')
        if manifest['items'][item]['file']!=rel.name or hashlib.sha256((root/rel).read_bytes()).hexdigest()!=manifest['items'][item]['sha256']:
            raise SystemExit('Mismatched calibrated adult Idle texture: '+str(rel))
        files.append(rel)
# Exact verified gear reference is paired with the reviewed juvenile Run source.
vang_run_gear=play/'art/gear-vang-run-v1'
run_wear_manifest=json.loads((root/vang_run_gear/'manifest.json').read_text())
if run_wear_manifest['identity']!='vang-battle' or run_wear_manifest['reference']['sha256']!=hashlib.sha256((root/vang['SHEET']).read_bytes()).hexdigest():
    raise SystemExit('Vàng Run wear depends on the exact approved juvenile sheet.')
files.append(vang_run_gear/'manifest.json')
for id in wear_ids:
    rel=vang_run_gear/(id+'.png')
    if run_wear_manifest['items'][id]['file']!=rel.name or hashlib.sha256((root/rel).read_bytes()).hexdigest()!=run_wear_manifest['items'][id]['sha256']:
        raise SystemExit('Mismatched Vàng Run outfit texture: '+id)
    files.append(rel)
# Stock body sheets remain the exact CSS sources, with additive owned Run layers.
for owner,identity,body,cell in (
    ('milo','milo',legacy/'milo256.png',256),('collie','border-collie',play/'art/run/border-collie.webp',128),
    ('golden','golden-retriever',play/'art/run/golden-retriever.webp',128),
    ('dachshund','dachshund',play/'art/run/dachshund.webp',128),('pug','pug',play/'art/run/pug.webp',128),
):
    bank=play/'art'/('gear-'+owner+'-run-v1')
    manifest=json.loads((root/bank/'manifest.json').read_text())
    poses=manifest.get('frames')
    signed_grid=poses==4 or isinstance(poses,list) and len(poses)==16 and all(
        f['direction']==battle_catalog['directions'][i//4] and f['index']==i%4
        and f['rect']==[i%4*cell,i//4*cell,cell,cell] for i,f in enumerate(poses))
    if (manifest['identity']!=identity or manifest.get('ownerId',manifest.get('saveOwner'))!=owner
        or not signed_grid or (manifest.get('action')!='run' and manifest.get('actions')!=['run'])
        or manifest['directions']!=battle_catalog['directions'] or manifest['cell']!=[cell,cell]
        or manifest.get('attachmentOrigin',manifest.get('origin'))!=[0,0]
        or manifest['paintOrder']!=['vest','paws','band','collar']
        or manifest.get('sourceSHA256',manifest.get('reference',{}).get('sha256'))!=hashlib.sha256((root/body).read_bytes()).hexdigest()
        or set(manifest['items'])!=set(wear_ids)):
        raise SystemExit('Invalid exact stock Run wardrobe registration: '+str(bank))
    files.append(bank/'manifest.json')
    for item in wear_ids:
        rel=bank/(item+'.png')
        data=(root/rel).read_bytes()
        if (manifest['items'][item]['file']!=rel.name or hashlib.sha256(data).hexdigest()!=manifest['items'][item]['sha256']
            or data[:16]!=b'\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR'
            or int.from_bytes(data[16:20],'big')!=4*cell or int.from_bytes(data[20:24],'big')!=4*cell):
            raise SystemExit('Mismatched stock Run outfit texture/grid: '+str(rel))
        files.append(rel)
files=list(dict.fromkeys(files))
missing=[str(p) for p in files if not (root/p).is_file()]
if missing: raise SystemExit('Missing runtime file: '+', '.join(missing))
for rel in files:
    dst=dest/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(root/rel,dst)
print(f'{len(files)} runtime files; {sum((dest/p).stat().st_size for p in files):,} bytes. Serve {dest} as a static root.')
