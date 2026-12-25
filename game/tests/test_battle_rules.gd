extends SceneTree

var _fails := 0
var _checks := 0


func eq(got: Variant, want: Variant, label: String) -> void:
	_checks += 1
	if typeof(got) != typeof(want) or got != want:
		_fails += 1
		print("HỎNG ", label, ": được ", got, ", cần ", want)


func done(name: String) -> void:
	if _fails == 0:
		print("PASS %s (%d phép kiểm)" % [name, _checks])
	quit(1 if _fails else 0)


## Cún mẫu: lực 100, máu 1000, tốc 1 để chỉ con được gọi mới tới lượt.
func dog(id: String, kind: String = "", extra: Dictionary = {}, skill_extra: Dictionary = {}) -> Dictionary:
	var skill := {}
	if kind != "":
		skill = {"kind": kind, "every": 3}
		skill.merge(skill_extra, true)
	var u := {"id": id, "name": id, "art": id, "role": "do", "hp": 1000, "power_m": 100000, "speed": 1,
		"range": 1, "armor_pm": 1000, "skill": skill, "skill_pm": 1000, "set4": "", "start_gauge": 0}
	u.merge(extra, true)
	return u


func foe(cell: int, extra: Dictionary = {}) -> Dictionary:
	var f := {"id": "q%d" % cell, "name": "q", "art": "q", "tag": "", "hp": 1000, "power": 100, "speed": 1,
		"range": 1, "pattern": "near", "cell": cell}
	f.merge(extra, true)
	return f


## dogs: [[ô, cún], ...]. Mã trong trận: cún từ 0 theo thứ tự, rồi quái.
func battle(dogs: Array, foes: Array, goal: String = "eliminate", more: Dictionary = {}) -> DogBattle:
	var formation: Array[int] = []
	var squad: Array[Dictionary] = []
	for d: Array in dogs:
		formation.append(d[0])
		squad.append(d[1])
	var stage := {"id": "t", "goal": goal, "foes": foes}
	stage.merge(more, true)
	return DogBattle.create(stage, formation, squad, 1000)


## Cho đúng một con tới lượt, trả sự kiện của nó.
func act(b: DogBattle, id: int) -> Dictionary:
	for u in b.units:
		u.gauge = mini(u.gauge, 990) if u.id != id else 1000
	var before := b.events.size()
	b.step()
	return b.events[before] if b.events.size() > before else {}


## Tới lượt kế tiếp là đủ số lượt tung chiêu.
func charged(b: DogBattle, id: int) -> Dictionary:
	b.units[id].charge = 2
	return act(b, id)


func _init() -> void:
	_counters()
	_damage_order()
	_set_canh()
	_set_san_chay()
	_shield_max()
	_gauge_cut()
	_held()
	_focus()
	_boss()
	_move()
	_assist()
	_hold()
	_timeout()
	_dies_before_turn()
	_invalid()
	_replay()
	done("luật trận chung")


func _hit_once(dog_extra: Dictionary, foe_extra: Dictionary) -> int:
	var b := battle([[15, dog("a", "", dog_extra)]], [foe(10, foe_extra)])
	act(b, 0)
	return 1000 - b.units[1].hp


func _counters() -> void:
	eq(_hit_once({"role": "can"}, {"tag": "rat"}), 125, "Cắn lên chuột")
	eq(_hit_once({"role": "can"}, {"tag": "toad"}), 125, "Cắn lên cóc")
	eq(_hit_once({"role": "sua"}, {"tag": "crow"}), 125, "Sủa xa lên quạ")
	eq(_hit_once({"role": "sua"}, {"tag": "wisp"}), 125, "Sủa xa lên ma")
	eq(_hit_once({"role": "can"}, {"tag": "crow"}), 100, "Cắn không khắc quạ")
	eq(_hit_once({"role": "sua"}, {"tag": "rat"}), 100, "Sủa không khắc chuột")
	eq(_hit_once({}, {"tag": "shell"}), 85, "vỏ giảm đòn thường")
	eq(_hit_once({}, {"tag": "boss", "shell": true}), 85, "trùm có vỏ")
	var b := battle([[15, dog("milo", "nip")]], [foe(10, {"tag": "shell"})])
	charged(b, 0)
	eq(b.units[1].hp, 840, "chiêu đánh đủ lên vỏ")


