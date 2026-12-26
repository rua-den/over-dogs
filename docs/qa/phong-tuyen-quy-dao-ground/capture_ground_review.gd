extends SceneTree
## Independent native visual fixture, not proof of organic progress/phone performance.
## CLI: --script res://.../capture_ground_review.gd -- /abs/config.json /abs/output
## Use a unique XDG_DATA_HOME containing "ground-capture". Headless --checks-only is
## a strict probe, emits no PNG and cannot satisfy framebuffer acceptance.
const MAIN=preload("res://ui/main.tscn")
const BATTLE=preload("res://ui/battle_screen.gd")
const Pacing=preload("res://tools/balance/pacing.gd")
const DAY="2026-12-24"
const FORMS=[[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[17,16,27,19,18],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,20,24],[19,17,15,29,25]]
var out_dir:String
var app:Control
var failed:=0
var checks:=0
var headless_probe:=false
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
	return not home.is_empty() and home.is_absolute_path() and home.contains("ground-capture") and ProjectSettings.globalize_path("user://").begins_with(home+"/")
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
func fixture(max_stage:int)->Dictionary:
	var state:=SaveStore.default_state();var p:=Player.new(state.player,func():return DAY)
	p.claim_daily()
	for n:int in range(1,max_stage):
		if n<=60:Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"synthetic canonical claim "+str(n))
		for e:Dictionary in p.unseen_epilogues():p.see("epilogue:"+e.id)
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.name="Ground QA";p.state.sound=false;p.state.imported=true;p.refresh_day()
	state.speed=1
	return state
func choose_formation(stage:int,p:Player,cues:Array)->Array[int]:
	var source:=Progression.stage_for_battle(stage);var choices:Array=FORMS.duplicate(true)
	var party:=p.squad_for_stage(stage);var rng:=RandomNumberGenerator.new();rng.seed=1996+stage
	for j:int in 160:
		var pool:=range(15,30);var f:Array[int]=[]
		for i in party.size():f.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
		choices.append(f)
	for candidate:Array in choices:
		var f:Array[int]=[];f.assign(candidate.slice(0,party.size()))
		var sim:=DogBattle.create(source,f,party,Progression.foe_pm(stage));sim.run()
		var observed:Dictionary={}
		for ev:Dictionary in sim.events:
			if ev.kind in ["split_warn","mirror_warn"]:observed[ev.kind]=true
			if ev.kind=="summon" and ev.effects.any(func(e):return e.kind=="spawn"):observed["summon"]=true
			if ev.kind=="scare" and ev.effects.any(func(e):return e.kind=="push"):observed["scare"]=true
			if ev.kind in ["windup","sweep","net_warn","net_surge","cable_warn","cable_strike","gust_warn","gust_release","mirror_rotate","magnet_warn","magnet_release"]:observed[ev.kind]=true
			if ev.effects.any(func(e):return e.get("source","")=="current"):observed["current"]=true
			if ev.kind=="split_release":
				observed["split_release"]=true
				if ev.effects.any(func(e):return e.kind=="spawn"):observed["spawn"]=true
		if cues.all(func(c):return observed.has(c)):return f
	return []
func mount(state:Dictionary,tag:String):
	if is_instance_valid(app):app.free();await settle(2)
	app=MAIN.instantiate();app.save_directory="user://ground-capture-%d-%s"%[OS.get_process_id(),tag]
	ck(not FileAccess.file_exists(app.save_directory.path_join("save.json")),"do not overwrite save")
	ck(SaveStore.new(app.save_directory).save_state(state)==OK,"new isolated save fixture")
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false;root.add_child(app);await settle()
	ck(app.screen_name=="home","actual ready yard")
func pick_map(stage:int,entry:Dictionary)->bool:
	if not await tap(app.screen.map_button):return false
	if not ck(app.screen_name=="map","Home→Map actual path"):return false
	var m:Control=app.screen
	var chapter:int=GameData.stage(stage).chapter
	if m.chapter!=chapter:
		var tab:Button
		for b:Button in m.chapter_buttons:
			if int(b.get_meta("chapter_id"))==chapter:tab=b;break
		if not await tap(tab):return false
	var node:Button=m.stage_buttons.get(stage)
	if not await tap(node):return false
	await settle()
	if not ck(m.selected==stage and node.is_visible_in_tree(),"actual selected map stage"):return false
	if not ck(m._field.texture!=null and m._field.texture.resource_path==entry.map,"expected live map asset binding"):return false
	var temp:bool=m.route_status.text.contains("Nền tạm") or m.route_status.text.contains("Temporary art")
	if not ck(temp==bool(entry.temporary),"map temporary status truth"):return false
	if not ck(root.get_visible_rect().grow(1).encloses(m.fight_button.get_global_rect()),"whole map CTA inside actual canvas"):return false
	return true
