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
	_guard()
	_herd()
	_aura()
	_nip()
	_dig()
	_leap()
	_bark()
	_mark()
	_trick()
	_howl()
	_nap()
	_zoom()
	done("12 chiêu, số tính tay")


func _guard() -> void:
	var b := battle([[27, dog("vang", "guard", {"skill_pm": 1200})], [15, dog("ban")]], [foe(10), foe(3)])
	b.units[1].hp = 400
	var e := charged(b, 0)
	eq(e["skill"], "guard", "guard dùng")
	# 27 cách 15 bốn ô; ô trống kề bạn gần nhất là 16 (hòa với 20, lấy số nhỏ).
	eq(b.units[0].cell, 16, "guard chạy tới kề bạn")
	eq(b.units[1].shield, 216, "khiên bạn 100 x 1,8 x 1,2")
	eq(b.units[0].shield, 108, "khiên mình 100 x 0,9 x 1,2")
	eq(b.units[2].focus, 0, "quái với tới bạn quay sang Vàng")
	eq(b.units[3].focus, -1, "quái ở xa không bị kéo")
	var c := battle([[15, dog("vang", "guard")]], [foe(10)])
	eq(charged(c, 0)["skill"], "guard", "không ai cần thì đánh bằng chiêu")
	eq(c.units[1].hp, 890, "guard đánh 1100")


func _herd() -> void:
	var b := battle([[15, dog("muc", "herd")]], [foe(10)])
	b.units[1].gauge = 800
	charged(b, 0)
	eq(b.units[1].hp, 880, "herd đánh 1200")
	eq(b.units[1].gauge, 801 - 450, "herd lùi 450")
	eq(b.units[1].cell, 11, "herd đẩy về cột giữa")
	var c := battle([[15, dog("muc", "herd")]], [foe(10), foe(11)])
	charged(c, 0)
	eq(c.units[1].cell, 10, "ô bị chiếm thì không đẩy")


func _aura() -> void:
	var b := battle([[17, dog("tuyet", "aura")], [16, dog("a")], [25, dog("xa")]], [foe(12)])
	b.units[0].hp = 900
	b.units[1].hp = 500
	b.units[2].hp = 500
	charged(b, 0)
	eq(b.units[1].hp, 610, "aura hồi 1100 cho bạn kề")
	eq(b.units[0].hp, 1000, "aura hồi mình, không quá máu tối đa")
	eq(b.units[2].hp, 500, "ngoài 1 ô không được hồi")
	eq(b.units[3].hp, 900, "aura rồi đánh thường")
	var c := battle([[17, dog("tuyet", "aura")], [16, dog("a")]], [foe(12)])
	c.units[1].hp = 850
	eq(charged(c, 0)["kind"], "attack", "không ai dưới 85% thì giữ chiêu")
	eq(c.units[0].charge, 3, "chiêu được giữ")
	c.units[1].hp = 849
	eq(act(c, 0)["skill"], "aura", "dưới 85% thì dùng")
	eq(c.units[1].hp, 959, "hồi 110")


func _nip() -> void:
	var b := battle([[15, dog("milo", "nip")]], [foe(10)])
	b.units[1].gauge = 800
	charged(b, 0)
	eq(b.units[1].hp, 840, "nip 1600")
	eq(b.units[1].gauge, 301, "nip lùi 500")
	eq(b.units[1].focus, 0, "quái quay sang Milo")


func _dig() -> void:
	var foes := [foe(12, {"hp": 500}), foe(2, {"range": 3, "hp": 900})]
	var b := battle([[27, dog("lap", "dig", {}, {"draws": true})]], foes)
	charged(b, 0)
	eq(b.units[2].hp, 710, "dig đánh con tầm xa nhất 1900")
	eq(b.units[0].cell, 1, "hàng đầu không có sau lưng, hiện bên cạnh")
	eq(b.units[2].focus, 0, "draws: quái kề ô đáp quay sang")
	eq(b.units[1].focus, -1, "quái không kề thì không")
	var c := battle([[27, dog("lap", "dig")]], [foe(7, {"range": 3})])
	charged(c, 0)
	eq(c.units[0].cell, 2, "hiện sau lưng")
	eq(c.units[1].focus, -1, "mặc định không kéo chú ý")


func _leap() -> void:
	var b := battle([[22, dog("xoay", "leap")]], [foe(12, {"hp": 100}), foe(7)])
	charged(b, 0)
	eq(b.units[0].cell, 17, "leap tới ô kề con yếu nhất")
	eq(b.units[1].hp, 0, "leap hạ quái")
	eq(b.units[0].gauge, 1000 + 1 - 1000 + 400, "hạ bằng cú vồ thêm 400 thanh")
	var c := battle([[22, dog("xoay", "leap")]], [foe(12, {"hp": 500}), foe(7)])
	charged(c, 0)
	eq(c.units[1].hp, 310, "leap 1900")
	var d := battle([[15, dog("xoay", "leap")]], [foe(10, {"hp": 50}), foe(0)])
	act(d, 0)
	eq(d.units[0].gauge, 1, "đòn thường hạ quái không thêm thanh")
	var k := battle([[15, dog("xoay", "leap", {}, {"kill_any": true})]], [foe(10, {"hp": 50}), foe(0)])
	act(k, 0)
	eq(k.units[0].gauge, 401, "kill_any bật lại luật cũ")


