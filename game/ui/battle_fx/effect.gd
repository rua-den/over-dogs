extends Node2D
## Một hiệu ứng vẽ bằng code, sống ngắn. fx_kind cho biết là gì (kiểm tra dựa vào đó).

const UiTheme := preload("res://ui/ui_theme.gd")
const UnitToken := preload("res://ui/unit_token.gd")

## First-party VOID REBIRTH contact atlas, 3 independently drawn 128px frames.
## Pinned registration / provenance: game/assets/SOURCES.md.
const VOID_CONTACT := preload("res://assets/vfx/void_gloves_contact.png")
const VOID_CELL := 128.0
const CONTACT_END_MS := 200.0

var contact_art := false
var fx_kind: String = ""
var from: Vector2
var to: Vector2
var s: float = 64.0
var text: String = ""
var delay: float = 0.0
var duration: float = 500.0
var age: float = 0.0
## Ô chữ đã giữ chỗ (chỉ số, "!", "?", tiếng sủa), theo tọa độ bàn.
var rect: Rect2


func advance(ms: float) -> void:
	age += ms
	visible = age >= delay
	if age >= delay + duration:
		queue_free()
		return
	queue_redraw()


func _t() -> float:
	return clampf((age - delay) / duration, 0.0, 1.0)


func _draw() -> void:
	if age < delay:
		return
	var t := _t()
	var fade := 1.0 - clampf((t - 0.7) / 0.3, 0.0, 1.0)
	match fx_kind:
		"num_damage":
			if contact_art:
				_draw_contact()
			_label("-" + text, Color.WHITE, Color("#a5140a"), fade, 0.0)
		"num_heal":
			_plus(Vector2(rect.position.x + s * 0.10, rect.get_center().y), s * 0.09, Color(UiTheme.HP, fade))
			_label("+" + text, Color(0.75, 1.0, 0.65), Color("#135c12"), fade, s * 0.2)
		"num_shield", "num_blocked":
			_shield_icon(Vector2(rect.position.x + s * 0.11, rect.get_center().y - s * 0.02), s * 0.09,
					Color(UiTheme.ALLY, fade), fx_kind == "num_blocked")
			_label(text, Color(0.8, 0.95, 1.0), Color("#0b3f66"), fade, s * 0.2)
		"note", "bark_text":
			_label(text, Color(1.0, 0.95, 0.7) if fx_kind == "bark_text" else Color(0.8, 0.9, 1.0),
					Color("#5a2a00") if fx_kind == "bark_text" else Color("#1b2a55"), fade, 0.0)
		"gauge_up", "gauge_down":
			var up := fx_kind == "gauge_up"
			var color := Color(0.35, 1.0, 1.0, fade) if up else Color(1.0, 0.4, 0.95, fade)
			var dir := -1.0 if up else 1.0
			for i: int in 2:
				var y := s * 0.30 + dir * (i - 0.5) * s * 0.14 + dir * t * s * 0.18
				var c := to + Vector2(s * 0.30, y - s * 0.2)
				draw_polyline(PackedVector2Array([c + Vector2(-s * 0.13, -dir * s * 0.07), c,
						c + Vector2(s * 0.13, -dir * s * 0.07)]), Color(0.05, 0, 0.08, fade), 6.0)
				draw_polyline(PackedVector2Array([c + Vector2(-s * 0.13, -dir * s * 0.07), c,
						c + Vector2(s * 0.13, -dir * s * 0.07)]), color, 3.0)
		"dash_trail":
			# Vệt đuôi nhọn ở chỗ xuất phát, to dần tới chỗ đang chạy.
			var head := from.lerp(to, 1.0 - pow(1.0 - minf(1.0, t / 0.6), 3.0))
			var side := (to - from).orthogonal().normalized() * s
			if head.distance_to(from) > s * 0.2:
				var tail := from.lerp(head, clampf((t - 0.35) * 1.5, 0.0, 0.97))
				for i: int in range(-1, 2):
					var offset := side * i * 0.14
					var base := tail.lerp(head, 0.22 * absf(i)) + offset
					var tip := head + offset
					draw_line(base, tip, Color(1, 0.6, 0.14, 0.32 * fade), s * 0.095, true)
					draw_line(base, tip, Color(1, 0.97, 0.72, 0.9 * fade), s * 0.035, true)
			for i: int in 4:
				draw_circle(from + Vector2((i - 1.5) * s * 0.18, s * 0.28), s * 0.08 * (1.0 - t), Color(0.9, 0.8, 0.65, fade))
		"zoom_trail":
			var points := PackedVector2Array()
			for i: int in 13:
				var u := minf(1.0, t * 1.5) * i / 12.0
				points.append(from.lerp(to, u) + Vector2(0, sin(u * PI * 6.0) * s * 0.22))
			draw_polyline(points, Color(1, 0.95, 0.7, fade), 4.0)
			for i: int in range(0, 13, 3):
				draw_circle(points[i] + Vector2(0, s * 0.25), s * 0.06 * (1.0 - t), Color(0.85, 0.75, 0.6, fade))
		"bark_shot":
			# Vòng sủa bay tới mục tiêu.
			var at := from.lerp(to, t)
			var aim := (to - from).angle()
			for i: int in 3:
				draw_arc(at - (to - from).normalized() * i * s * 0.14, s * (0.24 - i * 0.04), aim - 0.9, aim + 0.9, 12,
						Color(0.1, 0.05, 0.0, 0.8), 5.0, true)
				draw_arc(at - (to - from).normalized() * i * s * 0.14, s * (0.24 - i * 0.04), aim - 0.9, aim + 0.9, 12,
						Color(1.0, 0.95, 0.7), 2.5, true)
		"bubble":
			var shield_at := to + Vector2(s * 0.32, s * (0.19 - t * 0.22))
			_shield_icon(shield_at, s * 0.115, Color(0.31, 0.85, 1, fade), false)
			# Short flanking arcs leave the face, HP/ATB bars and post visible.
			for angle: float in [0.15, PI - 1.0]:
				draw_arc(to, s * (0.30 + 0.08 * t), angle, angle + 0.85, 8,
						Color(0.65, 0.93, 1.0, fade), 2.5, true)
		"alert":
			var at := rect.get_center()
			var r := rect.size.x * 0.5
			draw_circle(at, r, Color(0.9, 0.15, 0.1, fade))
			draw_rect(Rect2(at + Vector2(-r * 0.18, -r * 0.65), Vector2(r * 0.36, r * 0.8)), Color(1, 1, 1, fade))
			draw_circle(at + Vector2(0, r * 0.48), r * 0.2, Color(1, 1, 1, fade))
		"sweat":
			for i: int in 2:
				var at := to + Vector2((i * 2 - 1) * s * 0.34, -s * 0.22 + fmod(t * 2.0 + i * 0.5, 1.0) * s * 0.3)
				draw_circle(at, s * 0.055, Color(0.6, 0.85, 1.0, fade))
				draw_colored_polygon(PackedVector2Array([at + Vector2(-s * 0.05, 0), at + Vector2(s * 0.05, 0),
						at + Vector2(0, -s * 0.11)]), Color(0.6, 0.85, 1.0, fade))
		"run_dust":
			for i: int in 7:
				var u := i / 7.0
				var k := clampf((t - u * 0.5) / 0.5, 0.0, 1.0)
				if k > 0.0 and k < 1.0:
					draw_circle(from.lerp(to, u) + Vector2((i % 3 - 1) * s * 0.12, s * 0.30 - k * s * 0.12),
							s * (0.07 + 0.12 * k), Color(0.93, 0.84, 0.66, 0.9 * (1.0 - k)))
		"paw_anchor":
			# Two pegs meet the ground under the target's paws, not a shield bubble.
			var gold := Color(1.0,0.78,0.32,fade)
			for side: float in [-1.0,1.0]:
				var foot := to + Vector2(side*s*0.22,s*0.27)
				draw_line(foot-Vector2(0,s*0.13),foot+Vector2(0,s*0.05),gold,maxf(2,s*0.045),true)
				draw_line(foot-Vector2(s*0.1,0),foot+Vector2(s*0.1,0),gold,maxf(2,s*0.035),true)
		"circle":
			var a := t * TAU * 1.3
			draw_arc(to, s * 0.55, a - PI * 1.5, a, 30, Color(1, 0.93, 0.6, fade), 4.0, true)
			var head := to + Vector2.from_angle(a) * s * 0.55
			draw_circle(head, s * 0.09, Color(0.1, 0.1, 0.1, fade))
			draw_circle(head, s * 0.055, Color(1, 1, 1, fade))
		"push_arrow":
			var dir := (to - from).normalized()
			var a := from - dir * s * 0.15
			var b := to + dir * s * 0.15
			var side := dir.orthogonal()
			draw_line(a, b - dir * s * 0.2, Color(0.1, 0.06, 0, fade), 11.0)
			draw_line(a, b - dir * s * 0.2, Color(UiTheme.GOLD, fade), 7.0)
			draw_colored_polygon(PackedVector2Array([b, b - dir * s * 0.3 + side * s * 0.22,
					b - dir * s * 0.3 - side * s * 0.22]), Color(UiTheme.GOLD, fade))
		"glow":
			var grow := minf(1.0, 0.35 + t * 2.0)
			for i: int in 3:
				draw_circle(to, s * (0.6 + i * 0.35) * grow, Color(1.0, 0.82, 0.25, 0.22 * fade))
			draw_arc(to, s * 1.3 * grow, 0, TAU, 40, Color(1.0, 0.9, 0.45, fade), 4.0, true)
		"heart":
			var lift := s * (0.20 - t * 0.23)
			_heart(to + Vector2(-s * 0.27, lift), s * 0.092, Color(1.0, 0.40, 0.58, fade))
			_plus(to + Vector2(s * 0.27, lift), s * 0.075, Color(0.59, 1.0, 0.70, fade))
		"bite":
			var gap := s * 0.16 * (1.0 - minf(1.0, t * 2.5))
			for half: float in [-1.0, 1.0]:
				var base := to + Vector2(0, half * (gap + s * 0.11))
				draw_line(base + Vector2(-s * 0.24, 0), base + Vector2(s * 0.24, 0), Color(1, 1, 1, fade), 3.0)
				for i: int in 4:
					var x := -s * 0.18 + i * s * 0.12
					draw_colored_polygon(PackedVector2Array([base + Vector2(x - s * 0.05, 0),
							base + Vector2(x + s * 0.05, 0), base + Vector2(x, -half * s * 0.13)]), Color(1, 1, 1, fade))
		"mound":
			# Đống đất chạy dưới sàn từ chỗ đào tới chỗ chui lên.
			var at := from.lerp(to, clampf((t - 0.25) / 0.5, 0.0, 1.0)) + Vector2(0, s * 0.30)
			for i: int in 8:
				var u := clampf((t - 0.25) / 0.5, 0.0, 1.0) * i / 8.0
				draw_circle(from.lerp(to, u) + Vector2(0, s * 0.33), s * 0.07, Color(0.35, 0.2, 0.08, 0.8 * fade))
			_mound(at, s * 0.36, fade)
			if t < 0.3 or t > 0.7:
				var centre := from if t < 0.3 else to
				for i: int in 6:
					var k := t / 0.3 if t < 0.3 else (t - 0.7) / 0.3
					draw_circle(centre + Vector2((i - 2.5) * s * 0.14, s * 0.3 - sin(k * PI) * s * (0.35 + 0.1 * (i % 3))),
							s * 0.055, Color(0.55, 0.34, 0.14, fade))
		"arc":
			var points := PackedVector2Array()
			for i: int in 17:
				var u := minf(1.0, t * 1.6) * i / 16.0
				points.append(from.lerp(to, u) + UnitToken.arc_offset(from, to, u, s))
			if t > 0:
				draw_polyline(points, Color(0.24, 0.13, 0, 0.6 * fade), 7.0, true)
				draw_polyline(points, Color(1, 0.9, 0.4, fade), 3.0, true)
				_star(points[-1], s * 0.13, Color(1, 0.99, 0.81, fade))
		"impact":
			# Movement/landing cue only. Actual HP loss draws the separate contact sprite.
			var feet := to + Vector2(0, s * 0.24)
			draw_arc(feet, s * (0.10 + t * 0.18), 0.15, PI - 0.15, 10,
					Color(0.96, 0.83, 0.58, (1.0 - t) * 0.80), 2.0, true)
		"bark_ring":
			var dir := (to - from).angle()
			for i: int in 3:
				var k := t * 1.4 - i * 0.18
				if k > 0.0 and k < 1.0:
					var r := from.distance_to(to) * k + s * 0.2
					draw_arc(from, r, dir - 0.5, dir + 0.5, 18, Color(0.1, 0.05, 0, 1.0 - k), 7.0, true)
					draw_arc(from, r, dir - 0.5, dir + 0.5, 18, Color(1, 0.9, 0.35, 1.0 - k), 4.0, true)
			draw_arc(to, s * (0.2 + 0.4 * t), 0, TAU, 28, Color(1, 0.9, 0.35, fade), 3.0, true)
		"fetch":
			var u := clampf(t * 1.3, 0.0, 1.0)
			var at := from.lerp(to, u) + Vector2(0, -sin(u * PI) * s * 0.8)
			_bone(at, s * 0.2, Color(1, 0.97, 0.85, fade))
		"sniff":
			for i: int in 8:
				var u := i / 8.0
				if u <= t * 1.8:
					draw_circle(from.lerp(to, u) + Vector2(0, sin(u * 14.0) * s * 0.1), s * 0.045, Color(0.75, 1.0, 0.45, fade))
		"paw":
			var k := 1.3 - minf(1.0, t * 5.0) * 0.3
			_paw(to + Vector2(0, -s * 0.05), s * 0.132 * k, Color(0.72, 1.0, 0.25, fade * 0.95))
		"twirl":
			for i: int in 2:
				var a := t * TAU * 2.0 + PI * i
				draw_arc(from, s * 0.45, a, a + PI * 0.7, 14, Color(1.0, 0.75, 0.9, fade), 4.0, true)
				_star(from + Vector2.from_angle(a) * s * 0.55, s * 0.09, Color(1, 0.95, 0.4, fade))
		"question":
			_label("?", Color("#ffe25c"), Color("#4a1d52"), fade, 0.0)
		"howl_ring":
			for i: int in 6:
				var angle := i * TAU / 6 + t * 0.35
				var at := from + Vector2.from_angle(angle) * s * (0.38 + 1.15 * t)
				_star(at, s * 0.06, Color(0.79, 0.94, 1.0, fade))
			for i: int in 3:
				var k := t - i * 0.2
				if k > 0.0:
					draw_arc(from, s * (0.3 + 2.4 * k), 0, TAU, 40, Color(0.7, 0.85, 1.0, maxf(0.0, 1.0 - k * 1.2)), 4.0, true)
		"moon":
			var at := from + Vector2(0, -s * 0.55 - t * s * 0.2)
			draw_circle(at, s * 0.18, Color(1.0, 0.95, 0.6, fade))
			draw_circle(at + Vector2(s * 0.09, -s * 0.05), s * 0.15, Color(0.12, 0.2, 0.35, fade))
		"zzz":
			for i: int in 3:
				var k := fmod(t * 1.2 + i * 0.3, 1.0)
				_number(from + Vector2(s * (0.15 + 0.35 * k), -s * (0.2 + 0.55 * k)), "z", Color.WHITE,
						Color("#27306b"), fade, 0.22 + 0.16 * k)
		"snore":
			var r := s * (0.15 + 0.2 * sin(minf(1.0, t * 1.3) * PI))
			draw_circle(from + Vector2(s * 0.42, -s * 0.05), r, Color(0.75, 0.9, 1.0, 0.55 * fade))
			draw_arc(from + Vector2(s * 0.42, -s * 0.05), r, 0, TAU, 24, Color(1, 1, 1, fade), 2.0, true)
			draw_arc(from, s * (0.4 + 1.8 * t), 0, TAU, 36, Color(0.65, 1.0, 0.7, 0.7 * (1.0 - t)), 3.0, true)
		"sweep":
			draw_arc(to, s * (0.3 + 1.1 * t), 0, TAU, 36, Color(1.0, 0.3, 0.15, fade), 7.0 * (1.0 - t) + 1.0, true)
		"magnet_wave":
			var r := s*(1.0-t)*.8+s*.12
			for ring: int in 2:
				draw_arc(from,r+ring*s*.18,0,TAU,32,Color(.65,.92,1.,fade*.85),maxf(1.0,s*.045),true)
		"mirror_flash":
			var r := s*.26
			var path := PackedVector2Array([from+Vector2(-r,-r),from+Vector2(-r,r),from+Vector2(r,r)])
			draw_polyline(path,Color(.74,.94,1.0,fade),maxf(1.0,s*.045),true)
			draw_line(from+Vector2(-r,-r*.2),from+Vector2(r*.3,-r),Color(1.,.94,.78,fade),2.0,true)
		"gust_wave":
			var at := from.lerp(to,t)
			var dir := signf(to.x-from.x)
			for stripe: int in 3:
				var p := at - Vector2(dir * stripe * s*.20, 0)
				var points := PackedVector2Array([p+Vector2(-dir*s*.24,-s*.30),p+Vector2(dir*s*.10,0),p+Vector2(-dir*s*.24,s*.30)])
				draw_polyline(points,Color(.77,.96,1.0,fade*(1.0-stripe*.22)),maxf(1.0,s*.04),true)
		"cable_arc":
			var wire := PackedVector2Array([from])
			for mark: int in range(1, 8):
				wire.append(from.lerp(to, mark / 8.0) + Vector2(0, (.11 if mark % 2 else -.11)*s))
			wire.append(to)
			draw_polyline(wire, Color(.10,.25,.38,.80*fade), maxf(3.0,s*.09), true)
			draw_polyline(wire, Color(.70,.95,1.0,fade), maxf(1.0,s*.04), true)
		"net_wake":
			var fin := from.lerp(to, t)
			for trail: int in 3:
				var at := fin - Vector2(0, trail * s * .18)
				var points := PackedVector2Array([at+Vector2(-.23,-.12)*s,at,at+Vector2(.23,-.12)*s])
				draw_polyline(points,Color(0.76,0.96,1.0,fade*(1.0-trail*.21)),maxf(1.0,s*.045),true)
		"warn":
			draw_arc(from, s * (0.75 - 0.2 * fmod(t * 3.0, 1.0)), 0, TAU, 32, Color(1.0, 0.25, 0.1, fade), 4.0, true)