func stage_frames(entry:Dictionary,max_stage:int,surface:Dictionary):
	var n:int=entry.id;var lang:String=surface.lang;var px:Vector2i=Vector2i(surface.px[0],surface.px[1])
	root.size=px;await settle();OdLocale.change(lang)
	var state:=fixture(max_stage)
	var p:=Player.new(state.player,func():return DAY)
	var cues:Array=entry.get("cues",[])
	var form:=choose_formation(n,p,cues)
	if not ck(form.size()==p.squad_for_stage(n).size(),"legal real battle with required cues/formation M"+str(n)):return
	state.formation.assign(form)
	var tag:="%s-%dx%d-m%d"%[lang,px.x,px.y,n]
	await mount(state,tag)
	if not ck(app.screen_name=="home" and app.screen!=null,"normal ready home surface"):return
	var before:=digest();var disk:=save_sha()
	if not await pick_map(n,entry):return
	var m:Control=app.screen
	await snapshot(tag+"-map",{"stage":n,"lang":lang,"phase":"map","loaded_path":entry.map,"tint":m._field.modulate.to_html(),"field":rect_wire(m._field.get_global_rect()),"scroll":m.trail_scroll.scroll_vertical,"map_window":rect_wire(m._map_window.get_global_rect()),"cta":rect_wire(m.fight_button.get_global_rect()),"temporary":entry.temporary})
	await esc()
	if not ck(app.screen_name=="home" and digest()==before and save_sha()==disk,"Escape from map returns yard without save changes"):return
	if not await pick_map(n,entry):return
	if not await tap(app.screen.fight_button):return
	var battle:BATTLE=app.battle
	if not ck(battle!=null and battle.stage.id==n,"actual CTA entered correct stage M"+str(n)):return
	battle.finish_loading();battle.set_process(false);await settle()
	if not ck(battle.mode==BATTLE.Mode.SETUP and battle.board.background.resource_path==entry.board,"actual native setup and exact plate binding"):return
	var board:Control=battle.board
	var tex:Texture2D=board.background
	var scale_to:=maxf(board.size.x/tex.get_width(),board.size.y/tex.get_height());var region:=board.size/scale_to
	var board_meta:Dictionary={"stage":n,"lang":lang,"loaded_path":entry.board,"crop":[(tex.get_width()-region.x)*.5,0.0,region.x,region.y],"board":rect_wire(board.get_global_rect()),"cell_px":board.cell_px,"blocked_cells":battle.stage.get("blocked_cells",[]),"conceal_cells":battle.stage.get("conceal_cells",[]),"range_penalty":battle.stage.get("range_penalty",0),"current_cells":battle.stage.get("current_cells",[]),"light_cells":battle.stage.get("light_cells",[]),"cable_poles":battle.stage.get("cable_poles",[]),"gust_pattern":battle.stage.get("gust_pattern",[]),"mirror_actor":battle.stage.get("mirror_actor",""),"mirror_initial_side":battle.stage.get("mirror_initial_side",0),"magnet_actor":battle.stage.get("magnet_actor",""),"magnet_anchor":battle.stage.get("magnet_anchor",-1),"magnet_radius":battle.stage.get("magnet_radius",0)}
	var meta:=board_meta.duplicate();meta.merge({"phase":"setup","cta":rect_wire(battle.start_button.get_global_rect()),"split_markers":board.split_marker_cells()},true)
	if not ck(root.get_visible_rect().grow(1).encloses(battle.start_button.get_global_rect()) and digest()==before and save_sha()==disk,"setup CTA wholly on screen, no progress/reward mutation"):return
	await snapshot(tag+"-setup",meta)
	if not await tap(battle.start_button):return
	battle.skip_intro();battle.set_speed(1)
	var witnessed:Dictionary={}
	var pending:Array=cues.duplicate();var count0:int=battle.sim.units.size()
	for i:int in 20000:
		battle._process(.025)
		if battle.mode!=BATTLE.Mode.FIGHT:break
		var tick:int=battle.sim.tick
		if tick>=3 and not witnessed.has("fight"):
			meta=board_meta.duplicate();meta.merge({"phase":"fight","tick":tick,"split_markers":board.split_marker_cells(),"warning_cells":board.split_warning_cells()},true)
			await snapshot(tag+"-fight",meta);witnessed["fight"]=tick
		for cue:String in pending.duplicate():
			var actual:=false
			if cue=="split_warn":actual=not board.split_warning_cells().is_empty()
			if cue=="mirror_warn":actual=board.tokens.any(func(t):return t.shown_mirror_pending!=0)
			if cue=="split_release":actual=board.tokens.any(func(t):return t.shown_split_used)
			if cue=="spawn":actual=board.tokens.size()>count0
			if cue=="summon":actual=board.tokens.size()>count0
			if cue=="scare":actual=battle.sim.events.any(func(e):return e.kind=="scare" and e.effects.any(func(q):return q.kind=="push"))
			if cue=="windup":actual=board.tokens.any(func(t):return t.shown_windup)
			if cue=="sweep":actual=not board._sweep_left.is_empty()
			if cue=="net_warn":actual=board.tokens.any(func(t):return t.shown_net_column>=0 and t.shown_hp>0)
			if cue=="net_surge":actual=not board._sweep_left.is_empty()
			if cue=="cable_warn":actual=board.tokens.any(func(t):return t.shown_cable_armed and t.shown_hp>0)
			if cue=="cable_strike":actual=not board._sweep_left.is_empty()
			if cue=="gust_warn":actual=board.tokens.any(func(t):return t.shown_gust_index>=0 and t.shown_hp>0)
			if cue=="gust_release":actual=not board._sweep_left.is_empty()
			if cue=="magnet_warn":actual=not board.magnet_warning_cells().is_empty()
			if cue=="magnet_release":
				for ev:Dictionary in battle.sim.events:
					if ev.kind!="magnet_release":continue
					for effect:Dictionary in ev.effects:
						if effect.kind=="magnet_armed" and int(effect.to)==0 and board.tokens.any(func(t):return t.unit.id==int(effect.unit) and not t.shown_magnet_armed):actual=true;break
			if cue=="mirror_rotate":
				for ev:Dictionary in battle.sim.events:
					if ev.kind!="mirror_rotate":continue
					for effect:Dictionary in ev.effects:
						if effect.kind=="mirror_side" and board.tokens.any(func(t):return t.unit.id==int(effect.unit) and t.shown_mirror_side==int(effect.to) and t.shown_mirror_pending==0):actual=true;break
			if cue=="current":
				for event:Dictionary in battle.sim.events:
					for effect:Dictionary in event.effects:
						if effect.get("source","")=="current" and board.tokens.any(func(t):return t.unit.id==int(effect.unit) and t.shown_cell==int(effect.to)):
							actual=true;break
			var ev_kind: String="split_release" if cue=="spawn" else cue
			if not actual:continue
			if cue!="current" and not battle.sim.events.any(func(e):return e.kind==ev_kind):continue
			meta=board_meta.duplicate();meta.merge({"phase":cue,"tick":tick,"split_markers":board.split_marker_cells(),"warning_cells":board.split_warning_cells(),"visible_tokens":board.tokens.size(),"event_witness":ev_kind,"sweep_cells":board._sweep_left.keys(),"danger_cells":board.danger_cells(),"magnet_warning_cells":board.magnet_warning_cells()},true)
			await snapshot(tag+"-"+cue,meta);witnessed[cue]=tick;pending.erase(cue)
		if witnessed.has("fight") and pending.is_empty():break
		if i%450==0:await settle(1)
	ck(witnessed.has("fight") and pending.is_empty(),"all required real dynamic overlays captured M"+str(n)+" missing "+str(pending))
	routes.append({"stage":n,"lang":lang,"px":[px.x,px.y],"formation":form,"observed":witnessed,"escaped_to_yard":true,"setup_verified":true})
	app.free();app=null;await settle()
