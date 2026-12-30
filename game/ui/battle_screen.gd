extends VBoxContainer
## Xếp đội, xem đánh, kết quả trên DogBattle. Tốc độ và nhịp dừng cho chiêu chỉ đổi
## cách xem, không đổi kết quả.

signal left
signal result_home
signal expedition_continue
signal choose_team
signal next_stage
signal formation_changed(formation: Array[int])
signal speed_changed(speed: int)
signal fight_finished(result: Dictionary)
signal fight_started

const UiTheme := preload("res://ui/ui_theme.gd")
const Lamps := preload("res://ui/paired_lamps.gd")
const Supply := preload("res://ui/supply_display.gd")
const Gate := preload("res://ui/gate_display.gd")
const Relay := preload("res://ui/relay_display.gd")
const Board := preload("res://ui/board.gd")
const ResultPanel := preload("res://ui/result_panel.gd")
const Director := preload("res://ui/battle_fx/director.gd")
const TacticalCue := preload("res://ui/battle_fx/tactical_cue.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const Texts := preload("res://ui/battle_fx/texts.gd")
const SpriteDb := preload("res://ui/sprite_db.gd")
const BattleMusic := preload("res://ui/battle_fx/music.gd")
const DEFAULT_CELLS: Array[int] = [22, 16, 18, 25, 29]
const SPEEDS: Array[int] = [1, 2, 4]
## Sau khi khựng, không tua bù quá mức này.
const MAX_FRAME_SECONDS := 0.25
const MAX_STEPS_PER_FRAME := 4
## Đủ để xem đàn ăn mừng hoặc đi về; chạm bàn để qua luôn.
const END_DELAY_MS := {1: 1700.0, 2: 1300.0, 4: 1000.0}
## Màn có trùm thì màn chào dài hơn để trùm ra sân.
const BOSS_INTRO_MS := 1300.0
## Màn chào đầu trận: cún vểnh tai, quái nhảy. Chạm bàn để bỏ qua.
const INTRO_MS := 600.0

enum Mode { SETUP, FIGHT, ENDING, RESULT }

var mode: Mode = Mode.SETUP
var stage: Dictionary
var squad: Array[Dictionary]
var foe_pm: int = 1000
var stage_name: String = ""
var formation: Array[int]
var speed: int = 1
var paused: bool = false
var sim: DogBattle
var sfx: Sfx
var result_panel: ResultPanel
var result_route := "campaign"
## Label only from a saved actual first-clear receipt; zero authority to grant loot.
var result_receipt_label := ""
var result_next := false
## Only Main marks the actual first consecutive campaign loss, presentation only.
var result_first_loss := false
var result_expedition_status := ""
var result_expedition_can_continue := false

var board: Board
var back_button: Button
var start_button: Button
var team_button: Button
var reset_button: Button
var pause_button: Button
var speed_button: Button
var confirm: Control

var _selected: int = -1
var _supply_teach := false
var _supply_icons: Control
var _supply_display_tick := 0
var _supply_notice_left := 0.0
var _supply_notice_text := ""
var _gate_icons: Control
var _gate_notice_left := 0.0
var _gate_notice_text := ""
var relay_roster_builder: Callable
var _reserve: Array[Dictionary] = []
var _reserve_index := -1
var _reserve_bar: HBoxContainer
var _bench_action: Button
var _relay_source: Array[Dictionary] = []
## The first campaign fight and opt-in practice require actual inspection and placement.
var coach_skip: Button
var _practice := false
var coach_step: int = -1
var _coach_moved := false
var _accumulator: float = 0.0
## Sự kiện đã tính nhưng chưa phát, và thời gian còn dừng cho chiêu đang xem.
var _queue: Array[Dictionary] = []
var _hold_left: float = 0.0
var _intro_left: float = 0.0
## Đếm tới lúc đòn mạnh chạm, rồi khựng.
var _stop_in: float = -1.0
var _freeze_left: float = 0.0
var _loading: Array[String] = []
var _requested: bool = false
var _frames_waited: int = 0
var _seen_events: int = 0
var _start_cells: Array[int] = []
var _start_squad: Array[Dictionary] = []
var _end_left: float = 0.0
var _count_label: Label
var _loan_count: Label
var _loan_row: HBoxContainer
var _hold_box: VBoxContainer
var _lamp_bar: ProgressBar
var _lamp_prev := 0
var _lamp_reset_until := -1
var _lamp_reset_text := ""
var _clock_label: Label
var _ally_label: Label
var _foe_label: Label
var _text_label: Label
var _learning_row: HBoxContainer
var _setup_bar: HBoxContainer
var _fight_bar: HBoxContainer
var _overlay_host: Control


func build(source_stage: Dictionary, source_formation: Array[int], source_squad: Array[Dictionary],
		source_foe_pm: int, source_speed: int, overlay_host: Control, source_supply_teach: bool = false) -> void:
	stage = source_stage
	_supply_teach = _is_supply() and int(stage.get("id",0))==87 and source_supply_teach
	squad = source_squad.duplicate(true)
	_relay_source = squad.duplicate(true)
	foe_pm = source_foe_pm
	stage_name = OdLocale.encounter_title(stage, str(stage.get("name", GameData.stage(int(stage.id) if stage.id is int else 0).get("name", "Trận"))))
	formation = source_formation.slice(0, squad.size())
	var c13_title: bool = stage.get("id") is int and int(stage.id) in range(79,83) and String(stage.get("mode","")).is_empty()
	if c13_title:
		stage_name = Relay.stage_title(int(stage.id), stage_name)
	formation = initial_layout(stage, formation, squad, foe_pm)
	speed = source_speed if source_speed in SPEEDS else 1
	_overlay_host = overlay_host
	_preload_art()
	sfx = Sfx.new()
	add_child(sfx, false, Node.INTERNAL_MODE_BACK)
	add_theme_constant_override("separation", 6)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	add_child(head)
	back_button = UiTheme.button("Lùi", func() -> void: go_back(), Vector2(56, 52))
	UiTheme.icon_only(back_button, "back", "Lùi")
	head.add_child(back_button)
	var title := UiTheme.label(stage_name, 18, UiTheme.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if stage.get("mode") == "expedition" or c13_title or Lamps.is_garden(stage) or _is_supply() or _is_gate():
		# Keep the whole authored postal-stage title even with the live
		# counts alongside it on compact phones; max two natural lines.
		title.name = "ExpeditionWaveHeading" if stage.get("mode") == "expedition" else "RestorationStageHeading"
		title.add_theme_font_size_override("font_size",16)
		title.clip_text = false
		title.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.tooltip_text = stage_name
	head.add_child(title)
	_count_label = UiTheme.label("", 14, UiTheme.MUTED, true)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var top_counts := VBoxContainer.new()
	top_counts.alignment = BoxContainer.ALIGNMENT_CENTER
	top_counts.add_theme_constant_override("separation", 0)
	head.add_child(top_counts)
	top_counts.add_child(_count_label)
	_loan_row = HBoxContainer.new()
	_loan_row.alignment = BoxContainer.ALIGNMENT_END
	_loan_row.add_theme_constant_override("separation", 4)
	top_counts.add_child(_loan_row)
	var loan_icon := TextureRect.new()
	loan_icon.texture = UiTheme.icon("loan")
	loan_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loan_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	loan_icon.custom_minimum_size = Vector2(16, 16)
	loan_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loan_row.add_child(loan_icon)
	_loan_count = UiTheme.label("", 13, UiTheme.PRIMARY, true)
	_loan_count.name = "LiveLoanCount"
	_loan_row.add_child(_loan_count)
	_loan_row.hide()

	_hold_box = VBoxContainer.new()
	_hold_box.visible = stage.goal == "hold" or _tower_deadline() or _is_relay() or _is_paired() or _is_supply() or _is_gate()
	_hold_box.add_theme_constant_override("separation", 0)
	add_child(_hold_box)
	_clock_label = UiTheme.label("", 13, UiTheme.GOLD, true)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _is_relay():
		var relay_head := HBoxContainer.new()
		relay_head.alignment = BoxContainer.ALIGNMENT_CENTER
		var mail := TextureRect.new()
		mail.texture = Relay.BAG
		mail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mail.custom_minimum_size = Vector2(22,22)
		mail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		relay_head.add_child(mail)
		relay_head.add_child(_clock_label)
		_hold_box.add_child(relay_head)
	elif _is_paired():
		var pair_head := HBoxContainer.new()
		pair_head.alignment = BoxContainer.ALIGNMENT_CENTER
		pair_head.add_theme_constant_override("separation",7)
		pair_head.add_child(Lamps.badge())
		pair_head.add_child(_clock_label)
		_lamp_bar = ProgressBar.new()
		_lamp_bar.name = "LampCharge"
		_lamp_bar.custom_minimum_size = Vector2(70,8)
		_lamp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_lamp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lamp_bar.show_percentage = false
		_lamp_bar.max_value = int(stage.paired_need_ticks)
		for key: String in ["background","fill"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color("#3c5053") if key=="background" else UiTheme.GOLD
			box.set_corner_radius_all(4)
			_lamp_bar.add_theme_stylebox_override(key,box)
		pair_head.add_child(_lamp_bar)
		_hold_box.add_child(pair_head)
	elif _is_gate():
		var gate_head:=HBoxContainer.new()
		gate_head.alignment=BoxContainer.ALIGNMENT_CENTER
		gate_head.add_theme_constant_override("separation",5)
		_gate_icons=Control.new()
		_gate_icons.name="GateIcons"
		_gate_icons.custom_minimum_size=Vector2(42,22)
		_gate_icons.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_gate_icons.draw.connect(func() -> void:
			if board!=null: board.gate_view.draw_header(_gate_icons))
		gate_head.add_child(_gate_icons)
		gate_head.add_child(_clock_label)
		_hold_box.add_child(gate_head)
	elif _is_supply():
		var supply_head := HBoxContainer.new()
		supply_head.alignment = BoxContainer.ALIGNMENT_CENTER
		supply_head.add_theme_constant_override("separation",5)
		_supply_icons = Control.new()
		_supply_icons.name = "SupplyIcons"
		_supply_icons.custom_minimum_size = Vector2(51,22)
		_supply_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_supply_icons.draw.connect(func() -> void:
			if board != null: board.supply_view.draw_header(_supply_icons))
		supply_head.add_child(_supply_icons)
		supply_head.add_child(_clock_label)
		_hold_box.add_child(supply_head)
	else:
		_hold_box.add_child(_clock_label)
	var clocks := HBoxContainer.new()
	_hold_box.add_child(clocks)
	_ally_label = UiTheme.label("", 15, UiTheme.ALLY, true)
	_foe_label = UiTheme.label("", 15, UiTheme.FOE, true)
	_foe_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clocks.visible = stage.goal == "hold"
	for line: Label in [_ally_label, _foe_label]:
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clocks.add_child(line)

	board = Board.new()
	board.cell_tapped.connect(tap_cell)
	board.cell_dropped.connect(_drop_cell)
	board.skipped.connect(skip_intro)
	add_child(board)
	# Selection details are a sibling, never an overlay on enemy or ally cells.
	board.mount_card(self)

	_text_label = UiTheme.label("", 14)
	_text_label.custom_minimum_size = Vector2(0, 40)
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text_label)
	_learning_row = HBoxContainer.new()
	_learning_row.hide()
	add_child(_learning_row)

	if _is_relay():
		_reserve_bar = _bar()
		_reserve_bar.name = "RelayReserveTray"
	_setup_bar = _bar()
	team_button = UiTheme.button("Đội", choose_team.emit, Vector2(54, 54))
	UiTheme.icon_only(team_button, "team", "Đội")
	team_button.visible = stage.get("mode", "") not in ["tower", "weekly", "expedition"]
	_setup_bar.add_child(team_button)
	reset_button = UiTheme.button("Xếp lại", reset_formation, Vector2(54, 54))
	UiTheme.icon_only(reset_button, "reset", "Xếp lại")
	_setup_bar.add_child(reset_button)
	if _is_relay():
		_bench_action = UiTheme.button("", _bench_selected, Vector2(52, 52))
		_bench_action.name = "RelayBenchSelected"
		UiTheme.icon_only(_bench_action,"remove", Relay.tr2("Cho cún nghỉ trận này", "Bench for this delivery"))
		_setup_bar.add_child(_bench_action)
	start_button = UiTheme.button("Bắt đầu", func() -> void: start(), Vector2(0, 54))
	UiTheme.decorate(start_button, "sword")
	start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.set_gold(start_button, true)
	_setup_bar.add_child(start_button)

	_fight_bar = _bar()
	_fight_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	speed_button = UiTheme.button("", _cycle_speed, Vector2(78, 54))
	speed_button.name = "CycleBattleSpeed"
	speed_button.focus_mode = Control.FOCUS_ALL
	speed_button.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.ALLY, 2))
	_fight_bar.add_child(speed_button)
	_refresh_speed_label()
	pause_button = UiTheme.button("Tạm dừng", func() -> void: set_paused(not paused), Vector2(0, 54))
	UiTheme.icon_only(pause_button, "pause", "Tạm dừng")
	pause_button.custom_minimum_size = Vector2(64, 54)
	pause_button.focus_mode = Control.FOCUS_ALL
	pause_button.add_theme_stylebox_override("focus", UiTheme.box(Color.TRANSPARENT, UiTheme.ALLY, 2))
	_fight_bar.add_child(pause_button)

	enter_setup()


