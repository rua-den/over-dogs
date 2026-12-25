"""Reproducible jade/graphite skins from exact original CC0 vector paths."""
from pathlib import Path
P=Path(__file__).resolve().parents[2]/"game/assets/hud/kenney-ui-pack"
# Outer border, beveled highlight, gradient top/bottom, raised bottom shade.
PALETTES={
    'normal': ('#779299','#526f77','#34555e','#263e48','#10272f'),
    'hover': ('#adebdc','#608b89','#3d686d','#31565b','#112e34'),
    'pressed': ('#6de2ce','#476b70','#2a5257','#24454e','#142d35'),
    'disabled': ('#435963','#354951','#293b43','#203138','#14272d'),
    'selected_tile': ('#6de2ce','#548981','#3c6367','#29494f','#152f35'),
    'primary': ('#a3eadc','#a5ebdf','#a0f5df','#64d4c0','#286f66'),
    'primary_hover': ('#b6f4e5','#c2f7e9','#c1fff0','#79e2cd','#397f75'),
    'primary_pressed': ('#91d8cc','#98e0d3','#83dbc9','#52b8aa','#215e59'),
}
for name,(edge,glint,top,bottom,shadow) in PALETTES.items():
    original='button_pressed' if 'pressed' in name else 'button_depth'
    s=(P/f'{original}.svg').read_text()
    s=s.replace('stop-color="#FFFFFF"',f'stop-color="{top}"')
    s=s.replace('stop-color="#DADCE7"',f'stop-color="{bottom}"')
    s=s.replace('fill="#FFFFFF"',f'fill="{glint}"')
    s=s.replace('fill="#989AAF"',f'fill="{edge}"')
    s=s.replace('fill="#666880"',f'fill="{shadow}"')
    s=s.replace('fill="#FF0000"',f'fill="{edge}"') # two tiny upstream edge triangles
    (P/f'skin_{name}.svg').write_text(s)
for name,edge,glint,fill in [
    ('panel','#779299','#385960','#1b353b'),
    ('panel_active','#5cbeaf','#335b62','#1b353b'),
    ('panel_danger','#ff5c4d','#684444','#1b353b'),
    ('panel_reward','#ffc94d','#635934','#1b353b'),
    ('paper_reward','#ffc94d','#e7d79a','#edf4f3'),
    ('paper','#aac3c2','#dbeae8','#edf4f3'),
    ('paper_active','#39998b','#b4ded3','#dbf4ed'),
    ('header','#779299','#29474e','#13272d'),
]:
    s=(P/'panel.svg').read_text().replace('fill="#FFFFFF"',f'fill="{fill}"').replace('fill="#989AAF"',f'fill="{edge}"').replace('fill="#DADCE7"',f'fill="{glint}"')
    (P/f'skin_{name}.svg').write_text(s)
