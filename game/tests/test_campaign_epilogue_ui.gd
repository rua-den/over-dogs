extends SceneTree
## Actual stage 60 battle via Main.tscn, first-clear story and recovery.
## Boosted QA build, not a pacing/human claim. Can additionally copy frozen earned QA v2.
const MAIN := preload("res://ui/main.tscn")
const BattleScreen := preload("res://ui/battle_screen.gd")
const TODAY := "2026-12-24"
const ID := "vet-sang-sau-gieng-co"
const SEEN := "epilogue:" + ID
var _app: Control
var _checks := 0
var _failures := 0
var _dir := "user://epilogue_ui_%d" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func ck(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: " + label)


func frames(count: int = 5) -> void:
	for i: int in count:
		await process_frame


func write_seed(path: String, external: bool = false) -> void:
	var source_path := OS.get_environment("OD_EPILOGUE_QA_V2_FIXTURE")
	if external and source_path != "":
		var sha := FileAccess.get_sha256(source_path)
		print("Copia QA earned stage59 SHA256: ", sha)
		ck(sha != "" and sha == OS.get_environment("OD_EPILOGUE_QA_V2_SHA"), "frozen earned QA fixture SHA " + sha)
		DirAccess.make_dir_recursive_absolute(path)
		var file := FileAccess.open(path.path_join(SaveStore.MAIN), FileAccess.WRITE)
		file.store_string(FileAccess.get_file_as_string(source_path))
		file.close()
		return
	var state := SaveStore.default_state()
	var p := Player.new(state.player, func() -> String: return TODAY)
	for n: int in range(1, 60):
		p.claim_stage(n)
	for id: String in p.unseen_stories():
		p.see("story:" + id)
	p.state.imported = true
	p.state.sound = false
	p.refresh_day()
	for dog: Dictionary in p.state.dogs.values():
		dog.level = 60
		dog.star = 5
		dog.gear = {"collar": {"item": "tin-collar", "tier": 3}, "vest": {"item": "field-vest", "tier": 3},
			"band": {"item": "guard-band", "tier": 3}, "paws": {"item": "runner-paws", "tier": 3}}
	for slot: String in GameData.SLOTS:
		p.state.slots[slot] = 20
	state.speed = 4
	ck(SaveStore.new(path).save_state(state) == OK, "seed thật bằng API Player tại màn 59")


func mount(path: String) -> void:
	if _app != null:
		_app.free()
	_app = MAIN.instantiate()
	_app.save_directory = path
	_app.today = func() -> String: return TODAY
	root.add_child(_app)
	await frames()


func winning_formation(battle: BattleScreen) -> Array[int]:
	var random := RandomNumberGenerator.new()
	random.seed = 731
	var cells: Array[int] = battle.formation.duplicate()
	for attempt: int in 400:
		var sim := DogBattle.create(battle.stage, cells, battle.squad, battle.foe_pm)
		sim.record_events = false
		if sim.run().outcome == "won":
			return cells
		var free: Array = range(15, 30)
		cells = []
		for i: int in battle.squad.size():
			cells.append(free.pop_at(random.randi_range(0, free.size() - 1)))
	return []


func win60() -> void:
	# Map and campaign CTA are the existing route, not a fake result signal.
	_app.go("map", {"stage": 60})
	await frames()
	ck(_app.screen.selected == 60 and not _app.screen.stage_buttons[60].disabled, "mở màn 60 thật từ bản đồ")
	_app.screen.fight_button.pressed.emit()
	await frames()
	var battle: BattleScreen = _app.battle
	ck(battle != null and battle.stage.id == 60 and battle.stage.first_clear_epilogue.id == ID, "đúng metadata thật trong trận")
	if battle == null:
		return
	battle.set_process(false)
	var cells := winning_formation(battle)
	ck(not cells.is_empty(), "đội test có cách thắng Thuồng Luồng")
	if cells.is_empty():
		return
	for i: int in cells.size():
		if battle.formation[i] != cells[i]:
			battle.tap_cell(battle.formation[i])
			battle.tap_cell(cells[i])
	battle.start_button.pressed.emit()
	for click_index in 3:
		if battle.speed == 4: break
		battle.speed_button.pressed.emit()
	battle.skip_intro()
	for i: int in 2800:
		if battle.mode == BattleScreen.Mode.RESULT:
			break
		battle._process(0.25)
	ck(battle.mode == BattleScreen.Mode.RESULT and battle.sim.outcome == "won" and _app.player.state.claimed == 60,
		"thắng thật, %d tick" % battle.sim.tick)
	print("Native stage60 final outcome=", battle.sim.outcome, " ticks=", battle.sim.tick)
	await frames()


func visible_text(text: String) -> Label:
	for node: Node in _app.screen.find_children("*", "Label", true, false):
		var label := node as Label
		if label.text == text and label.is_visible_in_tree():
			return label
	return null


func _run() -> void:
	root.size = Vector2i(320, 568)
	ck(GameData.stage_count() >= 60 and GameData.stage(60).get("first_clear_epilogue", {}).get("id") == ID,
		"phụ thuộc màn 60 thực và đúng ID")
	if GameData.stage_count() < 60:
		quit(1)
		return
	var text: String = GameData.stage(60).first_clear_epilogue.text
	var path := _dir.path_join("first")
	write_seed(path, true)
	await mount(path)
	ck(_app.player.state.claimed == 59 and _app.player.unseen_epilogues().is_empty() and _app.screen_name == "home",
		"chưa thắng 60 thì không hiện đoạn kết")
	var before: Dictionary = _app.player.state.duplicate(true)
	var normal := Player.new(before.duplicate(true))
	var receipt := normal.claim_stage(60)
	ck(receipt.ok, "thưởng chuẩn từ luật campaign")
	await win60()
	ck(_app.player.state.rice == normal.state.rice and _app.player.state.stone == normal.state.stone
		and _app.player.state.shards == normal.state.shards and _app.player.state.bag == normal.state.bag,
		"đoạn kết không phát thêm quà")
	ck(_app.player.unseen_epilogues().size() == 1 and SEEN not in _app.player.state.seen, "chưa đọc không đánh dấu")
	_app.battle.result_panel.list_button.pressed.emit()
	await frames()
	ck(_app.screen_name == "reward" and _app.screen._presented_epilogues.size() == 1, "đoạn kết nằm trong thưởng thực")
	var label := visible_text(text)
	var viewport: Node = label
	while viewport != null and not viewport is ScrollContainer:
		viewport = viewport.get_parent()
	ck(label != null and viewport != null and label.get_global_rect().intersects(viewport.get_global_rect()),
		"chữ vệt sáng nằm trong phần cuộn đang hiện")
	_app.screen.primary_button.pressed.emit()
	await frames()
	ck(SEEN in _app.player.state.seen and _app.player.unseen_epilogues().is_empty(), "bấm tiếp thì ghi đã đọc")
	ck(GameData.stage_count() != 60 or not _app.screen.stage_buttons.has(61), "không có màn 61 giả")
	var seen_save: Dictionary = _app.state.duplicate(true)
	await mount(path)
	ck(_app.screen_name == "home" and _app.state == seen_save, "đã đọc reload về sân")
	await win60()
	_app.battle.result_panel.list_button.pressed.emit()
	await frames()
	ck(_app.screen_name == "reward" and _app.screen._presented_epilogues.is_empty() and visible_text(text) == null,
		"đánh lại boss không hiện epilogue")
	ck(_app.player.state.seen.count(SEEN) == 1, "mốc chỉ được ghi một lần")

	# Lưu sau chiến thắng rồi tắt trước khi mở bảng thưởng.
	var lost_view := _dir.path_join("reopen")
	write_seed(lost_view)
	await mount(lost_view)
	await win60()
	var earned: Dictionary = _app.state.duplicate(true)
	ck(_app.store.last_load_status != "blocked" and SEEN not in earned.player.seen and earned.player.claimed == 60,
		"fixture đã thắng và chưa đọc")
	await mount(lost_view)
	ck(_app.screen_name == "reward" and _app.screen.args.get("epilogue_only", false) and _app.screen.results.is_empty()
		and visible_text(text) != null, "mở lại chỉ đọc chuyện chưa xem")
	ck(_app.state == earned and visible_text("Thắng màn 1!") == null, "không trao lại quà, không báo sai màn")
	_app.screen.primary_button.pressed.emit()
	await frames()
	ck(_app.screen_name == "home" and SEEN in _app.player.state.seen, "đọc rồi về sân")
	var replay_proof: Dictionary = _app.state.duplicate(true)
	await mount(lost_view)
	ck(_app.screen_name == "home" and _app.state == replay_proof, "lần mở sau không hiện lại")
	_app.free()
	print("PASS test_campaign_epilogue_ui: %d checks, actual boss60 and saved once story" % _checks if _failures == 0 			else "FAIL test_campaign_epilogue_ui: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)
