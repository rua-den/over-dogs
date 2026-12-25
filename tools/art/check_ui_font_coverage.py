"""Check that shipped UI fonts cover authored runtime text, without OS fallback.
Run from any directory: python tools/art/check_ui_font_coverage.py (fontTools).
Checks quoted GDScript/scene/resource strings and decoded game JSON, not editor,
QA, documentation, or a player's own arbitrary text. Fails for new missing glyphs.
"""
import json
from pathlib import Path
import re
import sys
from fontTools.ttLib import TTFont

root = Path(__file__).resolve().parents[2] / 'game'
font_dir = root / 'assets' / 'fonts'
files = [p for p in root.rglob('*') if p.suffix in ('.gd', '.json', '.tscn', '.tres') and
         not {'.godot', 'tests', 'tools'}.intersection(p.relative_to(root).parts)]
quoted = re.compile(r'''"((?:[^"\\]|\\.)*)"|'((?:[^'\\]|\\.)*)'|\#.*$''')
escape = re.compile(r'\\u([0-9a-fA-F]{4})|\\U([0-9a-fA-F]{8})')
sources = {}

def record(value, at):
    if isinstance(value, str):
        for char in value:
            if char.isprintable() and not char.isspace():
                sources.setdefault(ord(char), at)
    elif isinstance(value, list):
        for v in value:
            record(v, at)
    elif isinstance(value, dict):
        for k, v in value.items():
            record(k, at)
            record(v, at)

for file in sorted(files):
    source = file.read_text(encoding='utf-8')
    name = str(file.relative_to(root))
    if file.suffix == '.json':
        record(json.loads(source), name)
    else:
        for idx, line in enumerate(source.splitlines(),1):
            for m in quoted.finditer(line):
                raw = m.group(1) if m.group(1) is not None else m.group(2)
                if raw is not None:
                    record(escape.sub(lambda x: chr(int(x.group(1) or x.group(2),16)),raw), f'{name}:{idx}')
fallback = set(TTFont(font_dir / 'status-symbols.ttf').getBestCmap())
failed = False
for face in ('regular','bold'):
    family = set(TTFont(font_dir / (face + '.woff')).getBestCmap())
    used = set(sources) - family
    missing = used - fallback
    print(f'{face}: {len(files)} source files, {len(sources)} distinct printable glyphs, '
          f'{len(used)} served by bundled fallback, {len(missing)} missing.')
    if missing:
        failed = True
        for cp in sorted(missing):
            print(f'  U+{cp:04X} {chr(cp)} {sources[cp]}')
sys.exit(int(failed))
