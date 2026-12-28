class_name SaveStore
extends RefCounted
## Bản lưu JSON có số phiên bản, revision và checksum, ghi qua tệp tạm.
##
## Thứ tự ghi: tệp tạm, đóng, đọc lại, xóa dự phòng cũ, chính -> dự phòng,
## tạm -> chính. Mọi điểm dừng đều còn ít nhất một tệp đọc được.
## Không dựa vào việc rename đè tệp đích (mỗi hệ điều hành làm một khác):
## tệp đích luôn được dời hoặc xóa trước.
## FileAccess.flush không phải fsync, nên chưa bảo đảm khi mất điện đột ngột.

## 2: thêm "player" (xem meta/player.gd). Bản 1 đọc được và được chuyển khi đọc:
## ngo-tre, san-phoi-giu-co, bo-muong, ben-nuoc, dau-lang ứng với màn 1..5, chỉ tính
## đoạn liền từ màn đầu; "cleared" cũ giữ nguyên cho giao diện hiện tại.
## 3: thêm mốc Tháp, trùm tuần và ví xu/bánh. Bản 1/2 vẫn đọc được; v2 cũ không được ghi
## đè bản v3 (nếu không sẽ xóa mất tiến trình Tháp).
## 4: thêm sổ nhiệm vụ ngày.
## 5: đã nhận thưởng lần đầu sau màn 60. Tệp đến màn 60 vẫn ghi v4 để bản cũ đọc được.
## 6: a first successful Expedition settlement. Old progress keeps its exact
## v4/v5 envelope until a real wave and its wallet reward are committed.
const CORE_VERSION := 4
const SPACE_VERSION := 5
const VERSION := 6
const MAIN := "save.json"
const BACKUP := "save.bak.json"
const TEMP := "save.tmp.json"
const SPEEDS: Array[int] = [1, 2, 4]
const DEFAULT_FORMATION: Array[int] = [22, 16, 18, 25, 29]
const FIRST_CELL := 15
const LAST_CELL := 29

## Các điểm có thể giả lập dừng đột ngột, theo đúng thứ tự ghi.
const STOP_POINTS: Array[String] = [
	"tmp_partial", "tmp_written", "tmp_verified",
	"backup_removed", "main_rotated", "tmp_promoted",
]

## Trạng thái của một tệp trên đĩa.
enum Kind { MISSING, GOOD, BAD, NEWER, BLOCKED }

var last_load_status: String = "new"
## Revision của bản vừa đọc hoặc vừa lưu thành công; 0 nếu chưa có.
## Tăng dần sau mỗi lần lưu, nằm ở vỏ tệp chứ không nằm trong trạng thái.
var last_revision: int = 0
## Chỉ dùng cho kiểm tra: tên một điểm trong STOP_POINTS.
var stop_after: String = ""
## Chỉ dùng cho kiểm tra: tên tệp giả như đang bị chương trình khác khóa.
var blocked_file: String = ""

var _directory: String
## Dấu (checksum) của những bản instance này đã đọc hoặc tự ghi. Bản mới nhất trên đĩa
## không nằm trong đây nghĩa là cửa sổ khác đã ghi sau lần đọc.
var _known: Dictionary = {}
var _loaded: bool = false


func _init(directory: String = "user://save") -> void:
	_directory = directory


static func default_state() -> Dictionary:
	return {
		"version": CORE_VERSION,
		"formation": DEFAULT_FORMATION.duplicate(),
		"speed": 1,
		"cleared": [] as Array[String],
		"battles": 0,
		"player": Player.default_state(),
	}


## Không sửa gì trên đĩa.
func load_state() -> Dictionary:
	var main := _read(MAIN)
	var temp := _read(TEMP)
	var backup := _read(BACKUP)
	last_revision = 0
	_loaded = true
	_known.clear()
	for slot: Dictionary in [main, temp, backup]:
		if slot.kind == Kind.GOOD:
			_known[slot.checksum] = true
	if _any_is(Kind.NEWER, [main, temp, backup]):
		last_load_status = "newer"
		return default_state()
	# Tệp bị khóa có thể là bản mới nhất. Không chơi tiếp từ bản cũ rồi ghi đè nó:
	# save_state từ chối cho tới khi load_state đọc được đủ.
	if _any_is(Kind.BLOCKED, [main, temp, backup]):
		last_load_status = "blocked"
		return default_state()
	# Tệp tạm chỉ được xét khi tệp chính không dùng được.
	var chosen := _newest(main, backup) if main.kind == Kind.GOOD else _newest(temp, backup)
	if not chosen.is_empty():
		last_load_status = "ok" if is_same(chosen, main) else "recovered"
		last_revision = chosen.revision
		return chosen.state
	# Chỉ có tệp tạm dở dang nghĩa là chưa từng lưu xong lần nào.
	var nothing_saved: bool = main.kind == Kind.MISSING and backup.kind == Kind.MISSING
	last_load_status = "new" if nothing_saved else "unreadable"
	return default_state()


