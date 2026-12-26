extends "res://ui/screens/screen.gd"
## Lần đầu: đặt tên, cho ăn, rồi vào thẳng màn 1 với bạn hàng xóm.

var name_edit: LineEdit
var step: int = 0
var language_buttons: Dictionary = {}
var prompt_label: Label

var _chosen := "vang"
var _choices: Dictionary = {}
var _pup: Control
var _box: VBoxContainer
var _role_label: Label
var _role_icon: TextureRect
var _scroll: ScrollContainer
var _resize_window: Window
var _primary_unlock_ms: int = 0
var _reveal_after_frame: int = -1

# A second input at the same position must not acknowledge the next step
# before its instruction can be read. Only the newly displayed CTA is gated.
const STEP_GUARD_MS := 220
const MIN_TARGET_PX := 44.0
const SkillArt := preload("res://ui/screens/dog_skill_art.gd")
const STARTER_ROLE_CUE := {
	"do": "Đỡ đòn · Đứng trước bảo vệ bạn.",
	"can": "Cắn · Áp sát quái cùng phía.",
	"sua": "Sủa xa · Đứng sau tuyến trước.",
}


func build() -> void:
	var yard := TextureRect.new()
	yard.texture = load("res://assets/bg/san-nha.png")
	yard.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	yard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	yard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	yard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	yard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(yard)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override("separation", 10)
	# Keep the familiar full-height layout on normal phones. On a short
	# viewport the very same controls grow to physical touch size and scroll,
	# rather than forcing their minimum size outside the clipped host.
	_scroll = ScrollContainer.new()
	_scroll.name = "IntroScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	margin_box(self).add_child(_scroll)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(column)
	var logo := UiTheme.label("OverDogs", 44, UiTheme.GOLD, true)
	logo.add_theme_color_override("font_outline_color", UiTheme.BG)
	logo.add_theme_constant_override("outline_size", 10)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	column.add_child(logo)
	_chosen = player.starter_id()
	_pup = DogView.make(GameData.dog(_chosen).art, 144, {}, "down")
	_pup.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_pup)
	# Available even on the very first launch; this preference never edits the save.
	var languages := _flow_row(column, 8)
	for code: String in ["vi", "en"]:
		var choice := button("Tiếng Việt" if code == "vi" else "English", _set_language.bind(code), 56, 52)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		languages.add_child(choice)
		language_buttons[code] = choice
	_refresh_language_buttons()
	_box = card(column, UiTheme.GOLD)
	# Thoát giữa chừng thì làm tiếp bước còn dở.
	if player.state.seen.has("fed"):
		_show_rats()
	elif player.state.name != "":
		_show_hungry()
	else:
		_show_name()
	# The window can change physical size without a corresponding logical
	# stretch size change (e.g. a same-aspect resize).
	resized.connect(_resize_targets)
	_resize_window = get_window()
	if is_instance_valid(_resize_window):
		_resize_window.size_changed.connect(_resize_targets)
	_resize_targets()


func _exit_tree() -> void:
	# Main removes the current screen immediately and frees it at frame end.
	# A same-frame Window resize must never call back into this detached UI.
	if is_instance_valid(_resize_window) and _resize_window.size_changed.is_connected(_resize_targets):
		_resize_window.size_changed.disconnect(_resize_targets)
	_resize_window = null
	if resized.is_connected(_resize_targets):
		resized.disconnect(_resize_targets)


func _flow_row(parent: Control, gap: int) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", gap)
	flow.add_theme_constant_override("v_separation", gap)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(flow)
	return flow


func _resize_targets() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	# Canvas-item scaling is physical/window pixels per logical UI pixel.
	# Round *up* so fractional scaling never yields a <44px hit rectangle.
	var scale_px := get_viewport().get_final_transform().get_scale().abs()
	if minf(scale_px.x, scale_px.y) <= 0.0:
		return
	var needed := (Vector2.ONE * MIN_TARGET_PX / scale_px).ceil()
	for ctrl: Control in find_children("*", "Control", true, false):
		if ctrl is BaseButton or ctrl is LineEdit:
			if not ctrl.has_meta("intro_base_min"):
				ctrl.set_meta("intro_base_min", ctrl.custom_minimum_size)
			var original: Vector2 = ctrl.get_meta("intro_base_min")
			ctrl.custom_minimum_size = original.max(needed)
	# Do not yank the player from the starter picker. The focus/primary is
	# revealed after resize only when editing the name or reading step 2/3.
	if _reveal_after_frame < 0 and (step > 0 or (is_instance_valid(name_edit) and name_edit.has_focus())):
		# Wait for two container layout frames in this node's own processing;
		# navigating away frees the node and safely cancels the pending reveal.
		_reveal_after_frame = Engine.get_process_frames() + 2
		set_process(true)


func _reveal_current() -> void:
	if not is_instance_valid(_scroll):
		return
	var target: Control = name_edit if step == 0 and is_instance_valid(name_edit) and name_edit.has_focus() else (primary_button if step > 0 else null)
	if is_instance_valid(target):
		_scroll.ensure_control_visible(target)


func _lock_new_primary() -> void:
	_primary_unlock_ms = Time.get_ticks_msec() + STEP_GUARD_MS
	primary_button.disabled = true
	set_process(true)


func _process(_delta: float) -> void:
	if _reveal_after_frame >= 0 and Engine.get_process_frames() >= _reveal_after_frame:
		_reveal_after_frame = -1
		_reveal_current()
	if _primary_unlock_ms > 0 and Time.get_ticks_msec() >= _primary_unlock_ms:
		_primary_unlock_ms = 0
		if is_instance_valid(primary_button):
			primary_button.disabled = false
	if _reveal_after_frame < 0 and _primary_unlock_ms == 0:
		set_process(false)


