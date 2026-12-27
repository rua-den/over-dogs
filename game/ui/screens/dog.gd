extends "res://ui/screens/screen.gd"
## Trang một cún: hình, chỉ số, kỹ năng và tăng trưởng. Kho đồ độc lập.

const SkillArt := preload("res://ui/screens/dog_skill_art.gd")
const BagScreen = preload("res://ui/screens/bag.gd")

var dog_id: String = ""
var max_button: Button
var star_button: Button
var focus_button: Button
var view: Control
## Display-only context from the last battle hint; never part of player/save.
var hint_target_level := 0
var hint_stage := 0
var hint_formation: Array[int] = []
var hint_team: Array = []
var hint_selected_team: Array = []
var hint_button: Button
var hint_retry_button: Button
var hint_title: Label
var hint_shortage: Label


func back() -> void:
	if app.recovery_back(true):
		return
	app.go("dogs")


func build() -> void:
	DogView.yard_backdrop(self)
	var requested: Variant = args.get("dog", player.starter_id())
	dog_id = requested if requested is String and player.state.dogs.has(requested) else player.state.team[0]
	var target: Variant = args.get("hint_target_level", 0)
	# A target belongs only to the exact owned dog in the route, not the normal
	# profile fallback. Invalid/missing hints keep the ordinary view.
	if requested is String and requested == dog_id and target is int and target > 0 and target <= GameData.economy().growth.max_level and app.unlocked("level"):
		hint_target_level = target
		_read_retry_context()
	var data := GameData.dog(dog_id)
	var dog: Dictionary = player.state.dogs[dog_id]
	frame("%s · %s" % [player.dog_name(dog_id), OdLocale.text(data.breed)])

	var head := pinned_row(6)
	head.name = "ProfilePortraitRow"
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	view = _big_view(data.art, dog)
	view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(view)
	if args.get("changed", false) and view is DogView:
		view.celebrate()

	_build_level_hint(dog)
	var status_row := row(body, 4)
	status_row.add_child(wrapped(OdLocale.text("%s · tầm %d", [OdLocale.text(Texts.ROLES[data.role]), data.range]), 14, UiTheme.PRIMARY, true))

	# The ordinary +1 footer is always visible. Show exact current stats and
	# next-level gains before skill/equipment, but never displace a tested hint.
	_build_level(dog)
	_build_skill(data, dog)
	_equipped_strip(dog.gear)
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


## First scroll card after the portrait: preserve the exact tested target and
## quote the whole remaining cost. Ordinary footer still upgrades one level.
func _build_level_hint(dog: Dictionary) -> void:
	if hint_target_level <= 0:
		return
	var box := card(body, UiTheme.PRIMARY)
	box.name = "LevelHintCard"
	var current: int = dog.level
	var suggested := "Mức đề xuất" if OdLocale.language == "vi" else "Suggested target"
	var title := OdLocale.text("%s cấp %d → %d", [player.dog_name(dog_id), current, hint_target_level])
	if current >= hint_target_level:
		title = "%s · %s" % [OdLocale.text("Đã đạt"), OdLocale.text("Cấp %d", hint_target_level)]
	hint_title = wrapped("%s\n%s" % [suggested, title], 16, UiTheme.PRIMARY, true, true)
	hint_title.name = "HintTarget"
	hint_title.accessibility_name = hint_title.text
	box.add_child(hint_title)
	if current >= hint_target_level:
		_build_hint_retry(box)
		return

	var cost := _hint_cost(current, hint_target_level)
	var caption := "%s → %s · %s" % [OdLocale.text("Lên cấp"), OdLocale.text("Cấp %d", hint_target_level), OdLocale.text("%s cơm", Player.group(cost))]
	hint_button = button(caption, _apply_level_hint.bind(dog_id, hint_target_level, current, cost), 56, 52)
	hint_button.name = "HintUpgradeTarget"
	hint_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_button.accessibility_name = caption
	hint_button.tooltip_text = caption
	UiTheme.decorate(hint_button, "rice", 22)
	UiTheme.set_gold(hint_button, true)
	hint_button.disabled = player.state.rice < cost
	box.add_child(hint_button)
	if hint_button.disabled:
		hint_shortage = wrapped(OdLocale.text("Thiếu %s cơm", Player.group(cost - player.state.rice)), 14, UiTheme.MUTED, true, true)
		hint_shortage.name = "HintShortage"
		hint_shortage.accessibility_name = hint_shortage.text
		box.add_child(hint_shortage)
	_build_hint_retry(box)


