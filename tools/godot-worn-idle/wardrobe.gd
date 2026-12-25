extends Node2D
## The base AnimatedSprite2D owns all frame timing. Child layers never run independent clocks.
## Only use this actor for the exact signed juvenile Vàng Idle. Caller owns game state.
var manifest: Dictionary = {}
var base_sprite := AnimatedSprite2D.new()
var layers: Dictionary = {}
var banks: Dictionary = {}
var chosen: Array[String] = []
var accepts_context := true
var facing := "down"


func _ready() -> void:
	var file := FileAccess.get_file_as_string("res://native-wardrobe.json")
	manifest = JSON.parse_string(file)
	var pivot := -Vector2(float(manifest.pivot[0]), float(manifest.pivot[1]))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_sprite.name = "BaseClock"
	base_sprite.centered = false
	base_sprite.offset = pivot
	base_sprite.sprite_frames = load("res://frames/base.tres") as SpriteFrames
	add_child(base_sprite)
	for slot: String in manifest.paintOrder:
		var config := Sprite2D.new()
		config.name = slot
		config.z_index = layers.size() + 1
		config.centered = false
		config.offset = pivot
		config.hide()
		base_sprite.add_child(config)
		layers[slot] = config
		for id: String in manifest.slots[slot]:
			var path := "res://frames/%s.tres" % id
			if ResourceLoader.exists(path):
				banks[id] = load(path) as SpriteFrames
	base_sprite.frame_changed.connect(_sync_layers)
	base_sprite.animation_changed.connect(_sync_layers)
	set_facing("down")
	_sync_layers()


func set_context(canonical_identity: String, action: String, is_foe := false) -> void:
	accepts_context = (canonical_identity == manifest.identity and action == manifest.action and not is_foe)
	base_sprite.visible = accepts_context
	if not accepts_context:
		base_sprite.pause()
	_sync_layers()


func equip(item_ids: Array) -> void:
	chosen.clear()
	for candidate: Variant in item_ids:
		if candidate is String:
			chosen.append(candidate)
	_sync_layers()


func set_facing(direction: String) -> void:
	if direction not in manifest.directions:
		return
	var playing := base_sprite.is_playing()
	facing = direction
	base_sprite.scale = Vector2.ONE * float(manifest.facingScale[facing])
	base_sprite.animation = StringName("idle_" + facing)
	base_sprite.set_frame_and_progress(0, 0.0)
	if playing and accepts_context:
		base_sprite.play()
	_sync_layers()


func set_playing(on: bool) -> void:
	if on and accepts_context:
		base_sprite.play()
	else:
		base_sprite.pause()


func step_pose() -> void:
	if not accepts_context:
		return
	set_playing(false)
	var next := (base_sprite.frame + 1) % int(manifest.frames)
	base_sprite.set_frame_and_progress(next, 0.0)


func visible_item_ids() -> Array[String]:
	var ids: Array[String] = []
	for slot: String in manifest.paintOrder:
		var layer: Sprite2D = layers[slot]
		if layer.visible:
			ids.append(String(layer.get_meta("item_id")))
	return ids


func _sync_layers() -> void:
	for slot: String in manifest.paintOrder:
		var layer: Sprite2D = layers[slot]
		var bank: SpriteFrames = null
		var chosen_id := ""
		if accepts_context:
			for item: String in manifest.slots[slot]:
				if item in chosen:
					bank = banks.get(item)
					chosen_id = item
					break
		var tex: Texture2D = null
		if bank and bank.has_animation(base_sprite.animation) and bank.get_frame_count(base_sprite.animation) > base_sprite.frame:
			tex = bank.get_frame_texture(base_sprite.animation, base_sprite.frame)
		layer.texture = tex
		layer.visible = tex != null
		layer.set_meta("item_id", chosen_id if tex else "")
