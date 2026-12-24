extends SceneTree
## Ô cảnh báo đòn lan đúng như trận; gục, ăn mừng, về nhà; lời giải thích thua không khuyên bừa.

const BattleScreen := preload("res://ui/battle_screen.gd")
const Report := preload("res://ui/battle_fx/report.gd")

var _failures := 0
var _host: Control


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _open(stage: int, level: int, formation: Array[int] = [], supplied: Array[Dictionary] = []) -> BattleScreen:
	var slots := {"collar": 1, "vest": 1, "band": 1, "paws": 1}
	var team: Array = GameData.DOG_IDS.slice(0, 5)
	var squad: Array[Dictionary] = supplied.duplicate()
	if squad.is_empty():
		for id: String in team:
			squad.append(Progression.build_unit(id, {"level": level, "star": 1, "gear": {}}, slots, team))
	var battle := BattleScreen.new()
	_host.add_child(battle)
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battle.build(Progression.stage_for_battle(stage), formation, squad, Progression.foe_pm(stage), 1, _host)
	await process_frame
	await process_frame
	battle.finish_loading()
	battle.set_process(false)
	return battle


func _close(battle: BattleScreen) -> void:
	_host.remove_child(battle)
	battle.free()


func _run() -> void:
	root.size = Vector2i(360, 640)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	await process_frame
	for stage: int in [10, 20]:
		await _test_sweep(stage)
	await _test_two_sweeps()
	await _test_ending(10, 20, "won")
	await _test_ending(20, 1, "lost")
	print("PASS test_ui_poses" if _failures == 0 else "HỎNG test_ui_poses: %d lỗi" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_sweep(stage: int) -> void:
	var battle := await _open(stage, 14)
	battle.start()
	var board := battle.board
	var sweeps := 0
	var previews := 0
	var intro_seen := board.tokens.any(func(t: BattleScreen.Board.UnitToken) -> bool: return t.is_boss())
	_check(intro_seen and battle._intro_left == BattleScreen.BOSS_INTRO_MS, "màn %d: trùm có màn ra sân" % stage)
	while battle.sim.outcome.is_empty():
		battle.step_sim()
		while not battle._queue.is_empty():
			var event: Dictionary = battle._queue[0]
			var dogs := board.tokens.filter(func(t: BattleScreen.Board.UnitToken) -> bool: return not t.unit.is_foe and t.shown_hp > 0)
			var cells := {}
			for dog: BattleScreen.Board.UnitToken in dogs:
				cells[dog.unit.id] = dog.shown_cell
			battle._hold_left = 0.0
			battle._play_next()
			if event.kind == "windup":
				previews += int(not board.danger_cells().is_empty())
			if event.kind == "sweep":
				sweeps += 1
				var shown := board.danger_cells()
				var centre: int = cells[int(event.target)]
				_check(shown == board.sweep_area(centre), "màn %d: ô sáng không quanh mục tiêu" % stage)
				var hit := {}
				for effect: Dictionary in event.effects:
					if effect.kind in ["damage", "blocked"]:
						hit[int(effect.unit)] = true
				var inside := {}
				for id: int in cells:
					if cells[id] in shown:
						inside[id] = true
				_check(hit.keys().size() == inside.keys().size() and hit.keys().all(func(id: int) -> bool: return inside.has(id)),
						"màn %d: trận đánh trúng %s, ô sáng chứa %s" % [stage, hit.keys(), inside.keys()])
				board.advance(1000.0, 1)
				_check(board.danger_cells().is_empty(), "màn %d: đòn xong thì tắt ô" % stage)
		battle._hold_left = 0.0
		board.advance(300.0, 1)
	_check(sweeps > 0 and previews > 0, "màn %d: phải thấy quét (%d) và cảnh báo lúc lấy đà (%d)" % [stage, sweeps, previews])
	_close(battle)


## So theo hai mục tiêu do DogBattle thật chọn, không tự đoán mục tiêu trong bài kiểm.
func _combine(a: Array[int], b: Array[int]) -> Array[int]:
	var cells := a.duplicate()
	for cell: int in b:
		if cell not in cells:
			cells.append(cell)
	cells.sort()
	return cells


func _test_two_sweeps() -> void:
	var early := preload("res://tools/balance/early.gd").arrival(18)
	# Đổi chỗ hai cún đầu từ đội mặc định; hai Hộ Vệ lấy đà về hai phía.
	var battle := await _open(18, 1, [16, 22, 18, 25, 29], early.squad_for_stage(18))
	battle.start()
	battle.skip_intro()
	var board := battle.board
	var pair_seen := false
	var strike_and_preview_seen := false
	while battle.sim.outcome.is_empty() and not (pair_seen and strike_and_preview_seen):
		battle.step_sim()
		var previous: Dictionary = {}
		while not battle._queue.is_empty():
			var event: Dictionary = battle._queue[0]
			battle._hold_left = 0.0
			battle._play_next()
			if event.kind == "windup" and event.effects.is_empty() and previous.get("kind") == "windup" \
					and previous.effects.is_empty() and previous.target != event.target:
				var left := board.sweep_area(board.tokens[int(previous.target)].shown_cell)
				var right := board.sweep_area(board.tokens[int(event.target)].shown_cell)
				var both := _combine(left, right)
				_check(board.danger_cells() == both, "màn 18 nhịp %d: hai trùm lấy đà, hiện %s cần %s" % [event.tick, board.danger_cells(), both])
				pair_seen = true
			if event.kind == "sweep" and board.tokens.any(func(t: BattleScreen.Board.UnitToken) -> bool: return t.shown_windup and t.shown_hp > 0):
				var strike := board.sweep_area(board.tokens[int(event.target)].shown_cell)
				var shown := board.danger_cells()
				board.advance(1000.0, 1) # Hết hiệu ứng va chạm, cảnh báo của con kia vẫn còn.
				var both := _combine(strike, board.danger_cells())
				if both.size() > strike.size():
					_check(shown == both, "màn 18 nhịp %d: đòn quét che mất cảnh báo khác: hiện %s cần %s" % [event.tick, shown, both])
					strike_and_preview_seen = true
			previous = event
		battle._hold_left = 0.0
		board.advance(300.0, 1)
	_check(pair_seen and strike_and_preview_seen, "màn 18 phải có cả hai lần cảnh báo chồng nhau")

	# Hai đòn vừa phát: vùng giao không biến mất khi đòn ngắn hết hạn.
	battle.enter_setup()
	var first := board.sweep_area(11)
	var second := board.sweep_area(7)
	board.flash_sweep(11, 100.0)
	board.advance(50.0, 1)
	board.flash_sweep(7, 120.0)
	_check(board.danger_cells() == _combine(first, second), "không ghi đè vùng quét chưa hết")
	board.advance(50.0, 1)
	_check(board.danger_cells() == second, "chỉ vùng quét hết hạn mới tắt")
	board.advance(70.0, 1)
	_check(board.danger_cells().is_empty(), "không còn cảnh báo ma sau cả hai đòn")
	board.flash_sweep(7, 200.0)
	battle.enter_setup()
	_check(board.danger_cells().is_empty(), "dựng lại bàn không mang cảnh báo cũ sang")
	_close(battle)


func _test_ending(stage: int, level: int, outcome: String) -> void:
	var battle := await _open(stage, level)
	battle.start()
	battle.skip_intro()
	var frames := 0
	while battle.mode == BattleScreen.Mode.FIGHT and frames < 20000:
		battle._process(0.05)
		frames += 1
	_check(battle.sim.outcome == outcome, "màn %d cấp %d: mong %s, được %s" % [stage, level, outcome, battle.sim.outcome])
	_check(battle.mode == BattleScreen.Mode.ENDING, "có màn cuối trước khi hiện kết quả")
	var dogs := battle.board.tokens.filter(func(t: BattleScreen.Board.UnitToken) -> bool: return not t.unit.is_foe)
	if outcome == "won":
		var styles := {}
		for dog: BattleScreen.Board.UnitToken in dogs:
			if dog.shown_hp > 0:
				styles[dog._act.style] = true
		_check(styles.size() == dogs.filter(func(t: BattleScreen.Board.UnitToken) -> bool: return t.shown_hp > 0).size(),
				"mỗi con ăn mừng một kiểu: %s" % [styles.keys()])
	else:
		for dog: BattleScreen.Board.UnitToken in dogs:
			_check(dog.visible and dog._move.to.y > dog.position.y, "thua: cả đàn cùng đi về")
	for i: int in 12:
		battle.board.advance(50.0, 1)
	for foe: BattleScreen.Board.UnitToken in battle.board.tokens:
		if foe.unit.is_foe and foe.shown_hp <= 0:
			_check(not foe.visible, "quái gục phải tan hẳn")
	battle.board.skipped.emit()
	_check(battle.mode == BattleScreen.Mode.RESULT, "chạm thì qua màn cuối")
	var panel := battle.result_panel
	_check(not "Thử" in panel.reason_label.text, "không khuyên khi chưa thử: " + panel.reason_label.text)
	if outcome == "lost":
		panel.show_hint("Đổi chỗ Vàng", "Đổi giúp")
		_check(not panel.reason_label.visible and panel.hint_label.visible, "có gợi ý đã thử thì chỉ hiện nó")
	_close(battle)
