extends Control
## Khung chung: tiêu đề ở trên, nội dung cuộn ở giữa, thanh nút dưới tầm ngón cái.

const UiTheme := preload("res://ui/ui_theme.gd")
const DogView := preload("res://ui/screens/dog_view.gd")
const Texts := preload("res://ui/battle_fx/texts.gd")
const BUTTON_H := 52

var app: Node
var args: Dictionary = {}
var player: Player
var title_label: Label
var money_label: Label
var _stone: Label
var _gem: TextureRect
var body: VBoxContainer
var bar: HBoxContainer
var back_button: Button
var primary_button: Button
## Chỗ dành riêng cho thông báo ngắn, không che gì.
var toast_label: Label


func setup(host: Node, arguments: Dictionary) -> void:
	# Smooth static UI images at fractional device scales; animated pixel art opts out.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	app = host
	args = arguments
	player = host.player
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	build()


## Màn con ghi đè.
func build() -> void:
	pass


## Nút lùi: mặc định về sân.
func back() -> void:
	app.go("home")


func margin_box(parent: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var names := ["margin_left", "margin_top", "margin_right", "margin_bottom"]
	var insets: Array = app.insets()
	for i: int in 4:
		margin.add_theme_constant_override(names[i], int(insets[i]))
	parent.add_child(margin)
	return margin


func frame(title: String, scroll: bool = true, with_back: bool = true) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin_box(self).add_child(column)

	var head := HBoxContainer.new()
	head.custom_minimum_size = Vector2(0, 34)
	column.add_child(head)
	title_label = UiTheme.label(title, 20, UiTheme.INK, true)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title_label)
	build_resource_strip(head)

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if scroll:
		var area := ScrollContainer.new()
		area.size_flags_vertical = Control.SIZE_EXPAND_FILL
		area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(area)
		area.add_child(body)
	else:
		column.add_child(body)

	toast_slot(column)
	bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	column.add_child(bar)
	if with_back:
		back_button = button("Lùi", back, 52)
		UiTheme.icon_only(back_button, "back", "Lùi")
		bar.add_child(back_button)


## Hàng cố định giữa tiêu đề và phần cuộn; dùng với frame(..., true).
func pinned_row(gap: int = 8) -> HBoxContainer:
	var scroll := body.get_parent() as ScrollContainer
	var column := scroll.get_parent() as VBoxContainer
	var head := row(column, gap)
	column.move_child(head, scroll.get_index())
	return head


func toast_slot(_parent: Control) -> void:
	toast_label = wrapped("", 14, UiTheme.PRIMARY_INK, true, true)
	toast_label.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.PRIMARY))
	toast_label.visible = false
	add_child(toast_label)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 12)
	toast_label.offset_top = 58
	toast_label.z_index = 180
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func build_resource_strip(parent: Control) -> void:
	var strip := row(parent, 3)
	strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for key: String in ["rice", "stone"]:
		var pic := TextureRect.new()
		pic.texture = UiTheme.icon(key)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(21, 21)
		strip.add_child(pic)
		var amount := UiTheme.label("", 14, UiTheme.GOLD, true)
		strip.add_child(amount)
		if key == "rice":
			money_label = amount
		else:
			_stone = amount
			_gem = pic
	refresh_money()


func refresh_money() -> void:
	if money_label == null:
		return
	# Số trong bộ nhớ chưa chắc đã vào kho.
	money_label.text = OdLocale.text("Chưa lưu được") if app.unsaved != "" else Player.group(player.state.rice)
	money_label.tooltip_text = OdLocale.text("Cơm %s · Đá %s", [Player.group(player.state.rice), Player.group(player.state.stone)])
	_stone.text = Player.group(player.state.stone)
	_stone.visible = app.unsaved == ""
	_gem.visible = _stone.visible


func button(text: String, action: Callable, width: float = 56, height: float = BUTTON_H) -> Button:
	var node := UiTheme.button(text, action, Vector2(width, height))
	# Kéo trên nút vẫn cuộn được danh sách.
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	return node


## Nút hành động chính chiếm phần còn lại của thanh dưới.
func primary(text: String, action: Callable) -> Button:
	primary_button = button(text, action)
	primary_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	primary_button.clip_text = true
	UiTheme.set_gold(primary_button, true)
	bar.add_child(primary_button)
	return primary_button


func wrapped(text: String, font_size: int = 15, color: Color = UiTheme.INK, bold: bool = false,
		centered: bool = false) -> Label:
	var node := UiTheme.label(text, font_size, color, bold)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.custom_minimum_size = Vector2(40, 0)
	if centered:
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return node


func card(parent: Control, border: Color = UiTheme.BORDER) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.panel_box(UiTheme.PANEL, border))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	return column


func row(parent: Control, separation: int = 8) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	parent.add_child(node)
	return node


