extends "res://ui/screens/screen.gd"
## Chỉ hiện đường đi đã có trong dữ liệu, không vẽ chỗ giữ sẵn cho màn chưa làm.

const PER_CHAPTER := 10
const NODE := 58.0
const BOSS := 96.0
const STEP := 80.0
const TEMP_MAP := preload("res://assets/bg/map-2.webp")
## Vị trí ngang (0..1) của từng màn, đi từ dưới lên.
const SWAY: Array[float] = [0.12, 0.44, 0.76, 0.92, 0.62, 0.28, 0.06, 0.34, 0.68, 0.48]

var selected: int = 1
var chapter: int = 1
var stage_buttons: Dictionary = {}
var chapter_buttons: Array[Button] = []
var fight_button: Button
var trail_scroll: ScrollContainer
var head_marker: TextureRect
var chapter_scroll: ScrollContainer
var route_status: Label
var tower_button: Button
var weekly_button: Button

var _trail: Control
var _map_window: Control
var _field: TextureRect
var _info: VBoxContainer
var _routes: Dictionary = {}
var _chapters: Dictionary = {}


func build() -> void:
	frame("Bản đồ", false)
	var next: int = app.max_open_stage()
	selected = clampi(int(args.get("stage", next)), 1, next)
	chapter = int(GameData.stage(selected).chapter)
	for stage: Dictionary in GameData.data().campaign.stages:
		var ids: Array = _routes.get_or_add(int(stage.chapter), [])
		ids.append(int(stage.id))
	for entry: Dictionary in GameData.data().campaign.chapters:
		_chapters[int(entry.id)] = entry

	var tabs: HBoxContainer
	if _routes.size() > 2:
		# Sáu tên chương không thể nằm cùng một hàng ở 320 px. Giữ tên đầy đủ
		# và để cuộn ngang bằng cảm ứng hoặc thanh cuộn trên máy tính.
		chapter_scroll = ScrollContainer.new()
		chapter_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		chapter_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		body.add_child(chapter_scroll)
		tabs = row(chapter_scroll)
	else:
		tabs = row(body)
	for id: int in _routes:
		var name_text: String = OdLocale.text(_chapters[id].name) if _chapters.has(id) else OdLocale.text("Chương %d", id)
		var tab := button(name_text, _pick_chapter.bind(id), 56, 52)
		tab.set_meta("chapter_id", id)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.disabled = int(_routes[id].front()) > next
		tabs.add_child(tab)
		chapter_buttons.append(tab)
	route_status = wrapped("", 14, UiTheme.MUTED, true)
	if app.unlocked("tower"):
		var links := row(body, 4)
		links.add_child(route_status)
		tower_button = button("Tháp đèn", func() -> void: app.go("tower"), 94, 52)
		links.add_child(tower_button)
		if app.unlocked("weekly"):
			weekly_button = button("Trùm tuần", func() -> void: app.go("weekly"), 96, 52)
			links.add_child(weekly_button)
	else:
		body.add_child(route_status)

	var window := Control.new()
	_map_window = window
	resized.connect(_fit_map_window)
	window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	window.custom_minimum_size = Vector2(0, 170)
	window.clip_contents = true
	body.add_child(window)
	_field = TextureRect.new()
	_field.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_field.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.modulate = Color(0.91, 0.94, 0.88)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(_field)
	trail_scroll = ScrollContainer.new()
	trail_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	trail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	window.add_child(trail_scroll)
	_trail = Control.new()
	_trail.custom_minimum_size = Vector2(0, STEP + 64.0)
	_trail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trail.mouse_filter = Control.MOUSE_FILTER_PASS
	_trail.draw.connect(_draw_trail)
	_trail.resized.connect(_place)
	trail_scroll.add_child(_trail)

	_info = card(body, UiTheme.GOLD)
	fight_button = primary("", func() -> void: app.open_stage(selected))
	UiTheme.decorate(fight_button, "sword")
	_show_chapter()


