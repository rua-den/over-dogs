extends Button
## Đồ vật chạm được trong sân: nhãn nhỏ bên dưới. Rương và máy ảnh vẽ bằng nét,
## bát đã có sẵn trong tranh sân.

const UiTheme := preload("res://ui/ui_theme.gd")
const SIDE := Vector2(72, 72)

var kind: String = ""
## Rương đang có quà: nảy nhẹ.
var ready_bounce: bool = false

var _label: Label
var _time: float = 0.0


func setup(item_kind: String, text: String) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	kind = item_kind
	flat = true
	focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	size = SIDE
	_label = UiTheme.label("", 13, UiTheme.INK, true)
	_label.add_theme_stylebox_override("normal", UiTheme.box(Color(UiTheme.BG, 0.92), UiTheme.GOLD, 1))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	caption(text)


func caption(text: String) -> void:
	tooltip_text = text
	accessibility_name = text
	_label.visible = kind in ["quest", "clock"] or (kind == "bowl" and text.contains("×"))
	_label.text = text
	_label.reset_size()
	_label.position = Vector2((SIDE.x - _label.size.x) / 2.0, SIDE.y - _label.size.y + 6.0)


func _process(delta: float) -> void:
	if not ready_bounce:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var lift := -absf(sin(_time * 4.0)) * 7.0 if ready_bounce else 0.0
	var centre := Vector2(SIDE.x / 2.0, 30.0 + lift)
	var dark := Color("#3a2500")
	match kind:
		"bowl", "quest", "clock":
			draw_circle(centre + Vector2(0, 3), 25, Color("#50261a"))
			draw_circle(centre, 25, UiTheme.GOLD)
			draw_circle(centre, 22, UiTheme.BG)
			var icon_key := "rice" if kind == "bowl" else ("clock" if kind == "clock" else "flag")
			draw_texture_rect(UiTheme.icon(icon_key), Rect2(centre - Vector2(21, 21), Vector2(42, 42)), false)
		"chest":
			draw_circle(Vector2(SIDE.x / 2.0, 46), 16, Color(0, 0, 0, 0.18))
			var body := Rect2(centre + Vector2(-19, -4), Vector2(38, 20))
			draw_rect(body, Color("#9a5b2b"))
			draw_rect(body, dark, false, 2.0)
			var lid := Rect2(centre + Vector2(-21, -17), Vector2(42, 14))
			draw_rect(lid, Color("#b97534"))
			draw_rect(lid, dark, false, 2.0)
			for x: float in [-12.0, 9.0]:
				draw_rect(Rect2(centre + Vector2(x, -17), Vector2(4, 33)), UiTheme.GOLD)
			draw_rect(Rect2(centre + Vector2(-4, -6), Vector2(8, 9)), UiTheme.GOLD)
			draw_rect(Rect2(centre + Vector2(-4, -6), Vector2(8, 9)), dark, false, 1.0)
			if ready_bounce:
				for offset: Vector2 in [Vector2(-27, -16), Vector2(27, -12), Vector2(0, -26)]:
					draw_line(centre + offset + Vector2(-4, 0), centre + offset + Vector2(4, 0), Color.WHITE, 2.0)
					draw_line(centre + offset + Vector2(0, -4), centre + offset + Vector2(0, 4), Color.WHITE, 2.0)
		"photo":
			draw_circle(Vector2(SIDE.x / 2.0, 46), 15, Color(0, 0, 0, 0.18))
			var body := Rect2(centre + Vector2(-20, -11), Vector2(40, 27))
			draw_rect(Rect2(centre + Vector2(-9, -18), Vector2(18, 8)), Color("#40505a"))
			draw_rect(body, Color("#5b6f7c"))
			draw_rect(body, dark, false, 2.0)
			draw_circle(centre + Vector2(0, 2), 10, Color("#20303a"))
			draw_circle(centre + Vector2(0, 2), 6, Color("#8fd0ff"))
			draw_circle(centre + Vector2(-2, 0), 2, Color.WHITE)
			draw_rect(Rect2(centre + Vector2(11, -7), Vector2(5, 4)), UiTheme.GOLD)
