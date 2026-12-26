extends SceneTree
## Actual native recovery path on prior independently captured SYNTHETIC earned M9 save.
## No test grant, no solve guarantee, no user save.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
var app: Control
var checks := 0
var failures := 0
var today := "2026-12-01"

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", why)

func frames(n: int=4) -> void:
	for i: int in n:
		await process_frame

func press(node: Button) -> void:
	if not is_instance_valid(node):
		ck(false,"missing button")
		return
	var parent := node.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer:
			parent.ensure_control_visible(node)
		parent=parent.get_parent()
	await frames()
	var rect := node.get_global_rect()
	ck(node.is_visible_in_tree() and not node.disabled and root.get_visible_rect().encloses(rect), "reachable " + node.name)
	var e := InputEventMouseButton.new()
	e.position=rect.get_center()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	root.push_input(e,true)
	e=e.duplicate()
	e.pressed=false
	root.push_input(e,true)
	await frames()

func fight() -> void:
	var b: Battle = app.battle
	b.finish_loading()
	b.set_process(false)
	await frames()
	await press(b.start_button)
	b.skip_intro()
	b.set_speed(4)
	for i: int in 8000:
		if b.mode==Battle.Mode.RESULT:
			break
		b._process(.125)
	await frames()
	ck(b.mode==Battle.Mode.RESULT, "real result")

func run() -> void:
	root.size=Vector2i(390,844)
	var save_dir := "user://recovery_earned_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(save_dir)
	var file := FileAccess.open(save_dir.path_join(SaveStore.MAIN),FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/fixtures/recovery-m9-earned.json"))
	file.close()
	app=MAIN.instantiate()
	app.save_directory=save_dir
	app.today=func()->String:return today
	app.playtest_enabled=false
	app.bench_enabled=false
	root.add_child(app)
	await frames()
	ck(app.player.state.claimed==8 and app.player.state.rice==1520,"earned fixture loaded")
	var old_team: Array = app.player.team_for_stage(9).duplicate()
	var old_cells: Array = app.state.formation.duplicate()
	app.open_stage(9)
	await fight()
	ck(app.battle.sim.outcome=="lost" and app.battle.result_panel.recovery_button==null,"first loss unchanged")
	app.open_stage(9)
	await fight()
	for i: int in 400:
		if app.battle.result_panel.recovery_button!=null or app.battle.result_panel.hint_button!=null:
			break
		app._run_hint()
		await process_frame
	var panel: Control=app.battle.result_panel
	ck(app.battle.sim.outcome=="lost" and app.hint.done and app.hint.result.is_empty(),"real repeated M9 loss and no tested one-step win")
	ck(panel.recovery_button!=null and panel.hint_button==null,"real fallback action")
	if panel.recovery_button==null:
		quit(1);return
	var before: Dictionary=app.player.state.duplicate(true)
	await press(panel.recovery_button)
	ck(app.screen_name=="recovery" and app.player.state==before and app.recovery_valid(),"view consumes nothing")
	for id: String in ["milo","muc","vang","bap","lap"]:
		await press(app.screen.recovery_buttons.train)
		ck(app.screen_name=="dogs" and app.screen.dog_buttons.has(id),"actual affordable roster selection")
		await press(app.screen.dog_buttons[id])
		ck(app.screen_name=="dog" and app.screen.dog_id==id,"chosen existing profile")
		for i: int in 3:
			await press(app.screen.primary_button)
		ck(app.player.state.dogs[id].level==4,"manual 3 level actions")
		await press(app.screen.back_button)
		ck(app.screen_name=="dogs","return training choice")
		await press(app.screen.back_button)
		ck(app.screen_name=="recovery","return preparation")
	ck(app.player.state.rice==320,"same 1200 actual rice")
	await press(app.screen.recovery_buttons.gear)
	var sets := [["vang","tin-collar"],["vang","field-vest"],["vang","guard-band"],["vang","leather-paws"],["milo","red-collar"],["milo","cloth-band"],["muc","reed-collar"],["muc","blue-band"]]
	for pair: Array in sets:
		var dog: String=pair[0]
		var item: String=pair[1]
		var slot: String=GameData.item(item).slot
		if app.screen.dog_id!=dog:
			await press(app.screen.dog_buttons[dog])
		if app.screen.slot!=slot:
			await press(app.screen.tab_buttons[slot])
		await press(app.screen.item_buttons[item+":1"])
		await press(app.screen.selected_action)
		ck(app.player.state.dogs[dog].gear[slot].item==item,"earned item manually worn")
	await press(app.screen.back_button)
	ck(app.screen_name=="recovery" and not app.screen.recovery_buttons.has("gear"),"all original spares consumed")
	await press(app.screen.recovery_buttons.meal)
	await press(root.find_child("Meal_chao",true,false))
	ck(app.screen_name=="recovery" and app.player.state.meal.id=="chao","same existing free meal picker")
	await press(app.screen.return_button)
	ck(app.battle!=null and app.battle.stage.id==9 and app.battle.mode==Battle.Mode.SETUP and app.battle.formation==old_cells and app.player.team_for_stage(9)==old_team and app._recovery.is_empty(),"deliberate return exact formation and team, no auto start")
	await fight()
	ck(app.battle.sim.outcome=="won" and app.battle.sim.tick==142,"earned reproduction wins actual M9")
	print("M9 recovery event trace ",JSON.stringify(app.battle.sim.events).sha256_text())
	for node: Node in root.find_children("*","AudioStreamPlayer",true,false):
		node.stop();node.stream=null
	app.free()
	await frames()
	print("PASS " if failures==0 else "FAIL ",checks-failures,"/",checks," actual recovery checks")
	quit(1 if failures>0 else 0)
