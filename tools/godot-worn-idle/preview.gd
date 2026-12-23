extends Control

const Actor = preload("res://wardrobe.gd")
const LABELS := {"vest": "Áo", "paws": "Giày", "band": "Băng chân", "collar": "Vòng cổ"}
const NAMES := {
	"field-vest":"Áo dã ngoại",
	"soft-paws":"Giày mềm", "leather-paws":"Giày da", "runner-paws":"Giày chạy",
	"cloth-band":"Băng vải", "blue-band":"Băng xanh", "guard-band":"Băng bảo hộ",
	"red-collar":"Vòng cổ đỏ", "reed-collar":"Vòng cổ sậy", "tin-collar":"Vòng cổ thiếc"
}
var actor := Actor.new()
var selected: Dictionary = {}
var summary := Label.new()


func _ready() -> void:
	var margin := MarginContainer.new()
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 27)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 13)
	margin.add_child(column)
	heading(column, "OVER DOGS  /  XÓM NHỎ", 13, Color("#9fc4b0"))
	heading(column, "Thử trang bị cho Vàng", 29, Color("#f6e9bf"))
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 20)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(split)

	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(385, 336)
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tile := StyleBoxFlat.new()
	tile.bg_color = Color("#253a34")
	tile.border_color = Color("#48665a")
	tile.set_border_width_all(2)
	tile.set_corner_radius_all(19)
	plate.add_theme_stylebox_override("panel", tile)
	split.add_child(plate)
	var stand := CenterContainer.new()
	plate.add_child(stand)
	var model := Control.new()
	model.custom_minimum_size = Vector2(276, 278)
	stand.add_child(model)
	model.add_child(actor)
	actor.scale = Vector2.ONE * 2.0
	actor.position = Vector2(138, 253)
	var bench := VBoxContainer.new()
	bench.custom_minimum_size.x = 210
	bench.add_theme_constant_override("separation", 7)
	split.add_child(bench)
	var row := HBoxContainer.new()
	bench.add_child(row)
	var directions := OptionButton.new()
	directions.name = "Facing"
	directions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name: String in ["Chính diện", "Trái", "Phải", "Sau lưng"]:
		directions.add_item(name)
	row.add_child(directions)
	directions.item_selected.connect(func(i: int) -> void: actor.set_facing(actor.manifest.directions[i]))
	var play := CheckButton.new()
	play.name = "PlayIdle"
	play.text = "Chạy Idle"
	play.button_pressed = true
	row.add_child(play)
	play.toggled.connect(actor.set_playing)
	var step := Button.new()
	step.name = "StepPose"
	step.text = "Bước đúng 1 khung"
	bench.add_child(step)
	step.pressed.connect(func() -> void:
		play.set_pressed_no_signal(false)
		actor.step_pose())
	for slot: String in actor.manifest.paintOrder:
		heading(bench, LABELS[slot], 14, Color("#bbd7be"))
		var picker := OptionButton.new()
		picker.name = "Gear_" + slot
		picker.add_item("Không đeo")
		var ids: Array = actor.manifest.slots[slot]
		for id: String in ids:
			picker.add_item(NAMES[id])
		bench.add_child(picker)
		picker.select(1)
		selected[slot] = ids[0]
		picker.item_selected.connect(func(i: int) -> void:
			selected[slot] = "" if i == 0 else ids[i - 1]
			update_outfit())
	var footer := VBoxContainer.new()
	column.add_child(footer)
	footer.add_child(summary)
	summary.modulate = Color("#d8edca")
	heading(footer, "Chỉ Vàng con • Idle 4 hướng • Không phải bản game Godot", 14, Color("#a8bcb2"))
	actor.base_sprite.frame_changed.connect(update_summary)
	update_outfit()
	actor.set_playing(true)


func heading(parent: Container, value: String, size: int, tint: Color) -> void:
	var label := Label.new()
	label.text = value
	label.modulate = tint
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)


func update_outfit() -> void:
	actor.equip(selected.values())
	update_summary()


func update_summary() -> void:
	summary.text = "Khung %d/%d   ·   %d lớp trang bị" % [
		actor.base_sprite.frame + 1, actor.manifest.frames, actor.visible_item_ids().size()]
