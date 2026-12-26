extends SceneTree
## Intro, settings, photo and reward states. Headless verifies controls/flow, not rendered pixels.
const SAVE_DIR := "user://test_ui_remaining_screens"
const BattleScreen := preload("res://ui/battle_screen.gd")
var checks := 0
var failures := 0
var main: Control
func _initialize() -> void:
	call_deferred("run")
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL "+what)
func frames(n:int=4)->void:
	for i:int in n:
		await process_frame
func key(action:String)->void:
	var event:=InputEventAction.new()
	event.action=action
	event.pressed=true
	root.push_input(event)
	await frames()
func intro_ready(btn:Button)->void:
	var deadline:=Time.get_ticks_msec()+1000
	while btn.disabled and Time.get_ticks_msec()<deadline:await process_frame
	check(not btn.disabled,"deliberate Intro input available")

func actual(btn:Button, label:String)->void:
	check(btn!=null and btn.is_visible_in_tree() and not btn.disabled,label+" button available")
	if btn!=null and not btn.disabled:
		btn.pressed.emit()
	await frames()
func audit(screen:Control,label:String)->void:
	await frames()
	var outer:=screen.get_global_rect()
	var px:=float(root.size.x)/root.get_visible_rect().size.x
	for node:Node in screen.find_children("*","Control",true,false):
		var ctrl:=node as Control
		if not ctrl.is_visible_in_tree():
			continue
		var rect:=ctrl.get_global_rect()
		if ctrl is BaseButton or ctrl is LineEdit:
			var scroll:=ctrl.get_parent()
			while scroll!=null and not scroll is ScrollContainer:
				scroll=scroll.get_parent()
			check(minf(rect.size.x,rect.size.y)*px>=44.0,label+" target >=44px: "+str(ctrl.get("text")))
			# Offscreen vertically in a list is allowed; the fixed bottom buttons must fit.
			if scroll==null:
				check(outer.encloses(rect),label+" fixed button fits")
			else:
				check(rect.position.x>=outer.position.x-1 and rect.end.x<=outer.end.x+1,label+" list control fits width")
func wipe()->void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	for f:String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(f))
func open()->void:
	if main!=null:main.free()
	wipe()
	main=load("res://ui/main.tscn").instantiate()
	main.save_directory=SAVE_DIR
	main.today=func()->String:return "2026-12-24"
	root.add_child(main)
	await frames()
func run()->void:
	for dims:Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(412,915),Vector2i(1100,700)]:
		root.size=dims
		await frames()
		await open()
		check(main.screen_name=="intro","fresh intro")
		await audit(main.screen,"name")
		main.screen.name_edit.text="WWWWWWWWWWWW"
		# Native line submission is the Enter route, reset focus before global accept.
		main.screen.name_edit.text_submitted.emit(main.screen.name_edit.text)
		await frames()
		check(main.screen.step==1 and main.player.state.name=="WWWWWWWWWWWW","name submitted")
		await audit(main.screen,"feeding")
		await intro_ready(main.screen.primary_button)
		await key("ui_accept")
		check(main.screen.step==2 and main.player.state.seen.has("fed"),"keyboard feed once")
		await audit(main.screen,"first attack")
		await intro_ready(main.screen.primary_button)
		await actual(main.screen.primary_button,"learn to play")
		await actual(main.screen.stage_buttons[1],"stage 1")
		await actual(main.screen.fight_button,"formation")
		await actual(main.battle.coach_skip,"skip lesson intentionally")
		check(main.battle!=null and main.battle.squad.size()==5,"borrowed neighbours")
		main.battle.finish_loading()
		main.battle.set_process(false)
		await actual(main.battle.start_button,"begin")
		await key("ui_cancel")
		check(main.battle.confirm!=null,"Escape opens leave confirm")
		await key("ui_cancel")
		check(main.battle.confirm==null and main.battle.mode==BattleScreen.Mode.FIGHT,"Escape cancels leave")
		for n:int in range(1,21):
			main.player.claim_stage(n)
		main.go("photo")
		await frames()
		await audit(main.screen,"photo 7 dogs")
		check(main.screen._views.size()==main.player.state.dogs.size(),"photo includes all owned dogs")
		# Cover every catalog identity as a fixture; no native pixels are generated in headless.
		for d:Dictionary in GameData.dogs():
			if not main.player.state.dogs.has(d.id):
				main.player.state.dogs[d.id]={"level":2,"star":1,"gear":{}}
		main.go("photo")
		await frames()
		for pose:int in 3:
			var p:Control=main.screen
			check(p.pose==pose and p._views.size()==12,"photo pose and roster")
			for dog:Control in p._views:
				check(Rect2(Vector2.ZERO,Vector2(p._stage.size)).encloses(Rect2(dog.position,dog.size)),"photo input bounds")
			await actual(p.pose_button,"change pose")
		await key("ui_cancel")
		check(main.screen_name=="home","photo escape")
		main.go("settings")
		await frames()
		await audit(main.screen,"settings debug")
		var sound:bool=main.player.state.sound
		await actual(main.screen.sound_button,"sound")
		check(main.player.state.sound!=sound,"sound state updates")
		await actual(main.screen.speed_buttons[4],"speed x4")
		check(main.state.speed==4,"pace state updates")
		await actual(main.screen.erase_button,"erase prompt")
		check(main.overlay!=null,"erase confirmation")
		await key("ui_cancel")
		check(main.overlay==null and main.player.state.claimed==20,"cancel preserves progress")
		main.playtest_enabled=false
		main.bench_enabled=false
		main.go("settings")
		await frames()
		check(main.screen.log_button==null and main.screen.bench_button==null and main.screen.new_player_button==null,"release hides debug tools")
		await audit(main.screen,"settings release")
		# Actual cap-branch of reward model. This is isolated player state only.
		var day:Dictionary=main.player.refresh_day()
		day.replays=GameData.economy().replay.per_day
		var got:Dictionary=main.player.replay_reward(1)
		check(got.reason=="cap","daily cap fixture valid")
		main.go("reward",{"results":[{"stage":1,"first":false,"reason":got.reason,"reward":got.get("reward",{})}]})
		await frames()
		if main.screen.skip_button!=null:
			await actual(main.screen.skip_button,"skip stories")
		main.screen.finish_reveal()
		await frames()
		await audit(main.screen,"capped reward")
		var capped:=false
		for label:Label in main.screen.find_children("*","Label",true,false):
			capped=capped or label.text.contains("hết lượt thưởng")
		check(capped,"reward explains limit")
		await actual(main.screen.home_button,"reward home")
		check(main.screen_name=="home","empty reward exits")
		print("SCREENS ",dims," intro/feed, keyboard leave, photo input, debug/release settings, capped reward")
	for a:Node in root.find_children("*","AudioStreamPlayer",true,false):
		a.stop()
		a.stream=null
	await create_timer(0.25,true,false,true).timeout
	main.free()
	await frames()
	wipe()
	print("%s remaining screens: %d checks; %d failures (no rendered screenshot)" % ["PASS" if failures==0 else "FAIL",checks,failures])
	quit(int(failures>0))
