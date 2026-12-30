extends Control
## Màn gốc: bản lưu, chuyển màn, hộp thoại, âm thanh và thưởng sau trận.

const YardDisplay := preload("res://ui/i18n/yard_display.gd")
const UiTheme := preload("res://ui/ui_theme.gd")
const BattleScreen := preload("res://ui/battle_screen.gd")
const BenchScreen := preload("res://ui/bench_screen.gd")
const LossHint := preload("res://meta/loss_hint.gd")
const RecoveryGuide := preload("res://meta/recovery_guide.gd")
const PlayLog := preload("res://meta/play_log.gd")
const Challenges := preload("res://meta/challenges.gd")
## Mỗi khung dành tối đa chừng này cho việc tìm gợi ý.
const HINT_SLICE := 6000
const STRIP := 56
const SCREENS := {
	"recovery": preload("res://ui/screens/recovery.gd"),
	"daily": preload("res://ui/screens/daily.gd"),
	"shop": preload("res://ui/screens/shop.gd"),
	"intro": preload("res://ui/screens/intro.gd"),
	"home": preload("res://ui/screens/home.gd"),
	"map": preload("res://ui/screens/map.gd"),
	"tower": preload("res://ui/screens/tower.gd"),
	"expedition": preload("res://ui/screens/expedition.gd"),
	"tower_reward": preload("res://ui/screens/tower_reward.gd"),
	"weekly": preload("res://ui/screens/weekly.gd"),
	"dogs": preload("res://ui/screens/dogs.gd"),
	"dog": preload("res://ui/screens/dog.gd"),
	"bag": preload("res://ui/screens/bag.gd"),
	"team": preload("res://ui/screens/team.gd"),
	"reward": preload("res://ui/screens/reward.gd"),
	"photo": preload("res://ui/screens/photo.gd"),
	"settings": preload("res://ui/screens/settings.gd"),
}
const NOTICES := {
	"recovered": "Bản lưu chính bị lỗi, đã dùng bản dự phòng.",
	"unreadable": "Không đọc được bản lưu. Đang chơi từ đầu.",
	"blocked": "Bản lưu đang bị khóa. Lần chơi này chưa được lưu, hãy đóng rồi mở lại game.",
	"newer": "Bản lưu từ phiên bản mới hơn. Lần chơi này không ghi đè.",
}

## Đổi trước khi thêm vào cây, để kiểm tra không đụng bản lưu thật.
var save_directory: String = "user://save"
## Ngày theo máy; kiểm tra thay được.
var today: Callable = func() -> String: return Time.get_date_string_from_system()
## Mốc tuần tính UTC, tách khỏi ngày địa phương và có thể tiêm đồng hồ khi test.
var week_clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())
var store: SaveStore
## Chỉ dùng cho kiểm tra: tệp bị khóa ngay từ lần đọc đầu.
var blocked_at_start: String = ""
var state: Dictionary
var player: Player
var screen: Control
var screen_name: String = ""
## A replay is presentation only: no campaign signals, save writes or telemetry.
var practice_lesson := false
var battle: BattleScreen
var bench: BenchScreen
var overlay: Control
## "Đo máy" chỉ có ở bản debug.
var bench_enabled: bool = OS.is_debug_build()
var toast: Label
## Công cụ cho buổi chơi thử (nhật ký, "Người chơi mới") chỉ có ở bản debug.
var playtest_enabled: bool = OS.is_debug_build() or OS.has_feature("web_playtest")
## Trống thì theo chỗ lưu: user://playtest, hoặc thư mục con khi kiểm tra.
var playtest_directory: String = ""
var play_log: PlayLog
## Số lần đổi chỗ trước khi bấm bắt đầu.
var _moves: int = 0
## Giữ số lần đổi chỗ của lượt đang đánh cho dòng kết quả, kể cả khi chuẩn bị lượt sau.
var _attempt_moves: int = 0
var _quest_started_day := ""
var _restoration_launch: DogBattle
var _quit_logged: bool = false
## "" đã lưu; "failed" ghi lỗi, thử lại được; "conflict" cửa sổ khác đã ghi.
var unsaved: String = ""
var save_button: Button
var hint: LossHint
var _lost_stage: int = 0
var _losses: int = 0
var _hint_shown: bool = false
var _recovery_losses: int = 0
## Volatile-only recovery route: never serialized in state.
var _recovery: Dictionary = {}

var _host: Control
var _toast_tween: Tween
var _toast_left: float = 0.0
## Thưởng chờ hiện sau khi rời trận.
var _pending: Array[Dictionary] = []
## Display-only receipts deferred from a completed campaign battle. Keep these
## across new fights/modes until the player views them; never grant them again.
var _yard_receipts: Array[Dictionary] = []
var _tower_pending: Dictionary = {}
var _weekly_result: Dictionary = {}
var _weekly_ids: Array[String] = []
## Only the sim created by a real Start on this expedition screen may claim.
var _expedition_launch: DogBattle
## Session-only display receipt. The Player watermark/wallet are the sole authority.
var _expedition_receipt: Dictionary = {}
var _music: AudioStreamPlayer
var _sound: AudioStreamPlayer
var _track: String = ""


func _ready() -> void:
	theme = UiTheme.make()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().quit_on_go_back = false
	get_tree().auto_accept_quit = false
	var background := ColorRect.new()
	background.color = UiTheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.clip_contents = true
	add_child(_host)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -8.0
	add_child(_music)
	_sound = AudioStreamPlayer.new()
	add_child(_sound)
	toast = UiTheme.label("", 14, UiTheme.PRIMARY_INK, true)
	toast.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.PRIMARY))
	toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 200
	# Dưới hàng tiêu đề để không che tên màn.
	toast.offset_top = 52
	toast.offset_bottom = 52
	toast.visible = false
	add_child(toast)
	save_button = UiTheme.button("", retry_save, Vector2(0, STRIP - 4))
	save_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 4)
	save_button.add_theme_font_size_override("font_size", 14)
	UiTheme.set_gold(save_button, true)
	save_button.clip_text = true
	save_button.z_index = 150
	save_button.visible = false
	add_child(save_button)
	resized.connect(_fit_column)
	_fit_column()
	if playtest_directory == "":
		playtest_directory = "user://playtest" if save_directory == "user://save" \
				else save_directory.path_join("playtest")
	play_log = PlayLog.new(playtest_directory, playtest_enabled)
	play_log.begin()
	store = SaveStore.new(save_directory)
	store.blocked_file = blocked_at_start
	_load()
	start()


