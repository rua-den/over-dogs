extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var outer = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var state = JSON.parse_string(outer.body)
	var base:Array[int]=[];base.assign(state.formation)
	var stage:=Progression.stage_for_battle(9)
	for level in range(2,8):
		var trial:=Player.new(state.player.duplicate(true),func()->String:return "2026-12-01")
		var legal:=true
		for dog:String in state.player.team:
			if not trial.level_up(dog,level).ok: legal=false;break
		if not legal:continue
		var sim:=DogBattle.create(stage,base,trial.squad_for_stage(9),Progression.foe_pm(9))
		var result:=sim.run()
		print("All ",trial.state.team," level ",level," remaining rice ",trial.state.rice," result ",result.outcome," ticks ",result.ticks)
		if result.outcome=="won":
			print("WIN ",result," trace ",JSON.stringify(sim.events).sha256_text());quit();return
	quit()
