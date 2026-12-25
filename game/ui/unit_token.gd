extends Control
## Một quân trên bàn. Giữ trạng thái "đang hiển thị", đổi theo sự kiện phát lại;
## không sửa DogUnit. Phe phân biệt bằng hình và màu: cún vòng tròn xanh, quái tam giác đỏ.

const UiTheme := preload("res://ui/ui_theme.gd")
const SpriteDb := preload("res://ui/sprite_db.gd")
const Octant := preload("res://ui/octant_clip.gd")
## Đòn thường: mọi kiểu đều chạm đích đúng giữa thời lượng.
const CONTACT := 0.5
## Cún gục: choáng, ngồi thở có sao, rồi lon ton rời sân. Quái: tan thành bụi. Đơn vị ms ở ×1.
const DIZZY_MS := 350.0
const SIT_MS := 900.0
const TROT_MS := 1500.0
const POOF_MS := 450.0

## Quái dùng chung hình thì khác cỡ và sắc: [hệ số cỡ, màu nhân].
const FOE_LOOKS := {
	"bao-tu-con": [0.78, Color(0.8,0.94,1.0)],
	"chuot-lau": [0.9, Color(0.8, 0.85, 1.0)],
	"chuot-dau-dan": [1.35, Color(1.0, 0.82, 0.7)],
	"qua-den": [1.0, Color(0.65, 0.62, 0.75)],
	"coc-tia": [1.7, Color.WHITE],
	"doi-kho": [0.85, Color(0.78,0.72,0.94)],
	"doi-dau-dan": [1.33, Color(0.84,0.72,0.94)],
	"vua-chuot": [1.4, Color(0.97,0.82,0.66)],
	"ho-ve": [1.45, Color.WHITE],
}

var unit: DogUnit
var art: Dictionary = {}
var cell_px: float = 64.0
var direction: String = "down"
# direction remains cardinal for legacy simulation presentation / signs / burrow.
# A private bearing is only used to index a validated octant atlas.
var _octant_direction: String = "down"
var show_bars: bool = false
var selected: bool = false

# Trạng thái đang hiển thị; sau khi phát hết sự kiện phải bằng DogUnit.
var shown_hp: int = 0
var shown_shield: int = 0
var shown_gauge: int = 0
var shown_cell: int = 0
var shown_mark: int = 0
var shown_focus: int = -1
var shown_windup: bool = false
var shown_net_column := -1
var shown_cable_armed := false
var shown_gust_index := -1
var shown_mirror_side := 0
var shown_mirror_pending := 0
var shown_magnet_armed := false
var shown_split_armed := false
var shown_split_used := false
var shown_split_phase := 0

# Biểu tượng trạng thái hiện trễ cùng thanh máu, chờ đòn tới nơi.
var _icon_shield: int = 0
var _icon_mark: int = 0
var _icon_focus: int = -1

var _clock: float = 0.0
var _bar_hp: float = 0.0
var _bar_gauge: float = 0.0
var _bar_delay: float = 0.0
var _move: Dictionary = {}
var _act: Dictionary = {}
var _hurt_delay: float = -1.0
var _hurt_left: float = 0.0
var _flash_left: float = 0.0
var _flash_up: bool = true
var _fall: float = -1.0
var _hurt_away: Vector2 = Vector2.ZERO
var _hurt_power: float = 0.3
var _hurt_total: float = 1.0
var _home: bool = false


func setup(source: DogUnit) -> void:
	unit = source
	# Chưa nạp xong thì quân hiện thanh trước, hình tới sau (BattleScreen.finish_loading).
	art = SpriteDb.get_art(source.art) if SpriteDb.is_ready(source.art) else {}
	shown_hp = source.hp
	shown_shield = source.shield
	shown_gauge = source.gauge
	shown_cell = source.cell
	shown_mark = source.mark_turns
	shown_focus = source.focus
	shown_windup = source.windup
	shown_net_column = source.net_column
	shown_cable_armed = source.cable_armed
	shown_gust_index = source.gust_index
	shown_mirror_side = source.mirror_side
	shown_mirror_pending = source.mirror_pending
	shown_magnet_armed = source.magnet_armed
	shown_split_armed = source.split_armed
	shown_split_used = source.split_used
	shown_split_phase = source.split_phase
	_bar_hp = source.hp
	_icon_shield = source.shield
	_icon_mark = source.mark_turns
	_icon_focus = source.focus
	_bar_gauge = source.gauge
	_clock = source.id * 137.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Cùng tick sinh ra vẫn có quân khác đánh nó. Hiện đúng snapshot lúc xuất hiện,
