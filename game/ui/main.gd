extends Control
## Màn gốc: danh sách màn <-> trận, và bản lưu.

const UiTheme := preload("res://ui/ui_theme.gd")
const StageList := preload("res://ui/stage_list.gd")
const BattleScreen := preload("res://ui/battle_screen.gd")
const BenchScreen := preload("res://ui/bench_screen.gd")
const NOTICES := {
	"recovered": "Bản lưu chính bị lỗi, đã dùng bản dự phòng.",
	"unreadable": "Không đọc được bản lưu. Đang chơi từ đầu.",
	"blocked": "Bản lưu đang bị khóa. Lần chơi này chưa được lưu, hãy đóng rồi mở lại game.",
	"newer": "Bản lưu từ phiên bản mới hơn. Lần chơi này không ghi đè.",
}

## Đổi trước khi thêm vào cây, để kiểm tra không đụng bản lưu thật.
var save_directory: String = "user://save"
var store: SaveStore
var state: Dictionary
var stage_list: StageList
var battle: BattleScreen
var bench: BenchScreen
## "Đo máy" chỉ có ở bản debug.
var bench_enabled: bool = OS.is_debug_build()
var toast: Label

var _margin: MarginContainer
var _toast_left: float = 0.0


func _ready() -> void:
	theme = UiTheme.make()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().quit_on_go_back = false
	store = SaveStore.new(save_directory)
	state = store.load_state()
	var background := ColorRect.new()
	background.color = UiTheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	toast = UiTheme.label("", 14, UiTheme.GOLD_INK, true)
	toast.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.GOLD))
	toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 10
	toast.visible = false
	add_child(toast)
	show_list()


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		toast.visible = _toast_left > 0.0


func show_toast(text: String) -> void:
	toast.text = text
	toast.visible = true
	_toast_left = 4.0


func _apply_safe_area() -> void:
	var insets := [8.0, 8.0, 8.0, 8.0]  # trái, trên, phải, dưới
	if OS.has_feature("mobile"):
		var window := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var unit := get_viewport_rect().size.x / window.x
		insets[0] += maxf(0.0, safe.position.x) * unit
		insets[1] += maxf(0.0, safe.position.y) * unit
		insets[2] += maxf(0.0, window.x - safe.end.x) * unit
		insets[3] += maxf(0.0, window.y - safe.end.y) * unit
	var names := ["margin_left", "margin_top", "margin_right", "margin_bottom"]
	for i: int in 4:
		_margin.add_theme_constant_override(names[i], int(insets[i]))


func _clear_screen() -> void:
	for child: Node in _margin.get_children():
		_margin.remove_child(child)
		child.queue_free()
	stage_list = null
	battle = null
	bench = null


func show_list() -> void:
	_clear_screen()
	if store.last_load_status == "blocked":
		state = store.load_state()
	stage_list = StageList.new()
	_margin.add_child(stage_list)
	stage_list.build(state.cleared, NOTICES.get(store.last_load_status, ""), bench_enabled)
	stage_list.stage_chosen.connect(open_stage)
	stage_list.bench_chosen.connect(open_bench)


func open_bench() -> void:
	if not bench_enabled:
		return
	_clear_screen()
	bench = BenchScreen.new()
	_margin.add_child(bench)
	bench.closed.connect(show_list)


func open_stage(stage_id: String) -> void:
	var stage := StageCatalog.get_stage(stage_id)
	if stage.is_empty():
		return
	_clear_screen()
	battle = BattleScreen.new()
	_margin.add_child(battle)
	var formation: Array[int] = []
	formation.assign(state.formation)
	battle.build(stage, formation, int(state.speed), self)
	battle.left.connect(show_list)
	battle.formation_changed.connect(func(cells: Array[int]) -> void: state.formation = cells.duplicate())
	battle.speed_changed.connect(func(value: int) -> void: state.speed = value)
	battle.fight_finished.connect(_on_fight_finished)


func _on_fight_finished(result: Dictionary) -> void:
	state.battles = int(state.battles) + 1
	if result.outcome == "won" and not String(result.stageId) in state.cleared:
		state.cleared.append(String(result.stageId))
	save_now()


func save_now() -> void:
	var error := store.save_state(state)
	if error == ERR_UNAVAILABLE:
		show_toast("Bản lưu thuộc phiên bản mới hơn, lần này không ghi đè.")
	elif error == ERR_BUSY:
		show_toast(NOTICES.blocked)
	elif error != OK:
		show_toast("Không lưu được tiến trình.")
		push_warning("Không ghi được bản lưu: %s" % error_string(error))


func go_back() -> void:
	if bench != null:
		bench.go_back()
	elif battle != null:
		battle.go_back()
	else:
		save_now()
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (battle != null or bench != null):
		go_back()


func _notification(what: int) -> void:
	if store == null:
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			if battle != null and battle.mode == BattleScreen.Mode.FIGHT:
				battle.set_paused(true)
			save_now()
		NOTIFICATION_WM_CLOSE_REQUEST:
			save_now()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()
