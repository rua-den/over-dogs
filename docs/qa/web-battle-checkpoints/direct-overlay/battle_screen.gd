extends VBoxContainer
## Xếp đội, xem đánh, kết quả trên DogBattle. Tốc độ và nhịp dừng cho chiêu chỉ đổi
## cách xem, không đổi kết quả.

signal left
signal result_home
signal choose_team
signal formation_changed(formation: Array[int])
signal speed_changed(speed: int)
signal fight_finished(result: Dictionary)
signal fight_started

const UiTheme := preload("res://ui/ui_theme.gd")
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
## Only Main marks the actual first consecutive campaign loss, presentation only.
var result_first_loss := false

var board: Board
var back_button: Button
var start_button: Button
var team_button: Button
var reset_button: Button
var pause_button: Button
var speed_buttons: Dictionary = {}
var confirm: Control

var _selected: int = -1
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
var _clock_label: Label
var _ally_label: Label
var _foe_label: Label
var _text_label: Label
var _learning_row: HBoxContainer
var _setup_bar: HBoxContainer
var _fight_bar: HBoxContainer
var _overlay_host: Control


func build(source_stage: Dictionary, source_formation: Array[int], source_squad: Array[Dictionary],
		source_foe_pm: int, source_speed: int, overlay_host: Control) -> void:
	print("WEB_BATTLE_CP battle.build L0098 after enter")
	print("WEB_BATTLE_CP battle.build L0099 before encounter-formation")
	stage = source_stage
	squad = source_squad
	foe_pm = source_foe_pm
	stage_name = OdLocale.encounter_title(stage, str(stage.get("name", GameData.stage(int(stage.id) if stage.id is int else 0).get("name", "Trận"))))
	formation = source_formation.slice(0, squad.size())
	if DogBattle.check(stage, formation, squad, foe_pm) != "":
		formation = DEFAULT_CELLS.slice(0, squad.size())
	speed = source_speed if source_speed in SPEEDS else 1
	print("WEB_BATTLE_CP battle.build L0106 after encounter-formation")
	_overlay_host = overlay_host
	print("WEB_BATTLE_CP battle.build L0108 before preload-art")
	_preload_art()
	print("WEB_BATTLE_CP battle.build L0108 after preload-art")
	print("WEB_BATTLE_CP battle.build L0109 before sfx-new")
	sfx = Sfx.new()
	print("WEB_BATTLE_CP battle.build L0109 after sfx-new")
	print("WEB_BATTLE_CP battle.build L0110 before sfx-add")
	add_child(sfx, false, Node.INTERNAL_MODE_BACK)
	print("WEB_BATTLE_CP battle.build L0110 after sfx-add")
	add_theme_constant_override("separation", 6)

	print("WEB_BATTLE_CP battle.build L0113 before header")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	add_child(head)
	print("WEB_BATTLE_CP battle.build L0115 after header")
	print("WEB_BATTLE_CP battle.build L0116 before back-button")
	back_button = UiTheme.button("Lùi", func() -> void: go_back(), Vector2(56, 52))
	UiTheme.icon_only(back_button, "back", "Lùi")
	head.add_child(back_button)
	print("WEB_BATTLE_CP battle.build L0118 after back-button")
	print("WEB_BATTLE_CP battle.build L0119 before title")
	var title := UiTheme.label(stage_name, 18, UiTheme.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	print("WEB_BATTLE_CP battle.build L0123 after title")
	print("WEB_BATTLE_CP battle.build L0124 before counts")
	_count_label = UiTheme.label("", 14, UiTheme.MUTED, true)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var top_counts := VBoxContainer.new()
	top_counts.alignment = BoxContainer.ALIGNMENT_CENTER
	top_counts.add_theme_constant_override("separation", 0)
	head.add_child(top_counts)
	top_counts.add_child(_count_label)
	print("WEB_BATTLE_CP battle.build L0130 after counts")
	print("WEB_BATTLE_CP battle.build L0131 before loan-row")
	_loan_row = HBoxContainer.new()
	_loan_row.alignment = BoxContainer.ALIGNMENT_END
	_loan_row.add_theme_constant_override("separation", 4)
	top_counts.add_child(_loan_row)
	print("WEB_BATTLE_CP battle.build L0134 after loan-row")
	print("WEB_BATTLE_CP battle.build L0135 before loan-icon")
	var loan_icon := TextureRect.new()
	loan_icon.texture = UiTheme.icon("loan")
	loan_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loan_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	loan_icon.custom_minimum_size = Vector2(16, 16)
	loan_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loan_row.add_child(loan_icon)
	print("WEB_BATTLE_CP battle.build L0141 after loan-icon")
	print("WEB_BATTLE_CP battle.build L0142 before loan-count")
	_loan_count = UiTheme.label("", 13, UiTheme.PRIMARY, true)
	_loan_count.name = "LiveLoanCount"
	_loan_row.add_child(_loan_count)
	_loan_row.hide()
	print("WEB_BATTLE_CP battle.build L0145 after loan-count")

	print("WEB_BATTLE_CP battle.build L0147 before hold-box")
	_hold_box = VBoxContainer.new()
	_hold_box.visible = stage.goal == "hold" or _tower_deadline()
	_hold_box.add_theme_constant_override("separation", 0)
	add_child(_hold_box)
	print("WEB_BATTLE_CP battle.build L0150 after hold-box")
	print("WEB_BATTLE_CP battle.build L0151 before clock-label")
	_clock_label = UiTheme.label("", 13, UiTheme.GOLD, true)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hold_box.add_child(_clock_label)
	print("WEB_BATTLE_CP battle.build L0153 after clock-label")
	print("WEB_BATTLE_CP battle.build L0154 before clocks-add")
	var clocks := HBoxContainer.new()
	_hold_box.add_child(clocks)
	print("WEB_BATTLE_CP battle.build L0155 after clocks-add")
	print("WEB_BATTLE_CP battle.build L0156 before side-counts")
	_ally_label = UiTheme.label("", 15, UiTheme.ALLY, true)
	_foe_label = UiTheme.label("", 15, UiTheme.FOE, true)
	_foe_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clocks.visible = stage.goal == "hold"
	for line: Label in [_ally_label, _foe_label]:
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clocks.add_child(line)
	print("WEB_BATTLE_CP battle.build L0162 after side-counts")

	print("WEB_BATTLE_CP battle.build L0164 before board-new-external")
	board = Board.new(true)
	print("WEB_BATTLE_CP battle.build L0164 after board-new-external")
	print("WEB_BATTLE_CP battle.build L0165 before board-connect")
	board.cell_tapped.connect(tap_cell)
	board.cell_dropped.connect(_drop_cell)
	board.skipped.connect(skip_intro)
	print("WEB_BATTLE_CP battle.build L0167 after board-connect")
	print("WEB_BATTLE_CP battle.build L0168 before board-add")
	add_child(board)
	print("WEB_BATTLE_CP battle.build L0168 after board-add")
	# Selection details are a sibling, never an overlay on enemy or ally cells.
	print("WEB_BATTLE_CP battle.build L0170 before board-direct-card-add-child")
	add_child(board.card)
	print("WEB_BATTLE_CP battle.build L0170 after board-direct-card-add-child")

	print("WEB_BATTLE_CP battle.build L0172 before text-add")
	_text_label = UiTheme.label("", 14)
	_text_label.custom_minimum_size = Vector2(0, 40)
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text_label)
	print("WEB_BATTLE_CP battle.build L0177 after text-add")
	print("WEB_BATTLE_CP battle.build L0178 before learning-row-add")
	_learning_row = HBoxContainer.new()
	_learning_row.hide()
	add_child(_learning_row)
	print("WEB_BATTLE_CP battle.build L0180 after learning-row-add")

	print("WEB_BATTLE_CP battle.build L0182 before setup-bar")
	_setup_bar = _bar()
	print("WEB_BATTLE_CP battle.build L0182 after setup-bar")
	print("WEB_BATTLE_CP battle.build L0183 before team-add")
	team_button = UiTheme.button("Đội", choose_team.emit, Vector2(54, 54))
	UiTheme.icon_only(team_button, "team", "Đội")
	team_button.visible = stage.get("mode", "") not in ["tower", "weekly"]
	_setup_bar.add_child(team_button)
	print("WEB_BATTLE_CP battle.build L0186 after team-add")
	print("WEB_BATTLE_CP battle.build L0187 before reset-add")
	reset_button = UiTheme.button("Xếp lại", reset_formation, Vector2(54, 54))
	UiTheme.icon_only(reset_button, "reset", "Xếp lại")
	_setup_bar.add_child(reset_button)
	print("WEB_BATTLE_CP battle.build L0189 after reset-add")
	print("WEB_BATTLE_CP battle.build L0190 before start-create-style")
	start_button = UiTheme.button("Bắt đầu", func() -> void: start(), Vector2(0, 54))
	UiTheme.decorate(start_button, "sword")
	start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.set_gold(start_button, true)
	print("WEB_BATTLE_CP battle.build L0193 after start-create-style")
	print("WEB_BATTLE_CP battle.build L0194 before start-add")
	_setup_bar.add_child(start_button)
	print("WEB_BATTLE_CP battle.build L0194 after start-add")

	print("WEB_BATTLE_CP battle.build L0196 before fight-bar")
	_fight_bar = _bar()
	print("WEB_BATTLE_CP battle.build L0196 after fight-bar")
	for value: int in SPEEDS:
		print("WEB_BATTLE_CP battle.build L0198 before speed-button-new")
		var node := UiTheme.button("×%d" % value, set_speed.bind(value), Vector2(64, 54))
		print("WEB_BATTLE_CP battle.build L0198 after speed-button-new")
		print("WEB_BATTLE_CP battle.build L0199 before speed-register")
		speed_buttons[value] = node
		print("WEB_BATTLE_CP battle.build L0199 after speed-register")
		print("WEB_BATTLE_CP battle.build L0200 before speed-add")
		_fight_bar.add_child(node)
		print("WEB_BATTLE_CP battle.build L0200 after speed-add")
	print("WEB_BATTLE_CP battle.build L0201 before pause-create-style")
	pause_button = UiTheme.button("Tạm dừng", func() -> void: set_paused(not paused), Vector2(0, 54))
	UiTheme.icon_only(pause_button, "pause", "Tạm dừng")
	pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	print("WEB_BATTLE_CP battle.build L0203 after pause-create-style")
	print("WEB_BATTLE_CP battle.build L0204 before pause-add")
	_fight_bar.add_child(pause_button)
	print("WEB_BATTLE_CP battle.build L0204 after pause-add")

	print("WEB_BATTLE_CP battle.build L0206 before enter-setup")
	enter_setup()
	print("WEB_BATTLE_CP battle.build L0206 after enter-setup")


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
	print("WEB_BATTLE_CP battle.bar L0261 after enter")
	print("WEB_BATTLE_CP battle.bar L0262 before bar-create")
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	print("WEB_BATTLE_CP battle.bar L0263 after bar-create")
	print("WEB_BATTLE_CP battle.bar L0264 before bar-add")
	add_child(bar)
	print("WEB_BATTLE_CP battle.bar L0264 after bar-add")
	return bar


