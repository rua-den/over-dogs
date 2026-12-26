extends SceneTree
## Independent native visual fixture, not proof of organic progress/phone performance.
## CLI: --script /abs/capture_tower.gd -- /abs/output
## Use a unique XDG_DATA_HOME containing "ground-capture". Headless --checks-only is
## a strict probe, emits no PNG and cannot satisfy framebuffer acceptance.
const MAIN=preload("res://ui/main.tscn")
const BATTLE=preload("res://ui/battle_screen.gd")
const TOWER="res://assets/bg/ground-thap-den.webp"
const UiTheme=preload("res://ui/ui_theme.gd")
const TEAM=["vang","muc","bap","lap","milo"]
const FLOORS=[1,6,11,16,21,26,30]
const DAY="2026-12-24"
const FORMS=[[17,16,27,19,18],[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,20,24],[19,17,15,29,25]]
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
	return not home.is_empty() and home.is_absolute_path() and home.get_file().begins_with("tower-ground-capture-") and ProjectSettings.globalize_path("user://").begins_with(home+"/")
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
func fixture(floor_n:int,level:int=20,star:int=2)->Dictionary:
	var state:=SaveStore.default_state()
	var p:=Player.new(state.player,func():return DAY)
	for n:int in range(1,21):
		ck(p.claim_stage(n).ok,"synthetic valid claim M%d"%n)
		for e:Dictionary in p.unseen_epilogues():p.see("epilogue:"+e.id)
	p.claim_daily()
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.team.assign(TEAM)
	for id:String in TEAM:
		if not ck(p.state.dogs.has(id),"fixture owns "+id):continue
		p.state.dogs[id].level=level
		p.state.dogs[id].star=star
	p.state.tower_cleared=floor_n-1
	p.state.coins=(floor_n-1)*4+(floor_n-1)*floor_n/2
	p.state.treats=floori((floor_n-1)/5.0)
	p.state.name="Tower ground QA"
	p.state.sound=false
	p.state.imported=true
	p.refresh_day()
	state.speed=1
	state.formation.assign(FORMS[0])
	return state

# Search only legal owned levels/stars and formations. Witness the original
# simulator's real windup+sweep (no modified unit/encounter/event or forced result).
func select_fixture(floor_n:int)->Dictionary:
	var state:=fixture(floor_n)
	if floor_n not in [6,26,30]:return state
	var st:=Challenges.tower_stage(20,floor_n-1,floor_n)
	for level:int in [20,16,24,28,12,32]:
		for star:int in [2,1,3]:
			for id:String in TEAM:
				state.player.dogs[id].level=level
				state.player.dogs[id].star=star
			var p:=Player.new(state.player,func():return DAY)
			for form_raw:Array in FORMS:
				var form:Array[int]=[];form.assign(form_raw)
				var sim:=DogBattle.create(st,form,p.tower_squad(),int(st.foe_pm))
				if sim==null:continue
				var wind:=false;var sweep:=false;var progress:=false
				while sim.outcome=="":
					sim.step()
					progress=progress or int(sim.hold_ms[0])>0 or int(sim.hold_ms[1])>0
					wind=sim.events.any(func(e):return e.kind=="windup")
					sweep=sim.events.any(func(e):return e.kind=="sweep")
					if floor_n==6 and progress or (floor_n in [26,30] and wind and sweep):
						state.formation.assign(form)
						return state
	ck(false,"no legal deterministic fixture with required cue for floor %d"%floor_n)
	return {}

func mount(state:Dictionary,tag:String):
	if is_instance_valid(app):app.free();await settle(2)
	app=MAIN.instantiate()
	app.save_directory="user://tower-ground-capture-%d-%s"%[OS.get_process_id(),tag]
	ck(not FileAccess.file_exists(app.save_directory.path_join("save.json")),"new disposable save")
	ck(SaveStore.new(app.save_directory).save_state(state)==OK,"valid isolated fixture")
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false
	root.add_child(app);await settle()
	ck(app.screen_name=="home" and app.screen.tower_button!=null,"normal Home and unlocked M20 Tower")

func choose_floor(n:int)->bool:
	if not ck(app.screen_name=="tower","actual Tower screen"):return false
	var t:Control=app.screen
	if not await tap(t.floor_buttons.get(n)):return false
	# Final approved art: neither the old raw Vietnamese key nor its native
	# English translation may survive anywhere on the Tower screen.
	return ck(t.selected==n and t.primary_button.is_visible_in_tree()
		and root.get_visible_rect().grow(1).encloses(t.primary_button.get_global_rect()),
		"canonical floor selection and wholly on-screen CTA") and ck(temporary_notice_absent(t),
		"no stale temporary-arena label (raw or translated) after art approval")

