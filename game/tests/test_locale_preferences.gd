extends SceneTree
## Real main/intro/settings controls. Locale file isolated from ordinary save.
const Catalog := preload("res://ui/i18n/catalog.gd")
var checks := 0
var fails := 0

func _initialize() -> void: call_deferred("_run")

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL locale: ", why)

func frames() -> void:
	for i in 6: await process_frame

func _run() -> void:
	var original_path: String = OdLocale.preference_path
	var path := "user://locale-test-%d.cfg" % Time.get_ticks_usec()
	OdLocale.preference_path = path
	OdLocale.load_preference()
	check(OdLocale.language == "vi" and OdLocale.text("Cài đặt") == "Cài đặt","default VI")
	check(OdLocale.text("Màn %d · %s", [21,"Vàng"]) == "Màn 21 · Vàng","VI template")
	# Every source and translated template must contain the same sequence of % specifiers.
	var placeholder := RegEx.new()
	placeholder.compile("%(?:%|[sd])")
	for key: String in Catalog.EN:
		var original := placeholder.search_all(key).map(func(v: RegExMatch) -> String: return v.get_string())
		var translated := placeholder.search_all(Catalog.EN[key]).map(func(v: RegExMatch) -> String: return v.get_string())
		check(original == translated, "format shapes %s" % key)
	var dir := "user://test_locale_save_%d" % Time.get_ticks_usec()
	var main: Control = preload("res://ui/main.tscn").instantiate()
	main.save_directory = dir
	main.playtest_enabled = false
	main.bench_enabled = false
	root.size = Vector2i(320,568)
	root.add_child(main)
	await frames()
	check(main.screen_name == "intro","entry intro")
	var intro: Control = main.screen
	intro.name_edit.text = "MiloCún"
	intro.language_buttons.en.pressed.emit()
	await frames()
	check(OdLocale.language == "en","intro English toggle")
	check(intro.name_edit.text == "MiloCún","name not translated or erased")
	check(OdLocale.text("Đón về") == "Adopt","real TranslationServer message")
	# Render path: Label keeps source text but shaping and char-count use the translation.
	check(intro.prompt_label.get_total_character_count() == "1/3 · Pick your first pup".length(),"translation reaches intro Label shaping")
	var view_rect: Rect2 = main.get_viewport_rect()
	print("INTRO locale viewport ",view_rect," VI ",intro.language_buttons.vi.get_global_rect()," EN ",intro.language_buttons.en.get_global_rect())
	check(view_rect.encloses(intro.language_buttons.vi.get_global_rect()) and view_rect.encloses(intro.language_buttons.en.get_global_rect()),"320px intro toggle visible")
	intro.primary_button.pressed.emit()
	await frames()
	check(intro.prompt_label.text == "MiloCún is hungry.","dynamic first-feed line English")
	check(main.player.state.name == "MiloCún","exact saved name")
	var before: Dictionary = main.player.state.duplicate(true)
	main.go("settings")
	await frames()
	check(main.screen_name == "settings","native Settings enters")
	var settings: Control = main.screen
	check(settings.sound_button.text == "Sound: On","dynamic Settings English")
	check(settings.language_buttons.en.icon == settings.UiTheme.icon("check") and settings.language_buttons.vi.icon == null, "selected language has a real check icon")
	check(OdLocale.text("Tải log CSV") == "Download log CSV" and OdLocale.text("Chưa có nhật ký.") == "No log yet.", "existing web log command and no-log message localized")
	print("SETTINGS locale viewport ",view_rect," EN ",settings.language_buttons.en.get_global_rect())
	check(view_rect.encloses(settings.language_buttons.en.get_global_rect()),"320px Settings toggle")
	settings.language_buttons.vi.pressed.emit()
	await frames()
	check(settings.sound_button.text == "Âm thanh: Bật","VI restored without restart")
	check(main.player.state == before,"locale doesn't change gameplay state")
	settings.language_buttons.en.pressed.emit()
	check(OdLocale.language == "en","English persisted")
	OdLocale.language = "vi"
	TranslationServer.set_locale("vi")
	OdLocale.load_preference()
	check(OdLocale.language == "en" and OdLocale.text("Cài đặt") == "Settings","reload persisted locale")
	check(OdLocale.change("xx") == ERR_INVALID_PARAMETER and OdLocale.language == "en","reject unsupported locale")
	check(OdLocale.text("Không có bản dịch riêng 123") == "Không có bản dịch riêng 123","missing-key fallback")
	# User input is always the same text, never treated as a key.
	check(OdLocale.text("%s đói rồi.","Cài đặt") == "Cài đặt is hungry.","don't translate user name")
	main.free()
	for n: String in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(n))
	DirAccess.remove_absolute(dir)
	DirAccess.remove_absolute(path)
	OdLocale.preference_path = original_path
	OdLocale.load_preference()
	if fails == 0: print("PASS locale preferences/UI %d checks" % checks)
	else: printerr("FAILED locale %d/%d" % [fails,checks])
	quit(0 if fails == 0 else 1)
