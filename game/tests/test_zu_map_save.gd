extends SceneTree
## Native entry to Z-U from real #63 victory and same-schema v5 migration.
## Fixture uses boosted QA stats, not a pacing result. Never reads a player save.
const MainScene := preload("res://ui/main.tscn")
const BattleScreen := preload("res://ui/battle_screen.gd")
const TODAY := "2026-12-24"
const YESTERDAY := "2026-12-23"
const EPILOGUE := "epilogue:vet-sang-sau-gieng-co"
const FORM: Array[int] = [17, 16, 27, 19, 18]
var app: Control
var checks := 0
var failures := 0
var scratch := "user://test_zu_save_%d" % OS.get_process_id()
var test_day := TODAY


func _initialize() -> void:
	call_deferred("_run")


func ck(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + detail)


func frames(count: int = 6) -> void:
	for i: int in count:
		await process_frame


func write(path: String, bytes: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(bytes)
	file.close()


func write_seed() -> void:
	var state := SaveStore.default_state()
	var p := Player.new(state.player, func() -> String: return YESTERDAY)
	for n: int in range(1, 63):
		if n == 61:
			p.see(EPILOGUE)
		ck(p.claim_stage(n).ok, "fixture receipts through %d" % n)
	for id: String in p.unseen_stories():
		p.see("story:" + id)
	p.state.imported = true
	p.state.sound = false
	p.state.tower_cleared = 4
	p.state.coins = 17
	p.state.treats = 6
	p.state.weekly_last_paid = 2980
	p.refresh_day()
	Player.new(state.player, func() -> String: return TODAY).refresh_day()
	for dog: Dictionary in p.state.dogs.values():
		dog.level = 60
		dog.star = 5
		dog.gear = {"collar": {"item": "tin-collar", "tier": 3}, "vest": {"item": "field-vest", "tier": 3},
			"band": {"item": "guard-band", "tier": 3}, "paws": {"item": "runner-paws", "tier": 3}}
	for slot: String in GameData.SLOTS:
		p.state.slots[slot] = 20
	state.formation = FORM.duplicate()
	state.speed = 4
	ck(SaveStore.new(scratch).save_state(state) == OK, "isolated v5 fixture clear62")


func mount(path: String = scratch) -> void:
	if is_instance_valid(app):
		app.free()
	app = MainScene.instantiate()
	app.save_directory = path
	app.today = func() -> String: return test_day
	root.add_child(app)
	await frames()


func tab(map: Control, id: int) -> Button:
	for button: Button in map.chapter_buttons:
		if int(button.get_meta("chapter_id")) == id:
			return button
	return null


func screen_text(screen: Control) -> String:
	var out: Array[String] = []
	for node: Node in screen.find_children("*", "Label", true, false):
		out.append((node as Label).text)
	return "\n".join(out)


func winning_formation(battle: BattleScreen) -> Array[int]:
	var random := RandomNumberGenerator.new()
	random.seed = 832
	var cells: Array[int] = battle.formation.duplicate()
	for attempt: int in 160:
		var trial := DogBattle.create(battle.stage, cells, battle.squad, battle.foe_pm)
		trial.record_events = false
		if trial.run().outcome == "won":
			return cells
		var free: Array = range(15, 30)
		cells = []
		for i: int in battle.squad.size():
			cells.append(free.pop_at(random.randi_range(0, free.size() - 1)))
	return []


func win_stage(n: int) -> bool:
	# Real entry through native map and BattleScreen, no forged result signal.
	app.go("map", {"stage": n})
	await frames()
	var view: Control = app.screen
	ck(view.selected == n and view.stage_buttons.has(n) and not view.stage_buttons[n].disabled, "map route %d open" % n)
	if view.selected != n:
		return false
	view.fight_button.pressed.emit()
	await frames()
	var battle: BattleScreen = app.battle
	ck(battle != null and battle.stage.id == n, "actual formation room %d" % n)
	if battle == null:
		return false
	battle.finish_loading()
	if n in [64,65,66]:
		ck(battle.board.background != null and battle.board.background.resource_path == "res://assets/bg/ground-do-thi.webp", "actual qualified C8 Board %d" % n)
	battle.set_process(false)
	var cells := winning_formation(battle)
	ck(not cells.is_empty(), "deterministic QA formation wins %d" % n)
	if cells.is_empty():
		return false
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
	var won: bool = battle.sim != null and battle.mode == BattleScreen.Mode.RESULT and battle.sim.outcome == "won"
	ck(won and app.player.state.claimed == n, "actual win and durable receipt %d" % n)
	if won:
		ck(battle.board.mismatch() == "", "native board matches actual simulation at %d" % n)
		print("Urban seam actual stage=", n, " outcome=", battle.sim.outcome, " ticks=", battle.sim.tick,
			" board=", battle.board.mismatch(), " save=", ProjectSettings.globalize_path(app.save_directory.path_join(SaveStore.MAIN)))
		battle.result_panel.list_button.pressed.emit()
		await frames()
		ck(app.screen_name == "reward" and app.screen.results.size() == 1 and app.screen.results[0].first,
			"actual reward screen %d" % n)
	return won


func check_locked_urban() -> void:
	for dims: Vector2i in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(1280, 720)]:
		root.size = dims
		app.go("map", {"stage": 64})
		await frames()
		var map: Control = app.screen
		var urban := tab(map, 8)
		ck(map.selected == 63 and (urban == null if GameData.stage_count() == 63 else urban != null and urban.disabled),
			"%s chapter8 not entered before true 63 victory" % dims)
		var state: Dictionary = app.player.state.duplicate(true)
		app.open_stage(64)
		ck(app.battle == null and app.screen == map and not app.player.claim_stage(64).ok
			and app.player.state == state, "%s direct route/receipt64 blocked before63" % dims)


