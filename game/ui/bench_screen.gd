extends Control
## Đo máy (chỉ bản debug): đánh lại liên tục ở ×4 bằng màn trận thật rồi báo cáo.
## Không nối tín hiệu lưu, nên không đụng tiến trình của người chơi.

signal closed

const UiTheme := preload("res://ui/ui_theme.gd")
const BattleScreen := preload("res://ui/battle_screen.gd")
const SpriteDb := preload("res://ui/sprite_db.gd")
const FrameStats := preload("res://ui/frame_stats.gd")
var report_path: String = "user://frame_report.txt"
const DURATIONS_MIN: Array[int] = [1, 10]
## Bảng kết quả hiện chừng này rồi sang trận kế.
const RESULT_HOLD_USEC := 500000

var running: bool = false
var fights: int = 0
var stats: FrameStats
var battle: BattleScreen
var report: String = ""
var duration_buttons: Dictionary = {}
var close_button: Button

var _limit_usec: int = 0
var _last_usec: int = 0
var _result_usec: int = 0
var _shown_second: int = -1
var _memory_start: int = 0
var _stage_index: int = 0
var _timer_label: Label
## Trận nào, giây thứ mấy có khung tệ nhất.
var _fight_start_usec: int = 0
var _worst_fight: int = 0
var _worst_at_usec: int = 0
var _margin: MarginContainer
var _result_host: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show_menu()


func _clear() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	battle = null


func _column() -> VBoxContainer:
	var background := ColorRect.new()
	background.color = UiTheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.add_child(UiTheme.label("Đo máy", 24, UiTheme.GOLD, true))
	return column


func _show_menu() -> void:
	_clear()
	var column := _column()
	var info := UiTheme.label("Đánh liên tục ở ×4 và đo thời gian từng khung. Không tính vào tiến trình chơi.", 14, UiTheme.MUTED)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(info)
	for minutes: int in DURATIONS_MIN:
		var node := UiTheme.button(OdLocale.text("Đo %d phút", minutes), start.bind(minutes * 60.0))
		duration_buttons[minutes] = node
		column.add_child(node)
	close_button = UiTheme.button("Lùi", func() -> void: closed.emit())
	UiTheme.icon_only(close_button, "back", "Lùi")
	column.add_child(close_button)


func start(seconds: float) -> void:
	_clear()
	_stage_index = 0
	fights = 0
	stats = FrameStats.new()
	_limit_usec = int(seconds * 1000000.0)
	_last_usec = 0
	_result_usec = 0
	_shown_second = -1
	_preload_all()
	_memory_start = OS.get_static_memory_usage()
	DisplayServer.screen_set_keep_on(true)

	var background := ColorRect.new()
	background.color = UiTheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(host)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(margin)
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin = margin
	_result_host = overlay
	_next_fight()
	host.add_child(overlay)

	# Chặn chạm vào trận; chỉ còn nút dừng.
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(blocker)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	add_child(bar)
	_timer_label = UiTheme.label("Đang đo", 16, UiTheme.GOLD, true)
	_timer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.PANEL, UiTheme.GOLD, 2))
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_child(_timer_label)
	bar.add_child(strip)
	bar.add_child(UiTheme.button("Dừng đo", finish, Vector2(96, 50)))
	running = true


## Nạp hết hình trước khi bắt đầu tính giờ.
func _preload_all() -> void:
	for dog: Dictionary in GameData.dogs():
		SpriteDb.get_art(String(dog.art))
	for foe: Dictionary in GameData.data().foes.foes:
		SpriteDb.get_art(String(foe.art))


func _next_fight() -> void:
	if battle != null:
		_margin.remove_child(battle)
		battle.queue_free()
	battle = BattleScreen.new()
	_margin.add_child(battle)
	var n := _stage_index % GameData.stage_count() + 1
	battle.build(Progression.stage_for_battle(n), [] as Array[int], squad_for(_stage_index), Progression.foe_pm(n),
			4, _result_host)
	_stage_index += 1
	battle.start()
	_fight_start_usec = Time.get_ticks_usec()