## Ghi lại các tệp hình cần nạp. Chưa nạp ngay: để khung đầu (bàn, thanh, nút) vẽ xong đã,
## vì luồng nạp chạy cùng lúc dựng màn làm khung đầu chậm hẳn.
func _units_to_load() -> Array:
	var all: Array = squad + stage.foes
	if stage.has("summon"): all.append(stage.summon.template)
	if stage.has("split_rule"): all.append(stage.split_rule.template)
	return all


func _preload_art() -> void:
	for unit: Dictionary in _units_to_load():
		for path: String in SpriteDb.files(String(unit.art)):
			if not path in _loading:
				_loading.append(path)


func is_loading() -> bool:
	return not _loading.is_empty()


## Chờ nốt phần còn lại (nếu có) rồi gắn hình cho quân trên bàn.
func finish_loading() -> void:
	# Giữ tham chiếu đến khi SpriteDb cất vào bộ đệm của nó.
	var held: Array[Resource] = []
	for path: String in _loading:
		held.append(ResourceLoader.load_threaded_get(path) if _requested else load(path))
	_loading.clear()
	for unit: Dictionary in _units_to_load():
		SpriteDb.get_art(String(unit.art))
	for token: Board.UnitToken in board.tokens:
		token.art = SpriteDb.get_art(token.unit.art)
		token.queue_redraw()
	if mode == Mode.SETUP and _selected < 0 and not board.card.visible:
		_sync_learning_cue()


