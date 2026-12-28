extends SceneTree
## Stage 78's two phases. Isolated controls cover thresholds; live BattleScreen calls cover native presentation replay.
const Screen := preload("res://ui/battle_screen.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const FORMS := [[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,26,28],[15,17,19,20,24],[19,17,15,29,25]]
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func acts(b: DogBattle, u: DogUnit) -> Dictionary:
	for actor: DogUnit in b.units:
		actor.gauge = 1000 if actor == u else 0
	b.step()
	return b.events.back()

func effects(e: Dictionary, kind: String) -> Array:
	return e.effects.filter(func(fx: Dictionary) -> bool:return fx.kind == kind)

func controlled(stage: Dictionary) -> DogBattle:
	var s := stage.duplicate(true)
	# Make the boundary exact (800 max HP), keep the dog within range, and isolate every actor's turn.
	s.foes[0].hp = 800; s.foes[0].range = 6; s.foes[0].power = 25
	for f: Dictionary in s.foes: f.speed = 1
	var squad: Array[Dictionary] = [{"id":"qa","hp":10000,"power_m":100000,"speed":1,"range":6,"armor_pm":1000,"skill":{},"skill_pm":1000,"set4":"","start_gauge":0}]
	return DogBattle.create(s,[15],squad,1000)

func verify_boundaries(stage: Dictionary) -> void:
	var b := controlled(stage)
	var boss := b.units[1]
	var dog := b.units[0]
	boss.hp = 401
	ck(acts(b,boss).kind == "mirror_warn" and boss.split_phase == 1 and boss.mirror_side == -1 and boss.mirror_pending == 1, "1 HP over threshold, genuine mirror pending")
	b._hit(dog,boss,1000,false)
	ck(boss.hp == 336 and boss.split_phase == 1 and not boss.split_armed and boss.mirror_pending == 1, "protected side takes exactly 65%; crossing half between turns does not change phase")
	acts(b,b.units[2])
	ck(boss.split_phase == 1 and not boss.split_armed, "unrelated actor turn cannot trigger phase")
	var warn := acts(b,boss)
	ck(warn.kind == "split_warn" and effects(warn,"split_phase").size()==1 and effects(warn,"split_armed").size()==1 and effects(warn,"spawn").is_empty() and effects(warn,"damage").is_empty(), "single phase and warning; no free hit or hatch")
	ck(boss.split_phase==2 and boss.split_armed and boss.mirror_side==0 and boss.mirror_pending==0 and effects(warn,"mirror_pending").size()==1 and effects(warn,"mirror_side").size()==1,"active and pending mirror both clear")
	var hp_before := boss.hp
	b._hit(dog,boss,1000,false)
	ck(hp_before-boss.hp==100,"same attacker/column gets full damage after armor opens")
	var release := acts(b,boss)
	var births := effects(release,"spawn")
	ck(release.kind=="split_release" and effects(release,"damage").is_empty() and births.size()==2 and int(births[0].to)==6 and int(births[1].to)==8 and boss.split_used and not boss.split_armed,"next boss turn releases first two valid nests, never an additional attack")
	for i in 6:
		var plain := acts(b,boss)
		var hits := effects(plain,"damage")
		ck(plain.kind=="attack" and hits.size()==1 and int(hits[0].amount)==25 and boss.mirror_side==0 and boss.mirror_pending==0 and boss.split_phase==2,"after release every turn stays a single unboosted normal hit")
	var exact := controlled(stage)
	var at := exact.units[1]; at.hp = 400
	ck(acts(exact,at).kind=="split_warn" and at.split_phase==2,"exactly half triggers without waiting for another hit")
	var blocked := stage.duplicate(true); blocked.blocked_cells = [6,8,11]
	var wall := controlled(blocked); var parent := wall.units[1]; parent.hp = 400
	acts(wall,parent)
	var empty := acts(wall,parent)
	ck(empty.kind=="split_release" and effects(empty,"spawn").is_empty() and parent.split_used and acts(wall,parent).kind=="attack","all nests blocked: zero hatch still consumes attempt")
	var dead := controlled(stage); var fallen := dead.units[1]; fallen.hp = 1
	acts(dead,fallen)
	dead._hit(dead.units[0],fallen,1000,false)
	var count := dead.events.size(); var units := dead.units.size()
	for actor: DogUnit in dead.units: actor.gauge=1000 if actor==fallen else 0
	dead.step()
	ck(fallen.hp==0 and dead.outcome.is_empty() and dead.events.size()==count and dead.units.size()==units,"pending dead boss cannot hatch while minions live")

func _run() -> void:
	var previous := Sfx.volume; Sfx.volume=0.0
	var s := Progression.stage_for_battle(78)
	ck(GameData.validate().is_empty() and GameData.stage_count()==91 and GameData.stage(79).chapter==13 and GameData.stage(82).chapter==13 and GameData.stage(83).chapter==14 and GameData.stage(91).has("gate_routes"),"validated finite native stage catalog")
	ck(s.goal=="eliminate" and GameData.stage(78).boss and s.mirror_actor=="mau-sao-tinh" and s.split_actor==s.mirror_actor and s.split_rule.trigger_hp_pm==500 and s.split_rule.candidate_cells==[6,8,11],"authored boss contract")
	verify_boundaries(s)
	var player := Player.new(Player.default_state(),func() -> String:return "2026-12-24")
	player.claim_daily()
	for n in range(1,78):
		if n<=60:Pacing.spend(player,{})
		ck(player.claim_stage(n).ok,"synthetic constrained budget receipt %d" % n)
		if n==60:player.see("epilogue:vet-sang-sau-gieng-co")
	var squad := player.squad_for_stage(78); var pm := Progression.foe_pm(78)
	var wins := 0; var losses := 0
	var selected: Array[int] = []; var reference: DogBattle
	for layout: Array in FORMS:
		var form: Array[int] = [];form.assign(layout)
		var b := DogBattle.create(s,form,squad,pm); b.run()
		var own_turns := 0; var warn_at := -1; var releases := 0; var spawned := 0; var ordinary_after := 0; var guarded := 0
		var actor_id := squad.size()
		var health := b.units[actor_id].max_hp
		for e: Dictionary in b.events:
			if int(e.actor)==actor_id:
				own_turns += 1
				if warn_at>=0 and releases==0:
					ck(e.kind=="split_release" and own_turns==warn_at+1,"next actual primary action consumes split")
				if e.kind=="split_warn":
					ck(warn_at==-1 and health>0 and health*2<=b.units[actor_id].max_hp and effects(e,"split_phase").size()==1 and effects(e,"spawn").is_empty(),"one threshold-bound living warn")
					warn_at=own_turns
				elif e.kind=="split_release":
					releases+=1;spawned=effects(e,"spawn").size()
					ck(warn_at>0 and releases==1 and spawned<=2 and effects(e,"damage").is_empty(),"single actual release no free hit")
				elif releases>0:
					ck(e.kind in ["attack","move","wait"],"no sweep or second charge after split")
					ordinary_after += 1 if e.kind=="attack" else 0
			for fx: Dictionary in e.effects:
				if int(fx.unit)==actor_id:
					if fx.kind=="damage":health=int(fx.to)
					if fx.kind=="mirror_guarded":
						guarded+=1
						ck(warn_at<0,"no stale guarded damage after phase 2")
		if b.outcome=="won":
			wins+=1
			if reference==null and releases==1 and spawned>0 and guarded>0 and ordinary_after>0:
				reference=b;selected=form
		else: losses+=1
		var end_tick := b.tick; var end_events := b.events.size(); var end_units := b.units.size()
		for i in 4:b.step()
		ck([b.tick,b.events.size(),b.units.size()]==[end_tick,end_events,end_units],"no terminal ghost spawn or extra turns")
	ck(wins>0 and losses>0 and reference!=null,"same budget wins and loses, at least one legal playable two-phase victory")
	print("MOTHERNEST78 sample=",wins,"/",FORMS.size()," wins; loss=",losses)
	if reference!=null:
		var host:=Control.new();root.add_child(host);host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for speed: int in [1,2,4]:
			var page:=Screen.new();host.add_child(page);page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			page.build(s,selected,squad,pm,speed,host)
			for i in 4:await process_frame
			page.finish_loading()
			for i in 3:await process_frame
			page.set_process(false);page.start_button.pressed.emit();page.skip_intro();page.set_speed(speed)
			for i in 8400:
				if page.mode==Screen.Mode.RESULT:break
				page._process(.125)
			ck(page.mode==Screen.Mode.RESULT and page.board.mismatch().is_empty() and page.sim.events==reference.events and page.sim.result()==reference.result(),"native screen x%d matches complete sim event stream and result" % speed)
			print("MOTHERNEST78_UI speed=",speed," ticks=",page.sim.tick," trace=",JSON.stringify([page.sim.events,page.sim.result()]).sha256_text())
			host.remove_child(page);page.free();await process_frame
		host.free()
	Sfx.volume=previous
	print("%s ZS78 two-phase finale %d/%d" % ["PASS" if failures==0 else "FAIL",checks-failures,checks])
	quit(0 if failures==0 else 1)
