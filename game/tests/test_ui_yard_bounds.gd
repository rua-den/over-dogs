extends SceneTree
## UX-004: toast từ bát cơm không lấn vùng cún hoặc nút.
const SAVE_DIR := "user://test_ui_yard_bounds"
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + what)
func frames(n: int=4) -> void:
	for i: int in n:
		await process_frame
func audit(home: Control, label: String) -> void:
	for dog: Button in home.dogs:
		check(home.yard_rect().encloses(Rect2(dog.position,dog.size)), "%s %s within current yard" % [label,dog.dog_id])
		check(not dog.get_global_rect().intersects(home._bottom.get_global_rect()), "%s %s outside bottom bar" % [label,dog.dog_id])
func run() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	for f: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(f))
	var main: Control=load("res://ui/main.tscn").instantiate()
	main.save_directory=SAVE_DIR
	root.add_child(main)
	await frames()
	main.player.set_dog_name("Vàng")
	for n: int in range(1,21):
		main.player.claim_stage(n)
	# Test current playable roster first, then all 12 future dog identities as fixture only.
	for full: bool in [false,true]:
		if full:
			for d: Dictionary in GameData.dogs():
				if not main.player.state.dogs.has(d.id):
					main.player.state.dogs[d.id] = {"level":2,"star":1,"gear":{}}
		for dims: Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915)]:
			root.size=dims
			await frames()
			main.player.state.meal={"id":"","left":0}
			main.go("home")
			await frames(8)
			var home: Control=main.screen
			for dog: Button in home.dogs:
				dog.wander=false
			audit(home,"before")
			var before: Rect2=home.yard_rect()
			home.show_meals()
			await frames()
			var chose := false
			for node: Node in main.overlay.find_children("*","Button",true,false):
				if String(node.text).begins_with("Cơm nắm"):
					node.pressed.emit()
					chose = true
					break
			await frames(8)
			check(chose and main.player.state.meal.id == "comnam", "real meal button accepted")
			check(main.toast_text() != "" and home.toast_label.visible and home.yard_rect().end.y == before.end.y, "floating toast leaves controls stable")
			audit(home,"after meal toast")
			var shrink: float = before.end.y - home.yard_rect().end.y
			# Start trick in wider yard, shrink it during movement; preserve action and bounds.
			main._show_toast_on("")
			await frames()
			home.dogs[0].pressed.emit()
			await frames()
			check(home.dogs[0].busy,"trick still starts")
			main.show_toast("Cả đàn ăn cơm nắm.")
			await frames()
			await create_timer(0.43).timeout
			audit(home,"during trick")
			main._show_toast_on("")
			await frames(8)
			check(home.yard_rect().end.y >= before.end.y - 1.0,"yard reclaims space")
			audit(home,"after close")
			print("YARD ",dims, " dogs=",home.dogs.size()," bottom shrink=",shrink)
	for a: Node in root.find_children("*","AudioStreamPlayer",true,false):
		a.stop()
		a.stream=null
	await create_timer(0.25,true,false,true).timeout
	main.free()
	await frames()
	for f: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(f))
	DirAccess.remove_absolute(SAVE_DIR)
	print("%s yard bounds: %d checks; %d failures" % ["PASS" if failures==0 else "FAIL",checks,failures])
	quit(int(failures!=0))