func _poll_loading() -> void:
	if not _requested:
		# Lần gọi đầu còn trước khung vẽ đầu tiên.
		_frames_waited += 1
		if _frames_waited < 2:
			return
		for path: String in _loading:
			ResourceLoader.load_threaded_request(path)
		_requested = true
		return
	for path: String in _loading:
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	finish_loading()


func _bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	add_child(bar)
	return bar


func enter_setup() -> void:
	_close_overlays()
	if coach_step < 0:
		start_button.disabled = false
		reset_button.show()
		team_button.visible = not _practice and stage.get("mode", "") not in ["tower", "weekly", "expedition"]
	mode = Mode.SETUP
	# Compact spacing keeps the full grid and skill dock readable on short phones.
	add_theme_constant_override("separation", 4)
	paused = false
	_selected = -1
	_setup_bar.visible = true
	_fight_bar.visible = false
	_refresh_setup()


## Used for an actual first attempt or a campaign-independent practice replay.
func enable_first_fight_coach(practice: bool = false) -> void:
	_practice = practice
	coach_skip = UiTheme.button("Bỏ hướng dẫn", _skip_coach, Vector2(0, 52))
	coach_skip.add_theme_font_size_override("font_size", 13)
	_setup_bar.add_child(coach_skip)
	_setup_bar.move_child(coach_skip, start_button.get_index())
	coach_step = 0
	_coach_moved = false
	_refresh_coach()


func _skip_coach() -> void:
	# A deliberate skip only unlocks the start button. It never starts the simulation.
	if mode != Mode.SETUP or coach_step < 0:
		return
	coach_step = 2
	_selected = -1
	_refresh_setup()


## Rows increase away from opponents. Favor the nearest same-column move toward
## a front line for melee/tanks or toward the rear for ranged/support.
static func _coach_row(cell: int) -> int:
	return floori(float(cell) / Board.COLS)


func _coach_target(index: int) -> int:
	if index < 0 or index >= formation.size():
		return -1
	var from := formation[index]
	var role := String(squad[index].get("role", ""))
	var preference := -1 if role in ["do", "can"] else (1 if role in ["sua", "ho"] else 0)
	var chosen := -1
	var best := INF
	var blocked: Array = stage.get("blocked_cells", [])
	# Prefer free tiles; if none are available, a legal swap still completes the lesson.
	for allow_swap: bool in [false, true]:
		for cell: int in range(15, Board.COLS * Board.ROWS):
			if cell == from or cell in blocked or formation.has(cell) != allow_swap:
				continue
			var dy := _coach_row(cell) - _coach_row(from)
			var dx := absi(cell % Board.COLS - from % Board.COLS)
			var rank := 0 if (preference == 0 or dy * preference > 0) else (1 if dy == 0 else 2)
			var score := float(rank * 100 + (absi(dy) + dx) * 10 + dx)
			if score < best:
				best = score
				chosen = cell
		if chosen >= 0:
			return chosen
	return -1


func _coach_move_text(index: int, target: int) -> String:
	if target < 0:
		return OdLocale.text("2/3 · Không còn ô hợp lệ. Bấm Bỏ hướng dẫn.")
	if formation.has(target):
		return OdLocale.text("2/3 · Chạm cún có mũi tên để đổi chỗ.")
	var previous_row := _coach_row(formation[index])
	var target_row := _coach_row(target)
	if target_row < previous_row:
		return OdLocale.text("2/3 · Chạm ô có mũi tên: đưa cún lên trước.")
	if target_row > previous_row:
		return OdLocale.text("2/3 · Chạm ô có mũi tên: đưa cún về sau.")
	return OdLocale.text("2/3 · Chạm ô có mũi tên: dời cún sang bên.")


func _refresh_coach() -> void:
	if coach_step < 0:
		return
	board.coach_cell = -1
	start_button.disabled = coach_step < 2
	UiTheme.set_gold(start_button, not start_button.disabled)
	if coach_skip != null:
		coach_skip.visible = coach_step < 2
	team_button.visible = false
	reset_button.visible = coach_step == 2
	_text_label.add_theme_color_override("font_color", UiTheme.GOLD)
	_text_label.add_theme_font_size_override("font_size", 16)
	match coach_step:
		0:
			_text_label.text = OdLocale.text("Đã xếp đội! Chạm cún để xem kỹ năng." if _coach_moved else "1/3 · Chạm cún dưới mũi tên để xem chiêu.")
			if not formation.is_empty():
				board.coach_cell = formation[0]
		1:
			_text_label.text = OdLocale.text("2/3 · Chạm ô có mũi tên để dời cún.")
			if _selected < 0 and not formation.is_empty():
				_text_label.text = OdLocale.text("2/3 · Chọn cún rồi chạm ô khác.")
				board.coach_cell = formation[0]
			elif _selected >= 0:
				# Suggest a legal, role-appropriate move instead of sending every pup to the rear.
				board.coach_cell = _coach_target(_selected)
				_text_label.text = _coach_move_text(_selected, board.coach_cell)
		2:
			_text_label.text = OdLocale.text("3/3 · Bạn xếp đội, cún tự đánh. Bấm Bắt đầu!")
	board.refresh_coach()


## True only where the default setup text shows the canonical Map tip.
## Special goals/terrain keep their existing dedicated explanation and the Map preview.
static func has_campaign_setup_tip(encounter: Dictionary) -> bool:
	if not encounter.get("id") is int or encounter.get("mode", "") != "" \
			or encounter.get("goal", "") != "eliminate" or int(encounter.get("range_penalty", 0)) > 0:
		return false
	for key: String in ["split_actor", "magnet_actor", "mirror_actor", "gust_pattern", "cable_poles", \
			"light_cells", "current_cells", "net_charge_actor", "blocked_cells", "hot_cells", "conceal_cells", "gate_routes"]:
		if encounter.has(key):
			return false
	return not String(GameData.stage(encounter.id).get("tip", "")).is_empty()


