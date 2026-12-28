extends "res://ui/screens/screen.gd"
## Chỉ hiện đường đi đã có trong dữ liệu, không vẽ chỗ giữ sẵn cho màn chưa làm.

const PER_CHAPTER := 10
const NODE := 58.0
const BOSS := 96.0
const STEP := 80.0
# Room for a selected 10px halo and the lead dog above the highest boss.
const TRAIL_TOP := 46.0
const TRAIL_BOTTOM := 24.0
const SELECT_PAD := 11.0
const FoePreview := preload("res://ui/screens/foe_preview.gd")
const TacticalCue := preload("res://ui/battle_fx/tactical_cue.gd")
const RecruitRelay := preload("res://ui/story/recruit_relay.gd")
const FLAG_ICON: Texture2D = preload("res://ui/icons/flag.svg")
const TEMP_MAP := preload("res://assets/bg/ground-bo-muong.webp")
# Preserve historical first two defaults without referring to Web-excluded aliases.
const DEFAULT_MAP_ART := {1:"res://assets/bg/ground-ngo-tre.webp", 2:"res://assets/bg/ground-bo-muong.webp"}
## Vị trí ngang (0..1) của từng màn, đi từ dưới lên.
const SWAY: Array[float] = [0.12, 0.44, 0.76, 0.92, 0.62, 0.28, 0.06, 0.34, 0.68, 0.48]

var lesson := false
var _lesson_node_picked := false
var selected: int = 1
const Lamps := preload("res://ui/paired_lamps.gd")
const Supply := preload("res://ui/supply_display.gd")
const Gate := preload("res://ui/gate_display.gd")
const Relay := preload("res://ui/relay_display.gd")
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

# Daylight, riverside, kiln, fields, old well, city and night sky.
const TINT := ["fff4ce", "c0f4fa", "ffca9c", "ffdf9a", "eafaaf", "8cb7d9",
	"bcf1e8", "efb4bb", "f4deae", "accdf4", "8787ce", "605694"]
var _air: Control
var _elapsed := 0.0
var _last_draw := -1.0
var _trail: Control
var _map_window: Control
var _field: TextureRect
var _fixed_landmark := false
var _info: VBoxContainer
var _routes: Dictionary = {}
var _chapters: Dictionary = {}
var _reveal_ticket := 0
var _memory_toggle: Button
var _battle_entry_pending := false


func build() -> void:
	lesson = args.get("lesson", false) or (player.state.claimed == 0 and player.state.seen.has("fed"))
	frame("Học chơi · Bản đồ" if lesson else "Bản đồ", false)
	var next: int = app.max_open_stage()
	selected = clampi(int(args.get("stage", Gate.default_stage(int(player.state.claimed),next))), 1, next)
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
		if id == 13: name_text = Relay.tr2(name_text,"Homeward Post")
		if id==16 and Gate.postlude_exists():name_text=Gate.tr2("Lối xóm · Tùy chọn","Optional paths")
		var tab := button(name_text, _pick_chapter.bind(id), 56, 52)
		if id==16 and Gate.postlude_exists():
			tab.accessibility_name=Gate.tr2("Lối xóm mở lại · tùy chọn","Neighborhood paths · optional")
			tab.tooltip_text=tab.accessibility_name
		tab.set_meta("chapter_id", id)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.disabled = int(_routes[id].front()) > next
		tabs.add_child(tab)
		chapter_buttons.append(tab)
	if lesson:
		(tabs if chapter_scroll == null else chapter_scroll).hide()
	route_status = wrapped("", 16 if lesson else 14, UiTheme.PRIMARY if lesson else UiTheme.MUTED, true)
	if not lesson and app.unlocked("tower"):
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
	_field.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_field.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_field.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(_field)
	_air = Control.new()
	_air.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air.draw.connect(_draw_air)
	window.add_child(_air)
	trail_scroll = ScrollContainer.new()
	trail_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	trail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	window.add_child(trail_scroll)
	trail_scroll.resized.connect(_queue_selected_reveal)
	trail_scroll.get_v_scroll_bar().value_changed.connect(_parallax)
	window.resized.connect(_resize_field)
	_trail = Control.new()
	_trail.custom_minimum_size = Vector2(0, BOSS + TRAIL_TOP + TRAIL_BOTTOM)
	_trail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trail.mouse_filter = Control.MOUSE_FILTER_PASS
	_trail.draw.connect(_draw_trail)
	_trail.resized.connect(_place)
	trail_scroll.add_child(_trail)

	_info = card(body, UiTheme.PRIMARY)
	fight_button = primary("", _enter_selected)
	# Keep the main map action prominent; compact sizing applies to secondary navigation.
	fight_button.custom_minimum_size.y = 56
	UiTheme.decorate(fight_button, "sword")
	_show_chapter()


