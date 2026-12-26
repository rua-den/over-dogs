extends SceneTree
## Reproduce true fresh onboarding using the actual visible native controls.
## No seeded/progression save, no forced screen, no direct coach skips, no forged outcome.
const MAIN=preload("res://ui/main.tscn")
const BATTLE=preload("res://ui/battle_screen.gd")
var app:Control
var checks:=0
var failures:=0
var cases:Array=[]
var out:=""
var probe:=false
var tag:=""
var steps:Array=[]
var touch:=false
var intro_only:=false
func _initialize():run.call_deferred()
func ck(ok:bool,reason:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL FRESH ",tag," ",reason)
	return ok
func settle(n:=5):
	for i:int in n:await process_frame
func wire(r:Rect2)->Array:return [r.position.x,r.position.y,r.size.x,r.size.y]
func state_step(name:String,extra:Dictionary={}):
	var row:Dictionary={"step":name,"screen":app.screen_name,"claimed":app.player.state.claimed,"name":app.player.state.name,"starter":app.player.starter_id(),"seen":app.player.state.seen.duplicate(),"extra":extra}
	steps.append(row);print("STEP ",tag," ",name," ",JSON.stringify(row))
func snap(name:String):
	if probe:return
	await settle(2);await RenderingServer.frame_post_draw
	var tex:=root.get_texture()
	if not ck(tex!=null,"actual framebuffer texture"):return
	var im:=tex.get_image()
	if not ck(im!=null and not im.is_empty() and im.get_size()==root.size,"actual framebuffer pixel dimensions"):return
	var colors:Dictionary={}
	for y:int in range(0,im.get_height(),8):
		for x:int in range(0,im.get_width(),8):colors[im.get_pixel(x,y).to_rgba32()]=true
	if not ck(colors.size()>24,"actual nonblank native framebuffer"):return
	var file:=out.path_join(tag+"-"+name+".png")
	ck(im.save_png(file)==OK,"save actual native framebuffer")
	print("FRAME ",file.get_file()," ",FileAccess.get_sha256(file))
func pointer(at:Vector2)->bool:
	if not ck(root.get_visible_rect().has_point(at),"reachable actual pointer "+str(at)):return false
	if touch:
		# Parse a native touch through Input so the engine itself performs its
		# normal touchscreen→mouse emulation. Do not also manually click.
		var e:=InputEventScreenTouch.new();e.index=0;e.position=root.get_final_transform()*at;e.pressed=true
		Input.parse_input_event(e);await settle(2)
		e=e.duplicate();e.pressed=false;Input.parse_input_event(e);await settle()
	else:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=at;e.pressed=true
		root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true);await settle()
	return true
func tap(b:Control,label:String)->bool:
	if not ck(is_instance_valid(b),"missing control "+label):return false
	# Wait only for an intentional Intro transition. All other disabled actions
	# remain a test failure, and the strict regression probes rapid input.
	if app.screen_name=="intro" and b==app.screen.primary_button and b is BaseButton:
		var until:=Time.get_ticks_msec()+1000
		while b.disabled and Time.get_ticks_msec()<until:await process_frame
	var p:=b.get_parent()
	while is_instance_valid(p):
		if p is ScrollContainer:p.ensure_control_visible(b)
		p=p.get_parent()
	await settle()
	var rect:=b.get_global_rect()
	var valid:bool=b.is_visible_in_tree() and (not b is BaseButton or not b.disabled) and root.get_visible_rect().grow(1).encloses(rect)
	if not ck(valid,label+" whole reachable native control "+str(rect)+" in "+str(root.get_visible_rect())):
		await snap("fail-"+label);return false
	return await pointer(rect.get_center())
func key(k:Key,u:int=0,ctrl:bool=false):
	var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.unicode=u;e.ctrl_pressed=ctrl;e.pressed=true
	root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true);await settle(2)
func cell(b:BATTLE,n:int)->bool:
	if not ck(n>=15 and n<30,"coached actual legal player cell "+str(n)):return false
	var at:=b.board.global_position+b.board.centre(n)
	return await pointer(at)
