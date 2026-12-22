"""Package only the public HTML prototype runtime; no repository listing, originals, QA or private refs.
Usage: python3 tools/package-xom-nho.py /path/to/new-or-empty-destination
"""
from pathlib import Path
import argparse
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
files += [play/name for name in ('index.html','style.css','app.js','yard-roam.js','motion-preview.js','art/asset-set.js','art/rice-bowl-v001.svg','art/veranda-planter-v001.svg','battle/battle.js','battle/battle.css','campaign/battle.js','campaign/battle.css','campaign/panels.js','campaign/panels.css','campaign/economy.js','battle/assets/od-san-phoi_v001-play.webp')]
for glob in ('art/roster-v003/*.webp','art/run/*.webp','battle/assets/dog-*.png','art/generated-dogs/gear/*.webp','art/generated-dogs/portraits/*.webp','art/generated-dogs/pose/*.webp','art/generated-dogs/review.html','art/generated-dogs/review.js','art/generated-dogs/manifest.js','art/generated-yard/ngo-tre.webp','art/generated-yard/san-phoi-giu-co.webp','art/generated-yard/bo-muong.webp','art/generated-yard/ben-nuoc.webp','art/generated-yard/dau-lang.webp'):
    files+=sorted(x.relative_to(root) for x in (root/play).glob(glob))
missing=[str(p) for p in files if not (root/p).is_file()]
if missing: raise SystemExit('Missing runtime file: '+', '.join(missing))
for rel in files:
    dst=dest/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(root/rel,dst)
print(f'{len(files)} runtime files; {sum((dest/p).stat().st_size for p in files):,} bytes. Serve {dest} as a static root.')