func enter_setup() -> void:
	print("WEB_BATTLE_CP battle.setup L0268 after enter")
	print("WEB_BATTLE_CP battle.setup L0269 before close-overlays")
	_close_overlays()
	print("WEB_BATTLE_CP battle.setup L0269 after close-overlays")
	if coach_step < 0:
		print("WEB_BATTLE_CP battle.setup L0271 before coach-unset-controls")
		start_button.disabled = false
		reset_button.show()
		team_button.visible = not _practice and stage.get("mode", "") not in ["tower", "weekly"]
		print("WEB_BATTLE_CP battle.setup L0273 after coach-unset-controls")
	print("WEB_BATTLE_CP battle.setup L0274 before setup-state")
	mode = Mode.SETUP
	# Compact spacing keeps the full grid and skill dock readable on short phones.
	add_theme_constant_override("separation", 4)
	paused = false
	_selected = -1
	_setup_bar.visible = true
	_fight_bar.visible = false
	print("WEB_BATTLE_CP battle.setup L0280 after setup-state")
	print("WEB_BATTLE_CP battle.setup L0281 before refresh-setup")
	_refresh_setup()
	print("WEB_BATTLE_CP battle.setup L0281 after refresh-setup")


## Used for an actual first attempt or a campaign-independent practice replay.
func enable_first_fight_coach(practice: bool = false) -> void:
	print("WEB_BATTLE_CP battle.coach L0285 after enter")
	print("WEB_BATTLE_CP battle.coach L0286 before coach-create")
	_practice = practice
	coach_skip = UiTheme.button("Bỏ hướng dẫn", _skip_coach, Vector2(0, 52))
	coach_skip.add_theme_font_size_override("font_size", 13)
	print("WEB_BATTLE_CP battle.coach L0288 after coach-create")
	print("WEB_BATTLE_CP battle.coach L0289 before coach-add")
	_setup_bar.add_child(coach_skip)
	print("WEB_BATTLE_CP battle.coach L0289 after coach-add")
	print("WEB_BATTLE_CP battle.coach L0290 before coach-move")
	_setup_bar.move_child(coach_skip, start_button.get_index())
	print("WEB_BATTLE_CP battle.coach L0290 after coach-move")
	print("WEB_BATTLE_CP battle.coach L0291 before coach-refresh")
	coach_step = 0
	_coach_moved = false
	_refresh_coach()
	print("WEB_BATTLE_CP battle.coach L0293 after coach-refresh")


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
			"light_cells", "current_cells", "net_charge_actor", "blocked_cells", "hot_cells", "conceal_cells"]:
		if encounter.has(key):
			return false
	return not String(GameData.stage(encounter.id).get("tip", "")).is_empty()