func _refresh_setup() -> void:
	BattleMusic.begin(self)
	if _is_gate():
		_gate_notice_left=0.0
		_gate_notice_text=""
		# This is a terminal non-payable setup sim. Start builds a fresh real sim.
		sim=DogBattle.setup_view(stage,formation,squad,foe_pm)
		var valid:=sim!=null and DogBattle.check(stage,formation,squad,foe_pm)==""
		start_button.disabled=not valid
		UiTheme.set_gold(start_button,valid)
		start_button.tooltip_text="" if valid else Gate.tr2("Đội hình không hợp lệ. Bấm xếp lại.","Invalid formation. Reset to arrange your dogs.")
		if sim==null:
			board.hide()
			_text_label.text=start_button.tooltip_text
			_text_label.accessibility_name=_text_label.text
			return
		board.show()
	elif _is_supply():
		_supply_display_tick = 0
		_supply_notice_left = 0.0
		_supply_notice_text = ""
		sim = DogBattle.create(stage, formation, squad, foe_pm)
		start_button.disabled = sim == null
		UiTheme.set_gold(start_button, not start_button.disabled)
		start_button.tooltip_text = "" if sim != null else Supply.tr2("Đội hình không hợp lệ. Bấm xếp lại hoặc Đội.", "Invalid formation. Reset or open Team.")
		if sim == null:
			board.hide()
			_text_label.text = start_button.tooltip_text
			_text_label.accessibility_name = _text_label.text
			return
		board.show()
		board.supply_suggestion = _supply_teach and _selected < 0 and not formation.has(19) and not 19 in stage.get("blocked_cells",[]) and 14 in stage.supply.raider_starts
	elif _is_relay() or _is_paired():
		sim = DogBattle.setup_view(stage, formation, squad, foe_pm)
		var valid := sim != null and (DogBattle.check(stage, formation, squad, foe_pm).is_empty() if _is_paired() else _relay_legal())
		start_button.disabled = not valid
		UiTheme.set_gold(start_button, valid)
		start_button.tooltip_text = "" if valid else Relay.tr2("Đặt một cún của bạn lên túi thư.", "Place one of your dogs on the mailbag.")
		if _is_paired() and not valid:
			start_button.tooltip_text = Lamps.placement_tip(sim,squad)
		if _is_relay(): _rebuild_reserve()
		if sim == null:
			board.hide()
			_text_label.text = Relay.tr2("Đội hình không hợp lệ. Bấm xếp lại.", "Invalid formation. Reset to arrange your dogs.")
			return
		board.show()
	else:
		sim = DogBattle.create(stage, formation, squad, foe_pm)
	board.selected_id = _selected
	board.range_id = _selected
	board.card.visible = false
	_text_label.tooltip_text = ""
	_text_label.accessibility_name = ""
	board.show_sim(sim, false, squad)
	_update_status()
	if _is_relay():
		if _reserve_index >= 0:
			_text_label.text = Relay.tr2("Chạm một ô trống bên mình để đưa cún vào.", "Tap an empty allied cell to put this dog back.")
		elif _selected >= 0:
			_show_unit_card(_selected)
			_text_label.text = Relay.tr2("Chạm ô để dời cún, hoặc bấm dấu trừ để cho nghỉ.", "Tap a cell to move, or minus to bench this dog.")
		elif start_button.disabled:
			_text_label.text = start_button.tooltip_text
		else:
			_text_label.text = Relay.tr2("Cún mang túi tự đi theo các đèn. Đừng để cún gục.", "The carrier follows the lamps. Keep it standing.")
	elif _is_paired():
		if _selected >= 0: _show_unit_card(_selected)
		_text_label.text = start_button.tooltip_text if start_button.disabled else (Lamps.tr2("Chạm một ô bên mình để đổi vị trí.", "Tap another allied tile to swap places.") if _selected >= 0 else OdLocale.text(GameData.stage(int(stage.id)).get("tip", "")))
		_text_label.accessibility_name = _text_label.text
	elif _is_gate():
		if _selected>=0:
			_show_unit_card(_selected)
			_text_label.text=Gate.tr2("Chạm ô dấu hoặc ô trống để dời cún.","Tap a plate or open tile to move.")
		else:
			_text_label.text=board.gate_view.teaching()
		_text_label.tooltip_text=(_text_label.tooltip_text+" "+Gate.detail()).strip_edges()
		_text_label.accessibility_name=_text_label.text+" "+_text_label.tooltip_text
	elif _is_supply():
		if _selected >= 0:
			_show_unit_card(_selected)
			_text_label.text = Supply.tr2("Chạm ô hợp lệ để dời cún; ô thùng luôn bị chặn.", "Tap an open allied tile; supply tiles stay blocked.")
		else:
			var tip := String(stage.get("tip",GameData.stage(int(stage.id)).get("tip","")))
			_text_label.text = Supply.teaching() if _supply_teach else (OdLocale.text(tip) if not tip.is_empty() else Supply.goal_text())
		_text_label.tooltip_text = Supply.adjacency()
		_text_label.accessibility_name = _text_label.text + " " + _text_label.tooltip_text
	elif _selected >= 0:
		_text_label.text = OdLocale.text("Ô trắng là tầm đánh. Chạm ô viền vàng để đổi chỗ.")
		_show_unit_card(_selected)
	elif stage.has("split_actor"):
		_text_label.text = OdLocale.text("Giáp gương: ngoặc che, ba chấm báo sườn. Nửa máu: bỏ giáp rồi tách ở ô hình thoi.") if LateTerrain.final_split(stage) else OdLocale.text("Bào tử: hình thoi đánh dấu ô sẽ tách; con mới chỉ xuất hiện nếu ô còn trống.")
		if stage.goal == "hold":
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
	elif stage.has("magnet_actor"):
		_text_label.text = OdLocale.text("Từ trường: vòng đánh dấu cọc neo; mũi tên báo vùng sẽ bị kéo trước một lượt.")
		if stage.has("conceal_cells"):
			_text_label.text += OdLocale.text(" Vùng che: chỉ kẻ địch ở ô kề mới nhắm được quân trong vùng.")
		if stage.goal == "hold":
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
	elif stage.has("mirror_actor"):
		_text_label.text = OdLocale.text("Giáp gương: ngoặc liền là sườn được che; ba chấm báo sườn kế tiếp.")
		if stage.goal == "hold":
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
	elif stage.has("gust_pattern"):
		_text_label.text = OdLocale.text("Gió: mũi tên báo hàng và hướng đẩy trước một lượt của quái.")
		if stage.goal == "hold":
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
	elif stage.has("cable_poles"):
		_text_label.text = OdLocale.text("Dây cáp: hai cột đánh dấu đoạn phóng điện. Dây không chạm hai mép bàn.")
	elif stage.has("light_cells"):
		_text_label.text = OdLocale.text("Đèn: Bướm Đèn ưu tiên đường ngắn qua ô sáng hoặc ô kề đèn.")
		if stage.goal == "hold":
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
	elif stage.has("current_cells"):
		_text_label.text = OdLocale.text("Ô mũi tên: cuối lượt trôi lên một ô nếu ô đến trống.")
		if stage.goal == "hold":
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
		elif stage.has("net_charge_actor"):
			_text_label.text += OdLocale.text(" Tách cột khi vây chữ V xuất hiện.")
	elif stage.has("blocked_cells"):
		_text_label.text = "Bao thóc chặn đường; đòn đánh xa vẫn tới mục tiêu. Giữ 2/3 cọc." if stage.goal == "hold" else "Bao thóc chặn đường và điểm đáp; không chặn đòn đánh xa."
	elif stage.has("hot_cells"):
		_text_label.text = "Giữ 2/3 cọc đủ 20 giây. Ô gạch cam đốt cả hai phe sau mỗi lượt." if stage.goal == "hold" else "Ô gạch cam: kết lượt trên đó mất 5% máu tối đa, trừ khiên trước."
	elif stage.has("conceal_cells"):
		_text_label.text = OdLocale.text("Bụi ngô gạch xanh: chỉ địch kề bên mới nhắm được quân trong bụi.")
		if stage.goal == "hold":
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
	elif int(stage.get("range_penalty", 0)) > 0:
		_text_label.text = OdLocale.text("Giếng tối: tầm đánh thường ngắn 1 ô (tối thiểu 1).")
		if stage.goal == "hold":
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
	elif stage.goal == "hold":
		_text_label.text = "Giữ 2/3 cọc đủ 20 giây để thắng, tối đa 90 giây. Chạm cún hoặc quái để xem."
	else:
		# A direct reward→setup route keeps the exact tactical clue formerly on Map.
		var tip := String(stage.get("tip", ""))
		if tip.is_empty() and stage.id is int and stage.get("mode", "") == "":
			tip = String(GameData.stage(stage.id).get("tip", ""))
		_text_label.text = OdLocale.text(tip) if not tip.is_empty() else OdLocale.text("Kéo để xếp đội · Chạm để xem chiêu")
		if stage.id is int and stage.id == 79: _text_label.text = Relay.tip(79, tip)

	# Luật của các mode riêng có trong dữ liệu, không đánh đổi hướng dẫn chiến dịch.
	if _selected < 0 and stage.get("mode", "") in ["tower", "weekly"]:
		_text_label.text = str(stage.get("tip", _text_label.text))
	_refresh_coach()
	_sync_learning_cue()


