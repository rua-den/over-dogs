class_name PurchaseLedger
extends RefCounted
## Sổ mua hàng chỉ ghi thêm, tệp riêng, mỗi dòng một JSON có chuỗi checksum.
## Dòng hỏng bị bỏ qua khi đọc và không bao giờ bị xóa. Chưa có hàng bán.

const STATES: Array[String] = ["pending", "paid", "granted", "failed", "refunded"]

## Sau entries(): số dòng hỏng, và chuỗi có còn liền không.
var broken_lines: int = 0
var chain_ok: bool = true
## Tệp có nhưng không mở được: đừng coi là sổ rỗng.
var blocked: bool = false

var _path: String


func _init(path: String = "user://save/purchases.log") -> void:
	_path = path


## Các mục đọc được, theo thứ tự ghi: {order, product, state, prev, sum}.
func entries() -> Array[Dictionary]:
	broken_lines = 0
	chain_ok = true
	blocked = false
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(_path):
		return out
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		blocked = true
		return out
	var text := file.get_buffer(file.get_length()).get_string_from_utf8()
	var last := ""
	for line: String in text.split("\n", false):
		var json := JSON.new()
		var entry: Variant = json.data if json.parse(line) == OK else null
		if not _valid(entry):
			broken_lines += 1
			continue
		if entry.prev != last:
			chain_ok = false
		last = entry.sum
		out.append(entry)
	return out


## OK khi dòng mới đã đọc lại được.
func append(order_id: String, product: String, state: String) -> Error:
	if order_id.is_empty() or product.is_empty() or not state in STATES:
		return ERR_INVALID_PARAMETER
	var old := entries()
	if blocked:
		return ERR_FILE_CANT_OPEN
	var made := DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	if made != OK:
		return made
	var prev: String = "" if old.is_empty() else old[-1].sum
	var entry := {"order": order_id, "product": product, "state": state, "prev": prev}
	entry["sum"] = _sum(entry)
	var file := FileAccess.open(_path, FileAccess.READ_WRITE if FileAccess.file_exists(_path) else FileAccess.WRITE_READ)
	if file == null:
		return FileAccess.get_open_error()
	var text := JSON.stringify(entry) + "\n"
	# Dòng cuối dở dang thì xuống dòng trước, không nối vào nó.
	if file.get_length() > 0:
		file.seek(file.get_length() - 1)
		if file.get_8() != 10:
			text = "\n" + text
	file.seek_end()
	var stored := file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	if not stored or (error != OK and error != ERR_FILE_EOF):
		return ERR_FILE_CANT_WRITE
	var now := entries()
	return OK if not now.is_empty() and now[-1].sum == entry.sum else ERR_FILE_CORRUPT


static func _sum(entry: Dictionary) -> String:
	return JSON.stringify([entry.prev, entry.order, entry.product, entry.state]).sha256_text()


static func _valid(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	for key: String in ["order", "product", "state", "prev", "sum"]:
		if not entry.get(key) is String:
			return false
	return entry.sum == _sum(entry)
