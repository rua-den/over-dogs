"""Rebuild the tiny, original UI fallback font. No installed typeface is copied.
Run from repo root with Python + fontTools. Coordinates use 1000 units/em."""
from pathlib import Path
from math import sin, cos, tau, pi
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

def ring(n, radius, cy=360):
    return [(round(500 + radius * cos(pi/2-i*tau/n)), round(cy + radius*sin(pi/2-i*tau/n))) for i in range(n)]

def star(r, small):
    return [(round(500+(r if i%2 == 0 else small)*cos(pi/2-i*tau/10)),
             round(365+(r if i%2 == 0 else small)*sin(pi/2-i*tau/10))) for i in range(10)]

tick=[(89,344),(198,443),(363,277),(791,727),(908,622),(366,68)]
up=[(100,75),(500,737),(900,75)]
arrow=[(76,314),(630,314),(467,140),(551,55),(895,380),(551,707),(467,624),(630,458),(76,458)]
out=ring(32,360)
shapes={'−':[[(115,305),(885,305),(885,414),(115,414)]], '✓':[tick], '●':[out], '○':[out,ring(32,262)[::-1]], '▲':[up], '▼':[[(x,812-y) for x,y in up]],
        '★':[star(428,188)],'☆':[star(428,188),star(249,100)[::-1]],'◎':[out,ring(32,273)[::-1],ring(32,134)],
        '→':[arrow], '←':[[(1000-x,y) for x,y in arrow]], '›':[[(300,75),(420,75),(722,380),(420,685),(300,685),(580,380)]]}
fb=FontBuilder(1000, isTTF=True)
cmap={ord(x):f'u{ord(x):04X}' for x in shapes}
order=['.notdef',*cmap.values()]
fb.setupGlyphOrder(order)
fb.setupCharacterMap(cmap)
glyphs={'.notdef':TTGlyphPen(None).glyph()}
for ch, paths in shapes.items():
    p=TTGlyphPen(None)
    for path in paths:
        p.moveTo(path[0])
        for xy in path[1:]: p.lineTo(xy)
        p.closePath()
    glyphs[cmap[ord(ch)]]=p.glyph()
fb.setupGlyf(glyphs)
fb.setupHorizontalMetrics({g:(1000, getattr(v,'xMin',0)) for g,v in glyphs.items()})
fb.setupHorizontalHeader(ascent=850,descent=-150)
fb.setupNameTable({'familyName':'OverDogs UI Marks','styleName':'Regular','uniqueFontIdentifier':'OverDogs UI Marks 1','fullName':'OverDogs UI Marks','psName':'OverDogsUI-Marks'})
fb.setupOS2(sTypoAscender=850, sTypoDescender=-150,sTypoLineGap=0,usWinAscent=850,usWinDescent=150)
fb.setupPost()
fb.font['head'].created=fb.font['head'].modified=3786912000
fb.font.recalcTimestamp=False
fb.save(Path('game/assets/fonts/status-symbols.ttf'))
