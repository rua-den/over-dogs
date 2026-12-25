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
		ck(app.screen_name == "battle", lang + " battle from real onboarding")
		if app.screen_name != "battle":
			app.free()
			continue
		var b: Battle = app.battle
		b.finish_loading()
		b.set_process(false)
		ck(b.coach_step == 0 and b.board.coach_cell == b.formation[0], lang + " step 1 highlights pup")
		ck(b._text_label.text == OdLocale.text("1/3 · Chạm cún để xem kỹ năng."), lang + " first instruction")
		await click(b.board.global_position + b.board.centre(b.formation[0]))
		ck(b.coach_step == 1 and b.board.card.visible and b.board.coach_cell >= 15, lang + " actual tap reveals skill and destination")
		var old := b.formation.duplicate()
		await click(b.board.global_position + b.board.centre(b.board.coach_cell))
		ck(b.coach_step == 2 and b.board.coach_cell == -1 and b.formation != old, lang + " actual legal move advances coach")
		ck(b._text_label.text == OdLocale.text("3/3 · Bấm Bắt đầu. Cún tự đánh!"), lang + " start cue")
		# Keep the original reliable starting formation after exercising a real move.
		await click(b.reset_button.get_global_rect().get_center())
		ck(b.formation == old and b.coach_step == 2, lang + " reset allowed")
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
			var guide: Label = b.result_panel.find_child("FirstWinCoach", true, false)
			ck(guide != null and guide.text == OdLocale.text("Thắng rồi! Chạm mũi tên để nhận thưởng."), lang + " result guidance")
			var rect := get_root().get_visible_rect()
			ck(guide != null and rect.encloses(guide.get_global_rect()), lang + " result instruction inside viewport")
			for btn: Button in [b.result_panel.list_button, b.result_panel.replay_button, b.result_panel.formation_button]:
				ck(rect.encloses(btn.get_global_rect()) and btn.size.x >= 52 and btn.size.y >= 52, lang + " result CTA inside viewport")
			await click(b.result_panel.list_button.get_global_rect().get_center())
			ck(app.screen_name == "reward", lang + " actual claim reward route")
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
		restored.queue_free()
		await frames()
	# A fresh player can deliberately bypass the coach with Start immediately.
	var bypass: Control = MAIN.instantiate()
	bypass.save_directory = "user://first_coach_skip_%d" % OS.get_process_id()
	bypass.playtest_enabled = false
	bypass.bench_enabled = false
	root.add_child(bypass)
	await frames()
	for i: int in 3:
		await click(bypass.screen.primary_button.get_global_rect().get_center())
	ck(bypass.battle.coach_step == 0 and not bypass.battle.start_button.disabled, "fresh direct Start available")
	bypass.battle.finish_loading()
	bypass.battle.set_process(false)
	await click(bypass.battle.start_button.get_global_rect().get_center())
	ck(bypass.battle.mode == Battle.Mode.FIGHT and bypass.battle.board.coach_cell == -1, "fresh direct Start bypass clears highlight")
	bypass.queue_free()
	await frames()
	print("PASS " if fails == 0 else "FAIL ", checks - fails, "/", checks, " first-fight coach checks")
	quit(0 if fails == 0 else 1)