## không lấy trước sát thương của hiệu ứng tiếp sau.
func setup_reinforcement(source: DogUnit, cell: int, hp_at_spawn: int) -> void:
	setup(source)
	shown_hp = hp_at_spawn
	_bar_hp = hp_at_spawn
	shown_cell = cell
	shown_shield = 0
	shown_gauge = 0
	shown_mark = 0
	shown_focus = -1
	shown_windup = false
	_icon_shield = 0
	_icon_mark = 0
	_icon_focus = -1
	_bar_gauge = 0


func place(at: Vector2) -> void:
	_move = {}
	position = at
	queue_redraw()


## Độ phình của cú vồ: lệch ngang đường bay (về phía giữa bàn) và nhấc lên.
static func arc_offset(a: Vector2, b: Vector2, k: float, s: float) -> Vector2:
	var side := (b - a).orthogonal().normalized()
	if side.y > 0.0:
		side = -side
	return (side * 0.9 + Vector2(0, -0.35)) * sin(k * PI) * s


## Bàn đổi cỡ (dòng chữ dưới bàn cao thêm): dời cả đường đang chạy theo, không cắt ngang.
func relayout(old_origin: Vector2, old_cell: float, new_origin: Vector2) -> void:
	var map := func(p: Vector2) -> Vector2: return new_origin + (p - old_origin) / old_cell * cell_px
	if _move.is_empty():
		position = map.call(position)
	else:
		for key: String in ["from", "to", "via"]:
			_move[key] = map.call(_move[key])
		position = map.call(position)


## style: walk, dash, arc, burrow, zoom, push, rescue (chạy qua `via`, sủa, rồi về đích).
func move_to(at: Vector2, ms: float, style: String, delay: float = 0.0, via: Vector2 = Vector2.ZERO) -> void:
	if delay <= 0.0:
		face((at - position) / cell_px)
	_move = {"from": position, "to": at, "t": -delay, "ms": ms, "style": style, "via": via}


## style: lunge, heel, circle, spin, howl, sleep, hop, tremble, snap. Quay mặt khi cử động bắt đầu.
func act(style: String, ms: float, toward: Vector2 = Vector2.ZERO, delay: float = 0.0, authored_action: String = "", contact_phase: float = -1.0) -> void:
	if delay <= 0.0:
		face(toward)
	_act = {"style": style, "t": -delay, "ms": ms, "dir": toward.normalized(), "len": toward.length(), "face": toward}
	if authored_action != "":
		_act["authored_action"] = authored_action
		_act["contact_phase"] = contact_phase


func face(delta_cells: Vector2) -> void:
	if delta_cells == Vector2.ZERO:
		return
	if absf(delta_cells.x) >= absf(delta_cells.y):
		direction = "right" if delta_cells.x > 0 else "left"
	else:
		direction = "down" if delta_cells.y > 0 else "up"
	_octant_direction = Octant.choose(delta_cells, _octant_direction)


func force_direction(cardinal: String) -> void:
	# Explicit existing script cue takes precedence over old movement bearing.
	direction = cardinal
	_octant_direction = cardinal


## away: hướng từ kẻ đánh tới mình; power 0..1 theo phần máu mất.
func hurt(delay: float, away: Vector2 = Vector2.ZERO, power: float = 0.3) -> void:
	_hurt_delay = delay
	_hurt_away = away.normalized()
	_hurt_power = clampf(power, 0.2, 1.0)


const STRIKES: Array[String] = ["shove", "bite", "recoil", "tap", "scurry", "toad_hop", "swoop", "flicker", "slam", "lunge"]


func is_striking() -> bool:
	return not _act.is_empty() and _act.t >= 0.0 and _act.style in STRIKES


