extends SceneTree
## Real native MainScene, legal disclosed synthetic prior claims M4/M8/M49/M59;
## M84/M83 use the archived generated M86 earned fixture, never a user save.
const MAIN=preload("res://ui/main.tscn")
const BATTLE=preload("res://ui/battle_screen.gd")
const Pacing=preload("res://tools/balance/pacing.gd")
const STAGES=[4,8,49,59,84,83]
const DAY="2026-12-28"
var evidence: Array=[]
var routes: Array=[]
var coverage: Dictionary={}
var checks:=0
var fails:=0
var native:=false
var candidate:=false
var out_dir:String
var old_save:String
var app:Control
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:fails+=1;printerr("FAIL CAPTURE: ",msg)
	return ok
func settle(n:=3):
	for i:int in n:await process_frame

func shot(name:String,b:BATTLE,phase:String):
	var was:=b.is_processing();b.set_process(false)
	await settle(3)
	var meta:Dictionary={"file":name+".png" if native else "NOT_RUN","stage":b.stage.id,"phase":phase,"tick":b.sim.tick,"cell_px":b.board.cell_px,"driver":DisplayServer.get_name(),"physical_size":[root.size.x,root.size.y]}
	meta["clock"]=b._clock_label.text
	meta["hold_ms"]=Array(b.sim.hold_ms)
	meta["glyphs"]=[]
	for s:Dictionary in b.sim.stakes:
		var kind:=stake_kind(s);var pos:=b.board.cell_position(int(s.cell))+b.board.get_global_rect().position
		var token_ids:=b.board.tokens.filter(func(t):return t.shown_cell==int(s.cell) and t.shown_hp>0).map(func(t):return t.unit.id)
		var g:={"cell":s.cell,"owner":s.owner,"contested":s.contested,"kind":kind,"cell_rect":[pos.x,pos.y,b.board.cell_px,b.board.cell_px],"actors":token_ids}
		if candidate and b.stage.goal=="hold":
			var rect:Rect2=b.board.call("_stake_glyph_rect",int(s.cell));rect.position+=b.board.get_global_rect().position
			g["glyph_rect"]=[rect.position.x,rect.position.y,rect.size.x,rect.size.y]
			g["accessible"]=b.board.cell_buttons[int(s.cell)].accessibility_name
			var expected: String = {"neutral":"Cọc trống","ally":"Đàn giữ","foe":"Quái giữ","contested":"Cọc tranh chấp"}[kind]
			ck(String(g.accessible).contains(OdLocale.text(expected)),"accessibility exact at rendered actual stake state incl paused sample")
		meta.glyphs.append(g)
	meta["tokens"]=b.board.tokens.map(func(t):return {"id":t.unit.id,"cell":t.shown_cell,"hp":t.shown_hp,"art":t.unit.art,"direction":t.direction})
	if native:
		await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image();var path:=out_dir.path_join(meta.file)
		ck(im.get_size()==root.size and not im.is_empty(),"authentic framebuffer size")
		ck(im.save_png(path)==OK,"save png")
		meta["sha256"]=FileAccess.get_sha256(path)
		print("FRAME ",name," ",meta.sha256)
	evidence.append(meta);b.set_process(was)

func stake_kind(s:Dictionary)->String:
	if s.contested:return "contested"
	if s.owner==null:return "neutral"
	return String(s.owner)

func mount(n:int,tag:String):
	if is_instance_valid(app):app.free();await settle()
	app=MAIN.instantiate()
	app.save_directory="user://p023-visual-%s-%d"%[tag,OS.get_process_id()]
	ck(not FileAccess.file_exists(app.save_directory.path_join("save.json")),"private fresh fixture path")
	if n>=83:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(app.save_directory))
		ck(DirAccess.copy_absolute(old_save,ProjectSettings.globalize_path(app.save_directory.path_join("save.json")))==OK,"actual archived M86 fixture copy")
	else:
		var state:=SaveStore.default_state();var p:=Player.new(state.player,func():return DAY)
		p.claim_daily()
		for j:int in range(1,n):
			Pacing.spend(p,{})
			ck(p.claim_stage(j).ok,"synthetic prior valid receipt %d"%j)
			for e:Dictionary in p.unseen_epilogues():p.see("epilogue:"+e.id)
			for id:String in p.unseen_stories():p.see("story:"+id)
		p.state.name=GameData.dog(p.starter_id()).name;p.state.sound=false;p.state.imported=true;p.refresh_day()
		state.formation.assign([22,16,18,25,29]);state.speed=1
		ck(SaveStore.new(app.save_directory).save_state(state)==OK,"isolated prior save")
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false
	root.add_child(app);await settle()
	ck(app.player.state.claimed>=n-1 and app.max_open_stage()>=n,"actual valid restored state unlocks target")

