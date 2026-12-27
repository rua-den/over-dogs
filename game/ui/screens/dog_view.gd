extends Control
## Vẽ một con từ sheet Idle hoặc Run, điểm chân ở giữa cạnh dưới. Không bắt chạm.

const SpriteDb := preload("res://ui/sprite_db.gd")
const SLOT_ORDER: Array[String] = ["vest", "paws", "band", "collar"]
const ROWS := {"down": 0, "left": 1, "right": 2, "up": 3}
const LEGACY_VANG_BODY_SHA := "7a289e147e1007d434aa2dc47d52a3daa3d700364d8de8ac89ef6b7c085f2384"
const LEGACY_GOLDEN_BODY_SHA := "817b32fae2bf30ff210c697fc8a6bb49f73cc0727b9cf89aa21b6f3fb259c3d2"
# Three archived atlases prove byte-identical against the shipped native body.
const LEGACY_RECOVERED := {
	"border-collie": {"sha": "fcf2b1a693dba3399c2fc3909f1b6902cf8a60d3c8625e8c820e4722cee550c2", "pivot": 115,
		"bank": "collie", "manifest_sha": "0bc3ad8a9a9e8c7c28afa16d21a2e98384baaeabe08d6634f4f2084e0cbd634b"},
	"dachshund": {"sha": "aa662fffd260510a08066ba47c64310fe4267dc16cf550f49c9192c7f75057c2", "pivot": 113,
		"bank": "dachshund", "manifest_sha": "f9242ebf616cbbc7cf70ef39b5bc21d63816f2d0b3a928283f0523ad7c9c3308"},
	"pug": {"sha": "9ef14984cd24ec290f7f62dcd412aa9df63ad476851cd13d23a524f060f6c480", "pivot": 113,
		"bank": "pug", "manifest_sha": "2dfbb1c8a6db4b0aa945e8cf811323a62c905fd74214aabb6b5a255fe28df780"},
}
# Separate, explicitly approved source-fit pilot; never treats Milo Classic as v002.
const MILO_V002_BODY_SHA := "22defb5a60603b496adc946fc3161bd1c66e47969f82485ac91534f8ba6ba47d"
const MILO_V002_LAYER_SHA := "58f6d1622253aa80e2f620fa9d059a659e78faa93833b9f19c4d0b4ba475c680"
const MILO_V002_FIT_SHA := "fbcc13565693ec28e6b04e0803ea828aa7cfba781288fc4b2ba5d512e93d40ea"
const MILO_V002_FIT_PATH := "art/source/equipment-v2/milo-v002-run-red-collar/fit-v1/manifest.json"
const LEGACY_RUN_ITEMS := ["red-collar","reed-collar","tin-collar","field-vest","cloth-band","blue-band",
	"guard-band","soft-paws","leather-paws","runner-paws"]

## Retain only the small matching clip; do not reparse the entire roster on every Bag click.
static var _webp_sources: Dictionary = {}

var art: String = ""
## {slot: {item, tier}}; mỗi động tác chỉ dùng lớp đã được khớp riêng.
var gear: Dictionary = {}
var facing: String = "right"
var running: bool = false:
	set(value):
		if running != value:
			running = value
			queue_redraw()
var animate: bool = true
var frame_offset: int = 0

var _dress_time := 1.0
var _ms: float = 0.0
var _frame: int = -1
var _layers: Array[Texture2D] = []
var _run_layers: Array[Texture2D] = []


# D1/D2: the same yard behind the roster and the full-size dog. Keep the
# backdrop dark so labels stay readable above bright roof and stone tiles.
static func yard_backdrop(parent: Control) -> void:
	var picture := TextureRect.new()
	picture.texture = preload("res://assets/bg/san-nha.png")
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.modulate = Color(0.31, 0.36, 0.32, 0.82)
	parent.add_child(picture)