func _read_retry_context() -> void:
	var stage: Variant = args.get("hint_stage", 0)
	var cells: Variant = args.get("hint_formation", [])
	var team: Variant = args.get("hint_team", [])
	if not stage is int or stage < 1 or stage > app.max_open_stage() or not cells is Array or not team is Array:
		return
	var selected: Variant = args.get("hint_selected_team",team)
	if not selected is Array or selected != player.team_for_stage(stage): return
	var is_relay: bool = GameData.stage(stage).get("goal","") == "relay"
	if cells.size() != team.size() or cells.is_empty(): return
	if is_relay:
		if player.restoration_squad(stage,team).size() != team.size(): return
	elif team != selected:
		return
	var checked: Array[int] = []
	for cell: Variant in cells:
		if not cell is int or cell < 15 or cell >= 30 or checked.has(cell):
			return
		checked.append(cell)
	if is_relay and DogBattle.check(Progression.stage_for_battle(stage),checked,player.restoration_squad(stage,team),Progression.foe_pm(stage)) != "": return
	hint_selected_team = selected.duplicate()
	hint_stage = stage
	hint_formation = checked
	hint_team = team.duplicate()


func _retry_context_valid() -> bool:
	return hint_stage > 0 and hint_stage <= app.max_open_stage() and not hint_formation.is_empty() and hint_selected_team == player.team_for_stage(hint_stage)


func _build_hint_retry(box: VBoxContainer) -> void:
	if not _retry_context_valid():
		return
	var original := "Đội hình cũ" if OdLocale.language == "vi" else "Original formation"
	var caption := "%s · %s" % [OdLocale.text("Đánh lại màn %d", hint_stage), original]
	hint_retry_button = button(caption, _retry_hint_setup)
	hint_retry_button.name = "HintRetry"
	hint_retry_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_retry_button.accessibility_name = caption
	hint_retry_button.tooltip_text = caption
	UiTheme.decorate(hint_retry_button, "sword", 20)
	box.add_child(hint_retry_button)


func _retry_hint_setup() -> void:
	if app.screen != self or not _retry_context_valid():
		return
	var cells: Array[int] = hint_formation.duplicate()
	app.open_stage(hint_stage)
	# Clicking Retry is the explicit choice to restore the tested layout.
	# A normal change has its own formation_changed bookkeeping. Neither
	# opening the hint nor leaving a dog profile modifies formation.
	if app.battle != null and app.battle.stage.get("goal") == "relay":
		app.battle.restore_relay_layout(hint_team,cells)
		return
	if app.battle != null and app.battle.formation != cells:
		app.battle.formation.assign(cells)
		app.battle.formation_changed.emit(app.battle.formation)
		app.battle.enter_setup()


func _hint_cost(current: int, target: int) -> int:
	var total := 0
	for level: int in range(current, target):
		total += Progression.level_cost(level)
	return total


## The button is an explicit opt-in. Revalidate a stale quote on click and
## rebuild instead of charging more/differently from what the user saw.
func _apply_level_hint(id: String, target: int, quoted_level: int, quoted_cost: int) -> void:
	if app.screen != self or id != dog_id or target != hint_target_level or not player.state.dogs.has(id) or not app.unlocked("level"):
		return
	var level: int = player.state.dogs[id].level
	if target <= level or target > GameData.economy().growth.max_level or level != quoted_level or _hint_cost(level, target) != quoted_cost or player.state.rice < quoted_cost:
		_refresh_profile()
		return
	_level_up(target)