func _damage_order() -> void:
	var b := battle([[15, dog("a", "", {"armor_pm": 880})]], [foe(10)])
	act(b, 1)
	eq(b.units[0].hp, 1000 - 114, "lượt 1 quái 130%, giáp 880: 114,4")
	act(b, 1)
	eq(b.units[0].hp, 886 - 88, "lượt 2 quái 100%")
	act(b, 1)
	act(b, 1)
	eq(b.units[0].hp, 798 - 88 - 114, "lượt 4 lại 130%")
	var c := battle([[15, dog("a", "", {"power_m": 100})]], [foe(10)])
	act(c, 0)
	eq(c.units[1].hp, 999, "ít nhất 1 máu")
	eq(Fx.mul(3, 500), 2, "làm tròn nửa lên")


func _set_canh() -> void:
	var b := battle([[15, dog("a", "", {"set4": "canh"})]], [foe(10, {"power": 500})])
	b.units[0].hp = 1000
	act(b, 1)
	eq(b.units[0].hp, 350, "còn 35%")
	eq(b.units[0].shield, 120, "khiên 12% máu tối đa")
	b.units[1].power_m = 50000
	act(b, 1)
	eq(b.units[0].shield, 70, "khiên đỡ trước")
	eq(b.units[0].hp, 350, "máu không mất")
	eq(b.result()["stats"][0]["set_value"], 50, "Canh Sân đỡ 50")
	b.units[1].power_m = 200000
	act(b, 1)
	eq(b.units[0].shield, 0, "khiên vỡ, không có lần hai")
	eq(b.result()["stats"][0]["set_value"], 120, "tổng đỡ 120")


func _set_san_chay() -> void:
	var b := battle([[15, dog("a", "", {"set4": "san"})]], [foe(10), foe(11)])
	act(b, 0)
	eq(b.units[1].hp, 860, "đòn đầu +40%")
	act(b, 0)
	eq(b.units[1].hp, 760, "đòn sau như thường")
	b.units[0].range = 2
	b.units[1].hp = 0
	act(b, 0)
	eq(b.units[2].hp, 860, "quái khác lại +40%")
	eq(b.result()["stats"][0]["set_value"], 80, "Săn Đêm thêm 80")
	var c := battle([[15, dog("a", "", {"set4": "chay", "start_gauge": 500, "speed": 500})]], [foe(10)])
	eq(c.units[0].gauge, 500, "Chạy Đồng vào trận nửa thanh")
	c.step()
	eq(c.events.size(), 1, "đánh ngay nhịp 1")


func _shield_max() -> void:
	var b := battle([[20, dog("bong", "zoom")], [21, dog("a")]], [foe(0)])
	b.units[1].shield = 200
	charged(b, 0)
	eq(b.units[1].shield, 200, "khiên lớn hơn được giữ")
	eq(b.units[0].shield, 125, "không cộng dồn")
	eq(b.result()["stats"][0]["shielded"], 125, "chỉ tính phần tăng")


func _gauge_cut() -> void:
	var b := battle([[15, dog("milo", "nip")], [16, dog("milo2", "nip")]], [foe(10), foe(11)])
	b.units[1].range = 2
	b.units[2].gauge = 900
	b.units[3].hp = 0
	charged(b, 0)
	eq(b.units[2].gauge, 401, "lần 1 lùi 500")
	charged(b, 1)
	eq(b.units[2].gauge, 402 - 250, "lần 2 còn một nửa")
	eq(b.units[2].cuts, 2, "đếm hai lần")
	act(b, 2)
	eq(b.units[2].cuts, 0, "tới lượt thì đếm lại")


func _held() -> void:
	var b := battle([[25, dog("muc", "herd")]], [foe(0)])
	var moves: Array[String] = []
	for i in 3:
		moves.append(act(b, 0)["kind"])
	eq(moves, ["move", "move", "move"] as Array[String], "chưa với tới thì đi")
	for i in 3:
		act(b, 0)
	eq(b.units[0].charge >= 3, false, "tới nơi đã dùng chiêu")
	var c := battle([[25, dog("muc", "herd")]], [foe(0, {"hp": 100000})])
	c.units[0].charge = 10
	act(c, 0)
	eq(c.units[0].charge, 11, "giữ chiêu khi ngoài tầm")
	c.units[0].range = 8
	eq(act(c, 0)["skill"], "herd", "dùng ngay khi được")
	eq(act(c, 0)["skill"], "", "không dồn thành hai lần")