func tap(button:Button):
	await settle()
	var at:=button.get_global_rect().get_center()
	if not ck(button.is_visible_in_tree() and not button.disabled and root.get_visible_rect().has_point(at),"button visible, usable"):return
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=at;e.pressed=true
	root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true)
	await settle()

func run_stage(n:int,setting:String):
	print("ROUTE ",setting," M",n)
	var tag:=setting+"-m%d"%n
	await mount(n,tag)
	app.open_stage(n)
	await settle(3)
	var b:BATTLE=app.battle
	if not ck(b!=null and b.stage.id==n,"actual campaign stage open"):return
	b.finish_loading();await settle(5)
	if not ck(b.mode==BATTLE.Mode.SETUP and b.sim!=null,"actual native setup"):return
	if b.stage.goal=="paired_repair":
		await shot(tag+"-setup",b,"unrelated paired repair unchanged")
		routes.append({"stage":n,"paired_reference":true})
		app.free();app=null;await settle();return
	if not ck(b.stage.goal=="hold" and b.sim.stakes.size()==3 and not b.start_button.disabled,"actual classic hold setup"):
		return
	for s:Dictionary in b.sim.stakes:
		ck(stake_kind(s)=="neutral","neutral setup actual")
		if candidate:
			ck(b.board.cell_buttons[int(s.cell)].accessibility_name.contains(OdLocale.text("Cọc trống")),"accessible neutral")
	coverage.neutral=int(coverage.get("neutral",0))+3
	await shot(tag+"-setup",b,"setup")
	# Look at one real dog inspector, preserving Start and compact board.
	b.tap_cell(b.formation[0]);await settle()
	if b.board.card.visible:
		await shot(tag+"-inspector",b,"inspector")
	b.tap_cell(b.formation[0]);await settle()
	await tap(b.start_button)
	if not ck(b.mode==BATTLE.Mode.FIGHT,"actual pointer start"):return
	b.skip_intro();b.set_speed(1)
	if not native:b.set_process(false)
	var seen:Dictionary={}
	var occupied_seen:=false
	for i:int in 20000:
		if native:await process_frame
		else:b._process(1.0/60.)
		if b.mode!=BATTLE.Mode.FIGHT:break
		var found:Array=[]
		for slot:Dictionary in b.sim.stakes:
			var kind:=stake_kind(slot);coverage[kind]=int(coverage.get(kind,0))+1
			if kind!="neutral" and not seen.has(kind):
				seen[kind]=b.sim.tick;found.append(kind)
			if candidate:
				ck(b.board.call("_stake_glyph_kind",slot)==kind,"glyph maps actual state")
		if not found.is_empty():
			for state:String in found:
				await shot(tag+"-"+state,b,"actual "+state)
		if not occupied_seen and b.board.tokens.any(func(t):
			return t.shown_hp>0 and b.sim.stakes.any(func(s):return s.cell==t.shown_cell)) and b.sim.tick>=3:
			occupied_seen=true;await shot(tag+"-occupied",b,"actual unit over stake")
		if seen.has("foe") and seen.has("ally") and seen.has("contested") and occupied_seen:break
	ck(seen.size()>0 and occupied_seen,"actual natural stake state and occupied frame")
	routes.append({"stage":n,"seen":seen,"occupied":occupied_seen})
	app.free();app=null;await settle(4)

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=4 or not OS.get_environment("XDG_DATA_HOME").get_file().begins_with("p023-native-"):
		printerr("Explicit native-disposable profile args");quit(2);return
	out_dir=args[0];old_save=args[1];candidate=args[2]=="after";native=DisplayServer.get_name()!="headless"
	var setting:=args[3];var locale:="vi" if setting.begins_with("vi") else "en";root.size=Vector2i(320,568) if setting.ends_with("320") else Vector2i(412,915)
	DirAccess.make_dir_recursive_absolute(out_dir)
	OdLocale.preference_path="user://p023-locale.cfg"
	ck(OdLocale.change(locale)==OK,"locale")
	for n:int in STAGES:await run_stage(n,setting)
	ck(routes.size()==STAGES.size() and coverage.has_all(["neutral","ally","foe","contested"]),"actual stages and all four ownership states")
	var f:=FileAccess.open(out_dir.path_join("report.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify({"native":native,"candidate":candidate,"checks":checks,"failed":fails,"coverage":coverage,"routes":routes,"frames":evidence},"\t"));f.close()
	print("P023_VISUAL ",("ACTUAL_NATIVE" if native else "PROBE")," checks=",checks," failed=",fails," routes=",routes.size()," frames=",evidence.size()," coverage=",coverage)
	quit(0 if fails==0 else 1)
