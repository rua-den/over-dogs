extends SceneTree
const SpriteDb:=preload("res://ui/sprite_db.gd")
const FoePreview:=preload("res://ui/screens/foe_preview.gd")
const FORM:Array[int]=[22,16,18,25,29]
var fails:=0
var checks:=0
func ck(v:bool,l:String)->void:
 checks+=1
 if not v:fails+=1;printerr("FAIL ",l)
func bbox(img:Image,x0:int,y0:int)->Array:
 var minx:=128;var miny:=128;var maxx:=-1;var maxy:=-1;var count:=0
 for y in range(128):
  for x in range(128):
   if img.get_pixel(x+x0,y+y0).a*255.0>=31.999:
    minx=mini(minx,x);miny=mini(miny,y);maxx=maxi(maxx,x);maxy=maxi(maxy,y);count+=1
 return [minx,miny,maxx-minx+1,maxy-miny+1,count]
func _init()->void:
 var want:=OS.get_environment("OD_EXPECT_CUA_ART")
 var out:=OS.get_environment("OD_ART_PROBE_OUT")
 ck(GameData.stage_count()==90 and GameData.validate().is_empty(),"data exact campaign schema")
 ck(GameData.dogs().size()==13,"13 dogs")
 var p:=Player.new(Player.default_state(),func():return "2026-12-28")
 var ids:Array[String]=["milo","vang","muc","bap","lap"]
 p.state.dogs.clear();p.state.team=ids.duplicate()
 for id:String in ids:p.state.dogs[id]={"level":26,"star":1,"gear":{}}
 p.state.focus="vang"
 var placements:Array=[]
 var stages:Array=[]
 var defs:Dictionary={}
 var preview:Dictionary={}
 for id in ["cua-dong","cua-da","cua-gom"]:
  var f:=GameData.foe(id);defs[id]=f
  var ex:=want if id=="cua-dong" else "kiln-crab"
  ck(f.art==ex,"registered art "+id)
  var clip:Dictionary=SpriteDb.get_art(f.art).get("idle",{})
  ck(not clip.is_empty(),"actual native atlas "+id)
  if clip.is_empty():continue
  var tex:Texture2D=clip.texture
  var img:Image=tex.get_image()
  ck(img!=null and not img.is_empty() and tex.get_width()==256 and tex.get_height()==512,"actual atlas size "+id)
  ck(clip.cell==128 and clip.rows==["down","left","right","up"] and clip.ms.size()==2,"four two-frame directions "+id)
  var panel:=FoePreview.make(f.art,40)
  var image:TextureRect=panel.get_child(0)
  var atlas:AtlasTexture=image.texture
  ck(atlas!=null and atlas.atlas==tex and atlas.filter_clip,"actual map art uses same atlas "+id)
  var bounds:=atlas.region
  ck(bounds.position.x>=0 and bounds.position.y>=0 and bounds.end.x<=128 and bounds.end.y<=128,"first down crop only "+id)
  if id=="cua-dong":
   var regions:Array=[]
   for y in range(4):
    for x in range(2):
     var box:=bbox(img,x*128,y*128)
     ck(box[4]>0 and box[0]>0 and box[1]>0 and box[0]+box[2]<128 and box[1]+box[3]<128,"nonempty native frame inside atlas cell")
     regions.append(box)
   ck([int(bounds.position.x),int(bounds.position.y),int(bounds.size.x),int(bounds.size.y)]==regions[0].slice(0,4),"native first down A>=32 exact crop")
   print("ATLAS_GEOMETRY ",JSON.stringify(regions))
  preview[id]={"art":f.art,"texture_path":tex.resource_path,"size":[tex.get_width(),tex.get_height()],"pivot":[clip.pivot.x,clip.pivot.y],"rows":clip.rows,"ms":clip.ms,"preview":[bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y],"texture_data_sha":JSON.stringify(img.get_data()).sha256_text()}
  panel.free()
 for n in range(1,91):
  var row:=Progression.stage_for_battle(n)
  var squad:=p.squad_for_stage(n)
  var sim:=DogBattle.create(row,FORM,squad,Progression.foe_pm(n))
  ck(sim!=null,"actual native setup "+str(n))
  if sim==null:continue
  for u:DogUnit in sim.units:
   if not u.is_foe or u.roster_id not in ["cua-dong","cua-da","cua-gom"]:continue
   var expected:=want if u.roster_id=="cua-dong" else "kiln-crab"
   ck(u.art==expected,"actual unit art "+str(n)+"/"+u.roster_id)
   if u.roster_id=="cua-dong" and n not in stages:stages.append(n)
   placements.append({"stage":n,"id":u.roster_id,"cell":u.cell,"art":u.art,"hp":u.hp,"power_m":u.power_m,"speed":u.speed,"range":u.range,"armor_pm":u.armor_pm,"shell":u.shell,"pattern":u.pattern})
 ck(stages==[51,52,53,54,55,57,58,59,60],"exact regular stage set")
 ck(placements.count(0)==0 and placements.filter(func(r:Dictionary):return r.id=="cua-dong").size()==19,"exact 19 regular placements")
 var f:=FileAccess.open(out,FileAccess.WRITE)
 f.store_string(JSON.stringify({"checks":checks,"fails":fails,"expected_ordinary_art":want,"ordinary_stages":stages,"definitions":defs,"preview":preview,"actual_setup_placements":placements},"  "));f.close()
 print("ART PROBE ",checks-fails,"/",checks," stages ",stages," regular19 boss/plural ",placements.size())
 quit(1 if fails else 0)