func _enter_selected() -> void:
	if _battle_entry_pending or not is_inside_tree() or not is_instance_valid(app) or app.screen != self:
		return
	if fight_button.disabled or selected < 1 or selected > app.max_open_stage():
		return
	if lesson and (not _lesson_node_picked or selected != 1):
		return
	# Main removes this screen before building Battle. Keep the actual CTA
	# and its ancestors attached until the pressed signal has fully unwound.
	_battle_entry_pending = true
	fight_button.disabled = true
	_open_selected_deferred.call_deferred(selected, lesson, _lesson_node_picked, app.practice_lesson)


func _open_selected_deferred(stage_id: int, was_lesson: bool, was_picked: bool, was_practice: bool) -> void:
	# Back/navigation may have already replaced this screen. Never open
	# an encounter using a detached or stale source (even before queue_free).
	if not _battle_entry_pending or not is_inside_tree() or not is_instance_valid(app) or app.screen != self:
		return
	_battle_entry_pending = false
	if (selected != stage_id or lesson != was_lesson or _lesson_node_picked != was_picked
			or app.practice_lesson != was_practice or stage_id < 1 or stage_id > app.max_open_stage()):
		fight_button.disabled = (selected < 1 or selected > app.max_open_stage()
			or (lesson and (not _lesson_node_picked or selected != 1)))
		return
	if was_lesson:
		app.open_lesson_setup()
	else:
		app.open_stage(stage_id)


func back() -> void:
	if is_instance_valid(_memory_toggle) and _memory_toggle.button_pressed:
		_memory_toggle.button_pressed = false
		return
	super.back()


func _resize_field() -> void:
	# The postal cabinet and garden wall lights sit in the upper right. Frame it once; only the trail scrolls.
	if _fixed_landmark:
		var side := maxf(_map_window.size.x, _map_window.size.y)
		_field.offset_left = _map_window.size.x - side
		_field.offset_right = 0.0
		_field.offset_top = 0.0
		_field.offset_bottom = side - _map_window.size.y
		return
	_field.offset_left = 0.0
	_field.offset_right = 0.0
	_field.offset_top = -_map_window.size.y * 0.24
	_field.offset_bottom = _map_window.size.y * 0.24


func _parallax(offset: float) -> void:
	if _fixed_landmark or not is_instance_valid(_trail):
		return
	var span := maxf(1.0, _trail.size.y - trail_scroll.size.y)
	_field.position.y = -_map_window.size.y * 0.48 * clampf(offset / span, 0.0, 1.0)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed - _last_draw < 0.05 or not is_instance_valid(_air):
		return
	_last_draw = _elapsed
	_air.queue_redraw()
	if is_instance_valid(head_marker) and stage_buttons.has(player.state.claimed + 1):
		var lead_node: Button = stage_buttons[player.state.claimed + 1]
		head_marker.position.y = lead_node.position.y - _marker_lift(lead_node) + 3.0 * sin(_elapsed * 3.5)


