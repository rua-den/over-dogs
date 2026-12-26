#!/usr/bin/env python3
"""Reproduce both authored Deep Space runtime textures from the exact original native master.
Verified byte-identical using Pillow 13.0.0 / libwebp 1.6.0. Output local folder only; no repo/production side effects.
"""
from pathlib import Path
from PIL import Image, features, __version__
import hashlib, json
D=Path(__file__).resolve().parent
M=json.loads((D/'manifest.json').read_text())
raw=D/'imagegen-master.png'
assert hashlib.sha256(raw.read_bytes()).hexdigest()==M['raw']['sha256']
assert __version__=='13.0.0' and features.version('webp')=='1.6.0', 'Use pinned tool versions for byte reproducibility'
image=Image.open(raw).convert('RGB')
assert image.size==(1254,1254)
output=D/'rebuild-local'
output.mkdir(exist_ok=True)
for obj,crop in [(M['derived'],None),(M['map_derivative'],(994,0,1254,260))]:
    source=image.crop(crop) if crop else image
    out=output/obj['path']
    source.resize((640,640),Image.Resampling.LANCZOS).save(out,format='WEBP',lossless=True,method=6)
    assert hashlib.sha256(out.read_bytes()).hexdigest()==obj['sha256'],out.name
    print('PASS reproduced',out.name,obj['sha256'])
