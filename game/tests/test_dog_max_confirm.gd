extends SceneTree
## "Nâng tối đa" phải hỏi trước khi tiêu cơm; Thôi thì không mất gì.
const MAIN := preload("res://ui/main.tscn")
var checks := 0
var failures := 0
var app: Control


func _initialize() -> void:
	run.call_deferred()


func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func frames(n: int = 6) -> void:
	for i: int in n:
		await process_frame


func pick(text: String) -> Button:
	for node: Node in app.overlay.find_children("*", "Button", true, false):
		if (node as Button).text == OdLocale.text(text):
			return node
	return null


func open() -> Control:
	app.go("dog", {"dog": "vang"})
	await frames()
	return app.screen


func run() -> void:
	var folder := "user://dog_max_%d" % OS.get_process_id()
	app = MAIN.instantiate()
	app.save_directory = folder
	app.playtest_enabled = false
	app.bench_enabled = false
	app.today = func() -> String: return "2026-12-30"
	root.add_child(app)
	await frames()
	for n: int in range(1, 11):
		ck(app.player.claim_stage(n).ok, "claim " + str(n))
	app.player.state.rice = 2060
	var level: int = app.player.state.dogs.vang.level
	var dog := await open()
	var reach: int = app.player.max_affordable_level("vang")
	var cost := 0
	for step: int in range(level, reach):
		cost += Progression.level_cost(step)
	ck(reach > level + 1 and dog.max_button != null, "max button offered")
	ck(dog.max_button.text.contains(Player.group(cost)), "button shows total cost")
	dog.max_button.pressed.emit()
	await frames()
	ck(app.player.state.rice == 2060 and app.player.state.dogs.vang.level == level, "asking spends nothing")
	pick("Thôi").pressed.emit()
	await frames()
	ck(app.player.state.rice == 2060 and app.player.state.dogs.vang.level == level, "cancel spends nothing")
	dog.max_button.pressed.emit()
	await frames()
	pick("Nâng").pressed.emit()
	await frames()
	ck(app.player.state.dogs.vang.level == reach and app.player.state.rice == 2060 - cost, "confirm buys exactly the quote")
	# Giá đã báo mà ví đổi thì không mua.
	app.player.state.rice = 5000
	dog = await open()
	dog.max_button.pressed.emit()
	await frames()
	app.player.state.rice = 0
	pick("Nâng").pressed.emit()
	await frames()
	ck(app.player.state.dogs.vang.level == reach and app.player.state.rice == 0, "stale quote buys nothing")
	if failures == 0:
		print("PASS test_dog_max_confirm: %d checks" % checks)
	quit(1 if failures else 0)