func _draw_air() -> void:
	# Decoration stays behind the path and never receives touch events.
	var bounds := _air.size
	if bounds.x < 1 or bounds.y < 1 or chapter in [13,14]:
		return
	for i: int in 18:
		var phase := i * 2.39 + _elapsed * 1.4
		var at := Vector2(fposmod(i * 91.0 + 9 * sin(phase), bounds.x),
				fposmod(i * 61.0 - _elapsed * (5 + i % 7), bounds.y))
		var pulse := 0.5 + 0.45 * sin(phase)
		if chapter in [2, 6, 7]:
			_air.draw_arc(at, 3 + pulse * 7, 0.4, 2.75, 12, Color(0.8, 1, 1, 0.6 * pulse), 1.5, true)
		elif chapter in [1, 4, 5, 9]:
			var leaf := Vector2.from_angle(phase * 0.6)
			_air.draw_line(at - leaf * 3, at + leaf * 3, Color(1, 0.95, 0.44, pulse), 3.0, true)
		else:
			var tint := Color("#ff9c41") if chapter == 3 else Color("#d8eaff")
			_air.draw_circle(at, 5 * pulse, Color(tint, 0.28 * pulse))
			_air.draw_circle(at, 1.8 * pulse, Color(tint, pulse))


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
	var path := String(meta.get("map_art", DEFAULT_MAP_ART.get(chapter, "res://assets/bg/map-%d.webp" % chapter)))
	var background := load(path) as Texture2D if ResourceLoader.exists(path, "Texture2D") else null
	_field.texture = background if background != null else TEMP_MAP
	var same_path_garden:=chapter==16 and Gate.postlude_exists()
	var fixed_landmark := (chapter in [13,14,15] or same_path_garden) and background != null
	if _fixed_landmark != fixed_landmark:
		_fixed_landmark = fixed_landmark
		_resize_field()
	_field.modulate = Color.WHITE if chapter in [14,15] or same_path_garden else (Color("#fff2df") if chapter == 13 else Color(TINT[(chapter - 1) % TINT.size()]))
	var ids: Array = _routes[chapter]
	var cleared := ids.filter(func(n: int) -> bool: return n <= player.state.claimed).size()
	route_status.text = OdLocale.text("Chương %d · Đã qua %d/%d màn", [chapter, cleared, ids.size()])
	if same_path_garden:route_status.text=Gate.tr2("Tùy chọn · %d/%d màn","Optional · %d/%d cleared")%[cleared,ids.size()]
	if background == null or meta.get("art_temporary", false) == true:
		route_status.text += OdLocale.text(" · Nền tạm")
	if player.frontier_story_pending():
		route_status.text += "\n" + (Relay.tr2(player.frontier_reason(), "Read the Mother Nest ending to unlock the Village Post.") if int(player.state.claimed) == 78 else OdLocale.text(player.frontier_reason()))
	for node: Node in _trail.get_children():
		_trail.remove_child(node)
		node.queue_free()
	stage_buttons.clear()
	head_marker = null
	_trail.custom_minimum_size.y = STEP * maxi(0, ids.size() - 1) + BOSS + TRAIL_TOP + TRAIL_BOTTOM
	for n: int in ids:
		stage_buttons[n] = _node(n)
	if not lesson and app.max_open_stage() > player.state.claimed and stage_buttons.has(player.state.claimed + 1):
		head_marker = TextureRect.new()
		var lead: String = GameData.dog(player.state.team[0]).art
		head_marker.texture = load("res://assets/portraits/%s.webp" % lead)
		head_marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		head_marker.size = Vector2(44, 40)
		head_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_trail.add_child(head_marker)
	_place()
	_show_info()
	_queue_selected_reveal()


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
	node.disabled = n > app.max_open_stage() or (lesson and n != 1)
	var status := "Chưa mở khóa" if node.disabled else ("Đã vượt qua" if done else "Có thể chiến đấu")
	node.accessibility_name = OdLocale.text("Màn %d · %s", [n, OdLocale.text(status)])
	node.tooltip_text = node.accessibility_name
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
		fill = UiTheme.BG
	elif not done:
		fill = UiTheme.PRIMARY
	elif _boss(n):
		fill = Color("#7a3b30")
	var border := Color.WHITE if n == selected else (UiTheme.PRIMARY if done else UiTheme.BORDER)
	if lesson and n == 1:
		fill = UiTheme.PANEL
		border = UiTheme.PRIMARY
	var style := UiTheme.box(fill, border, 4 if n == selected else 3)
	style.set_corner_radius_all(int(node.size.x / 2.0))
	style.set_content_margin_all(2)
	style.shadow_color = Color("#34220da0")
	style.shadow_offset = Vector2(0, 4)
	style.shadow_size = 3
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		node.add_theme_stylebox_override(state, style)
	var ink := UiTheme.PRIMARY_INK if fill == UiTheme.PRIMARY else UiTheme.INK
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		node.add_theme_color_override(state, ink)
	for words: Node in node.find_children("*", "Label", true, false):
		words.add_theme_color_override("font_color", ink)