static func make(art_id: String, side: float, worn: Dictionary = {}, face: String = "right") -> Control:
	var view: Control = load("res://ui/screens/dog_view.gd").new()
	view.custom_minimum_size = Vector2(side, side)
	view.size = Vector2(side, side)
	view.facing = face
	view.setup(art_id, worn)
	return view


static func gear_layer_path(art_id: String, item_id: String) -> String:
	return "res://assets/gear/%s/%s.png" % [art_id, item_id]


static func has_item_art(art_id: String, item_id: String) -> bool:
	# Mỗi bản vẽ khớp riêng một cún/món; không dùng vòng đỏ làm đại diện.
	return ResourceLoader.exists(gear_layer_path(art_id, item_id))


func setup(art_id: String, worn: Dictionary = {}) -> void:
	# Body and registered wear layers share the same pixel sampling/pivot.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art = art_id
	gear = worn
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers.clear()
	_run_layers.clear()
	for slot: String in SLOT_ORDER:
		if not gear.has(slot):
			continue
		var item: String = gear[slot].item
		if has_item_art(art, item):
			_layers.append(load(gear_layer_path(art, item)))
	if not gear.is_empty():
		_load_run_layers()
	queue_redraw()


## Only body/layer registrations verified for these original 4×4 atlases.
## Native clock and pivot come from SpriteDb, not from the archival HTML gallery.
## Source hashes are checked in the import tests; use shipped metadata (not raw
## texture FileAccess) for the same fail-closed contract in an exported PCK.
static func matches_run_manifest(manifest: Dictionary, source: Dictionary, clip: Dictionary) -> bool:
	var art_value: Variant = manifest.get("art", "")
	if not art_value is String:
		return false
	var art_id: String = art_value
	if art_id == "milo":
		return _matches_milo_run_manifest(manifest, source, clip)
	var golden := art_id == "golden-retriever"
	var recovered: Dictionary = LEGACY_RECOVERED.get(art_id, {})
	var webp := golden or not recovered.is_empty()
	if (not webp and art_id != "vang-battle") or manifest.get("scope") != "legacy-4-directions-only" or manifest.get("action") != "run":
		return false
	if clip.is_empty() or not manifest.get("items") is Dictionary:
		return false
	var hash_id: String = recovered.get("sha", LEGACY_GOLDEN_BODY_SHA if golden else LEGACY_VANG_BODY_SHA)
	var expected_texture := "res://assets/sprites/%s_run.webp" % art_id if webp else "res://assets/sprites/vang-battle_run.png"
	var texture: Texture2D = clip.get("texture")
	if texture == null or texture.resource_path != expected_texture or manifest.get("bodyFile") != expected_texture:
		return false
	if source.get("asset", {}).get("sha256", "") != hash_id or manifest.get("bodySHA256", "") != hash_id:
		return false
	if webp:
		if source.get("id") != "yard-run" or source.get("action") != "run" or source.get("asset", {}).get("file") != "../run/%s.webp" % art_id:
			return false
	elif manifest.get("frameDefinitions") != "res://assets/sprites/vang-battle_run.json":
		return false
	if not recovered.is_empty():
		var original_manifest := "prototypes/p0a5-04/art/gear-%s-run-v1/manifest.json" % recovered.bank
		if manifest.get("sourceManifest") != original_manifest or manifest.get("sourceManifestSHA256") != recovered.manifest_sha:
			return false
	if manifest.get("directions", []) != ["down", "left", "right", "up"] or clip.get("rows") != manifest.directions or source.get("directions") != manifest.directions:
		return false
	if int(manifest.get("cell", 0)) != 128 or int(source.get("cellPx", 0)) != 128 or clip.get("cell") != 128:
		return false
	if int(source.get("framesPerDirection", 0)) != 4 or clip.get("ms", []).size() != 4 or texture.get_size() != Vector2(512, 512):
		return false
	var pivot: Array = manifest.get("pivot", [])
	var expected_pivot := Vector2(64, int(recovered.get("pivot", 114 if golden else 119)))
	var origin: Array = manifest.get("origin", [])
	if pivot.size() != 2 or origin.size() != 2:
		return false
	if Vector2(pivot[0], pivot[1]) != expected_pivot or clip.get("pivot") != expected_pivot or Vector2(origin[0], origin[1]) != Vector2.ZERO:
		return false
	var registered: Array = manifest.get("frames", [])
	var original: Array = source.get("frames", [])
	if registered.size() != 16 or original.size() != 16 or (not webp and registered != original):
		return false
	var durations := [95,95,95,95] if webp else [90,95,80,95]
	for row: int in 4:
		for col: int in 4:
			var f: int = row*4+col
			if not registered[f] is Dictionary or not original[f] is Dictionary:
				return false
			var frame: Dictionary = registered[f]
			var rect: Array = frame.get("rect", [])
			var frame_pivot: Array = frame.get("pivot", [])
			if rect.size() != 4 or frame_pivot.size() != 2:
				return false
			if frame.get("direction") != manifest.directions[row] or int(frame.get("index", -1)) != col or Rect2(rect[0],rect[1],rect[2],rect[3]) != Rect2(col*128,row*128,128,128):
				return false
			# Legacy WebP archival data has different timing and no per-frame pivot;
			# it identifies the original image cell, not the native playback settings.
			if webp and (original[f].get("rect") != rect or original[f].get("direction") != manifest.directions[row] or original[f].get("index") != col):
				return false
			if float(frame.get("ms", 0)) != float(durations[col]) or float(clip.ms[col]) != float(durations[col]) or Vector2(frame_pivot[0],frame_pivot[1]) != expected_pivot:
				return false
	return true