func temporary_notice_absent(t:Control)->bool:
	var raw:="Sân tháp dùng nền tạm."
	var en:="The tower uses temporary art."
	for label:Label in t.find_children("*","Label",true,false):
		var authored:=label.text
		var shown:=String(label.tr(authored))
		if authored.contains(raw) or authored.contains(en) or shown.contains(raw) or shown.contains(en):
			return false
	return true

func selection_frame(n:int,lang:String,tag:String)->bool:
	var t:Control=app.screen
	if not ck(app.screen_name=="tower" and t.selected==n,"actual selected Tower page before battle"):return false
	var detail:Control=t._detail
	var status:Label=t._floor_status
	var parent:Node=detail.get_parent()
	var scroll:ScrollContainer
	while is_instance_valid(parent):
		if parent is ScrollContainer:
			scroll=parent
			break
		parent=parent.get_parent()
	if not ck(scroll!=null,"real Tower scroll host"):return false
	# Show the selected floor status rather than leaving the detail above the
	# fold after the user taps an older/high floor. The bottom CTA is pinned.
	scroll.ensure_control_visible(detail)
	await settle()
	var primary:Button=t.primary_button
	var expected:=OdLocale.text("Đánh lại tầng %d" if n<=int(app.player.state.tower_cleared) else "Đánh tầng %d",n)
	var canvas:=root.get_visible_rect().grow(1)
	if not ck(status.is_visible_in_tree() and scroll.get_global_rect().grow(1).encloses(status.get_global_rect())
		and canvas.encloses(status.get_global_rect()) and primary.is_visible_in_tree() and not primary.disabled
		and canvas.encloses(primary.get_global_rect()) and primary.text==expected
		and temporary_notice_absent(t),"selected floor detail and whole true CTA visible; no obsolete label"):return false
	return await snapshot(tag+"-tower",{"floor":n,"lang":lang,"phase":"tower_selection","selected_floor":t.selected,
		"status":status.text,"status_rect":rect_wire(status.get_global_rect()),"cta":primary.text,
		"cta_rect":rect_wire(primary.get_global_rect()),"temporary_notice_absent":true})

func open_tower_from_home(n:int)->bool:
	if not await tap(app.screen.map_button):return false
	if not ck(app.screen_name=="map" and app.screen.tower_button!=null,"actual Home→Map, M20 gate"):return false
	if not await tap(app.screen.tower_button):return false
	return await choose_floor(n)

func open_setup(n:int)->Control:
	if not await tap(app.screen.primary_button):return null
	var battle:Control=app.battle
	if not ck(battle!=null and battle.stage.id=="tower:%02d"%n and battle.stage.mode=="tower" and battle.stage==Challenges.tower_stage(20,app.player.state.tower_cleared,n),"actual canonical Tower battle %d"%n):return null
	battle.finish_loading();battle.set_process(false);await settle()
	if not ck(battle.mode==BATTLE.Mode.SETUP and battle.board.background.resource_path==TOWER and root.get_visible_rect().grow(1).encloses(battle.start_button.get_global_rect()),"native Tower plate and wholly on-screen Start"):return null
	return battle

func info(battle:Control,n:int,lang:String,phase:String)->Dictionary:
	var b:Control=battle.board
	var tex:Texture2D=b.background
	var factor:=maxf(b.size.x/tex.get_width(),b.size.y/tex.get_height())
	var region:=b.size/factor
	var meta:Dictionary={"floor":n,"lang":lang,"phase":phase,"rule":battle.stage.rule,"loaded_path":tex.resource_path,
		"board":rect_wire(b.get_global_rect()),"cell_px":b.cell_px,"crop":[(tex.get_width()-region.x)*.5,0.0,region.x,region.y],
		"tick":battle.sim.tick,"hold_ms":battle.sim.hold_ms.duplicate(),"danger_cells":b.danger_cells(),
		"tokens":b.tokens.map(func(t):return {"id":t.unit.roster_id,"foe":t.unit.is_foe,"pattern":t.unit.pattern,"hp":t.shown_hp,"max_hp":t.unit.max_hp,"gauge":t.shown_gauge,"shell":t.unit.shell,"windup":t.shown_windup,"cell":t.shown_cell})}
	if battle._hold_box.visible:
		meta["clock"]=battle._clock_label.text
	return meta

