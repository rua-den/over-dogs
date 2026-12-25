extends "res://ui/screens/screen.gd"
## Chọn 5 cún ra trận, thấy thưởng phối hợp được thêm hay mất.

var picked: Array = []
var dog_buttons: Dictionary = {}

var _grid: GridContainer
var _bonus: VBoxContainer
var _detail: VBoxContainer
var _focus: String


func build() -> void:
	frame(OdLocale.text("Đội ra trận"))
	picked = player.state.team.duplicate()
	_focus = picked[0]
	_detail = card(pinned_row(), UiTheme.PRIMARY)
	_detail.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _need() < Player.TEAM_SIZE:
		var guests: Array[String] = []
		for id: String in player.team_for_stage(_stage()):
			if not player.state.dogs.has(id):
				guests.append(id)
		body.add_child(wrapped(OdLocale.text("Thiếu %d cún · Mượn tự động", guests.size()), 14, UiTheme.GOLD))
		var loans := row(body, 4)
		loans.alignment = BoxContainer.ALIGNMENT_CENTER
		for id: String in guests:
			var guest := VBoxContainer.new()
			guest.alignment = BoxContainer.ALIGNMENT_CENTER
			guest.name = "Loan_" + id
			guest.tooltip_text = player.dog_name(id) + OdLocale.text(" · Mượn")
			guest.accessibility_name = guest.tooltip_text
			loans.add_child(guest)
			guest.add_child(portrait(GameData.dog(id).art, 40))
			var badge := TextureRect.new()
			badge.name = "LoanBadge"
			badge.texture = UiTheme.icon("loan")
			badge.custom_minimum_size = Vector2(18, 18)
			badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			guest.add_child(badge)
			var guest_name := UiTheme.label(player.dog_name(id), 13, UiTheme.MUTED)
			guest_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			guest.add_child(guest_name)
	elif player.state.dogs.size() > Player.TEAM_SIZE:
		body.add_child(wrapped(OdLocale.text("Chạm để bỏ hoặc thêm. Cần đủ %d cún.", _need()), 14, UiTheme.MUTED))
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(_grid)
	_bonus = card(body)
	UiTheme.decorate(primary(OdLocale.text("Lưu đội"), _save), "check")
	_refresh()


func _stage() -> int:
	return args.get("stage", mini(GameData.stage_count(), player.state.claimed + 1))


func _need() -> int:
	return mini(5, player.state.dogs.size())


func toggle(id: String) -> void:
	_focus = id
	if player.state.dogs.size() <= Player.TEAM_SIZE:
		_show_detail()
		return
	var at := picked.find(id)
	if at >= 0:
		picked[at] = ""
	elif picked.has(""):
		picked[picked.find("")] = id
	elif picked.size() < _need():
		picked.append(id)
	else:
		_show_detail()
		app.show_toast("Đội đủ rồi. Bỏ một cún trước.")
		return
	_refresh()


func _refresh() -> void:
	for node: Node in _grid.get_children():
		_grid.remove_child(node)
		node.queue_free()
	for id: String in player.state.dogs:
		var at := picked.find(id)
		var name := UiTheme.label("", 14, UiTheme.INK, true)
		name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name.text = player.dog_name(id)
		var role := UiTheme.label(OdLocale.text(Texts.ROLES[GameData.dog(id).role]), 13,
				UiTheme.PRIMARY if at >= 0 else UiTheme.MUTED, at >= 0)
		var node := tile(toggle.bind(id), Vector2(108, 142), [portrait(GameData.dog(id).art, 68), name, role], at >= 0)
		fit_card_name(name, node)
		node.accessibility_name = name.text + " · " + role.text + OdLocale.text(" · Trong đàn") + (" · " + OdLocale.text("Đội") if at >= 0 else "")
		node.tooltip_text = node.accessibility_name
		if at >= 0:
			var badge := TextureRect.new()
			badge.texture = UiTheme.icon("check")
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			badge.size = Vector2(20, 20)
			badge.position = Vector2(5, 5)
			node.add_child(badge)
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_child(node)
		dog_buttons[id] = node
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
	if app.done(player.set_team(picked), "equip"):
		app.show_toast("Đã lưu đội.")
		back()