func _focus() -> void:
	var b := battle([[15, dog("a")], [16, dog("b")]], [foe(10, {"range": 3})])
	b.units[2].focus = 1
	act(b, 2)
	eq(b.units[1].hp, 870, "bị kéo thì đánh con đó")
	eq(b.units[2].focus, -1, "dùng một lần")
	act(b, 2)
	eq(b.units[0].hp, 900, "lượt sau về mục tiêu thường")
	var c := battle([[15, dog("a")], [29, dog("xa")]], [foe(10)])
	c.units[2].focus = 1
	act(c, 2)
	eq(c.units[0].hp, 870, "con kéo ngoài tầm thì đánh mục tiêu thường")
	eq(c.units[2].focus, -1, "hết sau lượt kế dù không đánh được")
	var d := battle([[15, dog("milo", "nip")], [16, dog("milo2", "nip")]], [foe(11, {"range": 3})])
	d.units[0].range = 2
	charged(d, 0)
	charged(d, 1)
	eq(d.units[2].focus, 1, "lần kéo sau thay lần trước")


func _boss() -> void:
	var b := battle([[15, dog("a")], [16, dog("b")], [28, dog("c")]], [foe(10, {"pattern": "boss", "tag": "boss"})])
	eq(act(b, 3)["kind"], "attack", "trùm lượt 1")
	eq(b.units[0].hp, 900, "trùm không có đòn 130%")
	act(b, 3)
	var w := act(b, 3)
	eq(w["kind"], "windup", "lượt 3 lấy đà")
	eq(b.units[0].hp, 800, "lấy đà không gây sát thương")
	b.units[1].cell = 11
	b.units[1].hp = 1000
	eq(act(b, 3)["kind"], "sweep", "lượt 4 quét")
	eq(b.units[0].hp, 700, "mục tiêu 100%")
	eq(b.units[1].hp, 1000, "ô 11 không kề ô 15")
	var c := battle([[15, dog("a")], [16, dog("b")]], [foe(10, {"pattern": "boss"})])
	c.units[2].windup = true
	act(c, 2)
	eq(c.units[0].hp, 900, "mục tiêu quét")
	eq(c.units[1].hp, 945, "ô kề 55%")


func _move() -> void:
	var b := battle([[27, dog("a")]], [foe(2)])
	act(b, 0)
	eq(b.units[0].cell, 22, "đi thẳng một ô")
	var c := battle([[27, dog("a")]], [foe(2), foe(14, {"pattern": "weak", "hp": 5})])
	act(c, 2)
	eq(c.units[2].cell != 14, true, "quái weak đi tìm con yếu")


func _assist() -> void:
	var b := battle([[15, dog("a")], [18, dog("b")]], [foe(10, {"hp": 50}), foe(13), foe(4)])
	var e := act(b, 0)
	eq(e.kind, "attack", "vẫn hiển thị đòn kết liễu")
	eq(e.effects.back().source, "assist", "ghi lại bước hỗ trợ")
	eq(b.units[0].cell, 10, "đi một ô tới quái gần bạn")
	eq(b.units[3].hp, 1000, "không tấn công hai lần")
	var nearby := battle([[15, dog("a", "", {"range": 2})]], [foe(10, {"hp": 50}), foe(11)])
	act(nearby, 0)
	eq(nearby.units[0].cell, 15, "có quái trong tầm thì đứng lại")
	var stake := battle([[15, dog("a")]], [foe(10, {"hp": 50}), foe(0)], "hold")
	act(stake, 0)
	eq(stake.units[0].cell, 15, "không bỏ cọc để hỗ trợ")
	var scaled := battle([[15, dog("xu", "trick", {"skill_pm": 1200}, {"cut": 500})]], [foe(10)])
	scaled.units[1].gauge = 800
	charged(scaled, 0)
	eq(scaled.units[1].gauge, 201, "lùi thanh theo bậc chiêu")
	var report := preload("res://ui/battle_fx/report.gd")
	eq(report.mvp(b, b.result().stats), 0, "MVP đòn kết liễu")
	b.units[1].stat_healed = 75
	eq(report.mvp(b, b.result().stats), 1, "MVP tính cả hồi máu")
	var build := {"level":1, "star":1, "gear":{}}
	var slots := {"collar":1, "paws":1, "band":1, "vest":1}
	var plain := Progression.build_unit("may", build, slots, ["may"])
	build.gear.paws = {"item":"runner-paws", "tier":3}
	var fast := Progression.build_unit("may", build, slots, ["may"])
	eq(fast.skill.gauge > plain.skill.gauge, true, "Mây thêm thanh nhờ trang bị tăng tốc")
	eq(DogBattle.skill_preview(fast) != DogBattle.skill_preview(plain), true, "mô tả phản ánh đồ")


