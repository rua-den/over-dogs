extends VBoxContainer
## Danh sách màn: tên, mục tiêu, dấu đã qua.

signal stage_chosen(stage_id: String)
signal bench_chosen

const UiTheme := preload("res://ui/ui_theme.gd")
const GOALS := {"eliminate": "Đuổi hết quái", "hold": "Giữ 2/3 cọc đủ 20 giây"}

var stage_buttons: Dictionary = {}
var bench_button: Button


func build(cleared: Array, notice: String, bench: bool = false) -> void:
	add_theme_constant_override("separation", 8)
	add_child(UiTheme.label("OverDogs", 28, UiTheme.GOLD, true))
	add_child(UiTheme.label("Chọn màn, xếp năm cún, xem đàn tự đánh.", 14, UiTheme.MUTED))
	if not notice.is_empty():
		var warn := UiTheme.label(notice, 13, UiTheme.HP_LOW)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(warn)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for stage: Dictionary in StageCatalog.all():
		var id := String(stage.id)
		list.add_child(_row(stage, id in cleared))
	if bench:
		bench_button = UiTheme.button("Đo máy (bản debug)", func() -> void: bench_chosen.emit())
		bench_button.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(bench_button)


func _row(stage: Dictionary, done: bool) -> Button:
	var id := String(stage.id)
	var node := UiTheme.button("", func() -> void: stage_chosen.emit(id), Vector2(0, 66))
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	var title := UiTheme.label(String(stage.name), 17, UiTheme.INK, true)
	var goal := UiTheme.label(GOALS.get(stage.goal, String(stage.goal)), 13, UiTheme.MUTED)
	for line: Label in [title, goal]:
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.clip_text = true
		texts.add_child(line)
	node.add_child(texts)
	if done:
		var mark := UiTheme.label("● Đã qua", 13, UiTheme.GOLD, true)
		mark.name = "Done"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
		mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		node.add_child(mark)
	stage_buttons[id] = node
	return node