func check_unlocked_urban() -> void:
	var language := OdLocale.language
	for code: String in ["vi", "en"]:
		ck(OdLocale.change(code) == OK, "change locale " + code)
		for dims: Vector2i in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(1280, 720)]:
			root.size = dims
			app.go("map")
			await frames()
			var map: Control = app.screen
			var urban := tab(map, 8)
			var nodes: Array = GameData.data().campaign.stages.filter(func(s: Dictionary) -> bool: return s.chapter == 8)
			var expected:= "Chương 8 · Đã qua 0/%d màn" % nodes.size() if code == "vi" else "Chapter 8 · 0/%d cleared" % nodes.size()
			ck(urban != null and not urban.disabled and urban.text == ("Đô thị" if code == "vi" else "Urban")
				and urban.size.y >= 44 and map.selected == 64 and expected in map.route_status.text
				and not (("Nền tạm" if code == "vi" else "Temporary art") in map.route_status.text)
				and map._field.texture.resource_path == "res://assets/bg/map-do-thi.webp", "%s %s chapter8 count and qualified map art truthful" % [code, dims])
			ck(map.stage_buttons.size() == nodes.size() and map.stage_buttons[64].size.y >= 44 and map.fight_button.size.y >= 44,
				"%s %s complete actual buttons and touch heights" % [code, dims])
			if dims == Vector2i(320, 568):
				ck(map.fight_button.size.y >= 56 and root.get_visible_rect().encloses(map.fight_button.get_global_rect()), "%s 320 M64 complete primary CTA" % code)
			ck(not map.stage_buttons.has(GameData.stage_count() + 1) and
				(not map.stage_buttons.has(65) or map.stage_buttons[65].disabled), "%s %s locked/nonexistent65+" % [code, dims])
			ck(map.fight_button.text == ("Đánh màn 64" if code == "vi" else "Fight stage 64")
				and ("Chợ sớm" if code == "vi" else "Early market") in screen_text(map) and
				("%s cơm" if code == "vi" else "%s rice") % Player.group(1380) in screen_text(map) and
				("10 đá" if code == "vi" else "10 stones") in screen_text(map) and
				("Bướm Đèn thích lối sáng" if code == "vi" else "Lamp moths favor lit routes") in screen_text(map), "%s %s localized title, mechanic, and exact first receipt" % [code, dims])
			if map.stage_buttons.has(65):
				ck(map.stage_buttons[65].size.is_equal_approx(Vector2(58, 58)), "%s %s ordinary 65 marker" % [code, dims])
			if map.stage_buttons.has(66):
				var node: Button = map.stage_buttons[66]
				ck(node.disabled and node.size.is_equal_approx(Vector2(96, 96)) and
					("Trùm 66" if code == "vi" else "Boss 66") in screen_text(node), "%s %s actual boss66 marker" % [code, dims])
	OdLocale.change(language)