## Tâm của màn thứ index trong chương.
func _spot(index: int) -> Vector2:
	var span := _trail.size.x - BOSS - 16.0
	return Vector2(8.0 + BOSS / 2.0 + span * SWAY[index % SWAY.size()], STEP * (stage_buttons.size() - 1 - index) + BOSS / 2.0 + TRAIL_TOP)


func _place() -> void:
	var index := 0
	for n: int in stage_buttons:
		var node: Button = stage_buttons[n]
		node.position = _spot(index) - node.size / 2.0
		index += 1
	if is_instance_valid(head_marker):
		head_marker.visible = stage_buttons.has(player.state.claimed + 1)
	if is_instance_valid(head_marker) and head_marker.visible:
		var node: Button = stage_buttons[player.state.claimed + 1]
		# A very short late-chapter trail can still fit the complete boss ring
		# and marker. Slightly overlap the top edge, never the node's label.
		head_marker.size = Vector2(34, 32) if _compact_boss_marker(node) else Vector2(44, 40)
		head_marker.position = node.position + Vector2((node.size.x - head_marker.size.x) / 2.0, -_marker_lift(node))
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
		for step: int in range(34, int(length) - 27, 16):
			var dot := curve.sample_baked(step)
			if done:
				var facing := (curve.sample_baked(step + 1) - dot).normalized()
				var side := facing.orthogonal()
				var foot := dot + side * (1.5 if step % 32 == 2 else -1.5)
				_trail.draw_circle(foot, 2.6, Color("#854722"))
				for toe: int in range(-1, 2):
					_trail.draw_circle(foot + facing * (4.0 - absf(toe)) + side * toe * 2.4, 1.1, Color("#854722"))
			else:
				_trail.draw_circle(dot, 2.2, Color("#ad956d"))
	for i: int in ids.size():
		var id := int(ids[i])
		var center := _spot(i)
		if _boss(id):
			for wing: float in [-1.0, 1.0]:
				var start := center + Vector2(wing * 33, 0)
				var end := center + Vector2(wing * 55, 0)
				_trail.draw_colored_polygon(PackedVector2Array([start + Vector2(0, -11), end + Vector2(0, -17),
						end - Vector2(6 * wing, 0), end + Vector2(0, 10), start + Vector2(0, 13)]), Color("#b53b26"))
				_trail.draw_line(start, end, UiTheme.GOLD, 2.5)
		elif GameData.stage(id).goal == "paired_repair":
			Lamps.pair_icon(_trail,center+Vector2(32,-19),7.5)
		elif GameData.stage(id).goal == "relay":
			_trail.draw_texture_rect(Relay.BAG, Rect2(center + Vector2(22,-26), Vector2(22,22)),false)
		elif Gate.active(GameData.stage(id)):
			Gate.draw_glyph(_trail,center+Vector2(32,-19),6.5,"closed")
		elif Supply.active(GameData.stage(id)):
			Supply.crate(_trail,center+Vector2(32,-19),8.,1)
		elif GameData.stage(id).goal == "hold":
			_trail.draw_texture_rect(FLAG_ICON, Rect2(center + Vector2(22, -26), Vector2(22, 22)), false)
	if stage_buttons.has(selected):
		var focus: Button = stage_buttons[selected]
		var center := focus.position + focus.size / 2
		_trail.draw_circle(center, focus.size.x * 0.5 + 10, Color(UiTheme.PRIMARY, 0.32))
		_trail.draw_arc(center, focus.size.x * 0.5 + 6, 0, TAU, 48, UiTheme.PRIMARY, 3.0, true)


func _compact_boss_marker(node: Button) -> bool:
	return node.size.y >= BOSS and trail_scroll.size.y > 0 and trail_scroll.size.y < 150.0


func _marker_lift(node: Button) -> float:
	return 20.0 if _compact_boss_marker(node) else 37.0


## Selection or real viewport resize changes the geometry of the route card.
## Wait until wrapping has settled before revealing it. A manual scroll never
## queues this action, so dragging through future locked nodes remains free.
func _queue_selected_reveal() -> void:
	_reveal_ticket += 1
	_scroll_to_current.call_deferred(_reveal_ticket)


