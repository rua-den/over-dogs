extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var outer=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var state=JSON.parse_string(outer.body)
	var stage:=Progression.stage_for_battle(9)
	for strategy in 3:
		var trial:=Player.new(state.player.duplicate(true),func()->String:return "2026-12-01")
		var paid=true
		# Use only costed, earned actions with exact available inventory.
		for dog:String in state.player.team:
			paid=trial.level_up(dog,4).ok and paid
		var sets:Array=[["vang","tin-collar"],["vang","field-vest"],["vang","guard-band"],["vang","leather-paws"],["milo","red-collar"],["milo","cloth-band"],["muc","reed-collar"],["muc","blue-band"]]
		for equip:Array in sets:
			paid=trial.equip(equip[0],GameData.item(equip[1]).slot,equip[1],1).ok and paid
		var meal=["chao","xuong","comnam"][strategy]
		paid=trial.choose_meal(meal).ok and paid
		var cells:Array[int]=[]; cells.assign([17,16,15,25,29] if strategy==0 else [17,16,18,25,29])
		if not paid:
			printerr("ILLEGAL");quit(2);return
		var sim:=DogBattle.create(stage,cells,trial.squad_for_stage(9),Progression.foe_pm(9))
		var result:=sim.run()
		print("STRATEGY ",strategy," levels4, sets ",sets," meal ",meal," cells ",cells," rice left ",trial.state.rice," stone ",trial.state.stone," result ",result)
		if result.outcome=="won":
			print("WIN exact trace ",JSON.stringify(sim.events).sha256_text());quit();return
	quit()
