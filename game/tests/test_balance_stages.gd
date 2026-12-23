extends SceneTree
## Giữ tính chất của màn 1 và màn 6 (tools/balance/early.gd dựng người chơi bình thường).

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
	if _failures == 0:
		print("PASS test_balance_stages")
	quit(1 if _failures else 0)
