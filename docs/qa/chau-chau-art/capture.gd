extends SceneTree
## Independent native grasshopper visual fixture, not organic progression or phone performance.
## CLI: --script /abs/capture.gd -- /abs/output beetle|chau-chau
## Use a unique XDG_DATA_HOME containing "ground-capture". Headless --checks-only is
## a strict probe, emits no PNG and cannot satisfy framebuffer acceptance.
const MAIN=preload("res://ui/main.tscn")
const BATTLE=preload("res://ui/battle_screen.gd")
const Pacing=preload("res://tools/balance/pacing.gd")
const SpriteDb=preload("res://ui/sprite_db.gd")
const GRASSHOPPER_PATH="res://assets/sprites/chau-chau_idle.png"
const BASE_PATH="res://assets/sprites/beetle_idle.png"
const STAGES=[41,44,49,50,52]
const DAY="2026-12-24"
const FORMS=[[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[17,16,27,19,18],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,20,24],[19,17,15,29,25]]
var out_dir:String
var app:Control
var failed:=0
var checks:=0
var headless_probe:=false
var expected_art:String
var expected_path:String
var expected_crop:Rect2
var frames_out:Array=[]
var routes:Array=[]
func _initialize():run.call_deferred()
func settle(n:=5):
	for i in n:await process_frame
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok: failed+=1;printerr("FAIL CAPTURE: ",msg)
	return ok
func rect_wire(r:Rect2)->Array:return [r.position.x,r.position.y,r.size.x,r.size.y]
func save_dir()->String:return OS.get_environment("XDG_DATA_HOME")
func guarded()->bool:
	var home:=save_dir()
	return not home.is_empty() and home.is_absolute_path() and home.get_file().begins_with("grasshopper-ground-capture-") and ProjectSettings.globalize_path("user://").begins_with(home+"/")
func tap(b:Button)->bool:
	if not ck(is_instance_valid(b),"missing real input Button"):return false
	var parent:=b.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer:parent.ensure_control_visible(b)
		parent=parent.get_parent()
	await settle()
	var at:=b.get_global_rect().get_center()
	if not ck(b.is_visible_in_tree() and not b.disabled and root.get_visible_rect().has_point(at),"input accessible "+str(b.name)+" "+str(b.get_global_rect())):return false
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=at;e.pressed=true
	root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true)
	await settle()
	return true
func esc():
	var e:=InputEventKey.new();e.keycode=KEY_ESCAPE;e.physical_keycode=KEY_ESCAPE;e.pressed=true
	root.push_input(e,true);await settle(2);e=e.duplicate();e.pressed=false;root.push_input(e,true);await settle()
func digest()->String:return JSON.stringify(app.state).sha256_text()
func save_sha()->String:return FileAccess.get_sha256(app.save_directory.path_join("save.json"))
func snapshot(file:String,meta:Dictionary)->bool:
	meta["file"]=file+".png";meta["physical_px"]=[root.size.x,root.size.y];meta["logical_canvas"]=rect_wire(root.get_visible_rect());meta["driver"]=DisplayServer.get_name()
	if headless_probe:
		meta["file"]="NOT_RUN";meta["sha256"]="NOT_RUN";frames_out.append(meta);print("PROBE_ONLY ",file);return true
	await settle(2);await RenderingServer.frame_post_draw
	var tex:=root.get_texture()
	if not ck(tex!=null,"live viewport texture"):return false
	var im:=tex.get_image()
	if not ck(im!=null and not im.is_empty() and im.get_size()==root.size,"actual framebuffer at requested dimensions"):return false
	var colors:Dictionary={}
	for y:int in range(0,im.get_height(),8):
		for x:int in range(0,im.get_width(),8):colors[im.get_pixel(x,y).to_rgba32()]=true
	if not ck(colors.size()>24,"nonblank actual RGB"):return false
	var path:=out_dir.path_join(meta.file)
	if not ck(im.save_png(path)==OK,"save real framebuffer"):return false
	meta["sha256"]=FileAccess.get_sha256(path);meta["sampled_colors"]=colors.size()
	frames_out.append(meta);print("FRAME ",meta.file," ",meta.sha256);return true