func _pick_chapter(value: int) -> void:
	var ids: Array = _routes.get(value, [])
	var next: int = app.max_open_stage()
	if ids.is_empty() or int(ids.front()) > next:
		return
	chapter = value
	selected = ids.front()
	for n: int in ids:
		if n <= next:
			selected = n
	_show_chapter()


func _show_chapter() -> void:
	for tab: Button in chapter_buttons:
		UiTheme.set_gold(tab, int(tab.get_meta("chapter_id")) == chapter)
	var meta: Dictionary = _chapters.get(chapter, {})
	var path := String(meta.get("map_art", "res://assets/bg/map-%d.webp" % chapter))
	var background := load(path) as Texture2D if ResourceLoader.exists(path, "Texture2D") else null
	_field.texture = background if background != null else TEMP_MAP
	var ids: Array = _routes[chapter]
	var cleared := ids.filter(func(n: int) -> bool: return n <= player.state.claimed).size()
	route_status.text = OdLocale.text("Chương %d · Đã qua %d/%d màn", [chapter, cleared, ids.size()])
	if background == null or meta.get("art_temporary", false) == true:
		route_status.text += OdLocale.text(" · Nền tạm")
	if player.frontier_story_pending():
		route_status.text += "\n" + OdLocale.text(Player.REASONS.epilogue_pending)
	for node: Node in _trail.get_children():
		_trail.remove_child(node)
		node.queue_free()
	stage_buttons.clear()
	head_marker = null
	_trail.custom_minimum_size.y = STEP * ids.size() + 64.0
	for n: int in ids:
		stage_buttons[n] = _node(n)
	if app.max_open_stage() > player.state.claimed and stage_buttons.has(player.state.claimed + 1):
		head_marker = TextureRect.new()
		var lead: String = GameData.dog(player.state.team[0]).art
		head_marker.texture = load("res://assets/portraits/%s.webp" % lead)
		head_marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		head_marker.size = Vector2(48, 44)
		head_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_trail.add_child(head_marker)
	_place()
	_show_info()
	_scroll_to_current.call_deferred()


func _boss(n: int) -> bool:
	# Legacy Xóm nhỏ used a five-stage visual rhythm. Expansion bosses are
	# explicitly authored; never promote an ordinary fifth stage by its number.
	return GameData.stage(n).get("boss", n <= Player.CORE_STAGE_COUNT and n % 5 == 0) == true


## Quái đầu đàn của màn trùm (con đầu danh sách).
func _node(n: int) -> Button:
	var side := BOSS if _boss(n) else NODE
	var done: bool = n <= player.state.claimed
	var label := "✓ %d" % n if done else str(n)
	var node: Button
	if _boss(n):
		var face := DogView.make(GameData.foe(GameData.stage(n).foes[0].foe).art, 76, {}, "down")
		var words := UiTheme.label((OdLocale.text("Trùm ") if n % PER_CHAPTER == 0 or n > Player.CORE_STAGE_COUNT else "") + label, 13, UiTheme.INK, true)
		node = tile(_pick.bind(n), Vector2(side, side), [face, words])
	else:
		node = button(label, _pick.bind(n), side, side)
	node.disabled = n > app.max_open_stage()
	if not _boss(n):
		node.add_theme_font_size_override("font_size", 17)
		if node.disabled:
			UiTheme.decorate(node, "lock", 16)
		elif done:
			node.text = str(n)
			UiTheme.decorate(node, "check", 16)
	node.size = Vector2(side, side)
	_trail.add_child(node)
	return node


func _style(node: Button, n: int) -> void:
	var done: bool = n <= player.state.claimed
	var fill := UiTheme.PANEL_HI
	if n > app.max_open_stage():
		fill = Color("#1b3a30")
	elif not done:
		fill = UiTheme.GOLD
	elif _boss(n):
		fill = Color("#7a3b30")
	var border := Color.WHITE if n == selected else (UiTheme.GOLD if done else Color("#4d8570"))
	var style := UiTheme.box(fill, border, 4 if n == selected else 3)
	style.set_corner_radius_all(int(node.size.x / 2.0))
	style.set_content_margin_all(2)
	style.shadow_color = Color("#34220da0")
	style.shadow_offset = Vector2(0, 4)
	style.shadow_size = 3
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		node.add_theme_stylebox_override(state, style)
	var ink := UiTheme.GOLD_INK if fill == UiTheme.GOLD else UiTheme.INK
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		node.add_theme_color_override(state, ink)
	for words: Node in node.find_children("*", "Label", true, false):
		words.add_theme_color_override("font_color", ink)