func setup_contract(battle:Control,n:int)->bool:
	match n:
		6:return ck(battle.stage.goal=="hold" and battle.sim.stakes.size()==3 and battle._hold_box.visible,"three real stakes and hold HUD")
		11:return ck(battle.sim.units.filter(func(u):return u.is_foe).all(func(u):return u.shell),"real floor11 armor")
		16:return ck(battle.sim.units.filter(func(u):return u.is_foe).all(func(u):return u.pattern=="weak"),"real floor16 weak targeting")
		21:return ck(battle._hold_box.visible and battle.stage.max_ticks==140 and battle._clock_label.text==OdLocale.text("Đèn tắt sau %s giây",UiTheme.seconds(140*DogBattle.TICK_MS)),"real 42s initial dusk timer")
		26,30:return ck(battle.board.tokens.filter(func(t):return t.unit.is_foe and t.unit.pattern=="boss").size()==2,"two authentic boss tokens")
	return true

func play_for_frames(battle:Control,n:int,lang:String,tag:String)->Dictionary:
	if not await tap(battle.start_button):return {}
	battle.skip_intro();battle.set_speed(1)
	var seen:Dictionary={}
	for i:int in 28000:
		battle._process(.025)
		if battle.mode==BATTLE.Mode.RESULT:break
		if battle.mode!=BATTLE.Mode.FIGHT:continue
		var tick:int=battle.sim.tick
		if tick>=3 and not seen.has("fight"):
			if n==21:
				ck(battle._clock_label.text==OdLocale.text("Đèn tắt sau %s giây",UiTheme.seconds(maxi(0,140-tick)*DogBattle.TICK_MS)),"live dusk clock after tick")
			await snapshot(tag+"-fight",info(battle,n,lang,"fight"));seen.fight=tick
		if n==6 and not seen.has("hold") and (battle.sim.hold_ms[0]>0 or battle.sim.hold_ms[1]>0):
			await snapshot(tag+"-hold",info(battle,n,lang,"hold"));seen.hold=tick
		if n in [26,30]:
			var b:Control=battle.board
			if not seen.has("windup") and not b.danger_cells().is_empty() and b.tokens.any(func(t):return t.shown_hp>0 and t.shown_windup) and battle.sim.events.any(func(e):return e.kind=="windup"):
				var meta:=info(battle,n,lang,"windup");meta.event_witness="windup"
				await snapshot(tag+"-windup",meta);seen.windup=tick
			if not seen.has("sweep") and not b._sweep_left.is_empty() and battle.sim.events.any(func(e):return e.kind=="sweep"):
				var meta:=info(battle,n,lang,"sweep");meta.event_witness="sweep"
				await snapshot(tag+"-sweep",meta);seen.sweep=tick
		if i%240==0:await settle(1)
		var wanted:=["fight","hold"] if n==6 else (["fight","windup","sweep"] if n in [26,30] else ["fight"])
		if wanted.all(func(k):return seen.has(k)) and n not in [1,30]:break
	ck(seen.has("fight") and (n!=6 or seen.has("hold")) and (n not in [26,30] or seen.has_all(["windup","sweep"])),"all required witnessed live cues floor %d"%n)
	return seen

func return_without_reward(battle:Control)->bool:
	# Actual menu controls: Leave fight → confirmation → Setup → Tower.
	if battle.mode==BATTLE.Mode.FIGHT:
		if not await tap(battle.back_button):return false
		if not ck(battle.confirm!=null,"real leave confirmation"):return false
		var leave:Button
		for b:Button in battle.confirm.find_children("*","Button",true,false):
			if b.text=="Rời trận":
				if ck(b.is_visible_in_tree() and b.can_auto_translate() and b.tr(b.text)==OdLocale.text("Rời trận"),"real visible localized leave control"):
					leave=b
				break
		if not await tap(leave):return false
		if not ck(battle.mode==BATTLE.Mode.SETUP,"return to setup on abort"):return false
	if battle.mode==BATTLE.Mode.SETUP:
		if not await tap(battle.back_button):return false
		return ck(app.screen_name=="tower","setup back to original Tower")
	if battle.mode==BATTLE.Mode.RESULT:
		if not await tap(battle.result_panel.list_button):return false
		return ck(app.screen_name in ["tower","tower_reward"],"real result return")
	return false

