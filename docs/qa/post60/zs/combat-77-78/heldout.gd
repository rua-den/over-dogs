extends SceneTree
## Held-out initial team positions. RNG selects legal placements only; the combat engine is deterministic.
const SOURCE_SHA := "8461fcea56471bc5281a2cc1cd583c045d5b85d25de874efa6c7c48918125b88"
const ROOT_SEED := 24122026
const COUNT := 64
const LOCK := [[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,26,28],[15,17,19,20,24],[19,17,15,29,25]]

func _init() -> void:
	var path:=OS.get_environment("OD_ZS_QA_EARNED75")
	if path.is_empty() or FileAccess.get_sha256(path)!=SOURCE_SHA:
		printerr("Supply only an isolated copy of the pinned earned75 QA fixture.")
		quit(1);return
	var snap:Dictionary=StageCatalog._integers(JSON.parse_string(JSON.parse_string(FileAccess.get_file_as_string(path)).body))
	var p:=Player.new(snap.player,func() -> String:return snap.player.day)
	var forms:Array=[];var seed_id:=ROOT_SEED
	while forms.size()<COUNT:
		var cells:Array[int]=[];var r:=RandomNumberGenerator.new();r.seed=seed_id
		var pool:Array=range(15,30)
		for i in 5:cells.append(int(pool.pop_at(r.randi_range(0,pool.size()-1))))
		seed_id+=1
		if not cells in LOCK and not cells in forms:forms.append(cells)
	print("HELDOUT 64 distinct legal five-dog layouts, excludes 13 tuning layouts; first seed=",ROOT_SEED," consumed through=",seed_id-1)
	var total_checks:=0
	for n: int in [77,78]:
		var squad:=p.squad_for_stage(n);var s:=Progression.stage_for_battle(n);var pm:=Progression.foe_pm(n)
		var ab:=s.duplicate(true);ab.erase("split_actor");ab.erase("split_rule")
		var wins:=0;var losses:=0;var both:=0;var warn:=0;var release:=0;var phases:=0;var guarded:=0
		var hatches:=[0,0,0];var altered_outcome:=0;var altered_trace:=0;var alt_wins:=0;var hashes:Array[String]=[]
		for cells:Array[int] in forms:
			var b:=DogBattle.create(s,cells,squad,pm);b.run()
			var again:=DogBattle.create(s,cells,squad,pm);again.run()
			total_checks+=1
			if b.events!=again.events or b.result()!=again.result() or b.hold_ms!=again.hold_ms:
				printerr("Nondeterministic trace ",n," ",cells);quit(1);return
			var control:=DogBattle.create(ab,cells,squad,pm);control.run()
			if b.outcome!=control.outcome:altered_outcome+=1
			if b.events!=control.events:altered_trace+=1
			if control.outcome=="won":alt_wins+=1
			if b.outcome=="won":wins+=1
			else:losses+=1
			var embryo:=0;var mirror:=false;var ph:=false;var warned_at:=-1;var released_at:=-1;
			for e:Dictionary in b.events:
				if e.kind=="split_warn":warned_at=e.tick
				if e.kind=="split_release":released_at=e.tick
				for fx:Dictionary in e.effects:
					if fx.kind=="spawn":embryo+=1
					if fx.kind=="mirror_guarded":mirror=true
					if fx.kind=="split_phase":ph=true
			if warned_at>=0:warn+=1
			if released_at>=0:release+=1
			if mirror:guarded+=1
			if ph:phases+=1
			if ph and embryo>0 and b.outcome=="won":both+=1
			total_checks+=1
			if embryo>2 or (released_at>=0 and not (warned_at>=0 and released_at>warned_at)):
				printerr("Invalid hatch sequence ",n," ",cells);quit(1);return
			hatches[embryo]+=1
			hashes.append(JSON.stringify([cells,b.events,b.result(),b.hold_ms]).sha256_text())
		print("HELDOUT ",n," W/L=",wins,"/",losses," warnings=",warn," release=",release," hatch_0_1_2=",hatches," mirror=",guarded," phases=",phases," victory_with_phase_and_spawn=",both," split_disabled_control_altwins=",alt_wins," changed_trace=",altered_trace," flipped_outcome=",altered_outcome," digest=","|".join(hashes).sha256_text())
		if wins==0 or losses==0 or altered_trace==0:printerr("held-out sample degenerate");quit(1);return
	if FileAccess.get_sha256(path)!=SOURCE_SHA:quit(1);return
	print("PASS ",total_checks," checks, 384 native engine battles, no save mutation; no additional tuning.")
	quit()
