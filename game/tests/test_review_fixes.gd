extends SceneTree
## Các lỗi người rà soát tìm ra. Chỉ đi qua giao diện và bản lưu, ngày giả.

const SAVE_DIR := "user://test_review"

var _checks := 0
var _failures := 0
var _main: Control
var _date := "2026-01-01"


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


func _key(code: Key) -> void:
	var evt := InputEventKey.new()
	evt.keycode = code
	evt.pressed = true
	root.push_input(evt, true)
	evt = evt.duplicate()
	evt.pressed = false
	root.push_input(evt, true)
	await _frames()


func _wipe() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	for name: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(name))


func _window() -> Control:
	var node: Control = load("res://ui/main.tscn").instantiate()
	node.save_directory = SAVE_DIR
	node.today = func() -> String: return _date
	root.add_child(node)
	return node


func _open() -> void:
	if _main != null:
		_main.free()
	_main = _window()
	await _frames()


func _fresh(stages: int, name: String = "Vàng") -> void:
	if _main != null:
		_main.free()
		_main = null
	_wipe()
	await _open()
	_main.player.set_dog_name(name)
	for n: int in range(1, stages + 1):
		_main.player.claim_stage(n)
	for id: String in _main.player.state.dogs:
		_main.player.state.seen.append("story:" + id)
	_main.save_now()


func _saved() -> Dictionary:
	return SaveStore.new(SAVE_DIR).load_state().player


func _texts(node: Node = null) -> String:
	var out := ""
	for child: Node in (node if node != null else _main).find_children("*", "", true, false):
		if (child is Label or child is Button) and child.is_visible_in_tree():
			out += child.text + "\n"
	return out


func _button(text: String) -> Button:
	for child: Node in _main.find_children("*", "Button", true, false):
		if child.is_visible_in_tree() and (child.text.begins_with(text) or child.accessibility_name == text or child.tooltip_text == text):
			return child
	return null


func _press(text: String) -> void:
	var node := _button(text)
	_check(node != null, "có nút " + text)
	if node != null:
		node.pressed.emit()
		await _frames()


## Đánh màn n với các ô cho trước tới khi ra bảng kết quả.
func _fight(n: int, cells: Array = []) -> void:
	_main.open_stage(n)
	await _frames()
	if not cells.is_empty():
		_main.battle.formation.assign(cells)
	_finish_fight()
	await _frames()


func _finish_fight() -> void:
	var battle: Control = _main.battle
	battle.set_process(false)
	battle.start()
	for i: int in 3000:
		if battle.result_panel != null:
			break
		battle._process(0.25)


