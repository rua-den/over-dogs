extends SceneTree
const MAIN := preload("res://ui/main.tscn")
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(360,640)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 120
	var app: Control = MAIN.instantiate()
	app.save_directory = "user://hitch_trace_test"
	root.add_child(app)
	await process_frame
	app.open_bench()
	await create_timer(2.0).timeout
	for repeat: int in 2:
		var idle: Array[float] = []
		for i: int in 36:
			var t := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			idle.append((Time.get_ticks_usec()-t)/1000.0)
		var t0 := Time.get_ticks_usec()
		app.bench.start(3.0)
		var started := Time.get_ticks_usec()
		var prev := started
		var prev_tick: int = app.bench.battle.sim.tick
		var prev_intro: float = app.bench.battle._intro_left
		var dt: Array[float] = []
		var slow: Array[Dictionary] = []
		while app.bench.running:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			var elapsed := (now-started)/1000.0
			var gap := (now-prev)/1000.0
			dt.append(gap)
			if gap >= 45.0:
				var next_tick: int = app.bench.battle.sim.tick if app.bench.running else -1
				var next_intro: float = app.bench.battle._intro_left if app.bench.running else -1.0
				slow.append({"ms":gap,"at_ms":elapsed,"start_tick":prev_tick,"end_tick":next_tick,"start_intro":prev_intro,"end_intro":next_intro})
			prev = now
			if app.bench.running:
				prev_tick = app.bench.battle.sim.tick
				prev_intro = app.bench.battle._intro_left
		var total := dt.size()
		dt.sort()
		idle.sort()
		print("TRACE ",JSON.stringify({"repeat":repeat,"setup_ms":(started-t0)/1000.0,"idle_max":idle[-1],"idle_p95":idle[ceili(idle.size()*.95)-1],"frames":total,"p95":dt[ceili(total*.95)-1],"max":dt[-1],"slow":slow}))
		app.bench._show_menu()
		for i: int in 8: await process_frame
	for node: Node in app.find_children("*","AudioStreamPlayer",true,false):
		node.stop()
		node.stream = null
	await create_timer(0.1).timeout
	app.free()
	await process_frame
	quit(0)
