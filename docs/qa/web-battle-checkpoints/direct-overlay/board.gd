extends Control
## Bàn 5 x 6, ô vuông tính từ vùng còn trống. Phát lại sự kiện; không sửa trận.

signal cell_tapped(cell: int)
signal cell_dropped(from: int, to: int)

# Một con trỏ điều khiển cả cử chỉ, kể cả khi đi qua ô khác.
const NO_POINTER := -2
var _pointer := NO_POINTER
var _down := Vector2.ZERO
var _source := -1
var _drag: UnitToken
var _target := -1
## Chạm vào bàn lúc đang đánh (để bỏ qua màn chào).
signal skipped

const UiTheme := preload("res://ui/ui_theme.gd")
const UnitToken := preload("res://ui/unit_token.gd")
const Effect := preload("res://ui/battle_fx/effect.gd")
const Texts := preload("res://ui/battle_fx/texts.gd")
## Nền theo chương; màn có tên khớp với một tấm thì dùng tấm đó.
const CHAPTER_BACKGROUND := {1: "ground-ngo-tre", 2: "ground-bo-muong", 3: "san-lo-gom", 4: "ground-kho-thoc", 5: "ground-ruong-ngo", 6: "ground-gieng-co", 7: "ground-dong-nuoc", 8: "ground-do-thi", 9: "ground-lien-vung", 10: "ground-mang-tiep-suc", 11: "ground-phong-tuyen-quy-dao", 12: "ground-khong-gian-sau"}
## 4 Sân phơi, 8 Sân đình, 9 Cổng làng, 15 Bến gạch.
const STAGE_BACKGROUND := {4: "san-phoi", 8: "ground-dau-lang", 9: "ground-dau-lang", 15: "ground-ben-nuoc", 68: "ground-lien-vung-ven-bien", 69: "ground-lien-vung-ven-bien", 71: "ground-tiep-suc-tram-bang", 72: "ground-tiep-suc-dai-tin-hieu", 74: "ground-quy-dao-vanh-dai"}
const COLS := 5
const ROWS := 6
const PLAYER_FIRST_CELL := 15
const STAKE_NAMES: Array[String] = ["Trái", "Giữa", "Phải"]
## Trần số hiệu ứng cùng lúc; đầy thì bỏ cái cũ nhất.
const MAX_EFFECTS := 48
## At most three optional contact sprites, including delayed receipts. No extra effect nodes.
const MAX_CONTACT_ART := 3
var reduce_contact_motion := false
## Dải trên bàn dành cho tên chiêu, để tên luôn ở một chỗ mà không che đòn.
const BANNER_STRIP := 40.0
## Các hiệu ứng là chữ: mỗi cái giữ một ô riêng, không đè lên nhau.
const LABELS: Array[String] = ["num_damage", "num_heal", "num_shield", "num_blocked", "alert", "question", "note", "bark_text"]

var background: Texture2D
## Thời gian còn sáng của từng ô. Hai Hộ Vệ có thể quét vào hai vùng cùng lúc.
var _sweep_left: Dictionary[int, float] = {}
var _pulse: float = 0.0
var sim: DogBattle
var cell_px: float = 64.0
var origin: Vector2
var tokens: Array[UnitToken] = []
var cell_buttons: Dictionary = {}
var selected_id: int = -1
var coach_cell: int = -1
## Con đang xem thẻ: tô các ô trong tầm của nó.
var range_id: int = -1
# Cached pure setup inspection; never look ahead during combat.
var setup_preview: Dictionary = {}
var fighting: bool = false
var _split_display_finished := false
var banner: Label
var card: PanelContainer

var _overlay: Control
var _units_layer: Control
var _terrain_marks: Control
var _fx_layer: Node2D
var _buttons_layer: Control
var _banner_left: float = 0.0
var _card_text: Label
var _card_title: Label
var _card_external := false
var _card_at_top := true


