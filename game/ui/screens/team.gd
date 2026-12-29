extends "res://ui/screens/screen.gd"
## Chọn 5 cún ra trận, thấy thưởng phối hợp được thêm hay mất.

const SetupBoard := preload("res://ui/battle_screen.gd")

var picked: Array = []
var cells: Array[int] = []
var dog_buttons := {}
var board_cells := {}
var _guests: Array = []
var _blocked: Array = []
var _selected := ""
var _focus := ""
var save_refused := false
var _adjusted := false
var _full_party_note := false
var _hint: Label
var _grid: GridContainer
var _bonus: VBoxContainer
var _detail: VBoxContainer
var detail_button: Button
var _focus_label: Label


func build() -> void:
	frame(OdLocale.text("Đội ra trận"))
	picked = player.state.team.duplicate()
	_focus = picked[0]
	_guests = player.team_for_stage(_stage()).slice(picked.size())
	cells.assign(app.state.formation)
	if args.has("stage"):
		var stage_data := Progression.stage_for_battle(_stage())
		_blocked = stage_data.get("blocked_cells", [])
		# Same opening slots as Battle Setup; unused persistent slots remain ordered.
		var resolved := SetupBoard.initial_layout(stage_data, cells, player.squad_for_stage(_stage()), Progression.foe_pm(_stage()))
		_adjusted = resolved != cells.slice(0, picked.size() + _guests.size())
		var active := picked + _guests
		var paused: Dictionary = app.team_setup_cells(_stage())
		# A manual move may not be committed until the encounter launches. If
		# editing the same pack, show positions actually occupied in that setup.
		if not paused.is_empty():
			if paused.size() == active.size() and active.all(func(id: String) -> bool: return paused.has(id)):
				resolved.clear()
				for id: String in active: resolved.append(paused[id])
				_adjusted = _adjusted and resolved != cells.slice(0, active.size())
			else:
				# Smaller relay groups are local to that map. This edits the full
				# saved pack; Cancel resumes the untouched reduced group.
				_full_party_note = true
		var previous := cells.duplicate()
		cells.assign(resolved)
		for at: int in previous + SaveStore.DEFAULT_FORMATION + range(15,30):
			if cells.size() < Player.TEAM_SIZE and not cells.has(at):
				cells.append(at)
	var host := VBoxContainer.new()
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Keep the drop target visible when the user scrolls a bigger pack.
	if get_viewport_rect().size.y >= 540:
		pinned_row().add_child(host)
	else:
		body.add_child(host)
	host.add_theme_constant_override("separation", 3)
	var front := wrapped(OdLocale.text("Phía đối thủ"), 13, UiTheme.MUTED, true, true)
	front.name = "FrontEdge"
	host.add_child(front)
	var board := GridContainer.new()
	board.name = "FormationBoard"
	board.columns = 5
	board.add_theme_constant_override("h_separation", 3)
	board.add_theme_constant_override("v_separation", 3)
	host.add_child(board)
	for at: int in range(15, 30):
		var slot := button("", _tap_cell.bind(at), 52, 52)
		slot.name = "FormationCell_%d" % at
		slot.clip_contents = true
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		board.add_child(slot)
		board_cells[at] = slot
		slot.set_drag_forwarding(_drag_cell.bind(at), _can_drop.bind(at), _drop.bind(at))
	_hint = wrapped("", 13, UiTheme.MUTED, false, true)
	host.add_child(_hint)
	# One compact tactical summary shares a row with an explicit read-only
	# disclosure, keeping both pinned above the scrolling bench.
	var summary := row(host, 4)
	summary.name = "TeamSummary"
	_bonus = VBoxContainer.new()
	_bonus.name = "TeamSynergy"
	_bonus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bonus.add_theme_constant_override("separation", 2)
	_bonus.alignment = BoxContainer.ALIGNMENT_CENTER
	summary.add_child(_bonus)
	detail_button = button(OdLocale.text("Chi tiết"), _show_detail, 88, 50)
	detail_button.name = "TeamDetails"
	detail_button.focus_mode = Control.FOCUS_ALL
	detail_button.set_meta("skill_focus_accept", true)
	detail_button.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.PRIMARY, 2))
	summary.add_child(detail_button)
	body.add_theme_constant_override("separation", 4)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	body.add_child(_grid)
	for id: String in player.state.dogs:
		var label := UiTheme.label("", 14, UiTheme.INK, true)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.text = player.dog_name(id)
		var tile_button := tile(toggle.bind(id), Vector2(86, 76), [portrait(GameData.dog(id).art, 39), label])
		tile_button.name = "Roster_" + id
		fit_card_name(label, tile_button)
		tile_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile_button.set_drag_forwarding(_drag_bench.bind(id), Callable(), Callable())
		_grid.add_child(tile_button)
		dog_buttons[id] = tile_button
	UiTheme.decorate(primary(OdLocale.text("Lưu đội"), _save), "check")
	_refresh()


