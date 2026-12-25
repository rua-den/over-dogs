extends SceneTree
## Chạy "Đo máy" 1 phút bằng màn thật rồi in báo cáo. Cần cửa sổ thật:
## godot --path game -s res://tests/tools/bench_run.gd [-- <ảnh báo cáo .png>]

const SAVE_DIR := "user://bench_save"


func _initialize() -> void:
	_run()


func _run() -> void:
	for i: int in 10:
		await process_frame
	root.size = Vector2i(360, 640)
	var main: Control = load("res://ui/main.tscn").instantiate()
	main.set("save_directory", SAVE_DIR)
	root.add_child(main)
	await process_frame
	main.open_bench()
	main.bench.duration_buttons[1].pressed.emit()
	for i: int in 30:
		await process_frame
	var shots := OS.get_cmdline_user_args()
	if not shots.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots[0].get_basename() + "_running.png")
	while main.bench.running:
		await process_frame
	print(main.bench.report)
	if not shots.is_empty():
		for i: int in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots[0])
	quit(0)
