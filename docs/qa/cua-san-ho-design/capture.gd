extends SceneTree
## Independent native gate for ordinary Cua San Hô, real scenes, disposable save only.
## Includes carefully identified component-only native facing and exact pixel sampling poses.
const MAIN=preload("res://ui/main.tscn")
const BATTLE=preload("res://ui/battle_screen.gd")
const Pacing=preload("res://tools/balance/pacing.gd")
const SpriteDb=preload("res://ui/sprite_db.gd")
const Preview=preload("res://ui/screens/foe_preview.gd")
const Token=preload("res://ui/unit_token.gd")
const BASE_ART="kiln-crab"
const NEW_ART="cua-san-ho"
const STAGES=[67,68,69,70,71,72,73,74,75]
const CONTROL_STAGES=[55,30]
const Board=preload("res://ui/board.gd")
const SPECIES=["cua-san-ho","cua-dong","cua-da","cua-gom"]
const BACKGROUNDS=[68,71,74]
const DAY="2026-12-27"
const FORMS=[[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[17,16,27,19,18],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,20,24],[19,17,15,29,25]]
var out_dir:String
var fixture_path:String
var earned_state: Dictionary
var app:Control
var failed:=0
var checks:=0
var headless_probe:=false
var expected_art:String
var expected_path:String
var expected_crop:Rect2
var component_frames:=0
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
	return not home.is_empty() and home.is_absolute_path() and home.get_file().begins_with("coral-design-") and ProjectSettings.globalize_path("user://").begins_with(home+"/")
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
	meta["file"]=file+".png";meta["physical_px"]=[root.size.x,root.size.y];meta["logical_canvas"]=rect_wire(root.get_visible_rect());meta["driver"]=DisplayServer.get_name();meta["canvas_scale"]=root.get_final_transform().get_scale();meta["canvas_offset"]=root.get_final_transform().origin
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
func fixture(_n:int)->Dictionary:
	# Old earned M90 read generated test save; no synthetic claim after M60.
	var state:=earned_state.duplicate(true)
	state.player.sound=false # disposable test clone, original earned bytes unchanged
	return state


func load_fixture()->bool:
	var path:="user://coral-design-source-%d"%OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(path)
	var target:=ProjectSettings.globalize_path(path.path_join("save.json"))
	if not ck(DirAccess.copy_absolute(fixture_path,target)==OK,"copy old actual earned M90 test fixture"):return false
	var store:=SaveStore.new(path)
	earned_state=store.load_state()
	return ck(store.last_load_status=="ok" and int(earned_state.player.claimed)==90 and "epilogue:bua-com-chung" in earned_state.player.seen,"actual valid read M90 earned state")

func mount(state:Dictionary,tag:String):
	if is_instance_valid(app):app.free();await settle(2)
	app=MAIN.instantiate();app.save_directory="user://coral-design-%d-%s"%[OS.get_process_id(),tag]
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
	var stage:Dictionary=Progression.stage_for_battle(n)
	var required:Dictionary={}
	for f:Dictionary in stage.foes:required[f.id]=true
	var seen:Dictionary={}
	var target:TextureRect
	for tile:TextureRect in m._info.find_children("*","TextureRect",true,false):
		var at:=tile.texture as AtlasTexture
		if at==null or at.atlas==null:continue
		var group:=tile.get_parent().get_parent()
		for key:String in required:
			if seen.has(key):continue
			var foe:=GameData.foe(key)
			var label:=OdLocale.text(foe.name)
			if group.accessibility_name==label or group.accessibility_name.begins_with(label+" ") or group.accessibility_name.begins_with(label+"×"):
				if not ck(at.atlas.resource_path==SpriteDb.get_art(foe.art).idle.texture.resource_path and at.region==Preview.BOUNDS[foe.art] and at.filter_clip, "native Map atlas/crop "+key):return false
				seen[key]={"path":at.atlas.resource_path,"crop":rect_wire(at.region),"box":rect_wire(tile.get_global_rect()),"actual_name":group.accessibility_name}
				if key==("cua-gom" if n==30 else ("cua-dong" if n==55 else "cua-san-ho")):target=tile
	if not ck(target!=null and seen.size()==required.size(),"native map accessible exact species, wanted %s got %s"%[required,seen]):return false
	var parent:=target.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer:parent.ensure_control_visible(target)
		parent=parent.get_parent()
	await settle()
	if not ck(root.get_visible_rect().grow(1).encloses(target.get_global_rect()) and root.get_visible_rect().grow(1).encloses(m.fight_button.get_global_rect()),"visible natural preview+CTA"):return false
	return await snapshot(tag+"-map",{"stage":n,"lang":lang,"phase":"map","foes":seen,"preview":rect_wire(target.get_global_rect()),"button":rect_wire(m.fight_button.get_global_rect())})