func portrait(art: String, side: float) -> TextureRect:
	var node := TextureRect.new()
	# Preserve authored pixel edges in full-size portraits, soften small thumbnails only.
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if side >= 128.0 else CanvasItem.TEXTURE_FILTER_LINEAR
	var path := "res://assets/portraits/%s.webp" % art
	if ResourceLoader.exists(path):
		node.texture = load(path)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size = Vector2(side, side)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func gear_icon(item: String, side: float) -> Control:
	var path := "res://assets/gear/icon/%s.webp" % item
	# Món chưa có tranh webp dùng hình SVG tạm.
	if not ResourceLoader.exists(path):
		path = "res://assets/gear/icon/%s.svg" % item
	if item != "" and ResourceLoader.exists(path):
		var node := TextureRect.new()
		node.texture = load(path)
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		node.custom_minimum_size = Vector2(side, side)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return node
	# Món chưa có tranh: ô chữ.
	var holder := UiTheme.label("?" if item != "" else "+", 22, UiTheme.MUTED, true)
	holder.custom_minimum_size = Vector2(side, side)
	holder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return holder


## Một nút bọc nội dung tự xếp (ảnh và chữ), nội dung không bắt chạm.
func tile(action: Callable, min_size: Vector2, content: Array, gold: bool = false) -> Button:
	var node := button("", action, min_size.x, min_size.y)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.add_child(column)
	for part: Control in content:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(part)
	if gold:
		node.add_theme_stylebox_override("normal", UiTheme.hud_skin("selected_tile"))
		node.add_theme_stylebox_override("hover", UiTheme.hud_skin("selected_tile"))
	return node


## Tên hợp lệ có thể rộng hơn ô 108 px. Giữ tên thật, hai dòng và dự phòng tooltip
## (không cần rê chuột để đọc tên thông thường); không ép cột ngang tràn sang cún khác.
func fit_card_name(node: Label, owner: Button) -> void:
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.max_lines_visible = 2
	node.clip_text = true
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	node.custom_minimum_size.y = ceilf(node.get_theme_font("font").get_height(node.get_theme_font_size("font_size")) * 2.0 + 3.0)
	owner.tooltip_text = node.text
	owner.accessibility_name = node.text


static func stars(count: int) -> String:
	return "★".repeat(count) + "☆".repeat(5 - count)


## D2–D6 keep the light book/card contrast from the board in a cool porcelain palette.
func paper_cards() -> void:
	for panel: PanelContainer in body.find_children("*", "PanelContainer", true, false):
		var old := panel.get_theme_stylebox("panel")
		if old == null:
			continue
		var border: Color = old.border_color if old is StyleBoxFlat else old.get_meta("hud_border", UiTheme.BORDER)
		var selected := border in [UiTheme.GOLD, UiTheme.PRIMARY]
		var paper := UiTheme.panel_box(UiTheme.PAPER_SELECTED if selected else UiTheme.PAPER,
			UiTheme.PAPER_ACCENT if selected else UiTheme.PAPER_BORDER)
		panel.add_theme_stylebox_override("panel", paper)
		for label: Label in panel.find_children("*", "Label", true, false):
			var ink := label.get_theme_color("font_color")
			if ink == UiTheme.HP:
				ink = Color("#226137")
			elif ink == UiTheme.HP_LOW:
				ink = Color("#a33e24")
			elif ink == UiTheme.GOLD:
				ink = Color("#795216")
			elif ink == UiTheme.PRIMARY:
				ink = Color("#175b55")
			elif ink == UiTheme.MUTED:
				ink = UiTheme.PAPER_MUTED
			else:
				ink = UiTheme.PAPER_INK
			label.add_theme_color_override("font_color", ink)


## Shared existing meal UI for the yard and recovery routing; no cost or choice changes.
func show_meal_picker(on_eat: Callable) -> void:
	var parts: Array = [wrapped(OdLocale.text("Cả đàn ăn chung một món, dùng trong %d trận. Miễn phí.", Player.MEAL_FIGHTS),
			14, UiTheme.MUTED, false, true)]
	var choices: Array = []
	for id: String in Player.MEALS:
		var meal: Dictionary = Player.MEALS[id]
		var active: bool = player.state.meal.id == id and player.state.meal.left > 0
		choices.append(["%s%s\n%s" % [OdLocale.text(meal.name), "  ✓" if active else "", OdLocale.text(meal.text)], on_eat.bind(id), active])
	choices.append(["Đóng", func() -> void: pass])
	var box: Control = app.popup("Bát cơm", parts, choices)
	var buttons := box.find_children("*", "Button", true, false)
	for i: int in Player.MEALS.size():
		var id: String = Player.MEALS.keys()[i]
		var node: Button = buttons[i]
		node.name = "Meal_" + id
		node.alignment = HORIZONTAL_ALIGNMENT_LEFT
		node.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.custom_minimum_size.y = 52
		node.add_theme_font_size_override("font_size", 14)
		node.add_theme_constant_override("h_separation", 10)
		UiTheme.decorate(node, "meal_" + id, 46)
		node.accessibility_name = node.text.replace("\n", ". ")
		node.tooltip_text = node.accessibility_name
	var close: Button = buttons.back()
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.custom_minimum_size = Vector2(52, 52)
	UiTheme.icon_only(close, "close", "Đóng", 22)
