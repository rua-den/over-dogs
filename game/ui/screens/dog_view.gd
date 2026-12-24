extends Control
## Vẽ một con từ sheet Idle hoặc Run, điểm chân ở giữa cạnh dưới. Không bắt chạm.

const SpriteDb := preload("res://ui/sprite_db.gd")
const SLOT_ORDER: Array[String] = ["vest", "paws", "band", "collar"]
const ROWS := {"down": 0, "left": 1, "right": 2, "up": 3}
const LEGACY_VANG_BODY_SHA := "7a289e147e1007d434aa2dc47d52a3daa3d700364d8de8ac89ef6b7c085f2384"
const LEGACY_VANG_ITEMS := ["red-collar","reed-collar","tin-collar","field-vest","cloth-band","blue-band",
	"guard-band","soft-paws","leather-paws","runner-paws"]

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

var _ms: float = 0.0
var _frame: int = -1
var _layers: Array[Texture2D] = []
var _run_layers: Array[Texture2D] = []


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


## Scope deliberate: only exact current 4-way juvenile Vàng Run is approved.
## Match imported author metadata and actual body resources, not the old idle atlas size.
## FileAccess on raw imported image paths does not work in an exported PCK.
static func matches_run_manifest(manifest: Dictionary, source: Dictionary, clip: Dictionary) -> bool:
	if manifest.get("art") != "vang-battle" or manifest.get("scope") != "legacy-4-directions-only" or manifest.get("action") != "run":
		return false
	if clip.is_empty() or not manifest.get("items") is Dictionary:
		return false
	var texture: Texture2D = clip.get("texture")
	if texture == null or texture.resource_path != "res://assets/sprites/vang-battle_run.png" or manifest.get("bodyFile") != texture.resource_path:
		return false
	if manifest.get("frameDefinitions") != "res://assets/sprites/vang-battle_run.json":
		return false
	if source.get("asset", {}).get("sha256", "") != LEGACY_VANG_BODY_SHA or manifest.get("bodySHA256", "") != LEGACY_VANG_BODY_SHA:
		return false
	if manifest.get("directions", []) != ["down", "left", "right", "up"] or clip.get("rows") != manifest.directions or source.get("directions") != manifest.directions:
		return false
	if int(manifest.get("cell", 0)) != 128 or int(source.get("cellPx", 0)) != 128 or clip.get("cell") != 128:
		return false
	if int(source.get("framesPerDirection", 0)) != 4 or clip.get("ms", []).size() != 4 or texture.get_size() != Vector2(512, 512):
		return false
	var pivot: Array = manifest.get("pivot", [])
	var origin: Array = manifest.get("origin", [])
	if pivot.size() != 2 or origin.size() != 2:
		return false
	if Vector2(pivot[0], pivot[1]) != Vector2(64, 119) or clip.get("pivot") != Vector2(64, 119) or Vector2(origin[0], origin[1]) != Vector2.ZERO:
		return false
	var registered: Array = manifest.get("frames", [])
	if registered.size() != 16 or registered != source.get("frames", []):
		return false
	var durations := [90, 95, 80, 95]
	for row: int in 4:
		for col: int in 4:
			var frame: Dictionary = registered[row*4+col]
			var rect: Array = frame.get("rect", [])
			var frame_pivot: Array = frame.get("pivot", [])
			if rect.size() != 4 or frame_pivot.size() != 2:
				return false
			if frame.get("direction") != manifest.directions[row] or int(frame.get("index", -1)) != col or Rect2(rect[0], rect[1], rect[2], rect[3]) != Rect2(col*128,row*128,128,128):
				return false
			if float(frame.get("ms", 0)) != float(durations[col]) or float(clip.ms[col]) != float(durations[col]) or Vector2(frame_pivot[0],frame_pivot[1]) != Vector2(64,119):
				return false
	return true


func _load_run_layers() -> void:
	if art != "vang-battle":
		return
	var directory := "res://assets/gear/vang-battle/run/"
	if not ResourceLoader.exists(directory + "manifest.json"):
		return
	var metadata := load(directory + "manifest.json") as JSON
	var source := load("res://assets/sprites/vang-battle_run.json") as JSON
	var clip: Dictionary = SpriteDb.get_art(art).get("run", {})
	if metadata == null or source == null or not metadata.data is Dictionary or not source.data is Dictionary:
		return
	var manifest: Dictionary = metadata.data
	if not matches_run_manifest(manifest, source.data, clip):
		return
	for slot: String in SLOT_ORDER:
		if not gear.has(slot):
			continue
		var item: String = gear[slot].item
		if item not in LEGACY_VANG_ITEMS:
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
	var total := 0.0
	for part: Variant in clip.ms:
		total += float(part)
	var at := fmod(_ms, maxf(total, 1.0))
	var index := 0
	for part: Variant in clip.ms:
		if at < float(part):
			break
		at -= float(part)
		index += 1
	return (index + frame_offset) % clip.ms.size()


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
	draw_texture_rect_region(plan.body, plan.target, plan.region)
	for layer: Texture2D in plan.layers:
		draw_texture_rect_region(layer, plan.target, plan.region)