func _run() -> void:
	await _frames()
	root.size = Vector2i(360, 640)
	await _two_windows()
	await _failed_save()
	await _names()
	await _chest()
	await _stories()
	await _feeding()
	await _starter_routes()
	await _may()
	await _may_without_restarting()
	await _map_rewards()
	await _hint()
	_main.free()
	_wipe()
	if _failures == 0:
		print("PASS test_review_fixes: %d kiểm tra" % _checks)
	else:
		printerr("FAIL test_review_fixes: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _two_windows() -> void:
	await _fresh(10)
	var first := _main
	# Close a real stale window, not the still-open stale window used to test reload.
	# If kept alive its deferred engine quit can terminate this whole test process.
	var closing := _window()
	var second := _window()
	await _frames()
	second.player.claim_stage(11)
	second.player.claim_stage(12)
	second.save_now()
	closing.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(closing._quit_logged, "genuine WM close path reached")
	closing.free()
	_check(_saved().claimed == 12, "cửa sổ cũ đóng lại không đè: còn %d" % _saved().claimed)
	second.free()
	first.save_now()  # A separate still-open stale window enters the real reload flow.
	await _frames()
	_check("cửa sổ khác" in _texts(), "báo game đang mở ở nơi khác")
	await _press("Game đang mở")
	_check(_main.player.state.claimed == 12 and not "cửa sổ khác" in _texts(), "Tải lại lấy bản mới")
	_main.player.claim_stage(13)
	_main.save_now()
	_check(_saved().claimed == 13, "sau tải lại thì lưu được")


func _failed_save() -> void:
	await _fresh(2)
	var rice: int = _main.player.state.rice
	_main.store.blocked_file = SaveStore.MAIN
	await _fight(3)
	_check(_main.player.state.claimed == 3, "thắng màn 3")
	_main.battle.result_panel.list_button.pressed.emit()
	await _frames()
	var page := _texts()
	_check("Chưa lưu được" in page and "Thử lại" in page, "báo chưa lưu, có Thử lại")
	_check(not "đá rèn" in page and not "Cơm %d" % rice in page and not "Mặc luôn" in page, "không bày như đã nhận")
	await _press("Về sân")
	_check(_main.player.state.claimed == 3, "đi chỗ khác không mất kết quả")
	_main.store.blocked_file = ""
	await _press("Chưa lưu được")
	_check(_saved().claimed == 3 and not "Chưa lưu được" in _texts(), "thử lại thì lưu được")

	# Bản lưu bị khóa ngay khi mở: không chơi trên bản trống.
	_main.free()
	_main = null
	var path := SAVE_DIR.path_join(SaveStore.MAIN)
	var locked := _window_blocked()
	await _frames()
	_main = locked
	_main.go_back()
	_check(_main.overlay != null, "hộp chưa đọc được không tắt bằng lùi")
	_main.store.blocked_file = ""
	await _press("Thử lại")
	_check(_main.player.state.claimed == 3 and _main.overlay == null and FileAccess.file_exists(path), "đọc lại được")


func _window_blocked() -> Control:
	var node: Control = load("res://ui/main.tscn").instantiate()
	node.save_directory = SAVE_DIR
	node.today = func() -> String: return _date
	node.blocked_at_start = SaveStore.MAIN
	root.add_child(node)
	return node


func _names() -> void:
	for name: String in ["50%", "%s", "{0}", "WWWWWWWWWWWWWWWWWWWW", "🐶🐶 %d"]:
		await _fresh(3, name)
		var shown: String = _main.player.state.name
		_main.go("reward", {"results": [{"stage": 3, "first": true, "reason": "",
				"reward": {"rice": 10, "stone": 1, "shards": {"vang": 8}}}]})
		await _frames()
		_main.screen.finish_reveal()
		await _frames()
		_check("+8 mảnh " + shown in _texts(), "%s: dòng mảnh trong phần thưởng" % name)
		for entry: Array in [["home", {}], ["team", {}], ["dog", {"dog": "vang"}], ["bag", {}]]:
			_main.go(entry[0], entry[1])
			await _frames()
			_check(shown in _texts(), "%s: tên trên màn %s" % [name, entry[0]])
			_check(_main.screen.get_global_rect().size.x <= 361.0, "%s: màn %s không bị đẩy rộng" % [name, entry[0]])
		_main.go("home")
		await _frames()
		_main.screen.open_chest()
		await _frames()
		_check("mảnh " + shown in _texts(), "%s: rương" % name)


func _chest() -> void:
	await _fresh(2)
	_main.go("home")
	await _frames()
	var before: String = _main.screen.money_label.text
	_main.screen.open_chest()
	await _frames()
	_main.go_back()
	await _frames()
	_check(_main.screen.money_label.text != before, "đóng rương bằng lùi: cơm đã cập nhật")
	_check(not _main.screen.chest_button.ready_bounce, "rương hết nảy")


func _stories() -> void:
	await _fresh(2)
	_main.player.claim_stage(3)
	_main.go("reward", {"results": [{"stage": 3, "first": true, "reason": "", "reward": {"dog": "bap"}}]})
	_main.player.state.seen.erase("story:bap")
	_main.save_now()
	await _open()
	_check(_main.screen_name == "reward" and "Bạn mới: Bắp" in _texts(), "thoát giữa chuyện thì lần sau kể lại")
	await _press("Đón Bắp")
	_check(_main.screen_name == "home", "xem xong thì về sân")
	await _open()
	_check(_main.screen_name == "home", "không kể lại lần nữa")


func _feeding() -> void:
	if _main != null:
		_main.free()
	_main = null
	_wipe()
	await _open()
	await _press("Đón về")
	await _open()
	_check(_main.screen_name == "intro" and _main.screen.step == 1 and _main.screen.primary_button.is_visible_in_tree(), "mở lại: còn phải cho ăn")
	_main.screen.primary_button.pressed.emit()
	await _frames()
	await _open()
	_check(_main.screen_name == "intro" and _main.screen.step == 2 and _main.screen.primary_button.is_visible_in_tree(), "mở lại: còn phải ra trận")


func _starter_routes() -> void:
	for id: String in Player.STARTERS:
		_main.free()
		_main = null
		_wipe()
		await _open()
		_main.screen._choices[id].pressed.emit()
		_main.screen.primary_button.pressed.emit()
		await _open()
		_check(_main.player.starter_id() == id and _main.player.state.team == [id], "starter saved " + id)
		_check(_main.player.dog_name(id) == GameData.dog(id).name, "starter name " + id)
		for stage: int in range(1, 5):
			var receipt: Dictionary = _main.player.claim_stage(stage)
			_check(receipt.ok and receipt.reward.has("dog") and receipt.reward.dog != id, "distinct arrival " + id)
		_main.save_now()
		await _open()
		_check(_main.player.state.dogs.size() == 5 and _main.player.state.team[0] == id, "five after reload " + id)
		_main.go("home")
		for index: int in 6:
			_main.screen._guide(index)
			await _frames()
			_check(_main.overlay.visible and _main.overlay.z_index > 0, "guide step %d" % index)
		_main.close_popup()


func _may() -> void:
	await _fresh(4)
	var squad: Array[Dictionary] = _main.player.squad_for_stage(5)
	_check(squad.size() == 5 and not squad.any(func(u: Dictionary) -> bool: return u.loaned)
			and _main.player.team_for_stage(5) == _main.player.state.team, "đủ 5 cún, không thay cún bằng Mây")
	_main.open_stage(5)
	await _frames()
	_main.battle.team_button.pressed.emit()
	await _frames()
	_check(_main.screen_name == "team" and _main.screen.detail_button.is_visible_in_tree(), "xem chỉ số đội tại màn đang chọn")
	var opener: Button = _main.screen.detail_button
	var untouched: Dictionary = _main.player.state.duplicate(true)
	opener.grab_focus()
	await _key(KEY_ENTER)
	_check(_main.overlay != null and _main.screen._detail.is_visible_in_tree(), "explicit read-only team detail")
	for code: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB]:
		await _key(code)
		_check(_main.overlay != null and _main.overlay.is_ancestor_of(root.gui_get_focus_owner()), "Team modal keyboard focus remains inside")
	await _key(KEY_ESCAPE)
	_check(_main.overlay == null and root.gui_get_focus_owner() == opener and _main.player.state == untouched, "Escape restores exact Team opener and does not save")
	_main.screen.primary_button.pressed.emit()
	await _frames()
	_check(_main.screen_name == "battle" and _main.battle.stage.id == 5, "lưu đội xong về đúng màn")
	var short_pack := Player.new(_main.player.state.duplicate(true))
	short_pack.state.dogs.erase(short_pack.state.team.pop_back())
	_check(short_pack.team_for_stage(5) == short_pack.state.team + ["may"] and not short_pack.state.dogs.has("may"),
			"Mây chỉ lấp chỗ trống")
	for starter: String in Player.STARTERS:
		var fresh := Player.new(Player.default_state())
		fresh.adopt(starter)
		var guests := fresh.squad_for_stage(1)
		_check(guests.size() == 5 and guests[0].id == starter and not guests[0].loaned
				and guests.slice(1).all(func(u: Dictionary) -> bool: return u.loaned and u.id != starter), "đội đầu " + starter)
	_main.player.claim_stage(5)
	_check(not _main.player.squad_for_stage(5).any(func(u: Dictionary) -> bool: return u.id == "may"), "qua rồi thì trả")
	_main.save_now()
	# Ngày chơi: cách quãng vẫn tính, lùi giờ rồi tiến lại không tính thêm.
	for date: String in ["2026-01-05", "2026-01-09", "2026-01-02", "2026-01-09", "2026-01-03",
			"2026-02-01", "2026-03-01", "2026-04-01"]:
		_date = date
		await _open()
	_check(not _main.player.state.dogs.has("may"), "mới 6 ngày chơi thì chưa có Mây (%s)" % _main.player.state.get("played"))
	_date = "2026-05-01"
	await _open()
	_check(_main.player.state.dogs.has("may"), "ngày chơi thứ 7: Mây về")
	_check("Bạn mới: Mây" in _texts(), "có chuyện của Mây")
	_date = "2026-01-01"