func _stage() -> int:
	return args.get("stage", app.max_open_stage())


func _need() -> int:
	return mini(Player.TEAM_SIZE, player.state.dogs.size())


func dog_at(at: int) -> String:
	var slot := cells.find(at)
	var lineup := picked + _guests
	return str(lineup[slot]) if slot >= 0 and slot < lineup.size() else ""


func _select(id: String) -> void:
	_selected = "" if _selected == id else id
	if player.state.dogs.has(id):
		_focus = id
	_refresh()


func toggle(id: String) -> void:
	if player.state.dogs.has(id):
		_select(id)


func _tap_cell(at: int) -> void:
	if at in _blocked: return
	if _selected.is_empty():
		if not dog_at(at).is_empty(): _select(dog_at(at))
	elif _selected == dog_at(at):
		_select(_selected)
	else:
		_place(_selected, at)


func _place(id: String, at: int) -> void:
	if at < 15 or at >= 30 or at in _blocked: return
	var from := (picked + _guests).find(id)
	var target := cells.find(at)
	if from >= 0:
		if target >= 0: cells[target] = cells[from]
		cells[from] = at
	elif player.state.dogs.has(id) and target >= 0 and target < picked.size():
		picked[target] = id
	else:
		_hint.text = OdLocale.text("Chọn một cún trong đội để thay.")
		return
	_selected = ""
	_refresh()


func _drag_cell(_pos: Vector2, at: int) -> Variant:
	return _drag_bench(_pos, dog_at(at))


func _drag_bench(_pos: Vector2, id: String) -> Variant:
	if id.is_empty(): return null
	var preview := portrait(GameData.dog(id).art, 44)
	set_drag_preview(preview)
	return {"source":get_instance_id(), "dog":id}


func _can_drop(_pos: Vector2, data: Variant, at: int) -> bool:
	if not data is Dictionary or data.get("source") != get_instance_id() or at in _blocked: return false
	var id := str(data.get("dog",""))
	return id in picked + _guests or (player.state.dogs.has(id) and dog_at(at) in picked)


func _drop(pos: Vector2, data: Variant, at: int) -> void:
	if _can_drop(pos, data, at): _place(data.dog, at)


func _clear(host: Control) -> void:
	for child: Node in host.get_children():
		host.remove_child(child)
		child.queue_free()


