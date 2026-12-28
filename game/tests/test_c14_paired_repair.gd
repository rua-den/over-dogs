extends SceneTree
## Standalone rule fixtures are distinguished from real campaign/SaveStore play.
var checks := 0
var fails := 0

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok: fails += 1; printerr("FAIL C14: ",label)

func group() -> Array[Dictionary]:
	var p := Player.new(Player.default_state())
	p.state.team=["milo","vang","muc"]
	p.state.dogs.clear()
	for id: String in p.state.team: p.state.dogs[id]={"level":50,"star":2,"gear":{}}
	var squad := p.squad_for_stage(83)
	for u in squad: u.speed=1000
	return squad

func scene(max_ticks: int=300) -> DogBattle:
	var s := Progression.stage_for_battle(83)
	s.max_ticks=max_ticks
	s.foes=[s.foes[0]]
	s.foes[0].cell=0
	s.foes[0].speed=1
	s.foes[0].hp=100000
	var dogs := group()
	dogs.pop_back()
	return DogBattle.create(s,[16,18],dogs,1000)

func rules() -> void:
	var row := Progression.stage_for_battle(83)
	var dogs := group()
	ck(GameData.validate().is_empty(),"actual registry validation")
	ck(DogBattle.check(row,[16,18,23],dogs,1000)=="","two owned assigned")
	var one: Array[Dictionary]=[dogs[0]]
	ck(DogBattle.check(row,[16],one,1000)!="","one does not start")
	var preview := DogBattle.setup_view(row,[16],one,1000)
	ck(preview!=null and preview.paired_holders==[0,-1] and preview.run().outcome=="preview" and preview.tick==0,"incomplete assignment stays editable")
	dogs[1].loaned=true
	ck(DogBattle.check(row,[16,18,23],dogs,1000)!="" and DogBattle.setup_view(row,[16,18,23],dogs,1000).paired_holders==[0,-1],"guest never fills assigned role")
	for key:String in ["paired_starts","paired_plates","paired_need_ticks"]:
		var broken:=row.duplicate(true); broken.erase(key)
		ck(LateTerrain.check_pair(broken)!="","missing key "+key)
	ck(LateTerrain.check_pair({"goal":10})!="","invalid goal type safely rejected")
	for bad in [[11,11],[16,12],[11,30],[11,13.5],[11],[11,13,14]]:
		var broken:=row.duplicate(true);broken.paired_plates=bad
		ck(LateTerrain.check_pair(broken)!="","malformed plates")
	var b:=scene(20)
	b.step()
	ck(b.paired_ticks==1 and b.units[0].cell==11 and b.units[1].cell==13,"one movement per ATB to respective plate")
	for i in 18: b.step()
	ck(b.paired_ticks==19 and b.outcome=="","19 ticks not enough")
	b.step()
	ck(b.tick==20 and b.reason=="paired_complete" and b.restoration_finished(),"tick 20 beats inclusive timeout")
	b=scene(19);b.run()
	ck(b.reason=="timeout" and b.paired_ticks==19,"real timeout before success")
	b=scene()
	for i in 19: b.step()
	# Scripted synthetic interruption: move a real living foe next to the plate;
	# execute full step, then restore it to test fresh countdown, not sticky hold.
	var foe:DogUnit=b.units[2]
	foe.hp=foe.max_hp
	foe.gauge=0
	foe.max_hp=100000;foe.hp=100000
	b._move(foe,6,"push");b.step()
	ck(b.paired_ticks==0 and b.outcome.is_empty(),"adjacent living foe resets nineteen")
	b._move(foe,0,"push")
	for i in 19: b.step()
	ck(b.paired_ticks==19 and b.outcome.is_empty(),"lost progress not retained")
	b.step()
	ck(b.reason=="paired_complete","twenty fresh uncontested ticks")
	b=scene()
	for i in 19:b.step()
	b.units[0].hp=0;b.step()
	ck(b.reason=="holder_ko" and b.paired_ticks==0,"holder KO beats impending win")
	b=scene();b._move(b.units[0],13,"push");b._move(b.units[1],11,"push")
	ck(not b._pair_clear(),"swapped dogs do not claim one another's targets")
	var s:=Progression.stage_for_battle(84)
	ck(s.goal=="hold" and not s.has("paired_plates"),"M84 is ordinary old hold")
	ck(GameData.stage(86).first_clear_epilogue.id=="vuon-den-sang" and GameData.stage(91).has("gate_routes"),"exact finite ending")

func _init() -> void:
	rules()
	print("%s C14 paired: %d/%d"%["PASS" if not fails else "FAIL",checks-fails,checks])
	quit(1 if fails else 0)
