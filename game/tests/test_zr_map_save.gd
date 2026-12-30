extends SceneTree
## Runs the real Godot stage61 route once authored. Uses only isolated QA saves.
const MainScene := preload("res://ui/main.tscn")
const BattleScreen := preload("res://ui/battle_screen.gd")
const TODAY := "2026-12-24"
const YESTERDAY := "2026-12-23"
const EPILOGUE := "epilogue:vet-sang-sau-gieng-co"
const FORM: Array[int] = [17, 16, 27, 19, 18]
var app: Control
var checks := 0
var failures := 0
var scratch := "user://test_zr_save_%d" % OS.get_process_id()
var authored: bool


func _initialize() -> void:
	_run.call_deferred()


func ck(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + detail)


func frames() -> void:
	for i: int in 6:
		await process_frame


func write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func write_seed() -> void:
	var state := SaveStore.default_state()
	var p := Player.new(state.player, func() -> String: return YESTERDAY)
	for n: int in range(1, 61):
		p.claim_stage(n)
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
	var prior := OS.get_environment("OD_ZR_V4_FIXTURE")
	if prior != "":
		# Optional exact frozen old-decoder fixture, separately verified by QA.
		DirAccess.make_dir_recursive_absolute(scratch)
		var bytes := FileAccess.get_file_as_string(prior)
		write(scratch.path_join(SaveStore.MAIN), bytes)
		ck(FileAccess.get_file_as_string(scratch.path_join(SaveStore.MAIN)) == bytes, "uses exact copied legacy v4 bytes")
	else:
		ck(SaveStore.new(scratch).save_state(state) == OK, "writes isolated stage60 v4 fixture via Player + SaveStore")


func mount() -> void:
	if is_instance_valid(app):
		app.free()
	app = MainScene.instantiate()
	app.save_directory = scratch
	app.today = func() -> String: return TODAY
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
		var label := node as Label
		out.append(label.text)
	return "\n".join(out)


func test_future_v5() -> void:
	var path := scratch.path_join("future")
	DirAccess.make_dir_recursive_absolute(path)
	var raw := SaveStore.default_state()
	raw.version = 5
	raw.player.claimed = GameData.stage_count() + 1
	var body := JSON.stringify(raw)
	var file := path.path_join(SaveStore.MAIN)
	var future := JSON.stringify({"version":5,"revision":17,"checksum":("5\n17\n" + body).sha256_text(),"body":body})
	write(file, future)
	var store := SaveStore.new(path)
	store.load_state()
	ck(store.last_load_status == "newer", "same-schema save from a build with more stages is not truncated")
	ck(store.save_state(SaveStore.default_state()) == ERR_UNAVAILABLE and store.erase() == ERR_UNAVAILABLE
		and store.archive() == ERR_UNAVAILABLE and FileAccess.get_file_as_string(file) == future,
		"same-schema future save refuses all writes, erase, and archive without changing bytes")


