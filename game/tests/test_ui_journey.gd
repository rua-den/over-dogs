extends SceneTree
## Đi trọn đoạn đầu bằng nút bấm thật: lần đầu, màn 1-6, lên cấp, mặc đồ, lên sao, ăn cơm,
## thoát rồi mở lại. Sau đó soát mọi màn ở ba cỡ: nút đủ lớn, không đè nhau, không bị cắt.

const SAVE_DIR := "user://test_journey"
const SIZES: Array[Vector2i] = [Vector2i(320, 568), Vector2i(360, 640), Vector2i(412, 915)]
const YardDog := preload("res://ui/screens/yard_dog.gd")
const BattleScreen := preload("res://ui/battle_screen.gd")

var _checks := 0
var _failures := 0
var _main: Control
var _date := "2026-12-24"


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
	_main.today = func() -> String: return _date
	root.add_child(_main)
	await _frames()


func _screen() -> Control:
	return _main.screen


func _intro_ready(button: Button) -> void:
	var deadline := Time.get_ticks_msec() + 1000
	while button.disabled and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(not button.disabled, "chờ nút hướng dẫn sẵn sàng")


func _press(button: Button, label: String) -> void:
	_check(button != null and button.is_visible_in_tree() and not button.disabled, "bấm được: " + label)
	if button != null and not button.disabled:
		button.pressed.emit()
	await _frames()


## Nút đầu tiên có chữ bắt đầu bằng text trong hộp thoại đang mở.
func _popup_button(text: String) -> Button:
	if _main.overlay == null:
		return null
	for node: Node in _main.overlay.find_children("*", "Button", true, false):
		if String(node.text).begins_with(text):
			return node
	return null


## Người chơi biết nghĩ: đội hình đang để mà thua thì thử đổi chỗ.
func _winning_cells(battle: BattleScreen) -> Array[int]:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var cells: Array[int] = battle.formation.duplicate()
	for attempt: int in 400:
		var sim := DogBattle.create(battle.stage, cells, battle.squad, battle.foe_pm)
		sim.record_events = false
		if sim.run().outcome == "won":
			return cells
		var free: Array = range(15, 30)
		cells = []
		for i: int in battle.squad.size():
			cells.append(free.pop_at(random.randi_range(0, free.size() - 1)))
	return []


func _fight(n: int) -> void:
	var battle: BattleScreen = _main.battle
	_check(battle != null, "vào trận màn %d" % n)
	if battle == null:
		return
	battle.set_process(false)
	var cells := _winning_cells(battle)
	_check(not cells.is_empty(), "màn %d thắng được bằng cách xếp đội" % n)
	if cells.is_empty():
		return
	for i: int in cells.size():
		if battle.formation[i] != cells[i]:
			battle.tap_cell(battle.formation[i])
			battle.tap_cell(cells[i])
	_check(battle.formation == cells, "xếp đúng đội hình màn %d" % n)
	await _press(battle.start_button, "Bắt đầu")
	var seconds := 0.0
	while battle.mode != BattleScreen.Mode.RESULT and seconds < 700.0:
		battle._process(0.25)
		seconds += 0.25
	_check(battle.result_panel != null and battle.sim.outcome == "won", "thắng màn %d" % n)
	await _frames()
	await _press(battle.result_panel.stats_button, "Thống kê")
	await _press(battle.result_panel.list_button, "Xem phần thưởng")


func _rewards(n: int, new_dog: String) -> void:
	_check(_main.screen_name == "reward", "màn %d: tới phần thưởng (%s)" % [n, _main.screen_name])
	if _main.screen_name != "reward":
		return
	_check((new_dog in _screen().arrivals) == (new_dog != ""), "màn %d: cún mới %s" % [n, new_dog])
	if new_dog != "":
		await _press(_screen().primary_button, "Đón về")
	await _press(_screen().map_button if _screen().map_button != null else _screen().primary_button, "Bản đồ màn tiếp vẫn mở")


func _next_fight(n: int) -> void:
	_check(_main.screen_name == "map" and _screen().selected == n, "bản đồ chọn sẵn màn %d" % n)
	await _press(_screen().fight_button, "Đánh")
	await _fight(n)