## Tâm của màn thứ index trong chương.
func _spot(index: int) -> Vector2:
	var span := _trail.size.x - BOSS - 16.0
	return Vector2(8.0 + BOSS / 2.0 + span * SWAY[index % SWAY.size()], STEP * (stage_buttons.size() - 1 - index) + BOSS / 2.0 + 30.0)


func _place() -> void:
	var index := 0
	for n: int in stage_buttons:
		var node: Button = stage_buttons[n]
		node.position = _spot(index) - node.size / 2.0
		index += 1
	if head_marker != null:
		var node: Button = stage_buttons[player.state.claimed + 1]
		head_marker.position = node.position + Vector2((node.size.x - head_marker.size.x) / 2.0, -34.0)
	_trail.queue_redraw()


## Đường mòn cong qua các màn.
func _draw_trail() -> void:
	var ids := stage_buttons.keys()
	for i: int in range(ids.size() - 1):
		var a := _spot(i)
		var b := _spot(i + 1)
		var curve := Curve2D.new()
		curve.add_point(a, Vector2.ZERO, Vector2(0, -STEP * 0.6))
		curve.add_point(b, Vector2(0, STEP * 0.6), Vector2.ZERO)
		var points := curve.get_baked_points()
		var done: bool = int(ids[i]) <= player.state.claimed
		_trail.draw_polyline(points, Color("#482919aa"), 19.0, true)
		_trail.draw_polyline(points, Color("#ffda89") if done else Color("#ede0bb"), 14.0, true)
		var length := curve.get_baked_length()
		for step: int in range(30, int(length) - 25, 17):
			var dot := curve.sample_baked(step)
			_trail.draw_circle(dot, 3.0, Color("#956335") if done else Color("#b1a07f"))
	if stage_buttons.has(selected):
		var focus: Button = stage_buttons[selected]
		var center := focus.position + focus.size / 2
		_trail.draw_circle(center, focus.size.x * 0.5 + 10, Color("#ffca4c55"))
		_trail.draw_arc(center, focus.size.x * 0.5 + 6, 0, TAU, 48, UiTheme.GOLD, 3.0, true)


func _scroll_to_current() -> void:
	# Có thể đã bấm Esc sau khi mở bản đồ, trước lần gọi deferred này.
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree() or stage_buttons.is_empty():
		return
	if chapter_scroll != null:
		for tab: Button in chapter_buttons:
			if int(tab.get_meta("chapter_id")) == chapter:
				chapter_scroll.ensure_control_visible(tab)
				break
	var target: Button = stage_buttons.get(selected, stage_buttons.values()[0])
	trail_scroll.scroll_vertical = int(target.position.y + target.size.y / 2.0 - trail_scroll.size.y / 2.0)


func _pick(n: int) -> void:
	if not stage_buttons.has(n) or stage_buttons[n].disabled:
		return
	selected = n
	_trail.queue_redraw()
	_show_info()


## World chapters can have long localized hints and milestone receipts.
## On short logical hosts, spend room on the complete fixed CTA, not on
## a minimum-height trail. The trail remains independently scrollable.
func _fit_map_window() -> void:
	if not is_instance_valid(_map_window):
		return
	var compact: bool = chapter >= 10 and app._host.size.y <= 660.0
	_map_window.custom_minimum_size.y = 132.0 if compact else 170.0