func run():
	var args:=OS.get_cmdline_user_args()
	headless_probe="--checks-only" in args
	if not guarded() or args.size()<2 or (DisplayServer.get_name()=="headless")!=headless_probe:
		printerr("FAIL: explicit isolated profile and appropriate real renderer/checks-only mode required");quit(2);return
	if not args[0].is_absolute_path() or not args[1].is_absolute_path():quit(2);return
	var cfg:Variant=JSON.parse_string(FileAccess.get_file_as_string(args[0]));out_dir=args[1]
	if not cfg is Dictionary or not cfg.has("stages") or not cfg.has("surfaces") or DirAccess.make_dir_recursive_absolute(out_dir)!=OK:quit(2);return
	OdLocale.preference_path="user://ground-capture-locale.cfg"
	var max_stage:int=0
	for entry:Dictionary in cfg.stages:max_stage=maxi(max_stage,int(entry.id))
	for surface:Dictionary in cfg.surfaces:
		for entry:Dictionary in cfg.stages:
			await stage_frames(entry,max_stage,surface)
	if is_instance_valid(app):app.free();await settle(3)
	ck(routes.size()==cfg.stages.size()*cfg.surfaces.size(),"all configured routes actually completed")
	var report:={"native_framebuffer":not headless_probe,"fixture":"Synthetic sequential claims and constrained party from engine; actual unmodified map and combat presentation with legal deterministic formation; no organically played progression claimed","checks":checks,"failures":failed,"routes":routes,"screens":frames_out}
	var f:=FileAccess.open(out_dir.path_join("ground-report.json"),FileAccess.WRITE)
	if f==null:failed+=1
	else:f.store_string(JSON.stringify(report,"\t"));f.close()
	print("GROUND_CAPTURE ",("CHECKS_ONLY" if headless_probe else "NATIVE_FRAMEBUFFER")," checks=",checks," failures=",failed," routes=",routes.size()," captures=",frames_out.size())
	quit(0 if failed==0 else 1)