## Lên cấp đều cho cả đội bằng nút ở trang cún.
func _level_team() -> void:
	for turn: int in 40:
		var goal: Dictionary = _main.player.next_goal()
		if goal.dog == "" or goal.missing > 0:
			return
		_main.go("dog", {"dog": goal.dog})
		await _frames(1)
		await _press(_screen().primary_button, "Lên cấp " + goal.dog)


func _journey() -> void:
	_wipe()
	await _open()
	_check(_main.screen_name == "intro", "lần đầu vào màn đặt tên")
	_screen().name_edit.text = "Bơ"
	await _press(_screen().primary_button, "Đón về")
	await _intro_ready(_screen().primary_button)
	await _press(_screen().primary_button, "Cho ăn")
	await _intro_ready(_screen().primary_button)
	await _press(_screen().primary_button, "Học chơi")
	await _press(_screen().stage_buttons[1], "Chọn màn 1")
	await _press(_screen().fight_button, "Xếp cún")
	await _press(_main.battle.coach_skip, "Bỏ hướng dẫn")
	_check(_main.battle != null and _main.battle.squad.size() == 5 and _main.battle.squad[0].name == "Bơ", "đội mượn, tên đã đặt")
	await _fight(1)
	await _rewards(1, "muc")

	_main.go("home")
	await _frames()
	_check(_screen().dogs_button != null and _screen().bag_button != null, "sau màn 1: đàn chó, đồ")
	_check(_screen().team_button != null and _screen().bowl_button == null and _screen().chest_button == null \
			and _screen().photo_button == null, "đã mở đội, chưa mở cơm, rương, ảnh")
	await _level_team()
	_check(_main.player.state.dogs.vang.level == 2, "đã lên cấp")

	_main.go("bag", {"dog": "vang"})
	await _frames()
	await _press(_screen().primary_button, "Mặc nhanh")
	_check(_main.player.state.dogs.vang.gear.has("collar"), "đã mặc vòng cổ")
	_main.go("map")
	await _frames()

	var arrivals := {2: "milo", 3: "bap", 4: "lap"}
	for n: int in [2, 3, 4]:
		await _next_fight(n)
		await _rewards(n, arrivals.get(n, ""))

	_main.go("home")
	await _frames()
	_check(_screen().bowl_button != null and _screen().chest_button != null and _screen().team_button != null \
			and _screen().photo_button == null, "sau màn 4")
	await _press(_screen().bowl_button, "Bát cơm")
	await _press(_popup_button("Cơm nắm"), "Cơm nắm")
	_check(_main.player.state.meal == {"id": "comnam", "left": 5}, "đã ăn cơm nắm")
	await _press(_screen().chest_button, "Rương")
	await _press(_popup_button("Nhận"), "Nhận")
	_date = "2026-12-25"
	_main.go("home")
	await _frames()
	await _press(_screen().chest_button, "Quà ngày hai")
	_check(_main.screen_name == "daily", "ngày hai mở cả rương lẫn nhiệm vụ")
	await _press(_screen().chest_button, "Mở rương")
	_check(_main.player.state.shards.get("vang", 0) == 16, "16 mảnh sau hai ngày")
	_main.go("dog", {"dog": "vang"})
	await _frames()
	await _press(_screen().star_button, "Lên sao")
	_check(_main.player.state.dogs.vang.star == 2 and _main.player.state.shards.vang == 6, "Vàng 2 sao")
	await _level_team()
	await _press_wear()

	_main.go("map")
	await _frames()
	await _next_fight(5)
	await _rewards(5, "")
	await _level_team()
	_main.go("map")
	await _frames()
	await _next_fight(6)
	await _rewards(6, "")
	_check(_main.player.state.claimed == 6 and _main.player.state.meal.left == 3, "qua 6 màn, món còn 3 trận")
	_check(_main.player.state.dogs.size() == 5, "đàn 5 cún")

	# Thoát rồi mở lại.
	_main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var before := JSON.stringify(_main.state)
	await _open()
	_check(_main.screen_name == "home", "mở lại về sân")
	_check(JSON.stringify(_main.state) == before, "mở lại đúng trạng thái")
	_check(_screen().photo_button != null, "sau màn 5 mở ảnh đàn")

	# Đánh lại rồi thua hay rời trận không mất gì.
	var wallet := [_main.player.state.rice, _main.player.state.stone, _main.player.state.claimed]
	_main.open_stage(6)
	await _frames()
	_main.battle.back_button.pressed.emit()
	await _frames()
	_check(wallet == [_main.player.state.rice, _main.player.state.stone, _main.player.state.claimed], "rời trận không mất gì")
	_main.open_stage(9)
	_check(_main.battle == null, "màn khóa không vào được")


