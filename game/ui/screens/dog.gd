extends "res://ui/screens/screen.gd"
## Trang một cún: hình, tập tính, chỉ số, lên cấp, sao, bốn ô đồ.

const SLOT_NAMES := {"collar": "Vòng cổ", "vest": "Áo", "band": "Khăn", "paws": "Giày"}

var dog_id: String = ""
var max_button: Button
var star_button: Button
var focus_button: Button
var wear_button: Button
var slot_buttons: Dictionary = {}
var view: Control


func back() -> void:
	app.go("dogs")


func build() -> void:
	DogView.yard_backdrop(self)
	dog_id = args.get("dog", player.starter_id())
	if not player.state.dogs.has(dog_id):
		dog_id = player.state.team[0]
	var data := GameData.dog(dog_id)
	var dog: Dictionary = player.state.dogs[dog_id]
	frame("%s · %s" % [player.dog_name(dog_id), OdLocale.text(data.breed)])

	var head := pinned_row(6)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	if app.unlocked("gear"):
		_slot_column(head, dog, ["collar", "band"])
	view = _big_view(data.art, dog)
	view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(view)
	if app.unlocked("gear"):
		_slot_column(head, dog, ["vest", "paws"])
	if args.get("changed", false) and view is DogView:
		view.celebrate()

	var status_row := row(body, 4)
	status_row.add_child(wrapped(OdLocale.text("%s · tầm %d", [OdLocale.text(Texts.ROLES[data.role]), data.range]), 14, UiTheme.GOLD, true))
	var count: int = dog.gear.size()
	var fitted: int = view.layer_count() if view is DogView else 0
	var text := OdLocale.text("Chưa mặc đồ") if count == 0 else OdLocale.text("Đang mặc %d món", count)
	if fitted < count:
		text += OdLocale.text(" · %d món chưa có hình", count - fitted)
	var status := wrapped(text, 13, UiTheme.MUTED)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.name = "ProfileGearStatus"
	status.visible = app.unlocked("gear") or count > 0
	status_row.add_child(status)

	_build_level(dog)
	_build_skill(data, dog)
	if max_button != null:
		body.add_child(max_button)
	if app.unlocked("gear"):
		_build_gear(dog)
	if app.unlocked("stars"):
		_build_stars(dog)

	var cost := Progression.level_cost(dog.level)
	if not app.unlocked("level") or dog.level >= GameData.economy().growth.max_level:
		primary(OdLocale.text("Cấp tối đa" if app.unlocked("level") else "Về sân"), func() -> void: app.go("home"))
	elif player.state.rice >= cost:
		primary(OdLocale.text("Lên cấp") + " · " + Player.group(cost), _level_up.bind(0))
		primary_button.tooltip_text = OdLocale.text("Lên cấp · %s cơm", Player.group(cost))
		primary_button.accessibility_name = primary_button.tooltip_text
	else:
		primary(OdLocale.text("Thiếu %s cơm", Player.group(cost - player.state.rice)), func() -> void: pass).disabled = true

	if app.unlocked("level") and dog.level < GameData.economy().growth.max_level:
		UiTheme.decorate(primary_button, "rice", 26)


func _build_skill(data: Dictionary, dog: Dictionary) -> void:
	var skill: Array = Texts.SKILLS[data.skill.kind]
	var box := card(body, UiTheme.GOLD)
	var details := button(OdLocale.text(skill[0]) + "   ›", _skill_steps.bind(data, dog), 56, 56)
	details.name = "SkillDetails"
	UiTheme.decorate(details, {"do":"shield", "can":"sword", "sua":"bolt", "ho":"heart"}[data.role], 28)
	box.add_child(details)
	var now := Progression.build_unit(dog_id, dog, player.state.slots, player.state.team)
	var preview := wrapped(DogBattle.skill_preview(now), 14, UiTheme.GOLD, true, true)
	preview.name = "SkillPreview"
	box.add_child(preview)
	box.add_child(wrapped(OdLocale.text(skill[1]), 14, UiTheme.MUTED))


func _skill_steps(data: Dictionary, dog: Dictionary) -> void:
	var skill: Array = Texts.SKILLS[data.skill.kind]
	var content: Array = [wrapped(OdLocale.text(skill[1]), 15, UiTheme.INK, false, true)]
	var levels := [1]
	levels.append_array(GameData.economy().skill_tier_levels)
	for level: int in levels:
		var trial := dog.duplicate()
		trial.level = level
		var unit := Progression.build_unit(dog_id, trial, player.state.slots, player.state.team)
		var reached: bool = dog.level >= level
		var title := "%s  %s  ·  ×%.2f" % ["✓" if reached else "○", OdLocale.text("Cấp %d", level), unit.skill_pm / 1000.0]
		content.append(wrapped(title, 15, UiTheme.GOLD if reached else UiTheme.MUTED, true, true))
		content.append(wrapped(DogBattle.skill_preview(unit), 14, UiTheme.INK, false, true))
	app.popup(OdLocale.text(skill[0]), content, [["Đóng", func() -> void: pass, true]])


## Không mượn lớp đồ của cún khác. Dáng đứng thật khi mặc, chân dung riêng khi để trống.
func _big_view(art: String, dog: Dictionary) -> Control:
	if not dog.gear.is_empty():
		return DogView.make(art, 140, dog.gear, "right")
	return portrait(art, 140)


