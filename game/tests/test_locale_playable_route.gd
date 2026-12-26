extends SceneTree
## Native EN route and side-menu proof; no translation of gameplay data or user names.
const Screen := preload("res://ui/battle_screen.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
var checks := 0
var fails := 0

func _initialize() -> void: call_deferred("_run")

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL EN route: ", why)

func frames() -> void:
	for i in 6: await process_frame

func intro_ready(button: Button) -> void:
	var deadline := Time.get_ticks_msec() + 1000
	while button.disabled and Time.get_ticks_msec()<deadline:
		await process_frame
	check(not button.disabled,"deliberate Intro input available")

func labels_under(node: Node) -> Array[String]:
	var found: Array[String] = []
	for child: Node in node.find_children("*", "Label", true, false):
		found.append(child.text)
	return found

func _run() -> void:
	var old_path := OdLocale.preference_path
	var cfg := "user://locale-route-%d.cfg" % Time.get_ticks_usec()
	OdLocale.preference_path = cfg
	OdLocale.load_preference()
	var dir := "user://test_locale_route_%d" % Time.get_ticks_usec()
	var old_volume := Sfx.volume
	Sfx.volume = 0.0
	var main: Control = preload("res://ui/main.tscn").instantiate()
	main.save_directory = dir
	main.playtest_enabled = false
	main.bench_enabled = false
	root.size = Vector2i(390,844)
	root.add_child(main)
	await frames()
	check(main.screen_name == "intro", "native intro")
	var intro: Control = main.screen
	intro.name_edit.text = "Cún của tôi"
	intro.language_buttons.en.pressed.emit()
	intro.primary_button.pressed.emit()
	await frames()
	check(intro.prompt_label.text == "Cún của tôi is hungry.","English feed; preserve chosen name")
	await intro_ready(intro.primary_button)
	intro.primary_button.pressed.emit()
	await frames()
	check(intro.prompt_label.text.ends_with("Cún của tôi."), "English intro message")
	await intro_ready(intro.primary_button)
	intro.primary_button.pressed.emit()
	await frames()
	check(main.screen_name == "map" and main.screen.fight_button.text == "Place pups", "English instructional map")
	main.screen.stage_buttons[1].pressed.emit()
	main.screen.fight_button.pressed.emit()
	await frames()
	var b: Screen = main.battle
	check(b != null and b.stage_name == "Bamboo Lane","actual English battle title")
	if b != null:
		b.finish_loading()
		b.set_process(false)
		check(b._count_label.text.begins_with("Pups "), "English dynamic battle count")
		b.tap_cell(b.formation[0])
		check(b.board.card.visible, "unit card opens")
		check(b.start_button.get_minimum_size().x > 0, "translated button shaped")
		for pair: Array in [[b.back_button, "Back"], [b.team_button, "Team"], [b.reset_button, "Reset formation"]]:
			var icon_button: Button = pair[0]
			check(icon_button.text.is_empty() and icon_button.icon != null and icon_button.accessibility_name == pair[1]
				and icon_button.tooltip_text == pair[1] and icon_button.icon_alignment == HORIZONTAL_ALIGNMENT_CENTER
				and icon_button.custom_minimum_size.x >= 52 and icon_button.custom_minimum_size.y >= 52, "icon-first " + String(pair[1]))
		b.tap_cell(b.board.coach_cell)
		b.start_button.pressed.emit()
		b.skip_intro()
		check(b.pause_button.text.is_empty() and b.pause_button.accessibility_name == "Pause" and b.pause_button.icon != null, "pause icon semantics")
		b.pause_button.pressed.emit()
		check(b.paused and b.pause_button.accessibility_name == "Resume" and b.pause_button.tooltip_text == "Resume" and b.pause_button.icon != null, "play icon semantics")
		b.pause_button.pressed.emit()
		check(not b.paused and b.pause_button.accessibility_name == "Pause", "resume restores pause")
		b.set_speed(4)
		for tick in 8000:
			if b.mode == Screen.Mode.RESULT: break
			b._process(0.125)
		check(b.mode == Screen.Mode.RESULT and b.sim.outcome == "won","real stage1 native battle win")
		check(b.result_panel.reason_label.text == "The pack defeated every monster.","English real result")
		check(b.result_panel.seconds_label.text.begins_with("Bamboo Lane · ") and b.result_panel.seconds_label.text.ends_with(" sec"),"English result date and stage")
		check(b.result_panel.rows[0].text.begins_with("damage "),"English contribution row")
		check(b.result_panel.title_label.tr(b.result_panel.title_label.text) == "VICTORY"
			and b.result_panel.title_label.get_total_character_count() == "VICTORY".length(), "English title actually shaped")
		check(b.result_panel.replay_button.tr(b.result_panel.replay_button.text) == "Replay" and
			b.result_panel.formation_button.accessibility_name == "Change formation" and not b.result_panel.formation_button.is_visible_in_tree()
			and b.result_panel.list_button.accessibility_name == OdLocale.text("Đón %s về đàn", GameData.dog("muc").name) and b.result_panel.list_button.text == b.result_panel.list_button.accessibility_name and b.result_panel.list_button.is_visible_in_tree(), "native result CTA resolved English")
		check(main.player.state.claimed == 1 and main.player.state.name == "Cún của tôi","progress/id/name preserved")
		b.result_panel.list_button.pressed.emit()
		await frames()
		check(main.screen_name == "reward","native result transitions to reward (dynamic reward lane not covered)")
	main.go("map",{"stage":2})
	await frames()
	check(main.screen.title_label.tr(main.screen.title_label.text) == "Map"
		and main.screen.title_label.get_total_character_count() == 3,"English Map header actually shaped")
	check(main.screen.route_status.text == "Chapter 1 · 1/10 cleared","English chapter status")
	check(main.screen.fight_button.text == "Fight stage 2","English stage button")
	check(main.screen.back_button.text.is_empty() and main.screen.back_button.icon != null and main.screen.back_button.accessibility_name == "Back" and main.screen.back_button.tooltip_text == "Back", "common footer Back icon")
	var map_labels := labels_under(main.screen._info)
	check(map_labels.has("Stage 2 · Back Garden"),"localized real map stage")
	check(map_labels.any(func(t: String) -> bool: return t.begins_with("Reward: ") and t.contains("rice")),"localized reward preview")
	var money: String = main.screen.money_label.tooltip_text
	check(money.begins_with("Rice ") and money.contains("Stones "),"English top resources")
	# Fixture only unlocks previous stages to inspect real side menus. Not a playtest of those stages.
	for n in range(2,31):
		check(main.player.claim_stage(n).ok, "fixture to side mode %d" % n)
	# Actual loss with weak prior-receipt fixture, not a forged ResultPanel.
	main.open_stage(30)
	await frames()
	var losing: Screen = main.battle
	losing.finish_loading()
	losing.set_process(false)
	losing.start_button.pressed.emit()
	losing.skip_intro()
	losing.set_speed(4)
	for tick in 8000:
		if losing.mode == Screen.Mode.RESULT: break
		losing._process(0.125)
	check(losing.mode == Screen.Mode.RESULT and losing.sim.outcome == "lost", "actual stage30 weak party loses")
	if losing.mode == Screen.Mode.RESULT:
		check(losing.result_panel.title_label.tr(losing.result_panel.title_label.text) == "DEFEAT"
			and losing.result_panel.title_label.get_total_character_count() == 6
			and losing.result_panel.replay_button.tr(losing.result_panel.replay_button.text) == "Replay",
			"English actual defeat title/CTA translated and shaped")
	main.go("tower")
	await frames()
	check(main.screen_name == "tower" and main.screen._floor_status.text == "Floor 1 · Fast monsters","English Tower detail")
	check(main.screen.primary_button.text == "Fight floor 1","English Tower action")
	main.go("weekly")
	await frames()
	check(main.screen_name == "weekly" and main.screen.count_label.text.ends_with("selected · Tap again to remove"),"English Weekly selection")
	var loaners: Array = []
	for id: String in main.screen.dog_buttons:
		if not main.player.state.dogs.has(id):
			loaners.append(main.screen.dog_buttons[id].text)
	check(not loaners.is_empty() and loaners.all(func(t: String) -> bool: return t.ends_with(" · Loaned")),"English weekly loaner labels")
	check(OdLocale.encounter_title(Challenges.tower_stage(30,0,1)) == "Lantern Tower · Floor 1","namespaced tower title")
	check(OdLocale.encounter_title(Challenges.weekly_stage(30,3)).begins_with("Weekly Boss · "),"namespaced weekly title")
	check(GameData.stage(2).name == "Vườn sau", "canonical data untouched")
	main.go("settings")
	await frames()
	var before: Dictionary = main.player.state.duplicate(true)
	main.screen.language_buttons.vi.pressed.emit()
	main.go("map")
	await frames()
	check(main.screen.title_label.tr(main.screen.title_label.text) == "Bản đồ" and
		main.screen.title_label.get_total_character_count() == "Bản đồ".length() and
		main.screen.route_status.text.begins_with("Chương"), "VI same route/title after toggle")
	check(main.player.state == before, "language change does not mutate progress or resources")
	for node: Node in root.find_children("*","AudioStreamPlayer",true,false):
		(node as AudioStreamPlayer).stop()
		(node as AudioStreamPlayer).stream=null
	main.free()
	Sfx.volume=old_volume
	for i in 20: await process_frame
	for n: String in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(n))
	DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute(cfg)
	OdLocale.preference_path=old_path
	OdLocale.load_preference()
	print("%s locale playable route %d/%d" % ["PASS" if fails==0 else "FAIL",checks-fails,checks])
	quit(0 if fails==0 else 1)