func is_boss() -> bool:
	return unit.is_foe and (unit.pattern == "boss" or unit.summoner)


func is_fallen() -> bool:
	return _fall >= 0.0


## Thua: cả đàn, kể cả con đã rời sân, cùng lững thững về nhà.
func go_home(to: Vector2, ms: float) -> void:
	if _fall >= 0.0:
		position = get_meta("rest", position)
	_fall = -1.0
	_home = true
	visible = true
	_act = {}
	move_to(to, ms, "walk")


## Thanh máu và thanh lượt chỉ bắt đầu chạy sau `delay` (chờ đòn tới nơi).
func delay_bars(delay: float) -> void:
	_bar_delay = maxf(_bar_delay, delay)


func flash_gauge(up: bool) -> void:
	_flash_up = up
	_flash_left = 600.0


func is_busy() -> bool:
	return not _move.is_empty() or not _act.is_empty()


func advance(ms: float, speed: int) -> void:
	_clock += ms
	var fast := ms * maxf(1.0, speed)
	if not _move.is_empty():
		var waiting: bool = _move.t < 0.0
		_move.t += ms
		var k := clampf(_move.t / _move.ms, 0.0, 1.0)
		if _move.t >= 0.0:
			if waiting:
				face((_move.to - _move.from) / cell_px)
			var before := position
			position = _move_point(k)
			if _move.style == "rescue" and not position.is_equal_approx(before):
				face((position - before) / cell_px)
		if k >= 1.0:
			_move = {}
	if not _act.is_empty():
		var pending: bool = _act.t < 0.0
		_act.t += ms
		if pending and _act.t >= 0.0:
			face(_act.face)
		if _act.t >= _act.ms:
			_act = {}
	if _hurt_delay >= 0.0:
		_hurt_delay -= ms
		if _hurt_delay < 0.0:
			_hurt_total = maxf(180.0, 320.0 / speed)
			_hurt_left = _hurt_total
	_hurt_left = maxf(0.0, _hurt_left - ms)
	_flash_left = maxf(0.0, _flash_left - fast)
	_bar_delay = maxf(0.0, _bar_delay - ms)
	if _bar_delay <= 0.0:
		_bar_hp = move_toward(_bar_hp, shown_hp, fast * unit.max_hp / 500.0)
		_bar_gauge = move_toward(_bar_gauge, shown_gauge, fast * 2.5)
		_icon_shield = shown_shield
		_icon_mark = shown_mark
		_icon_focus = shown_focus
		if shown_hp <= 0 and _fall < 0.0 and not _home:
			_fall = 0.0
			set_meta("rest", position)
	if _fall >= 0.0:
		_fall += fast
		visible = _fall < (POOF_MS if unit.is_foe else TROT_MS)
		if not unit.is_foe and _fall > SIT_MS:
			# Lon ton ra mép gần nhất.
			var side := -1.0 if position.x + cell_px * 0.5 < get_parent_area_size().x * 0.5 else 1.0
			position.x += side * fast * cell_px / 90.0
	queue_redraw()


func _move_point(k: float) -> Vector2:
	var a: Vector2 = _move.from
	var b: Vector2 = _move.to
	match _move.style:
		"arc":
			return a.lerp(b, k) + arc_offset(a, b, k, cell_px)
		"burrow":
			# Đào tại chỗ, đi ngầm, rồi mới hiện ở đích.
			return a if k < 0.3 else (a.lerp(b, (k - 0.3) / 0.45) if k < 0.75 else b)
		"zoom":
			return a.lerp(b, k) + Vector2(0, sin(k * PI * 6.0) * cell_px * 0.22)
		"rescue":
			var via: Vector2 = _move.via
			if k < 0.55:
				return a.lerp(via, 1.0 - pow(1.0 - k / 0.55, 2.0))
			# Đứng chắn trước mặt bạn mà sủa rồi mới về ô.
			return via if k < 0.8 else via.lerp(b, (k - 0.8) / 0.2)
		"dash", "push":
			return a.lerp(b, 1.0 - pow(1.0 - k, 3.0))
	return a.lerp(b, k)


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
	var alpha := 1.0
	if _fall >= 0.0 and unit.is_foe:
		alpha = 1.0 - clampf(_fall / (POOF_MS * 0.6), 0.0, 1.0)
	elif _fall > SIT_MS:
		alpha = 1.0 - clampf((_fall - TROT_MS + 250.0) / 250.0, 0.0, 1.0)
	var burrow := _burrow()
	if burrow < 1.0:
		if _fall < 0.0 and not _home and (show_bars or unit.is_foe or selected):
			_draw_base(feet, team, alpha)
		_draw_sprite(feet, alpha, burrow)
		if _fall < 0.0 and not _home:
			_draw_sign(team, alpha)
			_draw_status()
			if show_bars:
				_draw_bars()
	if _fall >= 0.0:
		if unit.is_foe:
			_draw_poof(feet)
		elif _fall < SIT_MS:
			_draw_stars(Vector2(s * 0.5, s * 0.22))