func _refresh_setup() -> void:
	print("WEB_BATTLE_CP battle.refresh L0395 after enter")
	print("WEB_BATTLE_CP battle.refresh L0396 before battle-music-begin")
	BattleMusic.begin(self)
	print("WEB_BATTLE_CP battle.refresh L0396 after battle-music-begin")
	print("WEB_BATTLE_CP battle.refresh L0397 before simulation-create")
	sim = DogBattle.create(stage, formation, squad, foe_pm)
	print("WEB_BATTLE_CP battle.refresh L0397 after simulation-create")
	print("WEB_BATTLE_CP battle.refresh L0398 before selection-reset")
	board.selected_id = _selected
	board.range_id = _selected
	board.card.visible = false
	_text_label.tooltip_text = ""
	_text_label.accessibility_name = ""
	print("WEB_BATTLE_CP battle.refresh L0402 after selection-reset")
	print("WEB_BATTLE_CP battle.refresh L0403 before board-show-sim")
	board.show_sim(sim, false, squad)
	print("WEB_BATTLE_CP battle.refresh L0403 after board-show-sim")
	print("WEB_BATTLE_CP battle.refresh L0404 before update-status")
	_update_status()
	print("WEB_BATTLE_CP battle.refresh L0404 after update-status")
	if _selected >= 0:
		print("WEB_BATTLE_CP battle.refresh L0406 before selected-inspector")
		_text_label.text = OdLocale.text("Ô trắng là tầm đánh. Chạm ô viền vàng để đổi chỗ.")
		_show_unit_card(_selected)
		print("WEB_BATTLE_CP battle.refresh L0407 after selected-inspector")
	elif stage.has("split_actor"):
		print("WEB_BATTLE_CP battle.refresh L0409 before split-tip")
		_text_label.text = OdLocale.text("Giáp gương: ngoặc che, ba chấm báo sườn. Nửa máu: bỏ giáp rồi tách ở ô hình thoi.") if LateTerrain.final_split(stage) else OdLocale.text("Bào tử: hình thoi đánh dấu ô sẽ tách; con mới chỉ xuất hiện nếu ô còn trống.")
		print("WEB_BATTLE_CP battle.refresh L0409 after split-tip")
		if stage.goal == "hold":
			print("WEB_BATTLE_CP battle.refresh L0411 before split-hold-tip")
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
			print("WEB_BATTLE_CP battle.refresh L0411 after split-hold-tip")
	elif stage.has("magnet_actor"):
		print("WEB_BATTLE_CP battle.refresh L0413 before magnet-tip")
		_text_label.text = OdLocale.text("Từ trường: vòng đánh dấu cọc neo; mũi tên báo vùng sẽ bị kéo trước một lượt.")
		print("WEB_BATTLE_CP battle.refresh L0413 after magnet-tip")
		if stage.has("conceal_cells"):
			print("WEB_BATTLE_CP battle.refresh L0415 before magnet-conceal-tip")
			_text_label.text += OdLocale.text(" Vùng che: chỉ kẻ địch ở ô kề mới nhắm được quân trong vùng.")
			print("WEB_BATTLE_CP battle.refresh L0415 after magnet-conceal-tip")
		if stage.goal == "hold":
			print("WEB_BATTLE_CP battle.refresh L0417 before magnet-hold-tip")
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
			print("WEB_BATTLE_CP battle.refresh L0417 after magnet-hold-tip")
	elif stage.has("mirror_actor"):
		print("WEB_BATTLE_CP battle.refresh L0419 before mirror-tip")
		_text_label.text = OdLocale.text("Giáp gương: ngoặc liền là sườn được che; ba chấm báo sườn kế tiếp.")
		print("WEB_BATTLE_CP battle.refresh L0419 after mirror-tip")
		if stage.goal == "hold":
			print("WEB_BATTLE_CP battle.refresh L0421 before mirror-hold-tip")
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
			print("WEB_BATTLE_CP battle.refresh L0421 after mirror-hold-tip")
	elif stage.has("gust_pattern"):
		print("WEB_BATTLE_CP battle.refresh L0423 before gust-tip")
		_text_label.text = OdLocale.text("Gió: mũi tên báo hàng và hướng đẩy trước một lượt của quái.")
		print("WEB_BATTLE_CP battle.refresh L0423 after gust-tip")
		if stage.goal == "hold":
			print("WEB_BATTLE_CP battle.refresh L0425 before gust-hold-tip")
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
			print("WEB_BATTLE_CP battle.refresh L0425 after gust-hold-tip")
	elif stage.has("cable_poles"):
		print("WEB_BATTLE_CP battle.refresh L0427 before cable-tip")
		_text_label.text = OdLocale.text("Dây cáp: hai cột đánh dấu đoạn phóng điện. Dây không chạm hai mép bàn.")
		print("WEB_BATTLE_CP battle.refresh L0427 after cable-tip")
	elif stage.has("light_cells"):
		print("WEB_BATTLE_CP battle.refresh L0429 before light-tip")
		_text_label.text = OdLocale.text("Đèn: Bướm Đèn ưu tiên đường ngắn qua ô sáng hoặc ô kề đèn.")
		print("WEB_BATTLE_CP battle.refresh L0429 after light-tip")
		if stage.goal == "hold":
			print("WEB_BATTLE_CP battle.refresh L0431 before light-hold-tip")
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
			print("WEB_BATTLE_CP battle.refresh L0431 after light-hold-tip")
	elif stage.has("current_cells"):
		print("WEB_BATTLE_CP battle.refresh L0433 before current-tip")
		_text_label.text = OdLocale.text("Ô mũi tên: cuối lượt trôi lên một ô nếu ô đến trống.")
		print("WEB_BATTLE_CP battle.refresh L0433 after current-tip")
		if stage.goal == "hold":
			print("WEB_BATTLE_CP battle.refresh L0435 before current-hold-tip")
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
			print("WEB_BATTLE_CP battle.refresh L0435 after current-hold-tip")
		elif stage.has("net_charge_actor"):
			print("WEB_BATTLE_CP battle.refresh L0437 before net-tip")
			_text_label.text += OdLocale.text(" Tách cột khi vây chữ V xuất hiện.")
			print("WEB_BATTLE_CP battle.refresh L0437 after net-tip")
	elif stage.has("blocked_cells"):
		print("WEB_BATTLE_CP battle.refresh L0439 before blocked-tip")
		_text_label.text = "Bao thóc chặn đường; đòn đánh xa vẫn tới mục tiêu. Giữ 2/3 cọc." if stage.goal == "hold" else "Bao thóc chặn đường và điểm đáp; không chặn đòn đánh xa."
		print("WEB_BATTLE_CP battle.refresh L0439 after blocked-tip")
	elif stage.has("hot_cells"):
		print("WEB_BATTLE_CP battle.refresh L0441 before hot-tip")
		_text_label.text = "Giữ 2/3 cọc đủ 20 giây. Ô gạch cam đốt cả hai phe sau mỗi lượt." if stage.goal == "hold" else "Ô gạch cam: kết lượt trên đó mất 5% máu tối đa, trừ khiên trước."
		print("WEB_BATTLE_CP battle.refresh L0441 after hot-tip")
	elif stage.has("conceal_cells"):
		print("WEB_BATTLE_CP battle.refresh L0443 before conceal-tip")
		_text_label.text = OdLocale.text("Bụi ngô gạch xanh: chỉ địch kề bên mới nhắm được quân trong bụi.")
		print("WEB_BATTLE_CP battle.refresh L0443 after conceal-tip")
		if stage.goal == "hold":
			print("WEB_BATTLE_CP battle.refresh L0445 before conceal-hold-tip")
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
			print("WEB_BATTLE_CP battle.refresh L0445 after conceal-hold-tip")
	elif int(stage.get("range_penalty", 0)) > 0:
		print("WEB_BATTLE_CP battle.refresh L0447 before range-tip")
		_text_label.text = OdLocale.text("Giếng tối: tầm đánh thường ngắn 1 ô (tối thiểu 1).")
		print("WEB_BATTLE_CP battle.refresh L0447 after range-tip")
		if stage.goal == "hold":
			print("WEB_BATTLE_CP battle.refresh L0449 before range-hold-tip")
			_text_label.text += OdLocale.text(" Giữ 2/3 cọc đủ 20 giây.")
			print("WEB_BATTLE_CP battle.refresh L0449 after range-hold-tip")
	elif stage.goal == "hold":
		print("WEB_BATTLE_CP battle.refresh L0451 before hold-tip")
		_text_label.text = "Giữ 2/3 cọc đủ 20 giây để thắng, tối đa 90 giây. Chạm cún hoặc quái để xem."
		print("WEB_BATTLE_CP battle.refresh L0451 after hold-tip")
	else:
		# A direct reward→setup route keeps the exact tactical clue formerly on Map.
		print("WEB_BATTLE_CP battle.refresh L0454 before default-tip-read")
		var tip := String(stage.get("tip", ""))
		print("WEB_BATTLE_CP battle.refresh L0454 after default-tip-read")
		if tip.is_empty() and stage.id is int and stage.get("mode", "") == "":
			print("WEB_BATTLE_CP battle.refresh L0456 before default-tip-fallback")
			tip = String(GameData.stage(stage.id).get("tip", ""))
			print("WEB_BATTLE_CP battle.refresh L0456 after default-tip-fallback")
		print("WEB_BATTLE_CP battle.refresh L0457 before default-tip-display")
		_text_label.text = OdLocale.text(tip) if not tip.is_empty() else OdLocale.text("Kéo để xếp đội · Chạm để xem chiêu")
		print("WEB_BATTLE_CP battle.refresh L0457 after default-tip-display")

	# Luật của các mode riêng có trong dữ liệu, không đánh đổi hướng dẫn chiến dịch.
	if _selected < 0 and stage.get("mode", "") in ["tower", "weekly"]:
		print("WEB_BATTLE_CP battle.refresh L0461 before mode-tip")
		_text_label.text = str(stage.get("tip", _text_label.text))
		print("WEB_BATTLE_CP battle.refresh L0461 after mode-tip")
	print("WEB_BATTLE_CP battle.refresh L0462 before refresh-coach")
	_refresh_coach()
	print("WEB_BATTLE_CP battle.refresh L0462 after refresh-coach")
	print("WEB_BATTLE_CP battle.refresh L0463 before sync-learning-cue")
	_sync_learning_cue()
	print("WEB_BATTLE_CP battle.refresh L0463 after sync-learning-cue")


