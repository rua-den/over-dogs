extends SceneTree
## Màn trận trên DogBattle: đổi chỗ hai cún > bắt đầu > hết trận > kết quả, không qua màn gốc.
## Tự gọi _process với delta giả nên chạy nhanh. Không đụng bản lưu.

const FRAME := 1.0 / 30.0
const BattleScreen := preload("res://ui/battle_screen.gd")
const BenchScreen := preload("res://ui/bench_screen.gd")
const UiTheme := preload("res://ui/ui_theme.gd")
const Report := preload("res://ui/battle_fx/report.gd")

var _failures: int = 0
var _host: Control
var _results: Array[Dictionary] = []
var _left: int = 0


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _open(n: int, speed: int = 1, foe_pm: int = 0) -> BattleScreen:
	for child: Node in _host.get_children():
		_host.remove_child(child)
		child.free()
	_results.clear()
	var battle := BattleScreen.new()
	_host.add_child(battle)
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var player := Player.new(Player.default_state())
	var formation: Array[int] = [22, 16, 18, 25, 29]
	battle.build(Progression.stage_for_battle(n), formation, player.squad_for_stage(n),
			foe_pm if foe_pm > 0 else Progression.foe_pm(n), speed, _host)
	battle.set_process(false)
	battle.fight_finished.connect(func(result: Dictionary) -> void: _results.append(result))
	battle.left.connect(func() -> void: _left += 1)
	await process_frame
	await process_frame
	return battle


func _check_targets(where: String) -> void:
	for node: Node in _host.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree():
			_check(button.size.x >= 44 and button.size.y >= 44,
					"%s: vùng chạm '%s' chỉ %s" % [where, button.text, button.size])


## Chạy tới bảng kết quả; trả số giây giả đã trôi. Sau mỗi nhịp đã phát xong,
## trạng thái đang hiển thị phải bằng trạng thái trận.
func _play(battle: BattleScreen) -> float:
	var elapsed := 0.0
	var wrong := ""
	while battle.mode != BattleScreen.Mode.RESULT and elapsed < 600.0:
		battle._process(FRAME)
		elapsed += FRAME
		if wrong == "" and battle._queue.is_empty():
			wrong = battle.board.mismatch()
		if wrong == "":
			wrong = battle.board.label_overlap()
	_check(wrong == "", "hiển thị lệch trận: " + wrong)
	return elapsed


func _expected(battle: BattleScreen, formation: Array[int]) -> Dictionary:
	return DogBattle.create(battle.stage, formation, battle.squad, battle.foe_pm).run()


func _drag_test(battle: BattleScreen, touch: bool, dst: int) -> void:
	var before := battle.formation.duplicate()
	var board := battle.board
	var start := board.global_position + board.centre(before[0])
	var end := board.global_position + board.centre(dst)
	var down: InputEvent = InputEventScreenTouch.new() if touch else InputEventMouseButton.new()
	if not touch:
		down.button_index = MOUSE_BUTTON_LEFT
	down.position = start
	down.pressed = true
	root.push_input(down, true)
	var move: InputEvent = InputEventScreenDrag.new() if touch else InputEventMouseMotion.new()
	move.position = end
	root.push_input(move, true)
	_check(board.tokens[0].selected and board.tokens[0].position != board.cell_position(before[0]), "cún đi theo tay kéo")
	var up: InputEvent = down.duplicate()
	up.pressed = false
	up.position = end
	root.push_input(up, true)
	if dst < 15:
		_check(before == battle.formation, "không thả sang sân địch")
	else:
		_check(battle.formation[0] == dst and (not before.has(dst) or battle.formation[before.find(dst)] == before[0]), "thả đổi chỗ")
	_check(not board.tokens[0].selected, "thả xong tắt vòng chọn")


