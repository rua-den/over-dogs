extends "res://ui/screens/screen.gd"
## Trang một cún: hình, chỉ số, kỹ năng và tăng trưởng. Kho đồ độc lập.

const SkillArt := preload("res://ui/screens/dog_skill_art.gd")
const BagScreen = preload("res://ui/screens/bag.gd")

var dog_id: String = ""
var max_button: Button
var star_button: Button
var focus_button: Button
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
	view = _big_view(data.art, dog)
	view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(view)
	if args.get("changed", false) and view is DogView:
		view.celebrate()

	var status_row := row(body, 4)
	status_row.add_child(wrapped(OdLocale.text("%s · tầm %d", [OdLocale.text(Texts.ROLES[data.role]), data.range]), 14, UiTheme.PRIMARY, true))

	_build_skill(data, dog)
	_equipped_strip(dog.gear)
	_build_level(dog)
	if max_button != null:
		body.add_child(max_button)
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
	paper_cards()


# Character sheet is read-only. All swaps, upgrades and Quick Equip stay in Bag.
func _equipped_strip(gear: Dictionary) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.PANEL, UiTheme.BORDER, 1))
	body.add_child(panel)
	var strip := row(panel, 3)
	strip.name = "ProfileLoadout"
	for key: String in GameData.SLOTS:
		var data: Dictionary = gear.get(key, {})
		var entry := VBoxContainer.new()
		entry.name = "Slot_" + key
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.add_child(entry)
		var art: Control
		var caption := OdLocale.text(BagScreen.SLOT_NAMES[key])
		if not data.is_empty():
			art = gear_icon(data.item, 34)
			caption = OdLocale.text(GameData.item(data.item).name)
		else:
			var outline := TextureRect.new()
			outline.texture = UiTheme.icon(key)
			outline.custom_minimum_size = Vector2(34,34)
			outline.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			outline.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			outline.modulate = Color("#557269")
			art = outline
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		entry.add_child(art)
		var name_label := wrapped(caption, 12, UiTheme.INK, false, true)
		name_label.name = "SlotCaption"
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# Autowrap with max_lines_visible can report a one-pixel minimum
		# before layout; reserve two real font lines so touch users see names.
		var line_height := name_label.get_theme_font("font").get_height(name_label.get_theme_font_size("font_size"))
		name_label.custom_minimum_size.y = ceilf(line_height * 2.0 + name_label.get_theme_constant("line_spacing"))
		name_label.clip_text = true
		name_label.max_lines_visible = 2
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		entry.add_child(name_label)
		entry.accessibility_name = OdLocale.text(BagScreen.SLOT_NAMES[key]) + ": " + (caption if not data.is_empty() else OdLocale.text("Ô này đang trống."))
		entry.tooltip_text = entry.accessibility_name


func _build_skill(data: Dictionary, dog: Dictionary) -> void:
	var kind := String(data.skill.kind)
	var skill: Array = Texts.SKILLS[kind]
	var title := OdLocale.text(skill[0])
	var box := card(body, UiTheme.PRIMARY)
	var details := button(title + "   ›", _skill_steps.bind(data, dog), 56, 56)
	details.name = "SkillDetails"
	details.focus_mode = Control.FOCUS_ALL
	details.set_meta("skill_focus_accept", true)
	details.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.ALLY, 2))
	details.icon = SkillArt.BY_KIND[kind]
	details.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	details.expand_icon = true
	details.add_theme_constant_override("icon_max_width", 34)
	details.accessibility_name = OdLocale.text("Xem mốc kỹ năng: %s", title)
	details.tooltip_text = details.accessibility_name
	box.add_child(details)
	box.add_child(wrapped(OdLocale.text(skill[1]), 15, UiTheme.INK))
	var now := Progression.build_unit(dog_id, dog, player.state.slots, player.state.team)
	var preview := wrapped(DogBattle.skill_preview(now), 14, UiTheme.PRIMARY, true)
	preview.name = "SkillPreview"
	box.add_child(preview)


