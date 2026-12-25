extends RefCounted
## Màu, phông và kiểu nút dùng chung cho mọi màn.

const BG := Color("#173229")
const PANEL := Color("#21463a")
const PANEL_HI := Color("#2e5c4c")
const INK := Color("#fff6df")
const MUTED := Color("#b9d3c2")
const GOLD := Color("#ffc94d")
const GOLD_INK := Color("#3a2500")
const ALLY := Color("#3fb8ff")
const FOE := Color("#ff5c4d")
const HP := Color("#7be05a")
const HP_LOW := Color("#ffb02e")
const GAUGE := Color("#ffe66b")

# Bundle the tiny status alphabet: Web exports cannot rely on the OS's emoji/symbol fonts.
const BACK_ICON: Texture2D = preload("res://ui/icons/back.svg")
const SINGLE_INK := ["back", "close", "check", "bag", "band", "camera", "collar", "download", "flag", "gear", "home", "loan", "lock", "log", "log_off", "map", "mute", "pause", "paw", "paws", "play", "plus", "pose", "remove", "reset", "skip", "team", "upgrade", "vest", "volume"]
const REGULAR: Font = preload("res://assets/fonts/regular-ui.tres")
const BOLD: Font = preload("res://assets/fonts/bold-ui.tres")


static func box(color: Color, border: Color = Color.TRANSPARENT, width: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(6)
	return style


static func icon(key: String) -> Texture2D:
	if key == "back":
		return BACK_ICON
	return load("res://ui/icons/%s.svg" % key)


static func decorate(node: Button, key: String, width: int = 22) -> void:
	node.icon = icon(key)
	# Raster import resolution must not control touch-button minimum size.
	node.expand_icon = true
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	node.set_meta("single_ink", key in SINGLE_INK)
	_apply_icon_ink(node)
	node.add_theme_constant_override("icon_max_width", width)


## Icon-first action: keep a meaningful text alternative without occupying button space.
## Pass a translation key (or already localized label). Never replace the callback.
static func icon_only(node: Button, key: String, localized_semantic_name: String, size: int = 28) -> void:
	var label := OdLocale.text(localized_semantic_name)
	var path := "res://ui/icons/%s.svg" % key
	var texture: Texture2D = BACK_ICON if key == "back" else (icon(key) if ResourceLoader.exists(path) else null)
	node.tooltip_text = label
	node.accessibility_name = label
	node.custom_minimum_size = node.custom_minimum_size.max(Vector2(52, 52))
	if texture == null:
		# Keep the semantic action readable if imported art is temporarily missing.
		node.text = label
		return
	node.icon = texture
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	node.set_meta("single_ink", key in SINGLE_INK)
	_apply_icon_ink(node)
	node.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.expand_icon = true
	node.add_theme_constant_override("icon_max_width", size)
	node.text = ""


static func make() -> Theme:
	var theme := Theme.new()
	theme.default_font = REGULAR
	theme.default_font_size = 15
	theme.set_color("font_color", "Label", INK)
	theme.set_font("font", "Button", BOLD)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", INK)
	theme.set_stylebox("normal", "Button", box(PANEL_HI, Color("#4d8570"), 2))
	theme.set_stylebox("hover", "Button", box(PANEL_HI, Color("#4d8570"), 2))
	theme.set_stylebox("pressed", "Button", box(PANEL, GOLD, 2))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("disabled", "Button", box(Color("#1b3a30"), Color("#33584a"), 2))
	theme.set_color("font_disabled_color", "Button", Color("#7f9c8e"))
	theme.set_stylebox("panel", "PanelContainer", panel_box())
	theme.set_stylebox("normal", "LineEdit", box(Color("#10251e"), GOLD, 2))
	theme.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	theme.set_color("font_color", "LineEdit", INK)
	for kind: String in ["HScrollBar", "VScrollBar"]:
		for state: String in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
			var track := state.begins_with("scroll")
			var style := box(Color("#112e27") if track else (Color("#76b69e") if state == "grabber" else GOLD))
			style.set_corner_radius_all(4)
			style.set_content_margin_all(4)
			theme.set_stylebox(state, kind, style)
		for part: String in ["increment", "decrement"]:
			for suffix: String in ["", "_highlight", "_pressed"]:
				theme.set_icon(part + suffix, kind, PlaceholderTexture2D.new())
	return theme


static func panel_box(color: Color = PANEL, border: Color = Color("#4d8570")) -> StyleBoxFlat:
	var style := box(color, border, 2)
	style.set_content_margin_all(10)
	return style


static func button(text: String, action: Callable, min_size: Vector2 = Vector2(64, 52)) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = min_size
	node.focus_mode = Control.FOCUS_NONE
	node.pressed.connect(action)
	return node


static func label(text: String, size: int = 15, color: Color = INK, bold: bool = false) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	if bold:
		node.add_theme_font_override("font", BOLD)
	return node


## Nút vàng cho hành động chính, hoặc nút đang được chọn.
static func set_gold(node: Button, gold: bool) -> void:
	node.set_meta("gold_surface", gold)
	_apply_icon_ink(node)
	for state: String in ["normal", "hover", "pressed"]:
		if gold:
			node.add_theme_stylebox_override(state, box(GOLD, Color("#fff0b8"), 2))
		else:
			node.remove_theme_stylebox_override(state)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		if gold:
			node.add_theme_color_override(state, GOLD_INK)
		else:
			node.remove_theme_color_override(state)


# Recolor line icons only. Preserve skin/food/portrait colors on selected controls.
static func _apply_icon_ink(node: Button) -> void:
	var dark: bool = node.get_meta("gold_surface", false) and node.get_meta("single_ink", false)
	for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		if dark:
			node.add_theme_color_override(state, Color("#36270f"))
		else:
			node.remove_theme_color_override(state)


static func seconds(ms: int) -> String:
	var formatted := "%.1f" % (ms / 1000.0)
	return formatted if OdLocale.language == "en" else formatted.replace(".", ",")