func _bark() -> void:
	var b := battle([[22, dog("bap", "bark", {"range": 3})], [21, dog("a")]], [foe(12), foe(11, {"hp": 40}), foe(0)])
	b.units[1].hp = 500
	b.units[2].hp = 1000
	b.units[3].hp = 40
	# Mục tiêu thường là ô 12 (cách 2) thay vì ô 11 (cách 3).
	charged(b, 0)
	eq(b.units[2].hp, 890, "bark 1100")
	eq(b.units[3].hp, 0, "quái kề chịu 500 và chết")
	eq(b.units[1].hp, 580, "hạ quái thì hồi 800 cho bạn yếu nhất")
	eq(b.units[4].hp, 1000, "quái không kề không dính")


func _mark() -> void:
	var b := battle([[15, dog("dau", "mark")], [16, dog("a")]], [foe(10), foe(11)])
	charged(b, 0)
	eq(b.units[2].hp, 900, "mark đánh 1000, chưa tính dấu của chính nó")
	eq(b.units[2].mark_turns, 3, "dấu 3 lượt")
	b.units[1].range = 2
	b.units[3].hp = 0
	act(b, 1)
	eq(b.units[2].hp, 780, "dấu +20% cho cả đàn")
	for i in 3:
		act(b, 2)
	eq(b.units[2].mark_turns, 0, "hết dấu sau 3 lượt của quái")
	act(b, 1)
	eq(b.units[2].hp, 680, "hết dấu đánh thường")


func _trick() -> void:
	var b := battle([[22, dog("xu", "trick", {"range": 3, "skill_pm": 1200})]], [foe(12), foe(11), foe(1)])
	b.units[1].gauge = 700
	b.units[2].gauge = 600
	b.units[3].gauge = 600
	charged(b, 0)
	eq(b.units[1].gauge, 701 - 660, "trick 550 x 1,2")
	eq(b.units[2].gauge, 0, "thanh không xuống dưới 0")
	eq(b.units[3].gauge, 601, "chỉ hai quái")
	eq(b.units[1].hp + b.units[2].hp, 2000, "trick không gây sát thương")


func _howl() -> void:
	var may := dog("may", "howl", {"skill_pm": 1300}, {"first": 2})
	var b := battle([[17, may], [16, dog("a")], [25, dog("xa")]], [foe(12)])
	eq(act(b, 0)["kind"], "attack", "lượt 1 chưa hú")
	b.units[3].hp = 1000
	var e := act(b, 0)
	eq(e["skill"], "howl", "first: 2, hú ở lượt 2")
	eq(b.units[1].gauge, 2 + 715, "bạn trong 2 ô +550 x 1,3")
	eq(b.units[2].gauge, 2, "ngoài 2 ô không được")
	eq(b.units[3].hp, 900, "hú rồi đánh thường")
	eq(e["effects"][-2]["kind"], "focus", "quái trong tầm quay sang Mây")
	var turns: Array[String] = []
	for i in 6:
		b.units[1].gauge = 0
		turns.append(act(b, 0)["skill"])
	eq(turns, ["", "", "howl", "", "", "howl"] as Array[String], "sau đó 3 lượt một lần")


func _nap() -> void:
	var b := battle([[17, dog("bao", "nap")], [15, dog("a")], [20, dog("xa")]], [foe(12)])
	b.units[0].hp = 500
	b.units[1].hp = 500
	b.units[2].hp = 500
	charged(b, 0)
	eq(b.units[0].hp, 640, "nap hồi mình 1400")
	eq(b.units[1].hp, 640, "nap hồi bạn cách 2 ô")
	eq(b.units[2].hp, 500, "cách 3 ô không được")
	eq(b.units[3].hp, 1000, "nap không đánh")


func _zoom() -> void:
	var b := battle([[20, dog("bong", "zoom")], [21, dog("a")]], [foe(14)])
	charged(b, 0)
	eq(b.units[0].shield, 125, "khiên mình 1250")
	eq(b.units[1].shield, 125, "khiên bạn 1250")
	eq(b.units[0].cell, 24, "vụt sang cột đối xứng")
	eq(b.units[2].hp, 1000, "ngoài tầm thì không đánh")
	eq(charged(b, 0)["skill"], "", "khiên chưa mẻ thì giữ chiêu")
	var d := battle([[15, dog("bong", "zoom")]], [foe(14)])
	charged(d, 0)
	eq(d.units[1].hp, 900, "sang cánh kia còn trong tầm thì đánh")