func _number(at: Vector2, value: String, color: Color, outline: Color, alpha: float, scale_to: float) -> void:
	var size_px := maxi(12, int(s * scale_to))
	var width := UiTheme.BOLD.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var pos := at - Vector2(width * 0.5, 0)
	draw_string_outline(UiTheme.BOLD, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 7, Color(outline, alpha))
	draw_string(UiTheme.BOLD, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(color, alpha))


## Cỡ chữ của một loại ô chữ; dùng chung cho lúc giữ chỗ và lúc vẽ.
static func label_px(kind: String, cell: float) -> int:
	return maxi(12, int(cell * (0.40 if kind == "question" else 0.24)))


## Cỡ ô cần giữ cho một loại chữ.
static func label_size(kind: String, value: String, cell: float) -> Vector2:
	if kind == "alert":
		return Vector2(cell, cell) * 0.28
	var shown := value
	match kind:
		"num_damage":
			shown = "-" + value
		"num_heal":
			shown = "+" + value
		"question":
			shown = "?"
	var size_px := label_px(kind, cell)
	var width := UiTheme.BOLD.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	if kind in ["num_heal", "num_shield", "num_blocked"]:
		width += cell * 0.2
	return Vector2(ceilf(width) + 4.0, size_px + 4.0)


## Vẽ chữ trong ô đã giữ, chừa `indent` bên trái cho biểu tượng; bật ra một chút lúc đầu.
func _label(value: String, color: Color, outline: Color, alpha: float, indent: float) -> void:
	var size_px := label_px(fx_kind, s)
	var width := UiTheme.BOLD.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var lift := maxf(0.0, 1.0 - _t() * 8.0) * 4.0
	var pos := Vector2(rect.position.x + indent + (rect.size.x - indent - width) * 0.5, rect.end.y - 5.0 + lift)
	draw_string_outline(UiTheme.BOLD, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 6, Color(outline, alpha))
	draw_string(UiTheme.BOLD, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(color, alpha))


