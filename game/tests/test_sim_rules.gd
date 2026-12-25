extends SceneTree
## Luật dùng chung của BattleSim: step/run, đầu vào sai, trận đã xong.

var _checks := 0
var _failures := 0


func _init() -> void:
	# Hàm bị lỗi giữa chừng trả false, nên không thể báo PASS nhầm.
	_expect(_step_equals_run(), "chạy hết nhóm step/run")
	_expect(_rejects_bad_input(), "chạy hết nhóm đầu vào sai")
	_expect(_finished_match_is_frozen(), "chạy hết nhóm trận đã xong")
	if _failures > 0:
		print("FAIL %d/%d kiểm tra" % [_failures, _checks])
		quit(1)
	else:
		print("PASS %d kiểm tra luật (lỗi push_error phía trên là chủ ý)" % _checks)
		quit(0)


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("Hỏng: ", what)


func _new_sim(stage_id: String) -> BattleSim:
	return BattleSim.create(StageCatalog.get_stage(stage_id), BattleSim.STANDARD, StageCatalog.demo_squad())


func _step_equals_run() -> bool:
	var ids: Array[String] = []
	for stage in StageCatalog.all():
		ids.append(stage["id"])
	_expect(ids.size() == 5, "có năm chặng chính")
	ids.append("san-lo-gom")
	for id in ids:
		var by_hand := _new_sim(id)
		var guard := 0
		while by_hand.outcome == "" and guard < 1000:
			by_hand.step()
			guard += 1
		var automatic := _new_sim(id)
		var result := automatic.run()
		_expect(by_hand.result() == result, "step bằng tay khớp run ở " + id)
		_expect(by_hand.events == automatic.events, "sự kiện step khớp run ở " + id)
		_expect(not result.has("rulesVersion") and result.size() == 8, "result giữ đúng cấu trúc web ở " + id)
	_expect(BattleSim.RULES_VERSION == "web-p0a5-04", "phiên bản luật")
	return true


func _rejects(formation: Array[int], squad: Array[Dictionary], what: String) -> void:
	_expect(BattleSim.create(StageCatalog.get_stage("ngo-tre"), formation, squad) == null, what)


func _with(key: String, value: Variant) -> Array[Dictionary]:
	var squad := StageCatalog.demo_squad()
	squad[1][key] = value
	return squad


func _rejects_bad_input() -> bool:
	var squad := StageCatalog.demo_squad()
	_expect(BattleSim.is_legal_formation(BattleSim.STANDARD), "đội hình chuẩn hợp lệ")
	for cells: Array in [[22, 16, 18, 25], [22, 16, 18, 25, 25], [22, 16, 18, 25, 14], [22, 16, 18, 25, 30]]:
		var formation: Array[int] = []
		formation.assign(cells)
		_expect(not BattleSim.is_legal_formation(formation), "đội hình sai %s" % [cells])
		_rejects(formation, squad, "create từ chối %s" % [cells])
	var four := squad.duplicate()
	four.pop_back()
	_rejects(BattleSim.STANDARD, four, "thiếu cún")
	_rejects(BattleSim.STANDARD, _with("id", squad[0]["id"]), "trùng cá thể")
	_rejects(BattleSim.STANDARD, _with("id", ""), "mã rỗng")
	_rejects(BattleSim.STANDARD, _with("name", "   "), "tên trắng")
	_rejects(BattleSim.STANDARD, _with("health", 0), "máu 0")
	_rejects(BattleSim.STANDARD, _with("power", 301), "lực quá lớn")
	_rejects(BattleSim.STANDARD, _with("speed", 100.5), "tốc lẻ")
	_rejects(BattleSim.STANDARD, _with("range", 5), "tầm quá xa")
	_expect(BattleSim.create(StageCatalog.get_stage("ngo-tre"), BattleSim.STANDARD, _with("health", 170.0)) != null, "số float nguyên được nhận")
	return true


func _finished_match_is_frozen() -> bool:
	for id: String in ["ngo-tre", "san-phoi-giu-co"]:
		var sim := _new_sim(id)
		var before := sim.run()
		var tick := sim.tick
		var count := sim.events.size()
		var state := func() -> Array:
			return sim.units.map(func(u: BattleUnit) -> Array: return [u.cell, u.hp, u.gauge, u.acts])
		var cells: Array = state.call()
		sim.step()
		sim.step()
		_expect(sim.tick == tick and sim.events.size() == count, "không thêm nhịp ở " + id)
		_expect(sim.result() == before, "kết quả giữ nguyên ở " + id)
		_expect(cells == state.call(), "quân đứng yên ở " + id)
	return true
