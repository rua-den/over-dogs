extends "res://ui/screens/screen.gd"
## Sân nhà: đàn đi lại; bát cơm, rương, máy ảnh chạm ngay trong sân.

const YardDisplay := preload("res://ui/i18n/yard_display.gd")
const Gate := preload("res://ui/gate_display.gd")
const YardDog := preload("res://ui/screens/yard_dog.gd")
const YardItem := preload("res://ui/screens/yard_item.gd")
const GearButton := preload("res://ui/screens/gear_button.gd")
const YARD := preload("res://assets/bg/san-nha.png")
## Chỗ đặt đồ vật, theo điểm ảnh của tranh sân; bát vẽ sẵn trong tranh.
const BOWL := Vector2(729, 290)
const CHEST := Vector2(520, 352)
const CAMERA := Vector2(250, 410)
## Khoảng cách tối thiểu giữa hai bàn chân: ngang, dọc.
const ROOM := Vector2(58, 36)

var dogs: Array = []
var goal_button: Button
var chest_button: Button
var photo_button: Button
var lesson_button: Button
var reward_button: Button
var settings_button: Button
var dogs_button: Button
var bag_button: Button
var team_button: Button
var map_button: Button
var modes_button: Button
var bowl_button: Button

var _yard: Control
var _tasks: HBoxContainer
var _bottom: VBoxContainer
var _speaker: Button


func build() -> void:
	var picture := TextureRect.new()
	picture.texture = YARD
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	_yard = Control.new()
	_yard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_yard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_yard)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin_box(self).add_child(column)
	var hud := PanelContainer.new()
	var header_skin := UiTheme.panel_box(UiTheme.BG, UiTheme.BORDER)
	header_skin.set_content_margin_all(6.0)
	hud.add_theme_stylebox_override("panel", header_skin)
	column.add_child(hud)
	var strip := row(hud)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	strip.add_child(words)
	var pack := UiTheme.label(OdLocale.text("Đàn %s · %d cún", [player.dog_name(player.starter_id()), player.state.dogs.size()]), 15, UiTheme.INK, true)
	pack.clip_text = true
	pack.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(pack)
	build_resource_strip(words)
	# On a fresh save the primary button already opens the first real lesson.
	# Returning packs get a separate one-tap practice replay.
	if player.state.claimed > 0:
		lesson_button = button("", func() -> void: app.open_lesson_map(true), 52, 52)
		UiTheme.icon_only(lesson_button, "guide", "Học chơi", 28)
		strip.add_child(lesson_button)
	settings_button = GearButton.new()
	settings_button.tooltip_text = OdLocale.text("Cài đặt")
	settings_button.accessibility_name = settings_button.tooltip_text
	settings_button.pressed.connect(func() -> void: app.go("settings"))
	strip.add_child(settings_button)
	_build_tasks(column)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)

	_bottom = VBoxContainer.new()
	_bottom.add_theme_constant_override("separation", 6)
	column.add_child(_bottom)
	toast_slot(_bottom)
	_build_bottom()

	for id: String in player.state.dogs:
		var dog: Button = YardDog.new()
		dog.setup(id, player.state.dogs[id].gear)
		dog.accessibility_name = player.dog_name(id)
		dog.tooltip_text = dog.accessibility_name
		dog.pressed.connect(_poke.bind(dog))
		dog.spoke.connect(_on_spoke)
		_yard.add_child(dog)
		dogs.append(dog)

	if app.unlocked("meals"):
		bowl_button = _item("bowl", OdLocale.text("Bát cơm"), show_meals)
		_refresh_meal()
	if app.unlocked("chest"):
		chest_button = _item("chest", OdLocale.text("Quà ngày" if player.state.played >= 2 else "Rương"), open_chest)
		var ledger := player.daily_status()
		chest_button.ready_bounce = not ledger.is_empty() and (not ledger.chest or (ledger.finished and not ledger.quest))
		if not ledger.is_empty() and ledger.chest:
			if ledger.split and not ledger.quest:
				chest_button.kind = "quest"
				chest_button.caption(OdLocale.text("Nhiệm vụ"))
			elif ledger.split:
				chest_button.kind = "clock"
				_update_clock()
				var timer := Timer.new()
				timer.wait_time = 1.0
				timer.timeout.connect(_update_clock)
				add_child(timer)
				timer.start()
			else:
				chest_button.hide()
	if app.unlocked("photo"):
		photo_button = _item("photo", OdLocale.text("Ảnh đàn"), func() -> void: app.go("photo"))
	if args.get("handbook", false):
		_guide.call_deferred(0)
	resized.connect(_layout)
	_layout.call_deferred()


