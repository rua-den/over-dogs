extends SceneTree
## P033: lời nhắc dài không được kéo cao nút chế độ, nhãn trùm nằm trong vòng tròn.
const MAIN := preload("res://ui/main.tscn")
var app: Control
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func frames() -> void:
	for i: int in 9:
		await process_frame

func run() -> void:
	var folder := "user://map_header_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var preference: String = OdLocale.preference_path
	OdLocale.preference_path = folder.path_join("locale.cfg")
	app = MAIN.instantiate()
	app.save_directory = folder
	app.playtest_enabled = false
	app.bench_enabled = false
	root.add_child(app)
	await frames()
	for n: int in range(1, 61):
		app.player.claim_stage(n)
	check(app.player.frontier_story_pending(), "unread stage 60 ending")
	for code: String in ["vi", "en"]:
		OdLocale.change(code)
		for size: Vector2i in [Vector2i(320, 568), Vector2i(412, 915), Vector2i(1280, 720)]:
			root.size = size
			await frames()
			app.go("map")
			await frames()
			var map: Control = app.screen
			var tag := "%s %s " % [code, size]
			check(map.route_note.is_visible_in_tree() and not map.route_note.text.is_empty(), tag + "ending note visible")
			check(not "\n" in map.route_status.text, tag + "status stays short")
			for button: Button in [map.tower_button, map.weekly_button]:
				check(button.size.y <= 56.0, tag + "mode button keeps its height, got %s" % button.size.y)
			check(map.route_note.get_global_rect().position.y >= map.tower_button.get_global_rect().end.y, tag + "note below the modes")
			var boss: Button = map.stage_buttons[60]
			var words: Label = boss.find_children("*", "Label", true, false)[0]
			check(boss.get_global_rect().encloses(words.get_global_rect()), tag + "boss label inside its node")
	OdLocale.change("vi")
	OdLocale.preference_path = preference
	app.free()
	await frames()
	print("%s map header: %d checks; %d failures" % ["PASS" if failures == 0 else "FAIL", checks, failures])
	quit(int(failures > 0))