## Only a passive setup cue; no legal-cell/coach overlay is changed.
func _sync_learning_cue() -> void:
	print("WEB_BATTLE_CP battle.cue L0467 after enter")
	if not is_instance_valid(_learning_row):
		print("WEB_BATTLE_CP battle.cue L0469 before missing-row-return")
		return
	print("WEB_BATTLE_CP battle.cue L0470 before hide-learning-row")
	_learning_row.hide()
	print("WEB_BATTLE_CP battle.cue L0470 after hide-learning-row")
	if mode != Mode.SETUP or _practice or coach_step >= 0 or _selected >= 0 or board.card.visible \
			or not stage.get("id") is int or TacticalCue.describe(stage.id, stage).is_empty():
		print("WEB_BATTLE_CP battle.cue L0473 before inactive-cue-return")
		return
	if stage.id == 8:
		# Existing hold clock already shows the goal and target duration. Retain exact authored tip.
		print("WEB_BATTLE_CP battle.cue L0476 before hold-text")
		_text_label.text = OdLocale.text(GameData.stage(8).tip)
		print("WEB_BATTLE_CP battle.cue L0476 after hold-text")
	print("WEB_BATTLE_CP battle.cue L0477 before learning-index")
	var at := _learning_row.get_index()
	print("WEB_BATTLE_CP battle.cue L0477 after learning-index")
	print("WEB_BATTLE_CP battle.cue L0478 before learning-remove-child")
	remove_child(_learning_row)
	print("WEB_BATTLE_CP battle.cue L0478 after learning-remove-child")
	print("WEB_BATTLE_CP battle.cue L0479 before learning-queue-free")
	_learning_row.queue_free()
	print("WEB_BATTLE_CP battle.cue L0479 after learning-queue-free")
	print("WEB_BATTLE_CP battle.cue L0480 before learning-create")
	_learning_row = TacticalCue.make(stage.id, sim)
	print("WEB_BATTLE_CP battle.cue L0480 after learning-create")
	print("WEB_BATTLE_CP battle.cue L0481 before learning-add-child")
	add_child(_learning_row)
	print("WEB_BATTLE_CP battle.cue L0481 after learning-add-child")
	print("WEB_BATTLE_CP battle.cue L0482 before learning-move-child")
	move_child(_learning_row, at)
	print("WEB_BATTLE_CP battle.cue L0482 after learning-move-child")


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
		if unit.shell_plates > 0:
			detail = OdLocale.text("Giáp nung %d mảnh: mỗi chiêu gây sát thương phá một mảnh, vỡ hết mới đánh đủ lực.", unit.shell_plates)
		board.show_card("%s · %s" % [OdLocale.text(unit.name), reach], OdLocale.text(detail), false)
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
		formation_changed.emit(formation)
	if coach_step >= 0 and coach_step < 2:
		if previous != formation:
			_coach_moved = true
			if coach_step == 1:
				coach_step = 2
		elif _selected >= 0:
			coach_step = 2 if _coach_moved else 1
	_refresh_setup()


