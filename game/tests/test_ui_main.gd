extends SceneTree
## Việc của màn gốc: lưu khi tạm dừng hay đóng, bản lưu mới hơn, bản phát hành không có
## Đo máy, lùi và Esc ở mọi màn, Space/Enter, đánh lại dựng lại đội, cửa sổ rộng.

const SAVE_DIR := "user://test_main"
const BattleScreen := preload("res://ui/battle_screen.gd")

var _checks := 0
var _failures := 0
var _main: Control


func _initialize() -> void:
	_run()


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("  sai: " + label)


func _frames(count: int = 3) -> void:
	for i: int in count:
		await process_frame


func _wipe() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	for name: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(name))


func _open() -> void:
	if _main != null:
		_main.free()
	_main = load("res://ui/main.tscn").instantiate()
	_main.save_directory = SAVE_DIR
	_main.today = func() -> String: return "2026-12-24"
	root.add_child(_main)
	await _frames()


func _key(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	root.push_input(event)
	await _frames()


func _saved() -> Dictionary:
	return SaveStore.new(SAVE_DIR).load_state()


## Người chơi đã đi một đoạn: mọi màn mở khóa.
func _progress(stages: int) -> void:
	_main.player.set_dog_name("Vàng")
	for n: int in range(1, stages + 1):
		_main.player.claim_stage(n)
	_main.save_now()


func _run() -> void:
	await _frames()
	root.size = Vector2i(360, 640)
	await _saving()
	await _newer()
	await _back_everywhere()
	await _rapid_map_back()
	await _keys_and_release()
	await _replay_rebuilds()
	await _wide()
	_wipe()
	_main.free()
	if _failures == 0:
		print("PASS test_ui_main: %d kiểm tra" % _checks)
	else:
		printerr("FAIL test_ui_main: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _saving() -> void:
	_wipe()
	await _open()
	_progress(3)
	_check_flush(Node.NOTIFICATION_APPLICATION_PAUSED)
	# Đang đánh mà bị tạm dừng: trận dừng lại và vẫn lưu.
	_main.open_stage(4)
	await _frames()
	_main.battle.set_process(false)
	_main.battle.start()
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(_main.battle.paused, "tạm dừng app thì dừng trận")
	# The real close handler asks the entire SceneTree to quit after the audio
	# drain. Assert the real disk write, then dispose this closing app *before*
	# any awaited frame. Otherwise a busy runner exits the whole suite unmarked.
	_check_flush(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_main.free()
	_main = null


func _check_flush(what: int) -> void:
	_main.player.state.rice += 7
	var want: int = _main.player.state.rice
	_check(_saved().player.rice != want, "chưa lưu trước thông báo %d" % what)
	_main.notification(what)
	_check(_saved().player.rice == want, "lưu khi nhận thông báo %d" % what)


func _newer() -> void:
	_wipe()
	var path := SAVE_DIR.path_join(SaveStore.MAIN)
	var text := JSON.stringify({"version": SaveStore.VERSION + 1})
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	await _open()
	_check(_main.toast_text() == _main.NOTICES.newer, "báo bản lưu mới hơn: " + _main.toast_text())
	_progress(1)
	_check(FileAccess.get_file_as_string(path) == text, "không ghi đè bản mới hơn")


func _back_everywhere() -> void:
	_wipe()
	await _open()
	_progress(8)
	for use_escape: bool in [false, true]:
		for pair: Array in [["map", "home"], ["dogs", "home"], ["dog", "dogs"], ["bag", "home"], ["team", "home"],
				["reward", "home"], ["photo", "home"], ["settings", "home"]]:
			_main.go(pair[0], {"results": [{"stage": 2, "first": false, "reason": "", "reward": {}}]} \
					if pair[0] == "reward" else {})
			await _frames()
			if use_escape:
				await _key("ui_cancel")
			elif _main.screen.back_button != null:
				_main.screen.back_button.pressed.emit()
				await _frames()
			else:
				_main.go_back()
				await _frames()
			_check(_main.screen_name == pair[1], "%s %s -> %s (ra %s)" % ["Esc" if use_escape else "lùi",
					pair[0], pair[1], _main.screen_name])
	_main.go("home")
	await _frames()
	await _key("ui_cancel")
	_check(_main.screen_name == "home", "Esc ở sân không thoát")
	_main.screen.show_meals()
	await _key("ui_cancel")
	_check(_main.overlay == null, "Esc đóng hộp thoại")
	_main.open_stage(3)
	await _frames()
	await _key("ui_cancel")
	_check(_main.battle == null and _main.screen_name == "map", "Esc trước trận: về bản đồ")
	# Thông báo không theo sang màn sau.
	_main.show_toast("thử")
	_main.go("dogs")
	await _frames()
	_check(_main.toast_text() == "" and not _main.toast.visible, "chuyển màn thì hết thông báo")


## Hai sự kiện nhập có thể tới trong cùng một khung: bấm Bản đồ rồi Esc.
## Dùng input của Viewport như khi người chơi thật, không gọi go("map"/"home").
func _rapid_map_back() -> void:
	_main.go("home")
	await _frames()
	var target: Button = _main.screen.map_button
	var point := target.get_global_rect().get_center()
	for down: bool in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = point
		mouse.global_position = point
		mouse.pressed = down
		root.push_input(mouse, true)
	_check(_main.screen_name == "map", "chuột bấm Bản đồ thật")
	if _main.screen_name != "map":
		return
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	root.push_input(key, true)
	_check(_main.screen_name == "home", "Esc ngay sau khi bấm Bản đồ: về sân")
	key.pressed = false
	root.push_input(key, true)
	await _frames()
	_check(_main.screen_name == "home" and _main.screen.map_button != null,
			"sân vẫn sử dụng được sau callback cũ")


func _keys_and_release() -> void:
	_main.go("home")
	await _frames()
	await _key("ui_accept")
	_check(_main.battle != null, "Enter ở sân: đi tiếp")
	if _main.battle != null:
		_main.battle.set_process(false)
		await _key("ui_accept")
		_check(_main.battle.mode == BattleScreen.Mode.FIGHT, "Enter: bắt đầu trận")
		await _key("ui_accept")
		_check(_main.battle.paused, "Space trong trận: tạm dừng")
	# Nút khác đang giữ tiêu điểm: Enter vẫn là nút chính.
	_main.open_stage(3)
	await _frames()
	_main.battle.set_process(false)
	_main.battle.find_children("*", "Button", true, false)[0].grab_focus()
	await _key("ui_accept")
	_check(_main.battle != null and _main.battle.mode == BattleScreen.Mode.FIGHT, "tiêu điểm không giành Enter")
	_main.bench_enabled = false
	_main.go("settings")
	await _frames()
	_check(_main.screen.bench_button == null, "bản phát hành không có nút Đo máy")
	_main.open_bench()
	_check(_main.bench == null and _main.screen_name == "settings", "bản phát hành không mở được Đo máy")
	_main.bench_enabled = true
	_main.go("settings")
	await _frames()
	_main.screen.bench_button.pressed.emit()
	await _frames()
	_check(_main.bench != null, "bản debug mở Đo máy")
	_main.go_back()
	await _frames()
	_check(_main.screen_name == "settings", "lùi từ Đo máy về cài đặt")


func _replay_rebuilds() -> void:
	_wipe()
	await _open()
	_progress(3)
	_main.player.choose_meal("comnam")
	_main.player.state.meal.left = 1
	_main.open_stage(1)
	await _frames()
	var battle: BattleScreen = _main.battle
	battle.set_process(false)
	_check(battle.squad[0].start_gauge == 200, "trận đầu còn món")
	battle.start()
	var seconds := 0.0
	while battle.mode != BattleScreen.Mode.RESULT and seconds < 700.0:
		battle._process(0.25)
		seconds += 0.25
	battle.result_panel.replay_button.pressed.emit()
	_check(battle.sim.units[0].gauge == 0 and battle.squad[0].start_gauge == 0, "đánh lại: món đã hết")


func _wide() -> void:
	root.size = Vector2i(1280, 720)
	_main.go("home")
	await _frames(5)
	var view := root.get_visible_rect().size
	var rect: Rect2 = _main.screen.get_global_rect()
	_check(rect.size.x <= maxf(361.0, view.y * 9.0 / 16.0 + 1.0), "cửa sổ rộng: khung dọc %s / %s" % [rect.size, view])
	_check(absf(rect.get_center().x - view.x / 2.0) <= 1.0, "khung nằm giữa")
	root.size = Vector2i(360, 640)
	await _frames()