## Only a passive setup cue; no legal-cell/coach overlay is changed.
func _sync_learning_cue() -> void:
	if not is_instance_valid(_learning_row):
		return
	_learning_row.hide()
	if mode != Mode.SETUP or _practice or coach_step >= 0 or _selected >= 0 or board.card.visible \
			or not stage.get("id") is int or TacticalCue.describe(stage.id, stage).is_empty():
		return
	if stage.id == 8:
		# Existing hold clock already shows the goal and target duration. Retain exact authored tip.
		_text_label.text = OdLocale.text(GameData.stage(8).tip)
	var at := _learning_row.get_index()
	remove_child(_learning_row)
	_learning_row.queue_free()
	_learning_row = TacticalCue.make(stage.id, sim)
	add_child(_learning_row)
	move_child(_learning_row, at)


## Thẻ nhỏ: vai, tập tính một dòng. Cún thì thẻ ở trên, quái thì thẻ ở dưới.
func _show_unit_card(id: int) -> void:
	var unit := sim.units[id]
	var reach := OdLocale.text("tầm %d", unit.range)
	if mode == Mode.SETUP and coach_step < 0 and not _practice:
		var preview: Dictionary = sim.setup_basic_preview(id)
		if not preview.is_empty():
			board.set_setup_preview(preview)
			var target: int = preview.target
			var target_line := OdLocale.text("Đánh thường tại chỗ: chưa có đích.")
			var target_detail := target_line
			if target >= 0:
				var other: DogUnit = sim.units[target]
				var name := OdLocale.text(other.name) if other.is_foe else other.name
				target_line = OdLocale.text("Dấu đôi: đích đánh thường.")
				target_detail = OdLocale.text("Đánh thường tại chỗ: %s.", name)
			var meaning := OdLocale.text("Ô trắng: tầm theo khoảng cách.")
			if not unit.is_foe:
				if stage.goal == "hold" and unit.stake in DogBattle.STAKE_CELLS:
					var at: int = DogBattle.STAKE_CELLS.find(unit.stake)
					meaning = OdLocale.text("Cọc giao: %s", OdLocale.text(Board.STAKE_NAMES[at])) + " · "
				else:
					meaning = ""
				meaning += OdLocale.text("Ô vàng: đổi chỗ.")
			# Reuse the two-line guidance instead of enlarging the unit card and
			# squeezing its six-row board below the minimum mobile hit area.
			_text_label.text = target_line + "\n" + meaning
			_text_label.tooltip_text = target_detail + " " + OdLocale.text("Ô trắng: tầm theo khoảng cách.") + " " + OdLocale.text("Dấu góc: mục tiêu hợp lệ tại chỗ. Dấu đôi: đích đánh thường.")
			_text_label.accessibility_name = _text_label.text + " " + _text_label.tooltip_text
	if unit.is_foe:
		var detail: String = Texts.FOES.get(unit.roster_id, "Quái.")
		if _is_supply() and id in sim.supply_raider_ids: detail = Supply.adjacency()
		if unit.shell_plates > 0:
			detail = OdLocale.text("Giáp nung %d mảnh: mỗi chiêu gây sát thương phá một mảnh, vỡ hết mới đánh đủ lực.", unit.shell_plates)
		var title := OdLocale.text(unit.name)
		if id < board.tokens.size() and board.tokens[id].is_boss():
			title = OdLocale.text("Trùm · %s", title)
		var numbers := "%s %d   %s %d   %s %d" % [OdLocale.text("Máu"), unit.max_hp,
			OdLocale.text("Lực"), roundi(unit.power_m / 1000.0), OdLocale.text("Tốc"), unit.speed]
		board.show_card("%s · %s" % [title, reach], "%s\n%s" % [numbers, OdLocale.text(detail)], false)
	else:
		var skill: Array = Texts.SKILLS.get(unit.skill, ["", ""])
		var loan := OdLocale.text(" · Mượn") if squad[id].get("loaned", false) else ""
		var stats := "%s %d   %s %d   %s %d   %s" % [OdLocale.text("Máu"), unit.max_hp,
			OdLocale.text("Lực"), roundi(unit.power_m / 1000.0), OdLocale.text("Tốc"), unit.speed, reach]
		board.show_card("%s%s · %s" % [unit.name, loan, OdLocale.text(Texts.ROLES.get(unit.role, ""))],
				"%s\n%s · %s\n%s" % [stats, OdLocale.text(skill[0]), DogBattle.skill_preview(squad[id]), OdLocale.text(skill[1])], true)


func _drop_cell(from: int, to: int) -> void:
	if mode != Mode.SETUP or not formation.has(from):
		return
	_selected = formation.find(from)
	tap_cell(to)


## Chỉ khi xếp đội: chọn cún rồi chọn ô đích để dời hoặc đổi chỗ.
func tap_cell(cell: int) -> void:
	if mode != Mode.SETUP:
		return
	if sim == null or ((_is_relay() or _is_paired()) and cell in stage.get("blocked_cells", [])):
		return
	if _is_gate():
		if cell<0 or cell>=Board.COLS*Board.ROWS:return
		# A gate (opponent half) or an empty unselected plate only explains,
		# never changes formation or routes. Occupied allied plates select pups.
		if cell in Gate.GATES or (cell in Gate.PLATES and _selected<0 and not formation.has(cell)):
			_selected=-1
			_refresh_setup()
			if sim==null:return
			board.range_id=-1
			board.set_setup_preview({})
			board.show_card(board.gate_view.cell_name(cell),board.gate_view.cell_detail(cell),true)
			_text_label.text=Gate.tr2("Đặt cún lên dấu để chọn lối.","Place a pup on a plate to choose a route.")
			_text_label.accessibility_name=_text_label.text+" "+Gate.detail()
			return
	if _is_supply():
		if cell < 0 or cell>=Board.COLS*Board.ROWS: return
		if cell in stage.get("blocked_cells",[]):
			if _selected < 0 and cell in stage.supply.cells:
				# The inspector is an existing sibling, never a new target on the board.
				board.range_id = -1
				board.set_setup_preview({})
				board.show_card(Supply.tr2("Thùng lương thực", "Food store"), Supply.goal_text(), true)
			_text_label.text = Supply.tr2("Thùng luôn chặn ô. Chọn ô trống khác.", "Stores stay blocked. Choose an open tile.")
			_text_label.accessibility_name = _text_label.text
			return
	if _is_relay() and _reserve_index >= 0:
		if cell >= 15 and cell < Board.COLS * Board.ROWS and not formation.has(cell):
			var ids := squad.map(func(d: Dictionary) -> String: return d.id)
			var restored: String = _reserve[_reserve_index].id
			var canonical := _relay_source.map(func(d: Dictionary) -> String: return d.id)
			var insert_at := 0
			for id: String in ids:
				if canonical.find(id) < canonical.find(restored): insert_at += 1
			ids.insert(insert_at, restored)
			var refreshed := _relay_rebuild(ids)
			if refreshed.is_empty(): return
			squad = refreshed
			_reserve.remove_at(_reserve_index)
			formation.insert(insert_at,cell)
			_reserve_index = -1
			_refresh_setup()
		return
	var here := formation.find(cell)
	var previous := formation.duplicate()
	for unit: DogUnit in sim.units:
		if unit.is_foe and unit.cell == cell:
			_selected = -1
			_refresh_setup()
			board.range_id = unit.id
			_show_unit_card(unit.id)
			_learning_row.hide()
			return
	if cell < 15:
		_selected = -1
	elif _selected < 0:
		_selected = here
	elif here == _selected:
		_selected = -1
	else:
		var from := formation[_selected]
		formation[_selected] = cell
		if here >= 0:
			formation[here] = from
		_selected = -1
		if (_is_supply() or _is_gate()) and not DogBattle.check(stage,formation,squad,foe_pm).is_empty():
			formation.assign(previous)
			_refresh_setup()
			return
		if not _is_relay() and not _is_paired(): formation_changed.emit(formation)
	if coach_step >= 0 and coach_step < 2:
		if previous != formation:
			_coach_moved = true
			if coach_step == 1:
				coach_step = 2
		elif _selected >= 0:
			coach_step = 2 if _coach_moved else 1
	_refresh_setup()


