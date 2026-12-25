extends SceneTree
## Rule helper unit tests; actual DogBattle integration tests come separately.
const Terrain = preload("res://battle/late_terrain.gd")
const Unit = preload("res://battle/dog_unit.gd")
var count := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		failed += 1
		printerr("FAIL " + label)

func make_unit(id: int, cell: int, foe: bool = false) -> DogUnit:
	var u := Unit.new()
	u.id = id
	u.cell = cell
	u.hp = 100
	u.is_foe = foe
	return u

func _init() -> void:
	var mask := Terrain.cell_mask([0, 7, 14, 29])
	var stage := {"foes": [{"id": "bu-nhin-rom"}], "scare": {"actor": "bu-nhin-rom", "first_actor_turn": 3, "repeat_actor_turns": 3, "distance": 3, "max_targets": 2, "retreat_cells": 1}}
	check(Terrain.check_stage({}) == "", "old stage accepted")
	check(Terrain.check_stage(stage) == "", "scare schema accepted")
	check(Terrain.check_stage({"conceal_cells": [0, 29], "range_penalty": 1}) == "", "fields accepted")
	for bad in [{"conceal_cells": [0, 0]}, {"conceal_cells": [-1]}, {"conceal_cells": [30]}, {"conceal_cells": [1.5]}, {"conceal_cells": "bad"}, {"range_penalty": -1}, {"range_penalty": 2}, {"range_penalty": 0.5}, {"scare": {}}, {"scare": stage.scare, "foes": []}, {"scare": stage.scare, "foes": [{"id":"bu-nhin-rom"}, {"id":"bu-nhin-rom"}]}]:
		check(Terrain.check_stage(bad) != "", "invalid "+str(bad))
	for base in range(1, 9):
		check(Terrain.effective_range(base, 0) == base, "old range identity")
		check(Terrain.effective_range(base, 1) == maxi(1, base - 1), "dark range floor")
	for a in 30:
		for b in 30:
			@warning_ignore("integer_division")
			var d := absi(a / 5 - b / 5) + absi(a % 5 - b % 5)
			check(Terrain.visible(0, a, b), "absent conceal %d→%d" % [a,b])
			check(Terrain.distance(a, b) == d, "Manhattan %d→%d" % [a,b])
			check(Terrain.visible(mask, a, b) == (not [0,7,14,29].has(b) or d <= 1), "conceal %d→%d" % [a,b])
	for target in 30:
		check(Terrain.pursuit_range(mask, target, 4) == (1 if [0,7,14,29].has(target) else 4), "BFS approach")
	check(not Terrain.visible(mask, -1, 0) and not Terrain.visible(mask, 0, 30), "offboard")
	var boss := make_unit(7, 7, true)
	boss.roster_id = "bu-nhin-rom"
	var rule: Dictionary = stage.scare
	for turn in range(1, 13):
		boss.acts = turn
		check(Terrain.scare_due(rule, boss) == (turn % 3 == 0), "scare turn %d" % turn)
	boss.acts = 3
	var a := make_unit(2, 8)
	var b := make_unit(1, 12)
	var c := make_unit(4, 9)
	var d := make_unit(0, 14)
	var dead := make_unit(3, 6); dead.hp = 0
	var candidates: Array[DogUnit] = [dead, d, c, a, b]
	var chosen := Terrain.scare_targets(rule, boss, candidates, Terrain.cell_mask([14]))
	check(chosen.size() == 2 and chosen[0] == b and chosen[1] == a, "closest and stable id ordering")
	var lone: Array[DogUnit] = [d]
	check(Terrain.scare_targets(rule, boss, lone, Terrain.cell_mask([14])).is_empty(), "concealed unit beyond one")
	boss.hp = 0
	check(not Terrain.scare_due(rule,boss) and Terrain.scare_targets(rule,boss,candidates,0).is_empty(),"dead boss")
	boss.hp = 100
	boss.roster_id = "other"
	check(not Terrain.scare_due(rule,boss), "unrelated actor")
	var grid := PackedInt32Array()
	grid.resize(30); grid.fill(-1)
	for cell in 30:
		a.cell = cell
		check(Terrain.retreat_cell(a, grid) == (cell+5 if cell < 25 else -1), "one retreat %d" % cell)
		if cell < 25:
			check(Terrain.retreat_cell(a, grid, 1 << (cell+5)) == -1, "blocked square %d" % cell)
			grid[cell+5] = 3
			check(Terrain.retreat_cell(a, grid) == -1, "occupied square %d" % cell)
			grid[cell+5] = -1
	a.hp = 0
	check(Terrain.retreat_cell(a,grid) == -1,"dead no retreat")
	check(Terrain.retreat_cell(boss,grid) == -1,"foe no retreat")
	if failed == 0:
		print("PASS late terrain helper %d checks (not DogBattle runtime)" % count)
	else:
		printerr("FAILED late terrain helper %d/%d" % [failed,count])
	quit(1 if failed else 0)
