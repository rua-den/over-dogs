extends SceneTree
## Current stationary *basic* targets only, not a promise that a timed special will attack.
var checks := 0
var failures := 0

func ck(condition: bool, reason: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", reason)

func dog(id: String, range_: int, health: int = 100) -> Dictionary:
	return {"id": id, "name": id, "art": id, "role": "do", "hp": health, "power_m":1000,
		"speed":100, "range":range_, "armor_pm":1000, "skill":{}, "skill_pm":1000, "set4":"", "start_gauge":0}

func foe(id: String, at: int, health: int = 100, pattern: String = "near", range_: int = 3) -> Dictionary:
	return {"id":id,"name":id,"art":id,"tag":"","hp":health,"power":1,"speed":100,
		"range":range_,"pattern":pattern,"cell":at}

func make(formation: Array[int], squad: Array[Dictionary], foes: Array[Dictionary], more: Dictionary={}) -> DogBattle:
	var stage: Dictionary = {"id":"preview","goal":"eliminate","foes":foes}
	stage.merge(more, true)
	return DogBattle.create(stage, formation, squad, 1000)

func preview_is(sim: DogBattle, id: int, target: int, eligible: Array[int], why: String) -> void:
	var before := [sim.tick,sim.events.duplicate(true),sim.result().duplicate(true)]
	var found := sim.setup_basic_preview(id)
	ck(found.target == target and found.eligible == eligible, why + " exact eligible + target")
	ck([sim.tick,sim.events,sim.result()] == before, why + " read-only")

func _initialize() -> void:
	# All these enemy tiles are within the ordinary reach from cell 17 except cell 0.
	var basic := make([17], [dog("dog",3)], [foe("a",12),foe("b",11,80),foe("c",7,50),foe("far",0,1)])
	preview_is(basic,0,1,[1,2,3],"nearest beats lowest health")
	preview_is(basic,1,0,[0],"opposing foe inspects ally")
	preview_is(basic,4,-1,[],"out of range")
	var dark := make([17],[dog("dog",3)], [foe("a",12),foe("b",11),foe("c",6)], {"range_penalty":1})
	preview_is(dark,0,1,[1,2],"effective range penalty")
	var hidden := make([17],[dog("dog",3)], [foe("a",12),foe("hidden",11),foe("c",7)], {"conceal_cells":[11]})
	preview_is(hidden,0,1,[1,3],"concealed non-adjacent target excluded")
	# Equal nearest and equal HP preserve original order. Fallen units may have invalid cell.
	var tie := make([17],[dog("dog",3)],[foe("a",11),foe("b",13)])
	preview_is(tie,0,1,[1,2],"stable tie")
	tie.units[1].hp=0
	tie.units[1].cell=-1
	preview_is(tie,0,2,[2],"no fallen target")
	preview_is(tie,1,-1,[],"fallen actor")
	# A far-pattern foe selects farther by design; weak selects lower current HP.
	for pattern: String in ["weak","far","near"]:
		var patterned := make([17,21,22],[dog("close",3),dog("weak",3,20),dog("far",3)],
			[foe("actor",12,100,pattern,3)])
		preview_is(patterned,3,1 if pattern=="weak" else (1 if pattern=="far" else 0),[0,1,2],pattern)
	preview_is(basic,-1,-1,[],"invalid negative id")
	preview_is(basic,500,-1,[],"invalid high id")
	basic.step()
	preview_is(basic,0,-1,[],"past setup tick")
	print("PASS " if failures==0 else "FAIL ", checks-failures,"/",checks," setup preview checks")
	quit(1 if failures>0 else 0)
