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
	for first:Array[int] in options(base):
		for second:Array[int] in options(first):
			var key:=JSON.stringify(second)
			if seen.has(key) or second==base:continue
			seen[key]=true
			var sim:=DogBattle.create(stage,second,p.squad_for_stage(9),Progression.foe_pm(9))
			tries+=1
			var result:=sim.run()
			if result.outcome=="won":
				print("WIN two legal moves ",base," -> ",first," -> ",second," after ",tries," tests, ",result," trace ",JSON.stringify(sim.events).sha256_text())
				quit(0);return
	print("No winning two-move combinations after ",tries)
	quit()
