extends RefCounted
## Màu, phông và kiểu nút dùng chung cho mọi màn.

# UI shell (independent from combat/resource/rarity colors below).
const BG := Color("#13272d")
const PANEL := Color("#1b353b")
const PANEL_HI := Color("#28454d")
const BORDER := Color("#779299")
const INK := Color("#f3f7f7")
const MUTED := Color("#b7cbd0")
const PRIMARY := Color("#6de2ce")
const PRIMARY_HOVER := Color("#8eecdd")
const PRIMARY_PRESSED := Color("#5bc9b9")
const PRIMARY_EDGE := Color("#b0f6e8")
const PRIMARY_INK := Color("#112e34")
const LOSS := Color("#ffa39c")
const SELECTION := Color("#325b61")
const PAPER := Color("#edf4f3")
const PAPER_SELECTED := Color("#dbf4ed")
const PAPER_BORDER := Color("#aac3c2")
const PAPER_ACCENT := Color("#39998b")
const PAPER_INK := Color("#203940")
const PAPER_MUTED := Color("#4a646b")
const GOLD := Color("#ffc94d")
const GOLD_INK := Color("#3a2500")
const ALLY := Color("#3fb8ff")
const FOE := Color("#ff5c4d")
const HP := Color("#7be05a")
const HP_LOW := Color("#ffb02e")
const GAUGE := Color("#ffe66b")

# Bundle the tiny status alphabet: Web exports cannot rely on the OS's emoji/symbol fonts.
const BACK_ICON: Texture2D = preload("res://ui/icons/back.svg")
const SINGLE_INK := ["back", "close", "check", "bag", "band", "camera", "collar", "download", "flag", "gear", "guide", "home", "loan", "lock", "log", "log_off", "map", "mute", "pause", "paw", "paws", "play", "plus", "pose", "remove", "reset", "skip", "team", "upgrade", "vest", "volume"]
const REGULAR: Font = preload("res://assets/fonts/regular-ui.tres")
const BOLD: Font = preload("res://assets/fonts/bold-ui.tres")


