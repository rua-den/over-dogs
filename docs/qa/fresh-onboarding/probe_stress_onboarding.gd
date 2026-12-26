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
var use_enter:=false
var save_retry:=false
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
# Observational ready-CTA capture. Do not use tap() or
# ensure_control_visible() here: the product itself must reveal the next
# action after transition/retry/resize. The exact captured control is then
# activated by the real pointer below.
func ready_intro_cta(expected_step:int,expected_px:Vector2i,label:String)->bool:
	if not ck(app.screen_name=="intro" and app.screen.step==expected_step,"ready capture exact Intro step "+label):return false
	var b:Button=app.screen.primary_button
	if not ck(is_instance_valid(b),"ready capture actual primary "+label):return false
	var until:=Time.get_ticks_msec()+1000
	while b.disabled and Time.get_ticks_msec()<until:await process_frame
	await settle()
	var rect:=b.get_global_rect()
	var clip:=root.get_visible_rect().intersection(app.screen.get_global_rect())
	var p:=b.get_parent()
	var scroller_found:=false
	while is_instance_valid(p):
		if p is ScrollContainer:
			clip=clip.intersection(p.get_global_rect())
			scroller_found=true
		p=p.get_parent()
	var physical:Vector2=(root.get_final_transform()*rect).size.abs()
	if not ck(root.size==expected_px and scroller_found and b.is_visible_in_tree() and not b.disabled and rect.has_area() and clip.grow(.75).encloses(rect) and physical.x>=44.0 and physical.y>=44.0,"actual enabled fully visible auto-revealed >=44px CTA "+label+" "+str(physical)+" rect "+str(rect)+" clip "+str(clip)):
		await snap("fail-"+label);return false
	state_step(label,{"physical_viewport":[root.size.x,root.size.y],"control_rect":wire(rect),"clip_rect":wire(clip),"physical_target":[physical.x,physical.y],"enabled":true,"forced_scroll":false})
	await snap(label)
	# Capture occurs after a real frame-post-draw. Require the control still
	# in the same position and enabled before actual pointer input.
	return ck(is_instance_valid(b) and not b.disabled and b.get_global_rect().is_equal_approx(rect),"ready CTA unchanged after observed frame "+label)
func key(k:Key,u:int=0,ctrl:bool=false):
	var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.unicode=u;e.ctrl_pressed=ctrl;e.pressed=true
	root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true);await settle(2)
func cell(b:BATTLE,n:int)->bool:
	if not ck(n>=15 and n<30,"coached actual legal player cell "+str(n)):return false
	var at:=b.board.global_position+b.board.centre(n)
	return await pointer(at)
