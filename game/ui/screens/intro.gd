extends "res://ui/screens/screen.gd"
## Lần đầu: đặt tên, cho ăn, rồi vào thẳng màn 1 với bạn hàng xóm.

var name_edit: LineEdit
var step: int = 0

var _pup: Control
var _box: VBoxContainer


func build() -> void:
	var yard := TextureRect.new()
	yard.texture = load("res://assets/bg/san-nha.png")
	yard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	yard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	yard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	yard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(yard)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override("separation", 10)
	margin_box(self).add_child(column)
	var logo := UiTheme.label("OverDogs", 44, UiTheme.GOLD, true)
	logo.add_theme_color_override("font_outline_color", UiTheme.BG)
	logo.add_theme_constant_override("outline_size", 10)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	column.add_child(logo)
	_pup = DogView.make("vang-battle", 190, {}, "down")
	_pup.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_pup)
	_box = card(column, UiTheme.GOLD)
	# Thoát giữa chừng thì làm tiếp bước còn dở.
	if player.state.seen.has("fed"):
		_show_rats()
	elif player.state.name != "":
		_show_hungry()
	else:
		_show_name()


func _clear_box() -> void:
	for child: Node in _box.get_children():
		_box.remove_child(child)
		child.queue_free()


func _show_name() -> void:
	_box.add_child(wrapped("Một cún con đứng trước cổng.", 17, UiTheme.INK, true, true))
	name_edit = LineEdit.new()
	name_edit.text = "Vàng"
	name_edit.max_length = Player.NAME_LIMIT
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size = Vector2(0, BUTTON_H)
	name_edit.add_theme_font_size_override("font_size", 20)
	name_edit.select_all_on_focus = true
	name_edit.text_submitted.connect(func(_text: String) -> void: _named())
	_box.add_child(name_edit)
	primary_button = button("Đón về", _named)
	UiTheme.set_gold(primary_button, true)
	_box.add_child(primary_button)


func _named() -> void:
	if step != 0:
		return
	var text := name_edit.text.strip_edges()
	player.set_dog_name(text if text != "" else "Vàng")
	app.save_now()
	_show_hungry()


func _show_hungry() -> void:
	step = 1
	_clear_box()
	_box.add_child(wrapped("%s đói rồi." % player.dog_name("vang"), 17, UiTheme.INK, true, true))
	primary_button = button("Cho ăn", _fed)
	UiTheme.set_gold(primary_button, true)
	_box.add_child(primary_button)


func _fed() -> void:
	app.play("feed")
	player.see("fed")
	app.save_now()
	_show_rats()
	var hop := create_tween()
	hop.tween_property(_pup, "scale", Vector2(1.08, 0.92), 0.12)
	hop.tween_property(_pup, "scale", Vector2.ONE, 0.18)
	_pup.pivot_offset = Vector2(95, 190)


func _show_rats() -> void:
	step = 2
	_clear_box()
	_box.add_child(wrapped("Lũ chuột kéo tới ngõ! Bốn bạn hàng xóm sang giúp %s." % player.dog_name("vang"),
			17, UiTheme.INK, true, true))
	primary_button = button("Ra đuổi chuột", func() -> void: app.open_stage(1))
	UiTheme.set_gold(primary_button, true)
	_box.add_child(primary_button)
