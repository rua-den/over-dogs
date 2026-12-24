extends SceneTree
## Invoke twice as separate Godot processes on a private copy of the generated
## unread78 fixture, first "ack", then "reopen". This drives Main's actual UI.

const MAIN := preload("res://ui/main.tscn")
const MARKER := "overdogs-space-decoder-fixture-v1"
const SPACE := "trai-dat-an-toan"
const FLAG := "epilogue:" + SPACE
var app: Control


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var reason: String = await _exercise()
	if is_instance_valid(app):
		for node: Node in app.find_children("*", "AudioStreamPlayer", true, false):
			node.stop()
			node.stream = null
		await create_timer(0.1, true, false, true).timeout
		app.free()
		await process_frame
	if reason.is_empty():
		print("PASS Z-S separate native ending process ", OS.get_process_id(), " ", OS.get_cmdline_user_args()[1])
	else:
		printerr("FAIL: " + reason)
	quit(int(not reason.is_empty()))


func _exercise() -> String:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[0].is_absolute_path() or not args[1] in ["ack", "reopen"]:
		return "expected: <absolute generated unread78 fixture copy> <ack|reopen>"
	var directory := args[0]
	if FileAccess.get_file_as_string(directory.path_join("fixture.marker")) != MARKER or GameData.stage_count() != 78:
		return "refuse anything except generated 78-stage test data"
	var old_store := SaveStore.new(directory)
	var before := old_store.load_state()
	var old_main := FileAccess.get_file_as_bytes(directory.path_join(SaveStore.MAIN))
	var old_backup := FileAccess.get_file_as_bytes(directory.path_join(SaveStore.BACKUP))
	var acknowledge: bool = args[1] == "ack"
	if (old_store.last_load_status != "ok" or before.version != 5 or before.player.claimed != 78 or
		before.player.seen.count(FLAG) != int(not acknowledge)):
		return "unexpected initial ending state"
	var fixture_day: String = before.player.day
	if fixture_day.is_empty():
		return "fixture has no saved daily time basis"
	root.size = Vector2i(390, 844)
	app = MAIN.instantiate()
	app.save_directory = directory
	app.today = func() -> String: return fixture_day
	root.add_child(app)
	for i: int in 8:
		await process_frame
	if app.max_open_stage() != 78:
		return "final stage changed"
	if not acknowledge:
		if (app.screen_name != "home" or app.player.state != before.player or
			not app.player.unseen_epilogues().is_empty() or
			FileAccess.get_file_as_bytes(directory.path_join(SaveStore.MAIN)) != old_main or
			FileAccess.get_file_as_bytes(directory.path_join(SaveStore.BACKUP)) != old_backup):
			return "next process must go straight home, preserving exact save/backup"
		return ""
	if app.screen_name != "reward":
		return "unread ending must restore actual reward screen"
	var presented: Array = app.screen._presented_epilogues
	if presented.size() != 1 or presented[0].id != SPACE or not app.screen.results.is_empty():
		return "recover only the independent ending without a new reward"
	var expected_text: String = OdLocale.text(presented[0].text)
	var has_visible_text := false
	for label: Label in app.screen.find_children("*", "Label", true, false):
		if label.text == expected_text and label.is_visible_in_tree():
			has_visible_text = true
	if not has_visible_text or not is_instance_valid(app.screen.primary_button):
		return "show actual ending text and use the real Continue button"
	app.screen.primary_button.pressed.emit()
	for i: int in 8:
		await process_frame
	var final_store := SaveStore.new(directory)
	var after := final_store.load_state()
	before.player.seen.append(FLAG)
	if (app.screen_name != "home" or final_store.last_load_status != "ok" or after != before or
		FileAccess.get_file_as_bytes(directory.path_join(SaveStore.BACKUP)) != old_main):
		return "actual Continue must persist only the acknowledgement and preserve unread backup"
	return ""