func route(starter:String,lang:String,px:Vector2i)->bool:
	tag="%s-%dx%d-%s-%s-%s-%s"%[lang,px.x,px.y,starter,"touch" if touch else "mouse","enter" if use_enter else "tap","save-retry" if save_retry else "normal"];steps=[]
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
	# Actual native window resize while the LineEdit owns focus; simulates a
	# reduced browser viewport/keyboard opening, not physical mobile IME.
	root.size=Vector2i(px.x,300);await settle()
	print("RESIZE ",tag," name-focused visible=",root.get_visible_rect()," control=",app.screen.primary_button.get_global_rect()," focus=",root.gui_get_focus_owner())
	await key(KEY_A,0,true)
	await key(KEY_Q,81);await key(KEY_A,65)
	if not ck(app.screen.name_edit.text=="QA","actual name entered through keyboard input "+app.screen.name_edit.text):return false
	await snap("02-name")
	if save_retry:
		app.store.stop_after="tmp_partial" # Explicit supported injected single save failure, never real storage denial.
	if use_enter:
		await key(KEY_ENTER,13)
	else:
		if not await tap(app.screen.primary_button,"adopt-small"):return false
	if not ck(app.screen_name=="intro" and app.screen.step==1 and app.player.starter_id()==starter and app.player.state.name=="QA" and app.player.state.team==[starter],"actual adopted and named starter"):return false
	state_step("adopt");await snap("03-feed")
	# Reduced keyboard-open-like viewport and the actual save retry strip.
	root.size=Vector2i(px.x,380);await settle()
	if save_retry:
		if not ck(app.unsaved=="failed" and app.save_button.is_visible_in_tree(),"actual save failure creates visible retry strip"):return false
		app.store.stop_after=""
		if not await tap(app.save_button,"save-retry"):return false
		if not ck(app.unsaved=="" and app.screen_name=="intro" and app.screen.step==1,"actual retry saves and preserves named hungry stage"):return false
	if not await ready_intro_cta(1,Vector2i(px.x,380),"03b-feed-ready"):return false
	if not await pointer(app.screen.primary_button.get_global_rect().get_center()):return false
	if not ck(app.screen_name=="intro" and app.screen.step==2 and app.player.state.seen.has("fed"),"actual feed once and step3"):return false
	state_step("feed");await snap("04-lesson")
	root.size=Vector2i(480,320);await settle()
	# Real layout orientation change before actual Học chơi tap.
	# Prove the same actual profile on disk; no named/fed fixture or overridden screen.
	var persisted:=SaveStore.new(dir).load_state()
	if not ck(persisted.player.name=="QA" and persisted.player.starter==starter and persisted.player.seen.has("fed"),"actual named/fed save persisted"):return false
	if not await ready_intro_cta(2,Vector2i(480,320),"04b-lesson-ready"):return false
	if not await pointer(app.screen.primary_button.get_global_rect().get_center()):return false
	if not ck(app.screen_name=="map" and app.screen.lesson and app.screen.selected==1 and app.screen.fight_button.disabled,"actual tutorial Map must choose stage"):return false
	root.size=px;await settle()
	state_step("map");await snap("05-map")
	if not await tap(app.screen.stage_buttons[1],"stage1"):return false
	if not ck(app.screen.selected==1 and not app.screen.fight_button.disabled,"actual stage node unlocks formation CTA"):return false
	await snap("06-map-selected")
	# Restart the exact newly written profile. Resume through actual Intro→Map.
	app.free();app=null;await settle(3)
	app=MAIN.instantiate();app.save_directory=dir;app.playtest_enabled=true;app.bench_enabled=false;root.add_child(app);await settle()
	if not ck(app.screen_name=="intro" and app.screen.step==2 and app.player.state.name=="QA" and app.player.state.seen.has("fed"),"cold restart resumes exact Học chơi step"):return false
	if not await tap(app.screen.primary_button,"cold-lesson-map"):return false
	if not ck(app.screen_name=="map" and app.screen.lesson,"cold actual Học chơi enters Map"):return false
	state_step("cold-map");return true
func run():
	var args:=OS.get_cmdline_user_args();probe="--checks-only" in args
	var home:=OS.get_environment("XDG_DATA_HOME").simplify_path()
	if args.size()<1 or not args[0].is_absolute_path() or not home.contains("fresh-onboarding") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or (DisplayServer.get_name()=="headless")!=probe:
		printerr("FAIL FRESH explicit isolated profile and appropriate renderer required");quit(2);return
	out=args[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:quit(2);return
	var sizes:Array=[Vector2i(320,568),Vector2i(412,915)]
	var langs:Array=["vi","en"]
	for dims:Vector2i in sizes:
		for lang:String in langs:
			for i:int in 3:
				touch=i!=0;use_enter=i==1;save_retry=i==2
				var starter:String=Player.STARTERS[i]
				var ok:=await route(starter,lang,dims)
				cases.append({"tag":tag,"ok":ok,"steps":steps.duplicate(true)})
				if is_instance_valid(app):app.free();app=null;await settle(3)
	var f:=FileAccess.open(out.path_join("fresh-onboarding-report.json"),FileAccess.WRITE)
	if f==null:failures+=1
	else:f.store_string(JSON.stringify({"native_framebuffer":not probe,"checks":checks,"failures":failures,"cases":cases},"\t"));f.close()
	print("FRESH_ONBOARDING ",("CHECKS_ONLY" if probe else "NATIVE_FRAMEBUFFER")," checks=",checks," failures=",failures," cases=",cases.size()," passed=",cases.filter(func(r):return r.ok).size())
	quit(0 if failures==0 else 1)
