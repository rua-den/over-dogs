extends SceneTree
## Mỗi chiêu phải hiện đúng hiệu ứng, đúng một dòng tên, và xong thì hiển thị bằng trận.

const Scenarios := preload("res://tests/skill_scenarios.gd")
const Texts := preload("res://ui/battle_fx/texts.gd")

var _failures: int = 0


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _run() -> void:
	root.size = Vector2i(360, 640)
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await process_frame
	_check(Scenarios.ALL.size() == 12, "đủ 12 chiêu")
	for skill: String in Scenarios.ALL:
		var battle := Scenarios.make(skill, host)
		await process_frame
		Scenarios.cast(battle)
		_check(battle.board.cell_px >= 44.0, skill + ": bàn chưa dàn trang")
		var event: Dictionary = battle.sim.events[0] if not battle.sim.events.is_empty() else {}
		_check(event.get("skill", "") == skill, "%s: trận không tung chiêu (%s)" % [skill, event])
		var kinds := battle.board.active_fx_kinds()
		for kind: String in Scenarios.ALL[skill].fx:
			_check(kind in kinds, "%s: thiếu hiệu ứng %s, có %s" % [skill, kind, kinds])
		_check(battle.board.banner.visible and battle.board.banner.text == OdLocale.text(Texts.SKILLS[skill][0]), skill + ": tên chiêu")
		_check(battle._text_label.text == Texts.live_description(skill) and not battle._text_label.text.contains("Milo") and not battle._text_label.text.contains("Mây"), skill + ": không lặp tên cún")
		_check(battle.board.banner.accessibility_name.begins_with(battle.sim.units[int(event.actor)].name + ": "), skill + ": giữ tên người dùng trình đọc")
		_check(battle._hold_left == (900.0 if skill == "guard" else 500.0), skill + ": dừng một nhịp ở ×1")
		_check(battle.board.mismatch() == "", "%s: %s" % [skill, battle.board.mismatch()])
		_check_labels(battle, skill)
		if skill == "guard":
			_check_rescue_path(battle)
		for i: int in 70:
			battle.board.advance(33.0, 1)
		_check(battle.board.active_fx_kinds().is_empty(), skill + ": hiệu ứng phải tự tắt")
		_check(not battle.board.banner.visible, skill + ": tên chiêu phải tắt")
		host.remove_child(battle)
		battle.free()
		await process_frame
	await _test_intro(host)
	print("PASS test_ui_skills: 12 chiêu" if _failures == 0 else "HỎNG test_ui_skills: %d lỗi" % _failures)
	quit(1 if _failures > 0 else 0)


## Ô chữ không đè nhau, không đè mặt con được nói tới.
func _check_labels(battle: Scenarios.BattleScreen, skill: String) -> void:
	_check(battle.board.label_overlap() == "", "%s: %s" % [skill, battle.board.label_overlap()])
	var s := battle.board.cell_px
	for node: Node in battle.board.label_nodes():
		if node.to.y < battle.board.origin.y + s:
			continue
		var face := Rect2(node.to + Vector2(-0.2, -0.28) * s, Vector2(0.4, 0.38) * s)
		_check(not node.rect.intersects(face), "%s: %s đè mặt cún" % [skill, node.fx_kind])
	if skill == "guard":
		var kinds := battle.board.active_fx_kinds()
		for kind: String in ["sweat", "run_dust", "bark_text"]:
			_check(kind in kinds, "guard: thiếu " + kind)


func _test_intro(host: Control) -> void:
	var battle := Scenarios.make("herd", host)
	await process_frame
	battle.start()
	for i: int in 10:
		battle._process(0.05)
	_check(battle.sim.tick == 0, "màn chào: trận chưa chạy")
	var tap := InputEventMouseButton.new()
	tap.pressed = true
	battle.board.gui_input.emit(tap)
	for i: int in 8:
		battle._process(0.05)
	_check(battle.sim.tick > 0, "chạm thì bỏ qua màn chào")
	host.remove_child(battle)
	battle.free()


## Đổi cỡ bàn giữa chừng không được cắt cảnh, và Vàng phải qua trước mặt bạn.
func _check_rescue_path(battle: Scenarios.BattleScreen) -> void:
	var vang := battle.board.tokens[0]
	var friend := battle.board.tokens[1]
	var start := vang.position
	battle.board.advance(100.0, 1)
	_check(vang.position == start, "guard: Vàng chờ bạn run đã")
	battle.board.size.y -= 6.0
	var front := false
	for i: int in 40:
		battle.board.advance(25.0, 1)
		front = front or vang.position.y < friend.position.y - battle.board.cell_px * 0.2
	_check(front, "guard: Vàng không chạy qua trước mặt bạn")
	_check(vang.position.is_equal_approx(battle.board.cell_position(vang.shown_cell)), "guard: Vàng về đúng ô")
