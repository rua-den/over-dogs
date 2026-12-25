extends SceneTree
## Save v2 do build 20 màn ghi có thể đi tiếp trên bản thêm chương.
## Trường hợp 6 chương dùng fixture trong bộ nhớ, không tạo màn giả trong game.

const MAIN := preload("res://ui/main.tscn")
const TODAY := "2026-12-24"
var _dir := "user://campaign_route_test_%d" % OS.get_process_id()
var _failures := 0
var _checks := 0
var _app: Control


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: " + description)


func _frames() -> void:
	for i: int in 5:
		await process_frame


func _old_player() -> Dictionary:
	var state := SaveStore.default_state()
	var player := Player.new(state.player, func() -> String: return TODAY)
	for n: int in range(1, 20):
		_check(player.claim_stage(n).ok, "tạo bản lưu 20 màn: qua màn %d" % n)
	player.state.name = "Cún Cũ"
	player.state.sound = false
	player.state.imported = true
	player.refresh_day()
	player.equip("vang", "collar", "tin-collar", 1)
	for id: String in player.unseen_stories():
		player.see("story:" + id)
	state.speed = 4
	state.battles = 31
	return state


## Đúng vỏ/checksum và dữ liệu phiên bản 2 trước khi Tháp bổ sung khóa mới.
func _write_v2(dir: String, state: Dictionary) -> Error:
	var made := DirAccess.make_dir_recursive_absolute(dir)
	if made != OK:
		return made
	var old := state.duplicate(true)
	old.version = 2
	for key: String in ["tower_cleared", "coins", "treats", "weekly_last_paid"]:
		old.player.erase(key)
	var body := JSON.stringify(old)
	var file := FileAccess.open(dir.path_join(SaveStore.MAIN), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var ok := file.store_string(JSON.stringify({"version": 2, "revision": 1,
		"checksum": ("2\n1\n" + body).sha256_text(), "body": body}))
	file.close()
	return OK if ok else ERR_CANT_CREATE


func _mount(dir: String) -> void:
	if _app != null:
		_app.free()
	_app = MAIN.instantiate()
	_app.today = func() -> String: return TODAY
	_app.save_directory = dir
	root.add_child(_app)
	await _frames()


func _expanded_data(source: Dictionary) -> Dictionary:
	var expanded := source.duplicate(true)
	if expanded.campaign.stages.size() > 20:
		return expanded
	# Khi chạy trên bản 20 màn, chỉ thêm bản sao bài thử trong bộ nhớ.
	expanded.campaign.chapters.append({"id": 3, "name": "Chương thử"})
	for n: int in range(21, 31):
		var stage: Dictionary = expanded.campaign.stages[0].duplicate(true)
		stage.merge({"id": n, "chapter": 3, "name": "Màn thử %d" % n}, true)
		expanded.campaign.stages.append(stage)
	return expanded


func _test_map_states() -> void:
	await _mount(_dir.path_join("before"))
	_app.go("map", {"stage": 21})
	await _frames()
	var map: Control = _app.screen
	_check(map.selected == 20 and map.chapter == 2, "màn chưa mở được đưa về màn 20")
	_check(map.chapter_buttons[2].disabled, "chưa qua 20 thì chương 3 khóa")
	map.chapter_buttons[2].pressed.emit()
	_check(map.selected == 20 and map.chapter == 2, "handler không cho vượt khóa")
	_app.open_stage(21)
	_check(_app.screen_name == "map", "main không cho vào trận 21 trước khi qua 20")
	_check(_app.player.claim_stage(21).reason == "order", "chưa thể nhận thưởng 21")

	var path := _dir.path_join("after")
	var file := path.path_join(SaveStore.MAIN)
	var old_bytes := FileAccess.get_file_as_string(file)
	await _mount(path)
	_check(_app.store.last_load_status == "ok" and _app.store.last_revision == 1, "mở đúng bản lưu v2")
	_check(_app.player.state.claimed == 20 and _app.player.state.name == "Cún Cũ" 			and _app.player.state.dogs.vang.gear.collar.item == "tin-collar", "giữ màn, tên và đồ cũ")
	_check(_app.state.speed == 4 and _app.state.battles == 31, "giữ tốc độ và số trận")
	_check(FileAccess.get_file_as_string(file) == old_bytes, "chỉ mở không ghi đè bản cũ")
	_check(_app.screen_name == "home" and _app.screen.primary_button.text == "Đi tiếp: Màn 21", "sân trỏ màn 21")
	_app.screen.map_button.pressed.emit()
	await _frames()
	map = _app.screen
	_check(map.selected == 21 and map.chapter == 3 and not map.chapter_buttons[2].disabled, "map mở chương 3")
	_check(map.stage_buttons.keys() == range(21, 31), "chỉ hiện mười màn có dữ liệu")
	_check(not map.stage_buttons[21].disabled and map.stage_buttons[22].disabled, "chỉ mở màn 21 trước")
	_check(map.route_status.text.begins_with("Chương 3 · Đã qua 0/10"), "trạng thái tuyến đường")
	_check(map.head_marker != null and map._field.texture != null, "mốc hiện tại và nền đọc được")
	if not GameData.data().campaign.chapters[2].has("map_art"):
		_check(map.route_status.text.ends_with("Nền tạm"), "nền dùng lại phải báo tạm")
	map.fight_button.pressed.emit()
	await _frames()
	_check(_app.screen_name == "battle" and _app.battle.stage.id == 21, "nút thật vào xếp đội trận 21")

	# Thử đường ghi thưởng/lưu của cùng app, không giả lập thắng trận trong báo cáo.
	var before: Dictionary = _app.player.state.duplicate(true)
	_check(_app.player.claim_stage(22).reason == "order", "không được nhảy 22")
	_check(_app.player.claim_stage(20).reason == "claimed", "không phát lại thưởng lần đầu của màn 20")
	_check(_app.player.state == before, "không đổi dữ liệu khi từ chối hai lượt nhận")
	_check(_app.player.claim_stage(21).ok, "lưu thưởng lần đầu 21")
	var after: Dictionary = _app.state.duplicate(true)
	_check(_app.player.claim_stage(21).reason == "claimed" and _app.state == after, "màn 21 không thưởng hai lần")
	_check(_app.save_now() == OK, "ghi thông qua Main/SaveStore")
	_check(FileAccess.get_file_as_string(path.path_join(SaveStore.BACKUP)) == old_bytes, "v2 gốc còn nguyên trong dự phòng")
	await _mount(path)
	_check(_app.state == after, "mở lại giữ nguyên tiến trình, tài nguyên và đồ")
	_app.go("map")
	await _frames()
	_check(_app.screen.selected == 22 and not _app.screen.stage_buttons[22].disabled, "mở tiếp 22 sau tải lại")


func _test_six_chapters(source: Dictionary) -> void:
	var preview := source.duplicate(true)
	preview.campaign.stages = preview.campaign.stages.slice(0, 30)
	preview.campaign.chapters = preview.campaign.chapters.slice(0, 3)
	for id: int in range(4, 7):
		preview.campaign.chapters.append({"id": id, "name": "Chương thử dài %d" % id})
	# Màn thử 51 và 52 là đoạn cuối đang làm: tuyệt đối không hiện màn 53–60.
	for n: int in range(31, 53):
		var stage: Dictionary = preview.campaign.stages[0].duplicate(true)
		stage.merge({"id": n, "chapter": int((n - 1) / 10.0) + 1, "name": "Màn thử %d" % n}, true)
		preview.campaign.stages.append(stage)
	preview.campaign.chapters.append({"id": 7, "name": "Chương chưa có nội dung"})
	GameData._data = preview
	_app.player.state.claimed = 51
	for dims: Vector2i in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(1080, 720)]:
		root.size = dims
		_app.go("map")
		await _frames()
		var map: Control = _app.screen
		_check(map.selected == 52 and map.chapter == 6, "%s: mở đúng tuyến cuối" % dims)
		_check(map.chapter_buttons.size() == 6 and map.stage_buttons.keys() == [51, 52], "%s: không có màn/chương giữ chỗ" % dims)
		_check(map.chapter_scroll != null and map.chapter_scroll.size.x <= map.size.x, "%s: tab không phá bố cục" % dims)
		var tab: Button = map.chapter_buttons.back()
		_check(map.chapter_scroll.get_global_rect().encloses(tab.get_global_rect()), "%s: tự cuộn tới tab đang mở" % dims)
		_check(tab.size.y >= 44 and map.fight_button.size.y >= 44, "%s: nút đủ lớn" % dims)
		_check(map.fight_button.get_global_rect().end.y <= map.get_global_rect().end.y, "%s: nút đánh trong viewport" % dims)
		GameData._data = preview


