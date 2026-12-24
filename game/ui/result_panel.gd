extends Control
## Kết quả phủ lên bàn đã đứng yên: thắng thua, vì sao, ai làm được gì.

signal replay_pressed
signal formation_pressed
signal list_pressed
signal hint_pressed

const UiTheme := preload("res://ui/ui_theme.gd")
const Report := preload("res://ui/battle_fx/report.gd")
const TITLES := {"won": "THẮNG", "lost": "THUA"}

var shown: Dictionary = {}
var title_label: Label
var seconds_label: Label
var reason_label: Label
var rows: Array[Label] = []
var replay_button: Button
var formation_button: Button
var list_button: Button
## Gợi ý đã được thử, do màn gốc đưa vào sau khi thua.
var hint_label: Label
var hint_button: Button

var _column: VBoxContainer


func build(sim: DogBattle, stage_name: String, squad: Array[Dictionary], start_cells: Array[int]) -> void:
	shown = sim.result()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.08, 0.06, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := UiTheme.box(UiTheme.PANEL, UiTheme.GOLD, 3)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(336, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	_column = column
	title_label = UiTheme.label(TITLES.get(shown.outcome, ""), 34, UiTheme.GOLD, true)
	seconds_label = UiTheme.label(OdLocale.text("%s · %s giây", [stage_name,
			UiTheme.seconds(int(shown.ticks) * DogBattle.TICK_MS)]), 14, UiTheme.MUTED)
	reason_label = UiTheme.label(Report.reason_text(sim, start_cells), 14)
	for line: Label in [title_label, seconds_label, reason_label]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(300, 0)
		column.add_child(line)
	for i: int in shown.stats.size():
		var stat: Dictionary = shown.stats[i]
		var unit := sim.units[int(stat.unit)]
		var who := UiTheme.label(unit.name + (OdLocale.text(" (gục)") if unit.hp <= 0 else ""), 13, UiTheme.GOLD, true)
		# Tên do chủ đàn đặt có thể dài 12 ký tự, cộng nhãn "gục".
		# Giữ đúng tên, xuống dòng trong cột; không làm cả hộp kết quả rộng hơn màn.
		who.custom_minimum_size = Vector2(104, 0)
		who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var what := UiTheme.label(Report.contribution(stat, String(squad[i].set4)), 12)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.custom_minimum_size = Vector2(190, 0)
		var row := HBoxContainer.new()
		row.add_child(who)
		row.add_child(what)
		column.add_child(row)
		rows.append(what)
	replay_button = UiTheme.button("Đánh lại", func() -> void: replay_pressed.emit(), Vector2(64, 50))
	UiTheme.set_gold(replay_button, true)
	formation_button = UiTheme.button("Đổi đội hình", func() -> void: formation_pressed.emit(), Vector2(64, 50))
	list_button = UiTheme.button("Về", func() -> void: list_pressed.emit(), Vector2(64, 50))
	column.add_child(replay_button)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 8)
	for node: Button in [formation_button, list_button]:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(node)
	column.add_child(pair)


## Dòng gợi ý và nút làm theo, nằm ngay trên "Đánh lại".
func show_hint(text: String, action: String) -> void:
	# Đã có lời khuyên được thử thì chỉ hiện nó.
	reason_label.visible = false
	hint_label = UiTheme.label(text + ".", 14, UiTheme.HP, true)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.custom_minimum_size = Vector2(300, 0)
	hint_button = UiTheme.button(action, func() -> void: hint_pressed.emit(), Vector2(64, 50))
	_column.add_child(hint_label)
	_column.add_child(hint_button)
	_column.move_child(hint_label, replay_button.get_index())
	_column.move_child(hint_button, replay_button.get_index())
