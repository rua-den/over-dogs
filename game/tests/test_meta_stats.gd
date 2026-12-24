extends SceneTree
## Số tính tay từ GAME_DESIGN, giá, dữ liệu thật và dữ liệu hỏng.

var _checks := 0
var _failures := 0


func _init() -> void:
	_data()
	_stats()
	_units()
	_costs()
	_bad_data()
	if _failures == 0:
		print("PASS test_meta_stats: %d kiểm tra" % _checks)
	else:
		printerr("FAIL test_meta_stats: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("  sai: " + label)


func _data() -> void:
	var errors := GameData.validate()
	_check(errors.is_empty(), "dữ liệu thật: %s" % [errors])
	_check(GameData.dogs().size() == 12 and GameData.stage_count() >= 30, "12 cún, đủ các chương 1–3")
	_check(GameData.gear().items.size() == 12, "12 món")
	for n: int in range(1, 21):
		var stage := GameData.stage(n)
		var want := "hold" if n in [4, 8, 14, 17] else "eliminate"
		_check(stage.goal == want, "màn %d: mục tiêu" % n)
		_check(stage.chapter == (1 if n <= 10 else 2), "màn %d: chương" % n)
	for dog: Dictionary in GameData.dogs():
		_check(ResourceLoader.exists("res://assets/sprites/%s_idle.png" % dog.art) \
				or dog.art in ["samoyed", "phu-quoc", "beagle", "poodle", "siberian-husky", "pug", "pembroke-corgi"],
				"art cún " + dog.art)
	for foe: Dictionary in GameData.data().foes.foes:
		_check(ResourceLoader.exists("res://assets/sprites/%s_idle.png" % foe.art), "art quái " + foe.art)


func _build(level: int, star: int, gear: Dictionary = {}) -> Dictionary:
	return {"level": level, "star": star, "gear": gear}


func _worn(item: String, tier: int = 3) -> Dictionary:
	return {"item": item, "tier": tier}


func _stats() -> void:
	var one := {"collar": 1, "vest": 1, "band": 1, "paws": 1}
	var top := {"collar": 20, "vest": 20, "band": 20, "paws": 20}
	var base := Progression.stats("vang", _build(1, 1), one, ["vang"])
	_check(base == {"hp": 170, "power_m": 27000, "speed": 106, "set4": ""}, "Vàng cấp 1: %s" % base)
	# 170 × 3,36 × 1,6 = 913,9; 27 × 5,376 = 145,152.
	var grown := Progression.stats("vang", _build(60, 5), top, ["vang"])
	_check(grown.hp == 914 and grown.power_m == 145152 and grown.speed == 106, "Vàng 60 5★: %s" % grown)
	# Đồ tối đa +45% máu, lực, +12% tốc: 1325, 210,47, 118,7.
	var full := {"collar": _worn("tin-collar"), "vest": _worn("field-vest"),
		"band": _worn("cloth-band"), "paws": _worn("soft-paws")}
	var geared := Progression.stats("vang", _build(60, 5, full), top, ["vang"], false)
	_check(geared.hp == 1325 and geared.power_m == 210470 and geared.speed == 119, "đồ tối đa: %s" % geared)
	# Một món, một nửa lẻ: vòng cổ Thường ô cấp 1 = 5,75%; khăn chia đôi 2,875%.
	var collar := Progression.stats("vang", _build(1, 1, {"collar": _worn("red-collar", 1)}), one, ["vang"])
	_check(collar.power_m == 28553 and collar.hp == 170, "vòng cổ: %s" % collar)
	var band := Progression.stats("vang", _build(1, 1, {"band": _worn("cloth-band", 1)}), one, ["vang"])
	_check(band.power_m == 27776 and band.hp == 175, "khăn: %s" % band)
	_check(Progression.gear_bonus({}, top) == {"hp": 0, "power": 0, "speed": 0}, "ô trống cho 0")


func _units() -> void:
	var one := {"collar": 1, "vest": 1, "band": 1, "paws": 1}
	var canh := {"collar": _worn("tin-collar"), "vest": _worn("field-vest"),
		"band": _worn("guard-band"), "paws": _worn("leather-paws")}
	var unit := Progression.build_unit("vang", _build(1, 1, canh), one, ["vang"])
	# Áo 15,75% + nửa khăn 7,875% + bộ 10% = 33,625%: 170 → 227,2 → 227.
	_check(unit.set4 == "canh" and unit.hp == 227 and unit.start_gauge == 0, "Canh Sân 4: %s" % unit)
	var chay := {"collar": _worn("reed-collar"), "vest": _worn("rain-coat"),
		"band": _worn("blue-band"), "paws": _worn("runner-paws")}
	unit = Progression.build_unit("may", _build(1, 1, chay), one, ["may"])
	# Tốc 98 × (1 + 6,3% + 9%) = 112,99.
	_check(unit.set4 == "chay" and unit.start_gauge == 500 and unit.speed == 113, "Chạy Đồng 4: %s" % unit)
	var two := {"collar": _worn("red-collar", 1), "band": _worn("cloth-band", 1)}
	unit = Progression.build_unit("vang", _build(1, 1, two), one, ["vang"])
	_check(unit.set4 == "" and unit.power_m == 32569, "Săn Đêm 2: %s" % unit)
	for key: String in ["id", "name", "art", "role", "hp", "power_m", "speed", "range", "armor_pm",
			"skill", "skill_pm", "set4", "start_gauge"]:
		_check(unit.has(key), "build_unit thiếu " + key)
	for pair: Array in [[1, 1000], [9, 1000], [10, 1200], [25, 1400], [40, 1600]]:
		_check(Progression.build_unit("muc", _build(pair[0], 1), one, []).skill_pm == pair[1], "bậc chiêu %d" % pair[0])
	_check(Progression.build_unit("bong", _build(40, 1), one, []).skill_pm == 1300, "Bông bậc 4")
	_check(Progression.build_unit("may", _build(40, 1), one, []).skill_pm == 1300, "Mây bậc 4")
	_check(Progression.synergy(["vang", "muc", "milo", "bap", "bao"]) == {"hp": 160, "power": 60}, "đỡ đòn + đủ 4 vai")
	_check(Progression.synergy(["milo", "lap", "xoay"]) == {"hp": 0, "power": 110}, "3 Cắn không cộng mức 2")
	_check(Progression.synergy(["may", "bao", "bap", "dau"]) == {"hp": 80, "power": 80}, "2 Hỗ trợ, 2 Sủa")


func _costs() -> void:
	var total := 0
	for level: int in range(1, 60):
		_check(Progression.level_cost(level) == 40 * level, "giá cấp %d" % level)
		total += Progression.level_cost(level)
	_check(total == 70800, "tổng cơm tới 60")
	_check([1, 2, 3, 4, 5].map(Progression.star_cost) == [10, 15, 25, 40, 0], "giá sao")
	var stones := 0
	for level: int in range(1, 20):
		_check(Progression.slot_cost(level) == 5 * level, "giá rãnh %d" % level)
		stones += Progression.slot_cost(level)
	_check(stones == 950, "tổng đá một rãnh")
	# Đường cong của economy, chưa tính tune_pm của màn (số chỉnh theo máy cân bằng).
	var tunes := {}
	for n: int in [1, 2, 3, 9, 10, 11, 20]:
		tunes[n] = GameData.stage(n).tune_pm
		GameData.stage(n).tune_pm = 1000
	_check(Progression.foe_pm(1) == 1000 and Progression.foe_pm(2) == 1055 and Progression.foe_pm(3) == 1113, "foe_pm đầu")
	# 1055 chín lần là 1619, trùm chương × 1,04; màn 11 nối từ 1619 bằng 1029; màn 20 lại × 1,04.
	_check(Progression.foe_pm(9) == 1535 and Progression.foe_pm(10) == 1684, "foe_pm trùm 10")
	_check(Progression.foe_pm(11) == 1666 and Progression.foe_pm(20) == 2241, "foe_pm 11 và 20")
	for n: int in tunes:
		GameData.stage(n).tune_pm = tunes[n]
	var stage := Progression.stage_for_battle(10)
	_check(stage.id == 10 and stage.goal == "eliminate" and stage.foes[0].tag == "boss" and stage.foes[0].cell == 7, "stage_for_battle")
	_check(Progression.stage_for_battle(GameData.stage_count() + 1) == {}, "không có màn ngoài danh mục")


func _bad_data() -> void:
	var cases: Array = [
		["thiếu khóa", func(d: Dictionary) -> void: d.dogs.dogs[0].erase("hp")],
		["mã lạ", func(d: Dictionary) -> void: d.dogs.dogs[0].role = "bay"],
		["trùng mã", func(d: Dictionary) -> void: d.foes.foes[1].id = d.foes.foes[0].id],
		["quái lạ", func(d: Dictionary) -> void: d.campaign.stages[0].foes[0].foe = "rong"],
		["ô trùng", func(d: Dictionary) -> void: d.campaign.stages[0].foes[1].cell = d.campaign.stages[0].foes[0].cell],
		["ô ngoài bàn", func(d: Dictionary) -> void: d.campaign.stages[0].foes[0].cell = 15],
		["số âm", func(d: Dictionary) -> void: d.dogs.dogs[2].power = -1],
		["số lẻ", func(d: Dictionary) -> void: d.foes.foes[0].hp = 80.5],
		["quá ít quái", func(d: Dictionary) -> void: d.campaign.stages[0].foes.resize(3)],
		["bộ thiếu ô", func(d: Dictionary) -> void: d.gear.items[0].slot = "vest"],
		["màn đứt quãng", func(d: Dictionary) -> void: d.campaign.stages[3].id = 9],
		["rơi món lạ", func(d: Dictionary) -> void: d.economy.drops[0] = "kiem"],
		["thiếu cún", func(d: Dictionary) -> void: d.dogs.dogs.pop_back()],
		["khóa chiêu lạ", func(d: Dictionary) -> void: d.dogs.dogs[0].skill.hit = 5],
		["sai kiểu", func(d: Dictionary) -> void: d.gear.items = 5],
		["thiếu tệp", func(d: Dictionary) -> void: d.erase("economy")],
	]
	for case: Array in cases:
		var copy: Dictionary = GameData.data().duplicate(true)
		case[1].call(copy)
		_check(not GameData.validate(copy).is_empty(), "validate không bắt: " + case[0])
	_check(GameData.validate().is_empty(), "dữ liệu gốc không bị đổi")
