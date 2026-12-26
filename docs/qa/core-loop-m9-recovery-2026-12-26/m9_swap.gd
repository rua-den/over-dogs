extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var path:=OS.get_cmdline_user_args()[0]
	var outer = JSON.parse_string(FileAccess.get_file_as_string(path))
	var state = JSON.parse_string(outer.body)
	var cells: Array[int] = []
	cells.assign(state.formation)
	var p:=Player.new(state.player.duplicate(true),func()->String:return "2026-12-01")
	for i in range(-1,5):
		var team: Array = p.state.team.duplicate()
		if i>=0: team[i]="bao"
		var trial:=Player.new(state.player.duplicate(true),func()->String:return "2026-12-01")
		var legal:=trial.set_team(team)
		if not legal.ok:
			print("illegal ", team, legal); continue
		var sim:=DogBattle.create(Progression.stage_for_battle(9),cells,trial.squad_for_stage(9),Progression.foe_pm(9))
		var res:=sim.run()
		print("M9 exact team ",team," cells ",cells," -> ",res.outcome," @",res.ticks, " result ",res)
	quit()
