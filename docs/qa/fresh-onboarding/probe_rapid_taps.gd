extends SceneTree
## Actual rapid button bursts on clean disposable profiles; no injected state.
const MAIN=preload("res://ui/main.tscn")
var app:Control
var errors:=0
var checks:=0
var touch:=false
var traces:Array=[]
func _initialize():run.call_deferred()
func ck(ok:bool,why:String)->bool:
	checks+=1
	if not ok:errors+=1;printerr("FAIL RAPID ",why)
	return ok
func settle(n:=4):
	for i:int in n:await process_frame
func single(p:Vector2):
	if touch:
		var e:=InputEventScreenTouch.new();e.index=0;e.position=root.get_final_transform()*p;e.pressed=true
		Input.parse_input_event(e);await settle(1)
		e=e.duplicate();e.pressed=false;Input.parse_input_event(e);await settle(1)
	else:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.pressed=true
		root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true);await settle(1)
func burst(button:Button,n:int)->bool:
	if not ck(is_instance_valid(button) and not button.disabled and button.is_visible_in_tree() and root.get_visible_rect().grow(1).encloses(button.get_global_rect()),"actual visible enabled current Button"):return false
	var p:=button.get_global_rect().get_center()
	for i:int in n:await single(p)
	await settle()
	return true
func observe(label:String):
	var p:Dictionary=app.player.state
	var step:int=app.screen.step if app.screen_name=="intro" else -1
	var row:Dictionary={"label":label,"input":"touch" if touch else "mouse","screen":app.screen_name,"intro_step":step,"starter":p.starter,"name":p.name,"claimed":p.claimed,"seen":p.seen.duplicate()}
	traces.append(row);print("RAPID ",JSON.stringify(row))
func route(starter:String)->void:
	var id:="%s-%s"%[starter,"touch" if touch else "mouse"]
	var path:="user://fresh-onboarding-rapid-%d-%s"%[OS.get_process_id(),id]
	ck(not DirAccess.dir_exists_absolute(path),"truly absent save "+id)
	app=MAIN.instantiate();app.save_directory=path;app.playtest_enabled=true;app.bench_enabled=false
	root.add_child(app);await settle()
	if not ck(app.screen_name=="intro" and app.screen.step==0,"true initial Intro"):return
	if not await burst(app.screen._choices[starter],1):return
	# Rapid twice at the exact original adopt button position. If the next
	# step also receives user input, do not assume a specific repaint delay.
	if not await burst(app.screen.primary_button,2):return
	observe("after_adopt_burst")
	if not ck(app.player.starter_id()==starter and not app.player.state.name.is_empty() and app.player.state.claimed==0,"valid single starter, no reward after burst"):return
	for i:int in 3:
		if app.screen_name=="map":break
		if not ck(app.screen_name=="intro" and app.screen.step in [1,2],"feed/learn remains reachable"):return
		var previous:int=app.screen.step
		if not await burst(app.screen.primary_button,2):return
		observe("after_step_%d_burst"%previous)
		if app.screen_name=="intro" and app.screen.step==previous:
			if not await burst(app.screen.primary_button,1):return
			observe("single_corrective_tap")
			if not ck(app.screen_name=="map" or app.screen.step!=previous,"normal tap advances after burst"):return
	if not ck(app.screen_name=="map" and app.screen.lesson and app.player.state.seen.count("fed")==1 and app.player.state.claimed==0,"real lesson after rapid input, feed once and no combat/reward"):return
	var actual:=SaveStore.new(path).load_state()
	ck(actual.player.starter==starter and actual.player.seen.count("fed")==1 and actual.player.claimed==0,"rapid input durable named/fed state")
func run():
	var args:=OS.get_cmdline_user_args();var home:=OS.get_environment("XDG_DATA_HOME")
	if args.is_empty() or not args[0].is_absolute_path() or not home.contains("fresh-onboarding") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):quit(2);return
	root.size=Vector2i(320,568);await settle()
	for input:bool in [false,true]:
		touch=input
		for id:String in Player.STARTERS:
			await route(id)
			if is_instance_valid(app):app.free();app=null;await settle(3)
	var f:=FileAccess.open(args[0],FileAccess.WRITE)
	if f==null:errors+=1
	else:f.store_string(JSON.stringify({"checks":checks,"failures":errors,"traces":traces},"\t"));f.close()
	print("RAPID_ONBOARDING ",checks-errors,"/",checks," failures=",errors)
	quit(0 if errors==0 else 1)
