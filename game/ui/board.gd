extends Control
## Bàn 5 x 6, ô vuông tính từ vùng còn trống. Chỉ đọc trạng thái trận.

signal cell_tapped(cell: int)

const UiTheme := preload("res://ui/ui_theme.gd")
const UnitToken := preload("res://ui/unit_token.gd")
const BACKGROUND: Texture2D = preload("res://assets/bg/san-phoi.webp")
const PLAYER_FIRST_CELL := 15
const STAKE_NAMES: Array[String] = ["Trái", "Giữa", "Phải"]

var sim: BattleSim
var cell_px: float = 64.0
var origin: Vector2
var tokens: Array[UnitToken] = []
var cell_buttons: Dictionary = {}
var selected_id: int = -1
var fighting: bool = false

var _overlay: Control
var _units_layer: Control
var _buttons_layer: Control


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_units_layer = Control.new()
	_units_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_units_layer)
	_buttons_layer = Control.new()
	_buttons_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons_layer)
	for cell: int in range(PLAYER_FIRST_CELL, BattleSim.COLS * BattleSim.ROWS):
		var node := Button.new()
		node.flat = true
		node.focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		node.pressed.connect(func() -> void: cell_tapped.emit(cell))
		_buttons_layer.add_child(node)
		cell_buttons[cell] = node
	resized.connect(_layout)


## Dựng quân mới cho một trận (hoặc bản xem trước khi xếp đội).
func show_sim(source: BattleSim, in_fight: bool) -> void:
	sim = source
	fighting = in_fight
	for token: UnitToken in tokens:
		_units_layer.remove_child(token)
		token.queue_free()
	tokens.clear()
	for unit: BattleUnit in sim.units:
		var token := UnitToken.new()
		token.setup(unit)
		token.show_bars = in_fight
		token.selected = unit.id == selected_id
		_units_layer.add_child(token)
		tokens.append(token)
	_buttons_layer.visible = not in_fight
	_layout()


func cell_position(cell: int) -> Vector2:
	return origin + Vector2(cell % BattleSim.COLS, cell / BattleSim.COLS) * cell_px


func _layout() -> void:
	cell_px = floorf(minf(size.x / BattleSim.COLS, size.y / BattleSim.ROWS))
	origin = ((size - Vector2(BattleSim.COLS, BattleSim.ROWS) * cell_px) * 0.5).floor()
	for cell: int in cell_buttons:
		var node: Button = cell_buttons[cell]
		node.position = cell_position(cell)
		node.size = Vector2(cell_px, cell_px)
	for token: UnitToken in tokens:
		token.cell_px = cell_px
		token.size = Vector2(cell_px, cell_px)
		token.place(cell_position(token.unit.cell))
	_sort()
	queue_redraw()
	_overlay.queue_redraw()


## Hàng dưới vẽ đè hàng trên.
func _sort() -> void:
	var ordered := tokens.duplicate()
	ordered.sort_custom(func(a: UnitToken, b: UnitToken) -> bool:
		return a.position.y < b.position.y if a.position.y != b.position.y else a.unit.id < b.unit.id)
	for i: int in ordered.size():
		if ordered[i].get_index() != i:
			_units_layer.move_child(ordered[i], i)


## Gọi sau sim.step(): đổi các sự kiện mới thành hoạt cảnh ngắn.
func apply_events(from_index: int, speed: int) -> void:
	var ms := 300.0 / speed
	for i: int in range(from_index, sim.events.size()):
		var event: Dictionary = sim.events[i]
		var actor := tokens[int(event.actor)]
		var target := int(event.target)
		var damage := int(event.damage)
		if damage > 0 and target >= 0:
			var other := tokens[target]
			actor.lunge(Vector2(other.unit.cell % 5 - actor.unit.cell % 5, other.unit.cell / 5 - actor.unit.cell / 5), ms * 1.2)
			other.hurt(damage, maxf(ms, 140.0))
			for hit: Array in event.splash:
				tokens[int(hit[0])].hurt(int(hit[1]), maxf(ms, 140.0))


func sync_units(speed: int) -> void:
	for token: UnitToken in tokens:
		var unit := token.unit
		var at := cell_position(unit.cell)
		if not at.is_equal_approx(token.position):
			var delta := (at - token.position) / cell_px
			token.face(delta)
			token.move_to(at, 260.0 / speed)
		token.shown_hp = unit.hp
		token.gauge = unit.gauge / 1000.0
		if unit.hp <= 0:
			token.fall()
	_overlay.queue_redraw()


func advance(ms: float, speed: int) -> void:
	for token: UnitToken in tokens:
		token.advance(ms, speed)
	_sort()


func _draw() -> void:
	# Phủ kín vùng bằng cách cắt ảnh, không kéo méo.
	var tex := BACKGROUND.get_size()
	var scale_to := maxf(size.x / tex.x, size.y / tex.y)
	var region := size / scale_to
	draw_texture_rect_region(BACKGROUND, Rect2(Vector2.ZERO, size), Rect2(Vector2((tex.x - region.x) * 0.5, 0), region))


func _draw_overlay() -> void:
	var grid := Vector2(BattleSim.COLS, BattleSim.ROWS) * cell_px
	_overlay.draw_rect(Rect2(origin + Vector2(0, cell_px * 3), Vector2(grid.x, cell_px * 3)), Color(UiTheme.ALLY, 0.16))
	for x: int in BattleSim.COLS + 1:
		_overlay.draw_line(origin + Vector2(x * cell_px, 0), origin + Vector2(x * cell_px, grid.y), Color(1, 0.95, 0.8, 0.28), 1.0)
	for y: int in BattleSim.ROWS + 1:
		_overlay.draw_line(origin + Vector2(0, y * cell_px), origin + Vector2(grid.x, y * cell_px), Color(1, 0.95, 0.8, 0.28), 1.0)
	if sim == null:
		return
	if not fighting and selected_id >= 0:
		for cell: int in cell_buttons:
			_overlay.draw_rect(Rect2(cell_position(cell), Vector2(cell_px, cell_px)).grow(-3), Color(UiTheme.GOLD, 0.7), false, 1.5)
	if sim.stage.goal != "hold":
		return
	for i: int in sim.stakes.size():
		_draw_stake(i, sim.stakes[i])


## Cọc: tròn là đàn mình, tam giác là quái, vuông rỗng là chưa ai giữ.
func _draw_stake(index: int, stake: Dictionary) -> void:
	var at := cell_position(int(stake.cell))
	var rect := Rect2(at, Vector2(cell_px, cell_px)).grow(-2)
	var owner_id := str(stake.get("owner", ""))
	var contested: bool = stake.get("contested", false)
	var color := UiTheme.GOLD if contested else (UiTheme.ALLY if owner_id == "ally" else (UiTheme.FOE if owner_id == "foe" else Color(1, 0.96, 0.85)))
	_overlay.draw_rect(rect, Color(color, 0.22))
	_overlay.draw_rect(rect, color, false, 3.0)
	var text := "Cọc " + STAKE_NAMES[index % 3]
	var font_size := 12
	var width := UiTheme.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := at + Vector2((cell_px - width) * 0.5, cell_px * 0.5 + 4)
	_overlay.draw_string_outline(UiTheme.BOLD, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0.1, 0.05, 0.02))
	_overlay.draw_string(UiTheme.BOLD, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