func _guide(index: int) -> void:
	var steps := [
		["paw", "Đàn chó", "Chạm chân cún, chọn một bạn rồi chạm tên chiêu để xem sức mạnh."],
		["bag", "Kho đồ", "Chọn cún và ô đồ. Xem chỉ số thay đổi trước khi mặc."],
		["team", "Đội", "Chọn đủ 5 cún. Nếu đàn còn ít, hàng xóm sẽ tự sang giúp."],
		["map", "Bản đồ", "Chọn màn sáng trên đường mòn. Xem quái và mục tiêu trước khi đánh."],
		["sword", "Xếp đội", "Kéo cún đỡ đòn lên trước, cún đánh xa ra sau. Thanh vàng đầy thì cún tự hành động."],
		["rice", "Bát cơm", "Thắng trận để lấy cơm nâng cấp. Sau màn 3, chạm bát cơm ở sân để chọn bữa tăng sức."]
	]
	var step: Array = steps[index]
	var pic := TextureRect.new()
	pic.texture = UiTheme.icon(step[0])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(0, 54)
	var actions := []
	if index + 1 < steps.size():
		actions.append(["Tiếp", _guide.bind(index + 1), true])
	if index > 0:
		actions.append(["Lùi", _guide.bind(index - 1)])
	actions.append(["Đóng", func() -> void: pass, index == steps.size() - 1])
	var dialog: Control = app.popup("%d/%d · %s" % [index + 1, steps.size(), OdLocale.text(step[1])],
			[pic, wrapped(OdLocale.text(step[2]), 17, UiTheme.INK, false, true)], actions)
	for node: Button in dialog.find_children("*", "Button", true, false):
		if node.text == OdLocale.text("Lùi"):
			UiTheme.icon_only(node, "back", "Lùi")


func _update_clock() -> void:
	if player.state.day != str(app.today.call()) and app.overlay == null:
		app.go("home")
		return
	var now := Time.get_time_dict_from_system()
	var left := 86400 - int(now.hour) * 3600 - int(now.minute) * 60 - int(now.second)
	@warning_ignore("integer_division")
	chest_button.caption("%02d:%02d:%02d" % [left / 3600, left / 60 % 60, left % 60])


func _item(kind: String, text: String, action: Callable) -> Button:
	var node: Button = YardItem.new()
	node.setup(kind, text)
	node.accessibility_name = text
	node.pressed.connect(action)
	add_child(node)
	return node


## Context stays by the purse; keep the bottom dock for travel and navigation.
func _build_tasks(column: VBoxContainer) -> void:
	var has_goal: bool = app.unlocked("level")
	var has_reward: bool = app.has_pending_rewards() and not app.practice_lesson
	if not (has_goal or has_reward):
		return
	_tasks = row(column, 6)
	_tasks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if has_goal:
		var goal: Dictionary = player.next_goal()
		var caption: String = OdLocale.text("Đội tối đa cấp")
		var badge := "check"
		if goal.kind != "done":
			caption = "%s → %s" % [player.dog_name(goal.dog), OdLocale.text("Cấp %d", goal.level)]
			badge = "upgrade" if goal.missing == 0 else "rice"
			if goal.missing > 0:
				caption += "\n" + OdLocale.text("Thiếu %s cơm", Player.group(goal.missing))
		goal_button = button(caption, _go_goal, 52, 52)
		goal_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		goal_button.add_theme_font_size_override("font_size", 14)
		goal_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		goal_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		goal_button.accessibility_name = YardDisplay.goal(player, goal)
		goal_button.tooltip_text = goal_button.accessibility_name
		UiTheme.decorate(goal_button, badge, 23)
		_tasks.add_child(goal_button)
	if has_reward:
		reward_button = button(OdLocale.text("Quà trận"), app.show_pending_rewards, 82, 52)
		reward_button.add_theme_font_size_override("font_size", 14)
		reward_button.accessibility_name = OdLocale.text("Xem phần thưởng")
		reward_button.tooltip_text = reward_button.accessibility_name
		UiTheme.decorate(reward_button, "chest", 20)
		_tasks.add_child(reward_button)


