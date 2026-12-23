extends SceneTree
## Đi hết luồng thật: danh sách > đổi chỗ hai cún > bắt đầu > hết trận > kết quả.
## Tự gọi _process với delta giả nên chạy nhanh. Bản lưu nằm ở thư mục tạm.

const SAVE_DIR := "user://test_ui_save"
const FRAME := 1.0 / 30.0
const BattleScreen := preload("res://ui/battle_screen.gd")

var _failures: int = 0
var _main: Control


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _wipe() -> void:
	var dir := DirAccess.open(SAVE_DIR)
	if dir != null:
		for file: String in dir.get_files():
			dir.remove(file)


func _open_main() -> void:
	if _main != null:
		root.remove_child(_main)
		_main.free()
	_main = load("res://ui/main.tscn").instantiate()
	_main.set("save_directory", SAVE_DIR)
	root.add_child(_main)
	await process_frame


func _open_stage(id: String) -> BattleScreen:
	_main.stage_list.stage_buttons[id].pressed.emit()
	var battle: BattleScreen = _main.battle
	battle.set_process(false)
	await process_frame
	await process_frame
	return battle


func _check_targets(where: String) -> void:
	for node: Node in _main.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree():
			_check(button.size.x >= 44 and button.size.y >= 44,
					"%s: vùng chạm '%s' chỉ %s" % [where, button.text, button.size])


## Chạy tới bảng kết quả; trả số giây giả đã trôi.
func _play(battle: BattleScreen) -> float:
	var elapsed := 0.0
	while battle.mode != BattleScreen.Mode.RESULT and elapsed < 400.0:
		battle._process(FRAME)
		elapsed += FRAME
	return elapsed


func _expected(stage_id: String, formation: Array[int]) -> Dictionary:
	return BattleSim.create(StageCatalog.get_stage(stage_id), formation, StageCatalog.demo_squad()).run()


func _run() -> void:
	root.size = Vector2i(360, 640)
	_wipe()
	await _open_main()
	_check(_main.stage_list.stage_buttons.size() == StageCatalog.all().size(), "danh sách đủ màn")
	_check_targets("danh sách")

	for stage_id: String in ["ngo-tre", "san-phoi-giu-co"]:
		var durations := {}
		for speed: int in [1, 2, 4]:
			_wipe()
			await _open_main()
			var battle: BattleScreen = await _open_stage(stage_id)
			_check_targets("xếp đội")
			# Đổi chỗ hai cún đầu bằng nút ô thật.
			var before: Array[int] = battle.formation.duplicate()
			battle.board.cell_buttons[before[0]].pressed.emit()
			battle.board.cell_buttons[before[1]].pressed.emit()
			_check(battle.formation[0] == before[1] and battle.formation[1] == before[0], "đổi chỗ hai cún")
			var formation: Array[int] = battle.formation.duplicate()
			battle.start_button.pressed.emit()
			battle.speed_buttons[speed].pressed.emit()
			await process_frame
			_check_targets("trong trận")
			durations[speed] = _play(battle)
			var want := _expected(stage_id, formation)
			_check(battle.result_panel != null, "có bảng kết quả")
			if battle.result_panel == null:
				continue
			await process_frame
			_check_targets("kết quả")
			var panel: Control = battle.result_panel
			_check(JSON.stringify(panel.shown) == JSON.stringify(want), "%s ×%d: kết quả khác BattleSim.run()" % [stage_id, speed])
			_check(panel.title_label.text == {"won": "THẮNG", "lost": "THUA", "draw": "HÒA"}[want.outcome], "%s ×%d: tiêu đề" % [stage_id, speed])
			var seconds := ("%.1f" % want.detail.seconds).replace(".", ",")
			_check(panel.seconds_label.text.ends_with("· %s giây" % seconds), "%s ×%d: số giây" % [stage_id, speed])
			var saved := SaveStore.new(SAVE_DIR).load_state()
			_check(Array(saved.formation) == Array(formation), "lưu đội hình")
			_check(saved.speed == speed, "lưu tốc độ")
			_check(saved.battles == 1, "lưu số trận")
			_check((stage_id in saved.cleared) == (want.outcome == "won"), "lưu màn đã qua")
			print("%s ×%d: %s sau %s giây trận, %.1f giây giả" % [stage_id, speed, want.outcome, seconds, durations[speed]])
		_check(durations[1] > durations[2] and durations[2] > durations[4], "tốc độ cao thì xong sớm hơn")

	# Đổi tốc độ giữa trận, tạm dừng, khựng lâu: kết quả vẫn vậy.
	_wipe()
	await _open_main()
	var battle: BattleScreen = await _open_stage("bo-muong")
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
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check(battle.confirm == null and battle.mode == BattleScreen.Mode.FIGHT, "lùi lần nữa đóng hộp hỏi")
	for i: int in 40:
		battle.set_speed([1, 2, 4][i % 3])
		battle._process(FRAME * 3)
	_play(battle)
	_check(JSON.stringify(battle.result_panel.shown) == JSON.stringify(_expected("bo-muong", formation)), "đổi tốc độ giữa trận không đổi kết quả")
	battle.result_panel.replay_button.pressed.emit()
	_check(battle.mode == BattleScreen.Mode.FIGHT and battle.sim.tick == 0, "đánh lại")
	_play(battle)
	battle.result_panel.formation_button.pressed.emit()
	_check(battle.mode == BattleScreen.Mode.SETUP, "đổi đội hình")
	# Lưu khi app tạm dừng, không chỉ khi hết trận.
	battle.tap_cell(battle.formation[0])
	var empty := 15
	while empty in battle.formation:
		empty += 1
	battle.tap_cell(empty)
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(SaveStore.new(SAVE_DIR).load_state().formation[0] == empty, "lưu khi app tạm dừng")
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check(_main.stage_list != null and _main.battle == null, "lùi từ xếp đội về danh sách")
	battle = await _open_stage("ngo-tre")
	_check(battle.formation[0] == empty, "mở lại giữ đội hình")

	await _test_newer_save()
	await _test_bench()

	_wipe()
	_main.free()
	print("PASS test_ui_flow" if _failures == 0 else "HỎNG test_ui_flow: %d lỗi" % _failures)
	quit(1 if _failures > 0 else 0)


