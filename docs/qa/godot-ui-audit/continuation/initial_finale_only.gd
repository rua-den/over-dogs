extends "finale_route.gd"
## Snapshot/negative control on the exact published pre-fix UI.
func _run() -> void:
	folder=OS.get_environment("OD_UI_CAPTURE_DIR")
	if folder=="" or DisplayServer.get_name()=="headless":quit(2);return
	DirAccess.make_dir_recursive_absolute(folder)
	root.size=Vector2i(320,568)
	for lang:String in ["vi","en"]:
		OdLocale.change(lang);prefix="320x568-"+lang;current=prefix
		var dir:=scratch.path_join("before-"+lang)
		deep_fixture(dir,77);await mount(dir)
		await play(77,lang)
		await play(78,lang)
		await mount(dir);inspect_ending(lang,true);await snap("ending-reopen")
	if is_instance_valid(app):app.free()
	await frames(5)
	print("Pre-fix expected failures ",fail_n,"/",ck_n,"; captured=",shots," backend=",DisplayServer.get_name())
	quit(0)