func _load() -> void:
	_recovery.clear()
	_recovery_losses = 0
	# Session receipts describe the current in-memory run only. The saved wallet,
	# inventory and unread story flags remain authoritative after a reload.
	_pending.clear()
	_yard_receipts.clear()
	state = store.load_state()
	player = Player.new(state.player, today)
	player.acted.connect(func(kind: String, detail: Dictionary) -> void: play_log.event(kind, detail))
	_set_unsaved("")
	var played: int = player.state.played
	# Màn đã qua ở bản cũ: nhận một lần duy nhất.
	if not state.player.imported:
		player.import_legacy(state.cleared)
		state.player.imported = true
	player.refresh_day()
	apply_sound()
	# Ngày chơi mới phải được nhớ dù người chơi không làm gì rồi thoát.
	if player.state.played != played and player.state.claimed > 0:
		save_now.call_deferred()


## Lần đầu thì đặt tên, còn lại về sân.
func start() -> void:
	var stories := player.unseen_stories()
	if player.state.claimed == 0:
		go("intro")
	elif not stories.is_empty():
		go("reward", {"stories": stories})
	elif not player.unseen_epilogues().is_empty():
		go("reward", {"epilogue_only": true})
	else:
		go("home")
	if store.last_load_status == "blocked":
		# Không cho chơi trên bản trống: thứ kiếm được sẽ không lưu nổi.
		popup("Chưa đọc được bản lưu", [], [["Thử lại", func() -> void:
			_load()
			start(), true]])
		overlay.set_meta("locked", true)
	if NOTICES.has(store.last_load_status):
		show_toast(NOTICES[store.last_load_status])


## Cửa sổ rộng (máy tính): giữ khung dọc ở giữa.
func _fit_column() -> void:
	var width := minf(size.x, maxf(360.0, size.y * 9.0 / 16.0))
	var side := floorf((size.x - width) / 2.0)
	for node: Control in [_host, toast, save_button]:
		var margin := 0.0 if node == _host else 8.0
		node.offset_left = side + margin
		node.offset_right = -side - margin


func _process(delta: float) -> void:
	_run_hint()
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_show_toast_on("")


## Thông báo nằm vào chỗ dành riêng của màn; màn trận thì dùng dải trên cùng.
func _show_toast_on(text: String) -> void:
	var slot: Label = screen.toast_label if screen != null else null
	toast.visible = slot == null and text != ""
	toast.text = text
	if slot != null:
		slot.text = text
		slot.visible = text != ""



func _set_unsaved(kind: String) -> void:
	unsaved = kind
	save_button.visible = kind != ""
	save_button.text = OdLocale.text("Game đang mở ở cửa sổ khác · Tải lại" if kind == "conflict" else "Chưa lưu được · Thử lại")
	_host.offset_top = STRIP if kind != "" else 0
	if screen != null and screen.money_label != null:
		screen.refresh_money()


## Thử ghi lại thứ đang giữ trong bộ nhớ; cửa sổ khác đã ghi thì đọc bản đó.
func retry_save() -> void:
	if unsaved == "conflict":
		_load()
		start()
		return
	if screen_name == "team" and screen != null and screen.save_refused:
		screen.retry_draft()
		return
	if save_now() == OK and screen != null:
		go(screen_name, screen.args)


