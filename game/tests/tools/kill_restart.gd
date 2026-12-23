extends SceneTree
## Giết thật tiến trình đang lưu rồi mở lại, nhiều lần liên tiếp.
## Chạy: godot --headless --path game --script res://tests/tools/kill_restart.gd -- [số vòng] [seed]
## Chỉ giết đúng PID do chính script này tạo ra.

const Store := preload("res://save/save_store.gd")

var _root := "user://kill_restart_%d" % OS.get_process_id()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var rounds := int(args[0]) if args.size() > 0 else 20
	var random := RandomNumberGenerator.new()
	if args.size() > 1:
		random.seed = int(args[1])
	else:
		random.randomize()
	var save_dir := _root.path_join("save")
	DirAccess.make_dir_recursive_absolute(save_dir)

	var passed := 0
	var recovered := 0
	var temp_left := 0
	var confirmed_saves := 0
	var confirmed_revision := 0
	var confirmed_battles := 0
	for index: int in rounds:
		var ack := _root.path_join("ack%d.txt" % index)
		var pid := OS.create_process(OS.get_executable_path(), [
			"--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "res://tests/tools/kill_restart_worker.gd", "--", save_dir, ack,
		])
		if pid <= 0:
			printerr("không khởi động được tiến trình")
			break
		var deadline := Time.get_ticks_msec() + 15000
		while _lines(ack).is_empty() and Time.get_ticks_msec() < deadline:
			OS.delay_msec(5)
		var delay := random.randi_range(0, 700)
		OS.delay_msec(delay)
		var alive := OS.is_process_running(pid)
		OS.kill(pid)
		while OS.is_process_running(pid) and Time.get_ticks_msec() < deadline + 5000:
			OS.delay_msec(5)

		var lines := _lines(ack)
		var last: PackedStringArray = lines[-1].split(" ") if not lines.is_empty() else PackedStringArray()
		var right_process := last.size() == 3 and int(last[0]) == pid
		if right_process:
			confirmed_saves += lines.size()
			confirmed_revision = int(last[1])
			confirmed_battles = int(last[2])
		var had_temp := FileAccess.file_exists(save_dir.path_join(Store.TEMP))
		var store := Store.new(save_dir)
		var state := store.load_state()
		var ok: bool = alive and right_process and not OS.is_process_running(pid) \
				and store.last_load_status in ["ok", "recovered"] \
				and store.last_revision >= confirmed_revision \
				and state.battles >= confirmed_battles \
				and Store._sanitize(state) == state
		passed += int(ok)
		recovered += int(store.last_load_status == "recovered")
		temp_left += int(had_temp)
		print("vòng %2d pid %d chờ %3d ms | xác nhận rev %d | đọc rev %d %s%s | %s" % [
			index + 1, pid, delay, confirmed_revision, store.last_revision,
			store.last_load_status, " (còn tệp tạm)" if had_temp else "", "đạt" if ok else "HỎNG",
		])

	print("%s kill_restart: %d/%d vòng đạt, %d lần lưu đã xác nhận, %d lần đọc từ bản dự phòng/tạm, %d lần còn tệp tạm, %d tệp bị cất vì hỏng" % [
		"PASS" if passed == rounds else "FAIL", passed, rounds, confirmed_saves, recovered, temp_left,
		_count_corrupt(save_dir),
	])
	for name: String in DirAccess.get_files_at(save_dir):
		DirAccess.remove_absolute(save_dir.path_join(name))
	DirAccess.remove_absolute(save_dir)
	for name: String in DirAccess.get_files_at(_root):
		DirAccess.remove_absolute(_root.path_join(name))
	DirAccess.remove_absolute(_root)
	quit(0 if passed == rounds else 1)


## Chỉ lấy các dòng đã ghi trọn (kết thúc bằng xuống dòng).
func _lines(path: String) -> PackedStringArray:
	var parts := FileAccess.get_file_as_string(path).split("\n")
	parts.remove_at(parts.size() - 1)
	return parts


func _count_corrupt(path: String) -> int:
	var total := 0
	for name: String in DirAccess.get_files_at(path):
		total += int(name.contains(".corrupt-"))
	return total