func _hold() -> void:
	var won := battle([[25, dog("a")], [27, dog("b")], [29, dog("c")]], [foe(0, {"speed": 1})], "hold")
	for u in won.units.slice(0, 3):
		u.speed = 400
	won.run()
	eq(won.outcome, "won", "giữ cọc thắng")
	eq(won.reason, "hold-target", "đủ 20 giây")
	eq(won.hold_ms[0], 20000, "cộng dồn 20000")
	var none := battle([[25, dog("a")]], [foe(0)], "hold")
	none.run()
	eq([none.outcome, none.reason, none.tick], ["lost", "timeout", 300], "không ai giữ được là thua")


func _timeout() -> void:
	var b := battle([[25, dog("a")]], [foe(0)])
	b.run()
	eq([b.outcome, b.reason, b.tick], ["lost", "timeout", 300], "hết 300 nhịp")
	var c := battle([[25, dog("a")]], [foe(0)], "eliminate", {"max_ticks": 7})
	eq(c.run()["ticks"], 7, "max_ticks ghi đè")
	c.step()
	eq(c.tick, 7, "xong rồi thì step không làm gì")


func _dies_before_turn() -> void:
	var b := battle([[15, dog("a", "", {"speed": 1000})]], [foe(10, {"hp": 50, "speed": 1000}), foe(0)])
	b.step()
	var actors: Array = b.events.map(func(e: Dictionary) -> int: return e["actor"])
	eq(actors, [0], "quái bị hạ trước lượt thì không đánh")
	eq(b.units[0].hp, 1000, "không mất máu")
	var c := battle([[15, dog("a", "", {"speed": 1000})]], [foe(10, {"hp": 50, "speed": 1000})])
	c.step()
	eq([c.outcome, c.reason], ["won", "elimination"], "hạ hết là thắng ngay")


func _invalid() -> void:
	var stage := {"id": "t", "goal": "eliminate", "foes": [foe(0)]}
	var cells: Array[int] = [15]
	var squad: Array[Dictionary] = [dog("a")]
	eq(DogBattle.check(stage, cells, squad, 1000), "", "đầu vào đúng")
	var bad_cells: Array[int] = [3]
	var two: Array[Dictionary] = [dog("a"), dog("a")]
	var two_cells: Array[int] = [15, 16]
	for bad: Array in [
		[{"id": "t"}, cells, squad, 1000], [{"id": "t", "goal": "x", "foes": [foe(0)]}, cells, squad, 1000],
		[{"id": "t", "goal": "hold", "foes": []}, cells, squad, 1000], [stage, bad_cells, squad, 1000],
		[stage, two_cells, two, 1000], [stage, two_cells, squad, 1000], [stage, cells, squad, 0],
		[{"id": "t", "goal": "hold", "foes": [foe(0), foe(0)]}, cells, squad, 1000],
		[{"id": "t", "goal": "hold", "foes": [foe(20)]}, cells, squad, 1000],
		[stage, cells, [dog("a", "", {"hp": 0})] as Array[Dictionary], 1000],
		[stage, cells, [dog("a", "", {"hp": 1.5})] as Array[Dictionary], 1000],
		[stage, cells, [dog("a", "bay")] as Array[Dictionary], 1000],
		[stage, cells, [dog("a", "nip", {}, {"every": 0})] as Array[Dictionary], 1000],
		[stage, cells, [dog("a", "nip", {}, {"cut": -1})] as Array[Dictionary], 1000],
	]:
		eq(DogBattle.check(bad[0], bad[1], bad[2], bad[3]) != "", true, "từ chối " + str(bad[0]).left(40) + str(bad[2]).left(60))
	eq(DogBattle.create(stage, bad_cells, squad, 1000), null, "create trả null")
	var floats := {"id": "t", "goal": "eliminate", "foes": [foe(0, {"hp": 10.0, "cell": 0.0})]}
	eq(DogBattle.check(floats, cells, squad, 1000), "", "nhận số float nguyên từ JSON")
	eq(DogBattle.create(floats, cells, squad, 1500).units[1].max_hp, 15, "foe_pm nhân máu")
	eq(DogBattle.create(floats, cells, squad, 1500).units[1].power_m, 150000, "foe_pm nhân lực")


