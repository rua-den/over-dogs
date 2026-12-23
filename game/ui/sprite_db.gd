extends RefCounted
## Đọc khung, thứ tự hướng và điểm neo từ catalog đã chép, không tự đoán.

const DIR := "res://assets/sprites/"
## Tên art trong dữ liệu sim có thể là tên ngắn, giống bản web.
const ALIASES := {
	"vang": "vang-battle", "collie": "border-collie", "golden": "golden-retriever",
}

static var _cache: Dictionary = {}


static func _json(file: String) -> Dictionary:
	var resource: JSON = load(DIR + file) as JSON
	return resource.data


## Trả {idle, run?, bite?, down_scale}. Mỗi clip: {texture, cell, pivot, rows, ms}.
static func get_art(art: String) -> Dictionary:
	var id: String = ALIASES.get(art, art)
	if _cache.has(id):
		return _cache[id]
	var catalog := _json("idle-catalog.json")
	var entry: Dictionary = catalog.clips.get(id, catalog.foes.get(id, {}))
	if entry.is_empty() or not ResourceLoader.exists(DIR + id + "_idle.png"):
		push_warning("Thiếu hình cho art: " + art)
		_cache[id] = {}
		return {}
	var rows: Array = catalog.directions
	var idle := {
		"texture": load(DIR + id + "_idle.png"), "cell": int(entry.cell), "rows": rows,
		"pivot": Vector2(entry.pivot[0], entry.pivot[1]), "ms": entry.ms,
		"facing_ms": entry.get("facingMs", {}),
	}
	var out := {"idle": idle, "down_scale": float(entry.get("facingScale", {}).get("down", 1.0))}
	if id == "vang-battle":
		out["run"] = _vang_run()
	elif id == "milo":
		out["run"] = _milo_clip("milo-run", "milo_run.png")
		out["bite"] = _milo_clip("milo-bite", "milo_bite.png")
	_cache[id] = out
	return out


static func _vang_run() -> Dictionary:
	var data := _json("vang-battle_run.json")
	var frames: Array = data.frames
	var count := int(data.framesPerDirection)
	var ms: Array = []
	for i: int in count:
		ms.append(frames[i].ms)
	return {
		"texture": load(DIR + "vang-battle_run.png"), "cell": int(data.cellPx), "rows": data.directions,
		"pivot": Vector2(frames[0].pivot[0], frames[0].pivot[1]), "ms": ms, "facing_ms": {},
	}


static func _milo_clip(clip_id: String, file: String) -> Dictionary:
	for dog: Dictionary in _json("roster-manifest.json").roster:
		for clip: Dictionary in dog.clips:
			if clip.id != clip_id:
				continue
			var count := int(clip.framesPerDirection)
			var ms: Array = []
			for i: int in count:
				ms.append(clip.frames[i].ms)
			var pivot: Array = clip.frames[0].pivot
			return {
				"texture": load(DIR + file), "cell": int(clip.cellPx), "rows": clip.directions,
				"pivot": Vector2(pivot[0], pivot[1]), "ms": ms, "facing_ms": {},
			}
	return {}