## JSON imports represent whole numbers as floats. Compare recursively only
## numeric values across those two types; never coerce strings or malformed shapes.
static func _milo_equal(actual: Variant, expected: Variant) -> bool:
	var t := typeof(actual)
	var e := typeof(expected)
	if t in [TYPE_INT, TYPE_FLOAT] and e in [TYPE_INT, TYPE_FLOAT]:
		return float(actual) == float(expected)
	if t != e:
		return false
	if actual is Array:
		if actual.size() != expected.size():
			return false
		for i: int in actual.size():
			if not _milo_equal(actual[i], expected[i]):
				return false
		return true
	if actual is Dictionary:
		if actual.size() != expected.size():
			return false
		for key: Variant in expected:
			if not actual.has(key) or not _milo_equal(actual[key], expected[key]):
				return false
		return true
	return actual == expected


## Milo v002 has a different 256px native cell and 400ms gait. Admit only
## the exact one-item fit approved against its real shipped 16-frame atlas.
static func _matches_milo_run_manifest(manifest: Dictionary, source: Dictionary, clip: Dictionary) -> bool:
	var item := {"slot":"collar", "file":"red-collar.png", "sha256":MILO_V002_LAYER_SHA}
	var expected_path := "res://assets/sprites/milo_run.png"
	var directions := ["down","left","right","up"]
	var manifest_fields := {"schema":1, "art":"milo", "action":"run", "scope":"milo-v002-red-collar-only",
		"items":{"red-collar":item}, "sourceManifest":MILO_V002_FIT_PATH, "sourceManifestSHA256":MILO_V002_FIT_SHA,
		"bodyFile":expected_path, "bodySHA256":MILO_V002_BODY_SHA, "frameDefinitions":"res://assets/sprites/roster-manifest.json",
		"sourceClip":"milo-run", "directions":directions, "cell":256, "pivot":[128,238], "origin":[0,0], "facingScale":{"down":0.82}}
	for key: String in manifest_fields:
		if not _milo_equal(manifest.get(key), manifest_fields[key]):
			return false
	var source_fields := {"id":"milo-run", "action":"run", "scope":"milo-v002", "loop":true,
		"directions":directions, "cellPx":256, "framesPerDirection":4}
	for key: String in source_fields:
		if not _milo_equal(source.get(key), source_fields[key]):
			return false
	var asset: Variant = source.get("asset")
	if not asset is Dictionary:
		return false
	var asset_fields := {"sha256":MILO_V002_BODY_SHA, "file":"atlas/milo/run.png", "size":[1024,1024], "bytes":793830}
	for key: String in asset_fields:
		if not _milo_equal(asset.get(key), asset_fields[key]):
			return false
	var origin: Variant = asset.get("source")
	if not _milo_equal(origin, {"path":"assets/milo/v002/run.png", "gitBlob":"85eec06bb70a795face96f1095e26865925427d4", "commit":"9c5671c51994b79ee4f465a27f39a81467d01612"}):
		return false
	var body: Variant = clip.get("texture")
	if not body is Texture2D or body.resource_path != expected_path or body.get_size() != Vector2(1024,1024):
		return false
	var clip_fields := {"rows":directions, "cell":256, "pivot":Vector2(128,238), "ms":[100,100,100,100], "facing_ms":{}}
	for key: String in clip_fields:
		if not _milo_equal(clip.get(key), clip_fields[key]):
			return false
	var registered: Variant = manifest.get("frames")
	var canonical: Variant = source.get("frames")
	if not registered is Array or not canonical is Array or registered.size() != 16 or canonical.size() != 16 or not _milo_equal(registered, canonical):
		return false
	for row: int in 4:
		for col: int in 4:
			var frame: Variant = registered[row*4+col]
			if not frame is Dictionary:
				return false
			var frame_fields := {"direction":directions[row], "index":col, "rect":[col*256,row*256,256,256], "pivot":[128,238], "ms":100}
			for key: String in frame_fields:
				if not _milo_equal(frame.get(key), frame_fields[key]):
					return false
	return true


