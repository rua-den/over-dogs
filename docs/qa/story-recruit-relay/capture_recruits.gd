extends SceneTree
## Deterministic presentation fixtures: actual Player claim → real Godot panels.
## They are not evidence of an organically won battle. Capture never edits source/saves.
const MAIN := preload("res://ui/main.tscn")
const RR := preload("res://ui/story/recruit_relay.gd")
var directory := ""
var failed := false

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, why: String) -> bool:
	if not ok:
		failed = true
		printerr("FAIL CAPTURE: ", why)
	return ok

func frames(n: int = 8) -> void:
	for i: int in range(n):
		await process_frame

func tap(button: Button) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = button.get_global_rect().get_center()
	ev.pressed = true
	root.push_input(ev, true)
	ev = ev.duplicate()
	ev.pressed = false
	root.push_input(ev, true)
	await frames()

func capture(id: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := root.get_texture()
	if not ck(tex != null, "root viewport has no texture"): return
	var im := tex.get_image()
	if not ck(im != null and not im.is_empty(), "renderer returned no pixels"): return
	var palette := {}
	for y: int in range(0, im.get_height(), 8):
		for x: int in range(0, im.get_width(), 8):
			palette[im.get_pixel(x,y).to_rgba32()] = true
	if not ck(palette.size() > 24 and im.get_size() == root.size, "blank or wrong dimensions"): return
	var target := directory.path_join(id + ".png")
	if not ck(im.save_png(target) == OK, "could not save actual framebuffer"): return
	print("FRAME ", id, " ", im.get_size(), " colors_sampled=", palette.size())

func scene(stage: int, dog: String, lang: String, size_px: Vector2i) -> void:
	root.size = size_px
	OdLocale.change(lang)
	var app: Control = MAIN.instantiate()
	app.save_directory = "user://capture_%d_%s_%s" % [OS.get_process_id(), lang, stage]
	app.today = func() -> String: return "2026-12-26"
	app.playtest_enabled = false
	root.add_child(app)
	await frames()
	var receipt: Dictionary
	for n: int in range(1, stage + 1):
		receipt = app.player.claim_stage(n)
		if not ck(bool(receipt.ok), "invalid fixture progression"): break
		if n < stage:
			for id: String in app.player.unseen_stories(): app.player.see("story:" + id)
	if not ck(receipt.get("reward", {}).get("dog", "") == dog, "wrong actual recruit"):
		app.free()
		return
	if not ck(app.save_now() == OK, "earned fixture did not save"):
		app.free()
		return
	app.go("reward", {"results": [{"stage": stage, "first": true, "reward": receipt.reward, "reason": receipt.reason}]})
	await frames()
	await create_timer(1.05).timeout
	var prefix := "%s-%dx%d-m%d" % [lang, size_px.x, size_px.y, stage]
	if not ck(app.screen_name == "reward" and app.screen.arrivals.has(dog), "arrival route"): app.free(); return
	for line: String in RR.arrival_lines(app.player, dog):
		var match_found := false
		for node: Node in app.screen.find_children("*","Label",true,false):
			if node.is_visible_in_tree() and node.text == OdLocale.text(line): match_found = true
		if not ck(match_found, "earned line hidden"): app.free(); return
	await capture(prefix + "-arrival")
	await tap(app.screen.primary_button)
	if not ck(app.player.state.seen.has("story:" + dog), "actual welcome input did not acknowledge recruit"): app.free(); return
	app.go("map", {"stage": stage})
	await frames()
	var toggle := app.screen.find_child("RecruitMemoryToggle", true, false) as Button
	if not ck(toggle != null and toggle.is_visible_in_tree(), "earned memory inaccessible"): app.free(); return
	var state_before: Dictionary = app.player.state.duplicate(true)
	await tap(toggle)
	var panel := app.screen.find_child("RecruitMemoryLines", true, false) as Control
	if not ck(panel != null and panel.is_visible_in_tree(), "actual memory tap did not expand"): app.free(); return
	await capture(prefix + "-memory")
	ck(app.player.state == state_before, "reading wrote player state")
	app.free()
	await frames()

func run() -> void:
	directory = OS.get_environment("OD_FRAME_DIR")
	if directory.is_empty() or DirAccess.make_dir_recursive_absolute(directory) != OK: quit(2); return
	OdLocale.preference_path = "user://capture_locale_%d.cfg" % OS.get_process_id()
	for lang: String in ["vi","en"]:
		for stage: int in [40,47,52]:
			await scene(stage,{40:"xoay",47:"bong",52:"xu"}[stage],lang,Vector2i(320,568) if lang=="vi" else Vector2i(412,915))
	if not failed: print("PASS 12 actual Godot viewport captures")
	quit(1 if failed else 0)