func target_tokens(b:Control)->Array:
	return b.board.tokens.filter(func(t):return t.unit.roster_id=="cua-san-ho")

func boardmeta(b:Control,phase:String)->Dictionary:
	var tokens:Array=[]
	for t in b.board.tokens:
		tokens.append({"id":t.unit.roster_id,"team":t.unit.is_foe,"art":t.art.idle.texture.resource_path,"shape":t.unit.tag,"box":rect_wire(t.get_global_rect()),"cell":t.shown_cell,"hp":t.shown_hp,"facing":t.direction,"frame":t._frame(t.art.idle),"clock":t._clock,"action":t._act.get("style",""),"action_t":t._act.get("t",0),"motion":t._move.get("style",""),"shield":t.shown_shield,"gauge":t.shown_gauge,"gust":t.shown_gust_index,"mirror":t.shown_mirror_side,"mirror_pending":t.shown_mirror_pending,"magnet":t.shown_magnet_armed})
	return {"stage":int(b.stage.id),"phase":phase,"tick":b.sim.tick,"board":rect_wire(b.board.get_global_rect()),"board_origin":[b.board.origin.x,b.board.origin.y],"cell_px":b.board.cell_px,"background":b.board.background.resource_path,"tokens":tokens,"goal":b.stage.goal,"conceal":b.stage.get("conceal_cells",[]),"posts":b.sim.stakes.duplicate(true)}

