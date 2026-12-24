extends "finale_route.gd"
## A genuine date advance on a staged late-campaign save opens the split quest.
func _run() -> void:
	folder=OS.get_environment("OD_UI_CAPTURE_DIR")
	if folder=="" or DisplayServer.get_name()=="headless":quit(2);return
	DirAccess.make_dir_recursive_absolute(folder)
	root.size=Vector2i(320,568)
	var dir:=scratch.path_join("day-two")
	deep_fixture(dir,77)
	app=MainScene.instantiate()
	app.save_directory=dir
	app.today=func()->String:return "2026-12-25"
	app.playtest_enabled=false
	root.add_child(app)
	await frames()
	for lang:String in ["vi","en"]:
		OdLocale.language=lang;TranslationServer.set_locale(lang)
		prefix="320x568-"+lang;current=prefix
		app.go("home");app.screen.open_chest();await frames()
		ck(app.screen_name=="daily" and app.screen.quest_button!=null and not app.screen.chest_button.disabled,"genuine day two")
		if app.screen.quest_button!=null:
			visible_geometry(app.screen.quest_button,app._host,"daily quest input",true)
			await snap("day2-quest")
			app.screen.quest_button.pressed.emit()
			ck(app.screen_name=="map","quest CTA really opens map")
	app.free();await frames(4)
	print("%s native day2: %d/%d %d PNG"%["PASS" if fail_n==0 else "FAIL",ck_n-fail_n,ck_n,shots])
	quit(int(fail_n!=0))
