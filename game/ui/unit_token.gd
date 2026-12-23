extends Control
## Một quân trên bàn. Chỉ đọc BattleUnit; hoạt cảnh chạy theo advance() của bàn.
## Phe phân biệt bằng hình và màu: cún là vòng tròn xanh, quái là tam giác đỏ.

const UiTheme := preload("res://ui/ui_theme.gd")
const SpriteDb := preload("res://ui/sprite_db.gd")

var unit: BattleUnit
var art: Dictionary = {}
var cell_px: float = 64.0
var direction: String = "down"
var show_bars: bool = false
var selected: bool = false
var shown_hp: int = 0
var gauge: float = 0.0

var _clock: float = 0.0
var _move_from: Vector2
var _move_to: Vector2
var _move_left: float = 0.0
var _move_total: float = 0.0
var _lunge_left: float = 0.0
var _lunge_total: float = 0.0
var _lunge_dir: Vector2
var _hurt_left: float = 0.0
var _damage_text: String = ""
var _damage_left: float = 0.0
var _fall: float = -1.0


func setup(source: BattleUnit) -> void:
	unit = source
	art = SpriteDb.get_art(source.art)
	shown_hp = source.hp
	gauge = source.gauge / 1000.0
	_clock = source.id * 137.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func place(at: Vector2) -> void:
	position = at
	_move_to = at
	_move_left = 0.0
	queue_redraw()


func move_to(at: Vector2, ms: float) -> void:
	if at.is_equal_approx(_move_to):
		return
	_move_from = position
	_move_to = at
	_move_total = ms
	_move_left = ms


func face(delta_cells: Vector2) -> void:
	if delta_cells == Vector2.ZERO:
		return
	if absf(delta_cells.x) >= absf(delta_cells.y):
		direction = "right" if delta_cells.x > 0 else "left"
	else:
		direction = "down" if delta_cells.y > 0 else "up"


func lunge(toward: Vector2, ms: float) -> void:
	face(toward)
	_lunge_dir = toward.normalized()
	_lunge_total = ms
	_lunge_left = ms


func hurt(damage: int, ms: float) -> void:
	_hurt_left = ms
	_damage_text = "-%d" % damage
	_damage_left = ms * 2.0


func fall() -> void:
	if _fall < 0.0:
		_fall = 0.0


func advance(ms: float, speed: int) -> void:
	_clock += ms
	if _move_left > 0.0:
		_move_left = maxf(0.0, _move_left - ms)
		position = _move_from.lerp(_move_to, 1.0 - _move_left / _move_total)
	_lunge_left = maxf(0.0, _lunge_left - ms)
	_hurt_left = maxf(0.0, _hurt_left - ms)
	_damage_left = maxf(0.0, _damage_left - ms)
	if _fall >= 0.0:
		_fall = minf(1.0, _fall + ms * speed / 500.0)
		visible = _fall < 1.0
	queue_redraw()


func _frame(clip: Dictionary) -> int:
	var times: Array = clip.facing_ms.get(direction, clip.ms)
	var total := 0.0
	for t: float in times:
		total += t
	var at := fmod(_clock, total)
	for i: int in times.size():
		at -= float(times[i])
		if at < 0.0:
			return i
	return 0


