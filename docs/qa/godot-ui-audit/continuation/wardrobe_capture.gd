extends SceneTree
const MAIN := preload("res://ui/main.tscn")
var app: Control
var out := ""
func _initialize() -> void:
	run.call_deferred()
func shot(id: String) -> void:
	for i: int in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("No viewport pixels: " + id)
		quit(3)
		return
	var err := image.save_png(out.path_join(id + ".png"))
	print("PNG ", id, " ", image.get_size(), " screen=", app.screen_name, " dog=", app.screen.get("dog_id"), " err=",err)
func run() -> void:
	var opts := OS.get_cmdline_user_args()
	out=opts[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(320,568)
	app=MAIN.instantiate()
	app.save_directory="user://capture_wardrobe_%d" % OS.get_process_id()
	app.today=func()->String:return "2026-12-25"
	root.add_child(app)
	await shot("00-intro")
	app.player.set_dog_name("Bơ Đậu Phộng")
	for n: int in range(1,9): app.player.claim_stage(n)
	app.go("home")
	app.screen.bag_button.pressed.emit()
	app.screen.tab_buttons.vest.pressed.emit()
	app.screen.dog_buttons.milo.pressed.emit()
	await shot("01-bag-milo")
	app.go_back()
	await shot("02-return-from-yard")
	app.go("dog",{"dog":"vang"})
	app.screen.slot_buttons.collar.pressed.emit()
	app.screen.dog_buttons.milo.pressed.emit()
	app.player.state.bag["tin-collar:1"]=1
	app.screen.tab_buttons.collar.pressed.emit()
	app.screen.item_buttons["tin-collar:1"].pressed.emit()
	await shot("03-equipped-milo")
	app.go_back()
	await shot("04-return-to-profile")
	app.free()
	quit(0)
