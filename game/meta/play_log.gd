extends RefCounted
## Nhật ký chơi thử: một tệp CSV trên máy, không gửi đi đâu.
## Chỉ ghi số và mã trong dữ liệu game. Chữ tự do (tên người chơi đặt, đường dẫn,
## ngày giờ) không qua được bộ lọc hoặc không bao giờ được đưa vào đây.

const FILE := "log.csv"
const COUNTER := "session.txt"
const OFF := "off"
const HEADER := "session,seconds,event,detail"

var directory: String
## false ở bản phát hành: không tạo tệp nào.
var available: bool
var session: int = 0

var _started: int = 0
var _safe := RegEx.create_from_string("^[a-z0-9_+-]*$")


func _init(log_directory: String, is_available: bool) -> void:
	directory = log_directory
	available = is_available


func enabled() -> bool:
	return available and not FileAccess.file_exists(directory.path_join(OFF))


func set_enabled(on: bool) -> void:
	if not available:
		return
	var path := directory.path_join(OFF)
	if on:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		if session == 0:
			begin()
	else:
		DirAccess.make_dir_recursive_absolute(directory)
		var marker := FileAccess.open(path, FileAccess.WRITE)
		if marker != null:
			marker.close()


## Phiên mới: số đếm tăng dần, đồng hồ về 0.
func begin() -> void:
	_started = Time.get_ticks_msec()
	if not enabled():
		session = 0
		return
	DirAccess.make_dir_recursive_absolute(directory)
	var path := directory.path_join(COUNTER)
	session = FileAccess.get_file_as_string(path).to_int() + 1
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(str(session))
		file.close()
	event("start")


## Ghi một dòng. Lỗi đĩa thì bỏ qua: nhật ký không bao giờ được làm hỏng trận chơi.
func event(kind: String, detail: Dictionary = {}) -> void:
	if not enabled():
		return
	var parts: Array[String] = []
	for key: String in detail:
		var value: Variant = detail[key]
		if value is Array:
			value = "+".join(PackedStringArray(value))
		var text := str(int(value)) if value is int or value is float or value is bool else str(value)
		if _safe.search(text) != null:
			parts.append("%s=%s" % [key, text])
	var path := directory.path_join(FILE)
	var fresh := not FileAccess.file_exists(path)
	var file := FileAccess.open(path, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if file == null:
		return
	if fresh:
		file.store_line(HEADER)
	else:
		file.seek_end()
	@warning_ignore("integer_division")
	var seconds := (Time.get_ticks_msec() - _started) / 1000
	file.store_line("%d,%d,%s,%s" % [session, seconds, kind, ";".join(parts)])
	file.close()


func clear() -> void:
	var path := directory.path_join(FILE)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
