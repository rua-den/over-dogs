extends SceneTree
## Native entry to Z-O from real #72 victory and same-schema v5 migration.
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
var scratch := "user://test_zo_save_%d" % OS.get_process_id()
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
	for n: int in range(1, 72):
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
	ck(SaveStore.new(scratch).save_state(state) == OK, "isolated v5 fixture clear71")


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
	if n in [73, 74, 75]:
		var qualified: String = "ground-quy-dao-vanh-dai" if n == 74 else "ground-phong-tuyen-quy-dao"
		ck(battle.board.background != null and battle.board.background.resource_path == "res://assets/bg/%s.webp" % qualified, "actual qualified C11 default/override Board %d" % n)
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
		print("Orbital seam actual stage=", n, " outcome=", battle.sim.outcome, " ticks=", battle.sim.tick,
			" board=", battle.board.mismatch(), " save=", ProjectSettings.globalize_path(app.save_directory.path_join(SaveStore.MAIN)))
		battle.result_panel.list_button.pressed.emit()
		await frames()
		ck(app.screen_name == "reward" and app.screen.results.size() == 1 and app.screen.results[0].first,
			"actual reward screen %d" % n)
	return won


func check_locked_orbit() -> void:
	for dims: Vector2i in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(1280, 720)]:
		root.size = dims
		app.go("map", {"stage": 73})
		await frames()
		var map: Control = app.screen
		var orbital := tab(map, 11)
		ck(map.selected == 72 and (orbital == null if GameData.stage_count() == 72 else orbital != null and orbital.disabled),
			"%s chapter11 not entered before true 72 victory" % dims)
		var state: Dictionary = app.player.state.duplicate(true)
		app.open_stage(73)
		ck(app.battle == null and app.screen == map and not app.player.claim_stage(73).ok
			and app.player.state == state, "%s direct route/receipt73 blocked before72" % dims)


func check_unlocked_orbit() -> void:
	var language := OdLocale.language
	for code: String in ["vi", "en"]:
		ck(OdLocale.change(code) == OK, "change locale " + code)
		for dims: Vector2i in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(1280, 720)]:
			root.size = dims
			app.go("map")
			await frames()
			var map: Control = app.screen
			var orbital := tab(map, 11)
			var nodes: Array = GameData.data().campaign.stages.filter(func(s: Dictionary) -> bool: return s.chapter == 11)
			var expected:= "Chương 11 · Đã qua 0/%d màn" % nodes.size() if code == "vi" else "Chapter 11 · 0/%d cleared" % nodes.size()
			ck(orbital != null and not orbital.disabled and orbital.text == ("Phòng tuyến quỹ đạo" if code == "vi" else "Orbital defense")
				and orbital.size.y >= 44 and map.selected == 73 and expected in map.route_status.text
				and not (("Nền tạm" if code == "vi" else "Temporary art") in map.route_status.text)
				and map._field.texture.resource_path == "res://assets/bg/map-phong-tuyen-quy-dao.webp", "%s %s chapter11 count and qualified map art truthful" % [code, dims])
			ck(map.stage_buttons.size() == nodes.size() and map.stage_buttons[73].size.is_equal_approx(Vector2(58, 58)) and map.fight_button.size.y >= 44,
				"%s %s complete actual buttons, ordinary 73 marker and touch heights" % [code, dims])
			var map_rect: Rect2 = app._host.get_global_rect().grow(1.0)
			var tab_rect: Rect2 = orbital.get_global_rect()
			ck(map.chapter_scroll != null and map.chapter_scroll.get_global_rect().grow(1.0).encloses(tab_rect)
				and map_rect.encloses(map.fight_button.get_global_rect()) and map.fight_button.size.y >= 56.0,
				"%s %s active eleventh tab scrolled into view and full-height fight CTA in viewport" % [code, dims])
			ck(map.trail_scroll.get_global_rect().grow(1.0).encloses(map.stage_buttons[73].get_global_rect()),
				"%s %s active stage73 route marker fully visible" % [code, dims])
			ck(not map.stage_buttons.has(GameData.stage_count() + 1) and
				(not map.stage_buttons.has(74) or map.stage_buttons[74].disabled), "%s %s locked/nonexistent74+" % [code, dims])
			var source_tip: String = GameData.stage(73).tip
			var rendered_tip := OdLocale.text(source_tip)
			ck(not rendered_tip.is_empty() and (rendered_tip == source_tip if code == "vi" else rendered_tip != source_tip),
				"%s stage73 actual hint localized" % code)
			ck(map.fight_button.text == ("Đánh màn 73" if code == "vi" else "Fight stage 73")
				and ("Bệ phóng" if code == "vi" else "Launch pad") in screen_text(map) and
				("%s cơm" if code == "vi" else "%s rice") % Player.group(1560) in screen_text(map) and
				("10 đá" if code == "vi" else "10 stones") in screen_text(map) and
				rendered_tip in screen_text(map), "%s %s localized title, mechanic, and exact first receipt" % [code, dims])
			print("ORBIT CTA 73 locale=", code, " viewport=", dims,
				" cta=", map.fight_button.get_global_rect(), " host=", app._host.get_global_rect())
			if map.stage_buttons.has(74):
				ck(map.stage_buttons[74].size.is_equal_approx(Vector2(58, 58)), "%s %s ordinary 74 marker" % [code, dims])
			if map.stage_buttons.has(75):
				var node: Button = map.stage_buttons[75]
				ck(node.disabled and node.size.is_equal_approx(Vector2(96, 96)) and
					("Trùm 75" if code == "vi" else "Boss 75") in screen_text(node), "%s %s actual boss75 marker" % [code, dims])
	OdLocale.change(language)