## Giao ngày mới khi app vẫn mở: Mây phải có trong trạng thái, sân và bản lưu.
func _may_without_restarting() -> void:
	for destination: String in ["home", "map"]:
		_date = "2026-01-01"
		await _fresh(5)
		for day: int in range(2, 7):
			_date = "2026-01-%02d" % day
			await _open()
		_check(_main.player.state.played == 6 and not _main.player.state.dogs.has("may"),
				"vẫn ngày 6 trước khi qua " + destination)
		_date = "2026-01-07"
		_main.go(destination, {"stage": 6} if destination == "map" else {})
		await _frames()
		_check(_main.player.state.dogs.has("may"), "đổi ngày ở " + destination + ": Mây về")
		_check(_saved().played == 7 and _saved().dogs.has("may"),
				"đổi ngày ở " + destination + ": lưu ngay ngày mới và Mây")
		if destination == "map":
			_main.go("home")
			await _frames()
		_check(_main.screen.dogs.any(func(d: Button) -> bool: return d.dog_id == "may"),
				"đổi ngày ở " + destination + ": Mây xuất hiện trong sân")
		_check("Đàn Vàng · %d cún" % _main.player.state.dogs.size() in _texts(),
				"đổi ngày ở " + destination + ": số cún trên sân cập nhật")
		var revision: int = _main.store.last_revision
		_main.go("map", {"stage": 6})
		await _frames()
		_main.go("home")
		await _frames()
		_check(_main.player.state.played == 7 and _main.store.last_revision == revision,
				"cùng ngày: không đếm hoặc ghi lại thừa")
	_date = "2026-01-01"


