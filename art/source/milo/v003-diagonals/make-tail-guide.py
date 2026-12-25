from PIL import Image,ImageDraw
from pathlib import Path
p=Path(__file__).parent
# Nonproduction comparison annotations, actual canonical source sprites unchanged.
out=Image.new("RGB",(1112,690),"#25292a"); d=ImageDraw.Draw(out)
d.text((18,10),"MILO CANON — visual approximate landmarks, no artwork generated here",fill="white")
colors={"T":"#6ce8e1","B":"#ffb84e","S":"#f0789f","H":"#d4baf8"}
data=[("front",{"T":(198,119),"B":(193,164),"S":(136,160),"H":(191,177)}),("back",{"T":(116,208),"B":(129,153),"S":(128,96),"H":(128,177)}),("west",{"T":(231,136),"B":(218,179),"S":(104,175),"H":(202,183)}),("east",{"T":(42,134),"B":(41,180),"S":(147,174),"H":(57,181)})]
for j,(name,marks) in enumerate(data):
 x=10+j*276;y=32; d.rectangle((x,y,x+260,y+280),fill="#e6d8c5");s=Image.open(p/(name+"-source.png")).convert("RGBA");out.paste(s,(x+2,y+2),s); d.text((x+2,y+263),name,fill="#141414")
 for name2,(px,py) in marks.items():
  px+=x+2;py+=y+2; d.ellipse((px-4,py-4,px+4,py+4),outline="#151515",fill=colors[name2]);d.text((px+5,py+1),name2,fill="#101010",stroke_width=1,stroke_fill="#f2eadc")
d.text((16,321),"B (orange) tail base | T (cyan) pale tip | S (pink) shoulder approx | H (violet) hip approx",fill="white")
for j,name in enumerate(["ne","nw"]):
 s=Image.open(p/("ask-"+name)/"raw-diagnostic-fixed.png").convert("RGBA"); x=20+275*j;y=352;d.rectangle((x,y,x+260,y+280),fill="#e6d8c5");out.paste(s,(x+2,y+2),s);d.text((x+2,y+263),name+" R1 candidate (not approved)",fill="#141414")
d.text((620,365),"NW discrepancy to repair:",fill="#ffb84e");d.multiline_text((620,388),"Near/right tail too far to the side and curled upward.\nRear view: white tip over rump, tail-base central.\nSide view: short thick root to feathered pale tip.\nRetain head/ear shape and natural white paws.\nBody bent diagonally away; squat, low, long torso.\nCopper bands track neck, shoulder, belly, hip.\nUse labels as reference only; remove all in output.",fill="white",spacing=7)
out.save(p/"ask-nw-r2"/"tail-guide.png")
