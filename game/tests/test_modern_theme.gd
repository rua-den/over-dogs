extends SceneTree
const ThemeKit := preload("res://ui/ui_theme.gd")
var failures := 0
var checks := 0
func _initialize() -> void:
	run.call_deferred()
func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)
func channel(c: float) -> float:
	return c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)
func lum(c: Color) -> float:
	return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b)
func contrast(a: Color, b: Color) -> float:
	return (maxf(lum(a), lum(b)) + 0.05) / (minf(lum(a), lum(b)) + 0.05)
func run() -> void:
	var host := Control.new()
	host.theme = ThemeKit.make()
	root.add_child(host)
	var glyph := ThemeKit.button("", func() -> void: pass)
	host.add_child(glyph)
	ThemeKit.icon_only(glyph, "back", "Lùi", 28)
	ck(glyph.get_theme_constant("icon_max_width") == 22 and minf(glyph.custom_minimum_size.x, glyph.custom_minimum_size.y) >= 52, "compact art does not reduce touch area")
	ck(glyph.icon == ThemeKit.BACK_ICON and glyph.tooltip_text == glyph.accessibility_name, "native graphic and semantic action")
	for state: String in ["normal", "hover", "pressed"]:
		var style := glyph.get_theme_stylebox(state) as StyleBoxFlat
		ck(contrast(ThemeKit.INK, style.bg_color) >= 4.5, "normal ink on " + state)
	ThemeKit.set_gold(glyph, true)
	ck(glyph.get_theme_color("icon_normal_color") == ThemeKit.PRIMARY_INK, "selected monochrome ink")
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var style := glyph.get_theme_stylebox(state) as StyleBoxFlat
		ck(contrast(ThemeKit.PRIMARY_INK, style.bg_color) >= 4.5, "primary contrast " + state)
	ThemeKit.set_gold(glyph, false)
	ck(not glyph.has_theme_stylebox_override("normal") and glyph.get_theme_color("icon_normal_color") == ThemeKit.INK, "deselection restores normal palette")
	var meal := ThemeKit.button("Food", func() -> void: pass)
	host.add_child(meal)
	ThemeKit.decorate(meal, "meal_chao", 46)
	ThemeKit.set_gold(meal, true)
	ck(meal.expand_icon and meal.get_theme_constant("icon_max_width") == 46 and not meal.has_theme_color_override("icon_normal_color"), "authored food illustration remains full color and size")
	ck(contrast(ThemeKit.MUTED, ThemeKit.PANEL) >= 4.5 and contrast(ThemeKit.PAPER_INK, ThemeKit.PAPER) >= 4.5 and contrast(ThemeKit.PAPER_MUTED, ThemeKit.PAPER_SELECTED) >= 4.5, "normal and porcelain copy contrast")
	ck(contrast(ThemeKit.LOSS, ThemeKit.PANEL) >= 4.5 and contrast(ThemeKit.PRIMARY, ThemeKit.PANEL) >= 4.5, "semantic results contrast")
	ck(contrast(ThemeKit.BORDER, ThemeKit.PANEL_HI) >= 3.0, "regular control boundaries")
	ck(ThemeKit.GOLD == Color("#ffc94d") and ThemeKit.ALLY == Color("#3fb8ff") and ThemeKit.FOE == Color("#ff5c4d") and ThemeKit.HP == Color("#7be05a") and ThemeKit.GAUGE == Color("#ffe66b"), "resource/team/health/ATB identity unchanged")
	host.free()
	print("%s modern theme: %d/%d" % ["PASS" if failures == 0 else "FAIL", checks-failures, checks])
	quit(int(failures != 0))
