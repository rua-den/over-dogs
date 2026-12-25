extends SceneTree
## Fixed 20 real UI fights per simulated day, including every loss. No win prediction or direct stage claim.
const Pacing := preload("res://tools/balance/pacing.gd")
const Screen := preload("res://ui/battle_screen.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
var app: Control
var dir: String
var loss := 0
var grind := 0
var daily_count := 0
var last_chest_day := -1
var failed := false
var current_volume := 0.0
var fights := 0
var checkpoint_day := ""

func _initialize() -> void:
	call_deferred("_run")

func frames() -> void:
	for j in 4: await process_frame

func mount_app() -> void:
	if app != null: app.free()
	app = preload("res://ui/main.tscn").instantiate()
	app.save_directory = dir
	app.today = func() -> String: return checkpoint_day if not checkpoint_day.is_empty() else Time.get_date_string_from_unix_time(1798848000 + int(fights / 20) * 86400)
	app.playtest_enabled = false
	root.add_child(app)
	await frames()

func play(n: int, cells: Array[int] = []) -> String:
	var day := int(fights / 20)
	if app.unlocked("chest") and day != last_chest_day:
		if app.player.claim_daily().ok:
			last_chest_day = day
			daily_count += 1
	if app.unlocked("level"): Pacing.spend(app.player, {})
	if app.battle == null or app.battle.stage.id!=n:
		app.go("map",{"stage":n})
		await frames()
		if app.screen.selected!=n or app.screen.fight_button.disabled:
			printerr("INVALID route ",n)
			return "error"
		app.screen.fight_button.pressed.emit()
		await frames()
	var b: Screen = app.battle
	b.finish_loading()
	b.set_process(false)
	if cells.size()>0:
		for i in cells.size():
			if b.formation[i] != cells[i]:
				b.tap_cell(b.formation[i])
				b.tap_cell(cells[i])
		if b.formation != cells:
			printerr("ILLEGAL placement")
			return "error"
	b.start_button.pressed.emit()
	b.skip_intro()
	b.set_speed(4)
	for step in 8000:
		if b.mode==Screen.Mode.RESULT: break
		b._process(.125)
	fights+=1
	if b.mode!=Screen.Mode.RESULT or b.board.mismatch()!="": return "error"
	var outcome := b.sim.outcome
	print("PLAY ",n," ",outcome," tick=",b.sim.tick," left=",b.sim.result().units_left," cells=",b.formation," levels=",app.player.state.team.map(func(id: String) -> int: return app.player.state.dogs[id].level)," rice=",app.player.state.rice," forge=",app.player.state.stone," meal=",app.player.state.meal.id)
	b.result_panel.list_button.pressed.emit()
	await frames()
	if fights % 20 == 0:
		print("DAY ", int(fights/20), " end_claimed=", app.player.state.claimed, " fights=", fights, " chests=",daily_count)
	return outcome


# Blind fixed order, never checks simulation outcome before actually starting a fight.
func layouts(n: int) -> Array:
	var orig: Array[int] = []
	orig.assign(app.state.formation.slice(0, app.player.team_for_stage(n).size()))
	var proposals: Array = [orig.duplicate()]
	# Standard formations available to any player, fixed before observing a result.
	for seed: Array in [[22,16,18,25,29], [17,16,18,22,27], [20,16,18,26,28], [16,18,15,25,29]]:
		var preset: Array[int] = []
		preset.assign(seed.slice(0, orig.size()))
		if preset not in proposals: proposals.append(preset)
	for slot in orig.size():
		for cell in range(15,30):
			if cell == orig[slot]: continue
			var moved := orig.duplicate()
			var occupied := orig.find(cell)
			if occupied >= 0: moved[occupied]=orig[slot]
			moved[slot]=cell
			if moved not in proposals: proposals.append(moved)
	return proposals

func _run() -> void:
	current_volume=Sfx.volume
	Sfx.volume=0
	dir = "user://dev_earned_"+str(Time.get_ticks_usec())
	await mount_app()
	app.screen.name_edit.text="Vàng"
	app.screen.primary_button.pressed.emit()
	await frames()
	app.screen.primary_button.pressed.emit()
	await frames()
	app.screen.primary_button.pressed.emit()
	await frames()

	var to_stage := mini(60,GameData.stage_count())
	for n in range(1,to_stage+1):
		var trial := 0
		var won := false
		if app.player.state.claimed != n-1:
			failed=true;break
		for cells: Array[int] in layouts(n):
			trial += 1
			# Any meal must be owned and can only be selected after five real losses.
			if trial == 6 and app.unlocked("meals"): app.player.choose_meal("comnam")
			var result := await play(n,cells)
			if result == "won":
				won=true; break
			if result != "lost" or trial >= 40: break
		if not won or SaveStore.new(dir).load_state().player.claimed != n:
			printerr("PACED_WALL ",n," attempts=",trial)
			failed=true;break
		if n in [10,20,30,40,50,60]:
			var before: Dictionary = app.player.state.duplicate(true)
			# Reload at the same virtual instant; fight 80 ends at a day boundary.
			checkpoint_day = before.day
			await mount_app()
			checkpoint_day = ""
			if before != app.player.state: failed=true;break
			print("CHECKPOINT ", n, " fights=",fights," day=",int((fights-1)/20)+1, " chests=",daily_count)
	# For downstream migration tests only. Never overwrite a previous fixture or use the normal player save.
	if "--keep-earned60" in OS.get_cmdline_user_args() and not failed:
		var output := "user://qa_earned60"
		var target := output.path_join(SaveStore.MAIN)
		if app.player.state.claimed != 60 or FileAccess.file_exists(target) or DirAccess.make_dir_recursive_absolute(output) != OK:
			failed = true
		elif DirAccess.copy_absolute(dir.path_join(SaveStore.MAIN), target) != OK:
			failed = true
		else:
			print("EARNED_FIXTURE claimed=60 sha256=", FileAccess.get_sha256(target), " path=", target)
	print("PACED result=",app.player.state.claimed,"/",to_stage," real_fights=",fights," simulated_days=",int((fights-1)/20)+1," chests=",daily_count)
	for node: Node in root.find_children("*","AudioStreamPlayer",true,false):
		(node as AudioStreamPlayer).stop()
		(node as AudioStreamPlayer).stream=null
	app.free()
	Sfx.volume=current_volume
	for f in 30: await process_frame
	for filename: String in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(filename))
	DirAccess.remove_absolute(dir)
	quit(1 if failed else 0)