func _plus(at: Vector2, r: float, color: Color) -> void:
	draw_rect(Rect2(at - Vector2(r, r * 0.35), Vector2(r * 2, r * 0.7)), color)
	draw_rect(Rect2(at - Vector2(r * 0.35, r), Vector2(r * 0.7, r * 2)), color)


func _shield_icon(at: Vector2, r: float, color: Color, broken: bool) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(-r, -r), at + Vector2(r, -r), at + Vector2(r, r * 0.2),
			at + Vector2(0, r * 1.2), at + Vector2(-r, r * 0.2)]), color)
	if broken:
		draw_line(at + Vector2(-r, r), at + Vector2(r, -r), Color(0.05, 0.05, 0.1, color.a), 3.0)


func _heart(at: Vector2, r: float, color: Color) -> void:
	draw_circle(at + Vector2(-r * 0.55, 0), r * 0.65, color)
	draw_circle(at + Vector2(r * 0.55, 0), r * 0.65, color)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 1.15, r * 0.2), at + Vector2(r * 1.15, r * 0.2),
			at + Vector2(0, r * 1.4)]), color)


func _paw(at: Vector2, r: float, color: Color) -> void:
	var dark := Color(0.1, 0.2, 0.0, color.a)
	for spot: Array in [[Vector2(0, 0.35), 0.62], [Vector2(-0.75, -0.3), 0.3], [Vector2(-0.27, -0.68), 0.3],
			[Vector2(0.27, -0.68), 0.3], [Vector2(0.75, -0.3), 0.3]]:
		draw_circle(at + spot[0] * r, r * spot[1] + 2.0, dark)
		draw_circle(at + spot[0] * r, r * spot[1], color)


