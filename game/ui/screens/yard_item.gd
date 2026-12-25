extends Button
## Đồ vật chạm được trong sân. Dùng chính SVG chuẩn của giao diện, với
## texture giữ sống qua các khung vẽ (không nạp file tạm trong _draw).

const UiTheme := preload("res://ui/ui_theme.gd")
const SIDE := Vector2(72, 72)
const ITEM_ART := {
	"bowl": preload("res://ui/icons/rice.svg"),
	"quest": preload("res://ui/icons/flag.svg"),
	"clock": preload("res://ui/icons/clock.svg"),
	"chest": preload("res://ui/icons/chest.svg"),
	"photo": preload("res://ui/icons/camera.svg"),
}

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
	var icon: Texture2D = ITEM_ART.get(kind)
	if icon == null:
		return
	draw_circle(centre + Vector2(0, 2), 18.5, Color(0, 0, 0, 0.22), true, -1, true)
	draw_circle(centre, 18.0, UiTheme.GOLD if kind == "chest" and ready_bounce else UiTheme.PRIMARY, true, -1, true)
	draw_circle(centre, 16.0, UiTheme.BG, true, -1, true)
	# Keep intrinsic aspect: the asymmetric rice bowl is never stretched square.
	var art_size := icon.get_size()
	var extent := art_size * (27.0 / maxf(art_size.x, art_size.y))
	draw_texture_rect(icon, Rect2(centre - extent * 0.5, extent), false)
	if kind == "chest" and ready_bounce:
		for offset: Vector2 in [Vector2(-21, -13), Vector2(21, -10), Vector2(0, -22)]:
			draw_line(centre + offset + Vector2(-3, 0), centre + offset + Vector2(3, 0), Color.WHITE, 1.5, true)
			draw_line(centre + offset + Vector2(0, -3), centre + offset + Vector2(0, 3), Color.WHITE, 1.5, true)