func _draw_poof(feet: Vector2) -> void:
	var s := cell_px
	var k := clampf(_fall / POOF_MS, 0.0, 1.0)
	for i: int in 8:
		var d := Vector2.from_angle(TAU * i / 8.0) * Vector2(1.0, 0.7)
		draw_circle(feet + Vector2(0, -s * 0.28) + d * s * (0.12 + 0.34 * k), s * 0.15 * (1.0 - k), Color(0.93, 0.87, 0.74, 0.95))


func _draw_stars(centre_at: Vector2) -> void:
	var s := cell_px
	for i: int in 3:
		var a := _fall * 0.012 + TAU * i / 3.0
		var at := centre_at + Vector2(cos(a) * s * 0.26, sin(a) * s * 0.08)
		var points := PackedVector2Array()
		for n: int in 10:
			points.append(at + Vector2.from_angle(TAU * n / 10.0 - PI * 0.5) * s * (0.085 if n % 2 == 0 else 0.038))
		draw_colored_polygon(points, UiTheme.GOLD)
		points.append(points[0])
		draw_polyline(points, Color(0.2, 0.1, 0.0), 1.0)


## 0 là đứng trên mặt đất, 1 là chui hẳn xuống.
func _burrow() -> float:
	if _move.is_empty() or _move.style != "burrow":
		return 0.0
	var k: float = clampf(_move.t / _move.ms, 0.0, 1.0)
	if k < 0.3:
		return clampf(k / 0.3, 0.0, 0.999)
	if k < 0.75:
		return 1.0
	return clampf(1.0 - (k - 0.75) / 0.25, 0.0, 0.999)


func _draw_sprite(feet: Vector2, alpha: float, burrow: float) -> void:
	var plan := _sprite_plan(feet, alpha, burrow)
	if plan.is_empty():
		return
	draw_set_transform(plan.origin, plan.turn, plan.scale)
	draw_texture_rect_region(plan.texture, plan.target, plan.source, plan.tint)
	draw_set_transform(Vector2.ZERO)


