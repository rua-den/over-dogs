extends Button
## Nút cài đặt: bánh răng vẽ bằng nét.

const UiTheme := preload("res://ui/ui_theme.gd")


func _init() -> void:
	custom_minimum_size = Vector2(52, 52)
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	var centre := size / 2.0
	for i: int in 8:
		var way := Vector2.from_angle(TAU * i / 8.0)
		draw_line(centre + way * 6.0, centre + way * 10.5, UiTheme.INK, 4.0)
	draw_circle(centre, 8.0, UiTheme.INK)
	draw_circle(centre, 3.5, UiTheme.PANEL_HI)
