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
var _hint: Label
var _grid: GridContainer
var _bonus: VBoxContainer
var _detail: VBoxContainer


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
		var slot := button("", _tap_cell.bind(at), 49, 52)
		slot.name = "FormationCell_%d" % at
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		board.add_child(slot)
		board_cells[at] = slot
		slot.set_drag_forwarding(_drag_cell.bind(at), _can_drop.bind(at), _drop.bind(at))
	_hint = wrapped("", 13, UiTheme.MUTED, false, true)
	host.add_child(_hint)
	var bench_title := wrapped(OdLocale.text("Đàn cún"), 16, UiTheme.INK, true)
	body.add_child(bench_title)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	body.add_child(_grid)
	for id: String in player.state.dogs:
		var label := UiTheme.label("", 14, UiTheme.INK, true)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.text = player.dog_name(id)
		var tile_button := tile(toggle.bind(id), Vector2(86, 86), [portrait(GameData.dog(id).art, 39), label])
		tile_button.name = "Roster_" + id
		fit_card_name(label, tile_button)
		tile_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile_button.set_drag_forwarding(_drag_bench.bind(id), Callable(), Callable())
		_grid.add_child(tile_button)
		dog_buttons[id] = tile_button
	_detail = card(body, UiTheme.PRIMARY)
	_bonus = card(body)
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
		_clear(slot)
		var id := dog_at(at)
		var active := not id.is_empty() and _selected == id
		var bg := Color("#344748") if at in _blocked else (Color("#234847") if (at / 5 as int) % 2 else Color("#285251"))
		var edge := UiTheme.GOLD if active else (Color("#6baaa1") if not id.is_empty() else Color("#507773"))
		var skin := UiTheme.box(bg, edge, 3 if active else 1)
		skin.set_corner_radius_all(7)
		slot.add_theme_stylebox_override("normal", skin)
		slot.add_theme_stylebox_override("disabled", skin)
		slot.disabled = at in _blocked
		slot.accessibility_name = OdLocale.text("Ô %d", at - 14)
		if not id.is_empty():
			var dog := DogView.make(GameData.dog(id).art, 44, {}, "up")
			dog.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dog.name = "Loan_" + id if id in _guests else "Token_" + id
			dog.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
			slot.add_child(dog)
			dog.accessibility_name = player.dog_name(id) + (OdLocale.text(" · Mượn") if id in _guests else "")
			slot.accessibility_name += " · " + dog.accessibility_name
			if id in _guests: _badge(dog,"loan","LoanBadge")
			if active: _badge(slot,"check","Selected")
		elif at in _blocked:
			_badge(slot,"lock","Blocked",true)
			slot.accessibility_name += " · " + OdLocale.text("Ô bị chặn")
		else:
			slot.accessibility_name += " · " + OdLocale.text("Ô trống")
		slot.tooltip_text = slot.accessibility_name
	for id: String in dog_buttons:
		var node: Button = dog_buttons[id]
		if _selected == id:
			node.add_theme_stylebox_override("normal", UiTheme.hud_skin("selected_tile"))
		else:
			node.remove_theme_stylebox_override("normal")
		var mark := node.get_node_or_null("OnBoard")
		if mark != null:
			node.remove_child(mark)
			mark.queue_free()
		if id in picked: _badge(node,"check","OnBoard")
		node.accessibility_name = player.dog_name(id) + OdLocale.text(" · Trong đàn") + (" · " + OdLocale.text("Đội") if id in picked else "")
		node.tooltip_text = node.accessibility_name
	_hint.text = OdLocale.text("Chạm cún rồi chạm ô trên sân.") if _selected.is_empty() else (OdLocale.text("Chọn một cún trong đội để thay.") if _selected not in line else OdLocale.text("Chạm ô trống để di chuyển, chạm cún để đổi chỗ."))
	for node: Node in _bonus.get_children():
		_bonus.remove_child(node)
		node.queue_free()
	var chosen := picked.filter(func(id: String) -> bool: return id != "")
	_bonus.add_child(wrapped(OdLocale.text("Phối hợp đội"), 16, UiTheme.INK, true))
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
		if change > 0:
			text += OdLocale.text("   ▲ được thêm %d%%", change)
			color = UiTheme.HP
		elif change < 0:
			text += OdLocale.text("   ▼ mất %d%%", -change)
			color = UiTheme.HP_LOW
		_bonus.add_child(wrapped(text, 15, color))
	_show_detail()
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
	for child: Node in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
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
	stats.add_child(UiTheme.label(OdLocale.text("tầm %d", unit.range), 14, UiTheme.MUTED))
	_detail.add_child(wrapped(OdLocale.text(skill[1]), 13))


func back() -> void:
	if args.has("stage"):
		app.open_stage(_stage())
	else:
		super.back()


func _save() -> void:
	if app.save_team_formation(picked, cells):
		app.show_toast("Đã lưu đội.")
		back()
	else:
		_hint.text = OdLocale.text("Chưa lưu được. Đội cũ vẫn còn.")