func _press_wear() -> void:
	_main.go("home")
	await _frames()
	await _press(_screen().bag_button, "Kho đồ")
	await _press(_screen().dog_buttons.vang, "Chọn Vàng")
	await _press(_screen().primary_button, "Mặc nhanh duy nhất trong Kho đồ")


# --- Soát bố cục ---

func _scroll_of(node: Node) -> ScrollContainer:
	var parent := node.get_parent()
	while parent != null and parent != _main:
		if parent is ScrollContainer:
			return parent
		parent = parent.get_parent()
	return null


func _audit(where: String) -> void:
	await _frames(4)
	var view := root.get_visible_rect().size
	var scale_by := float(root.size.x) / view.x
	var top: Node = _main.overlay if _main.overlay != null else _main
	var boxes: Array = []
	for node: Node in top.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or control is ScrollBar:
			continue
		var rect := control.get_global_rect()
		var scroll := _scroll_of(control)
		if control is Label:
			var label := control as Label
			if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
				_check(label.max_lines_visible > 0 or label.get_visible_line_count() >= label.get_line_count(),
						"%s: chữ bị cắt dòng '%s'" % [where, label.text])
			elif not label.clip_text:
				_check(rect.size.x + 0.5 >= label.get_minimum_size().x, "%s: chữ bị cắt '%s'" % [where, label.text])
			if scroll == null or scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
				_check(rect.position.x >= -0.5 and rect.end.x <= view.x + 0.5, "%s: chữ tràn ngang '%s' %s" % [where, label.text, rect])
			continue
		if not (control is BaseButton or control is LineEdit) or control is YardDog:
			# Cún đi lại nên được phép chồng nhau và chồng đồ vật.
			continue
		var name: String = str(control.get("text")) if control.get("text") != null else str(control.name)
		_check(minf(rect.size.x, rect.size.y) * scale_by >= 44.0,
				"%s: '%s' nhỏ quá %s (×%.2f)" % [where, name, rect.size, scale_by])
		var sideways: bool = scroll != null and scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
		if not sideways:
			_check(rect.position.x >= -0.5 and rect.end.x <= view.x + 0.5, "%s: '%s' tràn ngang %s" % [where, name, rect])
		if scroll == null:
			_check(rect.position.y >= -0.5 and rect.end.y <= view.y + 0.5, "%s: '%s' ngoài màn %s / %s" % [where, name, rect, view])
		if control is Button and control.clip_text and control.text != "":
			var font := control.get_theme_font("font")
			var width := font.get_string_size(control.text, HORIZONTAL_ALIGNMENT_LEFT, -1, control.get_theme_font_size("font_size")).x
			_check(width <= rect.size.x, "%s: chữ trên nút bị cắt '%s'" % [where, name])
		var shown := rect.intersection(scroll.get_global_rect()) if scroll != null else rect
		if shown.has_area():
			boxes.append([name, shown.grow(-0.5)])
	for i: int in boxes.size():
		for j: int in range(i + 1, boxes.size()):
			_check(not boxes[i][1].intersects(boxes[j][1]), "%s: '%s' đè '%s'" % [where, boxes[i][0], boxes[j][0]])


## Trạng thái giữa game: mọi thứ đã mở, nhiều cún, tên dài.
func _rich() -> void:
	var player: Player = _main.player
	for n: int in range(player.state.claimed + 1, 21):
		player.claim_stage(n)
	player.state.rice = 123456
	player.state.stone = 4321
	player.state.shards = {"vang": 40, "milo": 9}
	player.state.name = "Bơ Đậu Phộng"
	player.choose_meal("xuong")