func completed_result(battle:Control,n:int,tag:String,lang:String)->bool:
	if not ck(battle.mode==BATTLE.Mode.RESULT and battle.sim.outcome in ["won","lost"],"actual engine terminal result floor %d"%n):return false
	var outcome:String=battle.sim.outcome
	await snapshot(tag+"-result",{"floor":n,"lang":lang,"phase":"result","outcome":outcome,"tick":battle.sim.tick})
	if not await tap(battle.result_panel.list_button):return false
	if app.screen_name=="tower_reward":
		if not await tap(app.screen.primary_button):return false
	return ck(app.screen_name=="tower","actual settlement route back to Tower")

func stage_frames(n:int,lang:String,px:Vector2i):
	root.size=px;await settle()
	if not ck(OdLocale.change(lang)==OK and OdLocale.language==lang and TranslationServer.get_locale()==lang,"requested actual native locale "+lang):return
	var state:=select_fixture(n)
	if state.is_empty():return
	var tag:="%s-%dx%d-f%02d"%[lang,px.x,px.y,n]
	await mount(state,tag)
	var before:=digest();var disk:=save_sha()
	if not await open_tower_from_home(n):return
	if not await selection_frame(n,lang,tag):return
	var battle:=await open_setup(n)
	if battle==null:return
	if not setup_contract(battle,n):return
	if not ck(digest()==before and save_sha()==disk,"selected Tower and setup do not mutate save"):return
	await snapshot(tag+"-setup",info(battle,n,lang,"setup"))
	if not await tap(battle.back_button):return
	if not ck(app.screen_name=="tower" and app.screen.selected==n and digest()==before and save_sha()==disk,"real setup back to Tower free of state writes"):return
	battle=await open_setup(n)
	if battle==null:return
	var seen:=await play_for_frames(battle,n,lang,tag)
	if seen.is_empty():return
	if n in [1,30]:
		if not await completed_result(battle,n,tag,lang):return
	else:
		if not await return_without_reward(battle):return
	routes.append({"floor":n,"lang":lang,"px":[px.x,px.y],"formation":state.formation,"fixture_level":state.player.dogs.vang.level,"fixture_star":state.player.dogs.vang.star,"observed":seen,"setup_and_return":true})
	# Floor 1 first-clear and replay are actually played; no invented receipt.
	if n==1:
		if not ck(app.player.state.tower_cleared>=1,"real floor1 clear required for replay"):return
		var replay_before:=digest();var replay_disk:=save_sha()
		if not await choose_floor(1):return
		battle=await open_setup(1)
		if battle==null:return
		var replay_seen:=await play_for_frames(battle,1,lang,tag+"-replay")
		if not await completed_result(battle,1,tag+"-replay",lang):return
		ck(not replay_seen.is_empty() and digest()==replay_before and save_sha()==replay_disk,"real replay is idempotent")
	app.free();app=null;await settle()

func run():
	var args:=OS.get_cmdline_user_args()
	headless_probe="--checks-only" in args
	if not guarded() or args.is_empty() or not args[0].is_absolute_path() or (DisplayServer.get_name()=="headless")!=headless_probe:
		printerr("FAIL CAPTURE: isolated profile and native X11 or explicit checks-only required");quit(2);return
	out_dir=args[0]
	if DirAccess.make_dir_recursive_absolute(out_dir)!=OK:quit(2);return
	OdLocale.preference_path="user://tower-ground-locale.cfg"
	for setting:Array in [["vi",Vector2i(320,568)],["en",Vector2i(412,915)]]:
		for n:int in FLOORS:
			await stage_frames(n,setting[0],setting[1])
	if is_instance_valid(app):app.free();await settle(3)
	ck(routes.size()==14,"seven real room routes at two requested sizes")
	ck(frames_out.size()==60,"exact 14 selected Tower screens plus 46 real battle/result frames")
	var report:={"native_framebuffer":not headless_probe,"fixture":"Synthetic valid claim and prior-clear watermark; permitted owned levels/star + deterministic legal formation; actual Godot combat steps, actual win/replay/non-reward return; not organic play or physical phone evidence","checks":checks,"failures":failed,"routes":routes,"screens":frames_out}
	var f:=FileAccess.open(out_dir.path_join("tower-report.json"),FileAccess.WRITE)
	if f==null:failed+=1
	else:f.store_string(JSON.stringify(report,"\t"));f.close()
	print("TOWER_CAPTURE ",("CHECKS_ONLY" if headless_probe else "NATIVE_FRAMEBUFFER")," checks=",checks," failures=",failed," routes=",routes.size()," captures=",frames_out.size())
	quit(0 if failed==0 else 1)
