extends Control
## Kết quả phủ lên bàn đã đứng yên.

signal replay_pressed
signal formation_pressed
signal list_pressed

const UiTheme := preload("res://ui/ui_theme.gd")
const TITLES := {"won": "THẮNG", "lost": "THUA", "draw": "HÒA"}

var shown: Dictionary = {}
var title_label: Label
var seconds_label: Label
var reason_label: Label
var replay_button: Button
var formation_button: Button
var list_button: Button


func build(result: Dictionary, stage_name: String, dogs_left: int, foes_left: int) -> void:
	shown = result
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
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(300, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	title_label = UiTheme.label(TITLES.get(result.outcome, ""), 40, UiTheme.GOLD, true)
	var seconds := UiTheme.seconds(int(round(float(result.detail.seconds) * 1000.0)))
	seconds_label = UiTheme.label("%s · %s giây" % [stage_name, seconds], 15, UiTheme.MUTED)
	reason_label = UiTheme.label(reason_text(result, dogs_left, foes_left), 16)
	for line: Label in [title_label, seconds_label, reason_label]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(line)
	replay_button = UiTheme.button("Đánh lại", func() -> void: replay_pressed.emit())
	UiTheme.set_gold(replay_button, true)
	formation_button = UiTheme.button("Đổi đội hình", func() -> void: formation_pressed.emit())
	list_button = UiTheme.button("Về danh sách màn", func() -> void: list_pressed.emit())
	for node: Button in [replay_button, formation_button, list_button]:
		column.add_child(node)


static func reason_text(result: Dictionary, dogs_left: int, foes_left: int) -> String:
	var outcome := String(result.outcome)
	var objective: Dictionary = result.detail.objective
	match String(result.reason):
		"elimination":
			if outcome == "won":
				return "Đàn đã đuổi hết quái. Còn %d cún." % dogs_left
			return "Cả đàn bị đẩy lùi. Còn %d quái." % foes_left
		"hold-target":
			if outcome == "draw":
				return "Hai bên cùng giữ cọc đủ 20 giây."
			return ("Đàn giữ cọc đủ 20 giây trước." if outcome == "won" else "Quái giữ cọc đủ 20 giây trước.")
		"hold-timeout":
			return "Hết 90 giây. Đàn giữ %s giây, quái %s giây." % [
					UiTheme.seconds(int(objective.allyMs)), UiTheme.seconds(int(objective.foeMs))]
	return "Trận kéo dài quá mức, tính hòa."
