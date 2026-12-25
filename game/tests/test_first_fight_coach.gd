extends SceneTree
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
var checks := 0
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL ", message)

func frames() -> void:
	for i: int in 6:
		await process_frame

func click(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await frames()

func learn_map(app: Control) -> void:
	ck(app.screen_name == "map" and app.screen.lesson and app.screen.fight_button.disabled, "real map waits for stage selection")
	await click(app.screen.fight_button.get_global_rect().get_center())
	ck(app.battle == null, "disabled map button never starts")
	await click(app.screen.stage_buttons[1].get_global_rect().get_center())
	ck(not app.screen.fight_button.disabled, "real stage selected")
	await click(app.screen.fight_button.get_global_rect().get_center())

func drag(at: Vector2, to: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	root.push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = to
	motion.relative = to - at
	root.push_input(motion, true)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.position = to
	root.push_input(release, true)
	await frames()

func run() -> void:
	root.size = Vector2i(320, 568)
	for lang: String in ["vi", "en"]:
		OdLocale.preference_path = "user://first_coach_%s_%d.cfg" % [lang, OS.get_process_id()]
		OdLocale.change(lang)
		var app: Control = MAIN.instantiate()
		app.save_directory = "user://first_coach_%s_%d" % [lang, OS.get_process_id()]
		app.playtest_enabled = false
		app.bench_enabled = false
		root.add_child(app)
		await frames()
		ck(app.screen_name == "intro", lang + " intro")
		await click(app.screen.primary_button.get_global_rect().get_center())
		await click(app.screen.primary_button.get_global_rect().get_center())
		await click(app.screen.primary_button.get_global_rect().get_center())
		await learn_map(app)
		ck(app.screen_name == "battle", lang + " battle from real onboarding")
		if app.screen_name != "battle":
			app.free()
			continue
		var b: Battle = app.battle
		b.finish_loading()
		b.set_process(false)
		ck(b.coach_step == 0 and b.board.coach_cell == b.formation[0], lang + " step 1 highlights pup")
		ck(b._text_label.text == OdLocale.text("1/3 · Chạm cún dưới mũi tên để xem chiêu."), lang + " first instruction")
		# Wrong side must not advance onboarding.
		await click(b.board.global_position + b.board.centre(0))
		ck(b.coach_step == 0, lang + " wrong tile cannot complete a lesson")
		await click(b.board.global_position + b.board.centre(b.formation[0]))
		ck(b.coach_step == 1 and b.board.card.visible and b.board.coach_cell >= 15, lang + " actual tap reveals skill and destination")
		var skill_name := OdLocale.text(Battle.Texts.SKILLS[b.sim.units[0].skill][0])
		ck(not skill_name.is_empty() and b.board._card_text.text.contains(skill_name), lang + " actual skill name in card")
		var target := b.board.global_position + b.board.centre(b.board.coach_cell)
		ck(not b.board.card.get_global_rect().has_point(target), lang + " skill card leaves suggested tile visible")
		var old := b.formation.duplicate()
		await click(b.board.global_position + b.board.centre(b.board.coach_cell))
		ck(b.coach_step == 2 and b.board.coach_cell == -1 and b.formation != old, lang + " actual legal move advances coach")
		ck(b._text_label.text == OdLocale.text("3/3 · Bạn xếp đội, cún tự đánh. Bấm Bắt đầu!"), lang + " start cue")
		# Play exactly the move the guide suggested (do not reset to a known win).
		await click(b.start_button.get_global_rect().get_center())
		b.skip_intro()
		ck(b.mode == Battle.Mode.FIGHT and b.board.coach_cell == -1, lang + " starts and clears highlight")
		b.set_speed(4)
		for tick: int in 8000:
			if b.mode == Battle.Mode.RESULT:
				break
			b._process(0.125)
		await frames()
		ck(b.mode == Battle.Mode.RESULT and b.sim.outcome == "won" and app.player.state.claimed == 1, lang + " actual first win")
		if b.mode == Battle.Mode.RESULT:
			var reward_button := b.result_panel.list_button
			var label := "View rewards" if lang == "en" else "Xem phần thưởng"
			ck(reward_button.text == label and reward_button.accessibility_name == label and reward_button.tooltip_text == label and reward_button.icon == Battle.UiTheme.icon("chest"), lang + " localized truthful reward action")
			ck(reward_button.has_theme_stylebox_override("normal") and not b.result_panel.formation_button.has_theme_stylebox_override("normal") and not b.result_panel.replay_button.has_theme_stylebox_override("normal"), lang + " rewards alone has primary style")
			var reward_rect := reward_button.get_global_rect()
			var replay_rect := b.result_panel.replay_button.get_global_rect()
			ck(reward_rect.end.y <= replay_rect.position.y and reward_rect.size.x > replay_rect.size.x, lang + " full-width primary before secondary actions")
			var rect := get_root().get_visible_rect()
			for btn: Button in [b.result_panel.list_button, b.result_panel.replay_button, b.result_panel.formation_button]:
				ck(rect.encloses(btn.get_global_rect()) and btn.size.x >= 52 and btn.size.y >= 52, lang + " result CTA inside viewport")
			var credited: int = app.player.state.rice
			await click(b.result_panel.list_button.get_global_rect().get_center())
			ck(app.screen_name == "reward", lang + " actual view reward route")
			ck(app.player.state.claimed == 1 and app.player.state.rice == credited, lang + " viewing does not claim twice")
		var saved: int = app.player.state.claimed
		app.queue_free()
		await frames()
		var restored: Control = MAIN.instantiate()
		restored.save_directory = "user://first_coach_%s_%d" % [lang, OS.get_process_id()]
		restored.playtest_enabled = false
		restored.bench_enabled = false
		root.add_child(restored)
		await frames()
		ck(restored.player.state.claimed == saved, lang + " real reload progression")
		restored.open_stage(1)
		await frames()
		ck(restored.battle.coach_step == -1, lang + " progressed replay not coached")
		# Ordinary result keeps its Back action and Replay really starts a new fight.
		var again: Battle = restored.battle
		again.finish_loading()
		again.set_process(false)
		await click(again.start_button.get_global_rect().get_center())
		again.skip_intro()
		again.set_speed(4)
		for tick: int in 8000:
			if again.mode == Battle.Mode.RESULT:
				break
			again._process(0.125)
		await frames()
		ck(again.mode == Battle.Mode.RESULT and again.result_panel.list_button.text.is_empty() and again.result_panel.list_button.accessibility_name == OdLocale.text("Về") and again.result_panel.replay_button.has_theme_stylebox_override("normal"), lang + " normal result unchanged")
		if again.mode == Battle.Mode.RESULT:
			await click(again.result_panel.replay_button.get_global_rect().get_center())
			ck(again.mode == Battle.Mode.FIGHT and not is_instance_valid(again.result_panel), lang + " actual replay callback")
		restored.queue_free()
		await frames()
		# Alternate input order: dragging is valid but is not proof of a skill view.
		var alt: Control = MAIN.instantiate()
		alt.save_directory = "user://coach_alternate_%s_%d" % [lang, OS.get_process_id()]
		alt.playtest_enabled = false
		alt.bench_enabled = false
		root.add_child(alt)
		await frames()
		for i: int in 3:
			await click(alt.screen.primary_button.get_global_rect().get_center())
		await learn_map(alt)
		var d: Battle = alt.battle
		d.finish_loading()
		d.set_process(false)
		var before := d.formation.duplicate()
		var from := d.board.global_position + d.board.centre(before[0])
		var to := d.board.global_position + d.board.centre(before[1])
		await drag(from, to)
		ck(d.formation[0] == before[1] and d.formation[1] == before[0] and not d.board.card.visible and d.coach_step == 0, lang + " drag-first swap counts placement, not skill")
		ck(d._text_label.text == OdLocale.text("Đã xếp đội! Chạm cún để xem kỹ năng.") and d.start_button.disabled, lang + " skill view still required after drag")
		await click(to)
		ck(d.coach_step == 2 and d.board.card.visible and d.board._card_text.text.contains(skill_name), lang + " inspecting after a drag completes both actions")
		await click(d.reset_button.get_global_rect().get_center())
		ck(d.formation == before and d.coach_step == 2, lang + " reset remains optional")
		await click(d.back_button.get_global_rect().get_center())
		ck(alt.screen_name == "home", lang + " setup Back works with no first clear")
		alt.open_stage(1)
		await frames()
		ck(alt.battle.coach_step == 0 and not alt.battle._coach_moved, lang + " unclaimed stage re-entry starts clean")
		alt.queue_free()
		await frames()
		# Remaining starters: follow only visible controls from intro to real rewards,
		# keep the suggested formation. No reset, seed manipulation or forced win.
		for starter: String in ["bap", "milo"]:
			var choice: Control = MAIN.instantiate()
			choice.save_directory = "user://coach_choice_%s_%s_%d" % [starter, lang, OS.get_process_id()]
			choice.playtest_enabled = false
			choice.bench_enabled = false
			root.add_child(choice)
			await frames()
			await click(choice.screen._choices[starter].get_global_rect().get_center())
			for i: int in 3:
				await click(choice.screen.primary_button.get_global_rect().get_center())
			await learn_map(choice)
			var other: Battle = choice.battle
			other.finish_loading()
			other.set_process(false)
			await click(other.board.global_position + other.board.centre(other.board.coach_cell))
			var other_target := other.board.global_position + other.board.centre(other.board.coach_cell)
			ck(choice.player.starter_id() == starter and other.coach_step == 1 and not other.board.card.get_global_rect().has_point(other_target), lang + " " + starter + " suggested tile remains visible")
			await click(other_target)
			await click(other.start_button.get_global_rect().get_center())
			other.skip_intro()
			other.set_speed(4)
			for tick: int in 8000:
				if other.mode == Battle.Mode.RESULT:
					break
				other._process(0.125)
			await frames()
			ck(other.mode == Battle.Mode.RESULT and other.sim.outcome == "won" and choice.player.state.claimed == 1, lang + " " + starter + " no-reset guided win")
			if other.mode == Battle.Mode.RESULT:
				await click(other.result_panel.list_button.get_global_rect().get_center())
				ck(choice.screen_name == "reward", lang + " " + starter + " real rewards opened")
			choice.queue_free()
			await frames()
	# A fresh player can deliberately skip the lesson, then explicitly press Start.
	var bypass: Control = MAIN.instantiate()
	bypass.save_directory = "user://first_coach_skip_%d" % OS.get_process_id()
	bypass.playtest_enabled = false
	bypass.bench_enabled = false
	root.add_child(bypass)
	await frames()
	for i: int in 3:
		await click(bypass.screen.primary_button.get_global_rect().get_center())
	await learn_map(bypass)
	ck(bypass.battle.coach_step == 0 and bypass.battle.start_button.disabled, "fresh Start is disabled")
	await click(bypass.battle.start_button.get_global_rect().get_center())
	bypass.battle.start()
	ck(bypass.battle.mode == Battle.Mode.SETUP, "early touch or direct start cannot accidentally fight")
	await click(bypass.battle.coach_skip.get_global_rect().get_center())
	ck(bypass.battle.mode == Battle.Mode.SETUP and not bypass.battle.start_button.disabled, "skip unlocks Start without launching")
	bypass.battle.finish_loading()
	bypass.battle.set_process(false)
	await click(bypass.battle.start_button.get_global_rect().get_center())
	ck(bypass.battle.mode == Battle.Mode.FIGHT and bypass.battle.board.coach_cell == -1, "fresh direct Start bypass clears highlight")
	var skipped: Battle = bypass.battle
	skipped.skip_intro()
	skipped.set_speed(4)
	for round_index: int in 2:
		for tick: int in 8000:
			if skipped.mode == Battle.Mode.RESULT:
				break
			skipped._process(0.125)
		await frames()
		if skipped.mode != Battle.Mode.RESULT:
			ck(false, "skipped tutorial reaches real result")
			break
		if round_index == 0:
			await click(skipped.result_panel.replay_button.get_global_rect().get_center())
			ck(skipped.mode == Battle.Mode.FIGHT and bypass.player.state.claimed == 1, "secondary replay after first win remains functional")
			skipped.skip_intro()
		else:
			var back := skipped.result_panel.list_button
			ck(back.text.is_empty() and back.accessibility_name == OdLocale.text("Về"), "ordinary results keep semantic Back")
			await click(back.get_global_rect().get_center())
			ck(bypass.screen_name == "reward" and bypass.player.state.claimed == 1, "ordinary Back routes pending results without advancing twice")
	bypass.queue_free()
	await frames()
	print("PASS " if fails == 0 else "FAIL ", checks - fails, "/", checks, " first-fight coach checks")
	quit(0 if fails == 0 else 1)
