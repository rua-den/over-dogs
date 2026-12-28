extends SceneTree
## Private M87 fixture — not a campaign row, receipt or UI claim.
var n := 0
var fails := 0
func ck(ok: bool, label: String) -> void:
	n += 1
	if not ok:
		fails += 1
		printerr("FAIL supply: ",label)

func source() -> Dictionary:
	return {"id":87,"chapter":15,"name":"Kho dưới mái","goal":"supply_guard","tune_pm":400,"blocked_cells":[20,24,27],"supply":{"cells":[20,24,27],"keep_min":2,"raider_starts":[7]},"foes":[{"foe":"chuot-lau","cell":7},{"foe":"bo","cell":10},{"foe":"coc","cell":14},{"foe":"doi-kho","cell":2}],"tip":"Giữ ít nhất hai thùng."}

func test_squad() -> Array[Dictionary]:
	# Explicit synthetic edge-case stats; not representative of old-frontier play.
	var u := Progression.build_unit("vang",{"level":1,"star":1,"gear":{}},{"collar":1,"vest":1,"band":1,"paws":1},["vang"])
	u.loaned=false
	u.speed=1
	u.start_gauge=0
	u.hp=100000
	u.power_m=1
	u.skill={"kind":""}
	return [u]

func fixture(formation: Array[int], extra: bool=false) -> DogBattle:
	var scene := Progression.encounter_from_row(source())
	# Ignore unrelated slow foes here, no campaign stats touched.
	scene.foes=[scene.foes[0]]
	scene.foes[0].speed=1000
	scene.foes[0].power=1
	scene.foes[0].hp=100000
	if extra:
		var f: Dictionary=scene.foes[0].duplicate(true)
		f.cell=6
		scene.supply.raider_starts=[7,6]
		scene.foes.append(f)
	return DogBattle.create(scene,formation,test_squad(),1000)

func malformed(row: Dictionary) -> void:
	var catalog: Array=GameData.data().foes.foes
	for default_cell: int in SaveStore.DEFAULT_FORMATION:
		var bad:=row.duplicate(true)
		bad.supply.cells[0]=default_cell
		bad.blocked_cells[0]=default_cell
		ck(LateTerrain.check_supply(bad,catalog)!="", "default deployment overlap rejected")
	for cells in [[20,20,27],[20,24,30],[20,24,27.5],[true,24,27],[19,23]]:
		var bad:=row.duplicate(true)
		bad.supply.cells=cells
		ck(LateTerrain.check_supply(bad,catalog)!="", "malformed crates")
	for key in ["cells","keep_min","raider_starts"]:
		var bad:=row.duplicate(true)
		bad.supply.erase(key)
		ck(LateTerrain.check_supply(bad,catalog)!="", "missing "+key)
	for starts in [[10],[7,7.0],[7,8],[15],[true]]:
		var bad:=row.duplicate(true)
		bad.supply.raider_starts=starts
		ck(LateTerrain.check_supply(bad,catalog)!="", "invalid raider")
	var bad:=row.duplicate(true)
	bad.goal="eliminate"
	ck(LateTerrain.check_supply(bad,catalog)!="", "foreign metadata rejected")
	bad=row.duplicate(true)
	bad.blocked_cells.append(23)
	ck(LateTerrain.check_supply(bad,catalog)!="", "other ally-side wall rejected")
	bad=row.duplicate(true)
	bad.hot_cells=[21]
	ck(LateTerrain.check_supply(bad,catalog)!="", "hazards rejected")
	for bad_actor: Dictionary in [{"cell":10},{"cell":10,"foe":"missing"},{"cell":10,"id":"bo","foe":"bo"}]:
		bad=row.duplicate(true)
		bad.foes[1]=bad_actor
		ck(LateTerrain.check_supply(bad,catalog)!="" and Progression.encounter_from_row(bad).is_empty(),"invalid ordinary authored foe rejected")
	for bad_id in [null,87.5,true]:
		bad=row.duplicate(true)
		bad.id=bad_id
		ck(Progression.encounter_from_row(bad).is_empty(),"malformed private id rejected")
	var scene:=Progression.encounter_from_row(row)
	var dogs:=test_squad()
	var broken:=scene.duplicate(true)
	broken.foes[1].id="missing"
	ck(DogBattle.check(broken,[16],dogs,1000)!="","unknown compiled ordinary foe rejected")
	broken=scene.duplicate(true)
	broken.foes[1].erase("name")
	ck(DogBattle.check(broken,[16],dogs,1000)!="","incomplete compiled ordinary foe rejected")
	ck(DogBattle.check(scene,[20],dogs,1000)!="", "dog on crate rejected")
	ck(DogBattle.check(scene,[16],dogs,1000)=="", "legal deployment")

func rules() -> void:
	var row:=source()
	ck(GameData.validate().is_empty() and GameData.stage_count()==91 and GameData.stage(91).has("gate_routes"),"old catalog remains valid through bounded stage91")
	ck(Progression.foe_pm_with_tune(87,400)==5855,"exact M87 tune")
	var scene:=Progression.encounter_from_row(row)
	ck(not scene.is_empty() and scene.supply==row.supply,"same compiler deep copies validated spec")
	if scene.is_empty():return
	scene.supply.cells[0]=21
	ck(row.supply.cells[0]==20,"does not alias authored cell array")
	malformed(row)
	var b:=fixture([29])
	if not is_instance_valid(b):
		ck(false,"synthetic fixture created")
		return
	var seen:Array[String]=[]
	var warned:=false
	var prior_acts:=0
	for i in 15:
		if not b.outcome.is_empty():break
		b.step()
		for e: Dictionary in b.events:
			if e.tick!=b.tick or e.actor!=1:continue
			seen.append(e.kind)
			if e.kind=="supply_warn":
				warned=true
				prior_acts=b.units[1].acts
			if e.kind=="supply_steal":
				ck(warned and b.units[1].acts==prior_acts+1,"separate earned ATB turns")
				warned=false
	ck(seen.count("supply_warn")==2 and seen.count("supply_steal")==2 and b.reason=="supplies_lost","same actual rat can steal two stores on separate warnings")
	ck(b.result().supply.intact==1 and b.result().supply.stolen_cells.size()==2,"terminal supply receipt state")
	for cell:int in row.supply.cells:ck(b._grid[cell]==-2,"empty crate is still blocked")
	var other:=fixture([29])
	other.record_events=false
	other.run()
	ck(other.result()==b.result(),"record-off terminal parity")
	# Ordinary player settlement API still refuses the detached stage.
	var p:=Player.new(Player.default_state())
	p.adopt("vang")
	var before:=p.state.duplicate(true)
	ck(not p.claim_stage(87,b).ok and p.state==before,"private encounter cannot settle any progression")

func _initialize() -> void:
	rules()
	print("%s C15 supply private: %d/%d"%["PASS" if fails==0 else "FAIL",n-fails,n])
	quit(1 if fails else 0)