func _show_info() -> void:
	_fit_map_window()
	for n: int in stage_buttons:
		_style(stage_buttons[n], n)
	for node: Node in _info.get_children():
		_info.remove_child(node)
		node.queue_free()
	var stage := GameData.stage(selected)
	var goal: String = {"hold": "Giữ cọc", "survive": "Sống sót"}.get(stage.goal, "Đuổi hết quái")
	_info.add_child(wrapped(OdLocale.text("Màn %d · %s", [selected, OdLocale.text(stage.name)]), 18, UiTheme.INK, true))
	_info.add_child(wrapped("%s. %s" % [OdLocale.text(goal), OdLocale.text(stage.tip)], 14, UiTheme.MUTED))

	var foes := HFlowContainer.new()
	foes.add_theme_constant_override("h_separation", 2)
	_info.add_child(foes)
	var counts := {}
	for placed: Dictionary in stage.foes:
		counts[placed.foe] = int(counts.get(placed.foe, 0)) + 1
	for id: String in counts:
		var group := HBoxContainer.new()
		group.add_theme_constant_override("separation", 0)
		group.add_child(DogView.make(GameData.foe(id).art, 46, {}, "down"))
		group.add_child(UiTheme.label("×%d" % counts[id], 13, UiTheme.INK, true))
		foes.add_child(group)
	if player.lends_may(selected):
		_info.add_child(wrapped("Mây sang giúp trận này.", 14, UiTheme.HP, true))
	_info.add_child(wrapped(_reward_text(selected), 14, UiTheme.GOLD, true))
	fight_button.text = OdLocale.text("Đánh lại màn %d" if selected <= player.state.claimed else "Đánh màn %d", selected)


func _reward_text(n: int) -> String:
	var eco := GameData.economy()
	var rice: int = int(eco.stage_reward.rice_base) + int(eco.stage_reward.rice_per_stage) * n
	if n <= player.state.claimed:
		var record := player.refresh_day()
		var left: int = int(eco.replay.per_day) - int(record.get("replays", 0))
		if left <= 0:
			return "Hôm nay hết lượt thưởng. Đánh cho vui vẫn được."
		var replay_rice := Player.group(Progression._mul(rice, eco.replay.reward_pm))
		if n > Player.CORE_STAGE_COUNT:
			var replay_stone := Progression._mul(eco.stage_reward.stone, eco.replay.reward_pm)
			return OdLocale.text("Thưởng đánh lại: %s cơm + %d đá (còn %d lượt)", [replay_rice, replay_stone, left])
		return OdLocale.text("Thưởng đánh lại: %s cơm (còn %d lượt)", [replay_rice, left])
	var parts: Array[String] = [OdLocale.text("%s cơm", Player.group(rice)), OdLocale.text("%d đá", eco.stage_reward.stone)]
	# Thưởng thêm của trùm và mảnh theo chuyện, đúng như Player.claim_stage.
	var boss_due := n % int(eco.stage_reward.boss_every) == 0
	var story_due := n % int(eco.story_shards.every) == 0
	# Beyond Xóm nhỏ, combine same-recipient shard grants as the actual receipt does.
	# Keep every historical preview and reward cadence unchanged.
	if n > Player.CORE_STAGE_COUNT and boss_due and story_due and player.state.focus == eco.story_shards.dog:
		parts.append(OdLocale.text("%d mảnh %s", [int(eco.stage_reward.boss_shards) + int(eco.story_shards.amount),
			player.dog_name(player.state.focus)]))
	else:
		if boss_due:
			parts.append(OdLocale.text("%d mảnh %s", [eco.stage_reward.boss_shards, player.dog_name(player.state.focus)]))
		if story_due:
			parts.append(OdLocale.text("%d mảnh %s", [eco.story_shards.amount, player.dog_name(eco.story_shards.dog)]))
	if n <= eco.drops.size():
		parts.append(OdLocale.text(GameData.item(eco.drops[n - 1]).name).to_lower())
	for arrival: Dictionary in eco.arrivals:
		if arrival.stage == n and not player.state.dogs.has(player.arrival_id(arrival.dog)):
			parts.append(OdLocale.text("%s về đàn", GameData.dog(player.arrival_id(arrival.dog)).name))
	return OdLocale.text("Thưởng: ") + ", ".join(parts)