## Keep the tested source rect, transform and atlas selection shared with draw.
func _sprite_plan(feet: Vector2, alpha: float, burrow: float) -> Dictionary:
	if art.is_empty():
		return {}
	var s := cell_px
	var clip: Dictionary = art.idle
	var frame := -1
	var offset := Vector2.ZERO
	var stretch := Vector2.ONE
	var turn := 0.0
	var facing := direction
	var use_bearing := true
	if not _move.is_empty() and _move.t >= 0.0 and art.has("run") and not (_move.style == "rescue" and _move.t > _move.ms * 0.55 and _move.t < _move.ms * 0.8):
		clip = art.run
		if _move.style == "walk" and Octant.enabled(art.get("walk", {})):
			clip = art.walk
	if _fall >= 0.0 and not unit.is_foe:
		if _fall < DIZZY_MS:
			turn = sin(_fall * 0.025) * 0.22
		elif _fall < SIT_MS:
			# Ngồi bệt xuống thở.
			stretch = Vector2(1.14, 0.70)
			facing = "down"
			use_bearing = false
			if Octant.enabled(art.get("sit", {})):
				clip = art.sit
				frame = Octant.phase_frame(clip, (_fall - DIZZY_MS) / (SIT_MS - DIZZY_MS))
				stretch = Vector2.ONE
		else:
			facing = "left" if position.x + s * 0.5 < get_parent_area_size().x * 0.5 else "right"
			use_bearing = false
			offset.y = -absf(sin(_fall * 0.02)) * s * 0.1
			if art.has("run"):
				clip = art.run
	if shown_windup and _fall < 0.0 and _act.is_empty():
		# Lấy đà: phình to, rung.
		var pulse := 0.5 + 0.5 * sin(_clock * 0.012)
		stretch = Vector2(1.0 + 0.14 * pulse, 1.0 + 0.06 * pulse)
		offset.x = sin(_clock * 0.07) * s * 0.03
	var flicker := 1.0
	if not _act.is_empty() and _act.t >= 0.0 and (_fall < 0.0 or not bool(art.get("octant_pack", false))):
		var k: float = _act.t / _act.ms
		var wave := sin(PI * k)
		var dir: Vector2 = _act.dir
		match _act.style:
			"magnet_charge":
				# Borrowed art compresses and opens slightly while the real anchor cue is active.
				stretch = Vector2(1.0+.16*wave,1.0-.08*wave)
			"mirror_fold":
				# A subtle tilt of borrowed sprite, not an authored plate animation.
				turn = dir.x * .14 * wave
				stretch = Vector2(1.0-.10*wave,1.0+.08*wave)
			"gust_charge":
				# Temporary reused art still has a distinctive mechanical tell:
				# beetle inflates, boss leans toward the already marked direction.
				if unit.pattern == "boss":
					turn = dir.x * .18 * wave
					stretch = Vector2(1.0+.08*wave,1.0-.04*wave)
				else:
					stretch = Vector2(1.0+.12*wave,1.0+.17*wave)
			"shove":
				# Đỡ đòn: rụt ngắn rồi ủi cả người.
				var p := _strike(k, 0.10, 0.30)
				offset = dir * s * p
				var hit := _impact(k)
				stretch = Vector2(1.0 + 0.22 * hit, 1.0 - 0.16 * hit)
			"bite":
				# Cắn: thu mình, lao nhanh, ngoạm.
				offset = dir * s * _strike(k, 0.16, 0.55)
				if k < 0.3:
					stretch = Vector2(1.12, 0.84)
				else:
					var hit := _impact(k)
					stretch = Vector2(1.0 - 0.14 * hit, 1.0 + 0.20 * hit)
			"recoil":
				# Sủa: chồm tới lúc sủa rồi giật lùi.
				offset = -dir * s * (0.24 * sin(PI * clampf((k - 0.2) / 0.8, 0.0, 1.0)))
				stretch = Vector2(1.0, 1.0 + 0.16 * sin(PI * clampf(k / 0.4, 0.0, 1.0)))
			"tap":
				offset = dir * s * _strike(k, 0.05, 0.18) + Vector2(0, -s * 0.10 * _impact(k))
			"scurry":
				var p := _strike(k, 0.06, 0.55)
				offset = dir * s * p + dir.orthogonal() * sin(k * PI * 8.0) * s * 0.09
				stretch = Vector2(1.0 + 0.18 * _impact(k), 1.0 - 0.14 * _impact(k))
			"toad_hop":
				offset = dir * s * _strike(k, 0.0, 0.50) + Vector2(0, -s * 0.45 * sin(PI * clampf(k / CONTACT, 0.0, 1.0)))
				if k < 0.18 or (k > CONTACT and k < 0.7):
					stretch = Vector2(1.22, 0.76)
			"swoop":
				var reach := maxf(0.4, _act.len - 0.45)
				var p := _strike(k, 0.05, reach)
				offset = dir * s * p + Vector2(0, -s * 0.55 * sin(PI * clampf(k / CONTACT, 0.0, 1.0)))
				turn = 0.5 * signf(dir.x if dir.x != 0.0 else 1.0) * sin(PI * clampf(k / CONTACT, 0.0, 1.0))
			"flicker":
				offset = dir * s * _strike(k, 0.0, maxf(0.4, _act.len - 0.45))
				flicker = 0.25 if int(k * 14.0) % 2 == 0 else 1.0
				stretch = Vector2(1.0 - 0.15 * _impact(k), 1.0 + 0.25 * _impact(k))
			"slam":
				offset = dir * s * _strike(k, 0.0, 0.34) + Vector2(0, -s * 0.40 * sin(PI * clampf(k / CONTACT, 0.0, 1.0)))
				if k >= CONTACT:
					var hit := 1.0 - clampf((k - CONTACT) / 0.4, 0.0, 1.0)
					stretch = Vector2(1.0 + 0.32 * hit, 1.0 - 0.28 * hit)
			"entrance":
				# Rơi từ trên xuống, chạm đất thì bẹp.
				if k < 0.55:
					offset.y = -s * 3.0 * (1.0 - pow(k / 0.55, 2.0))
					stretch = Vector2(0.9, 1.15)
				else:
					var hit := 1.0 - (k - 0.55) / 0.45
					stretch = Vector2(1.0 + 0.4 * hit, 1.0 - 0.3 * hit)
			"cheer_hop":
				offset.y = -absf(sin(k * PI * 4.0)) * s * 0.34
			"cheer_spin":
				facing = ["down", "left", "up", "right"][int(k * 12.0) % 4]
				use_bearing = false
			"cheer_howl":
				var right := facing != "left"
				facing = "right" if right else "left"
				use_bearing = false
				turn = (-0.5 if right else 0.5) * minf(1.0, sin(PI * k) * 2.0)
			"cheer_wag":
				facing = "up"
				use_bearing = false
				offset.x = sin(k * PI * 12.0) * s * 0.10
				turn = sin(k * PI * 12.0) * 0.14
			"cheer_roll":
				turn = TAU * clampf(k * 1.6, 0.0, 1.0)
				offset.y = -s * 0.28 - sin(PI * clampf(k * 1.6, 0.0, 1.0)) * s * 0.2
			"lunge":
				offset = dir * s * 0.28 * wave
				stretch = Vector2(1.0 + 0.12 * wave, 1.0 - 0.08 * wave)
			"circle":
				# Chạy một vòng quanh con mồi rồi về chỗ.
				var centre: Vector2 = dir * _act.len * s
				offset = centre - centre.rotated(k * TAU)
				facing = ["right", "down", "left", "up"][int(k * 4.0 + 0.5) % 4]
				use_bearing = false
			"heel":
				# Vòng ra sau gót, nhìn ngang để thấy đúng khung cắn, rồi về.
				var reach := minf(1.0, wave * 1.6)
				offset = (dir * _act.len * s + Vector2(-s * 0.48, s * 0.22)) * reach
				facing = "right"
				use_bearing = false
				if art.has("bite"):
					clip = art.bite
					frame = mini(int(k * clip.ms.size()), clip.ms.size() - 1)
			"spin":
				facing = ["down", "left", "up", "right"][int(k * 10.0) % 4]
				use_bearing = false
				offset.y = -wave * s * 0.18
			"howl":
				var right := facing != "left"
				facing = "right" if right else "left"
				use_bearing = false
				turn = (-0.55 if right else 0.55) * minf(1.0, wave * 1.8)
			"sleep":
				stretch = Vector2(1.0 + 0.16 * wave, 1.0 - 0.34 * minf(1.0, wave * 2.0) + 0.05 * sin(k * 20.0))
			"hop":
				offset.y = -wave * s * 0.25
			"tremble":
				offset.x = sin(_act.t * 0.11) * s * 0.07
				stretch = Vector2(1.04, 0.9)
			"snap":
				offset.y = -wave * s * 0.20
				stretch = Vector2(1.0 - 0.12 * wave, 1.0 + 0.14 * wave)
		# Authored action family overrides only body pose, not the existing world
		# offsets or visual event time. No generic lunge is mistaken for Mark.
		var action: String = _act.get("authored_action", {"bite": "bite", "heel": "bite", "sleep": "sleep"}.get(_act.style, ""))
		var candidate: Dictionary = art.get(action, {})
		if _fall < 0.0 and Octant.enabled(candidate):
			clip = candidate
			var contact: float = _act.get("contact_phase", CONTACT if _act.style == "bite" else (0.45 if _act.style == "heel" else -1.0))
			frame = Octant.phase_frame(clip, k, contact)
			# An authored body silhouette should not also be procedurally squashed.
			stretch = Vector2.ONE
			if action == "bite":
				facing = direction
				use_bearing = true
	if Octant.enabled(clip) and use_bearing:
		facing = _octant_direction
	facing = Octant.heading(clip, facing)
	if frame < 0:
		var saved := direction
		direction = facing
		frame = _frame(clip)
		direction = saved
	var cell: int = clip.cell
	var look: Array = FOE_LOOKS.get(unit.roster_id, [1.0, Color.WHITE]) if unit.is_foe else [1.0, Color.WHITE]
	var scale_to: float = s * 1.2 * look[0] / cell
	scale_to *= Octant.scale_for(clip, facing, float(art.down_scale))
	if not _move.is_empty() and _move.style == "arc":
		scale_to *= 1.0 + 0.3 * sin(PI * clampf(_move.t / _move.ms, 0.0, 1.0))
	var tint: Color = look[1]
	if _hurt_left > 0.0:
		var h := _hurt_left / _hurt_total
		offset += _hurt_away * s * 0.22 * _hurt_power * h
		stretch *= Vector2(1.0 + 0.30 * _hurt_power * h, 1.0 - 0.26 * _hurt_power * h)
		tint = Color(2.2, 2.0, 1.8) if h > 0.7 else Color(1.0, 0.35, 0.3)
	if _fall >= 0.0 and unit.is_foe:
		stretch *= 1.0 - 0.5 * clampf(_fall / POOF_MS, 0.0, 1.0)
	tint.a = alpha * flicker
	var row: int = clip.rows.find(facing)
	var source := Rect2(frame * cell, row * cell, cell, cell)
	var target := Rect2(-clip.pivot, Vector2(cell, cell))
	if burrow > 0.0:
		# Nhìn ngang: đầu xuống trước, đuôi mất sau cùng.
		facing = "left" if direction == "left" else "right"
		row = clip.rows.find(facing)
		source.position.y = row * cell
		var keep := cell * (1.0 - burrow)
		if facing == "left":
			source.position.x += cell - keep
			target.position.x += cell - keep
		source.size.x = keep
		target.size.x = keep
		turn = (-1.0 if facing == "left" else 1.0) * 0.7 * minf(1.0, burrow * 2.0)
		offset.y += burrow * s * 0.2
	return {"texture": clip.texture, "target": target, "source": source,
		"origin": feet + offset, "turn": turn, "scale": stretch * scale_to,
		"tint": tint, "facing": facing, "action": clip.get("action", "legacy")}


