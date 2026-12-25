extends SceneTree
## Lưu liên tục cho tới khi bị giết. Do kill_restart.gd khởi động.
## Sau mỗi lần save_state trả OK, ghi một dòng xác nhận: "pid revision battles".

const Store := preload("res://save/save_store.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var store := Store.new(args[0])
	var state := store.load_state()
	var log_file := FileAccess.open(args[1], FileAccess.WRITE)
	# Tự dừng sau 30 giây để không thành tiến trình mồ côi nếu trình điều khiển chết.
	while Time.get_ticks_msec() < 30000:
		state.battles += 1
		if store.save_state(state) == OK:
			log_file.store_line("%d %d %d" % [OS.get_process_id(), store.last_revision, state.battles])
			log_file.flush()
		else:
			state.battles -= 1
	quit(2)