func _run() -> void:
	root.size = Vector2i(320, 568)
	var source := GameData.data().duplicate(true)
	var old := source.duplicate(true)
	old.campaign.stages = old.campaign.stages.slice(0, 20)
	old.campaign.chapters = old.campaign.chapters.slice(0, 2)
	GameData._data = old
	var state := _old_player()
	_check(SaveStore.VERSION >= 2, "hỗ trợ bản v2 trước khi có Tháp")
	_check(_write_v2(_dir.path_join("before"), state) == OK, "ghi v2 đang ở màn 19")
	var player := Player.new(state.player)
	_check(player.claim_stage(20).ok, "ghi v2 đã qua màn 20")
	for id: String in player.unseen_stories():
		player.see("story:" + id)
	_check(_write_v2(_dir.path_join("after"), state) == OK, "lưu ở mốc cuối bản cũ")
	var expanded := _expanded_data(source)
	GameData._data = expanded
	await _test_map_states()
	await _test_six_chapters(expanded)
	GameData._data = source
	if _app != null:
		_app.free()
	for suffix: String in ["before", "after"]:
		var dir := _dir.path_join(suffix)
		for file: String in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(file))
		DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute(_dir)
	print("PASS test_campaign_route_save: %d checks (native route, v2 save continuity)" % _checks if _failures == 0 			else "FAIL test_campaign_route_save: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)
