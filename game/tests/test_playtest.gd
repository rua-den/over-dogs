extends SceneTree
## Công cụ chơi thử: nhật ký không chứa chữ người chơi gõ, "Người chơi mới", bản phát hành
## không có gì, đĩa không ghi được thì game vẫn chạy. Dữ liệu giả.

const SAVE_DIR := "user://test_playtest"
const LOG_DIR := SAVE_DIR + "/playtest"
const NAME := "Zq Đậu9"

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


func _remove(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub: String in DirAccess.get_directories_at(path):
		_remove(path.path_join(sub))
	for file_name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file_name))
	DirAccess.remove_absolute(path)


func _open(playtest: bool = true) -> void:
	if _main != null:
		_main.free()
	_main = load("res://ui/main.tscn").instantiate()
	_main.save_directory = SAVE_DIR
	_main.playtest_enabled = playtest
	_main.today = func() -> String: return "2026-12-24"
	root.add_child(_main)
	await _frames()


func _log() -> String:
	return FileAccess.get_file_as_string(LOG_DIR + "/log.csv")


func _button(text: String) -> Button:
	for node: Node in _main.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and node.text.begins_with(text):
			return node
	return null


func _press(text: String) -> void:
	var node := _button(text)
	_check(node != null, "có nút " + text)
	if node != null:
		node.pressed.emit()
		await _frames()


func _fight(n: int) -> void:
	_main.open_stage(n)
	await _frames()
	var battle: Control = _main.battle
	battle.set_process(false)
	battle.tap_cell(battle.formation[0])
	for cell: int in range(15, 30):
		if not battle.formation.has(cell):
			battle.tap_cell(cell)
			break
	battle.start()
	for i: int in 3000:
		if battle.result_panel != null:
			break
		battle._process(0.25)
	await _frames()


