extends SceneTree
## UI developer regression. Uses the committed, genuinely earned M90 v5 fixture.
## Optional graphical mode writes true viewport PNGs + physical tap geometry.
## An independent lane must repeat acceptance on the frozen combined product.
const MAIN := preload("res://ui/main.tscn")
const BS := preload("res://ui/battle_screen.gd")
const Board := preload("res://ui/board.gd")
const SOURCE := "res://tests/fixtures/c16-pilot/0/save.json"
const LOCKED := "res://tests/fixtures/c16-pilot/0/unread.json"
const DAY := "2026-12-27"
const SHA := "75f16bd9b440c438e7f563f1d9e48542b3198615552620512e4e78df0868b3d4"
var main: Control
var checks := 0
var failures := 0
var geometry := {}
var captures := []
var output := ""
var case_root := ""


func _initialize() -> void:
	run.call_deferred()


func ck(ok: bool, title: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL Expedition UI: ", title)
	return ok


func frames(n: int = 4) -> void:
	for i: int in n:
		await process_frame


func picture(label: String) -> void:
	if output.is_empty() or DisplayServer.get_name() == "headless":
		return
	await frames(2)
	var img := root.get_texture().get_image()
	if not ck(img != null and not img.is_empty() and img.get_size() == Vector2i(root.size), "actual framebuffer " + label):
		return
	var dst := output.path_join(label + ".png")
	ck(img.save_png(dst) == OK, "write PNG " + label)
	captures.append({"file": dst.get_file(), "width": img.get_width(), "height": img.get_height(), "sha256": FileAccess.get_sha256(dst)})


func mark(node: Control, label: String) -> bool:
	if not ck(is_instance_valid(node) and node.is_visible_in_tree(), "visible " + label):
		return false
	var rect := node.get_global_rect()
	var physical := root.get_final_transform() * rect
	geometry[label] = {"physical": [physical.position.x, physical.position.y, physical.size.x, physical.size.y], "logical": [rect.position.x, rect.position.y, rect.size.x, rect.size.y], "text": node.text if node is Button or node is Label else "", "accessible": node.accessibility_name}
	return ck(root.get_visible_rect().grow(1).encloses(rect), "unclipped " + label)


func tap(node: Button, label: String) -> bool:
	if not mark(node, label):
		return false
	if not ck(not node.disabled, "enabled " + label):
		return false
	# Send real mouse down then up at the same logical point; root transforms it.
	var point := node.get_global_rect().get_center()
	var e := InputEventMouseButton.new()
	e.position = point
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	root.push_input(e, true)
	e = e.duplicate()
	e.pressed = false
	root.push_input(e, true)
	await frames()
	return true


func open_save(directory: String, source: String = "") -> void:
	if main != null:
		main.free()
		main = null
		await frames()
	if source != "":
		DirAccess.make_dir_recursive_absolute(directory)
		ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(source), directory.path_join(SaveStore.MAIN)) == OK, "copy immutable fixture")
	main = MAIN.instantiate()
	main.save_directory = directory
	main.today = func() -> String: return DAY
	main.playtest_enabled = false
	root.add_child(main)
	await frames(8)


func bytes_on_disk() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(main.save_directory.path_join(SaveStore.MAIN))


func choose_cells(b: BS, target: Array[int]) -> bool:
	var centres := []
	for cell in range(15, 30):
		var p: Vector2 = root.get_final_transform() * (b.board.get_global_transform() * b.board.centre(cell))
		centres.append([cell, p.x, p.y])
	geometry["board"] = {"centres": centres, "before": b.formation.duplicate(), "desired": target.duplicate()}
	for i in target.size():
		if b.formation[i] == target[i]:
			continue
		# Real battle tile controls and selection, same path as player taps.
		if not await tap(b.board.cell_buttons[b.formation[i]], "arrange-from-%d" % i):
			return false
		if not await tap(b.board.cell_buttons[target[i]], "arrange-to-%d" % i):
			return false
	return ck(b.formation == target, "actual battle arrangement")