func _run() -> void:
	root.size = Vector2i(360, 640)
	_host = Control.new()
	_host.theme = UiTheme.make()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	await process_frame
	_check(GameData.validate().is_empty(), "dữ liệu hợp lệ")

	# Màn 1 (đuổi quái) và màn 4 (giữ cọc) ở cả ba tốc độ.
	for n: int in [1, 4]:
		var durations := {}
		for speed: int in [1, 2, 4]:
			var battle: BattleScreen = await _open(n)
			_check_targets("xếp đội")
			if n == 1 and speed == 1:
				_drag_test(battle, false, 16)
				_drag_test(battle, true, 17)
				_drag_test(battle, true, 3)
				battle.reset_formation()
			var before: Array[int] = battle.formation.duplicate()
			battle.board.cell_buttons[before[0]].pressed.emit()
			battle.board.cell_buttons[before[1]].pressed.emit()
			_check(battle.formation[0] == before[1] and battle.formation[1] == before[0], "đổi chỗ hai cún")
			var formation: Array[int] = battle.formation.duplicate()
			battle.start_button.pressed.emit()
			if n == 1 and speed == 1:
				battle.pause_button.pressed.emit()
				for expected: int in [2, 4, 1]:
					battle.speed_button.pressed.emit()
					_check(battle.speed == expected and battle.speed_button.text == "×%d" % expected and battle.paused, "cycle updates current label independently of Pause")
				battle.pause_button.pressed.emit()
			for click_index in 3:
				if battle.speed == speed: break
				battle.speed_button.pressed.emit()
			await process_frame
			_check_targets("trong trận")
			durations[speed] = _play(battle)
			var want := _expected(battle, formation)
			_check(_results.size() == 1 and JSON.stringify(_results[0]) == JSON.stringify(want), "%d ×%d: fight_finished" % [n, speed])
			_check(battle.result_panel != null, "có bảng kết quả")
			if battle.result_panel == null:
				continue
			await process_frame
			_check_targets("kết quả")
			var panel := battle.result_panel
			_check(JSON.stringify(panel.shown) == JSON.stringify(want), "%d ×%d: kết quả khác DogBattle.run()" % [n, speed])
			_check(panel.title_label.text == {"won": "THẮNG", "lost": "THUA"}[want.outcome], "%d ×%d: tiêu đề" % [n, speed])
			var seconds := ("%.1f" % (want.ticks * DogBattle.TICK_MS / 1000.0)).replace(".", ",")
			_check(panel.seconds_label.text.ends_with("· %s giây" % seconds), "%d ×%d: số giây" % [n, speed])
			_check(panel.rows.size() == battle.squad.size(), "đủ dòng đóng góp")
			_check(not panel.reason_label.text.is_empty(), "có lời giải thích")
			print("màn %d ×%d: %s sau %s giây trận, %.1f giây giả" % [n, speed, want.outcome, seconds, durations[speed]])
		_check(durations[1] > durations[2] and durations[2] > durations[4], "tốc độ cao thì xong sớm hơn")

	# Đổi tốc độ giữa trận, tạm dừng, khựng lâu, hỏi khi lùi: kết quả vẫn vậy.
	var battle: BattleScreen = await _open(10)
	var formation: Array[int] = battle.formation.duplicate()
	battle.start()
	battle.set_speed(4)
	battle._process(30.0)
	_check(battle.sim.tick <= BattleScreen.MAX_STEPS_PER_FRAME, "sau khựng không tua bù quá mức")
	battle.pause_button.pressed.emit()
	var tick := battle.sim.tick
	for i: int in 60:
		battle._process(FRAME)
	_check(battle.sim.tick == tick, "tạm dừng thì không chạy nhịp")
	battle.pause_button.pressed.emit()
	battle.back_button.pressed.emit()
	_check(battle.confirm != null, "lùi giữa trận phải hỏi")
	battle._process(1.0)
	_check(battle.sim.tick == tick, "đang hỏi thì trận đứng yên")
	battle.go_back()
	_check(battle.confirm == null and battle.mode == BattleScreen.Mode.FIGHT, "lùi lần nữa đóng hộp hỏi")
	for i: int in 40:
		battle.set_speed([1, 2, 4][i % 3])
		battle._process(FRAME * 3)
	_play(battle)
	_check(JSON.stringify(battle.result_panel.shown) == JSON.stringify(_expected(battle, formation)), "đổi tốc độ giữa trận không đổi kết quả")
	battle.result_panel.replay_button.pressed.emit()
	_check(battle.mode == BattleScreen.Mode.FIGHT and battle.sim.tick == 0, "đánh lại")
	_play(battle)
	battle.result_panel.formation_button.pressed.emit()
	_check(battle.mode == BattleScreen.Mode.SETUP, "đổi đội hình")
	_test_cards(battle)
	battle.go_back()
	_check(_left == 1, "lùi từ xếp đội phát left")

	await _test_loss_reason()
	await _test_bench()

	print("PASS test_ui_flow" if _failures == 0 else "HỎNG test_ui_flow: %d lỗi" % _failures)
	quit(1 if _failures > 0 else 0)


## Trước trận: chạm cún hay quái đều hiện thẻ và tô tầm đánh.
func _test_cards(battle: BattleScreen) -> void:
	var foe: DogUnit = battle.sim.units[battle.squad.size()]
	battle.tap_cell(foe.cell)
	_check(battle.board.card.visible and battle.board.range_id == foe.id, "thẻ quái")
	battle.tap_cell(battle.formation[0])
	_check(battle.board.card.visible and battle.board.range_id == 0, "thẻ cún")
	battle.tap_cell(battle.formation[0])
	_check(not battle.board.card.visible and battle.board.range_id == -1, "chạm lại thì tắt thẻ")


## Thua thì nói đúng con gục đầu tiên và kẻ hạ nó.
func _test_loss_reason() -> void:
	var battle: BattleScreen = await _open(5, 4, 6000)
	battle.start()
	_play(battle)
	var fall: Dictionary = Report.first_fall(battle.sim)
	var text := battle.result_panel.reason_label.text
	_check(battle.sim.outcome == "lost", "trận khó phải thua")
	_check(not fall.is_empty() and text.contains("%s gục sớm nhất" % fall.victim.name) and text.contains(fall.killer.name),
			"lý do thua: " + text)


func _test_bench() -> void:
	for child: Node in _host.get_children():
		_host.remove_child(child)
		child.free()
	var bench := BenchScreen.new()
	_host.add_child(bench)
	await process_frame
	_check(bench.duration_buttons.has(1) and bench.duration_buttons.has(10), "chọn được 1 hoặc 10 phút")
	bench.set_process(false)
	bench.start(600.0)
	bench.battle.set_process(false)
	_check(bench.battle.speed == 4, "đo ở ×4")
	# Đợi bàn dàn trang, không thì mọi ô chữ dồn một góc.
	await process_frame
	await process_frame
	var first: int = bench.battle.stage.id
	_play(bench.battle)
	bench._process(0.0)
	OS.delay_msec(600)
	bench._process(0.0)
	_check(bench.fights == 1 and bench.battle.stage.id != first, "xong trận thì sang trận kế")
	bench.go_back()
	_check(not bench.running and bench.report.contains("dừng sớm"), "lùi thì dừng và báo cáo")
	_check(FileAccess.get_file_as_string("user://frame_report.txt") == bench.report, "ghi tệp báo cáo")
