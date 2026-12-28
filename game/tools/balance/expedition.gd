extends SceneTree
## Reproducible balance probe, not a source of rewards. Supply paths to actual saved
## campaign snapshots; read only. Each max build is a labeled synthetic boundary.
## godot --headless --path game --script res://tools/balance/expedition.gd -- /absolute/saved-state-dir ...
const WAVES: Array[int] = [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,35,40,50,75,100,200,1000000]


func _initialize() -> void:
	var paths := OS.get_cmdline_user_args()
	var sweep := false
	if not paths.is_empty() and paths[0]=="--plateau-sweep":
		sweep=true
		paths.remove_at(0)
	if paths.is_empty():
		printerr("provide actual save directories")
		quit(1)
		return
	for path: String in paths:
		var store := SaveStore.new(path)
		var saved := store.load_state()
		if saved.player.claimed != 90:
			printerr("expected real M90 snapshot at " + path)
			quit(1)
			return
		var source := saved.duplicate(true)
		if not sweep and not _probe(source,path,"earned"):
			quit(1)
			return
		for level: int in ([] if sweep else [35,45]):
			var mid := saved.duplicate(true)
			for member: Dictionary in mid.player.dogs.values():
				member.level = maxi(int(member.level), level)
			if not _probe(mid,path,"synthetic-L%d-level-only" % level):
				quit(1)
				return
		var maximal := saved.duplicate(true)
		for member: Dictionary in maximal.player.dogs.values():
			member.level = 60
			member.star = 5
			for worn: Dictionary in member.gear.values(): worn.tier = 3
		for slot: String in GameData.SLOTS: maximal.player.slots[slot] = 20
		if sweep:
			var waves: Array[int] = []
			for w: int in range(1,151): waves.append(w)
			waves.append_array([999,100000,999999,Expedition.MAX_WAVE])
			for tested_seed: int in [Expedition.SEED,1,999983,Expedition.MAX_SEED]:
				if not _probe(maximal,path,"synthetic-L60-star5-held-gear-tier3",tested_seed,waves):
					quit(1)
					return
		elif not _probe(maximal,path,"synthetic-L60-star5-held-gear-tier3"):
			quit(1)
			return
	quit()


func _probe(saved: Dictionary, path: String, kind: String, tested_seed: int = Expedition.SEED, waves: Array[int] = WAVES) -> bool:
	var player := Player.new(saved.player)
	var squad := player.tower_squad()
	var cells: Array[int] = []
	cells.assign(saved.formation.slice(0, squad.size()))
	var alternatives: Array = [cells, [17,16,18,25,29], [16,18,19,25,27], [17,18,15,24,26]]
	for wave: int in waves:
		var results := []
		var stage := Expedition.stage(tested_seed, wave)
		for alternative: Array in alternatives:
			var formation: Array[int] = []
			formation.assign(alternative.slice(0, squad.size()))
			var sim := DogBattle.create(stage, formation, squad, stage.foe_pm)
			if sim == null:
				printerr("invalid battle: " + DogBattle.check(stage, formation, squad, stage.foe_pm))
				return false
			sim.record_events = false
			var result := sim.run()
			results.append([result.outcome, result.ticks, result.units_left])
		print(JSON.stringify({"fixture":path.get_file(),"build":kind,"seed":tested_seed,"wave":wave,"biome":stage.biome,"foe_pm":stage.foe_pm,"foes":stage.foes.map(func(foe:Dictionary)->String:return foe.id),"result":results}))
	return true