## Context remains on same-profile edits and voluntary one-level upgrades.
## Leaving via Back or opening another dog uses an ordinary profile route.
func _refresh_profile() -> void:
	var route := {"dog": dog_id}
	if hint_target_level > 0:
		route["hint_target_level"] = hint_target_level
		if _retry_context_valid():
			route["hint_stage"] = hint_stage
			route["hint_formation"] = hint_formation.duplicate()
			route["hint_team"] = hint_team.duplicate()
			route["hint_selected_team"] = hint_selected_team.duplicate()
	app.go("dog", route)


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
			outline.modulate = Color(1, 1, 1, 0.82)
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
	box.name = "ProfileSkillCard"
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
	if preview.text.contains("ATB"):
		box.add_child(_atb_context("ProfileAtbContext", 13))


func _atb_context(node_name: String, font_size: int) -> Label:
	var note := wrapped(OdLocale.text("ATB = thanh lượt. Đầy thanh thì hành động."), font_size, UiTheme.MUTED)
	note.name = node_name
	return note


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
		tab.add_theme_stylebox_override("pressed", UiTheme.hud_skin("selected_tile"))
		tab.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.ALLY, 2))
		rail.add_child(tab)
	var active := rail.get_child(active_index) as Button
	active.set_pressed_no_signal(true)
	_show_tier(dog, levels[active_index], selected_title, stats)
	var content := [hero, wrapped(OdLocale.text("Mốc cấp · chạm để xem"), 14, UiTheme.MUTED), rail, selected_title, stats]
	if stats.text.contains("ATB"):
		content.append(_atb_context("SkillAtbContext", 14))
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
	# 320×568 still gets a pinned, crisp hero, with 28 extra logical pixels
	# of reading room. Tall phones/desktop keep the original 140px art.
	var side := 112.0 if app._host.size.y <= 660.0 else 140.0
	if not dog.gear.is_empty():
		return DogView.make(art, side, dog.gear, "right")
	var hero := portrait(art, side)
	hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return hero


func _build_level(dog: Dictionary) -> void:
	var box := card(body)
	box.name = "ProfileStatsCard"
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
	var tip := wrapped(OdLocale.text("Tốc cao → thanh lượt đầy nhanh hơn."), 13, UiTheme.MUTED, false, true)
	tip.name = "ProfileSpeedContext"
	box.add_child(tip)
	var reach := player.max_affordable_level(dog_id)
	# While a tested target is outstanding, do not offer a second ambiguous
	# multi-level "max" button that may spend beyond it. Footer is still +1.
	if reach > int(dog.level) + 1 and hint_target_level <= int(dog.level):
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
	var number := wrapped(value, 15, UiTheme.INK, true, true)
	number.name = "StatValue_" + id
	column.add_child(number)
	column.accessibility_name = "%s: %s" % [OdLocale.text(label), value]
	if id == "speed":
		column.tooltip_text = OdLocale.text("Tốc cao → thanh lượt đầy nhanh hơn. Đầy thanh thì hành động.")
		column.accessibility_name += ". " + column.tooltip_text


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
				_refresh_profile())
		UiTheme.decorate(star_button, "star", 22)
		star_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		star_button.disabled = have < cost
		line.add_child(star_button)
	var focused: bool = player.state.focus == dog_id
	focus_button = button(OdLocale.text("✓ Đang nhận mảnh" if focused else "Nhận mảnh"), func() -> void:
		if app.done(player.set_focus(dog_id)):
			_refresh_profile())
	focus_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(focus_button)


func _level_up(target: int) -> void:
	if app.done(player.level_up(dog_id, target), "equip"):
		_refresh_profile()
