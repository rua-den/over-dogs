extends SceneTree
func _initialize()->void:
	call_deferred("run")
func options(c:Array[int])->Array:
	var out:Array=[]
	for i in c.size():
		for pos in range(15,30):
			var j:=c.find(pos)
			if j==i or (j>=0 and j<i):continue
			var next:Array[int]=[]
			next.assign(c)
			if j>=0: next[j]=c[i]
			next[i]=pos
			out.append(next)
	return out
func run()->void:
	var outer=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var state=JSON.parse_string(outer.body)
	var base:Array[int]=[];base.assign(state.formation)
	var p:=Player.new(state.player.duplicate(true),func()->String:return "2026-12-01")
	var tries:=0
	var seen:Dictionary={}
	var stage:=Progression.stage_for_battle(9)
	for dog:String in ["vang","milo","muc","bap","lap"]:
		var upgraded:=Player.new(state.player.duplicate(true),func()->String:return "2026-12-01")
		var max_level:=upgraded.max_affordable_level(dog)
		if max_level<=1:continue
		var paid:=upgraded.level_up(dog,max_level)
		if not paid.ok:continue
		for next:Array[int] in options(base):
			var sim:=DogBattle.create(stage,next,upgraded.squad_for_stage(9),Progression.foe_pm(9))
			sim.record_events=false
			tries+=1
			if sim.run().outcome!="won":continue
			for level in range(2,max_level+1):
				var trial:=Player.new(state.player.duplicate(true),func()->String:return "2026-12-01")
				if not trial.level_up(dog,level).ok:continue
				var exact:=DogBattle.create(stage,next,trial.squad_for_stage(9),Progression.foe_pm(9))
				var result:=exact.run()
				if result.outcome=="won":
					print("WIN after ",tries," tests ",dog," -> level",level," cost ",state.player.rice-trial.state.rice," remaining ",trial.state.rice," formation ",base," -> ",next," result ",result," trace ",JSON.stringify(exact.events).sha256_text())
					quit(0)
					return
	print("No win in ",tries," one legal max level + one move attempts")
	quit()