## Đội xoay vòng qua các cún, cấp 20, để mọi chiêu và hiệu ứng đều được đo.
static func squad_for(index: int) -> Array[Dictionary]:
	var team: Array = []
	for i: int in 5:
		team.append(GameData.DOG_IDS[(index * 5 + i) % GameData.DOG_IDS.size()])
	var slots := {"collar": 5, "vest": 5, "band": 5, "paws": 5}
	var squad: Array[Dictionary] = []
	for id: String in team:
		var unit := Progression.build_unit(id, {"level": 20, "star": 2, "gear": {}}, slots, team)
		# Explicit synthetic ownership for the debug exhibition, never a Player/save.
		unit.loaned = false
		squad.append(unit)
	return squad


func _process(_delta: float) -> void:
	if not running:
		return
	var now := Time.get_ticks_usec()
	if _last_usec > 0:
		if now - _last_usec > stats.worst_usec:
			_worst_fight = _stage_index
			_worst_at_usec = now - _fight_start_usec
		stats.add(now - _last_usec)
	_last_usec = now
	if battle.mode == BattleScreen.Mode.RESULT:
		if _result_usec == 0:
			_result_usec = now
			fights += 1
		elif now - _result_usec >= RESULT_HOLD_USEC:
			_result_usec = 0
			_next_fight()
	if stats.total_usec >= _limit_usec:
		finish()
		return
	var left := (_limit_usec - stats.total_usec) / 1000000
	if left != _shown_second:
		_shown_second = left
		_timer_label.text = OdLocale.text("Đang đo · còn %d:%02d", [left / 60, left % 60])


func finish() -> void:
	if not running:
		return
	running = false
	DisplayServer.screen_set_keep_on(false)
	report = _make_report()
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	var saved := file != null and file.store_string(report)
	if file != null:
		file.close()
	_clear()
	var column := _column()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var text := UiTheme.label(report, 14)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(text)
	var where := UiTheme.label(OdLocale.text("Đã ghi %s", report_path) if saved else "Không ghi được tệp báo cáo.", 13, UiTheme.MUTED)
	column.add_child(where)
	close_button = UiTheme.button("Đóng", func() -> void: closed.emit())
	column.add_child(close_button)


## Không có mã thiết bị hay dữ liệu cá nhân.
func _make_report() -> String:
	var lines: Array[String] = [
		"OverDogs: đo khung hình (bản debug)",
		"Godot: %s" % Engine.get_version_info().string,
		"Hệ điều hành: %s" % OS.get_name(),
		"GPU: %s" % RenderingServer.get_video_adapter_name(),
		"Thời lượng chọn: %.0f giây" % (_limit_usec / 1000000.0),
		"Đã đo: %.1f giây%s" % [stats.total_usec / 1000000.0, "" if stats.total_usec >= _limit_usec else " (dừng sớm)"],
		"Số khung: %d" % stats.frames,
		"Khung <= 33,3 ms: %.2f%%" % stats.smooth_percent(),
		"Trung vị: %.1f ms" % (stats.percentile_usec(50) / 1000.0),
		"p95: %.1f ms" % (stats.percentile_usec(95) / 1000.0),
		"Khung tệ nhất: %.1f ms" % (stats.worst_usec / 1000.0),
		"Khung tệ nhất ở trận %d, %.2f giây sau khi trận mở" % [_worst_fight, _worst_at_usec / 1000000.0],
		"Số trận đánh xong: %d" % fights,
		"Bộ nhớ tĩnh đầu: %.1f MB" % (_memory_start / 1048576.0),
		"Bộ nhớ tĩnh cuối: %.1f MB" % (OS.get_static_memory_usage() / 1048576.0),
	]
	return "\n".join(lines) + "\n"


## Đang đo: dừng và xem báo cáo. Ngoài ra: đóng.
func go_back() -> void:
	if running:
		finish()
	else:
		closed.emit()


func _notification(what: int) -> void:
	# Không tính quãng app bị treo nền vào thời gian khung.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		_last_usec = 0
