extends SceneTree
## Trận Tháp thật qua Main.tscn và nút thật, đội test mạnh/yếu cố định.
## Không sử dụng hoặc ghi vào save đang chơi của người dùng.
const MAIN := preload("res://ui/main.tscn")
const UiTheme := preload("res://ui/ui_theme.gd")
const BattleScreen := preload("res://ui/battle_screen.gd")
const TODAY := "2026-12-24"

var _checks := 0
var _failures := 0
var _app: Control
var _dir := "user://tower_ui_%d" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: " + label)


func _frames(count: int = 4) -> void:
	for i: int in count:
		await process_frame


## Fixture nhiệm vụ, không tính là chơi thử người thật.
func _fixture(claimed: int, strong: bool) -> Dictionary:
	var state := SaveStore.default_state()
	var player := Player.new(state.player, func() -> String: return TODAY)
	for n: int in range(1, claimed + 1):
		player.claim_stage(n)
	for dog: Dictionary in player.state.dogs.values():
		if strong:
			dog.level = 60
			dog.star = 5
	player.choose_meal("xuong")
	player.claim_daily()
	player.state.name = "Đội thử"
	player.state.sound = false
	player.state.imported = true
	for id: String in player.unseen_stories():
		player.see("story:" + id)
	state.battles = 42
	state.speed = 4
	return state


