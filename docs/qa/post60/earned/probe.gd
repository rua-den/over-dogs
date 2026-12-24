extends SceneTree
## Read only the separately earned v4 save. All three trials per stage start from
## identical untouched bytes; an actual first win supplies the next stage's save.
const Screen := preload("res://ui/battle_screen.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const SOURCE := "user://qa_earned60/save.json"
const LAYOUTS := [[22,16,18,25,29], [20,16,18,26,28], [16,18,15,25,29]]
const SPEEDS := [1,2,4]
var app: Control
var owned_dirs: Array[String] = []
var failed := false
var old_volume: float

func _initialize() -> void:
	call_deferred("_run")

func frames() -> void:
	for j in 4: await process_frame

func must(ok: bool, why: String) -> bool:
	if not ok:
		printerr("FAIL ", why)
		failed = true
	return ok

func play(n: int, slot: int, source: String) -> Dictionary:
	var dir := "user://qa_zr_%d_%d_%d" % [Time.get_ticks_usec(), n, slot]
	if not must(DirAccess.make_dir_absolute(dir)==OK, "new test directory"): return {}
	owned_dirs.append(dir)
	if not must(DirAccess.copy_absolute(source, dir.path_join(SaveStore.MAIN)) == OK, "copy earned save"): return {}
	var untouched: Dictionary = SaveStore.new(dir).load_state()
	var frozen_day: String = untouched.player.day
	if not must(untouched.player.claimed == n-1, "sequential starting save"): return {}
	app = preload("res://ui/main.tscn").instantiate()
	app.save_directory = dir
	app.today = func() -> String: return frozen_day
	app.playtest_enabled = false
	root.add_child(app)
	await frames()
	if not must(app.store.last_load_status in ["ok","recovered"] and app.player.state.claimed == n-1, "load in product"): return {}
	# A returning v4 player may have unread dog stories / the old stage-60 ending.
	# Acknowledge only through the actual screen; do not write a seen flag.
	if app.screen_name == "reward" and not app.player.unseen_stories().is_empty():
		if not must(is_instance_valid(app.screen.skip_button), "story screen can be dismissed"): return {}
		app.screen.skip_button.pressed.emit()
		await frames()
	if app.screen_name == "reward" and not app.player.unseen_epilogues().is_empty():
		if not must(is_instance_valid(app.screen.primary_button), "see the ending before unlocking next stage"): return {}
		app.screen.primary_button.pressed.emit()
		await frames()
	if not must(app.player.unseen_epilogues().is_empty(), "old ending acknowledged through UI"): return {}
	var team: Array = app.player.team_for_stage(n)
	if not must(team.size()==5 and team.has("vang"), "five earned dogs incl Vàng"): return {}
	if not must(team.all(func(id: String) -> bool: return app.player.state.dogs.has(id)), "no borrowed dogs"): return {}
	app.go("map", {"stage":n})
	await frames()
	if not must(app.screen.selected == n and not app.screen.fight_button.disabled, "native map-to-stage"): return {}
	app.screen.fight_button.pressed.emit()
	await frames()
	var b: Screen = app.battle
	if not must(is_instance_valid(b) and b.stage.id == n, "map launched real battle"): return {}
	b.finish_loading()
	b.set_process(false)
	var cells: Array[int] = []
	cells.assign(LAYOUTS[slot])
	for i in cells.size():
		if b.formation[i] != cells[i]:
			b.tap_cell(b.formation[i])
			b.tap_cell(cells[i])
	if not must(b.formation == cells, "five valid formation cells"): return {}
	var before: Dictionary = app.player.state.duplicate(true)
	var model := DogBattle.create(b.stage, b.formation, b.squad, b.foe_pm)
	if not must(model != null, "create parity simulation"): return {}
	var golden := model.run()
	b.start_button.pressed.emit()
	b.skip_intro()
	b.set_speed(SPEEDS[slot])
	for i in 16000:
		if b.mode == Screen.Mode.RESULT: break
		b._process(.125)
	if not must(b.mode == Screen.Mode.RESULT and b.board.mismatch().is_empty(), "complete native result and board agreement"): return {}
	if not must(b.sim.result() == golden, "native speed parity with deterministic simulation"): return {}
	var pushes := 0
	for e: Dictionary in b.sim.events:
		for fx: Dictionary in e.effects:
			if fx.get("source") == "current": pushes += 1
	var result := b.sim.result()
	var won: bool = result.outcome == "won"
	var p: Dictionary = app.player.state
	var delta := [p.rice-before.rice, p.stone-before.stone]
	if not must(delta == ([100+20*n, 10] if won else [0,0]), "exact rice/stone without grind"): return {}
	for key: String in ["shards","bag","dogs","team","slots","coins","treats"]:
		if not must(p[key]==before[key], "no hidden reward/power change: "+key): return {}
	if not must(p.claimed == (n if won else n-1), "claim or loss ordering"): return {}
	b.result_panel.list_button.pressed.emit()
	await frames()
	var loaded: Dictionary = SaveStore.new(dir).load_state()
	if not must(loaded.player == p, "disk recovery of earned result"): return {}
	var levels: Array = team.map(func(id: String) -> int: return p.dogs[id].level)
	print("Z-R ", JSON.stringify({"stage":n,"formation":cells,"team":team,"levels":levels,"speed":SPEEDS[slot],"outcome":result.outcome,"reason":result.reason,"ticks":result.ticks,"left":result.units_left,"current_moves":pushes,"save_version":loaded.version,"rice_delta":delta[0],"stone_delta":delta[1],"claimed":p.claimed,"source_sha256":FileAccess.get_sha256(source)}))
	app.free()
	app=null
	return {"won":won,"path":dir.path_join(SaveStore.MAIN),"ticks":result.ticks,"left":result.units_left,"pushes":pushes}

func _run() -> void:
	old_volume = Sfx.volume
	Sfx.volume = 0
	var last_stage := 61
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--end="): last_stage = int(arg.get_slice("=",1))
	var source := SOURCE
	if must(last_stage in [61,62,63] and GameData.stage_count()>=last_stage, "bounded sample endpoint") and must(FileAccess.file_exists(source), "missing baseline fixture; run paced.gd -- --keep-earned60"):
		var hash0 := FileAccess.get_sha256(SOURCE)
		for n in range(61,last_stage+1):
			var next_source := ""
			for j in LAYOUTS.size():
				var result := await play(n,j,source)
				if failed: break
				# Predetermined order, no favorable stats/loot shopping between stages.
				if result.won and next_source.is_empty(): next_source = result.path
			if failed or not must(not next_source.is_empty(), "all pre-declared formations lose stage %d" % n): break
			source=next_source
		must(hash0==FileAccess.get_sha256(SOURCE),"original v4 save untouched")
	if is_instance_valid(app): app.free()
	Sfx.volume=old_volume
	for dir: String in owned_dirs:
		for file: String in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(file))
		DirAccess.remove_absolute(dir)
	print("Z-R ", "FAIL" if failed else "PASS", " through ", last_stage)
	for i in 30: await process_frame
	quit(1 if failed else 0)