## Vị trí dọc theo hướng đánh: lùi lấy đà tới -back, chạm ở reach đúng lúc CONTACT, rồi về.
static func _strike(k: float, back: float, reach: float) -> float:
	if k < 0.3:
		return -back * sin(PI * 0.5 * k / 0.3)
	if k < CONTACT:
		return lerpf(-back, reach, pow((k - 0.3) / (CONTACT - 0.3), 2.0))
	return reach * (1.0 - (k - CONTACT) / (1.0 - CONTACT))


## 1 ngay lúc chạm, tắt nhanh.
static func _impact(k: float) -> float:
	return 0.0 if k < CONTACT - 0.04 else maxf(0.0, 1.0 - absf(k - CONTACT) / 0.22)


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


## Trạng thái còn hiệu lực: bong bóng khiên, dấu chân (bị đánh dấu), hồng tâm (bị kéo chú ý).
func _draw_status() -> void:
	var s := cell_px
	if _icon_shield > 0:
		var centre := Vector2(s * 0.5, s * 0.48)
		draw_circle(centre, s * 0.46, Color(0.45, 0.8, 1.0, 0.10))
		draw_arc(centre, s * 0.46, 0, TAU, 32, Color(0.75, 0.95, 1.0, 0.95), 2.0, true)
		var at := Vector2(s - 10, s * 0.52)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -6), at + Vector2(6, -6), at + Vector2(6, 1),
				at + Vector2(0, 8), at + Vector2(-6, 1)]), UiTheme.ALLY)
		draw_polyline(PackedVector2Array([at + Vector2(-6, -6), at + Vector2(6, -6), at + Vector2(6, 1),
				at + Vector2(0, 8), at + Vector2(-6, 1), at + Vector2(-6, -6)]), Color.WHITE, 1.5)
	if _icon_mark > 0:
		var at := Vector2(s - 11, 12)
		var green := Color(0.72, 1.0, 0.25)
		draw_circle(at, 11, Color(0.08, 0.15, 0.0, 0.9))
		draw_circle(at + Vector2(0, 3), 4.5, green)
		for p: Vector2 in [Vector2(-6, -2), Vector2(-2.2, -6), Vector2(2.2, -6), Vector2(6, -2)]:
			draw_circle(at + p, 2.2, green)
	if _icon_focus >= 0:
		var at := Vector2(s - 11, 36 if _icon_mark > 0 else 12)
		draw_circle(at, 9, Color(0.1, 0.02, 0.02, 0.9))
		draw_arc(at, 6, 0, TAU, 20, Color(1.0, 0.75, 0.2), 2.0, true)
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(at + d * 4, at + d * 9, Color(1.0, 0.75, 0.2), 2.0)
	if shown_net_column >= 0:
		var fin := PackedVector2Array([Vector2(.62,.13)*s, Vector2(.76,.30)*s, Vector2(.90,.13)*s])
		draw_polyline(fin, Color("#1b283c"), 7.0, true)
		draw_polyline(fin, Color("#fff4ae"), 3.0, true)
	if shown_windup:
		draw_string_outline(UiTheme.BOLD, Vector2(s * 0.74, s * 0.34), "!", HORIZONTAL_ALIGNMENT_LEFT, -1,
				int(s * 0.4), 6, Color(0.15, 0.02, 0.0))
		draw_string(UiTheme.BOLD, Vector2(s * 0.74, s * 0.34), "!", HORIZONTAL_ALIGNMENT_LEFT, -1,
				int(s * 0.4), UiTheme.GOLD)