func _build_bottom() -> void:
	var actions := row(_bottom, 6)
	var nav := row(_bottom, 4)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	if app.unlocked("level"):
		dogs_button = _nav(nav, OdLocale.text("Đàn chó"), func() -> void: app.go("dogs"))
	if app.unlocked("gear") or app.unlocked("level"):
		bag_button = _nav(nav, OdLocale.text("Kho đồ"), func() -> void: app.go("bag"))
	if app.unlocked("team"):
		team_button = _nav(nav, OdLocale.text("Đội"), func() -> void: app.go("team"))
	map_button = _nav(nav, OdLocale.text("Bản đồ"), func() -> void: app.go("map"))

	for pair: Array in [[dogs_button, "paw"], [bag_button, "bag"], [team_button, "team"], [map_button, "map"]]:
		if pair[0] != null:
			UiTheme.icon_only(pair[0], pair[1], pair[0].text)
	# B1's dock uses a tiny caption under each pictogram. Keep those captions
	# visible on touch screens instead of requiring hover or repeated guesses.
	for entry: Array in [[dogs_button, "Đàn chó"], [bag_button, "Kho đồ"], [team_button, "Đội"], [map_button, "Bản đồ"]]:
		var nav_button: Button = entry[0]
		if nav_button == null:
			continue
		# Four destinations share the dock equally. Before they unlock, keep the
		# single map/partial set compact rather than stretching a secondary action.
		nav_button.custom_minimum_size.x = 52 if nav.get_child_count() == 4 else 76
		nav_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if nav.get_child_count() == 4 else Control.SIZE_SHRINK_CENTER
		nav_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		nav_button.add_theme_constant_override("icon_max_width", 20)
		var label := UiTheme.label(OdLocale.text(entry[1]), 12, UiTheme.INK, true)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nav_button.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = -20
		label.offset_bottom = -4
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var next: int = Gate.default_stage(int(player.state.claimed),app.max_open_stage())
	var all_done: bool = player.state.claimed >= GameData.stage_count()
	if player.frontier_story_pending():
		primary_button = button(OdLocale.text("Đọc đoạn kết"), func() -> void: app.go("reward", {"epilogue_only": true}))
	elif player.state.claimed == 0:
		primary_button = button(OdLocale.text("Học chơi · Màn 1"), func() -> void: app.open_lesson_map(false))
	else:
		primary_button = button(OdLocale.text("Chơi lại màn %d" if all_done or next <= player.state.claimed else "Đi tiếp: Màn %d", next),
				func() -> void: app.open_stage(next))
	UiTheme.decorate(primary_button, "sword")
	UiTheme.set_gold(primary_button, true)
	primary_button.add_theme_font_size_override("font_size", 16)
	primary_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	primary_button.accessibility_name = primary_button.text
	actions.add_child(primary_button)
	if app.unlocked("tower") or app.unlocked("weekly") or app.unlocked("expedition"):
		modes_button = button(OdLocale.text("Chế độ"), _show_modes, 82, 52)
		modes_button.name = "YardModes"
		modes_button.focus_mode = Control.FOCUS_ALL
		modes_button.set_meta("skill_focus_accept", true)
		modes_button.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.ALLY, 2))
		modes_button.add_theme_font_size_override("font_size", 14)
		modes_button.accessibility_name = modes_button.text
		UiTheme.decorate(modes_button, "flag", 16)
		actions.add_child(modes_button)