func fixture(n:int)->Dictionary:
	var state:=SaveStore.default_state()
	var p:=Player.new(state.player,func():return DAY)
	p.claim_daily()
	for i:int in range(1,n):
		if i<=60:Pacing.spend(p,{})
		ck(p.claim_stage(i).ok,"synthetic valid prior claim "+str(i))
		for e:Dictionary in p.unseen_epilogues():p.see("epilogue:"+e.id)
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.name=GameData.dog(p.starter_id()).name;p.state.sound=false;p.state.imported=true;p.refresh_day()
	state.speed=1
	return state

func find_formation(n:int,p:Player)->Array[int]:
	var st:=Progression.stage_for_battle(n);var choices:Array=FORMS.duplicate(true)
	var party:=p.squad_for_stage(n);var rng:=RandomNumberGenerator.new();rng.seed=7040+n
	for j:int in 100:
		var pool:=range(15,30);var f:Array[int]=[]
		for i:int in party.size():f.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
		choices.append(f)
	for raw:Array in choices:
		var form:Array[int]=[];form.assign(raw.slice(0,party.size()))
		var sim:=DogBattle.create(st,form,party,Progression.foe_pm(n))
		if sim==null:continue
		sim.run()
		var attack:=sim.events.any(func(e):return e.kind=="attack" and sim.units[int(e.actor)].roster_id=="chau-chau")
		if attack:return form
	return []

func mount(state:Dictionary,tag:String):
	if is_instance_valid(app):app.free();await settle(2)
	app=MAIN.instantiate();app.save_directory="user://grasshopper-ground-capture-%d-%s"%[OS.get_process_id(),tag]
	ck(not FileAccess.file_exists(app.save_directory.path_join("save.json")),"fresh isolated save only")
	ck(SaveStore.new(app.save_directory).save_state(state)==OK,"valid independent test save")
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false;root.add_child(app);await settle()
	ck(app.screen_name=="home","actual ready Yard")

func pick_map(n:int)->bool:
	if not await tap(app.screen.map_button):return false
	if not ck(app.screen_name=="map","actual Home→Map"):return false
	var m:Control=app.screen
	var chapter:int=GameData.stage(n).chapter
	if m.chapter!=chapter:
		var tab:Button
		for b:Button in m.chapter_buttons:
			if int(b.get_meta("chapter_id"))==chapter:tab=b;break
		if not await tap(tab):return false
	if not await tap(m.stage_buttons.get(n)):return false
	return ck(m.selected==n and m._field.texture!=null and root.get_visible_rect().grow(1).encloses(m.fight_button.get_global_rect()),"actual selected stage and wholly visible CTA")

func map_frame(n:int,lang:String,tag:String)->bool:
	var m:Control=app.screen
	var selected:TextureRect;var other:TextureRect
	for tile:TextureRect in m._info.find_children("*","TextureRect",true,false):
		var tex:=tile.texture as AtlasTexture
		if tex==null or tex.atlas==null:continue
		if tex.atlas.resource_path==expected_path and tex.region==expected_crop:
			var group:Control=tile.get_parent().get_parent()
			if group.accessibility_name.contains(OdLocale.text(GameData.foe("chau-chau").name)):
				selected=tile
		if tile.get_parent().get_parent().accessibility_name.contains(OdLocale.text(GameData.foe({41:"ran-nuoc",44:"bo",49:"doi-kho",50:"bu-nhin-rom",52:"cua-dong"}[n]).name)):other=tile
	if not ck(selected!=null and selected.is_visible_in_tree(),"actual named Châu chấu Map preview uses exact cropped dedicated atlas"):return false
	if not ck(other!=null and other.is_visible_in_tree(),"grasshopper alongside independently identified original opponent art"):return false
	var other_atlas:=other.texture as AtlasTexture
	var other_id:String={41:"ran-nuoc",44:"bo",49:"doi-kho",50:"bu-nhin-rom",52:"cua-dong"}[n]
	if not ck(other_atlas.atlas==SpriteDb.get_art(GameData.foe(other_id).art).idle.texture,"coexisting independent foe uses canonical atlas"):return false
	if n==44 and not ck((other_atlas.atlas==(selected.texture as AtlasTexture).atlas)==(expected_art=="beetle"),"real M44 Bọ and Châu identity, same art only on baseline"):return false
	var parent:=selected.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer:parent.ensure_control_visible(selected)
		parent=parent.get_parent()
	await settle()
	if not ck(root.get_visible_rect().grow(1).encloses(selected.get_global_rect()) and root.get_visible_rect().grow(1).encloses(m.fight_button.get_global_rect()),"grasshopper preview and primary CTA on-screen"):return false
	return await snapshot(tag+"-map",{"stage":n,"lang":lang,"phase":"map","grasshopper_preview":expected_path,"crop":rect_wire(expected_crop),"preview":rect_wire(selected.get_global_rect()),"foe_accessibility":selected.get_parent().get_parent().accessibility_name,"cta":rect_wire(m.fight_button.get_global_rect()),"other_foe_preview":other!=null,"other_foe_id":other_id,"other_foe_path":other_atlas.atlas.resource_path,"other_foe_crop":rect_wire(other_atlas.region),"other_foe_rect":rect_wire(other.get_global_rect())})