func _draw_bars() -> void:
	var s := cell_px
	var x := s * 0.08
	var w := s * 0.84
	var y := s - 14.0
	# Rounded meter skin uses the same 14px combined HUD footprint.
	draw_texture_rect(UiTheme.HUD_METER, Rect2(x - 1, y - 1, w + 2, 14), false, Color("#263840"))
	# Distinct recessed HP/ATB tracks stay visible even at zero fill.
	draw_texture_rect(UiTheme.HUD_METER, Rect2(x, y, w, 6), false, Color("#17252a"))
	draw_texture_rect(UiTheme.HUD_METER, Rect2(x, y + 7, w, 5), false, Color("#17252a"))
	var ratio := clampf(_bar_hp / unit.max_hp, 0.0, 1.0)
	var hp_color := UiTheme.HP_LOW if ratio <= 0.3 else (UiTheme.FOE if unit.is_foe else UiTheme.HP)
	if ratio > 0.0:
		draw_texture_rect(UiTheme.HUD_METER, Rect2(x, y, w * ratio, 6), false, hp_color)
	var real := clampf(float(shown_hp) / unit.max_hp, 0.0, 1.0)
	if ratio > real:
		draw_rect(Rect2(x + w * real, y, w * (ratio - real), 6), Color(1, 1, 1, 0.85))
	if _icon_shield > 0:
		draw_rect(Rect2(x, y, w * clampf(float(_icon_shield) / unit.max_hp, 0.0, 1.0), 2), Color(0.8, 0.96, 1.0))
	var gauge_color := UiTheme.GAUGE
	var height := 5.0
	if _flash_left > 0.0:
		gauge_color = Color(0.35, 1.0, 1.0) if _flash_up else Color(1.0, 0.4, 0.95)
		height = 6.0
		draw_rect(Rect2(x - 2, y + 5, w + 4, 10), gauge_color, false, 1.5)
	var gauge_ratio := clampf(_bar_gauge / 1000.0, 0.0, 1.0)
	if gauge_ratio > 0.0:
		draw_texture_rect(UiTheme.HUD_METER, Rect2(x, y + 7, w * gauge_ratio, height), false, gauge_color)