func _layouts() -> void:
	_rich()
	for size: Vector2i in SIZES:
		root.size = size
		await _frames(4)
		var tag := "%dx%d " % [size.x, size.y]
		for name: String in ["intro", "home", "map", "dogs", "dog", "bag", "team", "photo", "settings"]:
			_main.go(name, {"dog": "vang"} if name in ["dog", "bag"] else {})
			await _audit(tag + name)
		_main.go("home")
		await _frames()
		_screen().show_meals()
		await _audit(tag + "bát cơm")
		_date = "2027-01-%02d" % (SIZES.find(size) + 1)
		_screen().open_chest()
		await _audit(tag + "rương")
		_main.go("settings")
		await _frames()
		_screen().erase_button.pressed.emit()
		await _audit(tag + "xóa 1")
		_popup_button("Xóa").pressed.emit()
		await _audit(tag + "xóa 2")
		_main.close_popup()
		var results := [{"stage": 20, "first": true, "reason": "", "reward": {"rice": 500, "stone": 10,
			"shards": {"vang": 25}, "item": "leather-vest", "tier": 1, "dog": "dau"}}]
		_main.go("reward", {"results": results})
		await _audit(tag + "cún mới")
		_screen().skip_button.pressed.emit()
		_screen().finish_reveal()
		await _audit(tag + "thưởng")
		_main.open_stage(20)
		await _audit(tag + "trận")
		_main.battle.set_process(false)


func _extras() -> void:
	root.size = Vector2i(360, 640)
	await _frames()
	_main.go("map", {"stage": 3})
	await _frames()
	_check(_screen().selected == 3 and _screen().stage_buttons.size() == 10, "bản đồ 10 màn")
	await _press(_screen().chapter_buttons[1], "chương 2")
	_check(_screen().stage_buttons.has(11), "chương 2 từ màn 11")
	_main.go("team")
	await _frames()
	var out: String = _screen().picked[4]
	_screen().dog_buttons["bao"].pressed.emit()
	_check(_screen().picked[4] == out and _main.player.state.team[4] == out, "chọn dự bị chưa đổi đội")
	_screen().board_cells[_screen().cells[4]].pressed.emit()
	await _press(_screen().primary_button, "Lưu đội")
	_check("bao" in _main.player.state.team and not out in _main.player.state.team, "đã đổi đội")
	_main.go("photo")
	await _frames()
	_screen().primary_button.pressed.emit()
	await _frames(10)
	var photo: String = _screen().saved_path
	_check(photo != "" and FileAccess.file_exists(photo), "ảnh đã lưu")
	DirAccess.remove_absolute(photo)
	_main.go("home")
	await _frames()
	for dog: Button in _screen().dogs:
		dog.pressed.emit()
	await _frames(30)
	_check(_screen().dogs.size() == _main.player.state.dogs.size(), "cún trong sân")
	_main.go("settings")
	await _frames()
	await _press(_screen().sound_button, "âm thanh")
	_check(not _main.player.state.sound and AudioServer.is_bus_mute(0), "tắt tiếng")
	await _press(_screen().speed_buttons[4], "×4")
	_check(_main.state.speed == 4, "tốc độ mặc định")
	_main.go_back()
	await _frames()
	_check(_main.screen_name == "home", "nút lùi về sân")
	_main.go("settings")
	await _frames()
	await _press(_screen().erase_button, "xóa")
	await _press(_popup_button("Xóa"), "xóa lần 1")
	await _press(_popup_button("Xóa thật"), "xóa lần 2")
	_check(_main.screen_name == "intro" and _main.player.state.claimed == 0, "xóa xong làm lại từ đầu")
	AudioServer.set_bus_mute(0, false)


func _run() -> void:
	await _frames()
	root.size = Vector2i(360, 640)
	await _journey()
	await _layouts()
	await _extras()
	_wipe()
	_main.free()
	if _failures == 0:
		print("PASS test_ui_journey: %d kiểm tra" % _checks)
	else:
		printerr("FAIL test_ui_journey: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)