func _skill_steps(data: Dictionary, dog: Dictionary) -> void:
	var skill: Array = Texts.SKILLS[data.skill.kind]
	var description := wrapped(OdLocale.text(skill[1]), 16, UiTheme.INK)
	description.name = "SkillExplanation"
	var hero := HBoxContainer.new()
	hero.add_theme_constant_override("separation", 10)
	var badge := TextureRect.new()
	badge.name = "InspectedSkillIcon"
	badge.texture = SkillArt.BY_KIND[data.skill.kind]
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	badge.custom_minimum_size = Vector2(52, 52)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(badge)
	hero.add_child(description)
	var levels := [1]
	levels.append_array(GameData.economy().skill_tier_levels)
	var rail := HBoxContainer.new()
	rail.name = "SkillMilestones"
	rail.add_theme_constant_override("separation", 6)
	var selected_title := wrapped("", 16, UiTheme.PRIMARY, true)
	selected_title.name = "TierStatus"
	var stats := wrapped("", 16, UiTheme.INK, true)
	stats.name = "TierEffect"
	var group := ButtonGroup.new()
	var active_index := 0
	for i: int in levels.size():
		var level: int = levels[i]
		var reached: bool = dog.level >= level
		if reached:
			active_index = i
		var state_text := OdLocale.text("Đã đạt" if reached else "Chưa đạt")
		var label := OdLocale.text("Cấp %d", level)
		# A future tier is inspectable. No button here trains, spends or writes a save.
		var tab := button(str(level), _show_tier.bind(dog, level, selected_title, stats), 52, 54)
		tab.name = "Tier%d" % level
		tab.accessibility_name = "%s · %s" % [label, state_text]
		tab.tooltip_text = tab.accessibility_name
		tab.focus_mode = Control.FOCUS_ALL
		tab.set_meta("skill_focus_accept", true)
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.icon = UiTheme.icon("check") if reached else SkillArt.LOCK
		tab.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tab.expand_icon = true
		tab.add_theme_constant_override("icon_max_width", 18)
		tab.add_theme_constant_override("h_separation", 3)
		tab.add_theme_stylebox_override("pressed", UiTheme.box(UiTheme.SELECTION, UiTheme.PRIMARY, 2))
		tab.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.ALLY, 2))
		rail.add_child(tab)
	var active := rail.get_child(active_index) as Button
	active.set_pressed_no_signal(true)
	_show_tier(dog, levels[active_index], selected_title, stats)
	var content := [hero, wrapped(OdLocale.text("Mốc cấp · chạm để xem"), 14, UiTheme.MUTED), rail, selected_title, stats]
	var open_button := body.find_child("SkillDetails", true, false) as Button
	var modal: Control = app.popup(OdLocale.text(skill[0]), content, [["Đóng", func() -> void: pass, true]])
	modal.set_meta("return_focus_to", open_button.get_path())
	var close := modal.find_children("*", "Button", true, false).back() as Button
	close.focus_mode = Control.FOCUS_ALL
	close.set_meta("skill_focus_accept", true)
	close.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.ALLY, 2))
	var cycle := rail.get_children()
	cycle.append(close)
	for i: int in cycle.size():
		var item := cycle[i] as Button
		item.focus_next = item.get_path_to(cycle[(i + 1) % cycle.size()])
		item.focus_previous = item.get_path_to(cycle[(i - 1 + cycle.size()) % cycle.size()])
	active.grab_focus()


func _show_tier(dog: Dictionary, level: int, status: Label, detail: Label) -> void:
	var trial := dog.duplicate()
	trial.level = level
	var unit := Progression.build_unit(dog_id, trial, player.state.slots, player.state.team)
	var state_text := OdLocale.text("Đã đạt" if dog.level >= level else "Chưa đạt")
	status.text = "%s · %s · ×%.2f" % [OdLocale.text("Cấp %d", level), state_text, unit.skill_pm / 1000.0]
	detail.text = DogBattle.skill_preview(unit)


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


func _level_up(target: int) -> void:
	if app.done(player.level_up(dog_id, target), "equip"):
		app.go("dog", {"dog": dog_id})