func route_urban(legacy: String) -> void:
	if legacy != "":
		var old_path := scratch.path_join("legacy63")
		DirAccess.make_dir_recursive_absolute(old_path)
		var bytes := FileAccess.get_file_as_string(legacy)
		write(old_path.path_join(SaveStore.MAIN), bytes)
		await mount(old_path)
		ck(app.player.state.claimed == 63 and app.state.version == 5 and app.screen_name == "home" and
			app.store.last_load_status == "ok" and FileAccess.get_file_as_string(old_path.path_join(SaveStore.MAIN)) == bytes,
			"exact old #63 v5 bytes load without rewrite")
	var path: String = app.save_directory
	var file := path.path_join(SaveStore.MAIN)
	# New QA calendar day, so stage63 cannot satisfy the later stage64 quest.
	test_day = "2026-12-25"
	await mount(path)
	ck(not app.player.daily_status().finished and app.player.daily_status().basis == 0, "new day awaits stage64 battle")
	var prior_bytes := FileAccess.get_file_as_string(file)
	await check_unlocked_urban()
	var before: Dictionary = app.player.state.duplicate(true)
	if not await win_stage(64):
		return
	var saved: Dictionary = SaveStore.new(path).load_state()
	var envelope: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	ck(saved.version == 5 and envelope.version == 5 and saved.player.claimed == 64 and app.state.version == 5,
		"same-schema v5 now 64 (no needless version jump)")
	ck(FileAccess.get_file_as_string(path.path_join(SaveStore.BACKUP)) == prior_bytes, "same-schema write retains old63 bytes")
	ck(saved.player.rice == before.rice + 1380 and saved.player.stone == before.stone + 10
		and saved.player.bag == before.bag and saved.player.shards == before.shards and saved.player.dogs == before.dogs
		and saved.player.coins == before.coins and saved.player.treats == before.treats
		and saved.player.tower_cleared == before.tower_cleared and saved.player.weekly_last_paid == before.weekly_last_paid,
		"64 first clear exactly +1380 rice/10 stone; no bag/shard/dog/side-mode change")
	ck(not app.player.claim_stage(64).ok and app.player.state.rice == saved.player.rice,
		"first clear cannot duplicate")
	ck(app.player.daily_status().finished, "real 64 qualifies daily quest")
	var copy := Player.new(app.player.state.duplicate(true), func() -> String: return test_day)
	var chest := copy.claim_daily("chest", test_day)
	ck(chest.ok and copy.daily_status().basis == 60 and chest.reward.rice == 2600,
		"daily income basis capped at60 beyond urban")
	await mount(path)
	ck(app.player.state.claimed == 64 and app.max_open_stage() == mini(GameData.stage_count(), 65)
		and app.screen_name == "home", "64 reload unlocks only actual next64/65")
	var code := OdLocale.language
	OdLocale.change("en")
	app.go("map", {"stage": 64})
	await frames()
	var p := Player.new(app.player.state.duplicate(true), func() -> String: return test_day)
	var replay := p.replay_reward(64)
	ck(replay.ok and replay.reward.rice == 414 and replay.reward.stone == 3 and "414 rice + 3 stones" in screen_text(app.screen),
		"replay receipt and EN preview match +414/+3")
	OdLocale.change("vi")
	app.go("map", {"stage": 64})
	await frames()
	ck("414 cơm + 3 đá" in screen_text(app.screen), "VI replay preview matches")
	OdLocale.change(code)
	# Adjacent authored content gets genuine sequential receipts, never placeholders.
	# A #64-only build ends here; new #65/#66 are exercised as soon as authored.
	for n: int in range(65, mini(66, GameData.stage_count()) + 1):
		if not await route_later(n, path):
			return


