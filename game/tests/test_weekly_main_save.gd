extends SceneTree
## Native route, trận thật và biên nhận tuần. Giờ/đội thử có thể định trước;
## không dùng save người thật. OD_WEEKLY_V2_FIXTURE chỉ nhận fixture QA đã khóa SHA.
const MAIN := preload("res://ui/main.tscn")
const BattleScreen := preload("res://ui/battle_screen.gd")
const Ch := preload("res://meta/challenges.gd")
const TODAY := "2026-12-24"
const QA_OLD_SHA := "0a61e0562cf9eab0dc77c82300c5197c8a58828af739b7bbc65b7df299a2784f"
const TEAM: Array[String] = ["vang", "muc", "bap", "tuyet", "milo"]
const FORM: Array[int] = [17, 16, 27, 19, 18]
var _checks := 0
var _failures := 0
var _app: Control
var _clock := int(Time.get_unix_time_from_datetime_string(TODAY + "T00:00:00"))
var _dir := "user://weekly_main_%s" % OS.get_process_id()
var _base_week: int


func _initialize() -> void:
	_run.call_deferred()


func ck(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: " + label)


func frames() -> void:
	for i: int in 5:
		await process_frame


func fixture(n: int) -> Dictionary:
	var state := SaveStore.default_state()
	var p := Player.new(state.player, func() -> String: return TODAY)
	for i: int in range(1, n + 1):
		p.claim_stage(i)
	for id: String in p.unseen_stories():
		p.see("story:" + id)
	p.choose_meal("comnam")
	p.claim_daily()
	p.state.name = "Đàn thử"
	p.state.sound = false
	p.state.imported = true
	state.speed = 4
	state.battles = 51
	state.formation = FORM.duplicate()
	return state


func v2_text(state: Dictionary) -> String:
	var old := state.duplicate(true)
	old.version = 2
	for key: String in ["tower_cleared", "coins", "treats", "weekly_last_paid"]:
		old.player.erase(key)
	var body := JSON.stringify(old)
	return JSON.stringify({"version": 2, "revision": 1, "checksum": ("2\n1\n" + body).sha256_text(), "body": body})


func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path)
	var file := FileAccess.open(path.path_join(SaveStore.MAIN), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func mount(path: String) -> void:
	if _app != null:
		_app.free()
	_app = MAIN.instantiate()
	_app.save_directory = path
	_app.today = func() -> String: return TODAY
	_app.week_clock = func() -> int: return _clock
	root.add_child(_app)
	await frames()


func protected(state: Dictionary) -> Dictionary:
	var copy := state.duplicate(true)
	copy.player.erase("treats")
	copy.player.erase("weekly_last_paid")
	return copy


func open_menu() -> void:
	_app.go("map")
	await frames()
	ck(_app.screen.weekly_button != null, "mở trùm tuần từ map")
	var scale_factor := float(root.size.x) / root.get_visible_rect().size.x
	for node: Button in [_app.screen.weekly_button, _app.screen.tower_button, _app.screen.fight_button]:
		ck(minf(node.size.x, node.size.y) * scale_factor >= 44 and node.get_global_rect().end.x <= _app.screen.get_global_rect().end.x + 1,
			"nút bản đồ còn đủ chỗ: " + node.text)
	_app.screen.weekly_button.pressed.emit()
	await frames()
	ck(_app.screen_name == "weekly" and _app.screen.week == Ch.week_index(_clock), "route đúng tuần sống")


func select_team(ids: Array[String]) -> void:
	for id: String in _app.screen.selected_ids.duplicate():
		_app.screen.dog_buttons[id].pressed.emit()
	for id: String in ids:
		_app.screen.dog_buttons[id].pressed.emit()
	ck(_app.screen.selected_ids == ids, "thay đội trong mode chỉ")
	_app.screen.primary_button.pressed.emit()
	await frames()


## Tìm vị trí có kết quả cần kiểm bằng chính DogBattle trước khi bấm đội hình.
func place_for(battle: BattleScreen, expected: String) -> bool:
	var random := RandomNumberGenerator.new()
	random.seed = 46
	var cells: Array[int] = FORM.slice(0, battle.squad.size())
	for attempt: int in 160:
		var sim := DogBattle.create(battle.stage, cells, battle.squad, battle.foe_pm)
		sim.record_events = false
		if sim.run().outcome == expected:
			for i: int in cells.size():
				if battle.formation[i] != cells[i]:
					battle.tap_cell(battle.formation[i])
					battle.tap_cell(cells[i])
			return battle.formation == cells
		var free: Array = range(15, 30)
		cells = []
		for i: int in battle.squad.size():
			cells.append(free.pop_at(random.randi_range(0, free.size() - 1)))
	return false


func fight(expected: String, rollover: bool = false) -> void:
	var battle: BattleScreen = _app.battle
	ck(battle != null and battle.stage.mode == "weekly" and battle.squad == Ch.weekly_squad(_app._weekly_ids), "trận chạy đúng đội chuẩn")
	if battle == null:
		return
	battle.set_process(false)
	ck(place_for(battle, expected), "đội hình test cho kết quả " + expected)
	battle.start_button.pressed.emit()
	for click_index in 3:
		if battle.speed == 4: break
		battle.speed_button.pressed.emit()
	battle.skip_intro()
	if rollover:
		_clock += 604800
	for i: int in 2800:
		if battle.mode == BattleScreen.Mode.RESULT:
			break
		battle._process(0.25)
	ck(battle.mode == BattleScreen.Mode.RESULT and battle.sim.outcome == expected,
		"trận thực %s %s, %d tick" % [battle.stage.id, battle.sim.outcome, battle.sim.tick])
	await frames()
	battle.result_panel.list_button.pressed.emit()
	await frames()
	ck(_app.screen_name == "weekly", "đường về mode riêng")


func _run() -> void:
	root.size = Vector2i(320, 568)
	ck(GameData.stage_count() >= 30, "phụ thuộc 30 màn thật")
	if GameData.stage_count() < 30:
		quit(1)
		return
	_base_week = Ch.week_index(_clock)
	var locked := _dir.path_join("locked")
	write(locked, v2_text(fixture(29)))
	await mount(locked)
	_app.go("map")
	await frames()
	ck(_app.screen.weekly_button == null, "chưa qua 30 thì map không có trùm tuần")
	_app.go("weekly")
	_app.open_weekly(_base_week, TEAM)
	ck(_app.screen_name == "map" and _app.battle == null, "handler khóa cả đường gọi trực tiếp")

	var path := _dir.path_join("open")
	var old_bytes := v2_text(fixture(30))
	var fixture_path := OS.get_environment("OD_WEEKLY_V2_FIXTURE")
	if fixture_path != "":
		ck(FileAccess.get_sha256(fixture_path) == QA_OLD_SHA, "SHA fixture thật của QC")
		old_bytes = FileAccess.get_file_as_string(fixture_path)
	write(path, old_bytes)
	await mount(path)
	var old := protected(_app.state)
	var old_treats: int = _app.player.state.treats
	ck(_app.player.state.claimed == 30 and _app.player.state.weekly_last_paid == -1, "v2 đã qua 30 được giữ")
	ck(FileAccess.get_file_as_string(path.path_join(SaveStore.MAIN)) == old_bytes, "mở v2 chưa ghi")
	await open_menu()
	ck(_app.screen.dog_buttons.tuyet.text.contains("Mượn") and not _app.player.state.dogs.has("tuyet"), "mượn Tuyết, không chiếm hữu")
	for id: String in GameData.DOG_IDS:
		if id=="dom":
			ck(not _app.screen.dog_buttons.has(id), "M30 không được mượn Đốm trước biên nhận M82")
			continue
		var node: Button = _app.screen.dog_buttons[id]
		var scale_factor := float(root.size.x) / root.get_visible_rect().size.x
		ck(node.size.y * scale_factor >= 44 and node.get_global_rect().end.x <= _app.screen.get_global_rect().end.x + 1,
			"nút 320px đủ lớn/không tràn " + id)
	await select_team(TEAM)
	await fight("won")
	ck(_app.player.state.weekly_last_paid == _base_week and _app.player.state.treats == old_treats + 2, "trận tuần đầu được 2 bánh")
	ck(protected(_app.state) == old and not _app.player.state.dogs.has("tuyet"), "không đổi campaign hoặc sở hữu cún mượn")
	ck(_app.screen.result_label.text.contains("+2"), "biên nhận thắng thật hiện đúng")
	ck(FileAccess.get_file_as_string(path.path_join(SaveStore.BACKUP)) == old_bytes, "v2 còn nguyên trong backup")
	var exact: Dictionary = _app.state.duplicate(true)
	await mount(path)
	ck(_app.state == exact, "tải v3 giữ mốc tuần và bánh")
	await open_menu()
	await select_team(TEAM)
	await fight("won")
	ck(_app.state == exact and _app.screen.result_label.text.contains("Không cộng"), "thắng lại tuần này không phát bánh")
	await select_team(["bao"])
	await fight("lost")
	ck(_app.state == exact, "thua không tiêu hao hoặc ảnh hưởng ngày")

	_clock -= 604800
	_app.go("weekly")
	await frames()
	ck(_app.screen.reward_label.text.contains("sớm hơn"), "đồng hồ lùi báo rõ")
	await select_team(TEAM)
	await fight("won")
	ck(_app.state == exact and _app.screen.result_label.text.contains("không nhận"), "tuần cũ thắng nhưng không có quà")

	_clock += 1209600
	_app.go("weekly")
	await frames()
	var old_week: int = _app.screen.week
	_clock += 604800
	_app.screen.primary_button.pressed.emit()
	await frames()
	ck(_app.screen_name == "weekly" and _app.battle == null and _app.screen.week == old_week + 1, "tuần đổi khi đang chọn thì đổi trận")
	await select_team(TEAM)
	await fight("won", true)
	ck(_app.state == exact and _app.screen.result_label.text.contains("tuần trước"), "trận đổi tuần giữa chừng không trả nhầm")

	await select_team(TEAM)
	# Lỗi lưu thật sau thắng: kết quả chưa được trình bày như đã vào kho.
	_app.store.blocked_file = SaveStore.MAIN
	await fight("won")
	ck(_app.unsaved != "" and _app.screen.reward_label == null and _app.screen.primary_button.text == "Thử lại",
		"lỗi lưu giữ biên nhận ở bộ nhớ, chưa nói đã nhận")
	ck(SaveStore.new(path).load_state() == exact, "file đã lưu chưa bị thay")
	_app.store.blocked_file = ""
	_app.screen.primary_button.pressed.emit()
	await frames()
	ck(_app.unsaved == "" and _app.screen.result_label.text.contains("+2"), "lưu lại xong mới hiện biên nhận")
	ck(_app.player.state.weekly_last_paid == Ch.week_index(_clock) and _app.player.state.treats == old_treats + 4
		and protected(_app.state) == old, "tuần mới trả đúng một lượt, chiến dịch nguyên")
	var newer: Dictionary = _app.state.duplicate(true)
	await mount(path)
	ck(_app.state == newer, "tuần mới reload chính xác")
	_app.free()
	print("PASS test_weekly_main_save: %d checks, real battles + old save/reload/rollback" % _checks if _failures == 0 			else "FAIL test_weekly_main_save %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)