func reset_formation() -> void:
	if _is_relay():
		var ids := _relay_source.map(func(d: Dictionary) -> String: return d.id)
		var refreshed := _relay_rebuild(ids)
		if not refreshed.is_empty(): squad = refreshed
		else: squad = _relay_source.duplicate(true)
		_reserve.clear()
		_reserve_index = -1
	formation = DEFAULT_CELLS.slice(0, squad.size())
	if _is_supply(): _repair_supply_formation()
	_selected = -1
	if not _is_relay() and not _is_paired() and (not (_is_supply() or _is_gate()) or DogBattle.check(stage,formation,squad,foe_pm).is_empty()): formation_changed.emit(formation)
	_refresh_setup()


func start() -> void:
	if stage.get("mode") == "expedition" and mode != Mode.SETUP:
		return
	if (_is_supply() or _is_gate()) and not DogBattle.check(stage,formation,squad,foe_pm).is_empty(): return
	if (coach_step >= 0 and coach_step < 2) or (_is_relay() and not _relay_legal()) or (_is_paired() and not DogBattle.check(stage, formation, squad, foe_pm).is_empty()):
		return
	if _is_relay():
		_reserve_bar.hide()
		_reserve_index = -1
	_text_label.remove_theme_color_override("font_color")
	_text_label.remove_theme_font_size_override("font_size")
	add_theme_constant_override("separation", 6)
	BattleMusic.begin(self)
	if is_loading():
		finish_loading()
	_close_overlays()
	_text_label.tooltip_text = ""
	_text_label.accessibility_name = ""
	result_receipt_label = ""
	result_first_loss = false
	_learning_row.hide()
	sim = DogBattle.create(stage, formation, squad, foe_pm)
	if sim == null:
		_text_label.text = "Không bắt đầu được trận này."
		return
	mode = Mode.FIGHT
	board.coach_cell = -1
	board.refresh_coach()
	_selected = -1
	_accumulator = 0.0
	_hold_left = 0.0
	_intro_left = 0.0
	_stop_in = -1.0
	_freeze_left = 0.0
	_queue.clear()
	_seen_events = 0
	_start_cells = formation.duplicate()
	_start_squad = squad.duplicate(true)
	set_paused(false)
	set_speed(speed)
	_setup_bar.visible = false
	_fight_bar.visible = true
	board.selected_id = -1
	board.range_id = -1
	board.show_sim(sim, true, _start_squad)
	board.supply_suggestion = false
	_supply_display_tick = 0
	_supply_notice_left = 0.0
	_supply_notice_text = ""
	_gate_notice_left=0.0
	_gate_notice_text=""
	_lamp_prev = 0
	_lamp_reset_until = -1
	_lamp_reset_text = ""
	_text_label.text = Relay.tr2("Bảo vệ cún mang thư tới đèn cuối.", "Protect the carrier to the final lamp.") if _is_relay() else OdLocale.text("Thanh vàng (lượt) đầy → cún tự đánh.")
	if _is_paired(): _text_label.text = Lamps.tr2("Hai cún giữ đúng đèn, không có quái kề bên.", "Keep both dogs on their matching lamps, with no foe beside either.")
	if _is_supply(): _text_label.text = Supply.goal_text()
	if _is_gate():
		_text_label.text=Gate.goal_text()
		_text_label.accessibility_name=_text_label.text+" "+Gate.detail()
	_update_status()
	_intro_left = INTRO_MS
	fight_started.emit()
	for token: Board.UnitToken in board.tokens:
		if token.is_boss():
			_intro_left = BOSS_INTRO_MS
			token.act("entrance", 800.0, Vector2.ZERO, 250.0)
			var feet := board.centre(token.shown_cell) + Vector2(0, board.cell_px * 0.3)
			board.spawn("impact", feet, feet, 350.0, 690.0)
			board.spawn("run_dust", feet - Vector2(board.cell_px, 0), feet + Vector2(board.cell_px, 0), 500.0, 690.0)
			board.show_banner(OdLocale.text("Trùm xuất hiện!"), BOSS_INTRO_MS,
					OdLocale.text("%s ra sân", OdLocale.text(token.unit.name) if token.unit.is_foe else token.unit.name))
		else:
			token.act("snap" if token.unit.is_foe else "hop", INTRO_MS * 0.6, Vector2.ZERO,
					INTRO_MS * (0.35 if token.unit.is_foe else 0.0))


## Chạm bàn: bỏ màn chào, hoặc qua luôn màn cuối trận.
func skip_intro() -> void:
	_intro_left = 0.0
	if mode == Mode.ENDING:
		_show_result()


func _cycle_speed() -> void:
	set_speed(SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()])


func _refresh_speed_label() -> void:
	speed_button.text = "×%d" % speed
	speed_button.accessibility_name = OdLocale.text("Tốc độ trận ×%d", speed)
	speed_button.tooltip_text = OdLocale.text("Đổi tốc độ: ×1 → ×2 → ×4")


func set_speed(value: int) -> void:
	speed = value
	_refresh_speed_label()
	speed_changed.emit(value)


func set_paused(value: bool) -> void:
	paused = value
	UiTheme.icon_only(pause_button, "play" if paused else "pause", "Tiếp tục" if paused else "Tạm dừng")


func _process(delta: float) -> void:
	if is_loading():
		_poll_loading()
	if sim == null or confirm != null:
		return
	var real := minf(delta, MAX_FRAME_SECONDS)
	if mode == Mode.SETUP:
		board.advance(real * 1000.0, 1)
		return
	if paused or mode == Mode.RESULT:
		return
	var ms := real * 1000.0
	if _freeze_left > 0.0:
		_freeze_left -= ms
		return
	if _stop_in >= 0.0:
		_stop_in -= ms
		if _stop_in < 0.0:
			_freeze_left = Director.HITSTOP_MS
	board.advance(ms, speed)
	sfx.advance(ms)
	if _is_gate() and _gate_notice_left>0.0 and mode==Mode.FIGHT:
		_gate_notice_left=maxf(0.0,_gate_notice_left-ms)
		if _gate_notice_left==0.0 and _text_label.text==_gate_notice_text:
			_text_label.text=Gate.goal_text()
			_text_label.accessibility_name=_text_label.text+" "+Gate.detail()
	if _is_supply() and _supply_notice_left>0.0 and mode==Mode.FIGHT:
		_supply_notice_left = maxf(0.0,_supply_notice_left-ms)
		if _supply_notice_left==0.0 and _text_label.text==_supply_notice_text:
			_text_label.text=Supply.goal_text()
			_text_label.accessibility_name=_text_label.text
	if _intro_left > 0.0:
		_intro_left -= ms
		return
	if mode == Mode.ENDING:
		_end_left -= ms
		if _end_left <= 0.0:
			_show_result()
		return
	# Đang dừng cho một chiêu thì trận không chạy và không tích lũy để tua bù.
	if _hold_left > 0.0:
		_hold_left -= ms
		if _hold_left > 0.0:
			return
	else:
		_accumulator += ms * speed
	_drain()
	var steps := 0
	while _queue.is_empty() and _hold_left <= 0.0 and _accumulator >= DogBattle.TICK_MS \
			and steps < MAX_STEPS_PER_FRAME and sim.outcome.is_empty():
		_accumulator -= DogBattle.TICK_MS
		steps += 1
		step_sim()
		_drain()
	if steps == MAX_STEPS_PER_FRAME:
		_accumulator = minf(_accumulator, DogBattle.TICK_MS)
	var supply_clock_changed := _is_supply() and _queue.is_empty() and _supply_display_tick!=sim.tick
	if supply_clock_changed:
		_supply_display_tick=sim.tick
	if steps > 0 or supply_clock_changed:
		_update_status()
	if not sim.outcome.is_empty() and _queue.is_empty() and _hold_left <= 0.0:
		_end_fight()