## OK chỉ khi trạng thái mới đã nằm ở tệp chính.
## ERR_UNAVAILABLE: có bản lưu của phiên bản mới hơn, không ghi gì.
## ERR_BUSY: lần đọc gần nhất gặp tệp bị khóa, phải load_state lại trước.
## ERR_ALREADY_IN_USE: cửa sổ khác đã ghi sau lần đọc; không ghi, load_state để lấy bản đó.
func save_state(state: Dictionary) -> Error:
	# Future declarations are never downgraded, even if they happen to contain
	# a v1-compatible ledger. Validate before touching any existing file.
	var declared_version: Variant = state.get("version")
	if _is_number(declared_version) and float(declared_version) > VERSION:
		return ERR_UNAVAILABLE
	# Never sanitize a corrupt v6 ledger into an unpaid v5 state. Validate
	# before touching any existing file, including a failed save retry.
	var raw_player: Variant = state.get("player")
	if raw_player is Dictionary and raw_player.has("expedition"):
		if not Player.expedition_saved_valid(raw_player) or not Player.expedition_saved_valid(Player.sanitize(raw_player)):
			return ERR_INVALID_DATA
	elif _is_number(state.get("version")) and int(state.version) >= VERSION:
		return ERR_INVALID_DATA
	if last_load_status == "blocked":
		return ERR_BUSY
	var made := DirAccess.make_dir_recursive_absolute(_directory)
	if made != OK:
		return made
	var main := _read(MAIN)
	var temp := _read(TEMP)
	var backup := _read(BACKUP)
	if _any_is(Kind.NEWER, [main, temp, backup]):
		return ERR_UNAVAILABLE
	# Tệp đang bị khóa thì không đoán nội dung, để lần sau.
	if _any_is(Kind.BLOCKED, [main, temp, backup]):
		return ERR_FILE_CANT_OPEN

	var latest := {}
	for slot: Dictionary in [main, temp, backup]:
		if slot.kind == Kind.GOOD and (latest.is_empty() or int(slot.revision) > int(latest.revision)):
			latest = slot
	# Cửa sổ khác có thể đã xóa hoặc cất bản lưu khi đổi người chơi.
	if latest.is_empty() and last_revision > 0:
		return ERR_ALREADY_IN_USE
	if _loaded and not latest.is_empty() and not _known.has(latest.checksum):
		return ERR_ALREADY_IN_USE
	# Do not let current callers drop or regress a committed v6 watermark, even
	# if they also change the in-memory version to 5. A good main still wins
	# over an unpromoted temp, exactly as load_state; explicit erase is separate.
	var committed := _newest(main, backup) if main.kind == Kind.GOOD else _newest(temp, backup)
	if not committed.is_empty() and committed.state.player.has("expedition"):
		if not raw_player is Dictionary or not Player.expedition_saved_valid(raw_player) or int(raw_player.expedition.cleared) < int(committed.state.player.expedition.cleared):
			return ERR_INVALID_DATA

	var revision: int = 1
	for slot: Dictionary in [main, temp, backup]:
		if slot.kind == Kind.GOOD:
			revision = maxi(revision, int(slot.revision) + 1)

	var error := OK
	# Tệp hỏng được cất riêng trước, không bao giờ xóa hay đẩy vào dự phòng.
	if main.kind == Kind.BAD:
		error = _set_aside(MAIN)
		if error != OK:
			return error
		main = {"kind": Kind.MISSING}
	if backup.kind == Kind.BAD:
		error = _set_aside(BACKUP)
		if error != OK:
			return error
		backup = {"kind": Kind.MISSING}
	# Tệp tạm tốt đang là bản mới nhất: đưa về tệp chính trước khi ghi đè tệp tạm.
	if main.kind == Kind.MISSING and is_same(_newest(temp, backup), temp) and temp.kind == Kind.GOOD:
		error = DirAccess.rename_absolute(_path(TEMP), _path(MAIN))
		if error != OK:
			return error
		main = temp

	var text := _encode(state, revision)
	var file := FileAccess.open(_path(TEMP), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	if stop_after == "tmp_partial":
		file.store_string(text.left(text.length() >> 1))
		file.close()
		return ERR_SKIP
	var stored := file.store_string(text)
	file.flush()
	error = file.get_error()
	file.close()
	if not stored or error != OK:
		return ERR_FILE_CANT_WRITE
	_known[str(_parse(text).checksum)] = true
	if stop_after == "tmp_written":
		return ERR_SKIP

	if FileAccess.get_file_as_string(_path(TEMP)) != text or _read(TEMP).kind != Kind.GOOD:
		return ERR_FILE_CORRUPT
	if stop_after == "tmp_verified":
		return ERR_SKIP

	if main.kind == Kind.GOOD:
		# Không để tệp chính cũ hơn đè lên dự phòng mới hơn.
		if is_same(_newest(main, backup), main):
			if FileAccess.file_exists(_path(BACKUP)):
				error = DirAccess.remove_absolute(_path(BACKUP))
				if error != OK:
					return error
			if stop_after == "backup_removed":
				return ERR_SKIP
			error = DirAccess.rename_absolute(_path(MAIN), _path(BACKUP))
		else:
			error = DirAccess.remove_absolute(_path(MAIN))
		if error != OK:
			return error
		if stop_after == "main_rotated":
			return ERR_SKIP

	error = DirAccess.rename_absolute(_path(TEMP), _path(MAIN))
	if error != OK:
		return error
	last_revision = revision
	if stop_after == "tmp_promoted":
		return ERR_SKIP
	return OK


## Xóa toàn bộ tiến trình (người chơi đã xác nhận). Sổ mua hàng và ảnh không đụng tới.
## Không xóa khi có bản của phiên bản mới hơn hoặc tệp đang bị khóa.
func erase() -> Error:
	load_state()
	if last_load_status == "blocked":
		return ERR_BUSY
	if last_load_status == "newer":
		return ERR_UNAVAILABLE
	if DirAccess.dir_exists_absolute(_directory):
		for file_name: String in DirAccess.get_files_at(_directory):
			if file_name.begins_with("save."):
				var error := DirAccess.remove_absolute(_path(file_name))
				if error != OK:
					return error
	last_load_status = "new"
	last_revision = 0
	return OK


## Cất nguyên bản lưu hiện tại vào thư mục player-N để người kế tiếp chơi từ đầu.
## Sổ mua hàng và ảnh không đụng tới. Một tệp dời không được thì trả mọi thứ về chỗ cũ.
func archive() -> Error:
	load_state()
	if last_load_status == "blocked":
		return ERR_BUSY
	if last_load_status == "newer":
		return ERR_UNAVAILABLE
	var names: Array[String] = []
	for file_name: String in DirAccess.get_files_at(_directory):
		if file_name.begins_with("save."):
			names.append(file_name)
	if not names.is_empty():
		var number := 1
		while DirAccess.dir_exists_absolute(_path("player-%d" % number)):
			number += 1
		var folder := _path("player-%d" % number)
		var error := DirAccess.make_dir_absolute(folder)
		if error != OK:
			return error
		for index: int in names.size():
			error = DirAccess.rename_absolute(_path(names[index]), folder.path_join(names[index]))
			if error != OK:
				for back: int in index:
					DirAccess.rename_absolute(folder.path_join(names[back]), _path(names[back]))
				return error
	last_load_status = "new"
	last_revision = 0
	_known.clear()
	return OK


func _path(file_name: String) -> String:
	return _directory.path_join(file_name)


func _any_is(kind: Kind, slots: Array) -> bool:
	for slot: Dictionary in slots:
		if slot.kind == kind:
			return true
	return false


## Bản tốt có revision lớn hơn (bằng nhau thì a); {} nếu cả hai đều không tốt.
func _newest(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.kind == Kind.GOOD and (b.kind != Kind.GOOD or int(a.revision) >= int(b.revision)):
		return a
	return b if b.kind == Kind.GOOD else {}


func _set_aside(file_name: String) -> Error:
	var index := 1
	while FileAccess.file_exists(_path("%s.corrupt-%d" % [file_name, index])):
		index += 1
	return DirAccess.rename_absolute(_path(file_name), _path("%s.corrupt-%d" % [file_name, index]))


func _read(file_name: String) -> Dictionary:
	var path := _path(file_name)
	if not FileAccess.file_exists(path):
		return {"kind": Kind.MISSING}
	var file := FileAccess.open(path, FileAccess.READ) if file_name != blocked_file else null
	if file == null:
		return {"kind": Kind.BLOCKED}
	var bytes := file.get_buffer(file.get_length())
	file.close()
	var envelope: Variant = _parse(bytes.get_string_from_utf8())
	if not envelope is Dictionary or not _is_number(envelope.get("version")):
		return {"kind": Kind.BAD}
	var version := int(envelope.version)
	# Định dạng tương lai có thể khác hẳn, nên xét phiên bản trước checksum.
	if version > VERSION or (version >= VERSION and not _is_whole(envelope.version)):
		return {"kind": Kind.NEWER}
	var body: Variant = envelope.get("body")
	var revision: Variant = envelope.get("revision")
	if version < 1 or not body is String or not _is_number(revision) \
			or not envelope.get("checksum") is String \
			or envelope.get("checksum") != _checksum(version, int(revision), body):
		return {"kind": Kind.BAD}
	var state: Variant = _parse(body)
	if not state is Dictionary:
		return {"kind": Kind.BAD}
	if state.get("player") is Dictionary:
		var claimed: Variant = state.player.get("claimed")
		# Cùng schema, nhưng build cũ hơn có ít màn hơn: không cắt bớt tiến trình.
		if version >= SPACE_VERSION and _is_whole(claimed) and float(claimed) > GameData.stage_count():
			return {"kind": Kind.NEWER}
		if version < SPACE_VERSION and _is_number(claimed) and float(claimed) > Player.CORE_STAGE_COUNT:
			state.player.claimed = Player.CORE_STAGE_COUNT
	# Prior schemas have no Expedition authority; don't import a stray injected
	# field. A checksummed v6 with invalid/unknown ledger instead stays read-only,
	# rather than recovering an apparently unpaid Wave 1 from an older backup.
	if version < VERSION and state.get("player") is Dictionary:
		state.player.erase("expedition")
	if version == VERSION and (not _is_whole(state.get("version")) or int(state.version) != VERSION or not state.get("player") is Dictionary or not Player.expedition_saved_valid(state.player)):
		return {"kind": Kind.NEWER}
	if version < 3 and state.get("player") is Dictionary:
		# Các khóa này chưa tồn tại trong định dạng cũ. Không nhập dữ liệu ngoài schema.
		for key: String in ["tower_cleared", "coins", "treats", "weekly_last_paid"]:
			state.player.erase(key)
	if version == 3 and state.get("player") is Dictionary and Player._int(state.player.get("claimed"), 0, GameData.stage_count(), 0) < 20:
		state.player.erase("coins") # No pre-Tower source in v3.
	if version < 4 and state.get("player") is Dictionary and state.player.get("days") is Array:
		# Older clients only stored daily=true/false for the entire income.
		for row: Variant in state.player.days:
			if row is Dictionary:
				row.erase("quest_split")
	var clean := _sanitize(state)
	if version == VERSION and (clean.version != VERSION or not Player.expedition_saved_valid(clean.player)):
		return {"kind": Kind.NEWER}
	if version == 1:
		Player.new(clean.player).import_legacy(clean.cleared)
	return {"kind": Kind.GOOD, "revision": int(revision), "state": clean, "checksum": envelope.checksum}


static func _parse(text: String) -> Variant:
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null


static func _checksum(version: int, revision: int, body: String) -> String:
	return ("%d\n%d\n%s" % [version, revision, body]).sha256_text()


static func version_for_progress(claimed: int, expedition_progressed: bool = false) -> int:
	if expedition_progressed:
		return VERSION
	return SPACE_VERSION if claimed > Player.CORE_STAGE_COUNT else CORE_VERSION


static func _encode(state: Dictionary, revision: int) -> String:
	var clean := _sanitize(state)
	var version: int = clean.version
	var body := JSON.stringify(clean)
	return JSON.stringify({
		"version": version,
		"revision": revision,
		"checksum": _checksum(version, revision, body),
		"body": body,
	})


static func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)


static func _is_whole(value: Variant) -> bool:
	return _is_number(value) and float(value) == floorf(float(value))


static func _sanitize(raw: Dictionary) -> Dictionary:
	var state := default_state()

	var cells: Variant = raw.get("formation")
	if cells is Array and cells.size() == 5:
		var formation: Array[int] = []
		for cell: Variant in cells:
			if _is_whole(cell) and int(cell) >= FIRST_CELL and int(cell) <= LAST_CELL \
					and not formation.has(int(cell)):
				formation.append(int(cell))
		if formation.size() == 5:
			state.formation = formation

	var speed: Variant = raw.get("speed")
	if _is_whole(speed) and SPEEDS.has(int(speed)):
		state.speed = int(speed)

	var cleared: Variant = raw.get("cleared")
	if cleared is Array:
		var ids: Array[String] = state.cleared
		for id: Variant in cleared:
			if (id is String or id is StringName) and not String(id).is_empty() and not ids.has(String(id)):
				ids.append(String(id))

	var battles: Variant = raw.get("battles")
	if _is_number(battles):
		state.battles = int(clampf(float(battles), 0.0, 1e9))

	var player: Variant = raw.get("player")
	if player is Dictionary:
		state.player = Player.sanitize(player)
	state.version = version_for_progress(int(state.player.claimed), state.player.has("expedition"))

	return state