func _show_modes() -> void:
	var entries: Array = []
	var routes: Array[String] = []
	for entry: Array in [["tower", "Tháp đèn"], ["weekly", "Trùm tuần"], ["expedition", "Viễn chinh vô tận"]]:
		var route := String(entry[0])
		if app.unlocked(route):
			entries.append([entry[1], app.go.bind(route)])
			routes.append(route)
	entries.append(["Đóng", func() -> void: pass])
	var modal: Control = app.popup("Chế độ", [], entries)
	modal.set_meta("return_focus_to", modes_button.get_path())
	var choices := modal.find_children("*", "Button", true, false)
	for i: int in choices.size():
		var choice: Button = choices[i]
		choice.name = "Mode_" + routes[i] if i < routes.size() else "CloseModes"
		choice.accessibility_name = choice.text
		choice.focus_mode = Control.FOCUS_ALL
		choice.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.ALLY, 2))
	var first: Button = choices.front()
	first.grab_focus()
	# The shared dialog's CenterContainer covers the backdrop; only this menu
	# treats a release outside its panel as dismissal. Never click through.
	var backdrop := modal.find_children("*", "CenterContainer", true, false)[0] as CenterContainer
	var panel := backdrop.get_child(0) as PanelContainer
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT) or ev is InputEventScreenTouch:
			var point: Vector2 = backdrop.get_global_transform() * ev.position
			if not panel.get_global_rect().has_point(point):
				backdrop.accept_event()
				if not ev.pressed:
					_dismiss_modes_if_current.call_deferred(weakref(modal)))


func _dismiss_modes_if_current(ref: WeakRef) -> void:
	var modal: Control = ref.get_ref()
	if is_instance_valid(modal) and app.overlay == modal:
		app.close_popup()


## Mục tiêu dẫn tới nơi làm được nó: đủ cơm thì tới cún, thiếu thì đi đánh.
func _go_goal() -> void:
	var goal := player.next_goal()
	if goal.kind == "done":
		app.go("dogs")
	elif goal.missing == 0:
		app.go("dog", {"dog": goal.dog})
	else:
		app.go("map")


func _nav(parent: Control, text: String, action: Callable) -> Button:
	var node := button(text, action, 52, 52)
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.add_theme_font_size_override("font_size", 14)
	parent.add_child(node)
	return node


## Khoảng sân cún được đi: dưới các đồ vật, trên các nút.
func yard_rect() -> Rect2:
	var top := maxf(150.0, size.y * 0.24)
	for node: Button in [bowl_button, chest_button, photo_button]:
		if node != null and node.visible:
			top = maxf(top, node.position.y + node.size.y - 14.0)
	var bottom := _bottom.global_position.y - global_position.y - 4.0
	return Rect2(14, top, size.x - 28, maxf(bottom - top, YardDog.SIDE))


## Điểm trên tranh sân -> điểm trên màn.
func _on_picture(at: Vector2) -> Vector2:
	var cover := maxf(size.x / YARD.get_width(), size.y / YARD.get_height())
	return (size - YARD.get_size() * cover) / 2.0 + at * cover


func _layout() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	var above_items := 74.0
	if _tasks != null:
		above_items = maxf(above_items, _tasks.global_position.y - global_position.y + _tasks.size.y + 4.0)
	for pair: Array in [[bowl_button, BOWL], [chest_button, CHEST], [photo_button, CAMERA]]:
		if pair[0] != null:
			var at := _on_picture(pair[1]) - Vector2(YardItem.SIDE.x / 2.0, 30.0)
			pair[0].position = at.clamp(Vector2(8, above_items), size - YardItem.SIDE - Vector2(8, 0))
	var rect := yard_rect()
	var spots: Array[Vector2] = [Vector2(0.5, 0.55), Vector2(0.08, 0.15), Vector2(0.85, 0.2), Vector2(0.1, 0.9),
		Vector2(0.9, 0.85), Vector2(0.45, 0.02), Vector2(0.62, 1.0), Vector2(0.27, 0.45), Vector2(1.0, 0.55),
		Vector2(0.0, 0.55), Vector2(0.72, 0.55), Vector2(0.32, 0.85)]
	for i: int in dogs.size():
		dogs[i].place(rect, rect.position + spots[i % spots.size()] * (rect.size - dogs[i].size))