## Một nhịp luật: cộng thanh cho bản hiển thị và xếp sự kiện mới vào hàng chờ.
func step_sim() -> void:
	sim.step()
	if _is_paired():
		var now := int(sim.get("paired_ticks"))
		if _lamp_prev > 0 and now == 0 and sim.outcome.is_empty():
			_lamp_reset_until = sim.tick + 5
			_lamp_reset_text = Lamps.reset_tip(sim)
		_lamp_prev = now
	board.begin_tick()
	while _seen_events < sim.events.size():
		_queue.append(sim.events[_seen_events])
		_seen_events += 1


## Phát sự kiện theo thứ tự; gặp chiêu thì dừng một nhịp.
func _drain() -> void:
	while not _queue.is_empty() and _hold_left <= 0.0:
		_play_next()


func _play_next() -> void:
	var event: Dictionary = _queue.pop_front()
	var before := board.supply_view.serial
	var gate_before:=board.gate_view.serial
	var played := Director.play(board, event, speed)
	if _is_gate() and board.gate_view.serial!=gate_before:
		_gate_notice_text=board.gate_view.receipt()
		_gate_notice_left=1100.0
	if _is_supply():
		_supply_display_tick = int(event.tick)
		if board.supply_view.serial != before:
			_supply_notice_text = Supply.receipt(board.supply_view.last_kind)
			_supply_notice_left = 1100.0
	_hold_left = played.beat
	if played.skill != "":
		board.show_skill(int(event.actor), played.skill, maxf(700.0 / speed, 350.0))
		_text_label.text = Texts.live_description(played.skill)
	if event.kind == "scare":
		_text_label.text = OdLocale.text("Cú dọa làm cún lùi!")
	if _is_supply():
		if board.supply_view.serial!=before or _supply_notice_left>0.0:
			_text_label.text = _supply_notice_text
			_text_label.accessibility_name = _text_label.text
		_update_status()
	if _is_gate():
		if board.gate_view.serial!=gate_before or _gate_notice_left>0.0:
			_text_label.text=_gate_notice_text
			_text_label.accessibility_name=_text_label.text+" "+Gate.detail()
		_update_status()
	if played.sound != "":
		sfx.play(played.sound, played.sound_delay)
	if played.stop_in >= 0.0:
		_stop_in = played.stop_in


## Phát hết phần còn lại ngay (khi người chơi bỏ qua).
func flush() -> void:
	while not _queue.is_empty():
		_play_next()
	_hold_left = 0.0


func _end_fight() -> void:
	mode = Mode.ENDING
	if stage.has("split_rule"): board.finish_split_display()
	_end_left = END_DELAY_MS[speed]
	_update_status()
	# Nhường chỗ cho tiếng thắng, thua.
	BattleMusic.end(self)
	sfx.play("win" if sim.outcome == "won" else "lose")
	if sim.outcome == "won":
		board.celebrate(END_DELAY_MS[speed])
	else:
		board.walk_home(END_DELAY_MS[speed] * 1.2)
	fight_finished.emit(sim.result())


func _alive(foe: bool) -> int:
	var count := 0
	for unit: DogUnit in sim.units:
		if unit.is_foe == foe and unit.hp > 0:
			count += 1
	return count


func _tower_deadline() -> bool:
	return stage.get("mode") == "tower" and stage.get("rule") == "dusk"


func _update_status() -> void:
	if _is_supply() or _is_gate():
		var dogs := 0
		var foes := 0
		for tok: Board.UnitToken in board.tokens:
			if tok.shown_hp<=0: continue
			if tok.unit.is_foe: foes+=1
			else: dogs+=1
		_count_label.text = OdLocale.text("Cún %d · Quái %d", [dogs,foes])
	else:
		_count_label.text = OdLocale.text("Cún %d · Quái %d", [_alive(false), _alive(true)])
	# Token ownership is the actual starting squad, not the post-win revised roster.
	var loans := 0
	for token: Board.UnitToken in board.tokens:
		if token.loaned and not token.unit.is_foe and token.unit.hp > 0:
			loans += 1
	_loan_row.visible = loans > 0
	_loan_count.text = OdLocale.text("Mượn %d", loans)
	_loan_row.tooltip_text = OdLocale.text("Cún mượn tạm, chưa thuộc đàn.")
	_loan_row.accessibility_name = _loan_count.text + " · " + _loan_row.tooltip_text
	if _is_relay():
		_clock_label.text = Relay.progress(sim.relay_next, stage.relay.waypoints.size())
		_clock_label.accessibility_name = _clock_label.text
	elif _is_paired():
		var now := int(sim.get("paired_ticks"))
		var reset := mode == Mode.FIGHT and now == 0 and sim.tick <= _lamp_reset_until
		if reset and not _lamp_reset_text.is_empty():
			_text_label.text = _lamp_reset_text
		elif not _lamp_reset_text.is_empty() and _text_label.text == _lamp_reset_text:
			_text_label.text = Lamps.tr2("Giữ cả hai đèn, không có quái kề bên.","Hold both lamps with no foe beside them.")
		_lamp_bar.value = now
		_clock_label.text = (Lamps.tr2("Bị ngắt · ", "Reset · ") if reset else "") + Lamps.clock(now,int(stage.paired_need_ticks))
		_clock_label.accessibility_name = OdLocale.text("Sửa hai đèn") + ": " + _clock_label.text
	elif _is_supply():
		_clock_label.text = board.supply_view.status(_supply_display_tick,int(stage.get("max_ticks",DogBattle.MAX_TICKS)))
		_clock_label.accessibility_name = _clock_label.text + " " + Supply.goal_text()
		_clock_label.tooltip_text = Supply.goal_text()
		_supply_icons.queue_redraw()
	elif _is_gate():
		_clock_label.text=board.gate_view.status(mode==Mode.SETUP,formation)
		_clock_label.accessibility_name=board.gate_view.accessible()
		_clock_label.tooltip_text=_clock_label.accessibility_name+" "+Gate.detail()
		_gate_icons.queue_redraw()
	elif stage.goal == "hold":
		_clock_label.text = OdLocale.text("Trận %s / 90 giây · giữ 2/3 cọc", UiTheme.seconds(sim.tick * DogBattle.TICK_MS))
		_ally_label.text = OdLocale.text("● Đàn %s / 20s", UiTheme.seconds(sim.hold_ms[0]))
		_foe_label.text = OdLocale.text("Quái %s / 20s ▼", UiTheme.seconds(sim.hold_ms[1]))
	elif _tower_deadline():
		var remaining := maxi(0, int(stage.max_ticks) - sim.tick) * DogBattle.TICK_MS
		_clock_label.text = OdLocale.text("Đèn tắt sau %s giây", UiTheme.seconds(remaining))


