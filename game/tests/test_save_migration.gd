extends SceneTree
## Chuyển bản lưu phiên bản 1 sang bản hiện tại, và sổ mua hàng.

var _checks := 0
var _failures := 0
var _root := "user://test_migration_%d" % OS.get_process_id()


func _init() -> void:
	_migration()
	_ledger()
	for dir: String in DirAccess.get_directories_at(_root):
		_clear(_root.path_join(dir))
	_clear(_root)
	if _failures == 0:
		print("PASS test_save_migration: %d kiểm tra" % _checks)
	else:
		printerr("FAIL test_save_migration: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("  sai: " + label)


func _clear(path: String) -> void:
	for name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Tệp đúng như SaveStore phiên bản 1 ghi ra.
func _v1(cleared: Array, revision: int) -> String:
	var body := JSON.stringify({"version": 1, "formation": [15, 17, 19, 21, 23], "speed": 4,
		"cleared": cleared, "battles": 12})
	return JSON.stringify({"version": 1, "revision": revision,
		"checksum": ("1\n%d\n%s" % [revision, body]).sha256_text(), "body": body})


func _migration() -> void:
	var cases: Array = [
		[[], 0], [["ngo-tre"], 1],
		[["ngo-tre", "san-phoi-giu-co", "bo-muong", "ben-nuoc", "dau-lang", "san-lo-gom"], 5],
		[["bo-muong", "ngo-tre"], 1], [["dau-lang"], 0],
	]
	for i: int in cases.size():
		var dir := _root.path_join("m%d" % i)
		var text := _v1(cases[i][0], 7)
		_write(dir.path_join(SaveStore.MAIN), text)
		var store := SaveStore.new(dir)
		var state := store.load_state()
		var label := "v1 %s" % [cases[i][0]]
		_check(store.last_load_status == "ok" and store.last_revision == 7, label + ": đọc được")
		_check(state.version == SaveStore.CORE_VERSION and state.formation == [15, 17, 19, 21, 23] and state.speed == 4 \
				and state.battles == 12 and state.cleared == cases[i][0], label + ": giữ khóa cũ %s" % state)
		_check(state.player.claimed == cases[i][1], "%s: tới màn %d" % [label, state.player.claimed])
		_check(state.player.dogs.size() == 1 + mini(cases[i][1], 4), label + ": cún đã về")
		_check(FileAccess.get_file_as_string(dir.path_join(SaveStore.MAIN)) == text, label + ": đọc không ghi")
		_check(store.save_state(state) == OK, label + ": ghi bản hiện tại")
		_check(SaveStore.new(dir).load_state() == state, label + ": đọc lại giống, không thưởng thêm")
		_check(FileAccess.get_file_as_string(dir.path_join(SaveStore.BACKUP)) == text, label + ": bản v1 còn ở dự phòng")
		_check(JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(SaveStore.MAIN))).version == SaveStore.CORE_VERSION, "vỏ bản hiện tại")
	var player := Player.new(Player.default_state())
	player.import_legacy(["ngo-tre", "san-phoi-giu-co"])
	var once := player.state.duplicate(true)
	player.import_legacy(["ngo-tre", "san-phoi-giu-co"])
	_check(player.state == once and once.claimed == 2, "nhập màn cũ hai lần không thêm gì")

	# Tiến trình người chơi đi qua bản lưu không đổi.
	var dir := _root.path_join("full")
	var state := SaveStore.default_state()
	var full := Player.new(state.player, func() -> String: return "2026-12-24")
	for n: int in range(1, 13):
		full.claim_stage(n)
	full.claim_daily()
	full.level_up("vang", full.max_affordable_level("vang"))
	full.equip("vang", "collar", "tin-collar", 1)
	full.slot_up("paws")
	_check(SaveStore.new(dir).save_state(state) == OK, "lưu tiến trình")
	_check(SaveStore.new(dir).load_state() == state, "đọc lại đúng tiến trình")
	# Mục rác trong player bị bỏ, không văng.
	var junk: Dictionary = Player.sanitize({"rice": -5, "stone": "x", "dogs": {"vang": 3, "rong": {}},
		"team": [1, "rong"], "bag": {"kiem:1": 2, "tin-collar:9": 1}, "claimed": 99, "days": [4]})
	_check(junk.rice == 0 and junk.stone == 0 and junk.dogs.keys() == ["vang"] and junk.team == ["vang"] \
			and junk.bag == {} and junk.claimed == GameData.stage_count() and junk.days == [], "lọc rác: %s" % junk)


func _ledger() -> void:
	var path := _root.path_join("ledger/purchases.log")
	var ledger := PurchaseLedger.new(path)
	_check(ledger.entries().is_empty(), "sổ mới rỗng")
	_check(ledger.append("", "thu", "paid") == ERR_INVALID_PARAMETER, "thiếu mã đơn")
	_check(ledger.append("o1", "thu", "xong") == ERR_INVALID_PARAMETER, "trạng thái lạ")
	for state: String in ["pending", "paid", "granted"]:
		_check(ledger.append("o1", "thu", state) == OK, "ghi " + state)
	var entries := PurchaseLedger.new(path).entries()
	_check(entries.size() == 3 and entries[2].state == "granted" and entries[1].prev == entries[0].sum, "chuỗi")

	# Cắt dở dòng cuối: bỏ qua, không xóa; ghi tiếp vẫn đúng.
	var text := FileAccess.get_file_as_string(path)
	var cut := text.left(text.length() - 30)
	_write(path, cut)
	_check(ledger.entries().size() == 2 and ledger.broken_lines == 1 and ledger.chain_ok, "bỏ dòng dở")
	_check(FileAccess.get_file_as_string(path) == cut, "không xóa dòng dở")
	_check(ledger.append("o2", "thu", "paid") == OK, "ghi sau dòng dở")
	_check(FileAccess.get_file_as_string(path).begins_with(cut + "\n"), "chỉ ghi thêm")
	entries = ledger.entries()
	_check(entries.size() == 3 and entries[2].order == "o2" and ledger.broken_lines == 1 and ledger.chain_ok, "đọc lại")

	# Sửa một dòng giữa: dòng đó bị bỏ, chuỗi báo đứt, các dòng sau vẫn đọc.
	_write(path, _tamper(FileAccess.get_file_as_string(path)))
	entries = ledger.entries()
	_check(entries.size() == 2 and not ledger.chain_ok and ledger.broken_lines == 2, "phát hiện sửa: %d %s" % [entries.size(), ledger.chain_ok])

	# Bản lưu hỏng không đụng tới sổ.
	var before := FileAccess.get_file_as_string(path)
	_write(path.get_base_dir().path_join(SaveStore.MAIN), "rác")
	SaveStore.new(path.get_base_dir()).save_state(SaveStore.default_state())
	_check(FileAccess.get_file_as_string(path) == before, "sổ độc lập với bản lưu")


## Đổi trạng thái ở dòng thứ hai mà giữ nguyên checksum cũ.
func _tamper(text: String) -> String:
	var lines := text.split("\n")
	lines[1] = lines[1].replace("\"paid\"", "\"refunded\"")
	return "\n".join(lines)