func test_authored_route() -> void:
	app.go("map", {"stage": 61})
	await frames()
	var locked_map: Control = app.screen
	var locked_tab := tab(locked_map, 7)
	ck(locked_tab != null and locked_tab.disabled and locked_map.selected == 60 and not locked_map.stage_buttons[60].disabled
		and "Đọc đoạn kết màn 60" in locked_map.route_note.text and locked_map.route_note.is_visible_in_tree(), "native chapter7 locked and stage60 replay remains accessible")
	app.open_stage(61)
	ck(app.screen == locked_map and app.battle == null and app.player.claim_stage(61).reason == "epilogue_pending",
		"direct route and direct award cannot bypass ending")
	app.go("home")
	await frames()
	ck(app.screen.primary_button.text == "Đọc đoạn kết", "yard presents ending CTA, not misleading stage61")
	app.screen.primary_button.pressed.emit()
	await frames()
	app.store.stop_after = "tmp_partial"
	app.screen.primary_button.pressed.emit()
	await frames()
	ck(app.unsaved == "failed" and app.max_open_stage() == 60
		and EPILOGUE not in SaveStore.new(scratch).load_state().player.seen,
		"failed acknowledgement remains locked and did not change persisted receipt")
	app.open_stage(61)
	ck(app.battle == null, "failed acknowledgement cannot open native stage61")
	app.store.stop_after = ""
	app.retry_save()
	await frames()
	await mount()
	var before_text := FileAccess.get_file_as_string(scratch.path_join(SaveStore.MAIN))
	var before: Dictionary = app.player.state.duplicate(true)
	ck(app.screen_name == "home" and EPILOGUE in before.seen and app.max_open_stage() == 61,
		"acknowledgement persisted and unlocks exactly 61 after reload")
	ck(int(JSON.parse_string(before_text).version) == 4, "acknowledgement still encoded as legacy v4")
	var locale := OdLocale.language
	ck(OdLocale.change("en") == OK, "native EN preference")
	for dims: Vector2i in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(1280, 720)]:
		root.size = dims
		app.go("map")
		await frames()
		var map: Control = app.screen
		var t := tab(map, 7)
		var chapter_count: int = GameData.data().campaign.stages.filter(
			func(stage: Dictionary) -> bool: return int(stage.chapter) == 7).size()
		var suffix := "%d/%d cleared" % [0, chapter_count]
		ck(t != null and not t.disabled and t.text == "Floodplain" and t.size.y >= 44
			and map.selected == 61 and not ("Temporary art" in map.route_status.text) and suffix in map.route_status.text
			and map._field.texture.resource_path == "res://assets/bg/map-dong-nuoc.webp",
			"%s unlocked chapter7, real map, bounded authored count" % dims)
		ck(map.fight_button.size.y >= 44 and map.stage_buttons[61].size.y >= 44 and
			map.fight_button.text == "Fight stage 61" and "[drop]" not in screen_text(map) and
			"Ferry Landing" in screen_text(map) and "1" in screen_text(map) and "10 stones" in screen_text(map) and
			"Arrows show the current." in screen_text(map), "%s playable localized title/tip/preview/action" % dims)
		if dims == Vector2i(320, 568):
			ck(map.fight_button.size.y >= 56 and root.get_visible_rect().encloses(map.fight_button.get_global_rect()), "EN320 M61 primary CTA fully visible after qualified art")
		ck(not map.stage_buttons.has(GameData.stage_count() + 1) and
			(not map.stage_buttons.has(62) or map.stage_buttons[62].disabled), "%s locks next and never fabricates stages" % dims)
		if GameData.stage_count() >= 63:
			var boss_node: Button = map.stage_buttons[63]
			ck(boss_node.disabled and boss_node.size.is_equal_approx(Vector2(96, 96)) and "Boss 63" in screen_text(boss_node)
				and map.stage_buttons[62].size.is_equal_approx(Vector2(58, 58)), "%s locked frontier boss has explicit native boss marker" % dims)
	var screen: Control = app.screen
	screen.fight_button.pressed.emit()
	await frames()
	var battle: BattleScreen = app.battle
	ck(battle != null and battle.stage.id == 61, "real Main→Map→formation stage61")
	if battle == null:
		return
	battle.finish_loading()
	ck(battle.board.background != null and battle.board.background.resource_path == "res://assets/bg/ground-dong-nuoc.webp", "M61 actual qualified Board background")
	battle.set_process(false)
	var trial := DogBattle.create(battle.stage, battle.formation, battle.squad, battle.foe_pm)
	trial.record_events = false
	ck(trial.run().outcome == "won", "boosted deterministic stage61 formation can win")
	battle.start_button.pressed.emit()
	for click_index in 3:
		if battle.speed == 4: break
		battle.speed_button.pressed.emit()
	battle.skip_intro()
	for i: int in 2800:
		if battle.mode == BattleScreen.Mode.RESULT:
			break
		battle._process(0.25)
	if battle.sim == null:
		ck(false, "real stage61 simulation initialized")
		return
	ck(battle.mode == BattleScreen.Mode.RESULT and battle.sim.outcome == "won" and app.player.state.claimed == 61,
		"real stage61 battle win at tick %d" % battle.sim.tick)
	var saved: Dictionary = SaveStore.new(scratch).load_state()
	var envelope: Variant = JSON.parse_string(FileAccess.get_file_as_string(scratch.path_join(SaveStore.MAIN)))
	ck(saved.version == 5 and int(envelope.version) == 5 and saved.player.claimed == 61
		and app.state.version == 5, "atomic first 61 clear crosses to v5")
	ck(FileAccess.get_file_as_string(scratch.path_join(SaveStore.BACKUP)) == before_text, "crossing retains byte-exact v4 backup")
	ck(saved.player.rice == before.rice + 1320 and saved.player.stone == before.stone + 10
		and saved.player.bag == before.bag and saved.player.shards == before.shards and saved.player.dogs == before.dogs
		and saved.player.coins == before.coins and saved.player.treats == before.treats
		and saved.player.tower_cleared == before.tower_cleared and saved.player.weekly_last_paid == before.weekly_last_paid,
		"first-clear receipt is exactly 1320 rice/10 stones, no gear/shards/dogs or side-mode mutation")
	ck(not app.player.claim_stage(61).ok and app.player.state.rice == saved.player.rice, "first-clear payout is not duplicable")
	ck(app.player.daily_status().finished, "authorized stage61 battle fills daily quest")
	var chest: Dictionary = app.player.claim_daily("chest", TODAY)
	ck(chest.ok and app.player.daily_status().basis == 60 and chest.reward.rice == 2600, "daily chest basis still caps at 60")
	print("ZR61 performance-independent smoke: ", battle.sim.outcome, " / ", battle.sim.tick, " ticks; save ",
		ProjectSettings.globalize_path(scratch.path_join(SaveStore.MAIN)))
	battle.result_panel.list_button.pressed.emit()
	await frames()
	ck(app.screen_name == "reward" and app.screen.results.size() == 1 and app.screen.results[0].first,
		"native post-battle results show first clear")
	await mount()
	ck(app.player.state.claimed == 61 and app.max_open_stage() == mini(GameData.stage_count(), 62)
		and app.screen_name == "home", "v5 reload enables exactly the next authored stage")
	app.go("map", {"stage": 61})
	await frames()
	var copy := Player.new(app.player.state.duplicate(true), func() -> String: return TODAY)
	var replay := copy.replay_reward(61)
	ck(replay.ok and replay.reward.rice == 396 and replay.reward.stone == 3 and
		"396 rice + 3 stones" in screen_text(app.screen), "actual replay receipt matches preview and has no first-clear perks")
	OdLocale.change(locale)


