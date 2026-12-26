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
func mount(state:Dictionary,tag:String):
	if is_instance_valid(app):app.free();await settle(2)
	app=MAIN.instantiate();app.save_directory="user://ground-capture-%d-%s"%[OS.get_process_id(),tag]
	ck(not FileAccess.file_exists(app.save_directory.path_join("save.json")),"do not overwrite save")
	ck(SaveStore.new(app.save_directory).save_state(state)==OK,"new isolated save fixture")
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false;root.add_child(app);await settle()
	ck(app.screen_name=="home","actual ready yard")

## Explicit English 320x568 first/replay CTA audit. Baseline can document a real
## pre-existing clipping failure without calling it a pass; final requires full hit area.
func run_cta(is_replay:bool,expected_temporary:bool,require_full:bool):
	root.size=Vector2i(320,568);await settle();OdLocale.change("en")
	var state:=fixture(62 if is_replay else 61)
	var tag:="en-320x568-m61-"+("replay" if is_replay else "frontier")
	await mount(state,tag)
	var before:=digest();var disk:=save_sha()
	if not await tap(app.screen.map_button):return
	if not ck(app.screen_name=="map","actual Home→Map M61"):return
	var m:Control=app.screen
	if int(m.chapter)!=7:
		var tab:Button=m.chapter_buttons[6]
		if not await tap(tab):return
	var b:Button=m.stage_buttons.get(61)
	if not await tap(b):return
	if not ck(m.selected==61 and m.chapter==7,"actual M61 selected"):return
	var has_temp:bool=m.route_status.text.contains("Temporary art")
	if not ck(has_temp==expected_temporary,"actual flag status"):return
	var r:Rect2=m.fight_button.get_global_rect()
	var canvas:Rect2=root.get_visible_rect()
	var center_visible:bool=canvas.has_point(r.get_center())
	var full:bool=canvas.encloses(r)
	var logical_min:bool=r.size.y>=55.9
	var meta:Dictionary={"scenario":tag,"stage":61,"phase":"map","replay":is_replay,"selected":int(m.selected),"temporary":has_temp,"cta":rect_wire(r),"viewport":rect_wire(canvas),"fully_visible":full,"center_visible":center_visible,"logical_56px_or_more":logical_min,"physical_cta_size":[r.size.x*320.0/canvas.size.x,r.size.y*568.0/canvas.size.y],"loaded_path":m._field.texture.resource_path}
	await snapshot(tag+"-map",meta.duplicate(true))
	if require_full:
		ck(full and logical_min and center_visible,"FINAL whole 56 logical px M61 CTA must be visible")
	var entered:=false
	if center_visible and m.fight_button.is_visible_in_tree() and not m.fight_button.disabled:
		if await tap(m.fight_button):
			entered=app.screen_name=="battle" and app.battle!=null and app.battle.stage.id==61
			ck(entered,"accessible actual pointer CTA enters authored M61")
			if entered:
				app.battle.finish_loading();app.battle.set_process(false);await settle()
				ck(app.battle.mode==BATTLE.Mode.SETUP and digest()==before and save_sha()==disk,"real setup and no state writes")
				await snapshot(tag+"-setup",{"scenario":tag,"stage":61,"phase":"setup","replay":is_replay,"loaded_path":app.battle.board.background.resource_path})
	if require_full:ck(entered,"FINAL pointer center enters M61 setup")
	meta["pointer_entered"]=entered
	meta["known_baseline_clipping"]=not full and not require_full
	routes.append(meta)
	app.free();app=null;await settle()
func run():
	var args:=OS.get_cmdline_user_args()
	headless_probe="--checks-only" in args
	if not guarded() or args.size()<2 or (DisplayServer.get_name()=="headless")!=headless_probe:
		printerr("FAIL: explicit isolated profile and actual renderer mode required");quit(2);return
	out_dir=args[1]
	var cfg:Variant=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not cfg is Dictionary or not cfg.has("temporary") or not cfg.has("require_full") or DirAccess.make_dir_recursive_absolute(out_dir)!=OK:quit(2);return
	OdLocale.preference_path="user://ground-capture-cta-locale.cfg"
	await run_cta(false,bool(cfg.temporary),bool(cfg.require_full))
	await run_cta(true,bool(cfg.temporary),bool(cfg.require_full))
	ck(routes.size()==2,"both first and replay actual cases")
	var report:={"native_framebuffer":not headless_probe,"fixture":"Constrained synthetic first/replay canonical save, actual Home→Map M61 and only real reachable pointer center; existing baseline clipping explicitly measured, final requires total visible.","checks":checks,"failures":failed,"routes":routes,"screens":frames_out}
	var f:=FileAccess.open(out_dir.path_join("cta-report.json"),FileAccess.WRITE)
	if f==null:failed+=1
	else:f.store_string(JSON.stringify(report,"\t"));f.close()
	print("CTA_CAPTURE ",("CHECKS_ONLY" if headless_probe else "NATIVE_FRAMEBUFFER")," checks=",checks," failures=",failed," routes=",routes.size()," captures=",frames_out.size())
	quit(0 if failed==0 else 1)