func route_orbit(legacy: String) -> void:
	if legacy != "":
		var old_path := scratch.path_join("legacy72")
		DirAccess.make_dir_recursive_absolute(old_path)
		var bytes := FileAccess.get_file_as_string(legacy)
		write(old_path.path_join(SaveStore.MAIN), bytes)
		await mount(old_path)
		ck(app.player.state.claimed == 72 and app.state.version == 5 and app.screen_name == "home" and
			app.store.last_load_status == "ok" and FileAccess.get_file_as_string(old_path.path_join(SaveStore.MAIN)) == bytes,
			"exact old #72 v5 bytes load without rewrite")
	var path: String = app.save_directory
	var file := path.path_join(SaveStore.MAIN)
	# New QA calendar day, so stage72 cannot satisfy the later stage73 quest.
	test_day = "2026-12-25"
	await mount(path)
	ck(not app.player.daily_status().finished and app.player.daily_status().basis == 0, "new day awaits stage73 battle")
	var prior_bytes := FileAccess.get_file_as_string(file)
	await check_unlocked_orbit()
	var before: Dictionary = app.player.state.duplicate(true)
	if not await win_stage(73):
		return
	var saved: Dictionary = SaveStore.new(path).load_state()
	var envelope: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	ck(saved.version == 5 and envelope.version == 5 and saved.player.claimed == 73 and app.state.version == 5,
		"same-schema v5 now 73 (no needless version jump)")
	ck(FileAccess.get_file_as_string(path.path_join(SaveStore.BACKUP)) == prior_bytes, "same-schema write retains old72 bytes")
	ck(saved.player.rice == before.rice + 1560 and saved.player.stone == before.stone + 10
		and saved.player.bag == before.bag and saved.player.shards == before.shards and saved.player.dogs == before.dogs
		and saved.player.coins == before.coins and saved.player.treats == before.treats
		and saved.player.tower_cleared == before.tower_cleared and saved.player.weekly_last_paid == before.weekly_last_paid,
		"73 first clear exactly +1560 rice/10 stone; no bag/shard/dog/side-mode change")
	var first_receipt: Dictionary = app.screen.results[0].reward
	ck(first_receipt.rice == 1560 and first_receipt.stone == 10 and first_receipt.shards.is_empty()
		and first_receipt.item == "" and first_receipt.dog == "" and first_receipt.tier == 0,
		"actual native stage73 receipt has no new shards/item/dog/tier")
	ck(not app.player.claim_stage(73).ok and app.player.state.rice == saved.player.rice,
		"first clear cannot duplicate")
	ck(app.player.daily_status().finished, "real 73 qualifies daily quest")
	var copy := Player.new(app.player.state.duplicate(true), func() -> String: return test_day)
	var chest := copy.claim_daily("chest", test_day)
	ck(chest.ok and copy.daily_status().basis == 60 and chest.reward.rice == 2600,
		"daily income basis capped at60 beyond orbit")
	await mount(path)
	ck(app.player.state.claimed == 73 and app.max_open_stage() == mini(GameData.stage_count(), 74)
		and app.screen_name == "home", "73 reload unlocks only actual next73/74")
	var code := OdLocale.language
	OdLocale.change("en")
	app.go("map", {"stage": 73})
	await frames()
	var p := Player.new(app.player.state.duplicate(true), func() -> String: return test_day)
	var replay := p.replay_reward(73)
	ck(replay.ok and replay.reward.rice == 468 and replay.reward.stone == 3 and "468 rice + 3 stones" in screen_text(app.screen),
		"replay receipt and EN preview match +468/+3")
	OdLocale.change("vi")
	app.go("map", {"stage": 73})
	await frames()
	ck("468 cơm + 3 đá" in screen_text(app.screen), "VI replay preview matches")
	OdLocale.change(code)
	# Adjacent authored content gets genuine sequential receipts, never placeholders.
	# A #73-only build ends here; new #74/#75 are exercised as soon as authored.
	for n: int in range(74, mini(75, GameData.stage_count()) + 1):
		if not await route_later(n, path):
			return


