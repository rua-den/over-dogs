"""Original OverDogs illustrated UI pictogram artwork (no third-party paths).

All geometry authored for OverDogs on a 32 unit grid; 96px intrinsic output.
Opaque filled silhouettes, dark keylines, limited color planes. No icon font.
"""
from pathlib import Path
from math import cos,sin,pi
OUT=Path(__file__).resolve().parents[2]/'game/ui/icons'
D='#162c36'; G='#ffcf71'; A='#d9913a'; C='#fff1cf'; T='#65d6cb'; TB='#248d89'; B='#74b9f1'; BB='#3d739f'; R='#f58679'; RD='#b7524c'; E='#9be581'; ED='#4c9f6d'; W='#edf8f6'; S='#9bb4c2'; BR='#905e43'
def path(d,f,stroke=D,w=1.7):return f'<path d="{d}" fill="{f}" stroke="{stroke}" stroke-width="{w}"/>'
def rect(x,y,w,h,r,f,stroke=D,sw=1.7):return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" stroke="{stroke}" stroke-width="{sw}"/>'
def circ(x,y,r,f,stroke=D,w=1.7):return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" stroke="{stroke}" stroke-width="{w}"/>'
def ellipse(x,y,rx,ry,f,stroke=D):return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{f}" stroke="{stroke}" stroke-width="1.6"/>'
def line(d,col,w=2):return path(d,'none',col,w)
def g(s,transform):return f'<g transform="{transform}">{s}</g>'
def poly(points,f):return path('M'+'L'.join(f'{x} {y}' for x,y in points)+'Z',f)
# Shaded directional tokens. Filled blade surfaces rather than thin outline.
arrow=path('M2.5 16 15 4 15 10 28.5 10 28.5 22 15 22 15 28Z',G)+path('M4.5 16 15 24 15 20 27 20 27 16 15 16Z',A,'none',0)+line('M15 6 6 14',C,1.8)
tick=path('M3 15 9 10 14 16 25 5 30 10 14 28Z',E)+path('M14 21 27 8 29 10 14 27 4 16 7 14Z',ED,'none',0)
plus=path('M12 3H20V12H29V20H20V29H12V20H3V12H12Z',E)+path('M16 5H19V13H27V16H19V27H16Z',ED,'none',0)
cross=path('M7 3 16 12 25 3 29 7 20 16 29 25 25 29 16 20 7 29 3 25 12 16 3 7Z',R)+line('M7 5 16 14 25 5',C,1.5)
# Pet paw. Pads are shaped and offset; warm fill gives unique silhouette.
paw=path('M5.4 22Q4 17 9 14L12 11Q16 8 20 11L23 14Q28 17 26.6 22 25 28 20 27 16 25 12 27 7 28 5.4 22Z',G)+path('M7 20Q11 15 16 16Q22 15 25 20Q26 24 23 25Q18 25 16 23Q13 25 9 25Z',A,'none',0)
for x,y,rx,ry in [(5.4,12,3.6,4.6),(12.3,6.6,3.9,4.8),(19.7,6.6,3.9,4.8),(26.5,12,3.6,4.6)]:
 paw+=ellipse(x,y,rx,ry,G)+ellipse(x-.5,y-1.1,rx*.43,ry*.38,C,'none')
# Pet heads for squad. Not player-specific portraits: deliberately generic.
def dog_head(f,ear):
 return path('M5 6 10 10Q16 6 22 10L27 6 30 17Q31 20 26 22 26 27 16 28 6 27 6 22 1 20 2 17Z',ear)+path('M9 11Q16 7 23 11L26 19Q26 25 16 26 6 25 6 19Z',f)+ellipse(16,22,6,4,C,'none')+circ(11.5,17.2,1.7,D,'none')+circ(20.5,17.2,1.7,D,'none')+path('M13 19Q16 17 19 19L16 22Z',D,'none',0)
team=g(dog_head(B,S),'translate(-.2 -.2) scale(.72)')+g(dog_head(G,A),'translate(9 8) scale(.76)')
bag=path('M11 8V6Q11 2 16 2T21 6V8',A)+rect(5,7,22,23,5,A)+path('M7 9Q16 5 25 9L25 16Q16 21 7 16Z',G)+rect(8,20,16,8,2,BR)+rect(13,15,6,7,1,C)+line('M16 18V20',A,1.6)
book=path('M2 5Q10 2 16 7Q22 2 30 5V27Q22 24 16 29Q10 24 2 27Z',TB)+path('M4 4Q10 3 16 8V26Q10 21 4 23Z',C)+path('M16 8Q23 3 28 4V23Q22 21 16 26Z',G)+line('M8 10 12 11M8 15 12 16M20 11 25 10M20 16 25 15',BR,1.6)
mapart=path('M2.5 7 12 3 21 7 29.5 3.5V26L21 29.5 12 25.5 2.5 29Z',C)+path('M12 5 21 9V27L12 23.5Z',G,'none',0)+line('M12 4V25M21 8V29',A,1.3)+path('M5 12 8 10 11 14 8 18 5 18Z',ED,'none',0)+path('M23 18 28 17 28 23 24 25Z',ED,'none',0)+line('M6 23 13 15 20 20 26 9',RD,2)+circ(26,9,2.4,R)
def gear():
 pts=[]
 for i in range(8):
  angle=i*pi/4
  for d,r in [(-.33,10),(-.21,14),(.21,14),(.33,10)]:pts.append((round(16+r*cos(angle+d),2),round(16+r*sin(angle+d),2)))
 return poly(pts,S)+circ(16,16,9,B)+circ(16,16,5.2,G)+circ(16,16,2.5,D,'none')+line('M7 11Q10 5 17 5',W,1.6)
