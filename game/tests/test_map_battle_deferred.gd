extends SceneTree
## The real Map CTA must not detach its emitter or build Battle from inside
## the pressed signal. Actual touch/mouse and keyboard navigate to the lesson.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
var checks := 0
var failures := 0
var context := ""
var touch := false
var observed: Array[Dictionary] = []

func _initialize() -> void: run.call_deferred()
func ck(ok: bool, why: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL Map lifecycle ",context," ",why)
	return ok
func frames(n: int = 6) -> void:
	for i: int in n: await process_frame

func tap_now(at: Vector2) -> void:
	if touch:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = root.get_final_transform() * at
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	else:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = true
		root.push_input(event,true)
		event = event.duplicate()
		event.pressed = false
		root.push_input(event,true)

func key_now(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=true
	root.push_input(event,true)
	event=event.duplicate()
	event.pressed=false
	root.push_input(event,true)

func tap(c: Control) -> void:
	await frames()
	tap_now(c.get_global_rect().get_center())
	await frames()

func intro_next(app: Control) -> bool:
	var b: Button = app.screen.primary_button
	var timeout := Time.get_ticks_msec()+1000
	while b.disabled and Time.get_ticks_msec()<timeout:
		await process_frame
	if not ck(not b.disabled,"Intro intentional input enabled"): return false
	await tap(b)
	return true

func fresh(lang: String, starter: String, suffix: String) -> Control:
	OdLocale.preference_path="user://map_entry_%d_%s.cfg"%[OS.get_process_id(),suffix]
	OdLocale.change(lang)
	var app: Control=MAIN.instantiate()
	app.save_directory="user://map_entry_%d_%s"%[OS.get_process_id(),suffix]
	ck(not DirAccess.dir_exists_absolute(app.save_directory),"fresh profile")
	app.playtest_enabled=false
	app.bench_enabled=false
	root.add_child(app)
	await frames(10)
	if not ck(app.screen_name=="intro","fresh Intro"):return app
	await tap(app.screen._choices[starter])
	for i: int in 3:
		if not await intro_next(app):return app
	ck(app.screen_name=="map" and app.screen.lesson and app.player.starter_id()==starter,"real lesson Map")
	return app

func pick(app: Control) -> bool:
	if not ck(app.screen_name=="map","current Map"):return false
	await tap(app.screen.stage_buttons[1])
	return ck(not app.screen.fight_button.disabled,"actual M1 selected")

func observe(app: Control, view: Control, cta: Button) -> void:
	var event := {
		"map_valid":is_instance_valid(view) and view.is_inside_tree(),
		"cta_valid":is_instance_valid(cta) and cta.is_inside_tree(),
		"current_map":app.screen_name=="map" and app.screen==view,
		"battle_absent":app.battle==null,
	}
	observed.append(event)
	print("SIGNAL_WITNESS ",context," ",event)
	for value: bool in event.values():
		ck(value,"outgoing source alive throughout actual pressed signal")

func open_setup(app: Control, mode: String, keyboard := false) -> Battle:
	var view: Control=app.screen
	var cta: Button=view.fight_button
	var before: Dictionary=app.player.state.duplicate(true)
	var previous_count:=observed.size()
	cta.pressed.connect(observe.bind(app,view,cta))
	var at:=cta.get_global_rect().get_center()
	if keyboard:key_now(KEY_ENTER)
	else:tap_now(at)
	ck(observed.size()==previous_count+1,"one actual pressed callback")
	ck(app.screen==view and app.battle==null and view.is_inside_tree() and cta.disabled,"pressed callback returned with old Map attached and CTA pending")
	# Another real press at the same position before any deferred transition.
	if app.screen==view and view.is_inside_tree():
		if keyboard:key_now(KEY_ENTER)
		else:tap_now(at)
		ck(observed.size()==previous_count+1,"second actual input before deferred dispatch does not issue another pressed signal")
		await frames(10)
	else:
		# Baseline lacks the safety boundary. Do not feed the same tap into a
		# different screen merely to make a synthetic duplicate witness.
		await frames(10)
	if not ck(app.screen_name=="battle" and is_instance_valid(app.battle),"actual deferred Battle setup"): return null
	var b: Battle=app.battle
	ck(b.stage.id==1 and b.mode==Battle.Mode.SETUP and b.result_route==mode,"same M1 and campaign/practice mode")
	ck(is_instance_valid(b.board) and b.board.is_inside_tree() and b.board.cell_buttons.size()==30,"actual Board mounted with30 cells")
	ck(is_instance_valid(b.start_button) and b.start_button.is_visible_in_tree() and is_instance_valid(b.coach_skip) and b.coach_skip.is_visible_in_tree(),"full setup and coach controls visible")
	ck(b.coach_step==0 and b.start_button.disabled and app.player.state==before,"coach unchanged, no progression or rewards at entry")
	return b

func cancel_setup(app: Control) -> void:
	var view: Control=app.screen
	var before: Dictionary=app.player.state.duplicate(true)
	var cta: Button=view.fight_button
	cta.pressed.connect(observe.bind(app,view,cta))
	tap_now(cta.get_global_rect().get_center())
	if not ck(app.screen==view and app.battle==null,"pending transition before real Back"):return
	# Real Escape goes through Main._unhandled_input and replaces the Map
	# before deferred callback, without waiting for native idle processing.
	key_now(KEY_ESCAPE)
	ck(app.screen_name=="home" and app.battle==null,"actual Back wins over pending Map entry")
	await frames(10)
	ck(app.screen_name=="home" and app.battle==null and app.player.state==before,"stale deferred callback cannot reopen Battle or progress")
	# Normal visible Yard lesson entry after cancellation still works.
	await tap(app.screen.primary_button)
	if await pick(app):await open_setup(app,"campaign")

func run() -> void:
	root.size=Vector2i(320,568)
	await frames()
	for lang: String in ["vi","en"]:
		for starter: String in Player.STARTERS:
			touch=starter!="vang"
			context="%s %s %s"%[lang,starter,"touch" if touch else "mouse"]
			var app:=await fresh(lang,starter,context.replace(" ","_"))
			if app.screen_name=="map" and await pick(app):
				await open_setup(app,"campaign",lang=="en" and starter=="vang")
			app.queue_free()
			await frames()
	# Actual stale cancel by keyboard, no state injection; a new Map from Yard
	# is a distinct screen instance and must remain usable.
	context="stale Back mouse"
	touch=false
	var app:=await fresh("vi","vang","stale_back")
	if app.screen_name=="map" and await pick(app):await cancel_setup(app)
	app.queue_free()
	await frames()
	print("MAP_ENTRY_LIFECYCLE ",checks-failures,"/",checks)
	print("PASS map entry lifecycle" if failures==0 else "FAIL map entry lifecycle "+str(failures))
	quit(0 if failures==0 else 1)