func route_later(n: int, path: String) -> bool:
	var initial := OdLocale.language
	await mount(path)
	ck(app.player.state.claimed == n - 1 and app.max_open_stage() == n, "native unlock exactly stage%d" % n)
	var before: Dictionary = app.player.state.duplicate(true)
	var title: String = "Vành đai vệ tinh" if n == 74 else "Trạm chắn"
	var translated: String = "Satellite belt" if n == 74 else "Shield station"
	for code: String in ["vi", "en"]:
		OdLocale.change(code)
		for dims: Vector2i in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(1280, 720)]:
			root.size = dims
			app.go("map")
			await frames()
			var page: Control = app.screen
			var host: Rect2 = app._host.get_global_rect()
			var cta: Rect2 = page.fight_button.get_global_rect()
			ck(host.grow(1.0).encloses(cta) and cta.size.y >= 56.0,
				"native stage%d %s %s full fight CTA within host (cta=%s host=%s)" % [n, code, dims, cta, host])
			ck(page.trail_scroll.get_global_rect().grow(1.0).encloses(page.stage_buttons[n].get_global_rect()),
				"native stage%d %s %s active route marker fully visible" % [n, code, dims])
			print("MAP CTA stage=", n, " locale=", code, " viewport=", dims, " cta=", cta, " host=", host)
		var map: Control = app.screen
		var labels := screen_text(map)
		var expected := title if code == "vi" else translated
		var source_tip: String = GameData.stage(n).tip
		var tip := OdLocale.text(source_tip)
		ck(not tip.is_empty() and (tip == source_tip if code == "vi" else tip != source_tip), "actual localized later tip %d %s" % [n, code])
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
		"actual 74/75 v5 receipt exact, no item/shards/dog")
	var actual: Dictionary = app.screen.results[0].reward
	ck(actual.rice == 100 + 20 * n and actual.stone == 10 and actual.shards.is_empty()
		and actual.item == "" and actual.dog == "" and actual.tier == 0, "stage%d native receipt has no new shards/item/dog/tier" % n)
	ck(not app.player.claim_stage(n).ok and app.player.state.rice == saved.player.rice, "stage%d receipt never duplicates" % n)
	await mount(path)
	ck(app.player.state.claimed == n and app.max_open_stage() == mini(n + 1, GameData.stage_count()), "reload stage%d exact authored cap" % n)
	var copy := Player.new(app.player.state.duplicate(true), func() -> String: return test_day)
	var replay := copy.replay_reward(n)
	OdLocale.change("en")
	app.go("map", {"stage": n})
	await frames()
	ck(replay.ok and replay.reward.stone == 3 and replay.reward.rice == (100 + 20 * n) * 3 / 10
		and "%d rice + 3 stones" % replay.reward.rice in screen_text(app.screen), "stage%d EN exact replay preview" % n)
	OdLocale.change("vi")
	app.go("map", {"stage": n})
	await frames()
	ck("%d cơm + 3 đá" % replay.reward.rice in screen_text(app.screen), "stage%d VI exact replay preview" % n)
	OdLocale.change(initial)
	return true


func _run() -> void:
	root.size = Vector2i(390, 844)
	var initial_locale := OdLocale.language
	OdLocale.change("vi")
	write_seed()
	await mount()
	await check_locked_orbit()
	if await win_stage(72):
		ck(app.player.state.claimed == 72 and app.state.version == 5, "actual 72 persisted in v5")
		var keep := scratch.path_join(SaveStore.MAIN)
		var old_bytes := FileAccess.get_file_as_string(keep)
		var fixture := OS.get_environment("OD_ZO_EXPORT_STAGE72")
		if fixture != "":
			ck(not FileAccess.file_exists(fixture), "never overwrite exported QA checkpoint")
			if not FileAccess.file_exists(fixture):
				write(fixture, old_bytes)
				print("Exported actual v5 claim72 SHA256=", FileAccess.get_sha256(fixture))
		await mount()
		ck(FileAccess.get_file_as_string(keep) == old_bytes, "new load leaves saved stage72 bytes unchanged")
		if GameData.stage_count() > 72:
			await route_orbit(OS.get_environment("OD_ZO_V5_FIXTURE"))
		else:
			ck(app.max_open_stage() == 72 and app.screen.primary_button.text == "Chơi lại màn 72", "older 72 build preserves its actual ending")
	OdLocale.change(initial_locale)
	if is_instance_valid(app):
		for node: Node in app.find_children("*", "AudioStreamPlayer", true, false):
			node.stop()
			node.stream = null
		app.free()
	await frames(30)
	print("PASS" if failures == 0 else "FAIL", " ZO MAP SAVE ", checks - failures, "/", checks,
		" actual authored route" if GameData.stage_count() > 72 else " foundation72; no stage73 authored")
	quit(0 if failures == 0 else 1)