## Trận đủ 12 chiêu để phát lại.
func _mixed(seed_index: int) -> DogBattle:
	var kinds := DogBattle.KINDS.slice(1)
	var dogs: Array = []
	var cells: Array[int] = [20, 21, 22, 23, 24]
	for i in 5:
		var kind: String = kinds[(seed_index + i * 5) % 12]
		var extra := {"speed": 90 + i * 7, "range": 1 + i % 3, "power_m": 30000, "hp": 300,
			"set4": ["canh", "san", "", "chay", ""][(seed_index + i) % 5], "role": ["can", "sua", "do", "ho"][i % 4]}
		dogs.append([cells[i], dog("d%d" % i, kind, extra, {"draws": true})])
	var foes := [foe(1, {"speed": 90, "hp": 260, "power": 40, "tag": "rat"}), foe(3, {"speed": 110, "hp": 180, "range": 3, "tag": "crow"}),
		foe(6, {"speed": 80, "hp": 300, "power": 35, "pattern": "boss", "tag": "boss"}), foe(8, {"speed": 100, "hp": 150, "pattern": "weak"}),
		foe(12, {"speed": 95, "hp": 220, "tag": "shell"})]
	return battle(dogs, foes, "hold" if seed_index % 4 == 3 else "eliminate")


func _replay() -> void:
	var seen := {}
	for n in 48:
		var played := _mixed(n)
		var result := played.run()
		var stepped := _mixed(n)
		while stepped.outcome == "":
			stepped.step()
		var quiet := _mixed(n)
		quiet.record_events = false
		eq(stepped.result(), result, "run = step %d" % n)
		eq(quiet.run(), result, "không ghi sự kiện cho cùng kết quả %d" % n)
		eq(quiet.events.size(), 0, "không dựng sự kiện")
		var start := _mixed(n)
		var state: Array[Dictionary] = []
		for u in start.units:
			state.append({"hp": u.hp, "shield": u.shield, "gauge": u.gauge, "cell": u.cell, "mark": 0, "focus": -1, "speed": u.speed})
		var index := 0
		for t in range(1, played.tick + 1):
			for s in state:
				if s["hp"] > 0:
					s["gauge"] += s["speed"]
			while index < played.events.size() and played.events[index]["tick"] == t:
				var e := played.events[index]
				index += 1
				var actor: Dictionary = state[e["actor"]]
				actor["gauge"] -= 1000
				actor["mark"] = maxi(0, actor["mark"] - 1)
				seen[e["kind"] + e["skill"]] = true
				for fx: Dictionary in e["effects"]:
					var s: Dictionary = state[fx["unit"]]
					seen[fx["kind"]] = true
					var key: String = {"damage": "hp", "heal": "hp", "blocked": "shield", "shield": "shield",
						"gauge": "gauge", "push": "cell", "move": "cell", "mark": "mark", "focus": "focus", "faint": "hp"}[fx["kind"]]
					if fx["kind"] != "faint":
						if s[key] != fx["from"]:
							eq(s[key], fx["from"], "from của %s trận %d nhịp %d" % [fx["kind"], n, t])
						s[key] = fx["to"]
					else:
						eq(s["hp"], 0, "faint khi hết máu")
		eq(index, played.events.size(), "dùng hết sự kiện")
		for u in played.units:
			var s := state[u.id]
			eq([s["hp"], s["shield"], s["gauge"], s["cell"], s["mark"], s["focus"]],
				[u.hp, u.shield, u.gauge, u.cell, u.mark_turns, u.focus], "phát lại trận %d con %d" % [n, u.id])
	for name: String in ["damage", "blocked", "heal", "shield", "gauge", "push", "move", "mark", "focus", "faint",
			"attack", "windup", "sweep", "skillguard", "skillherd", "skillaura", "skillnip", "skilldig", "skillleap",
			"skillbark", "skillmark", "skilltrick", "skillhowl", "skillnap", "skillzoom"]:
		eq(seen.has(name), true, "phát lại có gặp " + name)