func stage_frames(n:int,lang:String,sz:Vector2i):
	root.size=sz;await settle()
	if not ck(OdLocale.change(lang)==OK and OdLocale.language==lang and TranslationServer.get_locale()==lang,"exact locale"):return
	var state:=fixture(n)
	var p:=Player.new(state.player,func():return DAY)
	var form:Array[int]=[]
	form.assign(FORMS[0].slice(0,p.squad_for_stage(n).size()))
	state.formation.assign(form)
	var tag:="%s-%dx%d-m%02d"%[lang,sz.x,sz.y,n]
	await mount(state,tag)
	var ds:=digest();var disk:=save_sha()
	if not await pick_map(n):return
	if not await map_frame(n,lang,tag):return
	await esc()
	if not ck(app.screen_name=="home" and digest()==ds and save_sha()==disk,"real Back, viewing stages doesn't advance save"):return
	if not await pick_map(n):return
	if not await tap(app.screen.fight_button):return
	var b:BATTLE=app.battle
	if not ck(b!=null and b.stage.id==n,"real battle CTA opens correct stage"):return
	b.finish_loading();b.set_process(false);await settle()
	if not ck(b.mode==BATTLE.Mode.SETUP and digest()==ds and save_sha()==disk,"real setup, no save changes"):return
	var expected=Array(b.stage.foes).filter(func(f):return f.id=="cua-san-ho").size()
	var h:=target_tokens(b)
	if not ck(h.size()==expected and (expected>0 or n in CONTROL_STAGES),"actual target instance count M%d"%n):return
	for t in b.board.tokens:
		if t.unit.is_foe:
			var canonical:=GameData.foe(t.unit.roster_id)
			if not ck(t.unit.art==canonical.art and t.art.idle.texture.resource_path==SpriteDb.get_art(canonical.art).idle.texture.resource_path,"actual instance references canonical atlas "+t.unit.roster_id):return
	for t in h:
		if not ck(t.unit.tag=="shell" and t.art.idle.texture.resource_path==expected_path,"ordinary shell ids art-only"):return
	if n==55:
		ck(b.board.tokens.any(func(t):return t.unit.roster_id=="cua-da" and t.art.idle.texture.resource_path=="res://assets/sprites/kiln-crab_idle.png"),"unchanged Cua Đá Cổ coexists")
		ck(b.board.tokens.any(func(t):return t.unit.roster_id=="cua-dong" and t.art.idle.texture.resource_path=="res://assets/sprites/cua-dong_idle.png"),"unchanged field crab coexists")
	if n==30:ck(b.board.tokens.any(func(t):return t.unit.roster_id=="cua-gom" and t.art.idle.texture.resource_path=="res://assets/sprites/kiln-crab_idle.png"),"unchanged Cua Gốm control")
	if n in [68,71,74]:ck(b.stage.goal=="hold" and not b.sim.stakes.is_empty(),"real hold posts")
	if n==75:ck(h.all(func(t):return t.shown_cell in b.stage.conceal_cells),"actual ordinary coral crabs spawn in existing conceal")
	if n in [67,68,69]:ck(b.stage.has("gust_pattern"),"existing gust unaffected")
	if n in [70,71,72]:ck(b.stage.has("mirror_actor"),"existing mirror unaffected")
	if n in [73,74,75]:ck(b.stage.has("magnet_actor"),"existing magnet unaffected")
	await snapshot(tag+"-setup",boardmeta(b,"setup"))
	if not await tap(b.start_button):return
	b.skip_intro();b.set_speed(1);var captured:=false
	var require_action:bool=n in STAGES
	var action_captured:=false
	var require_hazard:=n in [69,72,75]
	var hazard_captured:=false
	for i:int in 2400:
		b._process(.025)
		if b.mode!=BATTLE.Mode.FIGHT:break
		if not captured and b.sim.tick>=5 and b.board.tokens.any(func(t):return t.unit.roster_id==("cua-gom" if n==30 else ("cua-dong" if n==55 else "cua-san-ho")) and t.shown_hp>0):
			await snapshot(tag+"-fight",boardmeta(b,"fight"));captured=true
		if require_action and captured and not action_captured and target_tokens(b).any(func(t):return t.shown_hp>0 and ((not t._act.is_empty() and t._act.t>=0) or (not t._move.is_empty() and t._move.t>=0))):
			await snapshot(tag+"-action",boardmeta(b,"natural-reef-crab-action"));action_captured=true
		if require_hazard and captured and not hazard_captured and b.board.tokens.any(func(t):return t.shown_hp>0 and t.unit.is_foe and (t.shown_gust_index>=0 if n==69 else (t.shown_mirror_pending!=0 if n==72 else t.shown_magnet_armed))):
			await snapshot(tag+"-hazard",boardmeta(b,"natural-existing-hazard"));hazard_captured=true
		if captured and (not require_action or action_captured) and (not require_hazard or hazard_captured):break
	ck(captured,"actual active encounter at tick >=5")
	ck(not require_action or action_captured,"natural action or movement with live reef crab M%d"%n)
	ck(not require_hazard or hazard_captured,"natural existing boss hazard M%d"%n)
	routes.append({"stage":n,"lang":lang,"width":sz.x,"formation":form,"crabs":expected})
	app.free();app=null;await settle()

