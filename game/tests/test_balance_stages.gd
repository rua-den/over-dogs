extends SceneTree
## Giữ tính chất của màn 1, màn 6 và màn 16-19 (tools/balance/early.gd dựng người chơi bình thường).

const Early := preload("res://tools/balance/early.gd")

var _failures := 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		printerr("HỎNG " + label)


func _init() -> void:
	# Màn 1: chưa nâng gì, thế mặc định vẫn thắng và không con nào gục.
	for meal: String in Early.MEALS:
		var fresh := Early.variant(Early.arrival(1), 0, true, meal)
		var result := Early.fight(1, fresh.squad_for_stage(1), Early.DEFAULT)
		_check(result[0] == 1 and result[1] == 0, "màn 1 thắng chắc (%s): %s" % [meal, result])
	# Màn 6: ở cấp lúc tới nơi và thấp hơn 2 cấp, thế mặc định thua, ít nhất 8 trong 60 nước đi thắng.
	for delta: int in [0, -2]:
		for meal: String in Early.MEALS:
			var player := Early.variant(Early.arrival(6), delta, false, meal)
			var squad := player.squad_for_stage(6)
			_check(Early.fight(6, squad, Early.DEFAULT)[0] == 0, "màn 6 thế mặc định phải thua (%d %s)" % [delta, meal])
			if meal == "":
				var wins := Early.singles(6, squad)
				_check(wins >= 8, "màn 6 có %d/60 nước thắng ở cấp %d" % [wins, delta])
	# Màn 16-19: người chơi bình thường để thế mặc định thì thua, ít nhất 8 trong 60 nước đi thắng,
	# và ít nhất 3 trong các đội lập được từ cún đang có thắng được (mặc định hoặc một nước).
	for n: int in [16, 17, 18, 19]:
		var player := Early.arrival(n)
		var squad := player.squad_for_stage(n)
		_check(Early.fight(n, squad, Early.DEFAULT)[0] == 0, "màn %d thế mặc định phải thua" % n)
		var wins := Early.singles(n, squad)
		_check(wins >= 8, "màn %d có %d/60 nước thắng" % [n, wins])
		var owned: Array = player.state.dogs.keys()
		var winning: Array = []
		for team: Array in _teams(owned, 0, []):
			player.state.team = team
			var other := player.squad_for_stage(n)
			if Early.fight(n, other, Early.DEFAULT)[0] == 1 or Early.singles(n, other) > 0:
				winning.append(team)
		print("màn %d: %d/60 nước, %d đội thắng được: %s" % [n, wins, winning.size(), winning])
		_check(winning.size() >= 3, "màn %d chỉ có %d đội thắng được" % [n, winning.size()])
	if _failures == 0:
		print("PASS test_balance_stages")
	quit(1 if _failures else 0)


## Mọi đội 5 con lập được từ danh sách cún.
func _teams(owned: Array, from: int, picked: Array) -> Array:
	if picked.size() == 5:
		return [picked]
	var out: Array = []
	for i in range(from, owned.size()):
		out.append_array(_teams(owned, i + 1, picked + [owned[i]]))
	return out
