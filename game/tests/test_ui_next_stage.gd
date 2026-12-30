extends SceneTree
## Thắng màn chiến dịch thì đi thẳng màn sau được; thua thì không có nút này.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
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


func play(n: int) -> Battle:
	app.open_stage(n)
	await frames()
	var b: Battle = app.battle
	b.finish_loading()
	b.set_process(false)
	b.start_button.pressed.emit()
	b.skip_intro()
	b.set_speed(4)
	for i: int in 8000:
		if b.mode == Battle.Mode.RESULT:
			break
		b._process(0.125)
	await frames()
	return b


func run() -> void:
	app = MAIN.instantiate()
	app.save_directory = "user://next_stage_%d" % OS.get_process_id()
	app.today = func() -> String: return "2026-12-30"
	app.playtest_enabled = false
	app.bench_enabled = false
	root.add_child(app)
	await frames()
	app.player.set_dog_name("Vàng")
	# Màn 1 lần đầu có hướng dẫn bắt buộc, nên bắt đầu từ màn 2.
	# Màn 5 cũng không đưa cún mới về (cún mới thì mời đón trước).
	for n: int in range(1, 5):
		Pacing.spend(app.player, {})
		ck(app.player.claim_stage(n).ok, "claim " + str(n))
	for id: String in app.player.unseen_stories():
		app.player.see("story:" + id)
	Pacing.spend(app.player, {})
	var b := await play(5)
	ck(b.sim.outcome == "won", "stage 5 won")
	var next: Button = b.result_panel.next_button
	ck(next != null and next.is_visible_in_tree() and b.result_panel.lead_button == next, "next stage leads after a win")
	if next != null:
		next.pressed.emit()
		await frames()
		ck(app.screen_name == "battle" and app.battle.stage.id == 6 and app.battle.mode == Battle.Mode.SETUP, "next opens setup of stage 6")
		ck(app.has_pending_rewards(), "earlier reward receipt is kept")
	# Một đội không thể thắng: thua thì không có nút đi tiếp.
	for n: int in range(6, 11):
		ck(app.player.claim_stage(n).ok, "claim " + str(n))
	for id: String in app.player.state.dogs:
		app.player.state.dogs[id].level = 1
		app.player.state.dogs[id].gear = {}
	for n: int in range(11, 22):
		ck(app.player.claim_stage(n).ok, "claim " + str(n))
	b = await play(22)
	ck(b.sim.outcome == "lost" and b.result_panel.next_button == null, "no next after a loss")
	if failures == 0:
		print("PASS test_ui_next_stage: %d checks" % checks)
	quit(1 if failures else 0)