func _show_result() -> void:
	mode = Mode.RESULT
	result_panel = ResultPanel.new()
	result_panel.build(sim, stage_name, _start_squad, _start_cells, result_route, result_receipt_label, result_first_loss)
	if _practice:
		var note := OdLocale.text("Tập xong! Đội hình và tiến độ của bạn không thay đổi.")
		if sim.outcome == "lost":
			result_panel.reason_label.text += "\n" + note
		else:
			result_panel.reason_label.text = note
	if coach_step >= 0 and sim.outcome == "won":
		coach_step = -1
	if result_route == "expedition":
		result_panel.set_expedition_status(result_expedition_status, result_expedition_can_continue)
		result_panel.list_pressed.connect(func() -> void: expedition_continue.emit())
	else:
		result_panel.replay_pressed.connect(start)
		result_panel.formation_pressed.connect(enter_setup)
		result_panel.list_pressed.connect(func() -> void: left.emit())
	result_panel.home_pressed.connect(_leave_result)
	if result_next:
		result_panel.show_next()
		result_panel.next_pressed.connect(func() -> void: next_stage.emit())
	_overlay_host.add_child(result_panel)


## Presentation of a real saved/unpaid result. Main owns the disk retry.
func set_expedition_result(status: String, can_continue: bool) -> void:
	result_expedition_status = status
	result_expedition_can_continue = can_continue
	if is_instance_valid(result_panel):
		result_panel.set_expedition_status(status, can_continue)


func _leave_result() -> void:
	if result_route in ["campaign", "expedition"] and not result_home.get_connections().is_empty():
		result_home.emit()
	else:
		left.emit()


## Nút lùi Android hoặc nút trên đầu màn: lùi đúng một bước.
func go_back() -> void:
	if confirm != null:
		_close_confirm()
	elif mode == Mode.FIGHT:
		_ask_leave()
	elif mode == Mode.ENDING:
		_show_result()
	elif mode == Mode.RESULT:
		if result_panel.stats_scroll.visible:
			result_panel.set_stats_open(false)
		else:
			_leave_result()
	else:
		left.emit()


func _ask_leave() -> void:
	confirm = Control.new()
	confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.08, 0.1, 0.75)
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
	if is_loading():
		finish_loading()
	BattleMusic.end(self)
	_close_overlays()

func _is_gate() -> bool:
	return Gate.active(stage)


func _is_supply() -> bool:
	return Supply.active(stage)


## Never persist an invalid saved placement just because a new stage opens.
## Prefer valid existing cells, else complete a safe ordered fallback.
func _repair_supply_formation() -> void:
	formation = _repair_supply(stage, formation, squad, foe_pm)


## Single resolver shared with the editor. Manual relay/lantern assignments
## are not invalid just because the additional battle objective is incomplete.
static func initial_layout(stage_data: Dictionary, slots: Array[int], units: Array[Dictionary], strength: int) -> Array[int]:
	var result := slots.slice(0, units.size())
	var needs_assignment := str(stage_data.get("goal","")) in ["relay", "paired_repair"]
	if (needs_assignment and not _layout_usable_for(stage_data, result, units.size())) or (not needs_assignment and DogBattle.check(stage_data, result, units, strength) != ""):
		result = DEFAULT_CELLS.slice(0, units.size())
	return _repair_supply(stage_data, result, units, strength) if Supply.active(stage_data) else result


static func _repair_supply(stage_data: Dictionary, result: Array[int], units: Array[Dictionary], strength: int) -> Array[int]:
	if DogBattle.check(stage_data,result,units,strength).is_empty(): return result
	var safe: Array[int] = []
	for at: int in DEFAULT_CELLS + range(15,30):
		if at in stage_data.get("blocked_cells",[]) or safe.has(at): continue
		safe.append(at)
		if safe.size()==units.size(): break
	return safe if DogBattle.check(stage_data,safe,units,strength).is_empty() else result


func _is_paired() -> bool:
	return stage.get("goal","") == "paired_repair"


func _is_relay() -> bool:
	return stage.get("goal", "") == "relay"


func _relay_rebuild(ids: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not relay_roster_builder.is_valid(): return out
	var rows: Array = relay_roster_builder.call(ids)
	if rows.size() != ids.size(): return out
	for id: String in ids:
		for row: Dictionary in rows:
			if row.id == id and row.get("loaned",true) == false:
				out.append(row)
				break
	if out.size() != ids.size(): out.clear()
	return out


## Reopen only an explicitly chosen, proven stage-local retry. Never emit a save change.
func restore_relay_layout(ids: Array, cells: Array[int]) -> bool:
	if not _is_relay() or ids.size() != cells.size() or ids.is_empty(): return false
	var updated := _relay_rebuild(ids)
	if updated.is_empty() or DogBattle.check(stage,cells,updated,foe_pm) != "": return false
	squad = updated
	formation.assign(cells)
	_reserve.clear()
	for unit: Dictionary in _relay_source:
		if unit.id not in ids: _reserve.append(unit)
	_reserve_index = -1
	enter_setup()
	return true


static func _layout_usable_for(stage_data: Dictionary, slots: Array[int], count: int) -> bool:
	if count == 0 or count != slots.size(): return false
	var unique := {}
	for at: int in slots:
		if at < 15 or at >= 30 or unique.has(at) or at in stage_data.get("blocked_cells", []): return false
		unique[at] = true
	return true


func _relay_legal() -> bool:
	for dog: Dictionary in squad:
		if typeof(dog.get("loaned")) != TYPE_BOOL or dog.loaned: return false
	return DogBattle.check(stage, formation, squad, foe_pm).is_empty()


func _bench_selected() -> void:
	if mode != Mode.SETUP or _selected < 0 or _selected >= squad.size() or squad.size() <= 1: return
	var ids := squad.map(func(d: Dictionary) -> String: return d.id)
	ids.remove_at(_selected)
	var refreshed := _relay_rebuild(ids)
	if refreshed.is_empty(): return
	_reserve.append(squad[_selected])
	squad = refreshed
	formation.remove_at(_selected)
	_reserve_index = -1
	_selected = -1
	_refresh_setup()


func _select_reserve(i: int) -> void:
	if mode != Mode.SETUP or i < 0 or i >= _reserve.size(): return
	_selected = -1
	_reserve_index = -1 if _reserve_index == i else i
	_refresh_setup()


func _rebuild_reserve() -> void:
	_bench_action.visible = _selected >= 0 and squad.size() > 1 and relay_roster_builder.is_valid()
	for n: Node in _reserve_bar.get_children():
		_reserve_bar.remove_child(n)
		n.queue_free()
	_reserve_bar.visible = not _reserve.is_empty()
	for i: int in _reserve.size():
		var dog: Dictionary = _reserve[i]
		var btn := UiTheme.button("", _select_reserve.bind(i), Vector2(52,52))
		btn.name = "RelayReserve%d" % i
		var path := "res://assets/portraits/%s.webp" % GameData.dog(dog.id).art
		btn.icon = load(path) if ResourceLoader.exists(path) else UiTheme.icon("paw")
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.add_theme_constant_override("icon_max_width",32)
		btn.tooltip_text = Relay.tr2("Đưa %s vào sân", "Return %s to the field") % dog.name
		btn.accessibility_name = btn.tooltip_text
		UiTheme.set_gold(btn, _reserve_index == i)
		_reserve_bar.add_child(btn)