func _build_level(dog: Dictionary) -> void:
	var box := card(body)
	var slots: Dictionary = player.state.slots
	var now := Progression.stats(dog_id, dog, slots, player.state.team)
	var after := dog.duplicate()
	after.level = mini(int(dog.level) + 1, GameData.economy().growth.max_level)
	var next := Progression.stats(dog_id, after, slots, player.state.team)
	var title := row(box)
	title.add_child(wrapped(OdLocale.text("Cấp %d", dog.level), 16, UiTheme.INK, true))
	if app.unlocked("stars"):
		title.add_child(UiTheme.label(stars(dog.star), 16, UiTheme.GOLD, true))
	var grid := row(box, 4)
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	var power := Fx.points(now.power_m)
	_stat(grid, "hp", "Máu", Player.group(now.hp) + _gain(next.hp - now.hp))
	_stat(grid, "power", "Lực", Player.group(power) + _gain(Fx.points(next.power_m) - power))
	_stat(grid, "speed", "Tốc", str(now.speed))
	var reach := player.max_affordable_level(dog_id)
	if reach > int(dog.level) + 1:
		max_button = button(OdLocale.text("Nâng tối đa: lên cấp %d", reach), _level_up.bind(reach))
		UiTheme.decorate(max_button, "upgrade", 24)


## SVG gốc theo lưới 24px, có nhãn chữ để không lệ thuộc màu/hình.
func _stat(box: Control, id: String, label: String, value: String) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(column)
	var line := row(column, 4)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := TextureRect.new()
	icon.name = "Stat_" + id
	icon.texture = load("res://ui/icons/stats/%s.svg" % id)
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(icon)
	line.add_child(UiTheme.label(OdLocale.text(label), 13, UiTheme.MUTED))
	column.add_child(wrapped(value, 15, UiTheme.INK, true, true))


func _gain(value: int) -> String:
	return " (+%d)" % value if value > 0 else ""


func _build_stars(dog: Dictionary) -> void:
	var box := card(body)
	var have: int = player.state.shards.get(dog_id, 0)
	var cost := Progression.star_cost(dog.star)
	box.add_child(wrapped("%s   %s" % [stars(dog.star), OdLocale.text("Đủ sao") if cost == 0 else OdLocale.text("Mảnh %d (cần %d)", [have, cost])],
			17, UiTheme.GOLD, true))
	var line := row(box)
	if cost > 0:
		star_button = button(OdLocale.text("Lên sao (+15%)"), func() -> void:
			if app.done(player.star_up(dog_id), "equip"):
				app.go("dog", {"dog": dog_id}))
		UiTheme.decorate(star_button, "star", 22)
		star_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		star_button.disabled = have < cost
		line.add_child(star_button)
	var focused: bool = player.state.focus == dog_id
	focus_button = button(OdLocale.text("✓ Đang nhận mảnh" if focused else "Nhận mảnh"), func() -> void:
		if app.done(player.set_focus(dog_id)):
			app.go("dog", {"dog": dog_id}))
	focus_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(focus_button)


func _slot_column(head: Control, dog: Dictionary, keys: Array) -> void:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(column)
	for slot: String in keys:
		var worn: Dictionary = dog.gear.get(slot, {})
		var node := tile(func() -> void: app.go("bag", {"dog": dog_id, "slot": slot}), Vector2(64, 66),
				[gear_icon(worn.get("item", ""), 38)] if not worn.is_empty() else [], not worn.is_empty())
		var label := OdLocale.text(SLOT_NAMES[slot])
		if worn.is_empty():
			UiTheme.icon_only(node, slot, label, 30)
		else:
			node.accessibility_name = label + " · " + OdLocale.text(GameData.item(worn.item).name)
			node.tooltip_text = node.accessibility_name
		column.add_child(node)
		slot_buttons[slot] = node


func _build_gear(dog: Dictionary) -> void:
	var box := card(body)
	wear_button = button(OdLocale.text("Mặc nhanh"), func() -> void: wear_best())
	UiTheme.decorate(wear_button, "gear", 24)
	box.add_child(wear_button)
	if app.unlocked("sets"):
		var counts := Progression.set_counts(dog.gear)
		for entry: Dictionary in GameData.gear().sets:
			var count: int = counts.get(entry.id, 0)
			if count == 0:
				continue
			box.add_child(wrapped("%s %d/4 · %s" % [OdLocale.text(entry.name), count, set_text(entry, count)], 13,
					UiTheme.GOLD if count >= 2 else UiTheme.MUTED, count >= 2))


static func set_text(entry: Dictionary, count: int) -> String:
	var stat: String = {"hp": "máu", "power": "lực", "speed": "tốc"}[entry.two.stat]
	var four: String = {"canh": "khiên khi nguy", "chay": "vào trận nửa thanh", "san": "đòn đầu +40%"}[entry.four]
	@warning_ignore("integer_division")
	var percent: int = int(entry.two.pm) / 10
	return OdLocale.text("2 món +%d%% %s%s, 4 món %s", [percent, OdLocale.text(stat), OdLocale.text(" (đang có)") if count >= 2 else "", OdLocale.text(four)])


func wear_best() -> void:
	var changed: int = load("res://ui/screens/bag.gd").wear_best(player, dog_id)
	if changed > 0:
		app.save_now()
		app.play("equip")
		app.go("dog", {"dog": dog_id, "changed": true})
	else:
		app.show_toast("Đang mặc bộ tốt nhất rồi.")


func _level_up(target: int) -> void:
	if app.done(player.level_up(dog_id, target), "equip"):
		app.go("dog", {"dog": dog_id})
