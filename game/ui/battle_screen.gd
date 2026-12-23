extends VBoxContainer
## Xếp đội, xem đánh, kết quả. Tốc độ chỉ đổi số nhịp tiêu thụ mỗi giây thật.

signal left
signal formation_changed(formation: Array[int])
signal speed_changed(speed: int)
signal fight_finished(result: Dictionary)

const UiTheme := preload("res://ui/ui_theme.gd")
const Board := preload("res://ui/board.gd")
const ResultPanel := preload("res://ui/result_panel.gd")
const SPEEDS: Array[int] = [1, 2, 4]
## Sau khi khựng, không tua bù quá mức này.
const MAX_FRAME_SECONDS := 0.25
const MAX_STEPS_PER_FRAME := 4
const END_DELAY_MS := 800.0

enum Mode { SETUP, FIGHT, ENDING, RESULT }

var mode: Mode = Mode.SETUP
var stage: Dictionary
var squad: Array[Dictionary]
var formation: Array[int]
var speed: int = 1
var paused: bool = false
var sim: BattleSim
var result_panel: ResultPanel

var board: Board
var back_button: Button
var start_button: Button
var reset_button: Button
var pause_button: Button
var speed_buttons: Dictionary = {}
var confirm: Control

var _selected: int = -1
var _accumulator: float = 0.0
var _end_left: float = 0.0
var _count_label: Label
var _hold_box: VBoxContainer
var _clock_label: Label
var _ally_label: Label
var _foe_label: Label
var _text_label: Label
var _setup_bar: HBoxContainer
var _fight_bar: HBoxContainer
var _overlay_host: Control


func build(source_stage: Dictionary, source_formation: Array[int], source_speed: int, overlay_host: Control) -> void:
	stage = source_stage
	squad = StageCatalog.demo_squad()
	formation = source_formation.duplicate()
	if not BattleSim.is_legal_formation(formation):
		formation = BattleSim.STANDARD.duplicate()
	speed = source_speed
	_overlay_host = overlay_host
	add_theme_constant_override("separation", 6)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	add_child(head)
	back_button = UiTheme.button("Lùi", func() -> void: go_back(), Vector2(62, 50))
	head.add_child(back_button)
	var title := UiTheme.label(String(stage.name), 18, UiTheme.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	_count_label = UiTheme.label("", 14, UiTheme.MUTED, true)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_count_label)

	_hold_box = VBoxContainer.new()
	_hold_box.visible = stage.goal == "hold"
	_hold_box.add_theme_constant_override("separation", 0)
	add_child(_hold_box)
	_clock_label = UiTheme.label("", 13, UiTheme.GOLD, true)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hold_box.add_child(_clock_label)
	var clocks := HBoxContainer.new()
	_hold_box.add_child(clocks)
	_ally_label = UiTheme.label("", 15, UiTheme.ALLY, true)
	_foe_label = UiTheme.label("", 15, UiTheme.FOE, true)
	_foe_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for line: Label in [_ally_label, _foe_label]:
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clocks.add_child(line)

	board = Board.new()
	board.cell_tapped.connect(tap_cell)
	add_child(board)

	_text_label = UiTheme.label("", 14)
	_text_label.custom_minimum_size = Vector2(0, 40)
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.max_lines_visible = 2
	_text_label.clip_text = true
	add_child(_text_label)

	_setup_bar = _bar()
	reset_button = UiTheme.button("Xếp lại", func() -> void: reset_formation(), Vector2(110, 54))
	_setup_bar.add_child(reset_button)
	start_button = UiTheme.button("Bắt đầu", func() -> void: start(), Vector2(0, 54))
	start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.set_gold(start_button, true)
	_setup_bar.add_child(start_button)

	_fight_bar = _bar()
	for value: int in SPEEDS:
		var node := UiTheme.button("×%d" % value, set_speed.bind(value), Vector2(64, 54))
		speed_buttons[value] = node
		_fight_bar.add_child(node)
	pause_button = UiTheme.button("Tạm dừng", func() -> void: set_paused(not paused), Vector2(0, 54))
	pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fight_bar.add_child(pause_button)

	enter_setup()


func _bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	add_child(bar)
	return bar


func enter_setup() -> void:
	_close_overlays()
	mode = Mode.SETUP
	paused = false
	_selected = -1
	_setup_bar.visible = true
	_fight_bar.visible = false
	_refresh_setup()


func _refresh_setup() -> void:
	sim = BattleSim.create(stage, formation, squad)
	board.selected_id = _selected
	board.show_sim(sim, false)
	_update_status()
	if _selected >= 0:
		var unit := sim.units[_selected]
		_text_label.text = "%s · %s. Chạm ô viền vàng để đổi chỗ." % [unit.name, "Cận chiến" if unit.range == 1 else "Tầm xa"]
	elif stage.goal == "hold":
		_text_label.text = "Giữ 2/3 cọc đủ 20 giây để thắng, tối đa 90 giây. Chạm cún để đổi chỗ."
	else:
		_text_label.text = "Chạm một cún, rồi chạm ô khác để đổi chỗ."


