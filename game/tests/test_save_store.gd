extends SceneTree
## Kiểm tra SaveStore trong một thư mục tạm dưới user://.

const Store := preload("res://save/save_store.gd")

var _root := "user://test_save_%d" % OS.get_process_id()
var _checks := 0
var _failures := 0
var _case := 0


func _init() -> void:
	_fresh()
	_round_trip()
	_corrupted_main()
	_truncated_main()
	_both_corrupted()
	_wrong_checksum()
	_leftover_temp()
	_newer_version()
	_blocked()
	_stop_points()
	_revision()
	_erased_by_another_window()
	_invalid_fields()
	_remove_tree(_root)
	if _failures == 0:
		print("PASS test_save_store: %d kiểm tra" % _checks)
	else:
		printerr("FAIL test_save_store: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("  sai: " + label)


func _new_dir() -> String:
	_case += 1
	var path := _root.path_join("case%d" % _case)
	DirAccess.make_dir_recursive_absolute(path)
	return path


func _state(battles: int) -> Dictionary:
	var state := Store.default_state()
	state.battles = battles
	state.speed = 4
	state.formation = [15, 17, 19, 21, 23] as Array[int]
	state.cleared = ["màn-1", "stage_2"] as Array[String]
	return state


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## Hai lần lưu: chính = 2, dự phòng = 1.
func _two_saves() -> String:
	var dir := _new_dir()
	var store := Store.new(dir)
	store.save_state(_state(1))
	store.save_state(_state(2))
	return dir


func _expect(dir: String, status: String, battles: int, label: String) -> void:
	var store := Store.new(dir)
	var state := store.load_state()
	_check(store.last_load_status == status, "%s: status %s" % [label, store.last_load_status])
	_check(state.battles == battles, "%s: battles %d" % [label, state.battles])


func _fresh() -> void:
	var dir := _root.path_join("never_created")
	var store := Store.new(dir)
	_check(store.load_state() == Store.default_state(), "fresh: default")
	_check(store.last_load_status == "new", "fresh: new")
	_check(not DirAccess.dir_exists_absolute(dir), "fresh: load không tạo gì")


func _round_trip() -> void:
	var dir := _new_dir()
	var store := Store.new(dir)
	_check(store.save_state(_state(7)) == OK, "round trip: OK")
	var loaded := Store.new(dir).load_state()
	_check(loaded == _state(7), "round trip: giống hệt %s" % loaded)
	_check(not loaded.has("revision"), "round trip: revision không nằm trong trạng thái")
	_check(typeof(loaded.formation[0]) == TYPE_INT and typeof(loaded.speed) == TYPE_INT, "round trip: kiểu int")
	_expect(dir, "ok", 7, "round trip")


func _corrupted_main() -> void:
	var dir := _two_saves()
	var good_backup := _read(dir.path_join(Store.BACKUP))
	_write(dir.path_join(Store.MAIN), "rác không phải JSON")
	_expect(dir, "recovered", 1, "corrupted main")
	_check(Store.new(dir).save_state(_state(3)) == OK, "corrupted main: lưu tiếp")
	_check(_read(dir.path_join(Store.BACKUP)) == good_backup, "corrupted main: dự phòng tốt còn nguyên")
	_check(_read(dir.path_join(Store.MAIN + ".corrupt-1")) == "rác không phải JSON", "corrupted main: cất riêng")
	_expect(dir, "ok", 3, "corrupted main sau khi lưu")


func _truncated_main() -> void:
	for length: int in [0, 1, 20, 80]:
		var dir := _two_saves()
		var path := dir.path_join(Store.MAIN)
		_write(path, _read(path).left(length))
		_expect(dir, "recovered", 1, "truncated %d" % length)


func _both_corrupted() -> void:
	var dir := _two_saves()
	_write(dir.path_join(Store.MAIN), "{hỏng")
	_write(dir.path_join(Store.BACKUP), "[]")
	_expect(dir, "unreadable", 0, "both corrupted")
	_check(_read(dir.path_join(Store.MAIN)) == "{hỏng", "both corrupted: load giữ nguyên")
	_check(Store.new(dir).save_state(_state(5)) == OK, "both corrupted: lưu được")
	_check(_read(dir.path_join(Store.MAIN + ".corrupt-1")) == "{hỏng", "both corrupted: giữ tệp chính")
	_check(_read(dir.path_join(Store.BACKUP + ".corrupt-1")) == "[]", "both corrupted: giữ dự phòng")
	_expect(dir, "ok", 5, "both corrupted sau khi lưu")


func _wrong_checksum() -> void:
	var dir := _two_saves()
	var path := dir.path_join(Store.MAIN)
	var envelope: Dictionary = JSON.parse_string(_read(path))
	envelope.body = String(envelope.body).replace("\"battles\":2", "\"battles\":900")
	_write(path, JSON.stringify(envelope))
	_expect(dir, "recovered", 1, "wrong checksum (body)")

	dir = _two_saves()
	path = dir.path_join(Store.MAIN)
	envelope = JSON.parse_string(_read(path))
	envelope.revision = 999
	_write(path, JSON.stringify(envelope))
	_expect(dir, "recovered", 1, "wrong checksum (revision)")


func _leftover_temp() -> void:
	var dir := _two_saves()
	_write(dir.path_join(Store.TEMP), "{\"ver")
	_expect(dir, "ok", 2, "leftover temp dở dang")
	_check(Store.new(dir).save_state(_state(3)) == OK, "leftover temp: lưu tiếp")
	_expect(dir, "ok", 3, "leftover temp sau khi lưu")
	dir = _new_dir()
	_write(dir.path_join(Store.TEMP), "{\"ver")
	_expect(dir, "new", 0, "chỉ có tệp tạm dở dang")


func _newer_version() -> void:
	var future := JSON.stringify({"version": Store.VERSION + 1, "data": "định dạng lạ"})
	for file_name: String in [Store.MAIN, Store.BACKUP, Store.TEMP]:
		var dir := _two_saves()
		_write(dir.path_join(file_name), future)
		var before := {}
		for name: String in DirAccess.get_files_at(dir):
			before[name] = _read(dir.path_join(name))
		_expect(dir, "newer", 0, "newer " + file_name)
		_check(Store.new(dir).save_state(_state(9)) == ERR_UNAVAILABLE, "newer: từ chối ghi " + file_name)
		var after := {}
		for name: String in DirAccess.get_files_at(dir):
			after[name] = _read(dir.path_join(name))
		_check(before == after, "newer: không đổi tệp nào " + file_name)


func _stop_points() -> void:
	# prior = số lần lưu trọn vẹn trước khi bị dừng.
	for prior: int in [0, 1, 2]:
		for point: String in Store.STOP_POINTS:
			# Chưa có tệp chính thì không có bước xoay dự phòng.
			if prior == 0 and point in ["backup_removed", "main_rotated"]:
				continue
			var label := "stop %s sau %d lần lưu" % [point, prior]
			var dir := _new_dir()
			var store := Store.new(dir)
			for index: int in prior:
				store.save_state(_state(index + 1))
			store.stop_after = point
			_check(store.save_state(_state(prior + 1)) == ERR_SKIP, label + ": đã dừng")

			var reopened := Store.new(dir)
			var state := reopened.load_state()
			_check(state.battles == prior or state.battles == prior + 1, "%s: battles %d" % [label, state.battles])
			if prior > 0:
				_check(reopened.last_load_status in ["ok", "recovered"], "%s: %s" % [label, reopened.last_load_status])

			# Dừng thêm lần nữa ngay ở lần lưu kế tiếp vẫn không mất dữ liệu.
			for second: String in Store.STOP_POINTS:
				var again := Store.new(dir)
				again.stop_after = second
				again.save_state(_state(prior + 2))
				var kept: int = Store.new(dir).load_state().battles
				_check(kept >= state.battles, "%s rồi %s: còn %d" % [label, second, kept])
			_check(Store.new(dir).save_state(_state(50)) == OK, label + ": lưu lại được")
			_expect(dir, "ok", 50, label + " sau khi lưu lại")


func _revision() -> void:
	var dir := _new_dir()
	var store := Store.new(dir)
	for index: int in 5:
		store.save_state(_state(index))
		_check(store.last_revision == index + 1, "revision tăng: %d" % store.last_revision)
	# Đổi chỗ hai tệp: cả hai đều tốt, phải lấy revision cao hơn.
	var main := _read(dir.path_join(Store.MAIN))
	var backup := _read(dir.path_join(Store.BACKUP))
	_write(dir.path_join(Store.MAIN), backup)
	_write(dir.path_join(Store.BACKUP), main)
	var reopened := Store.new(dir)
	_check(reopened.load_state().battles == 4 and reopened.last_revision == 5, "lấy revision cao hơn")
	reopened.stop_after = "main_rotated"
	reopened.save_state(_state(6))
	_check(Store.new(dir).load_state().battles >= 4, "bản mới hơn ở dự phòng không bị mất")


func _blocked() -> void:
	for name: String in [Store.MAIN, Store.BACKUP]:
		var dir := _two_saves()
		var before := [_read(dir.path_join(Store.MAIN)), _read(dir.path_join(Store.BACKUP))]
		var store := Store.new(dir)
		store.blocked_file = name
		store.load_state()
		_check(store.last_load_status == "blocked", "%s khóa: báo blocked" % name)
		# Hết khóa, nhưng trạng thái đang giữ là trạng thái cũ: vẫn không được ghi.
		store.blocked_file = ""
		for round_index: int in 3:
			_check(store.save_state(Store.default_state()) == ERR_BUSY, "%s khóa: từ chối ghi" % name)
		_check([_read(dir.path_join(Store.MAIN)), _read(dir.path_join(Store.BACKUP))] == before, "%s khóa: tệp còn nguyên" % name)
		_check(store.load_state().battles == 2 and store.last_load_status == "ok", "%s: đọc lại được" % name)
		_check(store.save_state(_state(3)) == OK, "%s: đọc lại xong thì ghi được" % name)
	# checksum sai kiểu phải là tệp hỏng, không làm văng script.
	var dir := _two_saves()
	var envelope: Dictionary = JSON.parse_string(_read(dir.path_join(Store.MAIN)))
	envelope.checksum = 5
	_write(dir.path_join(Store.MAIN), JSON.stringify(envelope))
	_check(Store.new(dir).load_state().battles == 1, "checksum là số: dùng dự phòng")


func _erased_by_another_window() -> void:
	var dir := _two_saves()
	var store := Store.new(dir)
	var stale := store.load_state()
	_check(stale.battles == 2, "xóa từ cửa sổ khác: đã đọc tiến độ cũ")
	_check(Store.new(dir).erase() == OK, "xóa từ cửa sổ khác: đã xóa")
	_check(store.save_state(stale) == ERR_ALREADY_IN_USE, "xóa từ cửa sổ khác: từ chối ghi dữ liệu cũ")
	_check(DirAccess.get_files_at(dir).is_empty(), "xóa từ cửa sổ khác: thư mục vẫn trống")
	_check(store.load_state() == Store.default_state(), "xóa từ cửa sổ khác: tải lại được mặc định")
	_check(store.save_state(_state(3)) == OK, "xóa từ cửa sổ khác: tải lại xong thì lưu được")
	_expect(dir, "ok", 3, "xóa từ cửa sổ khác: chỉ có tiến độ mới")


func _invalid_fields() -> void:
	var cases: Array[Dictionary] = [
		{"formation": [1, 2, 3, 4, 5], "speed": 3, "cleared": "x", "battles": -4},
		{"formation": [15, 15, 16, 17, 18], "speed": "4", "cleared": [1, null, ""], "battles": "9"},
		{"formation": [15, 16, 17, 18], "speed": 2.5, "battles": NAN},
		{"formation": [15.5, 16, 17, 18, 19], "speed": null},
		{"formation": [14, 16, 17, 18, 30]},
		{},
	]
	for raw: Dictionary in cases:
		var dir := _new_dir()
		Store.new(dir).save_state(raw)
		var state := Store.new(dir).load_state()
		_check(state == Store.default_state(), "invalid %s -> %s" % [raw, state])
	var dir := _new_dir()
	Store.new(dir).save_state({"cleared": ["a", "a", "b"], "speed": 2.0, "battles": 3.9})
	var state := Store.new(dir).load_state()
	_check(state.cleared == (["a", "b"] as Array[String]), "cleared duy nhất")
	_check(state.speed == 2 and state.battles == 3, "ép kiểu số")


func _remove_tree(path: String) -> void:
	for name: String in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(name))
	for name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)
