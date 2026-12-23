extends Control

const FACINGS = ["down", "left", "right", "up"]
var roster: Array
var sprites: Array[AnimatedSprite2D] = []

func _ready() -> void:
	roster = JSON.parse_string(FileAccess.get_file_as_string("res://overdogs_dogs/roster.json"))
	var skin := load("res://overdogs_ui/od-ui_v001.tres") as Theme
	theme = skin
	var bg := ColorRect.new()
	bg.color = Color("#183b33")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var layout := VBoxContainer.new()
	layout.position = Vector2(24, 18)
	layout.add_theme_constant_override("separation", 14)
	add_child(layout)
	var heading := Label.new()
	heading.text = "OverDogs · Xem sprite và nút"
	heading.add_theme_font_size_override("font_size", 28)
	layout.add_child(heading)
	var directions := HBoxContainer.new()
	directions.add_theme_constant_override("separation", 8)
	layout.add_child(directions)
	var direction_names = ["Trước", "Trái", "Phải", "Sau"]
	for i in range(4):
		var b := Button.new()
		b.text = direction_names[i]
		b.theme_type_variation = &"ODPrimary"
		b.custom_minimum_size = Vector2(105, 47)
		b.pressed.connect(face.bind(FACINGS[i]))
		directions.add_child(b)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 14)
	layout.add_child(grid)
	for entry in roster:
		var card := Panel.new()
		card.add_theme_stylebox_override("panel", skin.get_stylebox(&"panel", &"ODSlab"))
		card.custom_minimum_size = Vector2(145, 152)
		grid.add_child(card)
		var sprite := AnimatedSprite2D.new()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(0.40, 0.40)
		sprite.position = Vector2(72, 113)
		sprite.offset = Vector2(128 - entry.pivot[0], 128 - entry.pivot[1])
		sprite.sprite_frames = load(entry.atlas.get_base_dir().path_join("sprite_frames.tres"))
		card.add_child(sprite)
		sprites.append(sprite)
		var name_label := Label.new()
		name_label.text = entry.name
		name_label.position = Vector2(0, 122)
		name_label.size.x = 145
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(name_label)
	face("down")

func face(direction: String) -> void:
	for i in range(sprites.size()):
		var entry = roster[i]
		var anim := ("idle_" if int(entry.frames_per_direction) > 1 else "stand_") + direction
		sprites[i].play(anim)