## Chỉ khi xếp đội: chọn cún rồi chọn ô đích để dời hoặc đổi chỗ.
func tap_cell(cell: int) -> void:
	if mode != Mode.SETUP:
		return
	var here := formation.find(cell)
	if _selected < 0:
		_selected = here
	elif here == _selected:
		_selected = -1
	else:
		var from := formation[_selected]
		formation[_selected] = cell
		if here >= 0:
			formation[here] = from
		_selected = -1
		formation_changed.emit(formation)
	_refresh_setup()


func reset_formation() -> void:
	formation = BattleSim.STANDARD.duplicate()
	_selected = -1
	formation_changed.emit(formation)
	_refresh_setup()


func start() -> void:
	_close_overlays()
	sim = BattleSim.create(stage, formation, squad)
	if sim == null:
		_text_label.text = "Không bắt đầu được trận này."
		return
	mode = Mode.FIGHT
	_selected = -1
	_accumulator = 0.0
	set_paused(false)
	set_speed(speed)
	_setup_bar.visible = false
	_fight_bar.visible = true
	board.selected_id = -1
	board.show_sim(sim, true)
	_text_label.text = "Cún tự đánh khi thanh vàng đầy."
	_update_status()


func set_speed(value: int) -> void:
	speed = value
	for key: int in speed_buttons:
		UiTheme.set_gold(speed_buttons[key], key == value)
	speed_changed.emit(value)


func set_paused(value: bool) -> void:
	paused = value
	pause_button.text = "Tiếp tục" if paused else "Tạm dừng"


func _process(delta: float) -> void:
	if sim == null or confirm != null:
		return
	var real := minf(delta, MAX_FRAME_SECONDS)
	if mode == Mode.SETUP:
		board.advance(real * 1000.0, 1)
		return
	if paused or mode == Mode.RESULT:
		return
	board.advance(real * 1000.0, speed)
	if mode == Mode.ENDING:
		_end_left -= real * 1000.0
		if _end_left <= 0.0:
			_show_result()
		return
	_accumulator += real * 1000.0 * speed
	var steps := 0
	while _accumulator >= BattleSim.TICK_MS and steps < MAX_STEPS_PER_FRAME and sim.outcome.is_empty():
		_accumulator -= BattleSim.TICK_MS
		steps += 1
		var seen := sim.events.size()
		sim.step()
		board.apply_events(seen, speed)
		board.sync_units(speed)
		if sim.events.size() > seen:
			_text_label.text = String(sim.events.back().text)
	if steps == MAX_STEPS_PER_FRAME:
		_accumulator = minf(_accumulator, BattleSim.TICK_MS)
	if steps > 0:
		_update_status()
	if not sim.outcome.is_empty():
		mode = Mode.ENDING
		_end_left = END_DELAY_MS
		# Ghi ngay khi trận xong, trước cả khi bảng kết quả hiện.
		fight_finished.emit(sim.result())


func _alive(foe: bool) -> int:
	var count := 0
	for unit: BattleUnit in sim.units:
		if unit.is_foe == foe and unit.hp > 0:
			count += 1
	return count


func _update_status() -> void:
	_count_label.text = "Cún %d · Quái %d" % [_alive(false), _alive(true)]
	if stage.goal == "hold":
		_clock_label.text = "Trận %s / 90 giây · giữ 2/3 cọc" % UiTheme.seconds(sim.tick * BattleSim.TICK_MS)
		_ally_label.text = "● Đàn %s / 20s" % UiTheme.seconds(sim.hold_ms[0])
		_foe_label.text = "Quái %s / 20s ▼" % UiTheme.seconds(sim.hold_ms[1])


func _show_result() -> void:
	mode = Mode.RESULT
	result_panel = ResultPanel.new()
	result_panel.build(sim.result(), String(stage.name), _alive(false), _alive(true))
	result_panel.replay_pressed.connect(start)
	result_panel.formation_pressed.connect(enter_setup)
	result_panel.list_pressed.connect(func() -> void: left.emit())
	_overlay_host.add_child(result_panel)


## Nút lùi Android hoặc nút trên đầu màn: lùi đúng một bước.
func go_back() -> void:
	if confirm != null:
		_close_confirm()
	elif mode == Mode.FIGHT:
		_ask_leave()
	elif mode == Mode.ENDING:
		_show_result()
	else:
		left.emit()


func _ask_leave() -> void:
	confirm = Control.new()
	confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.08, 0.06, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm.add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(260, 0)
	column.add_theme_constant_override("separation", 10)
	center.add_child(column)
	var ask := UiTheme.label("Rời trận đang đánh?", 20, UiTheme.INK, true)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(ask)
	column.add_child(UiTheme.button("Ở lại", _close_confirm))
	column.add_child(UiTheme.button("Rời trận", func() -> void: enter_setup()))
	_overlay_host.add_child(confirm)


func _close_confirm() -> void:
	if confirm != null:
		confirm.queue_free()
		confirm = null


func _close_overlays() -> void:
	_close_confirm()
	if result_panel != null:
		result_panel.queue_free()
		result_panel = null


func _exit_tree() -> void:
	_close_overlays()