func grasshoppers(battle:Control)->Array:
	return battle.board.tokens.filter(func(t):return t.unit.roster_id=="chau-chau")

func tokens_actual(battle:Control,n:int)->bool:
	var exact:bool=true
	var expected:int=0
	for f:Dictionary in battle.stage.foes:
		if f.id=="chau-chau":expected+=1
	for t in battle.board.tokens:
		if t.unit.is_foe:
			var canonical:=GameData.foe(t.unit.roster_id)
			var a:=SpriteDb.get_art(canonical.art)
			exact=exact and t.unit.art==canonical.art and not t.art.is_empty() and t.art.idle.texture==a.idle.texture
	for t in grasshoppers(battle):
		exact=exact and t.unit.tag=="shell" and t.art.idle.texture.resource_path==expected_path and t.art.idle.texture.get_size()==Vector2(256,512) and t.art.idle.pivot==Vector2(64,119)
	return ck(exact and grasshoppers(battle).size()==expected and expected>0,"real M%d Board all foes retain proper source art; exactly %d grasshoppers"%[n,expected])

func board_meta(battle:Control,n:int,lang:String,phase:String)->Dictionary:
	var b:Control=battle.board
	var meta:Dictionary={"stage":n,"lang":lang,"phase":phase,"tick":battle.sim.tick,"board":rect_wire(b.get_global_rect()),"cell_px":b.cell_px,"loaded_path":b.background.resource_path,
		"grasshopper_tokens":grasshoppers(battle).map(func(t):return {"id":t.unit.id,"art":t.art.idle.texture.resource_path,"facing":t.direction,"frame":t._frame(t.art.idle),"clock_msec":t._clock,"shown_hp":t.shown_hp,"max_hp":t.unit.max_hp,"gauge":t.shown_gauge,"cell":t.shown_cell,"activity":t._act.get("style",""),"position":rect_wire(t.get_global_rect())}),
		"foes":b.tokens.filter(func(t):return t.unit.is_foe).map(func(t):return {"id":t.unit.roster_id,"art":t.unit.art,"hp":t.shown_hp,"cell":t.shown_cell}),
		"blocked_cells":battle.stage.get("blocked_cells",[]),"range_penalty":battle.stage.get("range_penalty",0)}
	return meta