func route(starter:String,lang:String,px:Vector2i)->bool:
	tag="%s-%dx%d-%s-%s"%[lang,px.x,px.y,starter,"touch" if touch else "mouse"];steps=[]
	root.size=px;await settle()
	# New, never-existent locale/save path for each case; no seed or prior claims.
	OdLocale.preference_path="user://fresh-onboarding-"+tag+"-locale.cfg"
	var dir:="user://fresh-onboarding-%d-%s"%[OS.get_process_id(),tag]
	if not ck(not FileAccess.file_exists(dir.path_join("save.json")) and not DirAccess.dir_exists_absolute(dir),"truly fresh save directory"):return false
	app=MAIN.instantiate();app.save_directory=dir;app.playtest_enabled=true;app.bench_enabled=false
	root.add_child(app);await settle()
	if not ck(app.screen_name=="intro" and app.screen.step==0 and app.player.state.claimed==0 and app.player.state.name=="","default fresh actual main/intro"):return false
	state_step("fresh");await snap("01-starter")
	if not await tap(app.screen.language_buttons[lang],"language"):return false
	if not ck(OdLocale.language==lang and app.screen.step==0,"actual language control"):return false
	if not await tap(app.screen._choices[starter],"starter"):return false
	if not ck(app.screen._chosen==starter,"actual selected starter"):return false
	if not await tap(app.screen.name_edit,"name-focus"):return false
	await key(KEY_A,0,true)
	await key(KEY_Q,81);await key(KEY_A,65)
	if not ck(app.screen.name_edit.text=="QA","actual name entered through keyboard input "+app.screen.name_edit.text):return false
	await snap("02-name")
	if not await tap(app.screen.primary_button,"adopt"):return false
	if not ck(app.screen_name=="intro" and app.screen.step==1 and app.player.starter_id()==starter and app.player.state.name=="QA" and app.player.state.team==[starter],"actual adopted and named starter"):return false
	state_step("adopt");await snap("03-feed")
	if not await tap(app.screen.primary_button,"feed"):return false
	if not ck(app.screen_name=="intro" and app.screen.step==2 and app.player.state.seen.has("fed"),"actual feed once and step3"):return false
	state_step("feed");await snap("04-lesson")
	# Prove the same actual profile on disk; no named/fed fixture or overridden screen.
	var persisted:=SaveStore.new(dir).load_state()
	if not ck(persisted.player.name=="QA" and persisted.player.starter==starter and persisted.player.seen.has("fed"),"actual named/fed save persisted"):return false
	if not await tap(app.screen.primary_button,"lesson-map"):return false
	if not ck(app.screen_name=="map" and app.screen.lesson and app.screen.selected==1 and app.screen.fight_button.disabled,"actual tutorial Map must choose stage"):return false
	state_step("map");await snap("05-map")
	if not await tap(app.screen.stage_buttons[1],"stage1"):return false
	if not ck(app.screen.selected==1 and not app.screen.fight_button.disabled,"actual stage node unlocks formation CTA"):return false
	await snap("06-map-selected")
	if intro_only:
		# Restart the exact newly written profile. Resume through actual Intro→Map.
		app.free();app=null;await settle(3)
		app=MAIN.instantiate();app.save_directory=dir;app.playtest_enabled=true;app.bench_enabled=false;root.add_child(app);await settle()
		if not ck(app.screen_name=="intro" and app.screen.step==2 and app.player.state.name=="QA" and app.player.state.seen.has("fed"),"cold restart resumes exact Học chơi step"):return false
		if not await tap(app.screen.primary_button,"cold-lesson-map"):return false
		if not ck(app.screen_name=="map" and app.screen.lesson,"cold actual Học chơi enters Map"):return false
		state_step("cold-map");return true
	if not await tap(app.screen.fight_button,"formation"):return false
	var b:BATTLE=app.battle
	if not ck(b!=null and b.stage.id==1 and b.mode==BATTLE.Mode.SETUP and b.coach_step==0,"actual first formation coach"):return false
	# Wait for real loading to finish; never set loading state or call finish_loading.
	for i:int in 160:
		if not b.is_loading():break
		await create_timer(.025).timeout
	if not ck(not b.is_loading() and b.board.tokens.size()==b.sim.units.size(),"native loading actually completes"):return false
	state_step("formation",{"coach":b.coach_step,"cell":b.board.coach_cell,"formation":b.formation.duplicate(),"board_rect":wire(b.board.get_global_rect())});await snap("07-coach-pick")
	if not ck(b.start_button.disabled and b.board.coach_cell==b.formation[0],"initial coach highlighted actual starter"):return false
	if not await cell(b,b.board.coach_cell):return false
	if not ck(b.coach_step==1 and b._selected>=0 and b.board.coach_cell>=15,"first actual highlighted pointer advances coach"):return false
	state_step("coach-pick",{"coach":b.coach_step,"cell":b.board.coach_cell,"selected":b._selected});await snap("08-coach-move")
	var previous:Array=b.formation.duplicate()
	if not await cell(b,b.board.coach_cell):return false
	if not ck(b.coach_step==2 and b.formation!=previous and not b.start_button.disabled,"second actual pointer moves starter and enables Start"):return false
	state_step("coach-move",{"coach":b.coach_step,"formation":b.formation.duplicate()});await snap("09-coach-start")
	# Keep the engine process loop running naturally. Actual Start and x4 user
	# controls; no skip_intro, artificial delta, or call to battle simulation.
	var rounds:Array=[]
	for n:int in range(1,6):
		if n>1:
			if not ck(app.screen_name=="home","actual Yard after preceding receipt"):return false
			if not await tap(app.screen.map_button,"m%d-map"%n):return false
			if not ck(app.screen_name=="map" and app.screen.selected==n,"actual next available Map stage"):return false
			if not await tap(app.screen.stage_buttons[n],"m%d-node"%n):return false
			if not await tap(app.screen.fight_button,"m%d-setup"%n):return false
			b=app.battle
		if not ck(b!=null and b.stage.id==n and b.mode==BATTLE.Mode.SETUP,"actual setup stage "+str(n)):return false
		for i:int in 200:
			if not b.is_loading():break
			await create_timer(.025).timeout
		if not ck(not b.is_loading() and not b.start_button.disabled,"actual ready stage "+str(n)):return false
		if not await tap(b.start_button,"m%d-start"%n):return false
		if not ck(b.mode==BATTLE.Mode.FIGHT,"actual start native real battle"):return false
		if b.speed_buttons[4].is_visible_in_tree():
			if not await tap(b.speed_buttons[4],"m%d-speed"%n):return false
		state_step("m%d-fight"%n,{"speed":b.speed,"formation":b.formation.duplicate()})
		var end:=Time.get_ticks_msec()+120000
		while is_instance_valid(b) and b.mode!=BATTLE.Mode.RESULT and Time.get_ticks_msec()<end:
			await create_timer(.1).timeout
		if not ck(b.mode==BATTLE.Mode.RESULT,"actual natural battle completes stage "+str(n)):return false
		var outcome:String=b.sim.outcome
		var row:Dictionary={"stage":n,"outcome":outcome,"actual_ticks":b.sim.tick,"claimed":app.player.state.claimed,"runtime_formation":b.formation.duplicate(),"rice":app.player.state.rice}
		rounds.append(row);state_step("m%d-result"%n,row);await snap("m%d-result"%n)
		if outcome!="won":
			ck(app.player.state.claimed==n-1,"real natural loss does not grant progression")
			if not await tap(b.result_panel.home_button,"m%d-loss-home"%n):return false
			if not ck(app.screen_name=="home","real loss has functional route to Yard"):return false
			state_step("loss-home",{"rounds":rounds})
			# A real loss is a valid observed gameplay outcome; do not forge completion.
			return true
		if not ck(app.player.state.claimed==n,"actual victory progress "+str(n)):return false
		var result:Control=b.result_panel
		if not result.list_button.is_visible_in_tree() and result.stats_button.is_visible_in_tree():
			if not await tap(result.stats_button,"m%d-show-stats"%n):return false
		if result.list_button.is_visible_in_tree():
			if not await tap(result.list_button,"m%d-actual-receipt"%n):return false
		else:
			if not await tap(result.home_button,"m%d-actual-yard"%n):return false
		if app.screen_name=="home" and is_instance_valid(app.screen.reward_button) and app.screen.reward_button.is_visible_in_tree():
			if not await tap(app.screen.reward_button,"m%d-yard-receipt"%n):return false
		if not ck(app.screen_name=="reward","actual native reward route stage "+str(n)):return false
		# Every first arrival is acknowledged via the displayed story button only.
		var pending:Array=app.player.unseen_stories()
		for i:int in pending.size():
			if not await tap(app.screen.primary_button,"m%d-welcome-%d"%[n,i]):return false
		if not ck(app.player.unseen_stories().is_empty(),"actual arrival acknowledged, no forced claim"):return false
		await create_timer(1.1).timeout
		if is_instance_valid(app.screen.level_button) and app.screen.level_button.is_visible_in_tree() and not app.screen.level_button.disabled and n<5:
			if not await tap(app.screen.level_button,"m%d-upgrade-hint"%n):return false
			if not ck(app.screen_name=="dog","actual suggested dog upgrade profile"):return false
			var owner:String=app.screen.dog_id
			var before:int=app.player.state.dogs[owner].level
			if not await tap(app.screen.primary_button,"m%d-level"%n):return false
			if not ck(app.player.state.dogs[owner].level==before+1,"actual player level action, no economy injection"):return false
			state_step("m%d-upgraded"%n,{"dog":owner,"level":app.player.state.dogs[owner].level})
			if not await tap(app.screen.back_button,"m%d-dogs-back"%n):return false
			if not ck(app.screen_name=="dogs","actual back to dog roster"):return false
			if not await tap(app.screen.back_button,"m%d-yard-back"%n):return false
		else:
			if not await tap(app.screen.home_button,"m%d-reward-yard"%n):return false
		if not ck(app.screen_name=="home","actual Yard return stage "+str(n)):return false
		state_step("m%d-yard"%n,{"rice":app.player.state.rice,"owned":app.player.state.dogs.size()})
		var saved:=SaveStore.new(dir).load_state()
		if not ck(saved.player.claimed==n and saved.player.starter==starter and saved.player.name=="QA","actual persisted battle progression/starter"):return false
		await snap("m%d-yard"%n)
	state_step("campaign-observed",{"rounds":rounds})
	return true
