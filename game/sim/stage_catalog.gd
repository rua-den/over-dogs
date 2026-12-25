class_name StageCatalog
extends RefCounted
## Màn chơi và đội mẫu, đọc từ data/stages.json (sinh bởi tools/export_web_battle.cjs).

const DATA_PATH := "res://data/stages.json"


## Năm chặng chính. Chặng ngoại truyện chỉ lấy qua get_stage().
static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(_load().get("stages", []))
	return out


static func get_stage(id: String) -> Dictionary:
	var data := _load()
	var candidates: Array = data.get("stages", []).duplicate()
	if data.has("side_stage"):
		candidates.append(data["side_stage"])
	for stage: Dictionary in candidates:
		if stage["id"] == id:
			return stage
	push_error("Không tìm thấy stage: " + id)
	return {}


static func demo_squad() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(_load().get("demo_squad", []))
	return out


## Đọc lại mỗi lần gọi, nên người gọi có sửa cũng không ảnh hưởng lần sau.
static func _load() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		push_error("Không đọc được " + DATA_PATH)
		return {}
	return _integers(parsed)


## JSON.parse của Godot trả mọi số thành float.
static func _integers(value: Variant) -> Variant:
	if value is float and value == floorf(value):
		return int(value)
	if value is Dictionary:
		for key: Variant in value:
			value[key] = _integers(value[key])
	elif value is Array:
		for i in value.size():
			value[i] = _integers(value[i])
	return value
