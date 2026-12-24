extends SceneTree
## Real Main.tscn campaign attempts; isolated save and CSV. No fake result signals.

const MAIN := preload("res://ui/main.tscn")
const BattleScreen := preload("res://ui/battle_screen.gd")
var _main: Control
var _errors := 0
var _checks := 0
var _dir := "user://test_attempt_log_%d_%d" % [OS.get_process_id(), int(Time.get_unix_time_from_system() * 1000000)]


func _initialize() -> void:
	_run.call_deferred()


func ck(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_errors += 1
		printerr("FAIL: " + message)


func frames(n: int = 5) -> void:
	for i in n:
		await process_frame


func rows() -> Array[String]:
	var out: Array[String] = []
	for line: String in FileAccess.get_file_as_string(_dir + "/playtest/log.csv").split("\n"):
		if ",stage_start," in line or ",win," in line or ",loss," in line:
			out.append(line)
	return out


func check_attempt(index: int, stage: int, moves: int) -> void:
	var log := rows()
	ck(log.size() == (index + 1) * 2, "two CSV rows for attempt %d" % index)
	if log.size() < (index + 1) * 2:
		return
	var start: String = log[index * 2]
	var finish: String = log[index * 2 + 1]
	ck(",stage_start,stage=%d;" % stage in start, "correct start stage: " + start)
	ck(",win,stage=%d;" % stage in finish or ",loss,stage=%d;" % stage in finish, "real result: " + finish)
	ck(start.ends_with(";moves=%d" % moves), "start moves: " + start)
	ck(finish.ends_with(";moves=%d" % moves), "result moves: " + finish)
	print("attempt ", index, ": ", start, " | ", finish)


func swap_first_two(battle: BattleScreen) -> void:
	battle.board.cell_tapped.emit(battle.formation[0])
	battle.board.cell_tapped.emit(battle.formation[1])


func finish(battle: BattleScreen) -> void:
	for i in 3500:
		if battle.result_panel != null:
			break
		battle._process(0.25)
	ck(battle.result_panel != null, "real simulation reaches result panel")
	await frames()


func _run() -> void:
	root.size = Vector2i(360, 640)
	var state := SaveStore.default_state()
	var player := Player.new(state.player, func() -> String: return "2026-12-24")
	player.state.name = "QA"
	player.state.sound = false
	# Unlock first five stages for a later loss test; this is a synthetic progression fixture.
	for n in range(1, 6):
		ck(player.claim_stage(n).ok, "fixture unlock %d" % n)
	ck(SaveStore.new(_dir).save_state(state) == OK, "isolated test save")
	_main = MAIN.instantiate()
	_main.save_directory = _dir
	_main.playtest_enabled = true
	_main.today = func() -> String: return "2026-12-24"
	root.add_child(_main)
	await frames()

	_main.open_stage(1)
	await frames()
	var battle: BattleScreen = _main.battle
	battle.set_process(false)
	battle.reset_button.pressed.emit()
	battle.reset_button.pressed.emit()
	swap_first_two(battle)
	battle.start_button.pressed.emit()
	await finish(battle)
	check_attempt(0, 1, 1)
	# Replay directly, without setup: no carry-over.
	battle.result_panel.replay_button.pressed.emit()
	await finish(battle)
	check_attempt(1, 1, 0)
	# Return to edit formation, change positions twice, then start.
	battle.result_panel.formation_button.pressed.emit()
	swap_first_two(battle)
	swap_first_two(battle)
	battle.start_button.pressed.emit()
	await finish(battle)
	check_attempt(2, 1, 2)

	_main.open_stage(6)
	await frames()
	battle = _main.battle
	battle.set_process(false)
	battle.reset_button.pressed.emit()
	battle.reset_button.pressed.emit() # reset already-default layout must not count
	battle.start_button.pressed.emit()
	await finish(battle)
	check_attempt(3, 6, 1)
	var lost: bool = battle.sim.result().outcome == "lost"
	ck(lost, "unlevelled fixture reaches real stage-six loss")
	if lost and battle.result_panel != null:
		# Use a legal alternate setup as a deterministic move-hint fixture.
		# Reuse production handler including hint_used, formation_changed and enter_setup.
		var cells: Array[int] = battle.formation.duplicate()
		var old: int = cells[0]
		cells[0] = cells[1]
		cells[1] = old
		_main._apply_hint({"cells": cells})
		ck(battle.mode == BattleScreen.Mode.SETUP, "move hint returns to setup")
		battle.start_button.pressed.emit()
		await finish(battle)
		check_attempt(4, 6, 1)
		ck(",hint_used,stage=6;kind=move" in FileAccess.get_file_as_string(_dir + "/playtest/log.csv"), "hint telemetry")
	_main.free()
	print("PASS" if _errors == 0 else "FAIL", " campaign_attempt_log: ", _checks - _errors, "/", _checks)
	quit(0 if _errors == 0 else 1)
