extends SceneTree
const MAIN := preload("res://ui/main.tscn")
var checks := 0
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL version: ", why)

func frames() -> void:
	for i: int in 8:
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
	var version := str(ProjectSettings.get_setting("application/config/version"))
	var format := RegEx.new()
	format.compile("^(0[1-9]|[12][0-9]|3[01])\\.(0[1-9]|1[0-2])\\.[0-9]{4}-patch[0-9]{3}$")
	ck(format.search(version) != null, "canonical project version uses dd.mm.yyyy-patchxxx")
	var export_config := ConfigFile.new()
	ck(export_config.load("res://export_presets.cfg") == OK and export_config.get_value("preset.0.options", "version/name", "missing") == "", "Android inherits canonical project version name")
	OdLocale.preference_path = "user://version_pref_%d.cfg" % OS.get_process_id()
	for progressed: bool in [false, true]:
		OdLocale.change("vi")
		var app: Control = MAIN.instantiate()
		app.save_directory = "user://version_case_%s_%d" % [progressed, OS.get_process_id()]
		app.bench_enabled = false
		app.playtest_enabled = progressed
		root.add_child(app)
		await frames()
		if progressed:
			app.player.claim_stage(1)
			app.save_now()
		app.go("settings")
		await frames()
		var before: Dictionary = app.player.state.duplicate(true)
		for lang: String in ["vi", "en", "vi"]:
			var screen: Control = app.screen
			var scroll := screen.body.get_parent() as ScrollContainer
			scroll.ensure_control_visible(screen.language_buttons[lang])
			await frames()
			await click(screen.language_buttons[lang].get_global_rect().get_center())
			var label: Label = screen.version_label
			var expected := ("Version " if lang == "en" else "Phiên bản ") + version
			ck(OdLocale.language == lang and label.text == expected, lang + " updates actual displayed identifier")
			var bounds := root.get_visible_rect()
			ck(label.is_visible_in_tree() and bounds.encloses(label.get_global_rect()), lang + " pinned footer visible")
			ck(label.get_total_character_count() == expected.length() and label.get_minimum_size().x <= label.size.x, lang + " entire version fits")
			ck(bounds.encloses(screen.back_button.get_global_rect()) and not screen.back_button.get_global_rect().intersects(label.get_global_rect()), lang + " footer Back visible, disjoint")
			if root.size == Vector2i(320,568):
				var transform := root.get_final_transform()
				ck((transform * screen.language_buttons[lang].get_global_rect()).position.y <= 105 and (transform * screen.sound_button.get_global_rect()).position.y <= 177 and (transform * screen.speed_buttons[1].get_global_rect()).position.y <= 255, lang + " regular settings controls within agreed top geometry")
				ck(scroll.get_global_rect().encloses(screen.handbook_button.get_global_rect()), lang + " real Handbook initially visible")
				if progressed:
					ck(screen.handbook_button.global_position.y < screen.log_button.global_position.y, lang + " Handbook ahead of conditional logs")
			# Scroll settings, not the pinned version/footer; all previous actions remain accessible.
			var controls: Array[Button] = [screen.sound_button, screen.speed_buttons[1], screen.speed_buttons[2], screen.speed_buttons[4], screen.handbook_button, screen.erase_button]
			if progressed:
				controls.append_array([screen.log_button, screen.clear_log_button, screen.new_player_button])
			for control: Button in controls:
				scroll.ensure_control_visible(control)
				await frames()
				ck(scroll.get_global_rect().encloses(control.get_global_rect()) and not control.get_global_rect().intersects(label.get_global_rect()), lang + " existing control reachable")
			ck(not label.get_global_rect().intersects(scroll.get_global_rect()), lang + " version remains pinned outside scroll")
		ck(app.player.state == before, "version display and locale changes do not alter player data")
		await click(app.screen.back_button.get_global_rect().get_center())
		ck(app.screen_name == "home", "real Back callback")
		app.queue_free()
		await frames()
	print("VERSION ", version)
	print("PASS " if fails == 0 else "FAIL ", checks - fails, "/", checks, " build version checks")
	quit(0 if fails == 0 else 1)
