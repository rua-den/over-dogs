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


## Đo số trận mỗi giây của đội đủ năm chiêu, không ghi sự kiện. Không đặt ngưỡng theo máy.
const COUNT := 1000


func _init() -> void:
	var kinds: Array[String] = ["guard", "leap", "bark", "howl", "nap"]
	var dogs: Array = []
	for i in 5:
		dogs.append([20 + i, dog(kinds[i], kinds[i], {"hp": 180, "power_m": 26000, "speed": 95 + i * 5, "range": 1 + i % 3})])
	var foes: Array = []
	for i in 5:
		foes.append(foe(i * 3, {"hp": 150, "power": 18, "speed": 90 + i * 6, "range": 1 + int(i == 2) * 2}))
	var ticks := 0
	var setup_us := 0
	var started := Time.get_ticks_usec()
	var first: Dictionary = {}
	for n in COUNT:
		var at := Time.get_ticks_usec()
		var b := battle(dogs, foes)
		b.record_events = false
		setup_us += Time.get_ticks_usec() - at
		var r := b.run()
		ticks += b.tick
		if n == 0:
			first = r
		elif n == COUNT - 1:
			eq(r, first, "tất định")
	var seconds := (Time.get_ticks_usec() - started) / 1000000.0
	print("%d trận/giây, trung bình %d nhịp, %s; dựng trận %d us" % [int(COUNT / seconds), ticks / COUNT, first["outcome"], setup_us / COUNT])
	done("tốc độ")