func _scroll_to_current(ticket: int) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree() or ticket != _reveal_ticket or not stage_buttons.has(selected):
		return
	if chapter_scroll != null and chapter_scroll.is_visible_in_tree():
		for tab: Button in chapter_buttons:
			if int(tab.get_meta("chapter_id")) == chapter:
				chapter_scroll.ensure_control_visible(tab)
				break
		# At the old completed frontier show the adjacent optional tab without
		# selecting it or changing the established default Map90.
		if selected==90 and int(player.state.claimed)==90 and app.max_open_stage()>=91 and Gate.postlude_exists():
			for tab: Button in chapter_buttons:
				if int(tab.get_meta("chapter_id"))==16:
					chapter_scroll.ensure_control_visible(tab)
					break
	_place()
	var target: Button = stage_buttons[selected]
	var top := target.position.y - SELECT_PAD
	var bottom := target.position.y + target.size.y + SELECT_PAD
	if is_instance_valid(head_marker) and selected == player.state.claimed + 1:
		# Include the full bounced portrait, not only the circular button.
		top = minf(top, target.position.y - _marker_lift(target) - 4.0)
	var wanted := (top + bottom - trail_scroll.size.y) / 2.0
	trail_scroll.scroll_vertical = maxi(0, roundi(wanted))


func _pick(n: int) -> void:
	if not stage_buttons.has(n) or stage_buttons[n].disabled:
		return
	selected = n
	if lesson and n == 1:
		_lesson_node_picked = true
	var picked: Button = stage_buttons[n]
	picked.pivot_offset = picked.size / 2
	picked.create_tween().tween_property(picked, "scale", Vector2.ONE, 0.25).from(Vector2.ONE * 0.87).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_trail.queue_redraw()
	_show_info()
	_queue_selected_reveal()


## World chapters can have long localized hints and milestone receipts.
## On short logical hosts, spend room on the complete fixed CTA, not on
## a minimum-height trail. The trail remains independently scrollable.
func _fit_map_window() -> void:
	if not is_instance_valid(_map_window):
		return
	var needs_room := chapter >= 10 or selected in [40, 47, 52]
	var compact: bool = needs_room and app._host.size.y <= 660.0
	_map_window.custom_minimum_size.y = 132.0 if compact else 170.0


func _show_info() -> void:
	_memory_toggle = null
	_fit_map_window()
	for n: int in stage_buttons:
		_style(stage_buttons[n], n)
	for node: Node in _info.get_children():
		_info.remove_child(node)
		node.queue_free()
	var stage := GameData.stage(selected)
	var goal: String = {"hold": "Giữ cọc", "survive": "Sống sót"}.get(stage.goal, "Đuổi hết quái")
	if stage.goal == "paired_repair": goal = "Sửa hai đèn"
	if stage.goal == "relay": goal = Relay.tr2("Giao thư", "Mail delivery")
	var heading := wrapped(OdLocale.text("Màn %d · %s", [selected, Relay.stage_title(selected,OdLocale.text(stage.name))]), 18, UiTheme.INK, true)
	var memory: Dictionary = {} if lesson else RecruitRelay.retrospective(player, selected)
	var details := _info
	if memory.is_empty():
		_info.add_child(heading)
	else:
		details = _add_recruit_memory(heading, memory)
	var preview_tip := String(stage.tip)
	if selected <= player.state.claimed:
		# These original first-clear tips also promise a recruitment; a replay cannot grant it again.
		if selected == 47:
			preview_tip = "Đổi cún máu dày ra trước khi nhắm chuột đầu đàn."
		elif selected == 52:
			preview_tip = "Dời cún sủa xa lên gần nhưng vẫn che chắn cho nó."
	if Gate.active(stage):
		var hint:=wrapped(Gate.tr2("Đuổi hết quái. Chọn lối bằng dấu sàn.","Clear foes. Use floor plates to choose a route."),14,UiTheme.MUTED)
		hint.tooltip_text=OdLocale.text(preview_tip)
		hint.accessibility_name=hint.text+" "+hint.tooltip_text
		details.add_child(hint)
	elif Supply.active(stage):
		var copy := OdLocale.text(preview_tip)
		if selected in [88,89]:
			copy += " " + Supply.goal_text()
		details.add_child(wrapped(copy,14,UiTheme.MUTED))
	else:
		details.add_child(wrapped("%s. %s" % [OdLocale.text(goal), Relay.tip(selected,OdLocale.text(preview_tip))], 14, UiTheme.MUTED))

	var foes := HFlowContainer.new()
	foes.add_theme_constant_override("h_separation", 2)
	details.add_child(foes)
	var counts := {}
	for placed: Dictionary in stage.foes:
		counts[placed.foe] = int(counts.get(placed.foe, 0)) + 1
	for id: String in counts:
		var group := HBoxContainer.new()
		group.add_theme_constant_override("separation", 0)
		var foe := GameData.foe(id)
		group.add_child(FoePreview.make(foe.art))
		group.accessibility_name = "%s ×%d" % [OdLocale.text(foe.name), counts[id]]
		group.tooltip_text = group.accessibility_name
		group.add_child(UiTheme.label("×%d" % counts[id], 13, UiTheme.INK, true))
		foes.add_child(group)
	if not lesson and not TacticalCue.describe(selected).is_empty():
		details.add_child(TacticalCue.make(selected))
	if player.lends_may(selected):
		details.add_child(wrapped("Mây sang giúp trận này.", 14, UiTheme.HP, true))
	if lesson:
		route_status.text = OdLocale.text("Chạm màn 1 có viền xanh ngọc trên đường mòn." if not _lesson_node_picked else "Đây là đối thủ. Xem mục tiêu rồi vào xếp cún.")
		fight_button.disabled = _battle_entry_pending or not _lesson_node_picked
		fight_button.text = OdLocale.text("Xếp cún")
		UiTheme.set_gold(fight_button, _lesson_node_picked)
		if app.practice_lesson:
			details.add_child(wrapped(OdLocale.text("Sân tập · Không tốn bữa ăn, không tính thưởng."), 14, UiTheme.GOLD, true))
		return
	details.add_child(wrapped(_reward_text(selected), 14, UiTheme.GOLD, true))
	fight_button.text = OdLocale.text("Đánh lại màn %d" if selected <= player.state.claimed else "Đánh màn %d", selected)