## Cún giữ khoảng cách và xếp trước sau theo bàn chân.
func _process(_delta: float) -> void:
	# Thông báo trong thanh dưới có thể đổi vùng trống mà màn không hề resize.
	# Giữ đúng cún và đích đi hiện tại, chỉ kéo lại khi vùng sân thực sự đổi.
	var current := yard_rect()
	for dog: Button in dogs:
		if dog.area != current:
			dog.fit_area(current)
	for i: int in dogs.size():
		for j: int in range(i + 1, dogs.size()):
			var a: Button = dogs[i]
			var b: Button = dogs[j]
			var gap: Vector2 = (b.position - a.position) / ROOM
			var near := gap.length()
			if near >= 1.0:
				continue
			var push: Vector2 = (gap.normalized() if near > 0.001 else Vector2.RIGHT) * (1.0 - near) * ROOM * 0.12
			# Con đang diễn trò giữ đường của nó, con kia tránh ra.
			if not a.busy:
				a.nudge(-push if not b.busy else -push * 2.0)
			if not b.busy:
				b.nudge(push if not a.busy else push * 2.0)
	var order := dogs.duplicate()
	order.sort_custom(func(a: Button, b: Button) -> bool: return a.position.y < b.position.y)
	for i: int in order.size():
		if order[i].get_index() != i:
			_yard.move_child(order[i], i)


func _refresh_meal() -> void:
	if bowl_button == null:
		return
	var meal: Dictionary = player.state.meal
	bowl_button.caption("%s ×%d" % [OdLocale.text(Player.MEALS[meal.id].name), meal.left] if meal.left > 0 else OdLocale.text("Bát cơm"))


## Mỗi lúc chỉ một con nói.
func _on_spoke(dog: Button) -> void:
	if _speaker != null and _speaker != dog:
		_speaker.hush()
	_speaker = dog


func _poke(dog: Button) -> void:
	app.play("ball")
	dog.react(dogs.filter(func(other: Button) -> bool: return other != dog))


func show_meals() -> void:
	show_meal_picker(_eat)

func _eat(id: String) -> void:
	if app.done(player.choose_meal(id), "feed"):
		app.show_toast(OdLocale.text("Cả đàn ăn %s.", OdLocale.text(Player.MEALS[id].name).to_lower()))
		_refresh_meal()
		for dog: Button in dogs:
			dog.hop()


func open_chest() -> void:
	if player.state.played >= 2:
		app.go("daily")
		return
	var got := player.claim_daily()
	if not got.ok:
		app.show_toast("Rương hôm nay đã mở. Mai quay lại nhé." if got.reason == "claimed" else Player.REASONS[got.reason])
		return
	app.save_now()
	refresh_money()
	chest_button.ready_bounce = false
	chest_button.hide()
	if app.unsaved != "":
		app.popup("Chưa lưu được", [wrapped(OdLocale.text("Quà trong rương đang được giữ, chưa vào kho."), 16, UiTheme.INK, false, true)],
				[["Đóng", func() -> void: app.go("home"), true]])
		return
	app.play("equip")
	var lines: Array = [wrapped(OdLocale.text("+%s cơm", Player.group(got.reward.rice)), 18, UiTheme.INK, true, true),
		wrapped(OdLocale.text("+%s đá rèn", Player.group(got.reward.stone)), 18, UiTheme.INK, true, true)]
	for id: String in got.reward.shards:
		lines.append(wrapped(OdLocale.text("+%d mảnh %s", [got.reward.shards[id], player.dog_name(id)]), 18, UiTheme.INK, true, true))
	app.popup("Rương vắng nhà", lines, [["Nhận", func() -> void: app.go("home"), true]])