func _run() -> void:
	await _frames()
	root.size = Vector2i(360, 640)
	_remove(SAVE_DIR)
	await _records()
	await _switches()
	await _new_player()
	await _release()
	await _unwritable()
	_icons()
	_main.free()
	_remove(SAVE_DIR)
	if _failures == 0:
		print("PASS test_playtest: %d kiểm tra" % _checks)
	else:
		printerr("FAIL test_playtest: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _records() -> void:
	await _open()
	_main.screen.name_edit.text = NAME
	await _press("Đón về")
	await _press("2/3 · Cho ăn")
	await _fight(1)
	_main.go("home")
	await _frames()
	for n: int in range(2, 5):
		_main.player.claim_stage(n)
	_main.player.state.rice = 5000
	_main.done(_main.player.level_up("vang"))
	_main.done(_main.player.choose_meal("chao"))
	_main.done(_main.player.equip("vang", "collar", "tin-collar", 1))
	_main.go("dog", {"dog": "vang"})
	await _frames()
	_main.quit_game.call_deferred()
	await process_frame
	var text := _log()
	_check(text.begins_with("session,seconds,event,detail"), "có dòng tiêu đề")
	for part: String in [",start,", ",screen,name=intro", ",stage_start,stage=1;speed=1;team=vang+", ";moves=1",
			",level_up,dog=vang;level=2", ",meal,meal=chao", ",gear,dog=vang;slot=collar", ",screen,name=dog", ",quit,"]:
		_check(part in text, "nhật ký có " + part)
	_check(",win,stage=1" in text or ",loss,stage=1" in text, "nhật ký có kết quả trận")
	for bad: String in [NAME, "Zq", "Đậu9", "user:", "/", "\\", "2026"]:
		_check(not bad in text, "nhật ký không chứa '%s'" % bad)
	var computer := OS.get_environment("COMPUTERNAME")
	_check(computer == "" or not computer.to_lower() in text.to_lower(), "không có tên máy")


func _switches() -> void:
	await _open()
	_check(_log().count(",start,") == 2 and "\n2,0,start," in _log(), "phiên thứ hai đánh số 2")
	_main.go("settings")
	await _frames()
	await _press("Ghi nhật ký: Bật")
	var before := _log()
	_main.go("home")
	await _frames()
	_check(_log() == before, "tắt thì không ghi thêm")
	await _open()
	_check(_log() == before and not _main.play_log.enabled(), "mở lại vẫn tắt")
	_main.go("settings")
	await _frames()
	await _press("Xóa nhật ký")
	_check(not FileAccess.file_exists(LOG_DIR + "/log.csv"), "xóa được nhật ký")
	await _press("Ghi nhật ký: Tắt")
	_check(_main.play_log.enabled() and ",start," in _log(), "bật lại thì ghi tiếp")


func _new_player() -> void:
	_main.go("settings")
	await _frames()
	var name: String = _main.player.state.name
	var other_window := SaveStore.new(SAVE_DIR)
	var stale := other_window.load_state()
	_check(stale.player.name == name and not name.is_empty(), "cửa sổ khác đang giữ bản người cũ")
	await _press("Người chơi mới")
	await _press("Thôi")
	_check(_main.player.state.name == name, "bấm Thôi thì giữ")
	await _press("Người chơi mới")
	await _press("Đổi người")
	_check(_main.player.state.name == name, "một lần xác nhận chưa đủ")
	await _press("Bắt đầu mới")
	_check(_main.screen_name == "intro" and _main.player.state.claimed == 0 and _main.player.state.name == "",
			"người mới bắt đầu từ đầu")
	var kept := SaveStore.new(SAVE_DIR + "/player-1").load_state()
	_check(kept.player.name == name and kept.player.claimed == 4, "bản cũ còn trong player-1")
	_check(other_window.save_state(stale) == ERR_ALREADY_IN_USE, "cửa sổ cũ không khôi phục tiến độ sau đổi người")
	_check(SaveStore.new(SAVE_DIR).load_state().player.name == "", "lượt mới vẫn trống trên đĩa")
	_check(SaveStore.new(SAVE_DIR + "/player-1").load_state() == kept, "bản cất riêng không đổi")
	_check(",new_player," in _log(), "nhật ký ghi đổi người")
	_main.screen.name_edit.text = "Qx"
	await _press("Đón về")
	_main.new_player()
	await _frames()
	_check(SaveStore.new(SAVE_DIR + "/player-2").load_state().player.name == "Qx", "người thứ hai vào player-2")
	_check(SaveStore.new(SAVE_DIR + "/player-1").load_state().player.name == name, "player-1 không bị đè")
	_check(not "Qx" in _log(), "tên người thứ hai không vào nhật ký")


func _release() -> void:
	_main.free()
	_main = null
	_remove(SAVE_DIR)
	await _open(false)
	await _press("Đón về")
	_main.go("settings")
	await _frames()
	_check(_main.screen.log_button == null and _main.screen.new_player_button == null, "bản phát hành không có nút")
	_main.new_player()
	_check(_main.player.state.name != "", "bản phát hành không đổi người")
	_check(not DirAccess.dir_exists_absolute(LOG_DIR), "bản phát hành không tạo nhật ký")


## Chỗ ghi nhật ký hỏng (ở đây: là thư mục) như đĩa đầy: game vẫn chạy.
func _unwritable() -> void:
	_main.free()
	_main = null
	_remove(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(LOG_DIR + "/log.csv")
	await _open()
	await _press("Đón về")
	await _press("2/3 · Cho ăn")
	await _fight(1)
	_check(_main.battle.result_panel != null, "không ghi được nhật ký vẫn đánh xong trận")


## Áo da, Áo mưa có biểu tượng tạm; trên người cún thì không vẽ gì.
func _icons() -> void:
	_main.go("home")
	for item: Dictionary in GameData.gear().items:
		var icon: Control = _main.screen.gear_icon(item.id, 48)
		_check(icon is TextureRect, "món %s có hình, không phải dấu hỏi" % item.id)
		icon.free()
	var view: Control = load("res://ui/screens/dog_view.gd").make("vang-battle", 90,
			{"vest": {"item": "rain-coat", "tier": 1}})
	_check(view.layer_count() == 1, "Vàng có tranh mặc Áo mưa")
	view.free()
	var missing: Control = load("res://ui/screens/dog_view.gd").make("samoyed", 90,
			{"vest": {"item": "rain-coat", "tier": 1}})
	_check(missing.layer_count() == 0, "Tuyết chưa có tranh mặc thì không vẽ lớp nào")
	missing.free()