func _clear_box() -> void:
	for child: Node in _box.get_children():
		_box.remove_child(child)
		child.queue_free()


func _show_name() -> void:
	prompt_label = wrapped("1/3 · Chọn cún đầu đàn", 17, UiTheme.INK, true, true)
	_box.add_child(prompt_label)
	var choices := _flow_row(_box, 5)
	for id: String in Player.STARTERS:
		var dog := GameData.dog(id)
		var option := button(dog.name, _select.bind(id), 56, 58)
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option.icon = load("res://assets/portraits/%s.webp" % dog.art)
		option.expand_icon = true
		option.add_theme_constant_override("icon_max_width", 32)
		choices.add_child(option)
		_choices[id] = option
		UiTheme.set_gold(option, id == _chosen)
	# One compact cue for the selected starter; no extra stats or text in each tile.
	var role_row := row(_box, 6)
	role_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_role_icon = TextureRect.new()
	_role_icon.name = "StarterRoleIcon"
	_role_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_role_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_role_icon.custom_minimum_size = Vector2(25, 25)
	_role_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	role_row.add_child(_role_icon)
	_role_label = wrapped("", 13, UiTheme.PRIMARY, true)
	_role_label.name = "StarterRoleCue"
	_role_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_row.add_child(_role_label)
	_refresh_role_cue()
	name_edit = LineEdit.new()
	name_edit.text = GameData.dog(_chosen).name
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


func _select(id: String) -> void:
	if name_edit.text == GameData.dog(_chosen).name:
		name_edit.text = GameData.dog(id).name
	_chosen = id
	for key: String in _choices:
		UiTheme.set_gold(_choices[key], key == id)
	_refresh_role_cue()
	var column := _pup.get_parent()
	var index := _pup.get_index()
	_pup.queue_free()
	_pup = DogView.make(GameData.dog(id).art, 144, {}, "down")
	_pup.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_pup)
	column.move_child(_pup, index)


func _refresh_role_cue() -> void:
	if step != 0 or not is_instance_valid(_role_label):
		return
	var data := GameData.dog(_chosen)
	_role_icon.texture = SkillArt.BY_KIND.get(data.skill.kind)
	_role_label.text = OdLocale.text(STARTER_ROLE_CUE.get(data.role, "Hỗ trợ"))
	for id: String in _choices:
		var role_text := OdLocale.text(Texts.ROLES[GameData.dog(id).role])
		var label := String(GameData.dog(id).name) + " · " + role_text
		_choices[id].accessibility_name = label
		_choices[id].tooltip_text = label


func _named() -> void:
	if step != 0:
		return
	var text := name_edit.text.strip_edges()
	player.adopt(_chosen)
	app.play_log.event("starter", {"id": _chosen})
	player.set_dog_name(text if text != "" else GameData.dog(_chosen).name)
	app.save_now()
	# A submitted LineEdit is no longer the active surface.
	name_edit.release_focus()
	_show_hungry()
	_lock_new_primary()
	_resize_targets()


func _show_hungry() -> void:
	step = 1
	_clear_box()
	prompt_label = wrapped(OdLocale.text("%s đói rồi.", player.dog_name(player.starter_id())), 17, UiTheme.INK, true, true)
	_box.add_child(prompt_label)
	primary_button = button("2/3 · Cho ăn", _fed)
	UiTheme.decorate(primary_button, "rice", 32)
	UiTheme.set_gold(primary_button, true)
	_box.add_child(primary_button)


func _fed() -> void:
	if step != 1:
		return
	app.play("feed")
	player.see("fed")
	app.play_log.event("feed_intro")
	app.save_now()
	_show_rats()
	_lock_new_primary()
	_resize_targets()
	var hop := create_tween()
	hop.tween_property(_pup, "scale", Vector2(1.08, 0.92), 0.12)
	hop.tween_property(_pup, "scale", Vector2.ONE, 0.18)
	_pup.pivot_offset = Vector2(72, 144)


func _show_rats() -> void:
	step = 2
	_clear_box()
	prompt_label = wrapped(OdLocale.text("Lũ chuột kéo tới ngõ! Bốn cún hàng xóm được mượn tạm để giúp %s.", player.dog_name(player.starter_id())), 17, UiTheme.INK, true, true)
	_box.add_child(prompt_label)
	_box.add_child(wrapped(OdLocale.text("Bạn chọn đường và xếp cún. Cún chỉ tự đánh sau khi bạn bấm Bắt đầu."), 15, UiTheme.INK, false, true))
	primary_button = button("3/3 · Học chơi", func() -> void: app.open_lesson_map(false))
	UiTheme.decorate(primary_button, "map")
	UiTheme.set_gold(primary_button, true)
	_box.add_child(primary_button)

func _refresh_language_buttons() -> void:
	for code: String in language_buttons:
		UiTheme.set_gold(language_buttons[code], code == OdLocale.language)


func _set_language(code: String) -> void:
	if OdLocale.change(code) != OK:
		app.show_toast("Không lưu được ngôn ngữ.")
		return
	_refresh_language_buttons()
	_refresh_role_cue()
	# Don't rebuild the name edit or lose an in-progress name.
	if step == 1:
		prompt_label.text = OdLocale.text("%s đói rồi.", player.dog_name(player.starter_id()))
	elif step == 2:
		prompt_label.text = OdLocale.text("Lũ chuột kéo tới ngõ! Bốn cún hàng xóm được mượn tạm để giúp %s.", player.dog_name(player.starter_id()))
