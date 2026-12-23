extends SceneTree
## Ba món ăn: khóa trong đội hình, tác dụng trong DogBattle, hết sau 5 trận.

var _checks := 0
var _failures := 0


func _init() -> void:
	var p := Player.new(Player.default_state())
	var plain := p.squad_for_stage(1)
	_check(not plain[0].has("start_shield") and not plain[0].has("first_skill_pm"), "không ăn thì không có khóa")
	_check(p.choose_meal("pho").reason == "unknown" and p.state.meal.left == 0, "món lạ")

	p.choose_meal("chao")
	var squad := p.squad_for_stage(1)
	_check(squad[0].start_shield == Fx.mul(squad[0].hp, 80), "cháo 8%")
	var battle := _battle(squad)
	_check(battle.units[0].shield == squad[0].start_shield, "khiên lúc vào trận")

	p.choose_meal("comnam")
	squad = p.squad_for_stage(1)
	_check(squad[0].start_gauge == 200 and _battle(squad).units[0].gauge == 200, "cơm nắm +200")

	p.choose_meal("xuong")
	squad = p.squad_for_stage(1)
	_check(squad[0].first_skill_pm == 1200 and _battle(squad).units[0].first_skill_pm == 1200, "xương hầm")
	# Cùng trận, chỉ khác món: chiêu đầu của Milo gây đúng 120%, chiêu sau như cũ.
	var with_meal := _milo_hits(1200)
	var without := _milo_hits(1000)
	# 29 lực × 1,6 = 46,4; thêm 1,2 = 55,68.
	_check(with_meal.size() >= 2 and without.size() >= 2 and with_meal[0] == 56 and without[0] == 46 \
			and with_meal[1] == without[1], "chiêu đầu +20%%: %s / %s" % [with_meal, without])

	var bad := squad.duplicate(true)
	bad[0].first_skill_pm = 500
	_check(DogBattle.check(Progression.stage_for_battle(1), [22, 16, 18, 25, 29], bad, 1000) != "", "khóa sai bị từ chối")

	for i: int in 4:
		p.meal_fought()
	_check(p.state.meal == {"id": "xuong", "left": 1}, "còn 1 trận")
	p.meal_fought()
	p.meal_fought()
	_check(p.state.meal == {"id": "", "left": 0} and not p.squad_for_stage(1)[0].has("first_skill_pm"), "hết sau 5 trận")

	p.set_dog_name("  Bơ Đậu Phộng Rang  ")
	_check(p.dog_name("vang") == "Bơ Đậu Phộng" and p.dog_name("muc") == "Mực", "tên: " + p.dog_name("vang"))
	_check(Player.sanitize(JSON.parse_string(JSON.stringify(p.state))) == p.state, "tên và món qua JSON")

	var dir := "user://test_erase_%d" % OS.get_process_id()
	var store := SaveStore.new(dir)
	store.save_state(SaveStore.default_state())
	store.save_state(SaveStore.default_state())
	PurchaseLedger.new(dir.path_join("purchases.log")).append("o1", "thu", "paid")
	_check(store.erase() == OK and store.load_state() == SaveStore.default_state() and store.last_load_status == "new", "xóa")
	_check(FileAccess.file_exists(dir.path_join("purchases.log")), "giữ sổ mua")
	DirAccess.remove_absolute(dir.path_join("purchases.log"))
	DirAccess.remove_absolute(dir)

	if _failures == 0:
		print("PASS test_meta_meals: %d kiểm tra" % _checks)
	else:
		printerr("FAIL test_meta_meals: %d/%d" % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("  sai: " + label)


func _battle(squad: Array[Dictionary]) -> DogBattle:
	var cells: Array[int] = [22, 16, 18, 25, 29]
	return DogBattle.create(Progression.stage_for_battle(1), cells.slice(0, squad.size()), squad, 1000)


## Sát thương các lần Milo cắn gót vào một quái thật trâu đứng sẵn trước mặt.
func _milo_hits(first_pm: int) -> Array:
	var unit := Progression.build_unit("milo", {"level": 1, "star": 1, "gear": {}}, {}, ["milo"])
	unit.first_skill_pm = first_pm
	var squad: Array[Dictionary] = [unit]
	var stage := {"id": 1, "goal": "eliminate", "foes": [{"id": "chuot", "hp": 100000, "power": 1,
		"speed": 50, "range": 1, "pattern": "near", "tag": "beetle", "cell": 12}]}
	var cells: Array[int] = [17]
	var battle := DogBattle.create(stage, cells, squad, 1000)
	battle.run()
	var hits := []
	for event: Dictionary in battle.events:
		if event.actor == 0 and event.kind == "skill":
			for effect: Dictionary in event.effects:
				if effect.kind == "damage":
					hits.append(effect.amount)
	return hits