static func _run_source(art_id: String) -> Dictionary:
	if art_id == "vang-battle":
		var source := load("res://assets/sprites/vang-battle_run.json") as JSON
		if source != null and source.data is Dictionary:
			return source.data
	elif art_id == "milo":
		if _webp_sources.has(art_id):
			return _webp_sources[art_id]
		var roster := load("res://assets/sprites/roster-manifest.json") as JSON
		if roster != null and roster.data is Dictionary:
			for dog: Dictionary in roster.data.get("roster", []):
				if dog.get("id") == art_id:
					for clip: Dictionary in dog.get("clips", []):
						if clip.get("id") == "milo-run":
							_webp_sources[art_id] = clip
							return clip
	elif art_id == "golden-retriever" or LEGACY_RECOVERED.has(art_id):
		if _webp_sources.has(art_id):
			return _webp_sources[art_id]
		var roster := load("res://assets/sprites/roster-manifest.json") as JSON
		if roster != null and roster.data is Dictionary:
			for dog: Dictionary in roster.data.get("roster", []):
				if dog.get("id") == art_id:
					for clip: Dictionary in dog.get("clips", []):
						if clip.get("id") == "yard-run":
							_webp_sources[art_id] = clip
							return clip
	return {}


func _load_run_layers() -> void:
	if art not in ["vang-battle", "golden-retriever", "milo"] and not LEGACY_RECOVERED.has(art):
		return
	var directory := "res://assets/gear/%s/run/" % art
	if not ResourceLoader.exists(directory + "manifest.json"):
		return
	var metadata := load(directory + "manifest.json") as JSON
	var sheets: Dictionary = SpriteDb.get_art(art)
	var clip: Dictionary = sheets.get("run", {})
	if art == "milo" and sheets.get("down_scale") != 0.82:
		return
	if metadata == null or not metadata.data is Dictionary:
		return
	var manifest: Dictionary = metadata.data
	if manifest.get("art") != art or not matches_run_manifest(manifest, _run_source(art), clip):
		return
	for slot: String in SLOT_ORDER:
		if not gear.has(slot):
			continue
		var item: String = gear[slot].item
		if art == "milo":
			if slot != "collar" or item != "red-collar":
				continue
		elif item not in LEGACY_RUN_ITEMS:
			continue
		var entry: Dictionary = manifest.items.get(item, {})
		if entry.get("slot") != slot or entry.get("file") != item + ".png":
			continue
		var path := directory + item + ".png"
		if ResourceLoader.exists(path):
			var layer := load(path) as Texture2D
			if layer != null and layer.get_size() == clip.texture.get_size():
				_run_layers.append(layer)


