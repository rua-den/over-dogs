extends SceneTree
## Actual Godot resources and native UnitToken idle timing; no fake frames.
const SpriteDb:=preload("res://ui/sprite_db.gd")
const Token:=preload("res://ui/unit_token.gd")
const Preview:=preload("res://ui/screens/foe_preview.gd")
const PATH:="res://assets/sprites/oc-buou_idle.png"
const SHA:="fa38d876932dfd83e5c6685da0c4496dc60faacdf6db43033447b9d4ac6bf229"
const OTHERS:={"chuot":"rat","chuot-lau":"rat","chuot-dau-dan":"rat","bo":"beetle","qua":"crow","qua-den":"crow","coc":"bog-toad","lua":"wisp","ho-ve":"root-guardian","cua-gom":"kiln-crab","coc-tia":"coc-tia","doi-kho":"doi-kho","oc-me":"beetle","doi-dau-dan":"crow","vua-chuot":"rat","chau-chau":"chau-chau","ran-nuoc":"ran-nuoc","ran-dau-dan":"bog-toad","bu-nhin-rom":"root-guardian","cua-dong":"kiln-crab","cua-da":"kiln-crab","thuong-luong":"coc-tia","bo-beo":"beetle","co-suong":"crow","luon-mang-luoi":"coc-tia","buom-den":"crow","cua-sat":"kiln-crab","nhen-cap":"coc-tia","cua-san-ho":"kiln-crab","bo-ken-gio":"beetle","ca-duoi-mua-gio":"coc-tia","bo-guong":"beetle","sua-den":"wisp","cu-giap-cuc-quang":"root-guardian","bo-tu":"beetle","sua-quy-dao":"wisp","ken-nhat-thuc":"root-guardian","bao-tu-sao":"wisp","bao-tu-con":"wisp","bo-vo-trang":"beetle","mau-sao-tinh":"root-guardian"}
const DIRECTIONS:=["down","left","right","up"]
const MOVES:=[Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
	return ok

func run()->void:
	var f:=GameData.foe("oc-buou")
	ck(f.art=="oc-buou" and f.tag=="shell" and f.hp==120 and f.power==15 and f.speed==79 and f.range==1 and f.pattern=="near" and f.shell,"one selected actor only; original combat contract")
	ck((load("res://data/foes.json") as JSON).data.foes.size()==42 and OTHERS.size()==41,"41 other actor references explicitly listed")
	for id:String in OTHERS:
		ck(GameData.foe(id).art==OTHERS[id],"preserve original actor art "+id)
	ck(not Token.FOE_LOOKS.has("oc-buou"),"existing native look preserved")
	ck(FileAccess.get_sha256(PATH)==SHA and PATH in SpriteDb.files("oc-buou"),"exact source and native preload path")
	var art:=SpriteDb.get_art("oc-buou")
	if not ck(art.has("idle") and not art.has("run") and not art.has("bite"),"only authored Idle; no invented Run/Bite"):
		finish();return
	var clip:Dictionary=art.idle
	ck(clip.texture.resource_path==PATH and clip.texture.get_size()==Vector2(256,512),"native dedicated 2×4 RGBA atlas")
	ck(clip.cell==128 and clip.pivot==Vector2(64,119) and clip.rows==DIRECTIONS and Array(clip.ms).map(func(v:Variant)->int:return int(v))==[480,420] and clip.facing_ms.is_empty() and art.down_scale==1.0,"registered 4 rows, 2 poses, 900ms common clock/anchor")
	var im:Image=clip.texture.get_image()
	var cells:Array[Image]=[]
	for row:int in 4:
		for col:int in 2:
			var c:=im.get_region(Rect2i(col*128,row*128,128,128))
			ck(c.get_used_rect().has_area(),"actual nonblank imported region %d,%d"%[row,col])
			for previous:Image in cells:
				ck(c.get_data()!=previous.get_data(),"distinct authored imported frame")
				var mirror:Image=previous.duplicate()
				mirror.flip_x()
				ck(c.get_data()!=mirror.get_data(),"not a copied horizontal mirror")
			cells.append(c)
	ck(cells.size()==8,"exact eight original pose cells")
	var preview:=Preview.make("oc-buou",48)
	var thumb:=preview.get_child(0) as TextureRect
	var atlas:=thumb.texture as AtlasTexture
	ck(preview.custom_minimum_size==Vector2(48,48) and atlas.atlas==clip.texture and atlas.region==Rect2(34,59,63,65) and atlas.filter_clip,"actual 48px thumbnail uses meaningful source crop")
	preview.free()
	var p:=Player.new(Player.default_state())
	var squad:=p.squad_for_stage(21)
	var form:Array[int]=[17,16,27,19,18]
	var sim:=DogBattle.create(Progression.stage_for_battle(21),form.slice(0,squad.size()),squad,Progression.foe_pm(21))
	if not ck(sim!=null,"real M21 engine fixture"):
		finish();return
	var unit:DogUnit
	for u:DogUnit in sim.units:
		if u.roster_id=="oc-buou":unit=u;break
	if not ck(unit!=null and unit.art=="oc-buou" and unit.tag=="shell" and unit.is_foe,"real engine actor supplies correct dedicated presentation only"):
		finish();return
	for row:int in 4:
		var token:=Token.new()
		root.add_child(token)
		token.cell_px=64
		token.size=Vector2(64,64)
		token.setup(unit)
		token.face(MOVES[row]) # Native directed component test, not a claimed gameplay action.
		ck(token.direction==DIRECTIONS[row] and token.art.idle.texture==clip.texture,"actual UnitToken facing/loaded atlas "+DIRECTIONS[row])
		# setup() deliberately staggers actors by source ID. Preserve and test that
		# phase, then advance normally to a cycle boundary instead of resetting it.
		var initial := unit.id * 137.0
		var phase := fposmod(initial,900.0)
		ck(is_equal_approx(token._clock,initial) and token._frame(token.art.idle)==(0 if phase<480.0 else 1),"native initial idle phase "+DIRECTIONS[row])
		token.advance(fposmod(900.0-phase,900.0),1)
		var start_clock:float=token._clock
		ck(is_zero_approx(fposmod(start_clock,900.0)) and token._frame(token.art.idle)==0,"native cycle boundary reached by advance "+DIRECTIONS[row])
		for step:Array in [[0.0,0],[479.0,0],[1.0,1],[419.0,1],[1.0,0],[480.0,1],[420.0,0]]:
			token.advance(float(step[0]),1)
			ck(token._frame(token.art.idle)==int(step[1]),"native idle clock boundary "+DIRECTIONS[row]+" "+str(token._clock))
		ck(is_equal_approx(token._clock-start_clock,1800.0),"two full original 900ms idle loops")
		token.free()
	ck(sim.tick==0 and sim.events.is_empty(),"presentation component never changes real combat clock")
	finish()

func finish()->void:
	print("%s Ốc bươu authored idle art: %d/%d checks, actual four facings x two source frames and native timed loop" % ["PASS" if failures==0 else "FAIL",checks-failures,checks])
	quit(0 if failures==0 else 1)
