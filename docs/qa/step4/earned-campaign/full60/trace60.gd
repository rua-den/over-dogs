extends SceneTree
const Early := preload("res://tools/balance/early.gd")
func _init() -> void:
	for n in range(1, 61):
		var squad := Early.arrival(n).squad_for_stage(n)
		var cells: Array[int] = Early.DEFAULT.slice(0,squad.size())
		var battle := DogBattle.create(Progression.stage_for_battle(n),cells,squad,Progression.foe_pm(n))
		var result := battle.run()
		print("TRACE ",n," ",JSON.stringify([battle.events,result],"",true).sha256_text())
	quit()