func _write_v2(dir: String, state: Dictionary, malformed_challenge: bool = false) -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var raw := state.duplicate(true)
	raw.version = 2
	for key: String in ["tower_cleared", "coins", "treats", "weekly_last_paid"]:
		raw.player.erase(key)
	if malformed_challenge:
		raw.player.merge({"tower_cleared": 99, "coins": 500000, "treats": 9000}, true)
	var body := JSON.stringify(raw)
	var text := JSON.stringify({"version": 2, "revision": 7,
		"checksum": ("2\n7\n" + body).sha256_text(), "body": body})
	var file := FileAccess.open(dir.path_join(SaveStore.MAIN), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return text


func _mount(path: String) -> void:
	if _app != null:
		_app.free()
	_app = MAIN.instantiate()
	_app.save_directory = path
	_app.today = func() -> String: return TODAY
	root.add_child(_app)
	await _frames()


func _campaign(state: Dictionary) -> Dictionary:
	var copy := state.duplicate(true)
	for key: String in ["tower_cleared", "coins", "treats"]:
		copy.player.erase(key)
	return copy


func _finish(battle: BattleScreen, expected: String) -> void:
	battle.set_process(false)
	battle.start_button.pressed.emit()
	for click_index in 3:
		if battle.speed == 4: break
		battle.speed_button.pressed.emit()
	battle.skip_intro()
	var elapsed := 0
	while battle.mode != BattleScreen.Mode.RESULT and elapsed < 2800:
		battle._process(0.25)
		elapsed += 1
	_check(battle.mode == BattleScreen.Mode.RESULT and battle.sim.outcome == expected,
		"trận thật %s: %s sau %d nhịp" % [battle.stage.id, battle.sim.outcome, battle.sim.tick])
	await _frames()


func _test_gate() -> void:
	var path := _dir.path_join("gate")
	_write_v2(path, _fixture(19, true))
	await _mount(path)
	_check(_app.screen_name == "home" and _app.screen.modes_button == null, "trước màn 20 chưa có nút Tháp ở sân")
	_app.go("map")
	await _frames()
	_check(_app.screen.tower_button == null, "trước 20 chưa có nút Tháp ở bản đồ")
	_app.go("tower")
	_app.open_tower(1)
	_check(_app.screen_name == "map" and _app.battle == null, "chặn cả đường gọi trực tiếp khi chưa mở")


func _test_first_floor() -> void:
	var path := _dir.path_join("first")
	var old := _write_v2(path, _fixture(20, true), true)
	await _mount(path)
	_check(_app.state.version == SaveStore.CORE_VERSION and _app.store.last_revision == 7 and _app.store.last_load_status == "ok", "đọc đúng v2, đưa về bản hiện tại")
	_check(_app.player.state.tower_cleared == 0 and _app.player.state.coins == 0 and _app.player.state.treats == 0,
		"v2 không có quyền nhập khóa Tháp ngoài schema")
	_check(FileAccess.get_file_as_string(path.path_join(SaveStore.MAIN)) == old, "đọc v2 không đổi byte")
	_check(_app.screen_name == "home" and _app.screen.modes_button != null, "sân mở nút Tháp sau 20")
	_app.screen.map_button.pressed.emit()
	await _frames()
	_check(_app.screen_name == "map" and _app.screen.tower_button != null, "map mở đường tới Tháp")
	_app.screen.tower_button.pressed.emit()
	await _frames()
	_check(_app.screen_name == "tower" and _app.screen.floor_buttons.size() == 30, "30 tầng thật trong danh mục")
	_check(_app.screen.selected == 1 and not _app.screen.floor_buttons[1].disabled and _app.screen.floor_buttons[2].disabled,
		"chỉ tầng 1 mở")
	_app.screen.floor_buttons[30].pressed.emit()
	_app.open_tower(2)
	_check(_app.screen_name == "tower" and _app.screen.selected == 1, "không nhảy tầng")
	var before := _campaign(_app.state)
	_app.screen.primary_button.pressed.emit()
	await _frames()
	var battle: BattleScreen = _app.battle
	_check(battle != null and battle.stage.id == "tower:01" and battle.stage.mode == "tower", "định danh mode thật")
	_check(battle.squad == _app.player.tower_squad(), "chỉ dùng đội sở hữu; không bữa ăn chiến dịch")
	await _finish(battle, "won")
	_check(_app.player.state.tower_cleared == 1 and _app.player.state.coins == 5 and _app.player.state.treats == 0,
		"tầng 1 cộng đúng một lần")
	_check(_campaign(_app.state) == before, "campaign, cơm/đá/mảnh, bữa ăn, nhật ký ngày, formation/speed không đổi")
	_check(FileAccess.get_file_as_string(path.path_join(SaveStore.BACKUP)) == old, "bản v2 gốc còn nguyên trong dự phòng")
	_check(JSON.parse_string(FileAccess.get_file_as_string(path.path_join(SaveStore.MAIN))).version == SaveStore.CORE_VERSION, "vỏ lưu mới đúng phiên bản hiện tại")
	battle.result_panel.list_button.pressed.emit()
	await _frames()
	_check(_app.screen_name == "tower_reward" and _app.screen.args.receipt.coins == 5, "trang thưởng riêng dùng biên nhận")
	_app.screen.primary_button.pressed.emit()
	await _frames()
	_check(_app.screen_name == "tower" and _app.screen.selected == 2 and not _app.screen.floor_buttons[2].disabled,
		"quay về Tháp mở tầng kế")

	var exact: Dictionary = _app.state.duplicate(true)
	await _mount(path)
	_check(_app.state == exact, "reload v3 giữ nguyên")
	_app.screen.modes_button.pressed.emit()
	_app.overlay.find_child("Mode_tower", true, false).pressed.emit()
	await _frames()
	_app.screen.floor_buttons[1].pressed.emit()
	_app.screen.primary_button.pressed.emit()
	await _frames()
	await _finish(_app.battle, "won")
	_check(_app.state == exact, "đánh lại tầng 1 không cộng lần 2")
	_app.battle.result_panel.list_button.pressed.emit()
	await _frames()
	_check(_app.screen_name == "tower" and _app.screen.selected == 1, "đánh lại không có biên nhận mới")


func _test_final_floor() -> void:
	for strong: bool in [false, true]:
		var path := _dir.path_join("final-win" if strong else "final-loss")
		var state := _fixture(20, strong)
		state.player.tower_cleared = 29
		state.player.coins = 551
		state.player.treats = 5
		if not strong:
			# Đội cố tình yếu; chỉ dùng cún sở hữu được phép.
			state.player.team = ["vang"]
		_check(SaveStore.new(path).save_state(state) == OK, "tạo fixture cuối Tháp")
		await _mount(path)
		# sanitize luôn điền đủ đội từ roster, nên đội yếu vẫn cấp 1.
		var before: Dictionary = _app.state.duplicate(true)
		_app.screen.modes_button.pressed.emit()
		_app.overlay.find_child("Mode_tower", true, false).pressed.emit()
		await _frames()
		_check(_app.screen.selected == 30 and not _app.screen.floor_buttons[30].disabled, "tầng 30 đã mở")
		_app.screen.primary_button.pressed.emit()
		await _frames()
		await _finish(_app.battle, "won" if strong else "lost")
		_check(_app.player.state.claimed == 20 and _app.state.battles == 42 and _app.player.state.meal == before.player.meal,
			"tầng 30 không đổi campaign/meal")
		if strong:
			_check(_app.player.state.tower_cleared == 30 and _app.player.state.coins == 585 and _app.player.state.treats == 6
				and _app.player.state.dogs.has("tuyet"), "qua đỉnh Tháp, nhận Tuyết và quà một lần")
		else:
			_check(_app.state == before, "thua không mất gì và có lần thử tiếp")
		_app.battle.result_panel.list_button.pressed.emit()
		await _frames()
		if strong:
			_check(_app.screen_name == "tower_reward" and _app.screen.args.receipt.dog == "tuyet", "trang thưởng Tuyết")
			_app.screen.primary_button.pressed.emit()
			await _frames()
			var exact: Dictionary = _app.state.duplicate(true)
			await _mount(path)
			_check(_app.state == exact and _app.player.state.dogs.has("tuyet"), "Tuyết qua tải lại, không trùng")
			_app.open_tower(30)
			await _frames()
			await _finish(_app.battle, "won")
			_check(_app.state == exact, "tầng cuối thắng lại không phát Tuyết/xu/bánh")
		else:
			_check(_app.screen_name == "tower" and _app.screen.selected == 30, "thua về lại tầng để đổi đội")


func _test_dusk() -> void:
	var path := _dir.path_join("dusk")
	var state := _fixture(20, true)
	state.player.tower_cleared = 20
	_check(SaveStore.new(path).save_state(state) == OK, "fixture tầng 21 Tháp")
	await _mount(path)
	_app.open_tower(21)
	await _frames()
	var battle: BattleScreen = _app.battle
	_check(battle.stage.rule == "dusk" and battle._hold_box.visible and battle._clock_label.text.contains("42,0"), "HUD đèn tắt đủ 42 giây")
	_check(battle._text_label.text == battle.stage.tip, "luật riêng hiện ngay khi xếp đội")
	battle.set_process(false)
	battle.start_button.pressed.emit()
	battle.skip_intro()
	for i: int in 20:
		battle._process(0.25)
		if battle.sim.tick > 0:
			break
	var remaining := (int(battle.stage.max_ticks) - battle.sim.tick) * DogBattle.TICK_MS
	_check(battle.sim.tick > 0 and battle._clock_label.text == "Đèn tắt sau %s giây" % UiTheme.seconds(remaining), "HUD đèn đếm theo đúng nhịp chiến đấu")


## Deferred campaign receipt and actual Tower reward are independent.
func _test_deferred_campaign_receipt() -> void:
	var path := _dir.path_join("deferred")
	_write_v2(path, _fixture(20, true))
	await _mount(path)
	_app.open_stage(1)
	await _frames()
	await _finish(_app.battle, "won")
	var receipt: Dictionary = _app._pending[0].duplicate(true)
	_app.battle.result_panel.home_button.pressed.emit()
	await _frames()
	_check(_app.screen_name == "home" and _app._yard_receipts == [receipt] and _app._pending.is_empty(), "campaign result home shelves exactly once")
	_app.screen.modes_button.pressed.emit()
	_app.overlay.find_child("Mode_tower", true, false).pressed.emit()
	await _frames()
	_app.screen.primary_button.pressed.emit()
	await _frames()
	_check(_app._yard_receipts == [receipt] and _app._pending.is_empty(), "tower launch retains campaign receipt")
	await _finish(_app.battle, "won")
	_app.battle.result_panel.home_button.pressed.emit()
	await _frames()
	_check(_app.screen_name == "tower_reward" and _app.screen.args.receipt.coins == 5, "tower keeps its own valid receipt route")
	var wallet: Dictionary = _app.player.state.duplicate(true)
	_app.go("home")
	await _frames()
	_check(_app.screen.reward_button != null and _app._yard_receipts == [receipt], "yard still offers campaign receipt after tower")
	_app.screen.reward_button.pressed.emit()
	await _frames()
	_check(_app.screen_name == "reward" and _app.screen.results == [receipt] and not _app.has_pending_rewards(), "deferred campaign receipt exactly once")
	_check(_app.player.state == wallet, "viewing deferred campaign receipt grants neither campaign nor tower rewards again")

func _run() -> void:
	root.size = Vector2i(320, 568)
	var invalid := Player.sanitize({"claimed": 0, "tower_cleared": 30, "coins": 500, "treats": 50})
	_check(invalid.tower_cleared == 0 and invalid.coins == 0 and invalid.treats == 0 and not invalid.dogs.has("tuyet"), "v3 dữ liệu hỏng chưa mở khóa bị bỏ")
	invalid = Player.sanitize({"claimed": 20, "tower_cleared": 99, "coins": 1e12, "treats": "?"})
	_check(invalid.tower_cleared == 30 and invalid.coins == Player.CAP and invalid.treats == 0 and invalid.weekly_last_paid == -1 and not invalid.dogs.has("tuyet"), "v3 giới hạn hợp lệ, không tự phát cún")
	if GameData.stage_count() >= 30:
		_check(Player.sanitize({"claimed":30,"weekly_last_paid":2999}).weekly_last_paid == 2999, "bản v3 giữ mốc tuần đã trả")
		_check(Player.sanitize({"claimed":30,"weekly_last_paid":2999.5}).weekly_last_paid == -1, "mốc tuần không nguyên bị bỏ")
	await _test_gate()
	await _test_first_floor()
	await _test_final_floor()
	await _test_dusk()
	await _test_deferred_campaign_receipt()
	if _app != null:
		_app.free()
	print("PASS test_tower_ui_save: %d checks, actual Godot battle/UI/save" % _checks if _failures == 0 			else "FAIL test_tower_ui_save: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)
