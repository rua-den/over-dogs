extends SceneTree
## Run from an imported game project with the exact intended decoder.
## This refuses to operate on paths without the generated fixture marker.
const MARKER := "overdogs-space-decoder-fixture-v1"
const OLD_FLAG := "epilogue:vet-sang-sau-gieng-co"
const SPACE_FLAG := "epilogue:trai-dat-an-toan"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var reason := _verify()
	if reason.is_empty():
		quit(0)
	else:
		printerr("FAIL: " + reason)
		quit(1)


func _verify() -> String:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 3 or args[1].to_int() != GameData.stage_count() or not args[0].is_absolute_path() or
		 not args[2] in ["clear76", "clear77", "unread78", "read78"]):
		return "expected: <absolute fixture directory> <exact catalog size> <case name>"
	var directory := args[0]
	if FileAccess.get_file_as_string(directory.path_join("fixture.marker")) != MARKER:
		return "refuse anything but a named, generated compatibility fixture"
	var label := args[2]
	var progress: int = {"clear76": 76, "clear77": 77, "unread78": 78, "read78": 78}[label]
	var original: Dictionary = {}
	var files := DirAccess.get_files_at(directory)
	var directories := DirAccess.get_directories_at(directory)
	for file: String in [SaveStore.MAIN, SaveStore.BACKUP]:
		var path := directory.path_join(file)
		if not FileAccess.file_exists(path):
			return "missing generated fixture " + file
		original[file] = FileAccess.get_file_as_bytes(path)
	var store := SaveStore.new(directory)
	var state := store.load_state()
	if progress > GameData.stage_count():
		if store.last_load_status != "newer" or int(state.player.claimed) != 0:
			return "older decoder must refuse newer progress without clamping or falling back"
		if store.save_state(state) != ERR_UNAVAILABLE or store.erase() != ERR_UNAVAILABLE or store.archive() != ERR_UNAVAILABLE:
			return "older decoder must refuse all writes, erase and archive"
	else:
		if store.last_load_status != "ok" or state.version != 5 or int(state.player.claimed) != progress:
			return "compatible decoder must load exact v5 progress"
		var player := Player.new(state.player)
		var pending: Array = player.call("unseen_epilogues")
		if OLD_FLAG not in state.player.seen or state.player.seen.count(SPACE_FLAG) != int(label == "read78"):
			return "old ending is intact; new ending flag exactly matches the case"
		if label == "unread78":
			if pending.size() != 1 or pending[0].stage != 78 or SPACE_FLAG != "epilogue:" + pending[0].id:
				return "unread space ending must be pending in this separate process"
		elif not pending.is_empty():
			return "acknowledged or not yet unlocked ending must not appear"
	for file: String in original:
		if FileAccess.get_file_as_bytes(directory.path_join(file)) != original[file]:
			return "changed fixture bytes: " + file
	if DirAccess.get_files_at(directory) != files or DirAccess.get_directories_at(directory) != directories:
		return "decoder changed the fixture file or directory listing"
	print("PASS Z-S separate decoder process: catalog=%d case=%s status=%s exact main+backup bytes" %
		[GameData.stage_count(), label, store.last_load_status])
	return ""