func reset_formation() -> void:
	formation = DEFAULT_CELLS.slice(0, squad.size())
	_selected = -1
	formation_changed.emit(formation)
	_refresh_setup()


func start() -> void:
	if coach_step >= 0 and coach_step < 2:
		return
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
	_text_label.text = OdLocale.text("Thanh vàng (lượt) đầy → cún tự đánh.")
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


func set_speed(value: int) -> void:
	speed = value
	for key: int in speed_buttons:
		UiTheme.set_gold(speed_buttons[key], key == value)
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
	if steps > 0:
		_update_status()
	if not sim.outcome.is_empty() and _queue.is_empty() and _hold_left <= 0.0:
		_end_fight()


## Một nhịp luật: cộng thanh cho bản hiển thị và xếp sự kiện mới vào hàng chờ.
func step_sim() -> void:
	sim.step()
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
	var played := Director.play(board, event, speed)
	_hold_left = played.beat
	if played.skill != "":
		board.show_skill(int(event.actor), played.skill, maxf(700.0 / speed, 350.0))
		_text_label.text = Texts.live_description(played.skill)
	if event.kind == "scare":
		_text_label.text = OdLocale.text("Cú dọa làm cún lùi!")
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
	if stage.goal == "hold":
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
	result_panel.replay_pressed.connect(start)
	result_panel.formation_pressed.connect(enter_setup)
	result_panel.list_pressed.connect(func() -> void: left.emit())
	result_panel.home_pressed.connect(_leave_result)
	_overlay_host.add_child(result_panel)


func _leave_result() -> void:
	if result_route == "campaign" and not result_home.get_connections().is_empty():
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
