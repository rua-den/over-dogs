extends SceneTree
const P=preload("res://tools/balance/pacing.gd")
func _initialize():
	var p=Player.new(Player.default_state(),func():return "2026-12-24")
	p.claim_daily()
	for n in range(1,61):
		P.spend(p,{})
		var s=Progression.stage_for_battle(n)
		var party=p.squad_for_stage(n)
		for layout in [[16,18,17,26,28],[17,16,18,22,27],[15,19,17,25,29]]:
			var cells:Array[int]=[]; cells.assign(layout)
			cells=cells.slice(0,party.size())
			var battle=DogBattle.create(s,cells,party,Progression.foe_pm(n))
			var result=battle.run()
			print("GOLD ",n," ",layout," ",JSON.stringify([s,result,battle.events]).sha256_text())
		p.claim_stage(n)
	print("OLD STATE ",JSON.stringify(p.state).sha256_text())
	quit()
