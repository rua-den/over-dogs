extends SceneTree
## Chụp các màn ở vài cỡ cửa sổ. Cần cửa sổ thật (không --headless):
## godot --path game -s res://tests/tools/ui_shots.gd -- <thư mục ra>

const SAVE_DIR := "user://shots_save"
const SIZES: Array[Vector2i] = [Vector2i(360, 640), Vector2i(320, 568), Vector2i(412, 915)]
const BattleScreen := preload("res://ui/battle_screen.gd")

var _out: String
var _main: Control


func _initialize() -> void:
	_run()


func _shot(name: String) -> void:
	for i: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var size := root.size
	image.save_png("%s/%dx%d_%s.png" % [_out, size.x, size.y, name])


func _advance(battle: BattleScreen, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and battle.mode != BattleScreen.Mode.RESULT:
		battle._process(1.0 / 60.0)
		left -= 1.0 / 60.0


func _stage(id: String) -> BattleScreen:
	_main.show_list()
	await process_frame
	_main.open_stage(id)
	_main.battle.set_process(false)
	await process_frame
	await process_frame
	return _main.battle


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	# Đợi cửa sổ khởi tạo xong rồi mới đổi cỡ.
	for i: int in 10:
		await process_frame
	for size: Vector2i in SIZES:
		root.size = size
		await process_frame
		_main = load("res://ui/main.tscn").instantiate()
		_main.set("save_directory", SAVE_DIR)
		root.add_child(_main)
		await process_frame
		_main.state.cleared.assign(["ngo-tre"])
		_main.show_list()
		await _shot("1list")
		var battle: BattleScreen = await _stage("ngo-tre")
		battle.tap_cell(battle.formation[0])
		battle.board.advance(16.0, 1)
		await _shot("2setup")
		battle.tap_cell(battle.formation[0])
		battle.start()
		battle.set_speed(1)
		_advance(battle, 7.6)
		await _shot("3fight")
		battle.back_button.pressed.emit()
		await _shot("3confirm")
		battle.go_back()
		_advance(battle, 200.0)
		await _shot("5result")
		battle = await _stage("san-phoi-giu-co")
		await _shot("4hold_setup")
		battle.start()
		battle.set_speed(2)
		_advance(battle, 9.0)
		await _shot("4hold")
		battle = await _stage("dau-lang")
		battle.start()
		battle.set_speed(1)
		_advance(battle, 6.35)
		await _shot("3boss")
		root.remove_child(_main)
		_main.free()
	var dir := DirAccess.open(SAVE_DIR)
	if dir != null:
		for file: String in dir.get_files():
			dir.remove(file)
	quit(0)
