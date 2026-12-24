extends SceneTree
## Isolated rules tests with controlled gauges/placements; no save/economy or wall-time assumptions.
var count := 0
var errors := 0

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok: errors += 1; printerr("FAIL floodplain/rules: ",label)

func dog(id: String) -> Dictionary:
	return {"id":id, "hp":300, "power_m":10000, "speed":1, "range":6, "armor_pm":1000,
		"skill":{}, "skill_pm":1000, "set4":"", "start_gauge":0}

func foe(id: String, p: int) -> Dictionary:
	return {"id":id, "cell":p, "hp":300,"power":10,"speed":1,"range":6,"pattern":"near"}

func turn(b: DogBattle, i: int) -> Dictionary:
	for u in b.units: u.gauge=1000 if u.id==i else 0
	b.step()
	return b.events.back()

func _initialize() -> void:
	var dogs: Array[Dictionary] = [dog("a"),dog("b"),dog("c")]
	var pos: Array[int] = [15,20,18]
	var stage := {"id":"geometry","goal":"eliminate","foes":[foe("eel",7)],"net_charge_actor":"eel"}
	var b := DogBattle.create(stage,pos,dogs,1000)
	var warn := turn(b,3)
	check(warn.kind=="net_warn" and b.units[3].net_column==0, "mark most populated column")
	check(warn.effects.size()==1 and warn.effects[0].kind=="net_column","warning does no damage")
	# Deliberately move both test tokens using the real occupancy updater between two boss turns.
	b._move(b.units[0],16,"move")
	b._move(b.units[1],21,"move")
	var surge:=turn(b,3)
	check(surge.kind=="net_surge" and not surge.effects.any(func(f: Dictionary)->bool: return f.kind=="damage"),"emptied marked column misses with no retarget")
	check(b.units[3].net_column==-1 and b.units[3].cell%5==0,"surge resolves on original column")
	var b2:=DogBattle.create(stage,pos,dogs,1000)
	turn(b2,3)
	var hit:=turn(b2,3)
	var victims: Array[int]=[]
	for e: Dictionary in hit.effects:
		if e.kind=="damage": victims.append(e.unit)
	check(victims==[0,1] and b2.units[2].hp==300,"hits every living dog on exact locked column only")
	var duplicate:=stage.duplicate(true)
	duplicate.foes.append(foe("eel",9))
	check(DogBattle.check(duplicate,pos,dogs,1000)!="","two casters with same key rejected")
	duplicate.net_charge_actor="absent"
	check(DogBattle.check(duplicate,pos,dogs,1000)!="","missing caster rejected")
	var terrain := {"id":"current","goal":"eliminate","foes":[foe("bo-beo",10),foe("other",14)],"current_cells":[10,14,15,20]}
	var c:=DogBattle.create(terrain,pos,dogs,1000)
	var a:=turn(c,0)
	check(c.units[0].cell==15 and not a.effects.any(func(f:Dictionary)->bool: return f.get("source")=="current"),"occupied destination does not displace a unit")
	turn(c,3)
	check(c.units[3].cell==10, "duckweed beetle grips a stake even with free space upstream")
	var drift:=turn(c,4)
	check(c.units[4].cell==9 and drift.effects.back().get("source")=="current","ordinary foe is carried exactly one square")
	var one:=dog("only"); one.power_m=1000000
	var fin := DogBattle.create({"id":1,"goal":"eliminate","foes":[foe("last",10)],"current_cells":[16]},[16],[one],1000)
	var final_turn:=turn(fin,0)
	check(fin.outcome=="won" and fin.units[0].cell==16 and not final_turn.effects.any(func(f:Dictionary)->bool: return f.get("source")=="current"),"no residual motion after decisive blow")
	var cr:=foe("heron",7)
	cr.pattern="far"
	var far:=DogBattle.create({"id":"bird","goal":"eliminate","foes":[cr]},pos,dogs,1000)
	var peck:=turn(far,3)
	check(peck.target==1,"heron hits farthest reachable instead of prioritizing weakest")
	print("%s floodplain/rules %d/%d"%["PASS" if errors==0 else "FAIL",count-errors,count])
	quit(0 if errors==0 else 1)
