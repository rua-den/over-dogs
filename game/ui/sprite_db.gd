extends RefCounted
## Đọc khung, thứ tự hướng và điểm neo từ catalog đã chép, không tự đoán.

const DIR := "res://assets/sprites/"
## Tên art trong dữ liệu sim có thể là tên ngắn, giống bản web.
const ALIASES := {
	"vang": "vang-battle", "collie": "border-collie", "golden": "golden-retriever",
}
## Run có pivot trong JSON riêng (run-v2).
const RUN_V2: Array[String] = [
	"vang-battle", "samoyed", "phu-quoc", "poodle", "siberian-husky", "pembroke-corgi", "beagle", "dalmatian",
]
## Run cũ chưa đo pivot trong catalogue: đáy alpha đo trên tệp, neo giữa khung 128.
const RUN_OLD := {"border-collie": 115, "golden-retriever": 114, "dachshund": 113, "pug": 113}
const DIRECTIONS := ["down", "left", "right", "up"]

static var _cache: Dictionary = {}


static func _json(file: String) -> Dictionary:
	var resource: JSON = load(DIR + file) as JSON
	return resource.data


static func is_ready(art: String) -> bool:
	return _cache.has(ALIASES.get(art, art))


## Các tệp mà get_art sẽ đọc, để nạp nền trước. Rỗng nếu đã có trong bộ nhớ.
static func files(art: String) -> Array[String]:
	var id: String = ALIASES.get(art, art)
	var out: Array[String] = []
	if _cache.has(id):
		return out
	var names: Array[String] = ["idle-catalog.json", id + "_idle.png"]
	if id in RUN_V2:
		names.append_array([id + "_run.json", id + "_run.png"])
	elif RUN_OLD.has(id):
		names.append(id + "_run.webp")
	elif id == "milo":
		names.append_array(["roster-manifest.json", "milo_run.png", "milo_bite.png"])
	for file: String in names:
		if ResourceLoader.exists(DIR + file):
			out.append(DIR + file)
	return out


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
	var idle := {
		"texture": load(DIR + id + "_idle.png"), "cell": int(entry.cell), "rows": catalog.directions,
		"pivot": Vector2(entry.pivot[0], entry.pivot[1]), "ms": entry.ms,
		"facing_ms": entry.get("facingMs", {}),
	}
	var out := {"idle": idle, "down_scale": float(entry.get("facingScale", {}).get("down", 1.0))}
	if id in RUN_V2:
		out["run"] = _run_v2(id)
	elif RUN_OLD.has(id):
		out["run"] = {
			"texture": load(DIR + id + "_run.webp"), "cell": 128, "rows": DIRECTIONS,
			"pivot": Vector2(64, RUN_OLD[id]), "ms": [95, 95, 95, 95], "facing_ms": {},
		}
	elif id == "milo":
		out["run"] = _milo_clip("milo-run", "milo_run.png")
		out["bite"] = _milo_clip("milo-bite", "milo_bite.png")
	_cache[id] = out
	return out


static func _run_v2(id: String) -> Dictionary:
	var data := _json(id + "_run.json")
	var frames: Array = data.frames
	var ms: Array = []
	for i: int in int(data.framesPerDirection):
		ms.append(frames[i].ms)
	return {
		"texture": load(DIR + id + "_run.png"), "cell": int(data.cellPx), "rows": data.directions,
		"pivot": Vector2(frames[0].pivot[0], frames[0].pivot[1]), "ms": ms, "facing_ms": {},
	}


static func _milo_clip(clip_id: String, file: String) -> Dictionary:
	for dog: Dictionary in _json("roster-manifest.json").roster:
		for clip: Dictionary in dog.clips:
			if clip.id != clip_id:
				continue
			var ms: Array = []
			for i: int in int(clip.framesPerDirection):
				ms.append(clip.frames[i].ms)
			var pivot: Array = clip.frames[0].pivot
			return {
				"texture": load(DIR + file), "cell": int(clip.cellPx), "rows": clip.directions,
				"pivot": Vector2(pivot[0], pivot[1]), "ms": ms, "facing_ms": {},
			}
	return {}
