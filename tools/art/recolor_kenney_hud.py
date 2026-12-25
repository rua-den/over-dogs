"""Rounded OC009 adaptation of the verified Kenney UI Pack jade/graphite skins.
Original CC0 source SVGs and license stay byte-identical; this revision rebuilds
only the frame silhouettes with broad radii and fewer border bands.
"""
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
# Use the existing jade/graphite state palette, but a wider soft radius and
# one fine outline. The raised depth is a small shadow, not a second hard rim.
for name,(edge,glint,top,bottom,shadow) in PALETTES.items():
    pressed = 'pressed' in name
    if name == 'primary':
        top,bottom='#9aefde','#6de2ce'
    if name == 'normal':
        top,bottom='#36535b','#28454d'
    if name == 'disabled':
        top,bottom='#2c3f47','#24363e'
    body_h=62.4 if pressed else 60.0
    depth='' if pressed else f'<rect x="0.8" y="3.1" width="62.4" height="60.1" rx="15.0" fill="{shadow}"/>'
    svg=(f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'
         f'<defs><linearGradient id="g" x1="0%" y1="0%" x2="0%" y2="100%">'
         f'<stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/>'
         f'</linearGradient></defs>{depth}'
         f'<rect x="0.8" y="0.8" width="62.4" height="{body_h}" rx="14.5" fill="url(#g)" stroke="{edge}" stroke-width="1.6"/>'
         f'</svg>\n')
    (P/f'skin_{name}.svg').write_text(svg)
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
    # Keep danger/reward edge colors exactly. One rounded border replaces
    # the hard double frame; panel fill stays the old accessible color.
    svg=(f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'
         f'<rect x="1" y="1" width="62" height="62" rx="16" fill="{fill}" stroke="{edge}" stroke-width="2"/>'
         f'</svg>\n')
    (P/f'skin_{name}.svg').write_text(svg)
# Rounded capsule manufactured from the same grayscale meter palette. Original
# meter.svg remains archived. A narrow fill or zero still uses its true width.
(P/'meter_soft.svg').write_text(
    '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="32" viewBox="0 0 64 20">'
    '<defs><linearGradient id="g" x1="0%" y1="0%" x2="0%" y2="100%">'
    '<stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#DADCE7"/>'
    '</linearGradient></defs><rect x="0.8" y="0.8" width="62.4" height="18.4" rx="9.2" fill="url(#g)" stroke="#989AAF" stroke-width="1.6"/>'
    '</svg>\n')
