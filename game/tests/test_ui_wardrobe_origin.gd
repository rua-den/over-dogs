extends SceneTree
## Real Main/button/back paths. Local stage-8 fixture; no timing or device claim.
const MAIN := preload("res://ui/main.tscn")
var app: Control
var failures := 0
var checks := 0

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	run.call_deferred()

func frames() -> void:
	for i: int in 3:
		await process_frame

func run() -> void:
	var dir := "user://wardrobe_origin_%d" % OS.get_process_id()
	app = MAIN.instantiate()
	app.save_directory = dir
	app.today = func() -> String: return "2026-12-25"
	root.add_child(app)
	app.player.set_dog_name("Bơ Đậu Phộng")
	for n: int in range(1,9):
		app.player.claim_stage(n)
	for lang: String in ["vi","en"]:
		OdLocale.language = lang
		TranslationServer.set_locale(lang)
		for size: Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
			root.size = size
			app.go("home")
			app.screen.bag_button.pressed.emit()
			app.screen.tab_buttons.vest.pressed.emit()
			app.screen.dog_buttons.milo.pressed.emit()
			await frames()
			ck(app.screen.dog_id=="milo" and app.screen.slot=="vest","switch actually selected pup + slot")
			app.go_back()
			ck(app.screen_name=="home","%s %s: yard > bag > tab > Milo > back -> yard, got %s" % [lang,size,app.screen_name])
			app.go("dog", {"dog":"vang"})
			# Preserve explicit (e.g. legacy) return-origin contract, while normal
			# navigation enters through the single Home inventory control.
			app.go("bag", {"dog":"vang","slot":"collar","return_dog":"vang"})
			app.screen.dog_buttons.milo.pressed.emit()
			app.player.state.bag["tin-collar:1"]=1
			app.screen.tab_buttons.collar.pressed.emit()
			if app.player.state.dogs.milo.gear.has("collar"):
				app.screen.item_buttons["tin-collar:1:worn"].pressed.emit()
				app.screen.selected_action.pressed.emit()
			app.screen.item_buttons["tin-collar:1"].pressed.emit()
			app.screen.selected_action.pressed.emit()
			ck(app.player.state.dogs.milo.gear.collar.item=="tin-collar","equip targets selected Milo, not Vàng")
			app.go_back()
			ck(app.screen_name=="dog" and app.screen.dog_id=="vang",
				"%s %s: Vàng profile > bag > equip Milo > back -> Vàng profile, got %s/%s" % [lang,size,app.screen_name,app.screen.get("dog_id")])
	app.free()
	await frames()
	print("%s wardrobe origin: %d checks, %d failures" % ["PASS" if failures==0 else "FAIL",checks,failures])
	quit(int(failures>0))