func route_later(n: int, path: String) -> bool:
	var initial := OdLocale.language
	await mount(path)
	ck(app.player.state.claimed == n - 1 and app.max_open_stage() == n, "native unlock exactly stage%d" % n)
	var before: Dictionary = app.player.state.duplicate(true)
	var title: String = "Ga trên cao" if n == 65 else "Trạm bơm"
	var translated: String = "Elevated station" if n == 65 else "Pump station"
	for code: String in ["vi", "en"]:
		OdLocale.change(code)
		app.go("map")
		await frames()
		var map: Control = app.screen
		var labels := screen_text(map)
		var expected := title if code == "vi" else translated
		var tip := ("Giữ hai cọc." if code == "vi" else "Hold two posts.") if n == 65 else (
			"Dàn tuyến đầu ra hai biên" if code == "vi" else "Spread the front line to both edges")
		ck(map.selected == n and expected in labels and tip in labels and
			("%s cơm" if code == "vi" else "%s rice") % Player.group(100 + 20 * n) in labels
			and ("10 đá" if code == "vi" else "10 stones") in labels, "stage%d title/tip/payout matches %s" % [n, code])
		ck(not map.stage_buttons.has(n + 1) or map.stage_buttons[n + 1].disabled,
			"stage%d cannot expose locked successor" % n)
		app.open_stage(n + 1)
		ck(app.battle == null and app.screen == map and not app.player.claim_stage(n + 1).ok,
			"stage%d direct skip blocked" % n)
	OdLocale.change(initial)
	if not await win_stage(n):
		return false
	var saved: Dictionary = SaveStore.new(path).load_state()
	ck(saved.version == 5 and saved.player.claimed == n and saved.player.rice == before.rice + 100 + 20 * n
		and saved.player.stone == before.stone + 10 and saved.player.bag == before.bag
		and saved.player.shards == before.shards and saved.player.dogs == before.dogs,
		"actual 65/66 v5 receipt exact, no item/shards/dog")
	await mount(path)
	ck(app.player.state.claimed == n and app.max_open_stage() == mini(n + 1, GameData.stage_count()), "reload stage%d exact authored cap" % n)
	var copy := Player.new(app.player.state.duplicate(true), func() -> String: return test_day)
	var replay := copy.replay_reward(n)
	OdLocale.change("en")
	app.go("map", {"stage": n})
	await frames()
	ck(replay.ok and replay.reward.stone == 3 and replay.reward.rice == (100 + 20 * n) * 3 / 10
		and "%d rice + 3 stones" % replay.reward.rice in screen_text(app.screen), "stage%d EN exact replay preview" % n)
	OdLocale.change(initial)
	return true


func _run() -> void:
	root.size = Vector2i(390, 844)
	var initial_locale := OdLocale.language
	OdLocale.change("vi")
	write_seed()
	await mount()
	await check_locked_urban()
	if await win_stage(63):
		ck(app.player.state.claimed == 63 and app.state.version == 5, "actual 63 persisted in v5")
		var keep := scratch.path_join(SaveStore.MAIN)
		var old_bytes := FileAccess.get_file_as_string(keep)
		var fixture := OS.get_environment("OD_ZU_EXPORT_STAGE63")
		if fixture != "":
			ck(not FileAccess.file_exists(fixture), "never overwrite exported QA checkpoint")
			if not FileAccess.file_exists(fixture):
				write(fixture, old_bytes)
				print("Exported actual v5 claim63 SHA256=", FileAccess.get_sha256(fixture))
		await mount()
		ck(FileAccess.get_file_as_string(keep) == old_bytes, "new load leaves saved stage63 bytes unchanged")
		if GameData.stage_count() > 63:
			await route_urban(OS.get_environment("OD_ZU_V5_FIXTURE"))
		else:
			ck(app.max_open_stage() == 63 and app.screen.primary_button.text == "Chơi lại màn 63", "older 63 build preserves its actual ending")
	OdLocale.change(initial_locale)
	if is_instance_valid(app):
		for node: Node in app.find_children("*", "AudioStreamPlayer", true, false):
			node.stop()
			node.stream = null
		app.free()
	await frames(30)
	print("PASS" if failures == 0 else "FAIL", " ZU MAP SAVE ", checks - failures, "/", checks,
		" actual authored route" if GameData.stage_count() > 63 else " foundation63; no stage64 authored")
	quit(0 if failures == 0 else 1)