func candidate_cells(b: BS, outcome: String, attempts: int = 300) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 28724
	var cells: Array[int] = []
	cells.assign(b.formation)
	for attempt: int in attempts:
		var proof := DogBattle.create(b.stage, cells, b.squad, b.foe_pm)
		if proof != null:
			proof.record_events = false
			if proof.run().outcome == outcome:
				return cells
		var free := range(15, 30)
		cells.clear()
		for i in b.squad.size():
			cells.append(free.pop_at(rng.randi_range(0, free.size() - 1)))
	return []


func finish(b: BS, wanted: String, capture: bool = true) -> bool:
	b.set_process(false)
	b.skip_intro()
	b.set_speed(4)
	var steps := 0
	while steps < 8000 and b.mode != BS.Mode.RESULT:
		b._process(0.25)
		steps += 1
		if steps == 8 and capture:
			await picture("live")
	if not ck(b.mode == BS.Mode.RESULT and b.sim.outcome == wanted, "real simulator result " + wanted):
		return false
	await frames(6)
	return true


func unlocked_flow(directory: String, kind: String) -> bool:
	await open_save(directory, SOURCE)
	if not ck(main.screen_name == "home" and main.player.expedition_available(), "read M90 enables optional Yard entry"):
		return false
	# A controlled weaker but genuine owned team is used only in the loss
	# test fixture. No enemy stat, reward, simulation or ledger is injected.
	if kind == "loss":
		if not ck(main.save_team_formation(["bao", "dau", "xoay", "bong", "xu"], main.state.formation), "prepare weaker owned roster on isolated fixture"):
			return false
		main.go("home")
		await frames()
	var old: Dictionary = main.player.state.duplicate(true)
	var formation: Array = main.state.formation.duplicate()
	var campaign_speed: int = int(main.state.speed)
	var initial_bytes := bytes_on_disk()
	ck(main.screen.primary_button.text == OdLocale.text("Chơi lại màn %d", 90), "existing primary still replays M90")
	for dog: Control in main.screen.dogs:
		ck(not dog.get_global_rect().intersects(main.screen._bottom.get_global_rect()), "Yard dog is not on the new optional CTA")
	await picture("yard")
	if not await tap(main.screen.modes_button, "yard-entry-modes"):
		return false
	if not ck(main.overlay != null, "real mode chooser"): return false
	await picture("yard-entry-modes")
	if not await tap(main.overlay.find_child("Mode_expedition",true,false), "yard-entry"):
		return false
	if not ck(main.screen_name == "expedition" and main.screen.encounter.wave == 1, "actual lobby wave1"):
		return false
	mark(main.screen.seed_label, "seed")
	mark(main.screen.wave_label, "wave")
	mark(main.screen.difficulty_label, "difficulty")
	mark(main.screen.reward_label, "reward-quote")
	ck(main.screen.seed_label.text.contains(str(Expedition.SEED)), "canonical seed visible")
	await picture("preview")
	if not await tap(main.screen.primary_button, "preview-start"):
		return false
	var b: BS = main.battle
	if not ck(b != null and b.stage.mode == "expedition" and b.stage == main.player.expedition_stage() and b.mode == BS.Mode.SETUP, "real BattleScreen setup, not campaign M91"):
		return false
	ck(not b.team_button.visible and b.board.background.resource_path == Board.background_for(b.stage.arena_stage).resource_path, "own route controls and exact reused ground")
	var want := "lost" if kind == "loss" else "won"
	var cells := candidate_cells(b, want, 30 if kind == "loss" else 300)
	if kind == "loss":
		# If the first scout wave is deliberately easy, reach a real later loss
		# by winning, saving, and opening each prior wave through actual buttons.
		var prior_wins := 0
		while cells.is_empty() and prior_wins < 14:
			var win_cells := candidate_cells(b, "won")
			if not ck(not win_cells.is_empty(), "legal preceding actual wave win"):
				return false
			if not await choose_cells(b, win_cells) or not await tap(b.start_button, "prep-start-%d" % prior_wins) or not await finish(b, "won", false):
				return false
			if not await tap(b.result_panel.list_button, "prep-next-%d" % prior_wins):
				return false
			b = main.battle
			prior_wins += 1
			if not ck(b.stage.wave == prior_wins + 1 and main.player.expedition_progress().cleared == prior_wins, "earned prior wave committed"):
				return false
			cells = candidate_cells(b, want, 30)
		old = main.player.state.duplicate(true)
		initial_bytes = bytes_on_disk()
		geometry["loss_wave"] = b.stage.wave
	var starting_wave: int = b.stage.wave
	if not ck(not cells.is_empty(), "real deterministic test formation " + want):
		return false
	if not await choose_cells(b, cells):
		return false
	await picture("setup")
	ck(main.player.state == old and main.state.formation == formation and bytes_on_disk() == initial_bytes, "no progress or saved formation during preview")
	if kind == "writefail":
		main.store.blocked_file = SaveStore.MAIN
	if not await tap(b.start_button, "battle-start"):
		return false
	if not ck(main._expedition_launch == b.sim and b.mode == BS.Mode.FIGHT, "real Start captured actual sim"):
		return false
	if not await finish(b, want):
		return false
	var panel := b.result_panel
	ck(panel.list_button.visible and panel.home_button.visible and panel.stats_button.visible, "clear primary, stats and Yard result actions")
	mark(panel.home_button, "result-yard")
	mark(panel.stats_button, "result-stats")
	mark(panel.list_button, "result-continue")
	mark(panel.receipt_note, "result-receipt")
	await picture("result")
	if kind != "writefail":
		if not await tap(panel.stats_button, "result-stats-open"):
			return false
		ck(panel.stats_scroll.visible and not panel.stats_actions.visible and panel.list_button.visible, "stats never expose won-wave replay")
		mark(panel.list_button, "result-expanded-continue")
		await picture("stats")
		if not await tap(panel.stats_button, "result-stats-close"):
			return false
	if want == "lost":
		ck(main.player.state == old and main.state.formation == formation and bytes_on_disk() == initial_bytes, "actual loss preserves progress, wallet and save")
		if not await tap(panel.list_button, "result-retry"):
			return false
		ck(main.battle != b and main.battle.stage.wave == starting_wave and main.battle.stage.seed == Expedition.SEED, "retry same canonical losing wave")
		return true
	var quoted := Expedition.reward(1)
	var paid: Dictionary = main.player.state.duplicate(true)
	ck(paid.rice == int(old.rice) + int(quoted.rice) and paid.stone == int(old.stone) + int(quoted.stone), "actual first clear gives exact one reward")
	ck(main.player.expedition_progress().cleared == 1, "actual one wave cleared")
	ck(main.state.formation == formation and int(main.state.speed) == campaign_speed, "does not write campaign formation or speed")
	var base := paid.duplicate(true)
	base.erase("expedition")
	base.rice = old.rice
	base.stone = old.stone
	ck(base == old, "all independent campaign fields preserved")
	main._on_expedition_finished(b.sim.result(), b)
	ck(main.player.state == paid, "duplicate stale callback does not grant")
	if kind == "writefail":
		ck(main.unsaved == "failed" and panel.list_button.disabled and main.save_button.visible and bytes_on_disk() == initial_bytes, "failed write blocks next and keeps persisted pre-win state")
		mark(main.save_button, "save-retry")
		await picture("write-failed")
		main.open_expedition()
		ck(main.battle == b and main.player.state == paid, "no next launch during failed save")
		main.store.blocked_file = ""
		if not await tap(main.save_button, "save-retry-active"):
			return false
		ck(main.unsaved.is_empty() and not panel.list_button.disabled, "actual retry saves same receipt and opens next")
	var fresh: Dictionary = SaveStore.new(directory).load_state()
	ck(fresh.player == paid and int(fresh.version) == 6, "cold persisted v6 exactly once")
	ck(not panel.list_button.disabled and panel.receipt_note.text.contains(Player.group(int(quoted.rice))), "saved reward and enabled next action")
	await picture("saved-result")
	if kind == "win":
		if not await tap(panel.list_button, "saved-result-next"):
			return false
		if not ck(main.battle != b and main.battle.stage.wave == 2 and main.battle.stage.seed == Expedition.SEED, "direct next CTA launches canonical wave2"):
			return false
		if not await tap(main.battle.back_button, "next-setup-back"):
			return false
		if not ck(main.screen_name == "expedition", "setup Back returns expedition preview"):
			return false
		if not await tap(main.screen.back_button, "next-preview-yard"):
			return false
	else:
		if not await tap(panel.home_button, "saved-result-yard"):
			return false
	if not ck(main.screen_name == "home", "returns Yard"):
		return false
	await open_save(directory)
	ck(main.screen_name == "home" and main.player.expedition_progress().cleared == 1, "cold reentry resumes from saved watermark")
	if not await tap(main.screen.modes_button, "resume-yard-entry-modes"):
		return false
	if not ck(main.overlay != null, "real mode chooser"): return false
	await picture("resume-yard-entry-modes")
	if not await tap(main.overlay.find_child("Mode_expedition",true,false), "resume-yard-entry"):
		return false
	ck(main.screen.encounter.wave == 2 and main.screen.encounter.seed == Expedition.SEED, "lobby resumes wave2 unchanged seed")
	await picture("resume")
	if not await tap(main.screen.primary_button, "resume-start"):
		return false
	return ck(main.battle.stage.wave == 2, "actual next battle uses wave2")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var kind := "win" if args.size() < 4 else args[3]
	var lang := "vi" if args.size() < 3 else args[2]
	root.size = Vector2i(412, 915) if args.size() >= 2 and args[1] == "large" else Vector2i(320, 568)
	if args.size() >= 1:
		output = args[0]
		if not ck(output.is_absolute_path() and DirAccess.dir_exists_absolute(output), "isolated output dir"):
			quit(1)
			return
	case_root = "user://test_expedition_ui_%s" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(case_root)
	OdLocale.preference_path = case_root.path_join("lang.cfg")
	ck(OdLocale.change(lang) == OK, "set locale")
	ck(FileAccess.get_sha256(SOURCE) == SHA, "unchanged genuinely earned M90 source")
	await open_save(case_root.path_join("unread"), LOCKED)
	ck(not main.unlocked("expedition") and main.screen_name == "reward", "unread M90 still story-gated")
	main.go("expedition")
	ck(main.screen_name == "reward" and main.battle == null, "direct locked route cannot bypass")
	var good := await unlocked_flow(case_root.path_join("read"), kind)
	ck(good, "entire actual unlocked flow")
	if output != "":
		for pair in [["geometry.json", geometry], ["frames.json", captures]]:
			var f := FileAccess.open(output.path_join(pair[0]), FileAccess.WRITE)
			ck(f != null and f.store_string(JSON.stringify(pair[1], "\t") + "\n"), "write " + pair[0])
			if f != null:
				f.close()
	if main != null:
		if main.battle != null and main.battle.is_loading():
			main.battle.finish_loading()
		for audio: AudioStreamPlayer in root.find_children("*", "AudioStreamPlayer", true, false):
			audio.stop()
			audio.stream = null
		main.free()
		await frames(12)
		await create_timer(0.12, true, false, true).timeout
	print("%s Expedition UI kind=%s checks=%d failures=%d" % ["PASS" if failures == 0 else "FAIL", kind, checks, failures])
	quit(0 if failures == 0 else 1)