func _draw() -> void:
	var s := cell_px
	var feet := Vector2(s * 0.5, s * (0.80 if show_bars else 0.90))
	var team := UiTheme.FOE if unit.is_foe else UiTheme.ALLY
	var alpha := 1.0 if _fall < 0.0 else 1.0 - _fall
	_draw_base(feet, team, alpha)
	if not art.is_empty():
		var clip: Dictionary = art.idle
		var frame := -1
		if _move_left > 0.0 and art.has("run"):
			clip = art.run
		elif _lunge_left > 0.0 and art.has("bite"):
			clip = art.bite
			frame = mini(int((1.0 - _lunge_left / _lunge_total) * clip.ms.size()), clip.ms.size() - 1)
		if frame < 0:
			frame = _frame(clip)
		var cell: int = clip.cell
		var scale_to := s * (1.45 if unit.art == "root-guardian" else 1.25) / cell
		if direction == "down":
			scale_to *= float(art.down_scale)
		var stretch := Vector2.ONE
		var offset := Vector2.ZERO
		if _lunge_left > 0.0:
			var t := sin(PI * (1.0 - _lunge_left / _lunge_total))
			offset = _lunge_dir * s * 0.22 * t
			stretch = Vector2(1.0 + 0.10 * t, 1.0 - 0.08 * t)
		var tint := Color.WHITE
		if _hurt_left > 0.0:
			tint = Color(1.0, 0.45, 0.4)
			offset.x += sin(_clock * 0.09) * s * 0.03
		if _fall >= 0.0:
			stretch = Vector2(1.0 + 0.3 * _fall, 1.0 - 0.6 * _fall)
		tint.a = alpha
		var row: int = clip.rows.find(direction)
		draw_set_transform(feet + offset, 0.0, stretch * scale_to)
		draw_texture_rect_region(clip.texture, Rect2(-clip.pivot, Vector2(cell, cell)),
				Rect2(frame * cell, row * cell, cell, cell), tint)
		draw_set_transform(Vector2.ZERO)
	_draw_sign(team, alpha)
	if show_bars and _fall < 0.0:
		_draw_bars()
	if unit.windup and _fall < 0.0:
		_outlined(Vector2(s * 0.74, s * 0.32), "!", int(s * 0.36), UiTheme.GOLD)
	if _damage_left > 0.0:
		_outlined(Vector2(s * 0.34, s * 0.36 - (1.0 - _damage_left / 600.0) * s * 0.12),
				_damage_text, maxi(13, int(s * 0.24)), Color.WHITE)


func _outlined(at: Vector2, text: String, size_px: int, color: Color) -> void:
	draw_string_outline(UiTheme.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 5, Color(0.1, 0.05, 0.02))
	draw_string(UiTheme.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)


func _draw_base(feet: Vector2, team: Color, alpha: float) -> void:
	var s := cell_px
	var color := Color(team, 0.95 * alpha)
	var fill := Color(team, 0.35 * alpha)
	var points := PackedVector2Array()
	if unit.is_foe:
		points = PackedVector2Array([feet + Vector2(-s * 0.40, -s * 0.09), feet + Vector2(s * 0.40, -s * 0.09),
				feet + Vector2(0, s * 0.11)])
	else:
		for i: int in 24:
			points.append(feet + Vector2(cos(TAU * i / 24.0) * s * 0.38, sin(TAU * i / 24.0) * s * 0.11))
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, color, 2.0, true)
	if selected:
		draw_rect(Rect2(2, 2, s - 4, s - 4), UiTheme.GOLD, false, 3.0)


func _draw_sign(team: Color, alpha: float) -> void:
	var s := cell_px
	var r := maxf(5.0, s * 0.09)
	var at := Vector2(r + 3, r + 3)
	var dark := Color(0.05, 0.05, 0.05, alpha)
	if unit.is_foe:
		var tri := PackedVector2Array([at + Vector2(-r, -r), at + Vector2(r, -r), at + Vector2(0, r)])
		draw_colored_polygon(tri, Color(team, alpha))
		tri.append(tri[0])
		draw_polyline(tri, dark, 1.5, true)
	else:
		draw_circle(at, r, Color(team, alpha))
		draw_arc(at, r, 0, TAU, 20, dark, 1.5, true)


func _draw_bars() -> void:
	var s := cell_px
	var x := s * 0.10
	var w := s * 0.80
	var y := s - 13.0
	draw_rect(Rect2(x - 1, y - 1, w + 2, 12), Color(0.08, 0.06, 0.04, 0.92))
	var ratio := clampf(float(shown_hp) / unit.max_hp, 0.0, 1.0)
	var hp_color := UiTheme.HP_LOW if ratio <= 0.3 else (UiTheme.FOE if unit.is_foe else UiTheme.HP)
	draw_rect(Rect2(x, y, w * ratio, 6), hp_color)
	draw_rect(Rect2(x, y + 7, w * clampf(gauge, 0.0, 1.0), 3), UiTheme.GAUGE)
