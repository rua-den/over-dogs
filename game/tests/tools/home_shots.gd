extends SceneTree
## Chụp mọi màn ngoài trận. Cần cửa sổ thật (không --headless):
## godot --path game -s res://tests/tools/home_shots.gd -- <thư mục ra> [cỡ, vd 360x640]

const SAVE_DIR := "user://home_shots_save"

var _out: String
var _main: Control


func _initialize() -> void:
	_run()


func _shot(name: String) -> void:
	for i: int in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _go(screen: String, args: Dictionary = {}, name: String = "") -> void:
	_main.go(screen, args)
	await _shot(name if name != "" else screen)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	for file: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(file))
	seed(3)
	for i: int in 10:
		await process_frame
	var size := Vector2i(360, 640)
	if args.size() > 1:
		size = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	root.size = size
	_main = load("res://ui/main.tscn").instantiate()
	_main.save_directory = SAVE_DIR
	_main.today = func() -> String: return "2026-12-24"
	root.add_child(_main)
	await _shot("01-intro")
	var player: Player = _main.player
	player.set_dog_name("Vàng")
	player.claim_stage(1)
	await _go("home", {}, "02-home-dau")
	for n: int in range(2, 13):
		player.claim_stage(n)
	player.state.rice = 2600
	player.state.stone = 120
	player.state.shards = {"vang": 27, "milo": 9}
	player.equip("vang", "collar", "tin-collar", 1)
	player.equip("vang", "vest", "field-vest", 1)
	player.equip("milo", "collar", "red-collar", 1)
	player.equip("milo", "band", "cloth-band", 1)
	player.choose_meal("comnam")
	await _go("home", {}, "03-home")
	_main.screen.dogs[5].react([])
	_main.screen.dogs[1].react(_main.screen.dogs.filter(func(d: Button) -> bool: return d != _main.screen.dogs[1]))
	for i: int in 40:
		await process_frame
	await _shot("04-home-tro")
	_main.screen.show_meals()
	await _shot("05-bat-com")
	_main.close_popup()
	_main.screen.open_chest()
	await _shot("06-ruong")
	await _go("map", {}, "07-map")
	await _go("map", {"stage": 6}, "08-map-man6")
	await _go("dogs", {}, "09-dan-cho")
	await _go("dog", {"dog": "vang"}, "10-cun-vang")
	await _go("dog", {"dog": "bao"}, "11-cun-bao")
	_main.go("dog", {"dog": "vang"})
	await process_frame
	await process_frame
	var scroll: ScrollContainer = _main.screen.body.get_parent()
	scroll.scroll_vertical = 1000
	await _shot("12-cun-duoi")
	await _go("bag", {"dog": "vang"}, "13-do")
	await _go("team", {}, "14-doi")
	_main.screen.toggle(_main.screen.picked[4])
	_main.screen.toggle("bao")
	await _shot("15-doi-thay")
	var results := [{"stage": 8, "first": true, "reason": "", "reward": {"rice": 260, "stone": 10,
		"shards": {}, "item": "blue-band", "tier": 1, "dog": "bao"}}]
	_main.go("reward", {"results": results})
	for i: int in 90:
		await process_frame
	await _shot("16-cun-moi")
	_main.screen.skip_button.pressed.emit()
	for i: int in 90:
		await process_frame
	await _shot("17-thuong")
	await _go("photo", {}, "18-anh")
	_main.screen.primary_button.pressed.emit()
	for i: int in 20:
		await process_frame
	var photo: String = _main.screen.saved_path
	if photo != "":
		DirAccess.copy_absolute(photo, _out + "/19-anh-da-luu.png")
		DirAccess.remove_absolute(photo)
	await _go("settings", {}, "20-cai-dat")
	root.size = Vector2i(1100, 700)
	await _go("home", {}, "22-rong")
	root.size = size
	_main.open_stage(13)
	await _shot("21-tran")
	for file: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(file))
	DirAccess.remove_absolute(SAVE_DIR)
	quit()