func layer_count() -> int:
	return _layers.size()


func _process(delta: float) -> void:
	if not animate:
		return
	_ms += delta * 1000.0
	var clip := _clip()
	if clip.is_empty():
		return
	var frame := _frame_at(clip)
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _clip() -> Dictionary:
	var sheets: Dictionary = SpriteDb.get_art(art)
	if sheets.is_empty():
		return {}
	return sheets.run if running and sheets.has("run") else sheets.idle


func _frame_at(clip: Dictionary) -> int:
	var times: Array = clip.get("facing_ms", {}).get(facing,clip.ms) if art == "dalmatian" and not running else clip.ms
	var total := 0.0
	for part: Variant in times:
		total += float(part)
	var at := fmod(_ms, maxf(total, 1.0))
	var index := 0
	for part: Variant in times:
		if at < float(part):
			break
		at -= float(part)
		index += 1
	return (index + frame_offset) % times.size()


func _draw_plan() -> Dictionary:
	var clip := _clip()
	if clip.is_empty():
		return {}
	var cell: int = clip.cell
	var row: int = clip.rows.find(facing)
	var column := _frame_at(clip)
	var region := Rect2(column * cell, maxi(row, 0) * cell, cell, cell)
	var scale_by := size.x / cell
	if facing == "down":
		scale_by *= float(SpriteDb.get_art(art).get("down_scale", 1.0))
	var pivot: Vector2 = clip.pivot
	var target := Rect2(Vector2(size.x / 2.0, size.y * 0.96) - pivot * scale_by, Vector2(cell, cell) * scale_by)
	# Running with no native Run falls back to the actual Idle pose and its own layers.
	var uses_run: bool = running and SpriteDb.get_art(art).has("run")
	return {"body": clip.texture, "target": target, "region": region,
		"layers": _run_layers if uses_run else _layers}


func _draw() -> void:
	var plan := _draw_plan()
	if plan.is_empty():
		return
	if _dress_time < 1.0:
		var hop := maxf(0.0, sin(PI * _dress_time / 0.78))
		plan.target = Rect2(plan.target.position - Vector2.DOWN * roundf(hop * size.x * 0.08), plan.target.size)
	draw_texture_rect_region(plan.body, plan.target, plan.region)
	for layer: Texture2D in plan.layers:
		draw_texture_rect_region(layer, plan.target, plan.region)
	if _dress_time < 1.0:
		_glints(_dress_time)


# Native clothing stays attached to the body throughout the hop.
func celebrate() -> void:
	var tween := create_tween()
	tween.tween_method(_dress_frame, 0.0, 1.0, 0.52)


func _dress_frame(t: float) -> void:
	_dress_time = t
	queue_redraw()


func _glints(t: float) -> void:
	for i: int in 6:
		var angle := -PI * (0.08 + 0.84 * i / 5.0)
		var point := size * Vector2(0.5, 0.60) + Vector2.from_angle(angle) * size.x * (0.25 + 0.24 * t)
		var radius := sin(PI * t) * (4.0 + i % 3)
		var dx := Vector2.RIGHT * radius
		var dy := Vector2.DOWN * radius
		var tint := Color("#ffe57f") if i % 2 else Color("#fff7dc")
		draw_line(point - dx, point + dx, tint, 2.0)
		draw_line(point - dy, point + dy, tint, 2.0)
