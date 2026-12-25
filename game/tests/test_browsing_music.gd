extends SceneTree

const MAIN := preload("res://ui/main.tscn")
var errors := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func ck(condition: bool, reason: String) -> void:
	checks += 1
	if not condition:
		errors += 1
		printerr("FAIL browsing music: ", reason)

func run() -> void:
	var app: Control = MAIN.instantiate()
	app.save_directory = "user://test_browsing_music_%s" % OS.get_process_id()
	app.bench_enabled = false
	app.playtest_enabled = false
	root.add_child(app)
	await process_frame
	var player_node: AudioStreamPlayer = app._music
	for scene: String in ["intro", "home", "bag", "dogs", "dog", "map", "photo", "home"]:
		app.go(scene)
		await process_frame
		var expected := "yard" if scene in ["intro", "photo"] else "map"
		ck(app._track == expected and app._music.stream.resource_path == "res://assets/audio/%s.ogg" % expected, scene + " uses exact packaged track")
		ck(app._music == player_node and app._music.stream.loop, scene + " reuses one player with a loop")
	app.player.state.sound = false
	app.apply_sound()
	ck(AudioServer.is_bus_mute(0), "mute applies to browsing")
	app.go("bag")
	ck(AudioServer.is_bus_mute(0), "screen change does not unmute")
	app.player.state.sound = true
	app.apply_sound()
	app.music("")
	ck(not app._music.playing, "battle transition silences yard stream")
	app.queue_free()
	await process_frame
	print("PASS " if errors == 0 else "FAIL ", checks - errors, "/", checks, " browsing music checks")
	quit(0 if errors == 0 else 1)