## Bản lưu của phiên bản mới hơn: báo ngắn, không ghi đè, không sập.
func _test_newer_save() -> void:
	_wipe()
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var path := SAVE_DIR.path_join(SaveStore.MAIN)
	var text := JSON.stringify({"version": SaveStore.VERSION + 1})
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	await _open_main()
	var battle: BattleScreen = await _open_stage("ngo-tre")
	battle.start()
	_play(battle)
	_check(battle.result_panel != null, "bản lưu mới hơn: vẫn chơi được")
	_check(_main.toast.visible, "bản lưu mới hơn: có thông báo")
	_check(FileAccess.get_file_as_string(path) == text, "bản lưu mới hơn: không ghi đè")


func _test_bench() -> void:
	_wipe()
	await _open_main()
	_main.bench_enabled = false
	_main.show_list()
	_check(_main.stage_list.bench_button == null, "bản phát hành không có Đo máy")
	_main.open_bench()
	_check(_main.bench == null, "bản phát hành không mở được Đo máy")
	_main.bench_enabled = true
	_main.show_list()
	_main.stage_list.bench_button.pressed.emit()
	var bench: Control = _main.bench
	_check(bench != null and bench.duration_buttons.has(1) and bench.duration_buttons.has(10), "chọn được 1 hoặc 10 phút")
	bench.set_process(false)
	bench.report_path = SAVE_DIR.path_join("frame_report.txt")
	bench.start(600.0)
	bench.battle.set_process(false)
	_check(bench.battle.speed == 4, "đo ở ×4")
	var first: String = bench.battle.stage.id
	_play(bench.battle)
	bench._process(0.0)
	OS.delay_msec(600)
	bench._process(0.0)
	_check(bench.fights == 1 and bench.battle.stage.id != first, "xong trận thì sang trận kế")
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check(not bench.running and bench.report.contains("dừng sớm"), "lùi thì dừng và báo cáo")
	_check(FileAccess.get_file_as_string(bench.report_path) == bench.report, "ghi tệp báo cáo")
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var saved := SaveStore.new(SAVE_DIR).load_state()
	_check(saved.battles == 0 and saved.cleared.is_empty(), "Đo máy không ghi vào tiến trình")
	bench.close_button.pressed.emit()
	_check(_main.bench == null and _main.stage_list != null, "đóng về danh sách")