func stage_frames(n:int,lang:String,px:Vector2i):
	root.size=px;await settle()
	if not ck(OdLocale.change(lang)==OK and OdLocale.language==lang and TranslationServer.get_locale()==lang,"requested exact locale"):return
	var state:=fixture(n);var p:=Player.new(state.player,func():return DAY)
	var form:=find_formation(n,p)
	if not ck(form.size()==p.squad_for_stage(n).size(),"real deterministic formation with actual grasshopper attack"):return
	state.formation.assign(form)
	var tag:="%s-%dx%d-m%d"%[lang,px.x,px.y,n]
	await mount(state,tag)
	var before:=digest();var disk:=save_sha()
	if not await pick_map(n):return
	if not await map_frame(n,lang,tag):return
	await esc()
	if not ck(app.screen_name=="home" and digest()==before and save_sha()==disk,"map back via real control, no progress mutation"):return
	if not await pick_map(n):return
	if not await tap(app.screen.fight_button):return
	var battle:BATTLE=app.battle
	if not ck(battle!=null and battle.stage.id==n,"actual fight CTA opens correct authored encounter"):return
	battle.finish_loading();battle.set_process(false);await settle()
	if not ck(battle.mode==BATTLE.Mode.SETUP and root.get_visible_rect().grow(1).encloses(battle.start_button.get_global_rect()) and digest()==before and save_sha()==disk,"native setup, full Start, no state mutation"):return
	if not tokens_actual(battle,n):return
	await snapshot(tag+"-setup",board_meta(battle,n,lang,"setup"))
	if not await tap(battle.start_button):return
	battle.skip_intro();battle.set_speed(1)
	var witnessed:Dictionary={}
	for i:int in 24000:
		battle._process(.025)
		if battle.mode!=BATTLE.Mode.FIGHT:break
		var tick:int=battle.sim.tick
		if tick>=3 and not witnessed.has("fight") and grasshoppers(battle).any(func(t):return t.shown_hp>0):
			await snapshot(tag+"-fight",board_meta(battle,n,lang,"fight"));witnessed.fight=tick
		if not witnessed.has("attack"):
			var attacking:=grasshoppers(battle).filter(func(t):return t.shown_hp>0 and str(t._act.get("style","")) in ["shove","bite","recoil","tap","scurry","toad_hop","swoop","flicker","slam","lunge"] and float(t._act.get("t",-1.0))>=0.0)
			if not attacking.is_empty():
				var actor:int=attacking[0].unit.id
				var events:=battle.sim.events.filter(func(e):return e.kind=="attack" and e.actor==actor)
				if not events.is_empty():
					var meta:=board_meta(battle,n,lang,"grasshopper-attack");meta.event_witness=events.back()
					await snapshot(tag+"-grasshopper-attack",meta);witnessed.attack=tick
		if witnessed.has("fight") and witnessed.has("attack"):break
		if i%450==0:await settle(1)
	ck(witnessed.has("fight") and witnessed.has("attack"),"all authentic visible mechanics captured M%d"%n)
	routes.append({"stage":n,"lang":lang,"px":[px.x,px.y],"formation":form,"observed":witnessed,"map_return":true,"setup_verified":true})
	app.free();app=null;await settle()

func run():
	var args:=OS.get_cmdline_user_args()
	headless_probe="--checks-only" in args
	if not guarded() or args.is_empty() or not args[0].is_absolute_path() or (DisplayServer.get_name()=="headless")!=headless_probe:
		printerr("FAIL CAPTURE: explicit isolated profile and matching native renderer/checks-only mode required");quit(2);return
	out_dir=args[0]
	if args.size()!=2 or args[1] not in ["beetle","chau-chau"]:quit(2);return
	expected_art=args[1]
	expected_path=GRASSHOPPER_PATH if expected_art=="chau-chau" else BASE_PATH
	if expected_art=="chau-chau":
		var first:Image=SpriteDb.get_art("chau-chau").idle.texture.get_image().get_region(Rect2i(0,0,128,128))
		var low:=Vector2i(128,128);var high:=Vector2i.ZERO
		for y:int in 128:
			for x:int in 128:
				if first.get_pixel(x,y).a8>=32:
					low=Vector2i(mini(low.x,x),mini(low.y,y));high=Vector2i(maxi(high.x,x+1),maxi(high.y,y+1))
		expected_crop=Rect2(Rect2i(low,high-low))
	else:expected_crop=Rect2(29,53,71,67)
	if not ck(GameData.foe("chau-chau").art==expected_art,"exact variant art"):quit(2);return
	if DirAccess.make_dir_recursive_absolute(out_dir)!=OK:quit(2);return
	OdLocale.preference_path="user://grasshopper-ground-locale.cfg"
	for setting:Array in [["vi",Vector2i(320,568)],["en",Vector2i(412,915)]]:
		for n:int in STAGES:
			await stage_frames(n,setting[0],setting[1])
	if is_instance_valid(app):app.free();await settle(3)
	ck(routes.size()==10 and frames_out.size()==40,"all ten routes ×4 actual native frames")
	var report:={"native_framebuffer":not headless_probe,"fixture":"Synthetic valid prior claims and deterministic legal formation; actual named Map/Board and unmodified event-driven battle presentation. No organic progress, phone performance, or forced actor facing claimed.","checks":checks,"failures":failed,"routes":routes,"screens":frames_out}
	var f:=FileAccess.open(out_dir.path_join("grasshopper-report.json"),FileAccess.WRITE)
	if f==null:failed+=1
	else:f.store_string(JSON.stringify(report,"\t"));f.close()
	print("GRASSHOPPER_CAPTURE ",("CHECKS_ONLY" if headless_probe else "NATIVE_FRAMEBUFFER")," checks=",checks," failures=",failed," routes=",routes.size()," captures=",frames_out.size())
	quit(0 if failed==0 else 1)