func _refresh() -> void:
	var line := picked + _guests
	for at: int in board_cells:
		var slot: Button = board_cells[at]
		var id := dog_at(at)
		var active := not id.is_empty() and _selected == id
		var appearance := [id, active, at in _blocked]
		if slot.get_meta("appearance", []) == appearance: continue
		slot.set_meta("appearance", appearance)
		_clear(slot)
		var bg := Color("#344748") if at in _blocked else (Color("#234847") if floori(at / 5.0) % 2 else Color("#285251"))
		var edge := UiTheme.GOLD if active else (Color("#6baaa1") if not id.is_empty() else Color("#507773"))
		var skin := UiTheme.box(bg, edge, 3 if active else 1)
		skin.set_corner_radius_all(7)
		slot.add_theme_stylebox_override("normal", skin)
		slot.add_theme_stylebox_override("disabled", skin)
		# Keep selection stroke visible on a hovered/pressed cell too.
		var hover_skin := skin.duplicate() as StyleBoxFlat
		hover_skin.bg_color = bg.lightened(0.10)
		slot.add_theme_stylebox_override("hover", hover_skin)
		slot.add_theme_stylebox_override("hover_pressed", hover_skin)
		var pressed_skin := skin.duplicate() as StyleBoxFlat
		pressed_skin.bg_color = bg.darkened(0.10)
		slot.add_theme_stylebox_override("pressed", pressed_skin)
		slot.disabled = at in _blocked
		slot.accessibility_name = OdLocale.text("Ô %d", at - 14)
		if not id.is_empty():
			var token := Control.new()
			token.name = "Loan_" + id if id in _guests else "Token_" + id
			token.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(token)
			token.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			# All authored upward Idle poses fit their alpha bounds at these
			# sizes. Long ears/maned breeds need more headroom above the paw pivot.
			var side: float = 52 if id in ["milo", "tuyet", "may", "dau", "dom"] else 60
			var dog := DogView.make(GameData.dog(id).art, side, {}, "up")
			dog.mouse_filter = Control.MOUSE_FILTER_IGNORE
			token.add_child(dog)
			# Existing art has transparent margins: scale around its foot pivot,
			# not the centre of its atlas, to keep paws on the tile.
			dog.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
			dog.offset_top -= 2
			dog.offset_bottom -= 2
			token.accessibility_name = player.dog_name(id) + (OdLocale.text(" · Mượn") if id in _guests else "")
			slot.accessibility_name += " · " + token.accessibility_name
			if id in _guests: _badge(token,"loan","LoanBadge")
			if active: slot.accessibility_name += " · " + OdLocale.text("Đã chọn")
		elif at in _blocked:
			_badge(slot,"lock","Blocked",true)
			slot.accessibility_name += " · " + OdLocale.text("Ô bị chặn")
		else:
			slot.accessibility_name += " · " + OdLocale.text("Ô trống")
		slot.tooltip_text = slot.accessibility_name
	for id: String in dog_buttons:
		var node: Button = dog_buttons[id]
		if _selected == id:
			var selected_skin := UiTheme.box(UiTheme.PANEL, UiTheme.GOLD, 3)
			selected_skin.set_corner_radius_all(9)
			node.add_theme_stylebox_override("normal", selected_skin)
			node.add_theme_stylebox_override("hover", selected_skin)
		else:
			node.remove_theme_stylebox_override("normal")
			node.remove_theme_stylebox_override("hover")
		var mark := node.get_node_or_null("OnBoard")
		if mark != null:
			node.remove_child(mark)
			mark.queue_free()
		if id in picked:
			_badge(node,"check","OnBoard")
			var membership: TextureRect = node.get_node("OnBoard")
			membership.modulate = UiTheme.HP
		node.accessibility_name = player.dog_name(id) + OdLocale.text(" · Trong đàn") + (" · " + OdLocale.text("Đội") if id in picked else "")
		if _selected == id: node.accessibility_name += " · " + OdLocale.text("Đã chọn")
		node.tooltip_text = node.accessibility_name
	if _selected.is_empty():
		if _full_party_note: _hint.text = OdLocale.text("Màn đang dùng nhóm nhỏ; ở đây xếp đội đầy đủ.")
		elif _adjusted: _hint.text = OdLocale.text("Ô cũ bị chặn; sân đang dùng vị trí thay thế.")
		else: _hint.text = OdLocale.text("Chạm cún rồi chạm ô trên sân.")
	else:
		_hint.text = OdLocale.text("Chọn một cún trong đội để thay." if _selected not in line else "Chạm ô trống để di chuyển, chạm cún để đổi chỗ.")
	for node: Node in _bonus.get_children():
		_bonus.remove_child(node)
		node.queue_free()
	var chosen := picked.filter(func(id: String) -> bool: return id != "")
	var total := OdLocale.text("Đội %d/%d", [chosen.size() + _guests.size(), Player.TEAM_SIZE])
	var loan := " " + OdLocale.text("(%d mượn)", _guests.size()) if not _guests.is_empty() else ""
	_focus_label = UiTheme.label(total + loan + " · " + player.dog_name(_focus), 13, UiTheme.INK, true)
	_focus_label.name = "TeamFocus"
	_focus_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_focus_label.clip_text = true
	_focus_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_focus_label.accessibility_name = _focus_label.text
	_focus_label.tooltip_text = _focus_label.text
	_bonus.add_child(_focus_label)
	detail_button.accessibility_name = OdLocale.text("Chi tiết: %s", player.dog_name(_focus))
	detail_button.tooltip_text = detail_button.accessibility_name
	var chips := row(_bonus, 5)
	chips.name = "SynergyChips"
	chips.accessibility_name = OdLocale.text("Phối hợp đội")
	_bonus.accessibility_name = chips.accessibility_name
	var current := player.team_for_stage(_stage())
	var now := Progression.synergy(current if picked == player.state.team else chosen)
	var before := Progression.synergy(current)
	for stat: String in ["hp", "power"]:
		var label: String = "máu" if stat == "hp" else "lực"
		@warning_ignore("integer_division")
		var value: int = now[stat] / 10
		@warning_ignore("integer_division")
		var change: int = value - int(before[stat]) / 10
		var text := OdLocale.text("+%d%% %s cả đội", [value, OdLocale.text(label)])
		var color := UiTheme.INK
		var short := "+%d%%" % value
		if change != 0:
			short += " (%+d%%)" % change
			text += " (%+d%%)" % change
			color = UiTheme.HP if change > 0 else UiTheme.HP_LOW
		var chip := row(chips, 3)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.accessibility_name = text
		chip.tooltip_text = text
		var image := TextureRect.new()
		image.texture = UiTheme.icon("heart" if stat == "hp" else "sword")
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = Vector2(18,18)
		chip.add_child(image)
		var value_label := wrapped(short, 13, color, true)
		value_label.accessibility_name = text
		value_label.tooltip_text = text
		chip.add_child(value_label)
	primary_button.disabled = chosen.size() != _need()
	primary_button.text = OdLocale.text("Lưu đội") if chosen.size() == _need() else OdLocale.text("Còn thiếu %d", _need() - chosen.size())