camera=path('M2 10H8L10 5H20L23 10H28Q30 10 30 13V26Q30 28 28 28H4Q2 28 2 26Z',B)+path('M4 11H28V16H4Z',S,'none',0)+path('M4 24H28V26H4Z',BB,'none',0)+circ(16,19,8,C)+circ(16,19,5,D)+circ(14.4,16.8,2,T,'none')+rect(24,12,4,3,1,G)
chest=path('M2 13V25Q2 29 6 29H26Q30 29 30 25V13Z',A)+path('M2 13Q2 3 12 3H20Q30 3 30 13V16H2Z',G)+path('M3 15H29V20H3Z',BR)+path('M4 23H28V27H4Z',BR,'none',0)+rect(12,13,8,10,1.5,G)+circ(16,18,1.5,D,'none')+line('M8 8Q16 4 24 8',C,1.5)
rice=path('M4 13Q2 12 4 10L7 9Q6 5 11 6Q13 1 17 5Q23 2 24 7Q28 7 28 13Z',W)+path('M2 14Q16 9 30 14L27 22Q25 28 16 28T5 22Z',TB)+path('M3 15Q16 11 29 15L27 19Q16 22 5 19Z',T,'none',0)+path('M2 14Q16 19 30 14L29 17Q16 22 3 17Z',G)+line('M8 10 10 8M15 9 17 7M22 10 24 9',S,1.4)+line('M9 23Q16 26 23 23',B,1.5)
collar=path('M2 8Q16 19 30 8V16Q16 28 2 16Z',R)+path('M3 10Q16 20 29 10V13Q16 23 3 13Z',RD,'none',0)+rect(12,17,8,6,1,G)+circ(16,26,4,G)+circ(16,26,1.5,C,'none')
vest=path('M10 3 14 7H18L22 3 30 10 25 17 22 14V29H10V14L7 17 2 10Z',B)+path('M10 4 15 9 15 28H10V14L7 17 2 10Z',BB,'none',0)+path('M22 4 17 9V28H22V14L25 17 30 10Z',T,'none',0)+line('M16 10V28',D,2)+rect(12,18,8,4,1,G)
band=path('M2 5Q16 9 30 5L24 14 16 29 8 14Z',R)+path('M5 8 27 8 23 14 16 16 9 14Z',G)+path('M9 16 16 27 23 16 16 21Z',RD,'none',0)+circ(16,18,2,C,'none')
paws=g(path('M3 5H12V17L16 20V27H2Q0 25 3 21Z',A)+rect(2,5,11,5,1,G)+path('M2 25H16V29H2Z',BR),'translate(0 -1)')+g(path('M3 5H12V17L16 20V27H2Q0 25 3 21Z',T)+rect(2,5,11,5,1,C)+path('M2 25H16V29H2Z',TB),'translate(15 2) scale(.91)')
home=path('M5 15 16 5 27 15V29H5Z',C)+path('M2 15 16 2 30 15 27 19 16 9 5 19Z',R)+rect(13,19,7,10,1,BR)+rect(7,18,5,5,1,B)
def medallion(mark,fill=G):return circ(16,16,13.2,fill)+circ(16,16,10.3,C,'none')+mark
clock=medallion(line('M16 7V16L22 20',D,3),G)
lock=path('M8 13V9Q8 2 16 2T24 9V13H20V9Q20 6 16 6T12 9V13Z',S)+rect(4,12,24,17,4,G)+path('M16 16Q20 16 19 20L18 22V26H14V22L13 20Q12 16 16 16Z',D,'none',0)
play=path('M5 3 29 16 5 29Z',E)+path('M8 16H25L8 26Z',ED,'none',0)+line('M9 7 23 15',C,1.5)
pause=rect(5,4,9,24,2,G)+rect(18,4,9,24,2,G)+rect(10,7,2,18,1,A,'none')+rect(23,7,2,18,1,A,'none')
reset=path('M7 8Q16 0 25 7 33 15 26 25 17 33 7 26L11 21Q17 27 22 21T21 10Q16 5 11 12L17 16 2 16 2 3Z',B)+line('M13 6Q20 3 26 10',W,1.4)
upgrade=path('M2 15 16 2 30 15 25 20 16 11 7 20Z',G)+path('M5 23 16 13 27 23 23 28 16 21 9 28Z',T)
flag=path('M6 3H10V30H6Z',S)+path('M10 4 29 6 23 12 29 19 10 17Z',R)+path('M10 4 28 6 23 12 10 10Z',G,'none',0)
download=path('M12 2H20V14H27L16 24 5 14H12Z',B)+path('M3 23H7V27H25V23H29V31H3Z',T)
volume=path('M2 12H8L17 4V28L8 20H2Z',G)+path('M19 8Q27 16 19 24L22 27Q32 16 22 5Z',B)
mute=path('M2 12H8L17 4V28L8 20H2Z',S)+g(cross,'translate(17 8) scale(.43)')
log=rect(5,2,22,28,3,C)+rect(10,2,12,5,1.4,T)+line('M10 12H22M10 17H22M10 22H20',BB,2.5)
log_off=log+g(cross,'translate(15 14) scale(.47)')
pose=path('M2 12Q2 4 10 4H21L19 1 30 6 19 12 21 8H10Q6 8 6 12Z',T)+path('M30 20Q30 28 22 28H11L13 31 2 26 13 20 11 24H22Q26 24 26 20Z',G)+circ(16,16,5,B)
loan=path('M2 11 11 3 17 9 12 14 18 20 12 27 2 20Z',G)+path('M30 21 21 29 15 23 20 18 14 12 20 5 30 12Z',T)+line('M10 11 16 17 22 11',D,2)
remove=path('M4 11H28V21H4Z',R)+path('M6 17H26V19H6Z',RD,'none',0)
star=path('M16 2 20 11 30 12 23 19 25 29 16 24 7 29 9 19 2 12 12 11Z',G)+path('M16 15 23 19 25 29 16 24 7 29 9 19Z',A,'none',0)
heart=path('M16 29 3 16Q-1 8 6 4 12 1 16 8 20 1 26 4 33 8 29 16Z',R)+path('M16 29 3 16Q1 12 2 9Q7 23 16 21Q24 22 30 9Q31 12 29 16Z',RD,'none',0)+line('M5 10Q6 6 10 7',C,2)
stone=path('M7 4H24L30 13 16 30 2 13Z',B)+path('M7 4 12 13H2Z',T)+path('M24 4 20 13H30Z',W)+path('M12 13 16 30 20 13Z',TB)+line('M12 13H20',W,1.5)
coin=ellipse(16,16,12.5,14,G)+ellipse(16,16,8.5,10,A)+path('M16 8 20 13 18 19 14 22 12 16Z',C)
sword=path('M26 2 30 3 29 9 12 25 7 20Z',S)+path('M27 3 11 20 10 23 29 8Z',W,'none',0)+path('M7 15 17 25 13 29 3 19Z',G)+path('M6 22 10 26 4 30 1 27Z',BR)
shield=path('M16 2 29 7V16Q28 25 16 30Q4 25 3 16V7Z',B)+path('M16 5 26 9V16Q24 23 16 27Z',BB,'none',0)+path('M16 8 20 12 24 13 21 17 22 22 16 19 10 22 11 17 8 13 12 12Z',G)
bolt=path('M17 1 3 20H13L11 31 29 12H18Z',G)+path('M18 12H26L13 27 16 18H7Z',A,'none',0)
treat=path('M3 12Q-1 8 3 5Q6 2 10 7L22 19Q26 15 29 19Q33 23 28 27Q24 31 20 26L8 14Q4 18 1 15Z',C)+line('M11 11 21 21',A,2)
speed=path('M2 9H13L19 3H28V18L23 21H29V28H3V22L12 17H2Z',B)+path('M14 9H27V17L21 22H10Z',T,'none',0)+line('M2 14H11M3 20H9',W,1.7)
power=path('M4 17 7 4 12 2 14 17 16 3 20 2 22 17 24 6 29 7 28 22Q27 29 16 30T3 22Z',R)+path('M5 21Q16 18 27 21L24 27 16 29 8 27Z',RD,'none',0)
icons={'back':arrow,'skip':g(arrow,'translate(32 0) scale(-1 1)'),'check':tick,'plus':plus,'close':cross,'remove':remove,
'bag':bag,'paw':paw,'team':team,'map':mapart,'gear':gear(),'guide':book,'camera':camera,'chest':chest,'rice':rice,
'collar':collar,'vest':vest,'band':band,'paws':paws,'home':home,'clock':clock,'lock':lock,'play':play,'pause':pause,'reset':reset,
'upgrade':upgrade,'flag':flag,'download':download,'volume':volume,'mute':mute,'log':log,'log_off':log_off,'pose':pose,'loan':loan,
'star':star,'heart':heart,'stone':stone,'coin':coin,'sword':sword,'shield':shield,'bolt':bolt,'treat':treat,
'stats/hp':heart,'stats/power':power,'stats/speed':speed}
for name,body in icons.items():
 p=OUT/f'{name}.svg'
 p.write_text('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 32 32"><g stroke-linecap="round" stroke-linejoin="round">'+body+'</g></svg>\n')
 # Original import presets may oversample small 24px assets four times.
 imp=Path(str(p)+'.import')
 if imp.exists():
  import re
  text=imp.read_text()
  imp.write_text(re.sub(r'svg/scale=[0-9.]+','svg/scale=1.0',text))
print(f'Authored {len(icons)} pictograms')