func _bone(at: Vector2, r: float, color: Color) -> void:
	var dark := Color(0.25, 0.15, 0.05, color.a)
	draw_line(at + Vector2(-r, 0), at + Vector2(r, 0), dark, r * 0.7)
	draw_line(at + Vector2(-r, 0), at + Vector2(r, 0), color, r * 0.45)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			draw_circle(at + Vector2(x * r, y * r * 0.28), r * 0.34, dark)
			draw_circle(at + Vector2(x * r, y * r * 0.28), r * 0.26, color)


func _star(at: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 10:
		points.append(at + Vector2.from_angle(TAU * i / 10.0 - PI / 2) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(points, color)


func _mound(at: Vector2, r: float, alpha: float) -> void:
	var points := PackedVector2Array()
	for i: int in 11:
		var a := PI + PI * i / 10.0
		points.append(at + Vector2(cos(a) * r, sin(a) * r * 0.75 - (r * 0.08 if i % 2 == 0 else 0.0)))
	draw_colored_polygon(points, Color(0.42, 0.25, 0.1, alpha))
	points.append(points[0])
	draw_polyline(points, Color(0.2, 0.11, 0.03, alpha), 2.0, true)


## Atlas registration from Void: pivot (64,64), x=0/128/256, durations 40/80/80 ms.
## Never interpreted as simulation time. At x4 the event label still has its normal lifetime.
static func contact_frame(local_ms: float) -> int:
	if local_ms < 0.0 or local_ms >= CONTACT_END_MS:
		return -1
	if local_ms < 40.0:
		return 0
	return 1 if local_ms < 120.0 else 2


func _draw_contact() -> void:
	var local_ms := age - delay
	var frame := contact_frame(local_ms)
	if frame < 0:
		return
	# Place the registered marker on the target's flank; even its largest painted
	# frame ends above the fixed 15px HP/ATB strip on the shortest phone board.
	var dest := contact_rect(to, s)
	var alpha := 0.9 * clampf((CONTACT_END_MS - local_ms) / 55.0, 0.0, 1.0)
	draw_texture_rect_region(VOID_CONTACT, dest,
			Rect2(frame * VOID_CELL, 0, VOID_CELL, VOID_CELL), Color(1, 1, 1, alpha))

static func contact_rect(centre: Vector2, cell: float) -> Rect2:
	var side := cell * 0.67
	# The largest non-transparent bottom across all frames is source y=91.
	var bottom_limit := centre.y + cell * 0.5 - 16.0
	var anchor := Vector2(centre.x + cell * 0.19, minf(centre.y + cell * 0.11, bottom_limit - side * 27.0 / VOID_CELL))
	return Rect2(anchor - Vector2.ONE * side * 0.5, Vector2.ONE * side)