func _badge(host: Control, icon_id: String, node_name: String, center: bool = false) -> void:
	var badge := TextureRect.new()
	badge.name = node_name
	badge.texture = UiTheme.icon(icon_id)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2(18,18)
	host.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER if center else Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE)
	if not center: badge.position = Vector2(3,3)


func _show_detail() -> void:
	_detail = VBoxContainer.new()
	_detail.name = "TeamSkillDetail"
	_detail.add_theme_constant_override("separation", 6)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var chosen := picked.filter(func(id: String) -> bool: return id != "")
	var unit := Progression.build_unit(_focus, player.state.dogs[_focus], player.state.slots, chosen)
	if picked == player.state.team and picked.has(_focus):
		unit = player.squad_for_stage(_stage())[picked.find(_focus)]
	var skill: Array = Texts.SKILLS[unit.skill.kind]
	var title := row(_detail)
	title.add_child(portrait(unit.art, 44))
	title.add_child(wrapped("%s · %s\n%s" % [player.dog_name(_focus), OdLocale.text(skill[0]), DogBattle.skill_preview(unit)], 14, UiTheme.PRIMARY, true))
	var stats := row(_detail, 5)
	var values := {"heart": unit.hp, "sword": roundi(unit.power_m / 1000.0), "bolt": unit.speed}
	for key: String in values:
		var icon := TextureRect.new()
		icon.texture = UiTheme.icon(key)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(20, 20)
		stats.add_child(icon)
		stats.add_child(UiTheme.label(str(values[key]), 14, UiTheme.INK, true))
	_detail.add_child(wrapped(OdLocale.text("%s · tầm %d", [OdLocale.text(Texts.ROLES[unit.role]), unit.range]), 14, UiTheme.MUTED))
	_detail.add_child(wrapped(OdLocale.text(skill[1]), 14))
	var scroll := ScrollContainer.new()
	scroll.name = "TeamSkillScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(280, minf(205.0, maxf(110.0, get_viewport_rect().size.y - 160.0)))
	scroll.add_child(_detail)
	var dialog: Control = app.popup(OdLocale.text("Chi tiết"), [scroll], [["Đóng", func() -> void: pass]])
	dialog.set_meta("return_focus_to", detail_button.get_path())
	var close := dialog.find_children("*", "Button", true, false).back() as Button
	close.focus_mode = Control.FOCUS_ALL
	close.set_meta("skill_focus_accept", true)
	close.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.PRIMARY, 2))
	close.focus_previous = close.get_path()
	close.focus_next = close.get_path()
	close.focus_neighbor_left = close.get_path()
	close.focus_neighbor_right = close.get_path()
	close.focus_neighbor_top = close.get_path()
	close.focus_neighbor_bottom = close.get_path()
	close.grab_focus()


func back() -> void:
	if args.has("stage"):
		app.cancel_team_for_stage(_stage())
	else:
		super.back()


func retry_draft() -> void:
	if save_refused: _save()


func _save() -> void:
	if app.save_team_formation(picked, cells):
		save_refused = false
		if args.has("stage"): app.open_stage(_stage())
		else: super.back()
		app.show_toast("Đã lưu đội.")
	else:
		save_refused = true
		_hint.text = OdLocale.text("Chưa lưu được. Đội cũ vẫn còn.")
