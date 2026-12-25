extends SceneTree
## Native authored hold goal; separate deterministic core and real BattleScreen checks.
## Uses an isolated in-memory budget fixture, not a human playtest or an earned campaign route.
const Screen := preload("res://ui/battle_screen.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const LAYOUTS := [[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,18,22,27],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29],[15,17,19,26,28],[15,17,19,20,24],[19,17,15,29,25]]
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _run() -> void:
	var prev_volume := Sfx.volume
	Sfx.volume = 0.0
	var player := Player.new(Player.default_state(),func() -> String:return "2026-12-24")
	player.claim_daily()
	for n in range(1,77):
		if n <= 60:
			Pacing.spend(player,{})
		ck(player.claim_stage(n).ok, "prior fixture receipt %d" % n)
		if n == 60:
			player.see("epilogue:vet-sang-sau-gieng-co")
	var stage := Progression.stage_for_battle(77)
	ck(stage.goal == "hold" and not GameData.stage(77).boss and stage.split_rule.candidate_cells == [6,8,11] and stage.split_rule.max_count == 2 and stage.split_rule.warn_actor_turn == 2, "authored hold parameters")
	var squad := player.squad_for_stage(77)
	var pm := Progression.foe_pm(77)
	var wins := 0
	var losses := 0
	var hatched_twice := false
	var won_form: Array[int] = []
	var won_battle: DogBattle
	var signature := ""
	for layout: Array in LAYOUTS:
		var form: Array[int] = []; form.assign(layout)
		var b := DogBattle.create(stage,form,squad,pm)
		if b == null: ck(false,"valid authored battle"); continue
		var actor := squad.size()
		var warned := false
		var released := false
		var prior_acts := 0
		var prior_events := 0
		# Independently reconstruct occupied cells at the event boundary, including moves earlier in the same tick.
		var positions := {}
		for u: DogUnit in b.units: positions[u.id] = u.cell
		while b.outcome.is_empty():
			var old_clock := b.hold_ms.duplicate()
			b.step()
			var held := [0,0]
			for stake: Dictionary in b.stakes:
				if not stake.contested:
					if stake.owner == "ally": held[0] += 1
					if stake.owner == "foe": held[1] += 1
			for side in 2:
				ck(b.hold_ms[side] == mini(20000,int(old_clock[side])+(300 if int(held[side])>=2 else 0)), "hold clock follows two uncontested posts")
			for i in range(prior_events,b.events.size()):
				var e: Dictionary = b.events[i]
				if int(e.actor) == actor:
					prior_acts += 1
					if e.kind == "split_warn":
						ck(prior_acts == 2 and not warned, "one second-turn warning"); warned=true
					if e.kind == "split_release":
						ck(prior_acts == 3 and warned and not released, "release on following actor turn"); released=true
						var expected: Array[int] = []
						for cell: int in [6,8,11]:
							if not positions.values().has(cell) and expected.size()<2: expected.append(cell)
						var born: Array[int] = []
						for fx: Dictionary in e.effects:
							if fx.kind == "spawn":
								born.append(int(fx.to))
								ck(b.units[int(fx.unit)].roster_id == "bao-tu-con" and not b.units[int(fx.unit)].split_caster, "actual nonrecursive offspring")
						ck(born == expected, "exact vacant ordered cells; cap two")
						hatched_twice = hatched_twice or born.size() == 2
				for fx: Dictionary in e.effects:
					if fx.kind == "faint": positions.erase(int(fx.unit))
					elif fx.kind in ["move","push","spawn"]: positions[int(fx.unit)] = int(fx.to)
			prior_events = b.events.size()
		if b.outcome == "won":
			wins += 1
			if won_form.is_empty() and b.reason == "hold-target":
				won_form=form; won_battle=b; signature=JSON.stringify([b.events,b.result(),b.hold_ms]).sha256_text()
		else: losses += 1
	ck(wins > 0 and losses > 0 and hatched_twice and not won_form.is_empty(), "same budget permits win and loss; at least one two-bud release")
	print("STARDUST77 sample=",wins,"/",LAYOUTS.size()," wins; loss=",losses)
	if won_battle != null:
		var host:=Control.new();root.add_child(host);host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for speed: int in [1,2,4]:
			var page:=Screen.new();host.add_child(page);page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			page.build(stage,won_form,squad,pm,speed,host)
			for i in 4:await process_frame
			page.finish_loading()
			for i in 3:await process_frame
			page.set_process(false);page.start_button.pressed.emit();page.skip_intro();page.set_speed(speed)
			for i in 8400:
				if page.mode == Screen.Mode.RESULT: break
				page._process(.125)
			ck(page.mode == Screen.Mode.RESULT and page.board.mismatch().is_empty() and page.sim.events == won_battle.events and page.sim.result() == won_battle.result() and page.sim.hold_ms == won_battle.hold_ms, "native screen x%d: full event sequence, result and hold clock" % speed)
			print("STARDUST77_UI speed=",speed," ticks=",page.sim.tick," hold=",page.sim.hold_ms," trace=",signature)
			host.remove_child(page);page.free();await process_frame
		host.free()
	Sfx.volume = prev_volume
	print("%s ZS77 hold %d/%d" % ["PASS" if failures == 0 else "FAIL",checks-failures,checks])
	quit(0 if failures == 0 else 1)
