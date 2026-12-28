extends SceneTree
## Exhaustive structural envelope + deterministic production snapshots, followed by
## actual DogBattle simulation. Wealth/upgrade fixture here is synthetic; separate
## balance tool tests historical earned M90 SaveStore fixtures.
const SEEDS: Array[int] = [Expedition.SEED, 1, 999983, Expedition.MAX_SEED]
const PLATEAU: Array[int] = [40, 50, 101, 999, 100000, 999999, Expedition.MAX_WAVE]
const EARLY_BIOMES := {"village":3,"marsh":12,"waystation":79}
const V1_STAGE_SHA := "937b149bc7e0e203cd4d5ce77a07667ea84fcb11cd5aed3ec01c4c5ccc77b657"
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 30: printerr("FAIL: " + label)


func _run() -> void:
	_expect(Expedition.RULE_VERSION == 1 and Expedition.SEED == 20261228 and Expedition.MAX_WAVE == 1000000, "locked v1 constants")
	for bad: int in [-1,0,Expedition.MAX_SEED+1,9223372036854775807]:
		_expect(Expedition.stage(bad,1).is_empty(), "illegal seed")
	for bad: int in [-1,0,Expedition.MAX_WAVE+1,9223372036854775807]:
		_expect(Expedition.stage(Expedition.SEED,bad).is_empty() and Expedition.reward(bad).is_empty(), "illegal wave")
	var data_before := JSON.stringify(GameData.data())
	var old_modes := [Progression.stage_for_battle(1),Progression.stage_for_battle(90),Progression.stage_for_battle(91),
		Challenges.tower_stage(90,30,30), Challenges.weekly_stage(90,4000)]
	var squad: Array[Dictionary] = []
	var ids: Array = ["vang","muc","milo","bap","lap"]
	var formation: Array[int] = [17,16,18,25,29]
	for id: String in ids:
		squad.append(Progression.build_unit(id,{"level":60,"star":5,"gear":{}},{},ids))
	var unique_biomes := {}
	var unique_layouts := {}
	var distinct_signatures := {}
	var snapshots: Array = []
	var waves: Array[int] = []
	for i: int in range(1,1001): waves.append(i)
	waves.append_array([999999, Expedition.MAX_WAVE])
	var checked_stages := 0
	for run_seed: int in SEEDS:
		for wave: int in waves:
			var stage := Expedition.stage(run_seed,wave)
			_expect(not stage.is_empty(), "stage %d:%d" % [run_seed,wave])
			if stage.is_empty(): continue
			checked_stages += 1
			_expect(stage == Expedition.stage(run_seed,wave), "stable rerun")
			_expect(stage.id == "expedition:1:%d:%d" % [run_seed,wave] and stage.mode=="expedition" and stage.wave==wave and stage.seed==run_seed and stage.rules_version==1, "exact namespace")
			_expect(stage.goal=="eliminate" and stage.max_ticks==DogBattle.MAX_TICKS and stage.arena_stage==EARLY_BIOMES.get(stage.biome,-1), "approved elimination arena")
			_expect(not stage.has("blocked_cells") and not stage.has("gate_routes") and not stage.has("split_rule") and not stage.has("summon") and not stage.has("first_clear_epilogue"), "no authored terrain/mechanics/ending")
			unique_biomes[stage.biome] = true
			unique_layouts[stage.layout] = true
			var campaign := GameData.stage(stage.arena_stage)
			var art: String = GameData.data().campaign.chapters[int(campaign.chapter)-1].map_art
			_expect(campaign.goal=="eliminate" and ResourceLoader.exists(art), "approved arena source/real asset")
			var boss := wave%5==0
			var expected_count := 3 if wave==1 else (4 if wave<6 else (5 if wave<12 else 6))
			_expect(stage.foes.size()==expected_count and stage.boss==boss, "bounded headcount/boss marker")
			_expect(stage.foe_pm>=1600 and stage.foe_pm<=16000, "bounded scaled pressure")
			var seen := {}
			var species := {}
			var boss_count := 0
			for foe: Dictionary in stage.foes:
				_expect(foe.cell>=0 and foe.cell<15 and not seen.has(foe.cell), "safe unique opponent cell")
				seen[foe.cell] = true
				species[foe.id] = int(species.get(foe.id,0))+1
				var clone := foe.duplicate(true)
				clone.erase("cell")
				_expect(clone==GameData.foe(foe.id), "unaltered approved foe")
				if foe.pattern=="boss": boss_count += 1
			_expect(boss_count==int(boss), "exact singleton existing boss every5")
			_expect(species.values().all(func(count:int)->bool:return count<=2), "normal species max twice")
			_expect(DogBattle.check(stage,formation,squad,stage.foe_pm).is_empty(), "validated actual engine input")
			_expect(Expedition.reward(wave)=={"rice":450+mini(wave,25)*20+(250 if boss else 0),"stone":3+(2 if boss else 0)}, "exact capped reward quote")
			if wave<=100: distinct_signatures[[stage.biome,stage.layout,stage.foes.map(func(foe:Dictionary)->String:return foe.id)]] = true
			if run_seed==Expedition.SEED and wave in [1,2,3,5,9,12,20,25,35,40,50,99,999,1000,999999,Expedition.MAX_WAVE]:
				snapshots.append(stage.duplicate(true))
	_expect(checked_stages==4008 and unique_biomes.size()==3 and unique_layouts.size()==3 and distinct_signatures.size()>=120, "sufficient real procedural variety")
	for wave: int in [1,2,5,19,71,999999]:
		var a := Expedition.stage(1,wave)
		var b := Expedition.stage(Expedition.SEED,wave)
		_expect(a.layout!=b.layout or a.biome!=b.biome or a.foes!=b.foes, "seed changes actual encounter, not just ID")
	# A caller may edit returned stage/foes without changing either catalogue or future retry.
	var detached := Expedition.stage(Expedition.SEED,5)
	var expected := detached.duplicate(true)
	detached.foes[0].hp = -1
	detached.foes[0].cell = -1
	detached.foes.clear()
	detached.foe_pm = -1
	_expect(Expedition.stage(Expedition.SEED,5)==expected, "detached fresh stage")
	seed(12345)
	var expected_rng := [randi(), randi()]
	seed(12345)
	var first := randi()
	Expedition.stage(Expedition.SEED,99)
	_expect(expected_rng==[first,randi()], "does not consume global random stream")
	_expect(JSON.stringify(GameData.data())==data_before and old_modes==[Progression.stage_for_battle(1),Progression.stage_for_battle(90),Progression.stage_for_battle(91),Challenges.tower_stage(90,30,30),Challenges.weekly_stage(90,4000)], "authored tables and modes untouched")
	var trace_cases := 0
	var outcomes := {"won":0,"lost":0}
	var ticks := 0
	for run_seed: int in SEEDS:
		for wave: int in [1,2,3,5,10,17,20,40,50,999999,Expedition.MAX_WAVE]:
			var stage := Expedition.stage(run_seed,wave)
			var live := DogBattle.create(stage,formation,squad,stage.foe_pm)
			var silent := DogBattle.create(stage,formation,squad,stage.foe_pm)
			_expect(live!=null and silent!=null, "actual DogBattle instance")
			if live==null or silent==null: continue
			silent.record_events = false
			var result := live.run()
			_expect(result==silent.run() and not live.events.is_empty() and silent.events.is_empty() and result.ticks<=DogBattle.MAX_TICKS and result.ticks>0, "actual deterministic bounded fight")
			_expect(result.outcome in ["won","lost"], "normal battle terminal receipt")
			if result.outcome in outcomes: outcomes[result.outcome]+=1
			ticks += int(result.ticks)
			trace_cases += 1
	var stage_sha := JSON.stringify(snapshots).sha256_text()
	print("EXPEDITION_V1_STAGE_SHA %s" % stage_sha)
	_expect(stage_sha==V1_STAGE_SHA, "fixed v1 deterministic signature")
	print("%s EXPEDITION_GENERATOR checks=%d failures=%d stages=%d compositionVariety=%d fight_pairs=%d ticks_per_one_set=%d win=%d loss=%d" % ["PASS" if failures==0 else "FAIL",checks,failures,checked_stages,distinct_signatures.size(),trace_cases,ticks,outcomes.won,outcomes.lost])
	quit(1 if failures else 0)