func _map_rewards() -> void:
	for n: int in [10, 20]:
		await _fresh(n - 1)
		_main.go("map", {"stage": n})
		await _frames()
		var page := _texts()
		_check("10 mảnh Vàng" in page and "15 mảnh Vàng" in page, "bản đồ màn %d ghi thưởng trùm" % n)


func _hint() -> void:
	await _fresh(5)
	var found: Array = []
	var stage := 0
	# Tìm một thế thua mà đổi một chỗ là thắng.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for n: int in [6, 5, 4, 3]:
		var data := Progression.stage_for_battle(n)
		var squad: Array[Dictionary] = _main.player.squad_for_stage(n)
		for attempt: int in 150:
			var cells: Array[int] = []
			while cells.size() < squad.size():
				var cell := rng.randi_range(15, 29)
				if not cells.has(cell):
					cells.append(cell)
			if _wins(data, cells, squad, n):
				continue
			for i: int in squad.size():
				for cell: int in range(15, 30):
					var moved := cells.duplicate()
					if not moved.has(cell):
						moved[i] = cell
						if found.is_empty() and _wins(data, moved, squad, n):
							found = cells
							stage = n
			if not found.is_empty():
				break
		if not found.is_empty():
			break
	_check(not found.is_empty(), "tìm được thế thua sửa được")
	if found.is_empty():
		return
	await _fight(stage, found)
	_check(_main.battle.sim.outcome != "won", "thế này thua")
	await _frames(400)
	_check(_main.battle.result_panel.get("hint_button") == null, "thua lần đầu chưa gợi ý")
	_finish_fight()
	var frames := 0
	var longest := 0
	while _main.battle.result_panel.get("hint_button") == null and frames < 600:
		var before := Time.get_ticks_msec()
		await process_frame
		longest = maxi(longest, int(Time.get_ticks_msec() - before))
		frames += 1
	var panel: Control = _main.battle.result_panel
	_check(panel.get("hint_button") != null and "Thử đổi chỗ" in _texts(), "thua lần hai có gợi ý")
	_check(longest < 100, "không đứng hình: khung dài nhất %d ms" % longest)
	if panel.get("hint_button") == null:
		return
	panel.hint_button.pressed.emit()
	await _frames()
	_check(_main.battle.formation != found, "bấm thì đổi chỗ")
	_finish_fight()
	_check(_main.battle.sim.outcome == "won", "làm theo gợi ý thì thắng")


func _wins(data: Dictionary, cells: Array, squad: Array[Dictionary], n: int) -> bool:
	var typed: Array[int] = []
	typed.assign(cells)
	var sim := DogBattle.create(data, typed, squad, Progression.foe_pm(n))
	sim.record_events = false
	return sim.run().outcome == "won"
