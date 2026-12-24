extends SceneTree
## Campaign 61 first: earned currency/gear fixture, deterministic board/view at all speeds.
const Pacing := preload("res://tools/balance/pacing.gd")
const Screen := preload("res://ui/battle_screen.gd")
const TITLE := "Bến phà"
var good := 0
var bad := 0

func _initialize() -> void:
	call_deferred("_run")

func ck(ok: bool, why: String) -> void:
	if ok: good += 1
	else:
		bad += 1
		printerr("FAIL river/current: ",why)

func fixture() -> Player:
	var p := Player.new(Player.default_state(), func() -> String: return "2026-12-24")
	p.claim_daily()
	for n: int in range(1,61):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"prior canonical rewards %d" % n)
	p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p

func _run() -> void:
	var p := fixture()
	var stage := Progression.stage_for_battle(61)
	var squad := p.squad_for_stage(61)
	ck(GameData.validate().is_empty(), "schema %s" % [GameData.validate()])
	ck(stage.get("name") == TITLE and stage.get("current_cells", []).size() > 0,"authored 61")
	if stage.is_empty(): quit(1); return
	var layouts: Array[Array] = [[16,18,17,26,28], [17,16,18,22,27], [15,19,17,25,29]]
	var wins := 0
	var current_hits := 0
	for layout: Array in layouts:
		var form: Array[int] = []
		form.assign(layout)
		var ref := DogBattle.create(stage,form,squad,Progression.foe_pm(61))
		var result := ref.run()
		var pushes := 0
		for e: Dictionary in ref.events:
			for fx: Dictionary in e.effects:
				if fx.get("source") == "current":
					pushes += 1
					ck(fx.kind == "push" and fx.to == int(fx.from) - DogBattle.COLS and fx.to >= 0 and fx.from in stage.current_cells,"push exactly one legal cell upstream")
		wins += int(result.outcome == "won")
		current_hits += pushes
		print("FERRY formation=",layout," result=",result.outcome," tick=",ref.tick," river_pushes=",pushes)
	ck(wins > 0 and current_hits > 0, "earned resources support at least one win and a real push")
	var unmarked := stage.duplicate(true)
	unmarked.erase("current_cells")
	var formation: Array[int] = [16,18,17,26,28]
	var dry := DogBattle.create(unmarked,formation,squad,Progression.foe_pm(61))
	dry.run()
	var wet := DogBattle.create(stage,formation,squad,Progression.foe_pm(61))
	wet.run()
	ck(wet.events != dry.events, "current changes a real battle, not just colors")
	var bad_stage := stage.duplicate(true)
	for v: Variant in [[0],[30],[12,12], "12"]:
		bad_stage.current_cells=v
		ck(DogBattle.check(bad_stage,formation,squad,Progression.foe_pm(61)) != "", "unsafe marked cell rejected")
	var reward: Dictionary = p.claim_stage(61)
	ck(reward.ok and reward.reward.rice == 1320 and reward.reward.stone == 10 and reward.reward.item == "" and reward.reward.tier == 0,"first clear no fabricated tier4")
	ck(not p.claim_stage(61).ok, "no duplicate first clear")
	print("%s floodplain/current %d/%d" % ["PASS" if bad == 0 else "FAIL",good,good+bad])
	quit(0 if bad == 0 else 1)