func components():
	# Disable game stretch for this fixture, so 34/48 physical pixels mean 34/48 physical pixels.
	# Only this separately-labelled fixture directs the existing UnitToken.face/advance API; main route untouched.
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(520,425);await settle()
	var models:Dictionary={}
	for n:int in [67,55,30]:
		var base:=fixture(n);var p:=Player.new(base.player,func():return DAY)
		var squad:=p.squad_for_stage(n);var formation:Array[int]=[];formation.assign(FORMS[0].slice(0,squad.size()))
		var sim:=DogBattle.create(Progression.stage_for_battle(n),formation,squad,Progression.foe_pm(n))
		for u:DogUnit in sim.units:
			if u.roster_id in SPECIES:models[u.roster_id]=u
	if not ck(models.size()==4,"actual ordinary reef M67, field and stone M55, ceramic M30 DogUnits"):return
	var dirs:=[Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]
	for idx:int in 3:
		for size_px:int in [34,48]:
			var bg:=TextureRect.new()
			bg.texture=Board.background_for(BACKGROUNDS[idx]);bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bg.size=Vector2(520,425);bg.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS;root.add_child(bg)
			var cells_info:Array=[]
			for ci:int in 4:
				var id:String=SPECIES[ci]
				var u:DogUnit=models[id];var art:=SpriteDb.get_art(u.art)
				var prev:=Preview.make(u.art,size_px+6);prev.position=Vector2(12,23+ci*95);bg.add_child(prev);prev.size=Vector2(size_px+6,size_px+6)
				await settle(2);ck((prev.get_child(0) as TextureRect).size==Vector2(size_px,size_px),"exact 34/48px inner sampled preview rectangle; exclude 3px panel padding")
				for d:int in 4:
					for fr:int in 2:
						var tok:=Token.new();bg.add_child(tok)
						var pos:=Vector2(72+(2*d+fr)*55,24+ci*95)
						tok.position=pos;tok.size=Vector2(size_px,size_px);tok.cell_px=size_px;tok.setup(u);tok.face(dirs[d])
						if id=="cua-san-ho" and expected_art==NEW_ART:
							var cycle:=0.0;for v in art.idle.ms:cycle+=float(v)
							var step:=float(art.idle.ms[0]) if fr==1 else 0.
							tok.advance(fposmod(step-fposmod(tok._clock,cycle),cycle),1)
							ck(tok._frame(tok.art.idle)==fr and tok.art.idle.pivot==Vector2(64,119) and Array(tok.art.idle.ms).map(func(v):return int(v))==[480,420],"real directed 480/420 clock + pivot for %s/%d"%[tok.direction,fr])
						else:
							var times:Array=Array(tok.art.idle.ms);var total:float=0
							for x in times:total+=float(x)
							var t:float=float(times[0]) if fr==1 and times.size()>1 else 0
							tok.advance(fposmod(t-fposmod(tok._clock,total),total),1)
						cells_info.append({"id":id,"direction":tok.direction,"frame":tok._frame(tok.art.idle),"rect":[pos.x,pos.y,size_px,size_px]})
			await settle(3)
			await snapshot("component-%s-%d"%[["coastal","ice","orbital"][idx],size_px],{"phase":"directed native production component on actual terrain texture (not live gameplay)","background":bg.texture.resource_path,"physical_cell":size_px,"physical_preview_inner":size_px,"rows":SPECIES,"along_row":"Map preview; unit down0,1; left0,1; right0,1; up0,1","cells":cells_info})
			component_frames+=1;bg.free();await settle()

func run():
	var args:=OS.get_cmdline_user_args();headless_probe="--checks-only" in args
	if args.size()<3 or not guarded() or not args[0].is_absolute_path() or (DisplayServer.get_name()=="headless")!=headless_probe or args[1] not in [BASE_ART,NEW_ART]:printerr("FAIL CAPTURE: invalid isolated profile/renderer/arguments");quit(2);return
	out_dir=args[0];expected_art=args[1];fixture_path=args[2];expected_path="res://assets/sprites/"+expected_art+"_idle.png"
	if DirAccess.make_dir_recursive_absolute(out_dir)!=OK or not ck(GameData.foe("cua-san-ho").art==expected_art,"source revision/actor match"):quit(2);return
	ck(GameData.foe("cua-gom").art==BASE_ART and GameData.foe("cua-da").art==BASE_ART and GameData.foe("cua-dong").art=="cua-dong","unchanged ceramic/Stone and field crab art")
	if not load_fixture():quit(2);return
	var total:=0
	for n:int in STAGES:total+=Array(Progression.stage_for_battle(n).foes).filter(func(f):return f.id=="cua-san-ho").size()
	ck(total==16,"16 canonical ordinary reef crab placements")
	OdLocale.preference_path="user://design-locale.cfg"
	for cfg:Array in [["vi",Vector2i(320,568)],["en",Vector2i(412,915)]]:
		for n:int in STAGES+CONTROL_STAGES:await stage_frames(n,cfg[0],cfg[1])
	if is_instance_valid(app):app.free();await settle(3)
	await components()
	ck(routes.size()==22 and component_frames==6 and frames_out.size()==96,"18 relevant plus4 unchanged controls x3 phases, 18 natural action, six hazard and six terrain components")
	var f:=FileAccess.open(out_dir.path_join("review.json"),FileAccess.WRITE)
	if f==null:failed+=1
	else:f.store_string(JSON.stringify({"native":not headless_probe,"checks":checks,"failed":failed,"routes":routes,"frames":frames_out},"\t"));f.close()
	print("CORAL-DESIGN ",("PROBE" if headless_probe else "ACTUAL_NATIVE")," checks=",checks," failed=",failed," routes=",routes.size()," screens=",frames_out.size())
	quit(0 if failed==0 else 1)