static func box(color: Color, border: Color = Color.TRANSPARENT, width: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(11)
	style.set_content_margin_all(6)
	return style


const HUD_SKINS := {
	"normal": preload("res://assets/hud/kenney-ui-pack/skin_normal.svg"),
	"hover": preload("res://assets/hud/kenney-ui-pack/skin_hover.svg"),
	"pressed": preload("res://assets/hud/kenney-ui-pack/skin_pressed.svg"),
	"disabled": preload("res://assets/hud/kenney-ui-pack/skin_disabled.svg"),
	"selected_tile": preload("res://assets/hud/kenney-ui-pack/skin_selected_tile.svg"),
	"primary": preload("res://assets/hud/kenney-ui-pack/skin_primary.svg"),
	"primary_hover": preload("res://assets/hud/kenney-ui-pack/skin_primary_hover.svg"),
	"primary_pressed": preload("res://assets/hud/kenney-ui-pack/skin_primary_pressed.svg"),
	"panel": preload("res://assets/hud/kenney-ui-pack/skin_panel.svg"),
	"panel_active": preload("res://assets/hud/kenney-ui-pack/skin_panel_active.svg"),
	"panel_danger": preload("res://assets/hud/kenney-ui-pack/skin_panel_danger.svg"),
	"panel_reward": preload("res://assets/hud/kenney-ui-pack/skin_panel_reward.svg"),
	"paper_reward": preload("res://assets/hud/kenney-ui-pack/skin_paper_reward.svg"),
	"paper": preload("res://assets/hud/kenney-ui-pack/skin_paper.svg"),
	"paper_active": preload("res://assets/hud/kenney-ui-pack/skin_paper_active.svg"),
	"header": preload("res://assets/hud/kenney-ui-pack/skin_header.svg"),
}
const HUD_METER: Texture2D = preload("res://assets/hud/kenney-ui-pack/meter.svg")

## The underlying Kenney vector paths retain their authored corner radius, bevel
## and recessed panel lines; palette-only derivatives create readable states.
static func hud_skin(key: String, margin: float = 6.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = HUD_SKINS[key]
	style.set_texture_margin_all(8.0)
	if key in ["normal", "hover", "disabled", "selected_tile", "primary", "primary_hover"]:
		style.set_texture_margin(SIDE_BOTTOM, 12.0)
	style.set_content_margin_all(margin)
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
	# Keep authored full-color illustrations legible; only interface glyphs shrink.
	node.add_theme_constant_override("icon_max_width", mini(width, 20) if key in SINGLE_INK else width)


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
	node.add_theme_constant_override("icon_max_width", mini(size, 22) if key in SINGLE_INK else size)
	node.text = ""


static func make() -> Theme:
	var theme := Theme.new()
	theme.default_font = REGULAR
	theme.default_font_size = 15
	theme.set_color("font_color", "Label", INK)
	theme.set_font("font", "Button", BOLD)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", INK)
	theme.set_stylebox("normal", "Button", hud_skin("normal"))
	theme.set_stylebox("hover", "Button", hud_skin("hover"))
	theme.set_stylebox("pressed", "Button", hud_skin("pressed"))
	theme.set_stylebox("hover_pressed", "Button", hud_skin("pressed"))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("disabled", "Button", hud_skin("disabled"))
	theme.set_color("font_disabled_color", "Button", Color("#90a4aa"))
	theme.set_stylebox("panel", "PanelContainer", panel_box())
	theme.set_stylebox("normal", "LineEdit", box(Color("#142a30"), PRIMARY, 2))
	theme.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	theme.set_color("font_color", "LineEdit", INK)
	for kind: String in ["HScrollBar", "VScrollBar"]:
		for state: String in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
			var track := state.begins_with("scroll")
			var style := box(Color("#182c33") if track else (Color("#77a9a8") if state == "grabber" else PRIMARY))
			style.set_corner_radius_all(4)
			style.set_content_margin_all(4)
			theme.set_stylebox(state, kind, style)
		for part: String in ["increment", "decrement"]:
			for suffix: String in ["", "_highlight", "_pressed"]:
				theme.set_icon(part + suffix, kind, PlaceholderTexture2D.new())
	return theme


static func panel_box(color: Color = PANEL, border: Color = BORDER) -> StyleBoxTexture:
	var selected := border in [PRIMARY, PAPER_ACCENT]
	var key: String
	if border == FOE:
		key = "panel_danger"
	elif border == GOLD:
		key = "paper_reward" if color in [PAPER, PAPER_SELECTED, INK] else "panel_reward"
	elif color in [PAPER, PAPER_SELECTED, INK]:
		key = "paper_active" if selected or color == PAPER_SELECTED else "paper"
	elif color.r < PANEL.r and color.g < PANEL.g:
		key = "header"
	else:
		key = "panel_active" if selected else "panel"
	var style := hud_skin(key, 10.0)
	style.set_meta("hud_border", border)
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


## Legacy helper name retained for caller compatibility. This is now the jade
## primary action/selection treatment; gold remains an economy and combat color.
static func set_gold(node: Button, gold: bool) -> void:
	node.set_meta("gold_surface", gold)
	_apply_icon_ink(node)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		if gold:
			var skin := "primary_hover" if state == "hover" else ("primary_pressed" if state in ["pressed", "hover_pressed"] else "primary")
			node.add_theme_stylebox_override(state, hud_skin(skin))
		else:
			node.remove_theme_stylebox_override(state)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		if gold:
			node.add_theme_color_override(state, PRIMARY_INK)
		else:
			node.remove_theme_color_override(state)


# Recolor line icons only. Preserve skin/food/portrait colors on selected controls.
static func _apply_icon_ink(node: Button) -> void:
	var monochrome: bool = node.get_meta("single_ink", false)
	var selected: bool = node.get_meta("gold_surface", false)
	for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color", "icon_disabled_color"]:
		if monochrome:
			var tint := MUTED if state == "icon_disabled_color" else (PRIMARY_INK if selected else INK)
			node.add_theme_color_override(state, tint)
		else:
			node.remove_theme_color_override(state)


static func seconds(ms: int) -> String:
	var formatted := "%.1f" % (ms / 1000.0)
	return formatted if OdLocale.language == "en" else formatted.replace(".", ",")