func show_toast(text: String) -> void:
	_show_toast_on(OdLocale.text(text))
	_toast_left = 4.5
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	var banner: Label = screen.toast_label if screen != null and screen.toast_label != null else toast
	_toast_tween = banner.create_tween().set_parallel()
	_toast_tween.tween_property(banner, "offset_top", 58.0, 0.22).from(34.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(banner, "modulate:a", 1.0, 0.14).from(0.25)
	_toast_tween.tween_property(banner, "modulate:a", 0.0, 0.28).set_delay(4.2)


func toast_text() -> String:
	if screen != null and screen.toast_label != null:
		return screen.toast_label.text if screen.toast_label.visible else ""
	return toast.text if toast.visible else ""


## Lề an toàn: trái, trên, phải, dưới.
func insets() -> Array:
	var out := [8.0, 8.0, 8.0, 8.0]
	if OS.has_feature("mobile"):
		var window := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var unit := get_viewport_rect().size.x / window.x
		out[0] += maxf(0.0, safe.position.x) * unit
		out[1] += maxf(0.0, safe.position.y) * unit
		out[2] += maxf(0.0, window.x - safe.end.x) * unit
		out[3] += maxf(0.0, window.y - safe.end.y) * unit
	return out


# --- Mở khóa từng bước ---

func unlocked(feature: String) -> bool:
	var p: Dictionary = player.state
	match feature:
		"level":
			return p.claimed >= 1
		"chest":
			return p.claimed >= 2
		"meals":
			return p.claimed >= 3
		"team":
			return not p.dogs.is_empty()
		"photo":
			return p.claimed >= 5
		"tower":
			return p.claimed >= Challenges.TOWER_GATE
		"weekly":
			return p.claimed >= Challenges.WEEKLY_GATE
		"expedition":
			return player.expedition_available()
		"gear":
			return not p.bag.is_empty() or p.dogs.values().any(func(d: Dictionary) -> bool: return not d.gear.is_empty())
		"sets":
			return has_pair()
		"stars":
			return p.shards.values().any(func(v: int) -> bool: return v >= 10) \
					or p.dogs.values().any(func(d: Dictionary) -> bool: return d.star > 1)
	return true


## Đã có hai món khác ô của cùng một bộ chưa.
func has_pair() -> bool:
	var slots := {}
	var owned: Array[String] = []
	for key: String in player.state.bag:
		owned.append(key.get_slice(":", 0))
	for dog: Dictionary in player.state.dogs.values():
		for worn: Dictionary in dog.gear.values():
			owned.append(worn.item)
	for id: String in owned:
		var item := GameData.item(id)
		var seen: Dictionary = slots.get_or_add(item.set, {})
		seen[item.slot] = true
		if seen.size() >= 2:
			return true
	return false


# --- Chuyển màn ---

# A paused campaign Setup is kept alive only behind its own Team editor.
# Back restores the exact unsaved local layout (including benched dogs);
# explicit Save, or any other navigation, discards it normally.
var _team_setup_host: Control
var _team_setup_board: Control

func _clear_screen(keep_team_setup: bool = false) -> void:
	_restoration_launch = null
	_expedition_launch = null
	_expedition_receipt.clear()
	close_popup()
	_toast_left = 0.0
	toast.visible = false
	for child: Node in _host.get_children():
		if keep_team_setup and child == _team_setup_host: continue
		_host.remove_child(child)
		child.queue_free()
	if not keep_team_setup:
		_team_setup_host = null
		_team_setup_board = null
	screen = null
	screen_name = ""
	battle = null
	bench = null
	hint = null


func go(name: String, args: Dictionary = {}) -> void:
	var recovery_expired := false
	if not _recovery.is_empty() and name not in ["recovery","dog","dogs","bag"]:
		_recovery.clear()
	if name == "recovery" and not recovery_valid():
		_recovery.clear()
		name = "map"
		args = {}
		recovery_expired = true
	if name in ["tower", "tower_reward"] and not unlocked("tower"):
		return
	if name == "expedition" and not unlocked("expedition"):
		return
	if name == "weekly":
		if not unlocked("weekly"):
			return
		args = args.duplicate(true)
		args.week = current_week()
	if name == "shop" and not unlocked("chest"):
		return
	if name == "daily":
		if not unlocked("chest") or player.state.played < 2:
			return
		args = {"ledger": player.daily_status(), "feedback": args.get("feedback","")}
	var keep_setup: bool = name == "team" and args.has("stage") and battle != null and screen_name == "battle" and battle.stage.id == args.stage and battle.mode == BattleScreen.Mode.SETUP
	if keep_setup:
		_team_setup_host = battle.get_parent()
		_team_setup_board = battle
		_team_setup_host.hide()
		_team_setup_host.process_mode = Node.PROCESS_MODE_DISABLED
	_clear_screen(keep_setup)
	# App có thể vẫn mở qua ngày mới. Cập nhật đàn trước khi dựng sân/bản đồ;
	# không đợi người chơi mở rương hay đánh lại mới lưu ngày chơi mới.
	var quiet_lesson := practice_lesson
	if name == "home":
		practice_lesson = false
	if not quiet_lesson and name in ["home", "map"]:
		var previous_day: String = player.state.day
		player.refresh_day()
		if player.state.day != previous_day and player.state.claimed > 0:
			save_now()
	screen_name = name
	if not quiet_lesson:
		play_log.event("screen", {"name": name})
	screen = SCREENS[name].new()
	_host.add_child(screen)
	screen.setup(self, args)
	if name == "shop":
		screen.exchange_requested.connect(_exchange_from_panel.bind(screen))
	if name == "weekly":
		screen.fight_requested.connect(open_weekly)
	if name == "daily":
		screen.claim_requested.connect(_claim_daily_from_panel.bind(String(args.ledger.get("day",""))))
		screen.fight_requested.connect(go.bind("map"))
	# Keep one continuous theme while browsing the yard, its pack, and equipment.
	# The calmer original yard cue stays on the welcome and photo screens.
	music("yard" if name in ["intro", "photo"] else "map")
	if recovery_expired:
		show_toast("Đội hoặc màn đã đổi. Hãy xếp đội lại trên bản đồ.")


func _exchange_from_panel(offer: Dictionary, source: Control) -> void:
	# Refuse stale duplicate input from a panel being replaced or a save error.
	if screen_name != "shop" or not is_instance_valid(source) or screen != source or unsaved != "":
		return
	var arguments: Dictionary = source.args.duplicate(true)
	arguments.dog = source.selected
	var result := player.exchange_reward(offer)
	if not result.ok:
		arguments.feedback = OdLocale.text(Player.REASONS.get(result.reason,"Chưa đổi được."))
	else:
		var status := save_now()
		arguments.feedback = (OdLocale.text("Đã đổi %d đá rèn",offer.gain) if offer.kind=="stone" else
				OdLocale.text("Đã đổi 1 mảnh %s",player.dog_name(offer.dog))) if status==OK else OdLocale.text("Quà đang giữ trong bộ nhớ. Bấm Thử lại để lưu.")
	go("shop", arguments)


func _claim_daily_from_panel(kind: String, displayed_day: String) -> void:
	var got := player.claim_daily(kind, displayed_day)
	if not got.ok:
		go("daily", {"feedback": OdLocale.text(Player.REASONS.get(got.reason, "Chưa nhận được quà."))})
		return
	var status := save_now()
	var r: Dictionary = got.reward
	var msg := OdLocale.text("Đã nhận %s cơm · %s đá", [Player.group(r.rice),Player.group(r.stone)])
	if int(r.coins) > 0: msg += OdLocale.text(" · %d xu", int(r.coins))
	if not r.shards.is_empty(): msg += OdLocale.text(" · %d mảnh %s", [r.shards[player.state.focus], player.dog_name(player.state.focus)])
	go("daily", {"feedback": msg if status==OK else OdLocale.text("Quà đang giữ trong bộ nhớ. Bấm Thử lại để lưu.")})


func open_bench() -> void:
	if not bench_enabled:
		return
	_clear_screen()
	music("")
	bench = BenchScreen.new()
	_host.add_child(bench)
	bench.closed.connect(go.bind("settings"))


## Không mở đường mới chỉ từ mốc đoạn kết còn ở bộ nhớ chưa lưu.
func max_open_stage() -> int:
	var next := player.max_open_stage()
	if unsaved != "":
		if player.state.claimed <= Player.CORE_STAGE_COUNT:
			return mini(next, Player.CORE_STAGE_COUNT)
		if player.state.claimed == Player.SPACE_STAGE_COUNT:
			return mini(next, Player.SPACE_STAGE_COUNT)
		if player.state.claimed == 86: return mini(next,86)
		if player.state.claimed == 90: return mini(next,90)
	return next


## The first lesson opens the actual map. A replay is never a campaign attempt.
func open_lesson_map(replay: bool) -> void:
	practice_lesson = replay
	go("map", {"stage": 1, "lesson": true})


func open_lesson_setup() -> void:
	if not practice_lesson:
		open_stage(1)
		return
	_show_battle(Progression.stage_for_battle(1), player.squad_for_stage(1), Progression.foe_pm(1))
	battle.enable_first_fight_coach(true)
	battle.result_route = "practice"
	battle.team_button.hide()
	battle.left.connect(go.bind("home"))
	# Do not connect campaign speed, formation, quest, telemetry or reward handlers.


## Vào trận màn n (đã mở khóa).
## Read only the actual paused Setup; never put transient encounters in saves.
func team_setup_cells(n: int) -> Dictionary:
	var positions := {}
	if is_instance_valid(_team_setup_board) and _team_setup_board.stage.id == n:
		for i: int in _team_setup_board.squad.size():
			positions[str(_team_setup_board.squad[i].id)] = _team_setup_board.formation[i]
	return positions


func cancel_team_for_stage(n: int) -> void:
	if not is_instance_valid(_team_setup_board) or _team_setup_board.stage.id != n:
		open_stage(n)
		return
	_clear_screen(true)
	battle = _team_setup_board
	screen_name = "battle"
	_team_setup_host.process_mode = Node.PROCESS_MODE_INHERIT
	_team_setup_host.show()
	_team_setup_board = null
	_team_setup_host = null
	music("")


func open_stage(n: int) -> void:
	if n < 1 or n > max_open_stage():
		return
	_shelve_campaign_receipts()
	_tower_pending.clear()
	_show_battle(Progression.stage_for_battle(n), player.squad_for_stage(n), Progression.foe_pm(n), n==87 and player.state.claimed<87)
	if battle.stage.get("goal") == "relay" and "relay_roster_builder" in battle:
		battle.set("relay_roster_builder", func(ids: Array) -> Array[Dictionary]: return player.restoration_squad(n, ids))
	if n == 1 and player.state.claimed == 0:
		battle.enable_first_fight_coach()
	battle.left.connect(_leave_battle.bind(n))
	battle.result_home.connect(_campaign_result_home)
	battle.next_stage.connect(open_stage.bind(n + 1))
	battle.choose_team.connect(func() -> void:
		if _pending.is_empty():
			go("team", {"stage": n})
		else:
			_leave_battle(n))
	if n!=91: battle.formation_changed.connect(_on_formation)
	_moves = 0
	_attempt_moves = 0
	var last_cells := battle.formation.duplicate()
	battle.formation_changed.connect(func(cells: Array[int]) -> void:
		# Xếp lại khi đang ở đội hình mặc định không phải một lần đổi chỗ.
		if cells != last_cells:
			_moves += 1
			last_cells.assign(cells))
	battle.fight_started.connect(func() -> void:
		if n > Player.SPACE_STAGE_COUNT:
			_restoration_launch = battle.sim if player.restoration_attempt_matches(n, battle.sim) else null
			if n>=87 and n<=91:
				if _restoration_launch==null or (_restoration_launch.gate_receipt_consumed() if n==91 else _restoration_launch.supply_receipt_consumed()) or _restoration_launch.restoration_formation()!=battle.formation or DogBattle.check(battle.stage,battle.formation,battle.squad,battle.foe_pm)!="":
					_restoration_launch=null
					return
				# Saved M86 slots can touch a C15 crate. Adopt only the actual legal
				# launched formation, not a hypothetical preview/fallback.
				_on_formation(battle.formation)
		_quest_started_day = str(today.call())
		_attempt_moves = _moves
		_moves = 0
		play_log.event("stage_start", _fight_detail(n)))
	battle.speed_changed.connect(func(value: int) -> void: state.speed = value)
	battle.fight_finished.connect(_on_fight_finished.bind(n))


## Hai mode dùng cùng bộ dựng trận, mỗi mode có đường thưởng riêng.
func _show_battle(source_stage: Dictionary, squad: Array[Dictionary], foe_pm: int, source_supply_teach: bool = false) -> void:
	_recovery.clear()
	_clear_screen()
	music("")
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var names := ["margin_left", "margin_top", "margin_right", "margin_bottom"]
	var edges := insets()
	for i: int in 4:
		margin.add_theme_constant_override(names[i], int(edges[i]))
	_host.add_child(margin)
	screen_name = "battle"
	battle = BattleScreen.new()
	margin.add_child(battle)
	var formation: Array[int] = []
	formation.assign(state.formation)
	if source_stage.get("goal")=="supply_guard":
		battle.callv("build",[source_stage, formation, squad, foe_pm, int(state.speed), self, source_supply_teach])
	else:
		# Keep the expedition result overlay below the existing global save-retry strip.
		var overlay_host: Control = _host if source_stage.get("mode") == "expedition" else self
		battle.build(source_stage, formation, squad, foe_pm, int(state.speed), overlay_host)


func open_tower(floor_n: int) -> void:
	var source_stage := Challenges.tower_stage(player.state.claimed, player.state.tower_cleared, floor_n)
	if source_stage.is_empty():
		return
	_shelve_campaign_receipts()
	_tower_pending.clear()
	_show_battle(source_stage, player.tower_squad(), int(source_stage.foe_pm))
	battle.result_route = "tower"
	battle.left.connect(_leave_tower.bind(floor_n))
	battle.fight_started.connect(func() -> void: play_log.event("tower_start", {"floor": floor_n}))
	battle.fight_finished.connect(_on_tower_finished.bind(floor_n))
	# Không ghi formation/speed, meals, battles hoặc loss hint của chiến dịch.


func _on_tower_finished(result: Dictionary, floor_n: int) -> void:
	play_log.event("tower_win" if result.outcome == "won" else "tower_loss", {"floor": floor_n})
	if result.outcome != "won":
		return
	var receipt := player.claim_tower(battle.sim)
	if not receipt.ok:
		show_toast("Không nhận được biên nhận Tháp.")
		return
	if receipt.first_clear:
		_tower_pending = receipt
		save_now()


func _leave_tower(floor_n: int) -> void:
	if _tower_pending.is_empty():
		go("tower", {"floor": floor_n})
	else:
		var receipt := _tower_pending
		_tower_pending = {}
		go("tower_reward", {"floor": floor_n, "receipt": receipt})


func current_week() -> int:
	var value: Variant = week_clock.call() if week_clock.is_valid() else null
	if not (value is int or value is float) or not is_finite(value):
		return -1
	return Challenges.week_index(int(value))


## Chọn đúng tuần đang chơi và dùng nguyên bộ thông số đã được chuẩn hóa.
func open_weekly(week: int, ids: Array[String]) -> void:
	if not unlocked("weekly"):
		return
	if unsaved != "":
		show_toast("Lưu hoặc tải lại bản lưu trước khi đánh trùm tuần.")
		return
	var current := current_week()
	if week != current:
		go("weekly", {"selected": ids})
		show_toast("Tuần chơi đã đổi, hãy chọn lại trận.")
		return
	var source_stage := Challenges.weekly_stage(player.state.claimed, current)
	var squad := Challenges.weekly_squad(ids,player.owns_dom())
	if source_stage.is_empty() or squad.is_empty():
		return
	_shelve_campaign_receipts()
	_tower_pending.clear()
	_weekly_result = {}
	_weekly_ids.assign(ids)
	_show_battle(source_stage, squad, int(source_stage.foe_pm))
	battle.result_route = "weekly"
	battle.left.connect(_leave_weekly)
	battle.fight_started.connect(func() -> void: play_log.event("weekly_start", {"week": current}))
	battle.fight_finished.connect(_on_weekly_finished.bind(current))
	# Không đổi đội, vật phẩm, tốc độ, bữa ăn hoặc số trận của tuyến chính.


func _on_weekly_finished(result: Dictionary, started_week: int) -> void:
	play_log.event("weekly_win" if result.outcome == "won" else "weekly_loss", {"week": started_week})
	var receipt := player.claim_weekly(current_week(), battle.sim) if result.outcome == "won" else {}
	var entry := {"outcome": result.outcome, "week": started_week, "receipt": receipt}
	if receipt.get("first_clear", false):
		_weekly_result = entry
		save_now()
	elif not _weekly_result.get("receipt", {}).get("first_clear", false):
		_weekly_result = entry


func _leave_weekly() -> void:
	var args := {"selected": _weekly_ids.duplicate()}
	if not _weekly_result.is_empty():
		args.result = _weekly_result
	_weekly_result = {}
	go("weekly", args)


## Optional procedural route. No authored-stage claim/replay, formation, speed,
## campaign meal, quest, Tower or Weekly signals are connected here.
func open_expedition() -> void:
	if not unlocked("expedition"):
		return
	if unsaved != "":
		show_toast("Lưu hoặc tải lại trước khi tiếp tục viễn chinh.")
		return
	var source_stage: Dictionary = player.expedition_stage()
	var squad: Array[Dictionary] = player.expedition_squad()
	if source_stage.is_empty() or squad.is_empty():
		show_toast("Chưa có trận viễn chinh để bắt đầu.")
		return
	_shelve_campaign_receipts()
	_tower_pending.clear()
	_show_battle(source_stage, squad, int(source_stage.foe_pm))
	var encounter := battle
	encounter.result_route = "expedition"
	encounter.left.connect(func() -> void:
		if battle == encounter:
			go("expedition"))
	encounter.result_home.connect(func() -> void:
		if battle == encounter:
			go("home"))
	encounter.expedition_continue.connect(func() -> void:
		if battle == encounter and encounter.mode == BattleScreen.Mode.RESULT and encounter.result_expedition_can_continue:
			if unsaved.is_empty():
				open_expedition()
			else:
				show_toast("Lưu hoặc tải lại trước khi tiếp tục viễn chinh."))
	encounter.fight_started.connect(func() -> void:
		if battle == encounter and unsaved.is_empty() and encounter.mode == BattleScreen.Mode.FIGHT and encounter.sim != null and encounter.sim.tick == 0:
			_expedition_launch = encounter.sim
			play_log.event("expedition_start", {"wave": source_stage.wave}))
	encounter.fight_finished.connect(_on_expedition_finished.bind(encounter))


func _on_expedition_finished(result: Dictionary, encounter: BattleScreen) -> void:
	if battle != encounter or encounter.result_route != "expedition" or encounter.mode != BattleScreen.Mode.ENDING or _expedition_launch == null or encounter.sim != _expedition_launch:
		return
	if result != _expedition_launch.result() or _expedition_launch.outcome not in ["won", "lost"]:
		return
	var attempt := _expedition_launch
	_expedition_launch = null
	play_log.event("expedition_win" if attempt.outcome == "won" else "expedition_loss", {"wave": encounter.stage.wave})
	if attempt.outcome == "lost":
		encounter.set_expedition_result(_expedition_loss_note(), unsaved.is_empty())
		return
	if unsaved != "":
		encounter.set_expedition_result(OdLocale.text("Chưa nhận được thưởng. Về sân và lưu trước khi thử lại."), false)
		return
	var receipt: Dictionary = player.claim_expedition(attempt)
	if not receipt.get("ok", false) or not receipt.get("first_clear", false):
		encounter.set_expedition_result(OdLocale.text("Chưa nhận được thưởng. Về sân để tiếp tục."), false)
		return
	_expedition_receipt = receipt.duplicate(true)
	# Claim mutates the live Player once; do not reverse it or re-claim on a disk
	# failure. The global retry writes the same wallet + watermark atomically.
	encounter.set_expedition_result(OdLocale.text("Chưa lưu được thưởng. Bấm Thử lại lưu ở trên."), false)
	save_now()


func _expedition_loss_note() -> String:
	return OdLocale.text("Thiếu cơm? Đánh lại màn cũ (%d quà/ngày).", int(GameData.economy().replay.per_day))


func _show_saved_expedition_receipt() -> void:
	if battle == null or battle.result_route != "expedition":
		return
	if _expedition_receipt.is_empty():
		if battle.sim != null and battle.sim.outcome == "lost" and battle.mode in [BattleScreen.Mode.ENDING, BattleScreen.Mode.RESULT]:
			battle.set_expedition_result(_expedition_loss_note(), true)
		return
	var reward: Dictionary = _expedition_receipt.get("reward", {})
	var can_next := not player.expedition_stage().is_empty()
	battle.set_expedition_result(OdLocale.text("Đã lưu: +%s cơm · +%s đá", [Player.group(int(reward.get("rice", 0))), Player.group(int(reward.get("stone", 0)))]), can_next)


## Đội ít hơn 5 con thì chỉ ghi đè các ô đang dùng.
func _on_formation(cells: Array[int]) -> void:
	var out: Array[int] = []
	out.assign(cells)
	for cell: int in state.formation + SaveStore.DEFAULT_FORMATION + range(15, 30):
		if out.size() < 5 and not out.has(cell):
			out.append(cell)
	state.formation = out.slice(0, 5)


func _on_fight_finished(result: Dictionary, n: int) -> void:
	var restoration := n > Player.SPACE_STAGE_COUNT
	var guarded_settlement := {}
	var guarded_first := false
	var guarded := n>=87 and n<=91
	if restoration:
		# Only the actually launched native campaign battle may settle this reward once.
		if battle == null or _restoration_launch == null or _restoration_launch != battle.sim \
				or not _restoration_launch.restoration_finished() or result != _restoration_launch.result() \
				or not player.restoration_attempt_matches(n, _restoration_launch) or n > max_open_stage():
			return
		if guarded:
			if (_restoration_launch.gate_receipt_consumed() if n==91 else _restoration_launch.supply_receipt_consumed()) or _restoration_launch.restoration_formation()!=battle.formation:
				return
			guarded_first = n>player.state.claimed
			if result.outcome=="won":
				# Validate the canonical current roster before daily refresh can
				# change state; no counters or meal change for repeated proof.
				guarded_settlement=player.claim_stage(n,battle.sim) if guarded_first else player.replay_reward(n,battle.sim)
				if not (_restoration_launch.gate_receipt_consumed() if n==91 else _restoration_launch.supply_receipt_consumed()): return
			elif not (_restoration_launch.consume_gate_receipt() if n==91 else _restoration_launch.consume_supply_receipt()):
				return
		_restoration_launch = null
	player.note_daily_fight(_quest_started_day, battle.sim)
	state.battles = int(state.battles) + 1
	play_log.event("win" if result.outcome == "won" else "loss", _fight_detail(n))
	if not restoration:
		player.meal_fought()
	# The new fallback counts actual losses only; retain the existing solver's
	# loss/draw behavior separately so successful hint paths stay unchanged.
	if n != _lost_stage or result.outcome != "lost":
		_recovery_losses = 0
	if result.outcome == "lost":
		_recovery_losses += 1
	if result.outcome == "won" or n != _lost_stage:
		_losses = 0
	_lost_stage = n
	if result.outcome != "won":
		_losses += 1
	battle.result_first_loss = result.outcome == "lost" and _losses == 1 and n > player.state.claimed
	var receipt_label := ""
	var arrived := false
	if result.outcome == "won":
		var first: bool = guarded_first if guarded else n > player.state.claimed
		var got := guarded_settlement if guarded else (player.claim_stage(n, battle.sim) if first else player.replay_reward(n))
		_pending.append({"stage": n, "first": first, "reward": got.get("reward", {}), "reason": got.reason})
		if first and got.ok:
			var loot: Dictionary = got.get("reward", {})
			var arrival := String(loot.get("dog", ""))
			if arrival != "":
				arrived = true
				receipt_label = OdLocale.text("Đón %s về đàn", GameData.dog(arrival).name)
			elif String(loot.get("item", "")) != "":
				receipt_label = OdLocale.text("Quà trận")
	if restoration:
		player.meal_fought()
	var saved := save_now()
	battle.result_receipt_label = receipt_label if saved == OK else ""
	# Cún mới về thì để người chơi đón trước; đang chờ chuyện kết thì màn sau chưa mở.
	battle.result_next = result.outcome == "won" and saved == OK and not arrived and n < max_open_stage()
	# Đánh lại ngay trong trận phải thấy món còn lại, cấp và cún mới.
	if battle.stage.goal == "relay":
		battle.squad = player.restoration_squad(n, battle.sim.restoration_ids())
	else:
		battle.squad = player.squad_for_stage(n)
	# Lần thua đầu để người chơi tự tìm.
	if _losses >= 2:
		_hint_shown = false
		hint = LossHint.new(battle.stage, battle.formation, battle.squad, battle.foe_pm, _level_tries(n))


## Từng con trong đội, nâng tới mức đang đủ cơm.
func _level_tries(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var relay: bool = battle != null and battle.stage.get("goal") == "relay"
	var active: Array = battle.sim.restoration_ids() if relay else player.team_for_stage(n)
	for id: String in active:
		if not player.state.dogs.has(id):
			continue
		var level := player.max_affordable_level(id)
		if level <= player.state.dogs[id].level:
			continue
		var copy := Player.new(player.state.duplicate(true), today)
		copy.state.dogs[id].level = level
		out.append({"dog": id, "level": level, "name": player.dog_name(id), "squad": copy.restoration_squad(n, active) if relay else copy.squad_for_stage(n)})
	return out


func _run_hint() -> void:
	if hint == null or battle == null:
		return
	# Người chơi đã bấm đánh lại hay đổi đội: thôi tìm.
	if battle.mode != BattleScreen.Mode.ENDING and battle.mode != BattleScreen.Mode.RESULT:
		hint = null
		return
	hint.step(HINT_SLICE)
	if hint.done and not _hint_shown and battle.result_panel != null:
		_hint_shown = true
		if hint.result.is_empty():
			var snap := _recovery_snapshot()
			if not snap.is_empty():
				var panel: Control = battle.result_panel
				panel.show_recovery()
				panel.recovery_pressed.connect(_begin_recovery.bind(panel, snap))
			return
		play_log.event("hint_shown", {"stage": _lost_stage, "kind": "move" if hint.result.has("cells") else "level"})
		battle.result_panel.show_hint(YardDisplay.hint(hint.result), OdLocale.text("Đổi giúp" if hint.result.has("cells") else "Tới chỗ nâng"))
		battle.result_panel.hint_pressed.connect(_apply_hint.bind(hint.result))



## Exact identity of actually fielded dogs, including a temporary borrowed dog.
func _recovery_squad_signature(squad: Array[Dictionary]) -> Array:
	var out := []
	for unit: Dictionary in squad:
		out.append([String(unit.id), bool(unit.get("loaned",false))])
	return out


func _recovery_snapshot() -> Dictionary:
	if battle == null or battle.mode != BattleScreen.Mode.RESULT or battle.result_route != "campaign" or battle.sim.outcome != "lost" or _recovery_losses < 2 or hint == null or not hint.done or not hint.result.is_empty():
		return {}
	var snap := {"stage": _lost_stage, "player": player, "day": String(_quest_started_day),
		"cells": battle._start_cells.duplicate(), "team": _recovery_squad_signature(battle._start_squad)}
	return snap if battle.stage.id == _lost_stage and _valid_recovery(snap) and unsaved == "" else {}


func _valid_recovery(snap: Dictionary) -> bool:
	if snap.is_empty() or snap.player != player or snap.day != String(today.call()) or snap.day != String(player.state.day):
		return false
	var n: int = snap.stage
	if n < 1 or n != int(player.state.claimed)+1 or n > max_open_stage():
		return false
	var cells: Array = snap.cells
	if cells.is_empty() or cells.size() != snap.team.size() or state.formation.slice(0,cells.size()) != cells:
		return false
	var used := {}
	for cell: Variant in cells:
		if not cell is int or cell < 15 or cell >= 30 or used.has(cell):
			return false
		used[cell] = true
	return snap.team == _recovery_squad_signature(player.squad_for_stage(n))


func _begin_recovery(panel: Control, snap: Dictionary) -> void:
	if not is_instance_valid(panel) or battle == null or battle.result_panel != panel or unsaved != "":
		return
	if snap != _recovery_snapshot():
		show_toast("Đội hoặc màn đã đổi. Hãy xếp đội lại trên bản đồ.")
		return
	_recovery = snap.duplicate()
	go("recovery")


func recovery_valid() -> bool:
	return _valid_recovery(_recovery)


func recovery_stage() -> int:
	return int(_recovery.stage) if recovery_valid() else 0


func recovery_options() -> Dictionary:
	if not recovery_valid():
		return {}
	return RecoveryGuide.inspect(player, recovery_stage(), unlocked("level"), unlocked("gear"), unlocked("meals"))


func recovery_action(source: Control, kind: String) -> void:
	if not is_instance_valid(source) or screen != source or screen_name != "recovery" or unsaved != "":
		return
	if not recovery_valid():
		go("recovery") # Expired context routes to map, with an explanation.
		return
	var ready := recovery_options()
	match kind:
		"train":
			if not ready.train.is_empty():
				go("dogs", {"recovery_train":true})
		"gear":
			if not ready.gear.is_empty():
				go("bag", {"dog":ready.gear.dog,"slot":ready.gear.slot,"return_dog":""})
		"meal":
			if ready.meal:
				source.show_meals()


## Called only by Back within existing preparation screens. No save mutation.
func recovery_back(to_training_list: bool = false) -> bool:
	if _recovery.is_empty():
		return false
	if to_training_list and recovery_valid():
		go("dogs", {"recovery_train":true})
	else:
		go("recovery")
	return true


func cancel_recovery() -> void:
	_recovery.clear()
	go("home")


func return_recovery(source: Control) -> void:
	if not is_instance_valid(source) or screen != source or screen_name != "recovery" or unsaved != "":
		return
	if not recovery_valid():
		go("recovery") # Expired context routes to map, with an explanation.
		return
	var n: int = _recovery.stage
	# Current saved formation already equals the exact ordered encounter snapshot.
	# Never silently restore a different formation, never auto-start.
	open_stage(n)


func _apply_hint(found: Dictionary) -> void:
	play_log.event("hint_used", {"stage": _lost_stage, "kind": "move" if found.has("cells") else "level"})
	if found.has("dog"):
		var id: Variant = found.dog
		# Do not route a stale / borrowed-dog hint to a different owned dog.
		if not id is String or not player.state.dogs.has(id):
			show_toast(Player.REASONS.get("not_owned", "Chưa làm được."))
			return
		var route := {"dog": id}
		var display: Variant = found.get("display", {})
		if display is Dictionary and display.get("kind", "") == "level":
			var target: Variant = display.get("level", 0)
			if target is int and target > 0 and target <= GameData.economy().growth.max_level:
				route["hint_target_level"] = target
				# The solver used this exact stage, team and formation. Keep only
				# a route snapshot (not a save edit) so retry returns to setup.
				if battle != null and _lost_stage > 0 and _lost_stage <= max_open_stage():
					route["hint_stage"] = _lost_stage
					route["hint_formation"] = battle.formation.duplicate()
					route["hint_team"] = battle.sim.restoration_ids() if battle.stage.get("goal") == "relay" else player.team_for_stage(_lost_stage).duplicate()
					route["hint_selected_team"] = player.team_for_stage(_lost_stage).duplicate()
		go("dog", route)
		return
	if battle == null or not found.has("cells"):
		return
	if battle.stage.get("goal") == "relay":
		var cells: Array[int] = []
		cells.assign(found.cells)
		battle.restore_relay_layout(battle.sim.restoration_ids(),cells)
		return
	battle.formation.assign(found.cells)
	battle.formation_changed.emit(battle.formation)
	battle.enter_setup()


func _fight_detail(n: int) -> Dictionary:
	var active: Array = battle.sim.restoration_ids() if n > Player.SPACE_STAGE_COUNT and battle.sim != null else player.team_for_stage(n)
	return {"stage": n, "speed": battle.speed, "team": active, "moves": _attempt_moves}


## Người kế tiếp chơi từ đầu; bản lưu đang có được cất vào thư mục đánh số.
func new_player() -> void:
	if not playtest_enabled:
		return
	if save_now() != OK or store.archive() != OK:
		show_toast("Chưa cất được bản lưu cũ, chưa đổi người chơi.")
		return
	_pending.clear()
	_yard_receipts.clear()
	_tower_pending.clear()
	_weekly_result.clear()
	_weekly_ids.clear()
	_losses = 0
	play_log.event("new_player")
	_load()
	play_log.begin()
	start()


func _leave_battle(n: int) -> void:
	if _pending.is_empty():
		go("map", {"stage": n}) if player.state.claimed > 0 else go("home")
		return
	show_pending_rewards()


func _shelve_campaign_receipts() -> void:
	_yard_receipts.append_array(_pending)
	_pending.clear()


func _campaign_result_home() -> void:
	_shelve_campaign_receipts()
	go("home")


func has_pending_rewards() -> bool:
	return not _yard_receipts.is_empty() or not _pending.is_empty()


func show_pending_rewards() -> void:
	if not has_pending_rewards():
		return
	_shelve_campaign_receipts()
	var results := _yard_receipts.duplicate()
	_yard_receipts.clear()
	go("reward", {"results": results})


# --- Hộp thoại ---

## Hộp giữa màn. buttons: [[chữ, Callable, vàng]], bấm nút nào cũng đóng hộp trước.
func popup(title: String, content: Array, buttons: Array) -> Control:
	close_popup()
	overlay = Control.new()
	# Cún trong sân xếp lớp bằng z_index; hộp thoại phải nằm trên chúng.
	overlay.z_index = 100
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.08, 0.1, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.panel_box(UiTheme.PANEL, UiTheme.PRIMARY))
	panel.custom_minimum_size = Vector2(312, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var head := UiTheme.label(OdLocale.text(title), 20, UiTheme.PRIMARY, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(280, 0)
	column.add_child(head)
	for part: Control in content:
		column.add_child(part)
	for entry: Array in buttons:
		var action: Callable = entry[1]
		var node := UiTheme.button(OdLocale.text(entry[0]), func() -> void:
			close_popup()
			action.call(), Vector2(0, 56))
		if entry.size() > 2 and entry[2]:
			UiTheme.set_gold(node, true)
			node.set_meta("gold", true)
		column.add_child(node)
	add_child(overlay)
	return overlay


func close_popup() -> void:
	if overlay != null:
		var return_focus: Control = get_node_or_null(overlay.get_meta("return_focus_to")) if overlay.has_meta("return_focus_to") else null
		remove_child(overlay)
		overlay.queue_free()
		overlay = null
		if is_instance_valid(return_focus) and return_focus.is_visible_in_tree():
			return_focus.grab_focus()


# --- Lưu, âm thanh ---

func save_now() -> Error:
	var error := store.save_state(state)
	if error == OK:
		state.version = SaveStore.version_for_progress(int(player.state.claimed), player.state.has("expedition"))
		_set_unsaved("")
		_show_saved_expedition_receipt()
	elif error == ERR_UNAVAILABLE:
		_set_unsaved("conflict")
		show_toast("Bản lưu thuộc phiên bản mới hơn, lần này không ghi đè.")
	elif error == ERR_ALREADY_IN_USE:
		_set_unsaved("conflict")
	else:
		_set_unsaved("failed")
		push_warning("Không ghi được bản lưu: %s" % error_string(error))
	return error


## Commit the roster and all five positional slots together. No gameplay event
## (or success sound) is emitted unless the save really reached storage.
func save_team_formation(ids: Array, slots: Array) -> bool:
	if not player.valid_team(ids) or slots.size() != Player.TEAM_SIZE:
		return false
	var seen := {}
	for at: Variant in slots:
		if not at is int or at < 15 or at >= 30 or seen.has(at):
			return false
		seen[at] = true
	var old_team: Array = player.state.team
	var old_slots: Array = state.formation
	player.state.team = ids.duplicate()
	state.formation = slots.duplicate()
	if save_now() != OK:
		player.state.team = old_team
		state.formation = old_slots
		return false
	player.acted.emit("team", {"team": ids.duplicate()})
	play("equip")
	return true


## Sau một hành động của Player: được thì lưu, không thì nói lý do.
func done(result: Dictionary, sound: String = "") -> bool:
	if not result.ok:
		show_toast(Player.REASONS.get(result.reason, "Chưa làm được."))
		return false
	save_now()
	if sound != "":
		play(sound)
	return true


## Xóa bản lưu rồi chơi lại từ đầu.
func erase_save() -> void:
	if store.erase() != OK:
		show_toast("Không xóa được bản lưu.")
		return
	_load()
	start()


func apply_sound() -> void:
	AudioServer.set_bus_mute(0, not player.state.sound)


func play(cue: String) -> void:
	_sound.stream = load("res://assets/audio/%s.ogg" % cue)
	_sound.play()


func music(track: String) -> void:
	if track == _track:
		return
	_track = track
	_music.stop()
	if track == "":
		return
	var stream: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % track)
	stream.loop = true
	_music.stream = stream
	_music.play()


# --- Lùi, đóng ---

func go_back() -> void:
	if overlay != null:
		if not overlay.has_meta("locked"):
			close_popup()
	elif bench != null:
		bench.go_back()
	elif battle != null:
		battle.go_back()
	elif screen_name in ["home", "intro"]:
		quit_game()
	else:
		screen.back()


## Lưu, dừng mọi bộ phát, chờ máy âm thanh buông playback rồi mới thoát.
func quit_game() -> void:
	if not practice_lesson:
		save_now()
	if not _quit_logged and not practice_lesson:
		_quit_logged = true
		play_log.event("quit")
	for node: Node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		node.stop()
		node.stream = null
	await get_tree().create_timer(0.15, true, false, true).timeout
	get_tree().quit()


## Máy tính: Esc lùi, Space hoặc Enter bấm nút chính. Esc ở sân không thoát game.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if overlay != null or not screen_name in ["home", "intro"]:
			go_back()


## Bắt trước giao diện: nút vừa bấm còn giữ tiêu điểm không được giành phím của nút chính.
func _input(event: InputEvent) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	# Only an explicitly focused pace control owns confirm. All other battle
	# input (including the usual Space/Enter shortcut) keeps its former route.
	if overlay == null and battle != null and battle.confirm == null and battle.mode == BattleScreen.Mode.FIGHT and focus == battle.speed_button and focus != null and focus.is_visible_in_tree():
		return
	if focus != null and focus.has_meta("skill_focus_accept"):
		# These read-only controls deliberately own confirm. Let BaseButton handle
		# press/release only when the control belongs to the currently active surface.
		var surface: Control = overlay if overlay != null else screen
		if surface != null and surface.is_ancestor_of(focus):
			return
	if event.is_action_pressed("ui_accept") and not focus is LineEdit:
		var node := main_button()
		if node != null and node.is_visible_in_tree() and not node.disabled:
			get_viewport().set_input_as_handled()
			node.pressed.emit()


func main_button() -> Button:
	if overlay != null:
		for node: Node in overlay.find_children("*", "Button", true, false):
			if node.has_meta("gold"):
				return node
		return null
	if battle != null:
		if battle.confirm != null:
			return null
		match battle.mode:
			BattleScreen.Mode.SETUP:
				return battle.start_button
			BattleScreen.Mode.FIGHT:
				return battle.pause_button
			BattleScreen.Mode.RESULT:
				var panel := battle.result_panel
				if battle.result_route == "expedition" and not panel.stats_scroll.visible and not panel.list_button.disabled:
					return panel.list_button
				return panel.stats_button if panel.stats_scroll.visible else panel.lead_button
		return null
	return screen.primary_button if screen != null else null


func _notification(what: int) -> void:
	if store == null:
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			if battle != null and battle.mode == BattleScreen.Mode.FIGHT:
				battle.set_paused(true)
			if not practice_lesson:
				save_now()
		NOTIFICATION_WM_CLOSE_REQUEST:
			quit_game()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()