func run():
	var args:=OS.get_cmdline_user_args();probe="--checks-only" in args
	var home:=OS.get_environment("XDG_DATA_HOME").simplify_path()
	if args.size()<1 or not args[0].is_absolute_path() or not home.contains("fresh-onboarding") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or (DisplayServer.get_name()=="headless")!=probe:
		printerr("FAIL FRESH explicit isolated profile and appropriate renderer required");quit(2);return
	out=args[0];intro_only="--intro-only" in args
	if DirAccess.make_dir_recursive_absolute(out)!=OK:quit(2);return
	touch=true;intro_only=false
	var ok:=await route("vang","vi",Vector2i(320,568))
	cases.append({"tag":tag,"ok":ok,"steps":steps.duplicate(true)})
	if is_instance_valid(app):app.free();app=null;await settle(3)
	var f:=FileAccess.open(out.path_join("fresh-onboarding-report.json"),FileAccess.WRITE)
	if f==null:failures+=1
	else:f.store_string(JSON.stringify({"native_framebuffer":not probe,"checks":checks,"failures":failures,"cases":cases},"\t"));f.close()
	print("FRESH_ONBOARDING ",("CHECKS_ONLY" if probe else "NATIVE_FRAMEBUFFER")," checks=",checks," failures=",failures," cases=",cases.size()," passed=",cases.filter(func(r):return r.ok).size())
	quit(0 if failures==0 else 1)