func _init(external_card: bool = false) -> void:
	print("WEB_BATTLE_CP board.init L0071 after enter")
	# Background is a continuous raster; battle tokens retain their own sampling.
	print("WEB_BATTLE_CP board.init L0073 before texture-filter")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	print("WEB_BATTLE_CP board.init L0073 after texture-filter")
	if OS.has_feature("web"):
		print("WEB_BATTLE_CP board.init L0075 before web-media-query")
		reduce_contact_motion = JavaScriptBridge.eval("window.matchMedia('(prefers-reduced-motion: reduce)').matches") == true
		print("WEB_BATTLE_CP board.init L0075 after web-media-query")
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	print("WEB_BATTLE_CP board.init L0078 before overlay-create-connect")
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	print("WEB_BATTLE_CP board.init L0080 after overlay-create-connect")
	print("WEB_BATTLE_CP board.init L0081 before overlay-add-child")
	add_child(_overlay)
	print("WEB_BATTLE_CP board.init L0081 after overlay-add-child")
	print("WEB_BATTLE_CP board.init L0082 before units-create")
	_units_layer = Control.new()
	_units_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print("WEB_BATTLE_CP board.init L0083 after units-create")
	print("WEB_BATTLE_CP board.init L0084 before units-add-child")
	add_child(_units_layer)
	print("WEB_BATTLE_CP board.init L0084 after units-add-child")
	print("WEB_BATTLE_CP board.init L0085 before terrain-create-connect")
	_terrain_marks = Control.new()
	_terrain_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_terrain_marks.draw.connect(_draw_terrain_marks)
	print("WEB_BATTLE_CP board.init L0087 after terrain-create-connect")
	print("WEB_BATTLE_CP board.init L0088 before terrain-add-child")
	add_child(_terrain_marks)
	print("WEB_BATTLE_CP board.init L0088 after terrain-add-child")
	print("WEB_BATTLE_CP board.init L0089 before fx-create")
	_fx_layer = Node2D.new()
	_fx_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	print("WEB_BATTLE_CP board.init L0090 after fx-create")
	print("WEB_BATTLE_CP board.init L0091 before fx-add-child")
	add_child(_fx_layer)
	print("WEB_BATTLE_CP board.init L0091 after fx-add-child")
	print("WEB_BATTLE_CP board.init L0092 before buttons-create")
	_buttons_layer = Control.new()
	_buttons_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print("WEB_BATTLE_CP board.init L0093 after buttons-create")
	print("WEB_BATTLE_CP board.init L0094 before buttons-add-child")
	add_child(_buttons_layer)
	print("WEB_BATTLE_CP board.init L0094 after buttons-add-child")
	for cell: int in COLS * ROWS:
		print("WEB_BATTLE_CP board.init L0096 before cell-button-new")
		var node := Button.new()
		print("WEB_BATTLE_CP board.init L0096 after cell-button-new")
		node.flat = true
		# Bàn nhận cả cử chỉ. Giữ nút để kích hoạt ô bằng mã.
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		print("WEB_BATTLE_CP board.init L0103 before cell-button-connect")
		node.pressed.connect(func() -> void: cell_tapped.emit(cell))
		print("WEB_BATTLE_CP board.init L0103 after cell-button-connect")
		print("WEB_BATTLE_CP board.init L0104 before cell-button-add-child")
		_buttons_layer.add_child(node)
		print("WEB_BATTLE_CP board.init L0104 after cell-button-add-child")
		print("WEB_BATTLE_CP board.init L0105 before cell-register")
		cell_buttons[cell] = node
		print("WEB_BATTLE_CP board.init L0105 after cell-register")

	print("WEB_BATTLE_CP board.init L0107 before banner-create-style")
	banner = UiTheme.label("", 17, UiTheme.GOLD_INK, true)
	banner.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.GOLD, Color("#fff0b8"), 2))
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.visible = false
	print("WEB_BATTLE_CP board.init L0111 after banner-create-style")
	print("WEB_BATTLE_CP board.init L0112 before banner-add-child")
	add_child(banner)
	print("WEB_BATTLE_CP board.init L0112 after banner-add-child")

	print("WEB_BATTLE_CP board.init L0114 before card-create-style")
	card = PanelContainer.new()
	var card_style := UiTheme.panel_box(UiTheme.PANEL, UiTheme.PRIMARY)
	card_style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", card_style)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.visible = false
	print("WEB_BATTLE_CP board.init L0119 after card-create-style")
	print("WEB_BATTLE_CP board.init L0120 before card-column-add-child")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	card.add_child(column)
	print("WEB_BATTLE_CP board.init L0122 after card-column-add-child")
	print("WEB_BATTLE_CP board.init L0123 before card-title-add-child")
	_card_title = UiTheme.label("", 15, UiTheme.PRIMARY, true)
	_card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_card_title)
	print("WEB_BATTLE_CP board.init L0125 after card-title-add-child")
	print("WEB_BATTLE_CP board.init L0126 before card-text-add-child")
	_card_text = UiTheme.label("", 13)
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.custom_minimum_size = Vector2(100, 0)
	column.add_child(_card_text)
	print("WEB_BATTLE_CP board.init L0129 after card-text-add-child")
	# A battle inspector is born ownerless and first enters the tree at its
	# real sibling location. Standalone Boards retain their internal card.
	print("WEB_BATTLE_CP board.init L0132 before external-mode-assign")
	_card_external = external_card
	print("WEB_BATTLE_CP board.init L0132 after external-mode-assign")
	if _card_external:
		print("WEB_BATTLE_CP board.init L0134 before external-card-flags")
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_FILL
		print("WEB_BATTLE_CP board.init L0135 after external-card-flags")
	else:
		print("WEB_BATTLE_CP board.init L0137 before standalone-card-add-child")
		add_child(card)
		print("WEB_BATTLE_CP board.init L0137 after standalone-card-add-child")
	print("WEB_BATTLE_CP board.init L0138 before board-signals")
	resized.connect(_layout)
	gui_input.connect(_on_input)
	print("WEB_BATTLE_CP board.init L0139 after board-signals")