## An earned story is optional. The portrait toggles two views of the existing info
## card; opening it never rebuilds the reward preview or refreshes the player's day.
func _add_recruit_memory(heading: Label, memory: Dictionary) -> VBoxContainer:
	var title_row := row(_info, 6)
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(heading)
	var toggle := Button.new()
	_memory_toggle = toggle
	toggle.name = "RecruitMemoryToggle"
	toggle.focus_mode = Control.FOCUS_ALL
	toggle.set_meta("skill_focus_accept", true) # Inspecting by Enter must not start a fight.
	toggle.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.ALLY, 2))
	toggle.toggle_mode = true
	toggle.custom_minimum_size = Vector2(50, 50) # >=44 physical px at the 320px test width.
	toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toggle.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toggle.expand_icon = true
	toggle.add_theme_constant_override("icon_max_width", 30)
	var dog_id := String(memory.dog)
	toggle.icon = load("res://assets/portraits/%s.webp" % GameData.dog(dog_id).art)
	var dog_label := player.dog_name(dog_id)
	toggle.accessibility_name = OdLocale.text("Xem lại chuyện của %s", dog_label)
	toggle.tooltip_text = toggle.accessibility_name
	title_row.add_child(toggle)
	var story := VBoxContainer.new()
	story.name = "RecruitMemoryLines"
	story.add_theme_constant_override("separation", 6)
	for line: String in memory.lines:
		story.add_child(wrapped(OdLocale.text(line), 15, UiTheme.INK))
	story.hide()
	_info.add_child(story)
	var details := VBoxContainer.new()
	details.name = "StageDetails"
	details.add_theme_constant_override("separation", 6)
	_info.add_child(details)
	toggle.toggled.connect(func(open: bool) -> void:
		details.visible = not open
		story.visible = open
		UiTheme.set_gold(toggle, open)
		toggle.accessibility_name = OdLocale.text("Đóng chuyện của %s" if open else "Xem lại chuyện của %s", dog_label)
		toggle.tooltip_text = toggle.accessibility_name)
	return details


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
			# Reveal this rescue's identity only on the actual earned M82 receipt.
			if n == 82 and arrival.dog == "dom":
				parts.append(Relay.tr2("một bạn mới", "a new friend"))
			else:
				parts.append(OdLocale.text("%s về đàn", GameData.dog(player.arrival_id(arrival.dog)).name))
	return OdLocale.text("Thưởng: ") + ", ".join(parts)
