extends SceneTree
## So từng nhịp và từng sự kiện của Godot với dữ liệu chuẩn sinh từ bản web.

const GOLDEN := "res://tests/golden/traces.json"


func _init() -> void:
	# Lỗi chạy giữa chừng trả false, nên không thể thoát 0 nhầm.
	quit(0 if _check() else 1)


func _check() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	if not parsed is Dictionary:
		print("FAIL không đọc được ", GOLDEN)
		return false
	var golden: Dictionary = StageCatalog._integers(parsed)
	var outcomes := {}
	var types := {}
	var full := 0
	var ticks := 0
	var failures := 0
	for case: Dictionary in golden["cases"]:
		var formation: Array[int] = []
		formation.assign(case["formation"])
		var squad: Array[Dictionary] = []
		squad.assign(golden["squads"][case["squad"]])
		var sim := BattleSim.create(StageCatalog.get_stage(case["stage"]), formation, squad)
		if sim == null:
			print("FAIL không tạo được trận ", case["name"])
			return false
		var problem := _compare(case, sim)
		if problem != "":
			if failures == 0:
				print("Trận lệch đầu tiên: ", case["name"])
				print(problem)
			failures += 1
			continue
		ticks += sim.tick
		full += 1 if case.has("events") else 0
		var key := sim.outcome + "/" + sim.reason
		outcomes[key] = outcomes.get(key, 0) + 1
		for event in sim.events:
			types[event["type"]] = types.get(event["type"], 0) + 1
	var total: int = golden["cases"].size()
	if failures > 0 or total < 300:
		print("FAIL %d/%d trận lệch" % [failures, total])
		return false
	print("Bao phủ (đếm ở bản web): ", golden["coverage"])
	print("PASS %d trận, %d nhịp khớp trạng thái (%d trận so từng sự kiện, %d so hash) kết cục=%s sự kiện=%s"
		% [total, ticks, full, total - full, outcomes, types])
	return true


static func _event_line(event: Dictionary) -> String:
	var splash := PackedStringArray()
	for pair: Array in event["splash"]:
		splash.append("%d:%d" % [pair[0], pair[1]])
	return "%d|%d|%d|%d|%s|%s|%s\n" % [
		event["tick"], event["actor"], -1 if event["target"] == null else event["target"],
		event["damage"], event["type"], ";".join(splash), event["text"],
	]


static func _state_line(sim: BattleSim) -> String:
	var units := PackedStringArray()
	for u in sim.units:
		units.append("%d,%d,%d,%d,%d,%d" % [u.hp, u.cell, u.gauge, 1 if u.windup else 0, u.acts, u.facing])
	var stakes := PackedStringArray()
	for stake in sim.stakes:
		var owner: String = "-" if stake["owner"] == null else stake["owner"]
		stakes.append(owner + ("!" if stake["contested"] else ""))
	return "%d|%d,%d|%s|%s" % [sim.tick, sim.hold_ms[0], sim.hold_ms[1], ";".join(units), ",".join(stakes)]


func _compare(case: Dictionary, sim: BattleSim) -> String:
	var want_ticks: String = case["ticks"]
	var chain := ""
	var bad_tick := 0
	var bad_state := ""
	while sim.outcome == "":
		sim.step()
		chain = (chain + _state_line(sim)).sha256_text().left(8)
		if bad_tick == 0 and chain != want_ticks.substr((sim.tick - 1) * 8, 8):
			bad_tick = sim.tick
			bad_state = _state_line(sim)

	# Sự kiện lệch đầu tiên cụ thể hơn hash, nên báo trước.
	var problem := ""
	if case.has("events"):
		var expected: Array = case["events"]
		for i in maxi(expected.size(), sim.events.size()):
			var want := _event_line(expected[i]) if i < expected.size() else "(hết)"
			var have := _event_line(sim.events[i]) if i < sim.events.size() else "(hết)"
			if want != have:
				problem = "Sự kiện %d\n  web:   %s\n  godot: %s\n" % [i, want.strip_edges(), have.strip_edges()]
				break
	if bad_tick > 0:
		return problem + "Trạng thái lệch từ nhịp %d; ở Godot: %s" % [bad_tick, bad_state]
	if problem != "":
		return problem
	if sim.tick * 8 != want_ticks.length():
		return "Số nhịp: web=%d godot=%d" % [want_ticks.length() / 8, sim.tick]
	var lines := PackedStringArray()
	for event in sim.events:
		lines.append(_event_line(event))
	if "".join(lines).sha256_text() != case["hash"]:
		return "Hash chuỗi sự kiện khác (%d sự kiện ở Godot, %d ở web)" % [sim.events.size(), case["result"]["turns"]]

	var got := sim.result()
	var trace: Array = got["detail"]["trace"]
	got["detail"].erase("trace")
	if trace.size() != sim.events.size():
		return "trace có %d dòng, sự kiện có %d" % [trace.size(), sim.events.size()]
	return _diff("result", case["result"], got)


## So khóa và giá trị; int và float bằng nhau được coi là khớp.
func _diff(path: String, want: Variant, have: Variant) -> String:
	if want is Dictionary and have is Dictionary:
		if want.size() != have.size() or not want.has_all(have.keys()):
			return "%s: khóa web=%s godot=%s" % [path, want.keys(), have.keys()]
		for key: Variant in want:
			var found := _diff(path + "." + str(key), want[key], have[key])
			if found != "":
				return found
		return ""
	if want is Array and have is Array:
		if want.size() != have.size():
			return "%s: web=%s godot=%s" % [path, want, have]
		for i in want.size():
			var found := _diff("%s[%d]" % [path, i], want[i], have[i])
			if found != "":
				return found
		return ""
	var numbers := (want is int or want is float) and (have is int or have is float)
	if (numbers or typeof(want) == typeof(have)) and want == have:
		return ""
	return "%s: web=%s godot=%s" % [path, want, have]