func _run() -> void:
	root.size = Vector2i(320, 568)
	authored = GameData.stage_count() > 60
	write_seed()
	var file := scratch.path_join(SaveStore.MAIN)
	var byte_exact := FileAccess.get_file_as_string(file)
	ck(JSON.parse_string(byte_exact).version == 4, "legacy fixture envelope v4")
	await mount()
	ck(app.player.state.claimed == 60 and app.state.version == 4 and app.screen_name == "reward"
		and app.store.last_load_status == "ok" and FileAccess.get_file_as_string(file) == byte_exact,
		"opening v4 stage60 preserves exact bytes and unread ending")
	if authored:
		await test_authored_route()
	else:
		ck(app.max_open_stage() == 60 and not app.player.frontier_story_pending(),
			"foundation branch only: untouched legacy cap, no fabricated stage61")
	test_future_v5()
	if is_instance_valid(app):
		for node: Node in app.find_children("*", "AudioStreamPlayer", true, false):
			node.stop()
			node.stream = null
		app.free()
	for i: int in 30:
		await process_frame
	print("PASS" if failures == 0 else "FAIL", " ZR MAP SAVE ", checks - failures, "/", checks, " mode=",
		"authored native route" if authored else "compatibility only; no stage61 in this branch")
	quit(0 if failures == 0 else 1)