func _on_input(event: InputEvent) -> void:
	if fighting and event is InputEventMouseButton and event.pressed:
		skipped.emit()
	if fighting or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_action(-1, event.position, event.pressed, event.canceled)
	elif event is InputEventScreenTouch:
		_pointer_action(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventMouseMotion and _pointer == -1:
		_move_pointer(event.position)
	elif event is InputEventScreenDrag and _pointer == event.index:
		_move_pointer(event.position)


func _cell_at(at: Vector2) -> int:
	if cell_px <= 0:
		return -1
	var grid := ((at - origin) / cell_px).floor()
	if grid.x < 0 or grid.x >= COLS or grid.y < 0 or grid.y >= ROWS:
		return -1
	return int(grid.y) * COLS + int(grid.x)


func _pointer_action(index: int, at: Vector2, pressed: bool, canceled: bool) -> void:
	if pressed and not canceled and _pointer == NO_POINTER:
		_source = _cell_at(at)
		if _source >= 0:
			_pointer = index
			_down = at
	elif index == _pointer and (not pressed or canceled):
		var from := _source
		var to := _cell_at(at)
		var dragged := _drag != null
		_cancel_drag()
		if canceled:
			return
		if dragged:
			if to >= PLAYER_FIRST_CELL and to != from and to not in sim.stage.get("blocked_cells", []):
				cell_dropped.emit(from, to)
		elif from == to:
			cell_tapped.emit(from)


func _move_pointer(at: Vector2) -> void:
	if _drag == null:
		if _source < PLAYER_FIRST_CELL or at.distance_to(_down) < 7.0:
			return
		for token: UnitToken in tokens:
			if token.shown_cell == _source and not token.unit.is_foe:
				_drag = token
				_drag.z_index = 1
				_drag.selected = true
				_drag.queue_redraw()
				break
	if _drag != null:
		_drag.position = at - Vector2(0.5, 0.65) * cell_px
		_target = _cell_at(at)
		_overlay.queue_redraw()
		_terrain_marks.queue_redraw()


func _cancel_drag() -> void:
	if _drag != null:
		_drag.position = cell_position(_source)
		_drag.z_index = 0
		_drag.selected = _drag.unit.id == selected_id
		_drag.queue_redraw()
		_drag = null
		_overlay.queue_redraw()
		_terrain_marks.queue_redraw()
	_pointer = NO_POINTER
	_source = -1
	_target = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel_drag()
	elif what == NOTIFICATION_PREDELETE and _card_external and is_instance_valid(card) and card.get_parent() == null:
		# A construction aborted before the external card was attached must
		# not leak this unparented node. The mounted sibling belongs to host.
		card.free()


## Dựng quân mới cho một trận (hoặc bản xem trước khi xếp đội).
func show_sim(source: DogBattle, in_fight: bool, roster: Array[Dictionary] = []) -> void:
	print("WEB_BATTLE_CP board.show L0228 after enter")
	print("WEB_BATTLE_CP board.show L0229 before cancel-drag-set-sim")
	_cancel_drag()
	sim = source
	fighting = in_fight
	_split_display_finished = false
	print("WEB_BATTLE_CP board.show L0232 after cancel-drag-set-sim")
	# Only the explicitly namespaced Tower mode gains its own arena. Numeric
	# campaign and weekly/other string IDs retain their original paths.
	print("WEB_BATTLE_CP board.show L0235 before background-load")
	background = load("res://assets/bg/ground-thap-den.webp") if source.stage.get("mode") == "tower" else background_for(int(source.stage.id) if source.stage.id is int or source.stage.id is float else 0)
	print("WEB_BATTLE_CP board.show L0235 after background-load")
	print("WEB_BATTLE_CP board.show L0236 before redraw-clear-effects")
	queue_redraw()
	clear_effects()
	_sweep_left.clear()
	print("WEB_BATTLE_CP board.show L0238 after redraw-clear-effects")
	for token: UnitToken in tokens:
		print("WEB_BATTLE_CP board.show L0240 before old-token-remove")
		_units_layer.remove_child(token)
		print("WEB_BATTLE_CP board.show L0240 after old-token-remove")
		print("WEB_BATTLE_CP board.show L0241 before old-token-queue-free")
		token.queue_free()
		print("WEB_BATTLE_CP board.show L0241 after old-token-queue-free")
	print("WEB_BATTLE_CP board.show L0242 before clear-token-list")
	tokens.clear()
	print("WEB_BATTLE_CP board.show L0242 after clear-token-list")
	for unit: DogUnit in sim.units:
		print("WEB_BATTLE_CP board.show L0244 before token-new")
		var token := UnitToken.new()
		print("WEB_BATTLE_CP board.show L0244 after token-new")
		print("WEB_BATTLE_CP board.show L0245 before token-setup")
		token.setup(unit)
		print("WEB_BATTLE_CP board.show L0245 after token-setup")
		print("WEB_BATTLE_CP board.show L0246 before token-properties")
		token.loaned = not unit.is_foe and unit.id < roster.size() and bool(roster[unit.id].get("loaned", false))
		token.show_bars = in_fight
		token.selected = unit.id == selected_id
		token.size = Vector2.ZERO
		print("WEB_BATTLE_CP board.show L0249 after token-properties")
		print("WEB_BATTLE_CP board.show L0250 before token-add-child")
		_units_layer.add_child(token)
		print("WEB_BATTLE_CP board.show L0250 after token-add-child")
		print("WEB_BATTLE_CP board.show L0251 before token-register")
		tokens.append(token)
		print("WEB_BATTLE_CP board.show L0251 after token-register")
	print("WEB_BATTLE_CP board.show L0252 before setup-visibility")
	_buttons_layer.visible = not in_fight
	setup_preview = {}
	print("WEB_BATTLE_CP board.show L0253 after setup-visibility")
	if in_fight:
		print("WEB_BATTLE_CP board.show L0255 before fight-card-hide")
		card.visible = false
		range_id = -1
		print("WEB_BATTLE_CP board.show L0256 after fight-card-hide")
	print("WEB_BATTLE_CP board.show L0257 before layout")
	_layout()
	print("WEB_BATTLE_CP board.show L0257 after layout")


## Tạo token đúng thứ tự sự kiện. Không dựng trước quân tiếp viện bị chặn hoặc không sinh.
func show_reinforcement(id: int, cell: int, hp_at_spawn: int) -> void:
	assert(id == tokens.size() and id < sim.units.size())
	var token := UnitToken.new()
	token.setup_reinforcement(sim.units[id], cell, hp_at_spawn)
	token.show_bars = fighting
	token.cell_px = cell_px
	token.size = Vector2(cell_px,cell_px)
	_units_layer.add_child(token)
	tokens.append(token)
	token.place(cell_position(cell))
	token.act("hop",260.0)


func cell_vector(cell: int) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2(cell % COLS, cell / COLS)


func cell_position(cell: int) -> Vector2:
	return origin + cell_vector(cell) * cell_px


func centre(cell: int) -> Vector2:
	return cell_position(cell) + Vector2(0.5, 0.5) * cell_px


func spawn(kind: String, from: Vector2, to: Vector2, duration: float, delay: float = 0.0, text: String = "") -> void:
	if _fx_layer.get_child_count() >= MAX_EFFECTS:
		var oldest := _fx_layer.get_child(0)
		_fx_layer.remove_child(oldest)
		oldest.queue_free()
	var node := Effect.new()
	node.fx_kind = kind
	node.from = from
	node.to = to
	node.s = cell_px
	node.duration = duration
	node.delay = delay
	node.text = text
	if kind == "num_damage" and text.to_int() > 0 and not reduce_contact_motion:
		var reserved := 0
		for other: Effect in _fx_layer.get_children():
			if other.contact_art and not other.is_queued_for_deletion() and other.age < other.delay + Effect.CONTACT_END_MS:
				reserved += 1
		node.contact_art = reserved < MAX_CONTACT_ART
	node.visible = delay <= 0.0
	if kind in LABELS:
		node.rect = _place_label(kind, to, text)
	_fx_layer.add_child(node)


## Chỗ ưa thích là trên đầu (dấu "!" lệch sang trái). Bị chiếm thì thử ô kế bên, hàng trên, hàng dưới.
func _place_label(kind: String, at: Vector2, text: String) -> Rect2:
	var box := Effect.label_size(kind, text, cell_px)
	var home := Vector2(at.x - box.x * 0.5, at.y - cell_px * 0.40 - box.y)
	if kind == "alert":
		home.x = at.x - cell_px * 0.38 - box.x * 0.5
	if home.y < BANNER_STRIP:
		# Hàng trên cùng không còn chỗ trên đầu: ghi xuống dưới chân thay vì đè mặt.
		home.y = at.y + cell_px * 0.2
	var taken := label_rects()
	var best := Rect2()
	var best_area := INF
	# Góc bàn đông chữ thì phải tìm xa hơn (mép bàn kẹp nhiều chỗ thử vào một).
	for row: int in [0, 1, -1, 2, -2, -3, -4, 3, -5, -6, -7, -8, -9, -10]:
		for column: int in [0, 1, -1, 2, -2, 3, -3, 4]:
			var spot := home + Vector2(column * (box.x + 2.0), -row * (box.y + 1.0))
			spot.x = clampf(spot.x, 0.0, maxf(0.0, size.x - box.x))
			spot.y = clampf(spot.y, BANNER_STRIP, maxf(BANNER_STRIP, size.y - box.y))
			var rect := Rect2(spot, box)
			var area := 0.0
			for other: Rect2 in taken:
				area += rect.intersection(other).get_area()
			if area <= 0.0:
				return rect
			if area < best_area:
				best = rect
				best_area = area
	return best


func label_nodes() -> Array[Effect]:
	var out: Array[Effect] = []
	for node: Node in _fx_layer.get_children():
		if not node.is_queued_for_deletion() and node.fx_kind in LABELS:
			out.append(node)
	return out


func label_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for node: Effect in label_nodes():
		if node.rect.has_area():
			out.append(node.rect)
	return out


## Rỗng khi không có hai ô chữ nào đè nhau và không ô nào lấn dải tên chiêu.
func label_overlap() -> String:
	var rects := label_rects()
	for i: int in rects.size():
		if rects[i].position.y < BANNER_STRIP:
			return "ô chữ lấn dải tên: %s" % rects[i]
		for j: int in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				return "hai ô chữ đè nhau: %s và %s" % [rects[i], rects[j]]
	return ""


func active_fx_kinds() -> Array[String]:
	var out: Array[String] = []
	for node: Node in _fx_layer.get_children():
		if not node.is_queued_for_deletion():
			out.append(node.fx_kind)
	return out


func clear_effects() -> void:
	for node: Node in _fx_layer.get_children():
		_fx_layer.remove_child(node)
		node.queue_free()
	banner.visible = false
	_banner_left = 0.0


## Chỉ một dòng tên chiêu trên màn hình: dùng lại đúng một nhãn.
func show_skill(unit_id: int, skill: String, ms: float) -> void:
	var actor := tokens[unit_id].unit
	var title := OdLocale.text(Texts.SKILLS[skill][0])
	var actor_name := OdLocale.text(actor.name) if actor.is_foe else actor.name
	show_banner(title, ms, "%s: %s" % [actor_name, title])


func show_banner(text: String, ms: float, spoken: String = "") -> void:
	banner.text = text
	banner.accessibility_name = spoken if not spoken.is_empty() else text
	banner.visible = true
	_banner_left = ms
	banner.reset_size()
	banner.size.x += 16
	banner.position = Vector2((size.x - banner.size.x) * 0.5, maxf(1.0, origin.y - banner.size.y - 1.0))


## Đòn lan: ô giữa và bốn ô kề cạnh, đúng như luật trận.
func sweep_area(center_cell: int) -> Array[int]:
	var out: Array[int] = []
	for cell: int in COLS * ROWS:
		var d := cell_vector(cell) - cell_vector(center_cell)
		if absf(d.x) + absf(d.y) <= 1.0:
			out.append(cell)
	return out


func flash_sweep(center_cell: int, ms: float) -> void:
	if ms <= 0.0:
		return
	for cell: int in sweep_area(center_cell):
		_sweep_left[cell] = maxf(_sweep_left.get(cell, 0.0), ms)
	_overlay.queue_redraw()


func flash_net_column(col: int, ms: float) -> void:
	if col < 0 or col >= COLS or ms <= 0.0: return
	for row_index: int in ROWS:
		var cell := row_index * COLS + col
		_sweep_left[cell] = maxf(_sweep_left.get(cell, 0.0), ms)
	_overlay.queue_redraw()


func flash_cable_span(ms: float) -> void:
	if ms <= 0.0: return
	for cell: int in LateTerrain.cable_span(sim.stage):
		_sweep_left[cell] = maxf(_sweep_left.get(cell, 0.0), ms)
	_overlay.queue_redraw()


func refresh_gust_markers() -> void:
	_terrain_marks.queue_redraw()
	_overlay.queue_redraw()


func flash_gust_row(index: int, ms: float) -> void:
	if ms <= 0.0: return
	for cell: int in LateTerrain.gust_cells(sim.stage,index):
		_sweep_left[cell] = maxf(_sweep_left.get(cell, 0.0), ms)
	_overlay.queue_redraw()


## Separate non-damaging terrain warning, not the boss damage danger_cells set.
func magnet_warning_cells() -> Array[int]:
	if sim == null or not sim.stage.has("magnet_actor"): return []
	if not fighting: return LateTerrain.magnet_cells(sim.stage)
	for token: UnitToken in tokens:
		if token.shown_hp > 0 and token.shown_magnet_armed:
			return LateTerrain.magnet_cells(sim.stage)
	return []


## Authored possible recruit cells, separate from actual damage danger.
func split_marker_cells() -> Array[int]:
	var cells: Array[int] = []
	if sim == null or _split_display_finished or not sim.stage.has("split_rule"): return cells
	if not fighting:
		cells.assign(sim.stage.split_rule.candidate_cells)
		return cells
	for token: UnitToken in tokens:
		if token.unit.split_caster and token.shown_hp>0 and not token.shown_split_used and token.shown_split_phase!=1:
			cells.assign(sim.stage.split_rule.candidate_cells)
			break
	return cells


func finish_split_display() -> void:
	_split_display_finished=true
	_terrain_marks.queue_redraw()


func split_warning_cells() -> Array[int]:
	if not fighting: return split_marker_cells()
	for token: UnitToken in tokens:
		if token.shown_hp>0 and token.shown_split_armed: return split_marker_cells()
	return []


## Hợp các vùng quét sắp chạm và vùng đang lấy đà của từng trùm sống.
## Dự đoán dùng quy tắc mục tiêu của trận trên trạng thái đang hiện.
func danger_cells() -> Array[int]:
	var mask := 0
	for cell: int in _sweep_left:
		mask |= 1 << cell
	for boss: UnitToken in tokens:
		if boss.shown_hp > 0 and boss.shown_gust_index >= 0:
			for cell: int in LateTerrain.gust_cells(sim.stage,boss.shown_gust_index):
				mask |= 1 << cell
		if boss.shown_hp > 0 and boss.shown_cable_armed:
			for cell: int in LateTerrain.cable_span(sim.stage):
				mask |= 1 << cell
		if boss.shown_hp > 0 and boss.shown_net_column >= 0:
			for row_index: int in ROWS:
				mask |= 1 << (row_index * COLS + boss.shown_net_column)
		if not (boss.is_boss() and boss.shown_windup and boss.shown_hp > 0):
			continue
		var best: UnitToken = null
		var best_score := 0
		for dog: UnitToken in tokens:
			if dog.unit.is_foe or dog.shown_hp <= 0:
				continue
			var d := cell_vector(dog.shown_cell) - cell_vector(boss.shown_cell)
			var steps := int(absf(d.x) + absf(d.y))
			if steps > boss.unit.range or not LateTerrain.visible(LateTerrain.cell_mask(sim.stage.get("conceal_cells", [])), boss.shown_cell, dog.shown_cell):
				continue
			if boss.shown_focus == dog.unit.id:
				best = dog
				break
			var score := steps * 16777216 + dog.shown_hp
			if best == null or score < best_score:
				best = dog
				best_score = score
		if best != null:
			for cell: int in sweep_area(best.shown_cell):
				mask |= 1 << cell
	var cells: Array[int] = []
	if mask:
		for cell: int in COLS * ROWS:
			if mask & (1 << cell):
				cells.append(cell)
	return cells


## Thắng: mỗi con ăn mừng một kiểu.
func celebrate(ms: float) -> void:
	const CHEERS: Array[String] = ["cheer_hop", "cheer_spin", "cheer_howl", "cheer_wag", "cheer_roll"]
	var next := 0
	for token: UnitToken in tokens:
		if not token.unit.is_foe and token.shown_hp > 0:
			token.act(CHEERS[next % CHEERS.size()], ms, Vector2.ZERO, next * 70.0)
			next += 1


## Thua: cả đàn cùng đi về phía dưới bàn, chụm lại gần nhau. Không có gì buồn hơn thế.
func walk_home(ms: float) -> void:
	for token: UnitToken in tokens:
		if not token.unit.is_foe:
			var start: Vector2 = token.get_meta("rest", token.position) if token.is_fallen() else token.position
			var middle := size.x * 0.5 - cell_px * 0.5
			token.go_home(Vector2(lerpf(start.x, middle, 0.45), size.y + cell_px * 0.2), ms)


## Put setup details in the battle screen's layout, outside the playable grid.
func set_setup_preview(preview: Dictionary) -> void:
	setup_preview = preview
	_terrain_marks.queue_redraw()
	_overlay.queue_redraw()


func show_card(title: String, text: String, at_top: bool) -> void:
	_card_title.text = title
	_card_text.text = text
	_card_at_top = at_top
	card.visible = true
	_place_card()


func _place_card() -> void:
	if not card.visible or _card_external:
		print("WEB_BATTLE_CP board.place-card L0566 before hidden-or-external-return")
		return
	# Standalone Board fallback; BattleScreen always mounts a sibling inspector.
	print("WEB_BATTLE_CP board.place-card L0568 before standalone-card-layout")
	_card_text.custom_minimum_size.x = size.x - 40
	card.size = Vector2(size.x - 12, 0)
	card.position = Vector2(6, 6 if _card_at_top else size.y - card.get_combined_minimum_size().y - 6)
	print("WEB_BATTLE_CP board.place-card L0570 after standalone-card-layout")


## Mỗi nhịp mọi con còn sống được cộng speed, như luật trận.
func begin_tick() -> void:
	for token: UnitToken in tokens:
		if token.shown_hp > 0:
			token.shown_gauge += token.unit.speed


## Trả chuỗi mô tả chỗ lệch đầu tiên so với trận, rỗng khi khớp.
func mismatch() -> String:
	for token: UnitToken in tokens:
		var unit := token.unit
		var shown := [token.shown_hp, token.shown_shield, token.shown_gauge, token.shown_cell, token.shown_mark,
				token.shown_focus, token.shown_windup, token.shown_net_column, token.shown_cable_armed, token.shown_gust_index, token.shown_mirror_side, token.shown_mirror_pending, token.shown_magnet_armed, token.shown_split_armed, token.shown_split_used, token.shown_split_phase]
		var real := [unit.hp, unit.shield, unit.gauge, unit.cell, unit.mark_turns, unit.focus, unit.windup, unit.net_column, unit.cable_armed, unit.gust_index, unit.mirror_side, unit.mirror_pending, unit.magnet_armed, unit.split_armed, unit.split_used, unit.split_phase]
		if unit.hp <= 0:
			if token.shown_hp != 0:
				return "%s: đã gục nhưng hiện %d máu" % [unit.name, token.shown_hp]
		elif shown != real:
			return "%s: hiện %s, trận %s" % [unit.name, shown, real]
	return ""


func _layout() -> void:
	print("WEB_BATTLE_CP board.layout L0595 after enter")
	print("WEB_BATTLE_CP board.layout L0596 before cancel-drag")
	_cancel_drag()
	print("WEB_BATTLE_CP board.layout L0596 after cancel-drag")
	print("WEB_BATTLE_CP board.layout L0597 before layout-origin")
	var old_origin := origin
	var old_cell := cell_px
	var strip := BANNER_STRIP if fighting else 0.0
	cell_px = maxf(1.0, floorf(minf(size.x / COLS, (size.y - strip) / ROWS)))
	origin = ((size - Vector2(COLS, ROWS) * cell_px) * 0.5).floor()
	origin.y = maxf(origin.y, strip)
	print("WEB_BATTLE_CP board.layout L0602 after layout-origin")
	print("WEB_BATTLE_CP board.layout L0603 before cell-layout-loop")
	for cell: int in cell_buttons:
		var node: Button = cell_buttons[cell]
		node.position = cell_position(cell)
		node.size = Vector2(cell_px, cell_px)
	print("WEB_BATTLE_CP board.layout L0606 after cell-layout-loop")
	for token: UnitToken in tokens:
		print("WEB_BATTLE_CP board.layout L0608 before token-size")
		token.cell_px = cell_px
		var fresh := token.size.x <= 0.0
		token.size = Vector2(cell_px, cell_px)
		print("WEB_BATTLE_CP board.layout L0610 after token-size")
		if fresh:
			print("WEB_BATTLE_CP board.layout L0612 before token-place")
			token.place(cell_position(token.shown_cell))
			print("WEB_BATTLE_CP board.layout L0612 after token-place")
		else:
			print("WEB_BATTLE_CP board.layout L0614 before token-relayout")
			token.relayout(old_origin, old_cell, origin)
			print("WEB_BATTLE_CP board.layout L0614 after token-relayout")
	print("WEB_BATTLE_CP board.layout L0615 before sort")
	_sort()
	print("WEB_BATTLE_CP board.layout L0615 after sort")
	print("WEB_BATTLE_CP board.layout L0616 before place-card")
	_place_card()
	print("WEB_BATTLE_CP board.layout L0616 after place-card")
	print("WEB_BATTLE_CP board.layout L0617 before redraw")
	queue_redraw()
	_overlay.queue_redraw()
	_terrain_marks.queue_redraw()
	print("WEB_BATTLE_CP board.layout L0619 after redraw")


static func background_for(stage_id: int) -> Texture2D:
	var chapter := int(GameData.stage(stage_id).get("chapter", 1))
	var file: String = STAGE_BACKGROUND.get(stage_id, CHAPTER_BACKGROUND.get(chapter, "ground-ngo-tre"))
	return load("res://assets/bg/%s.webp" % file)


## Hàng dưới vẽ đè hàng trên.
func _sort() -> void:
	var ordered := tokens.duplicate()
	ordered.sort_custom(func(a: UnitToken, b: UnitToken) -> bool:
		# Trùm to nên vẽ dưới mọi con, để không che hàng xóm.
		if a.is_boss() != b.is_boss():
			return a.is_boss()
		# Con đang ra đòn vẽ trên mục tiêu, không thì lúc chạm lại nấp sau lưng nó.
		if a.is_striking() != b.is_striking():
			return b.is_striking()
		return a.position.y < b.position.y if a.position.y != b.position.y else a.unit.id < b.unit.id)
	for i: int in ordered.size():
		if ordered[i].get_index() != i:
			print("WEB_BATTLE_CP board.sort L0641 before units-move-child")
			_units_layer.move_child(ordered[i], i)
			print("WEB_BATTLE_CP board.sort L0641 after units-move-child")


func advance(ms: float, speed: int) -> void:
	for token: UnitToken in tokens:
		token.advance(ms, speed)
	for node: Node in _fx_layer.get_children():
		node.advance(ms)
	for cell: int in _sweep_left.keys():
		_sweep_left[cell] -= ms
		if _sweep_left[cell] <= 0.0:
			_sweep_left.erase(cell)
	_pulse += ms
	if _banner_left > 0.0:
		_banner_left -= ms
		banner.visible = _banner_left > 0.0
	_sort()
	_overlay.queue_redraw()
	if sim != null and (sim.stage.has("gust_pattern") or sim.stage.has("mirror_actor") or sim.stage.has("magnet_actor") or sim.stage.has("split_actor")):
		_terrain_marks.queue_redraw()


func _draw() -> void:
	# Phủ kín vùng bằng cách cắt ảnh, không kéo méo.
	if background == null:
		return
	var tex := background.get_size()
	var scale_to := maxf(size.x / tex.x, size.y / tex.y)
	var region := size / scale_to
	draw_texture_rect_region(background, Rect2(Vector2.ZERO, size), Rect2(Vector2((tex.x - region.x) * 0.5, 0), region))


## The static lamp badge sits between the faction and status icons. Draw above sprites
## but below FX/buttons/cards; avoid the bottom 14px HP/ATB strip and selection outline.
func _draw_terrain_marks() -> void:
	if sim == null:
		return
	# Outlined corner marks identify real attack candidates, a double top mark
	# distinguishes the current basic pick without covering HP/ATB or the pup.
	if not fighting and card.visible and _drag == null and not setup_preview.is_empty():
		for id: int in setup_preview.get("eligible", []):
			var target: DogUnit = sim.units[id]
			var rect := Rect2(cell_position(target.cell), Vector2.ONE * cell_px).grow(-5)
			var corner := minf(10.0, cell_px * .18)
			var mark := PackedVector2Array([rect.position + Vector2(0, corner), rect.position, rect.position + Vector2(corner, 0)])
			var colour := UiTheme.PRIMARY if id == setup_preview.target else Color(0.96, 0.97, 1.0)
			_terrain_marks.draw_polyline(mark, Color("#13232a"), 5.0, true)
			_terrain_marks.draw_polyline(mark, colour, 2.5, true)
			if id == setup_preview.target:
				var start := rect.position + Vector2(corner + 3, 0)
				_terrain_marks.draw_line(start, start + Vector2(corner, 0), Color("#13232a"), 5.0, true)
				_terrain_marks.draw_line(start, start + Vector2(corner, 0), colour, 2.5, true)
	# This pointer is above the pup rather than painted under the sprite. Its
	# dark outline and down-pointing shape still work without color or motion.
	if not fighting and coach_cell >= PLAYER_FIRST_CELL:
		var tip := cell_position(coach_cell) + Vector2(.5, .26) * cell_px
		var r := clampf(cell_px * .16, 7.0, 13.0)
		var triangle := PackedVector2Array([tip + Vector2(-r, -r), tip + Vector2(r, -r), tip])
		_terrain_marks.draw_colored_polygon(triangle, UiTheme.GOLD)
		triangle.append(triangle[0])
		_terrain_marks.draw_polyline(triangle, UiTheme.GOLD_INK, 2.5, true)
	for cell: int in sim.stage.get("light_cells", []):
		var at := cell_position(cell) + Vector2(.50,.18) * cell_px
		var radius := clampf(cell_px * .067, 3.0, 6.0)
		_terrain_marks.draw_circle(at, radius * 1.6, Color("#3c3124"))
		_terrain_marks.draw_circle(at, radius * .77, Color("#fff0bb"))
		for axis: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			_terrain_marks.draw_line(at + axis * radius, at + axis * radius * 1.45, Color("#fff0bb"), 1.25, true)
	# A pair of paired-line pole badges with a cap, separate from the sun/lamp glyph.
	for cell: int in sim.stage.get("cable_poles", []):
		var at := cell_position(cell) + Vector2(.50,.18) * cell_px
		var r := clampf(cell_px * .10, 4.0, 8.0)
		_terrain_marks.draw_rect(Rect2(at - Vector2(r,r), Vector2(r*2,r*2)), Color("#233346"))
		_terrain_marks.draw_line(at + Vector2(0,-r*.7), at + Vector2(0,r*.7), Color("#d8efff"), 2.0, true)
		_terrain_marks.draw_line(at + Vector2(-r*.65,-r*.35), at + Vector2(r*.65,-r*.35), Color("#d8efff"), 2.0, true)

	# Relative world-column marker follows the moving token; no board-wide damage zone.
	# Solid side bracket and opposite pending three dots share a tiny dark badge
	# in the upper middle, between the faction and right status icons.
	for token: UnitToken in tokens:
		if token.shown_hp <= 0 or token.shown_mirror_side == 0: continue
		var at := token.position + Vector2(.5,.18)*cell_px
		var half := maxf(3.0,minf(cell_px*.13,cell_px*.5-24.0))
		var h := clampf(cell_px*.095,4.0,8.0)
		_terrain_marks.draw_rect(Rect2(at-Vector2(half,h),Vector2(half*2,h*2)),Color("#233346"))
		var side := token.shown_mirror_side
		var outer := at+Vector2(side*half*.76,0)
		var inward := Vector2(-side*maxf(2.0,half*.38),0)
		var up := Vector2(0,-h*.72)
		var down := -up
		_terrain_marks.draw_polyline(PackedVector2Array([outer+up+inward,outer+up,outer+down,outer+down+inward]),Color("#fff1bb"),2.0,true)
		if token.shown_mirror_pending != 0:
			var x := at.x + token.shown_mirror_pending*half*.65
			for dot: int in [-1,0,1]:
				_terrain_marks.draw_circle(Vector2(x,at.y+dot*h*.64),maxf(.8,h*.18),Color("#d8efff"))
	if sim.stage.has("magnet_actor"):
		var anchor := int(sim.stage.magnet_anchor)
		var at := cell_position(anchor)+Vector2(.50,.18)*cell_px
		var r := maxf(3.0,minf(cell_px*.10,cell_px*.5-24.0))
		_terrain_marks.draw_circle(at,r*1.08,Color("#233346"))
		_terrain_marks.draw_arc(at,r*.72,0,TAU,16,Color("#d8efff"),2.0,true)
		_terrain_marks.draw_circle(at,maxf(.9,r*.18),Color("#d8efff"))
		# Only cardinal boundary cells have a single inward direction, so marker
		# never falsely promises which diagonal fallback a dog will take.
		var zone := magnet_warning_cells()
		if not zone.is_empty():
			for dir: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				var outer := anchor
				for n in range(1,int(sim.stage.magnet_radius)+1):
					@warning_ignore("integer_division")
					var x := anchor%COLS+int(dir.x)*n
					@warning_ignore("integer_division")
					var y := anchor/COLS+int(dir.y)*n
					if x>=0 and x<COLS and y>=0 and y<ROWS: outer=y*COLS+x
				if outer==anchor: continue
				var centre_at := cell_position(outer)+Vector2(.50,.18)*cell_px
				var arrow := -dir
				var head := centre_at+arrow*r*.72
				var cross := arrow.orthogonal()*r*.57
				_terrain_marks.draw_rect(Rect2(centre_at-Vector2(r,r),Vector2(r*2,r*2)),Color("#233346"))
				_terrain_marks.draw_line(centre_at-arrow*r*.72,head,Color("#d8efff"),2.0,true)
				_terrain_marks.draw_polyline(PackedVector2Array([head-arrow*r*.66+cross,head,head-arrow*r*.66-cross]),Color("#d8efff"),2.0,true)
	# Hollow diamonds mark only authored candidate positions. Bright center indicates
	# an armed split; no red attack area and no markers after one attempt or death.
	var split_active := fighting and not split_warning_cells().is_empty()
	for cell: int in split_marker_cells():
		var at := cell_position(cell)+Vector2(.50,.18)*cell_px
		var r := maxf(3.0,minf(cell_px*.10,cell_px*.5-24.0))
		_terrain_marks.draw_rect(Rect2(at-Vector2(r,r),Vector2(2*r,2*r)),Color("#233346"))
		var corners := PackedVector2Array([at+Vector2(0,-r*.82),at+Vector2(r*.82,0),at+Vector2(0,r*.82),at+Vector2(-r*.82,0),at+Vector2(0,-r*.82)])
		_terrain_marks.draw_polyline(corners,Color("#fff1bb") if split_active else Color("#d8efff"),2.0,true)
		if split_active: _terrain_marks.draw_circle(at,maxf(1.,r*.25),Color("#fff1bb"))
	var pattern: Array = sim.stage.get("gust_pattern", [])
	if pattern.is_empty(): return
	var marked: Array[int] = []
	if fighting:
		for token: UnitToken in tokens:
			if token.shown_hp > 0 and token.shown_gust_index >= 0:
				marked.append(token.shown_gust_index)
	else:
		for index: int in pattern.size(): marked.append(index)
	for index: int in marked:
		var dir := int(pattern[index].direction)
		for cell: int in LateTerrain.gust_cells(sim.stage,index):
			var at := cell_position(cell) + Vector2(.50,.18) * cell_px
			var r := maxf(2.5, minf(cell_px*.09, (cell_px*.5-24.0)/1.2))
			_terrain_marks.draw_rect(Rect2(at - Vector2(r*1.2,r), Vector2(r*2.4,r*2)), Color("#233346"))
			_terrain_marks.draw_line(at-Vector2(r*.8,0),at+Vector2(r*.8,0),Color("#d8efff"),2.0,true)
			var head := at+Vector2(r*.8*dir,0)
			_terrain_marks.draw_polyline(PackedVector2Array([head+Vector2(-r*.8*dir,-r*.65),head,head+Vector2(-r*.8*dir,r*.65)]),Color("#d8efff"),2.0,true)


func refresh_coach() -> void:
	if _overlay != null:
		_overlay.queue_redraw()
		_terrain_marks.queue_redraw()


func _draw_overlay() -> void:
	var grid := Vector2(COLS, ROWS) * cell_px
	_overlay.draw_rect(Rect2(origin + Vector2(0, cell_px * 3), Vector2(grid.x, cell_px * 3)), Color(UiTheme.ALLY, 0.16))
	for x: int in COLS + 1:
		_overlay.draw_line(origin + Vector2(x * cell_px, 0), origin + Vector2(x * cell_px, grid.y), Color(1, 0.95, 0.8, 0.28), 1.0)
	for y: int in ROWS + 1:
		_overlay.draw_line(origin + Vector2(0, y * cell_px), origin + Vector2(grid.x, y * cell_px), Color(1, 0.95, 0.8, 0.28), 1.0)
	if sim == null:
		return
	# Non-damaging pull footprint: thin inset outlines and corner ticks, not red damage hatch.
	for cell: int in magnet_warning_cells():
		var rect := Rect2(cell_position(cell),Vector2(cell_px,cell_px)).grow(-3)
		_overlay.draw_rect(rect,Color(.12,.42,.53,.16))
		_overlay.draw_rect(rect,Color("#b5e8ef"),false,1.5)
		var p := rect.position+Vector2(3,rect.size.y-4)
		_overlay.draw_line(p,p+Vector2(5,0),Color("#d8efff"),2.0,true)
	# Bao thóc có quai và đường thắt rõ, không chỉ đánh dấu bằng màu.
	for cell: int in sim.stage.get("blocked_cells", []):
		var c := centre(cell)
		_overlay.draw_colored_polygon(PackedVector2Array([c+Vector2(-.25,.25)*cell_px,c+Vector2(-.22,-.10)*cell_px,c+Vector2(-.10,-.20)*cell_px,c+Vector2(-.15,-.32)*cell_px,c+Vector2(.14,-.32)*cell_px,c+Vector2(.10,-.20)*cell_px,c+Vector2(.23,-.10)*cell_px,c+Vector2(.26,.25)*cell_px]),Color("#9a703e"))
		_overlay.draw_line(c+Vector2(-.14,-.18)*cell_px,c+Vector2(.14,-.18)*cell_px,Color("#ffe0a3"),2)
		_overlay.draw_line(c+Vector2(-.14,.18)*cell_px,c+Vector2(.08,.13)*cell_px,Color("#614425"),2)
	# Dấu gạch nung nằm dưới quân, thấy được ngay lúc xếp đội; không nhấp nháy.
	for cell: int in sim.stage.get("hot_cells", []):
		var rect := Rect2(cell_position(cell), Vector2(cell_px, cell_px)).grow(-2)
		_overlay.draw_rect(rect, Color(0.86, 0.24, 0.07, 0.28))
		_overlay.draw_rect(rect, Color("#ffc077"), false, 2.0)
		for k: int in 3:
			var point := rect.position + Vector2((0.19 + k * 0.22) * cell_px, rect.size.y * 0.83)
			_overlay.draw_line(point, point + Vector2(0.095, -0.14) * cell_px, Color("#ffd39b"), 2.0)
	# Arrow near the lower edge remains readable underneath a dog/foe; dark outline works in grayscale.
	for cell: int in sim.stage.get("current_cells", []):
		var rect := Rect2(cell_position(cell), Vector2(cell_px, cell_px)).grow(-2)
		_overlay.draw_rect(rect, Color(0.08, 0.42, 0.59, 0.24))
		var p := rect.position + Vector2(.24,.80) * cell_px
		var points := PackedVector2Array([p+Vector2(-.11,.07)*cell_px, p+Vector2(0,-.08)*cell_px, p+Vector2(.11,.07)*cell_px])
		_overlay.draw_polyline(points, Color("#193b45"), 5.0, true)
		_overlay.draw_polyline(points, Color("#d7f6f1"), 2.0, true)
	# Bụi ngô là nền có gạch chéo, không giấu quân/HP và không chỉ phân biệt bằng màu.
	for cell: int in sim.stage.get("conceal_cells", []):
		var bush := Rect2(cell_position(cell), Vector2(cell_px, cell_px)).grow(-2)
		var eclipse := sim.stage.has("magnet_actor")
		_overlay.draw_rect(bush, Color(.15,.18,.38,.35) if eclipse else Color(0.18, 0.45, 0.14, 0.35))
		_overlay.draw_rect(bush, Color("#bdd8ff") if eclipse else Color("#c5e5a0"), false, 2.0)
		for k: int in 4:
			var point := bush.position + Vector2((0.12 + k * 0.21) * cell_px, bush.size.y * 0.88)
			_overlay.draw_line(point, point + Vector2(0.09, -0.13) * cell_px, Color("#d8e6ff") if eclipse else Color("#d3eab0"), 2.0)
	if _target >= PLAYER_FIRST_CELL and _target not in sim.stage.get("blocked_cells", []):
		var landing := Rect2(cell_position(_target), Vector2.ONE * cell_px).grow(-3)
		_overlay.draw_rect(landing, Color(UiTheme.GOLD, 0.33))
		_overlay.draw_rect(landing, UiTheme.GOLD, false, 3.0)
	if not fighting and (selected_id >= 0 or _drag != null):
		for cell: int in range(PLAYER_FIRST_CELL, COLS * ROWS):
			_overlay.draw_rect(Rect2(cell_position(cell), Vector2(cell_px, cell_px)).grow(-3), Color(UiTheme.GOLD, 0.7), false, 1.5)
	var alarm := 0.5 + 0.5 * sin(_pulse * 0.014)
	for cell: int in danger_cells():
		var rect := Rect2(cell_position(cell), Vector2(cell_px, cell_px)).grow(-2)
		_overlay.draw_rect(rect, Color(0.85, 0.05, 0.0, 0.30 + 0.25 * alarm))
		for i: int in 3:
			var at := rect.size.x * (i + 1) / 3.0
			_overlay.draw_line(rect.position + Vector2(at, 0), rect.position + Vector2(0, at), Color(1.0, 0.85, 0.2, 0.55), 3.0)
			_overlay.draw_line(rect.position + Vector2(rect.size.x, at), rect.position + Vector2(at, rect.size.y), Color(1.0, 0.85, 0.2, 0.55), 3.0)
		_overlay.draw_rect(rect, Color(1.0, 0.9, 0.2), false, 2.0)
	if range_id >= 0:
		_draw_range(sim.units[range_id])
	if not fighting and coach_cell >= PLAYER_FIRST_CELL:
		var target := Rect2(cell_position(coach_cell), Vector2.ONE * cell_px).grow(-4)
		_overlay.draw_rect(target, Color(UiTheme.GOLD, 0.26))
		_overlay.draw_rect(target, Color("#231a0a"), false, 5.0)
		_overlay.draw_rect(target, UiTheme.GOLD, false, 3.0)
	if sim.stage.goal != "hold":
		return
	for i: int in sim.stakes.size():
		_draw_stake(i, sim.stakes[i])


func _draw_range(unit: DogUnit) -> void:
	var colour := UiTheme.FOE if unit.is_foe else Color.WHITE
	var here := cell_vector(unit.cell)
	for cell: int in COLS * ROWS:
		var d := cell_vector(cell) - here
		var steps := int(absf(d.x) + absf(d.y))
		if steps >= 1 and steps <= unit.range:
			var rect := Rect2(cell_position(cell), Vector2(cell_px, cell_px)).grow(-5)
			_overlay.draw_rect(rect, Color(colour, 0.30))
			_overlay.draw_rect(rect, colour, false, 2.0)


## Cọc: tròn là đàn mình, tam giác là quái, vuông rỗng là chưa ai giữ.
func _draw_stake(index: int, stake: Dictionary) -> void:
	var at := cell_position(int(stake.cell))
	var rect := Rect2(at, Vector2(cell_px, cell_px)).grow(-2)
	var owner_id := str(stake.get("owner", ""))
	var contested: bool = stake.get("contested", false)
	var color := UiTheme.GOLD if contested else (UiTheme.ALLY if owner_id == "ally" else (UiTheme.FOE if owner_id == "foe" else Color(1, 0.96, 0.85)))
	_overlay.draw_rect(rect, Color(color, 0.22))
	_overlay.draw_rect(rect, color, false, 3.0)
	var text := OdLocale.text("Cọc ") + OdLocale.text(STAKE_NAMES[index % 3])
	var font_size := 12
	var width := UiTheme.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at + Vector2((cell_px - width) * 0.5, cell_px * 0.5 + 4)
	_overlay.draw_string_outline(UiTheme.BOLD, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0.1, 0.05, 0.02))
	_overlay.draw_string(UiTheme.BOLD, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
