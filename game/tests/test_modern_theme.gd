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
# Read the actual imported texture, not a promised palette CSS value.
func skin_contrast(style: StyleBoxTexture, ink: Color) -> bool:
	var bitmap := style.texture.get_image()
	var ok := true
	for y: float in [0.2,0.35,0.5,0.65,0.8]:
		ok = ok and contrast(ink,bitmap.get_pixel(bitmap.get_width()/2,int(bitmap.get_height()*y))) >= 4.5
	return ok

## Count actual transparent coverage in all four 12x12 corner regions.
func corner_cutouts(pixels: Image) -> int:
	var cutouts := 0
	for x: int in pixels.get_width():
		for y: int in pixels.get_height():
			var near_x := mini(x, pixels.get_width() - 1 - x)
			var near_y := mini(y, pixels.get_height() - 1 - y)
			if near_x < 12 and near_y < 12 and pixels.get_pixel(x,y).a < .10:
				cutouts += 1
	return cutouts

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
		var style := glyph.get_theme_stylebox(state) as StyleBoxTexture
		ck(style != null and style.texture == ThemeKit.HUD_SKINS[state] and style.get_minimum_size() == Vector2(12,12), "native Kenney control " + state)
		if style != null:
			ck(skin_contrast(style, ThemeKit.INK), "normal ink on " + state)
	ThemeKit.set_gold(glyph, true)
	ck(not glyph.has_theme_color_override("icon_normal_color") and glyph.icon == ThemeKit.BACK_ICON, "selected illustrated ink preserved")
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var style := glyph.get_theme_stylebox(state) as StyleBoxTexture
		var key := "primary_hover" if state == "hover" else ("primary_pressed" if state in ["pressed","hover_pressed"] else "primary")
		ck(style != null and style.texture == ThemeKit.HUD_SKINS[key] and style.get_minimum_size() == Vector2(12,12), "native primary variant " + state)
		if style != null:
			ck(skin_contrast(style, ThemeKit.PRIMARY_INK), "primary contrast " + state)
	ThemeKit.set_gold(glyph, false)
	ck(not glyph.has_theme_stylebox_override("normal") and not glyph.has_theme_color_override("icon_normal_color"), "deselection restores skin without flattening illustration")
	var meal := ThemeKit.button("Food", func() -> void: pass)
	host.add_child(meal)
	ThemeKit.decorate(meal, "meal_chao", 46)
	ThemeKit.set_gold(meal, true)
	ck(meal.expand_icon and meal.get_theme_constant("icon_max_width") == 46 and not meal.has_theme_color_override("icon_normal_color"), "authored food illustration remains full color and size")
	ck(contrast(ThemeKit.MUTED, ThemeKit.PANEL) >= 4.5 and contrast(ThemeKit.PAPER_INK, ThemeKit.PAPER) >= 4.5 and contrast(ThemeKit.PAPER_MUTED, ThemeKit.PAPER_SELECTED) >= 4.5, "normal and porcelain copy contrast")
	ck(contrast(ThemeKit.LOSS, ThemeKit.PANEL) >= 4.5 and contrast(ThemeKit.PRIMARY, ThemeKit.PANEL) >= 4.5, "semantic results contrast")
	ck(contrast(ThemeKit.BORDER, ThemeKit.PANEL_HI) >= 3.0, "regular control boundaries")
	ck(ThemeKit.GOLD == Color("#ffc94d") and ThemeKit.ALLY == Color("#3fb8ff") and ThemeKit.FOE == Color("#ff5c4d") and ThemeKit.HP == Color("#7be05a") and ThemeKit.GAUGE == Color("#ffe66b"), "resource/team/health/ATB identity unchanged")
	var active := ThemeKit.panel_box(ThemeKit.PAPER_SELECTED, ThemeKit.PAPER_ACCENT)
	ck(active.texture == ThemeKit.HUD_SKINS.paper_active and active.get_minimum_size() == Vector2(20,20), "selected porcelain panel retains 10px padding")
	ck(skin_contrast(active, ThemeKit.PAPER_INK), "porcelain actual texture contrast")
	for semantic: Array in [[ThemeKit.FOE, "panel_danger"], [ThemeKit.GOLD, "panel_reward"]]:
		var actual := ThemeKit.panel_box(ThemeKit.PANEL, semantic[0])
		var img := actual.texture.get_image()
		var edge := img.get_pixel(img.get_width()/2, 1)
		ck(actual.texture == ThemeKit.HUD_SKINS[semantic[1]] and edge.is_equal_approx(semantic[0]), "explicit danger or reward border survives in actual texture " + semantic[1])
	ck(ThemeKit.panel_box(ThemeKit.INK, ThemeKit.GOLD).texture == ThemeKit.HUD_SKINS.paper_reward, "photo reward-gold frame")
	ck(ThemeKit.HUD_METER.resource_path.ends_with("/meter_soft.svg"), "combat uses rounded meter derivative")
	ck(ResourceLoader.exists("res://assets/hud/kenney-ui-pack/meter.svg"), "original meter source retained")
	for key: String in ThemeKit.HUD_SKINS:
		var skin := ThemeKit.hud_skin(key)
		var pixels := skin.texture.get_image()
		ck(pixels.get_pixel(3,3).a < 0.10 and pixels.get_pixel(60,3).a < 0.10
			and pixels.get_pixel(3,60).a < 0.10 and pixels.get_pixel(60,60).a < 0.10,
			key + " actually rounded all four corners (not only style name)")
		var original_name := "panel" if key.begins_with("panel") or key.begins_with("paper") or key == "header" else ("button_pressed" if "pressed" in key else "button_depth")
		var original: Texture2D = load("res://assets/hud/kenney-ui-pack/%s.svg" % original_name)
		var actual_cut := corner_cutouts(pixels)
		var old_cut := corner_cutouts(original.get_image())
		ck(actual_cut >= old_cut + 60, "%s substantial rounded transparent coverage %d vs %d" % [key, actual_cut, old_cut])
		ck(pixels.get_pixel(32,32).a > .98 and skin.get_texture_margin(SIDE_LEFT) == 18.0
			and skin.get_texture_margin(SIDE_TOP) == 18.0 and skin.get_texture_margin(SIDE_BOTTOM) == 18.0,
			key + " protected nine-slice radius and opaque center")
	var meter := ThemeKit.HUD_METER.get_image()
	ck(meter.get_pixel(1,1).a < .05 and meter.get_pixel(meter.get_width()/2,meter.get_height()/2).a > .98,
		"meter has truly transparent soft capsule ends")
	host.free()
	print("%s modern theme: %d/%d" % ["PASS" if failures == 0 else "FAIL", checks-failures, checks])
	quit(int(failures != 0))
