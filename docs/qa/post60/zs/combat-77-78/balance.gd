extends SceneTree
## Formation-only sample on the real earned75 party, never loaded from or written to a live save.
const EXPECTED := "8461fcea56471bc5281a2cc1cd583c045d5b85d25de874efa6c7c48918125b88"
const FORMS := [[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,26,28],[15,17,19,20,24],[19,17,15,29,25]]

func _init() -> void:
	var path := OS.get_environment("OD_ZS_QA_EARNED75")
	if path.is_empty() or FileAccess.get_sha256(path)!=EXPECTED:
		printerr("Provide only an isolated copy of the pinned earned75 QA fixture in OD_ZS_QA_EARNED75.")
		quit(1);return
	var envelope: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	var snapshot: Dictionary=StageCatalog._integers(JSON.parse_string(envelope.body))
	var p:=Player.new(snapshot.player,func() -> String:return snapshot.player.day)
	print("EARNED source=",EXPECTED," claimed=",p.state.claimed," team=",p.state.team," levels=",p.state.team.map(func(id):return p.state.dogs[id].level))
	for n: int in [77,78]:
		var stage:=GameData.stage(n)
		var original:int=stage.tune_pm
		var samples:Array = [445,480,515] if n==77 else [495,525,555]
		for tune: int in samples:
			stage.tune_pm=tune
			var wins:=0;var with_hatch:=0;var with_phase:=0;var with_guard:=0
			for form: Array in FORMS:
				var cells:Array[int]=[];cells.assign(form)
				var b:=DogBattle.create(Progression.stage_for_battle(n),cells,p.squad_for_stage(n),Progression.foe_pm(n))
				b.run()
				var spawns:Array=[];var warnings:Array=[];var releases:Array=[];var guard:=false;var phase:=false
				for event:Dictionary in b.events:
					if event.kind=="split_warn":warnings.append(event.tick)
					if event.kind=="split_release":releases.append(event.tick)
					for fx: Dictionary in event.effects:
						if fx.kind=="spawn":spawns.append(int(fx.to))
						if fx.kind=="split_phase":phase=true
						if fx.kind=="mirror_guarded":guard=true
				if b.outcome=="won":wins+=1
				if not spawns.is_empty():with_hatch+=1
				if phase:with_phase+=1
				if guard:with_guard+=1
				if tune==original:
					print("TRIAL ",JSON.stringify({"stage":n,"formation":cells,"tune_pm":tune,"outcome":b.outcome,"reason":b.reason,"ticks":b.tick,"hold_ms":b.hold_ms,"guarded":guard,"phase":phase,"warn":warnings,"release":releases,"hatched_cells":spawns}))
			print("TUNE stage=",n," pm=",tune," wins=",wins,"/13; hatches=",with_hatch,"; phase2=",with_phase,"; guard=",with_guard)
		stage.tune_pm=original
	if FileAccess.get_sha256(path)!=EXPECTED:quit(1);return
	print("PASS earned-party sampled; file unchanged; no UI progression or human claim.")
	quit()
