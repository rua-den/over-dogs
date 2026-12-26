extends SceneTree
## Actual pointer route, no resource injection. Native screenshot optional via OD_ENGAGEMENT_OUT.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
const Report := preload("res://ui/battle_fx/report.gd")
var checks := 0
var failures := 0
var screenshot_dir := ""
var scenario_day := "2026-12-01"

func _initialize() -> void:
	run.call_deferred()

func ck(value: bool, why: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL engagement ", why)

func frames(n: int=5) -> void:
	for i: int in n: await process_frame

func click(at: Vector2) -> void:
	ck(root.get_visible_rect().has_point(at), "pointer in viewport")
	var e := InputEventMouseButton.new()
	e.position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	root.push_input(e,true)
	e = e.duplicate()
	e.pressed=false
	root.push_input(e,true)
	await frames()

func press(b: Button) -> void:
	if not is_instance_valid(b):
		ck(false,"missing button")
		return
	ck(b.is_visible_in_tree() and not b.disabled, "actual button enabled "+b.accessibility_name)
	ck(root.get_visible_rect().encloses(b.get_global_rect()), "entire button visible "+b.accessibility_name)
	await click(b.get_global_rect().get_center())

func cell(b: Battle, at: int) -> void:
	await click(b.board.global_position+b.board.centre(at))

func shot(name_: String) -> void:
	if screenshot_dir.is_empty() or DisplayServer.get_name()=="headless":return
	await frames(3)
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	ck(im.save_png(screenshot_dir.path_join(name_+".png"))==OK,"real framebuffer "+name_)


var app: Control
var bouts: Array = []
func run() -> void:
	root.size=Vector2i(320,568)
	OdLocale.preference_path="user://qa_gameplay_locale.cfg"
	OdLocale.change("vi")
	app=MAIN.instantiate()
	app.save_directory="user://qa_gameplay_fresh_%d"% OS.get_process_id()
	app.today=func()->String:return scenario_day
	app.playtest_enabled=false
	app.bench_enabled=false
	root.add_child(app)
	await frames()
	await press(app.screen._choices["milo"])
	for i: int in 3: await press(app.screen.primary_button)
	await press(app.screen.stage_buttons[1])
	await press(app.screen.fight_button)
	var b: Battle=app.battle
	b.finish_loading(); b.set_process(false); await frames()
	await cell(b,b.board.coach_cell)
	await cell(b,b.board.coach_cell)
	if b.coach_step!=2: print("COACH STEP",b.coach_step)
	for i in range(1,13):
		if app.screen_name!="battle":
			if not await navigate(i): break
		var tries := 0
		while tries<5 and app.screen_name=="battle":
			b=app.battle
			b.finish_loading(); b.set_process(false); await frames()
			if b.mode==Battle.Mode.SETUP:
				await press(b.start_button); b.skip_intro()
			if b.mode!=Battle.Mode.FIGHT:
				print("unexpected",app.screen_name,b.mode);break
			await press(b.speed_buttons[4])
			for j: int in 8000:
				if b.mode==Battle.Mode.RESULT: break
				b._process(.125)
			await frames()
			if b.mode!=Battle.Mode.RESULT: print("not result"); break
			tries+=1
			var state: Dictionary=app.player.state
			var p=b.result_panel
			print("M",i," try",tries," ",b.sim.outcome," ticks ",b.sim.tick," team ",state.team," form ",b.formation," rice ",state.rice," owned ",state.dogs.keys()," reason=",p.reason_label.text)
			bouts.append([i,tries,b.sim.outcome,b.sim.tick])
			if b.sim.outcome=="won":
				if p.list_button.visible: await press(p.list_button)
				else: await press(p.home_button)
				break
			# second loss: wait until actual incremental solver exhausts.
			if app.hint!=null:
				for j in range(3000):
					if app.hint==null or app.hint.done: break
					app._run_hint()
				await frames()
				print("HINT ",app.hint.result if app.hint!=null else {}, " tried ",app.hint.tried if app.hint!=null else -1)
				if is_instance_valid(p.hint_button) and p.hint_button.visible:
					await press(p.hint_button)
					if app.screen_name=="dog":
						print("LEVEL ROUTE ",app.screen.args," retry ",app.screen.hint_retry_button)
						if is_instance_valid(app.screen.hint_button):
							await press(app.screen.hint_button)
							await frames()
						if is_instance_valid(app.screen.hint_retry_button): await press(app.screen.hint_retry_button)
						else: return finish("no retry in level route")
					continue
			if tries>=2 and app.hint!=null and app.hint.done and app.hint.result.is_empty():
				return finish("no winning hint after repeated losses")
			if p.formation_button.visible: await press(p.formation_button)
			else: return finish("no formation CTA")
		if app.player.state.claimed<i: break
		if app.screen_name=="battle" and app.battle.stage.id!=i+1:break
	finish("route done")
func navigate(n: int) -> bool:
	for tries in range(12):
		match app.screen_name:
			"battle": return app.battle.stage.id==n
			"home":
				if app.has_pending_rewards() and is_instance_valid(app.screen.reward_button): await press(app.screen.reward_button)
				else: await press(app.screen.map_button)
			"reward": await press(app.screen.primary_button)
			"map":
				if app.screen.selected!=n:
					if not app.screen.stage_buttons.has(n): print("stage not in route");return false
					await press(app.screen.stage_buttons[n])
				await press(app.screen.fight_button)
			_: print("unexpected nav ",app.screen_name);return false
	return false
func finish(reason: String) -> void:
	print("FINAL ",reason," claimed ",app.player.state.claimed," checks ",checks," failures ",failures," bouts ",bouts)
	app.free()
	quit()
