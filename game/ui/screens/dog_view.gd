extends Control
## Vẽ một con từ sheet Idle hoặc Run, điểm chân ở giữa cạnh dưới. Không bắt chạm.

const SpriteDb := preload("res://ui/sprite_db.gd")
const SLOT_ORDER: Array[String] = ["vest", "paws", "band", "collar"]
const ROWS := {"down": 0, "left": 1, "right": 2, "up": 3}

var art: String = ""
## {slot: {item, tier}}; chỉ hiện ở dáng đứng và cún có lớp đồ khớp.
var gear: Dictionary = {}
var facing: String = "right"
var running: bool = false
var animate: bool = true
var frame_offset: int = 0

var _ms: float = 0.0
var _frame: int = -1
var _layers: Array[Texture2D] = []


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
	for slot: String in SLOT_ORDER:
		if not gear.has(slot):
			continue
		var item: String = gear[slot].item
		if has_item_art(art, item):
			_layers.append(load(gear_layer_path(art, item)))
	queue_redraw()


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


func _draw() -> void:
	var clip := _clip()
	if clip.is_empty():
		return
	var cell: int = clip.cell
	var row: int = clip.rows.find(facing)
	var column := _frame_at(clip)
	var region := Rect2(column * cell, maxi(row, 0) * cell, cell, cell)
	var scale_by := size.x / cell
	if facing == "down":
		scale_by *= float(SpriteDb.get_art(art).get("down_scale", 1.0))
	var pivot: Vector2 = clip.pivot
	var target := Rect2(Vector2(size.x / 2.0, size.y * 0.96) - pivot * scale_by, Vector2(cell, cell) * scale_by)
	draw_texture_rect_region(clip.texture, target, region)
	if not running:
		for layer: Texture2D in _layers:
			draw_texture_rect_region(layer, target, region)
