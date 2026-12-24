extends "res://ui/screens/screen.gd"
## Chọn 5 cún ra trận, thấy thưởng phối hợp được thêm hay mất.

var picked: Array = []
var dog_buttons: Dictionary = {}

var _grid: GridContainer
var _bonus: VBoxContainer
var _habits: VBoxContainer


func build() -> void:
	frame(OdLocale.text("Đội ra trận"))
	picked = player.state.team.duplicate()
	body.add_child(wrapped(OdLocale.text("Chạm để bỏ hoặc thêm. Cần đủ %d cún.", _need()), 14, UiTheme.MUTED))
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(_grid)
	_bonus = card(body)
	_habits = card(body)
	primary(OdLocale.text("Lưu đội"), _save)
	_refresh()


func _need() -> int:
	return mini(5, player.state.dogs.size())


func toggle(id: String) -> void:
	var at := picked.find(id)
	if at >= 0:
		picked[at] = ""
	elif picked.has(""):
		picked[picked.find("")] = id
	elif picked.size() < _need():
		picked.append(id)
	else:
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
		var role := UiTheme.label(("✓ " if at >= 0 else "") + OdLocale.text(Texts.ROLES[GameData.dog(id).role]), 13,
				UiTheme.GOLD if at >= 0 else UiTheme.MUTED, at >= 0)
		var node := tile(toggle.bind(id), Vector2(108, 142), [portrait(GameData.dog(id).art, 68), name, role], at >= 0)
		fit_card_name(name, node)
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_child(node)
		dog_buttons[id] = node
	for node: Node in _bonus.get_children():
		_bonus.remove_child(node)
		node.queue_free()
	var chosen := picked.filter(func(id: String) -> bool: return id != "")
	_bonus.add_child(wrapped(OdLocale.text("Phối hợp đội"), 16, UiTheme.INK, true))
	var now := Progression.synergy(chosen)
	var before := Progression.synergy(player.state.team)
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
	for node: Node in _habits.get_children():
		_habits.remove_child(node)
		node.queue_free()
	_habits.add_child(wrapped(OdLocale.text("Cả đội sẽ làm gì"), 16, UiTheme.INK, true))
	for id: String in chosen:
		var data := GameData.dog(id)
		var line := row(_habits)
		line.add_child(portrait(data.art, 44))
		var skill: Array = Texts.SKILLS[data.skill.kind]
		line.add_child(wrapped("%s · %s" % [player.dog_name(id), OdLocale.text(skill[1])], 13))
	primary_button.disabled = chosen.size() != _need()
	primary_button.text = OdLocale.text("Lưu đội") if chosen.size() == _need() else OdLocale.text("Còn thiếu %d", _need() - chosen.size())


func _save() -> void:
	if app.done(player.set_team(picked), "equip"):
		app.show_toast("Đã lưu đội.")
		app.go("home")
