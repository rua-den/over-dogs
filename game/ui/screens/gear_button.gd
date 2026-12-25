extends Button
## Real imported illustrated settings glyph, with the unchanged 52px target.
const UiTheme := preload("res://ui/ui_theme.gd")

func _init() -> void:
	custom_minimum_size = Vector2(52, 52)
	focus_mode = Control.FOCUS_NONE
	UiTheme.icon_only(self, "gear", "Cài đặt", 24)
