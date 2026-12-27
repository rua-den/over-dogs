extends SceneTree
## A private authored M80 fixture; never registers a campaign stage.
const ROW := {"id":80, "name":"Chuyến đưa đầu", "goal":"relay","relay":{"start":22,"waypoints":[12,6]},
	"foes":[{"foe":"chuot","cell":10},{"foe":"chuot","cell":14},{"foe":"bo","cell":8},{"foe":"qua","cell":3}]}
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL relay: ", label)

func squad(ids: Array, level: int = 50, star: int = 2) -> Array[Dictionary]:
	var p := Player.new(Player.default_state())
	p.state.team = ids.duplicate()
	p.state.dogs.clear()
	for id: String in ids:
		p.state.dogs[id] = {"level":level,"star":star,"gear":{}}
	return p.squad_for_stage(80)

func scenario(route: Array, opts: Dictionary = {}) -> DogBattle:
	var st := Progression.encounter_from_row(ROW)
	st.relay.waypoints = route
	st.foes = [st.foes[0]]
	st.foes[0].speed = 1
	st.merge(opts, true)
	var dogs := squad(["milo"])
	dogs[0].speed = 1000
	return DogBattle.create(st,[22],dogs,1000)

func init_checks() -> void:
	for n in range(1, 79):
		var existing := Progression.stage_for_battle(n)
		verify(typeof(existing.id) == TYPE_INT and existing.id == n, "legacy campaign stage ID type/value %d" % n)
	var json_row := ROW.duplicate(true)
	json_row.id = 80.0
	verify(typeof(Progression.encounter_from_row(json_row).id) == TYPE_INT, "JSON stage ID normalized")
	var st := Progression.encounter_from_row(ROW)
	verify(LateTerrain.check_relay({"goal":1}) != "", "malformed goal rejected")
	var dogs := squad(["milo"])
	verify(DogBattle.check(st,[22],dogs,5250) == "", "valid owner/start")
	verify(DogBattle.check(st,[21],dogs,5250) != "", "no carrier")
	for bad: Variant in [true, null, 0, ""]:
		dogs[0].loaned = bad
		verify(DogBattle.check(st,[22],dogs,5250) != "", "strict ownership")
	dogs[0].erase("loaned")
	verify(DogBattle.check(st,[22],dogs,5250) != "", "missing ownership")
	for bad: Variant in [null,{},{"start":22,"waypoints":[22]},{"start":22,"waypoints":[12,12]},{"start":4,"waypoints":[6]},{"start":22,"waypoints":[30]},{"start":22,"waypoints":[1.2]}]:
		st.relay = bad
		verify(LateTerrain.check_relay(st) != "", "invalid metadata")
	st.relay = {"start":22,"waypoints":[0]}
	st.blocked_cells = [1,5]
	verify(LateTerrain.check_relay(st) != "", "disconnected corner")
	st.blocked_cells = [0]
	verify(LateTerrain.check_relay(st) != "", "blocked marker")
	st.goal = "hold"
	verify(LateTerrain.check_relay(st) != "", "metadata cannot decorate hold")

func edge_checks() -> void:
	var b := scenario([17,12])
	b.step()
	verify(b.relay_next == 1 and b.units[0].cell == 17 and b.outcome == "", "one legal step, one stamp")
	verify(b.units[0].acts == 1 and b.events[0].effects.size() == 1 and b.events[0].effects[0].source == "relay", "exclusive turn")
	b.step()
	verify(b.reason == "relay_delivered" and b.tick == 2, "ordered final")
	b = scenario([17],{"max_ticks":1})
	b.step()
	verify(b.reason == "relay_delivered", "natural completion on inclusive deadline")
	b = scenario([17,12],{"max_ticks":1})
	b.step()
	verify(b.reason == "timeout" and b.relay_next == 1, "incomplete at deadline")
	b = scenario([17],{"current_cells":[17]})
	b.step()
	verify(b.units[0].cell == 12 and b.relay_next == 0 and b.outcome == "", "current off marker cannot deliver")
	b = scenario([12],{"current_cells":[17]})
	b.step()
	verify(b.units[0].cell == 12 and b.relay_next == 0, "current onto marker cannot deliver")
	b.step()
	verify(b.units[0].cell != 12 and b.relay_next == 0, "unearned marker requires leaving")
	b.step()
	verify(b.reason == "relay_delivered", "return under own action")
	b = scenario([17],{"hot_cells":[17]})
	b.units[0].hp = 1
	b.step()
	verify(b.reason == "relay_carrier_ko" and b.relay_next == 0, "heat KO on final beats arrival")
	var st := Progression.encounter_from_row(ROW)
	st.relay.waypoints = [17]
	st.foes = [st.foes[0]]
	st.foes[0].cell = 12
	st.foes[0].speed = 1000
	st.foes[0].power = 100000
	var dogs := squad(["milo"])
	dogs[0].speed = 1000
	b = DogBattle.create(st,[22],dogs,1000)
	b.step()
	verify(b.reason == "relay_carrier_ko" and b.relay_next == 0, "later enemy KO in the arrival tick")
	st.foes[0].power = 1
	st.foes[0].hp = 1
	st.foes[0].cell = 10
	st.foes[0].speed = 1
	st.relay.waypoints = [12,6]
	dogs = squad(["milo","vang"])
	dogs[0].speed = 1000
	dogs[1].speed = 1000
	dogs[1].range = 8
	b = DogBattle.create(st,[22,15],dogs,1000)
	b.step()
	verify(b.units[2].hp == 0 and b.outcome.is_empty(), "foe wipe is not victory")
	verify(b.run().reason == "relay_delivered", "route survives wipe")
	st.hot_cells = [12]
	b = DogBattle.create(st,[22,15],dogs,1000)
	b.step()
	b.units[0].hp = 1
	b.step()
	verify(b.reason == "relay_carrier_ko", "terrain still acts after wipe")
	st.erase("hot_cells")
	dogs = squad(["milo","vang","muc","bap","lap"])
	var cells: Array[int] = [22,17,21,23,27]
	for d in dogs: d.speed = 1
	dogs[0].speed = 1000
	st.max_ticks = 3
	b = DogBattle.create(st,cells,dogs,1000)
	b.run()
	verify(b.reason == "timeout" and b.units[0].cell == 22 and b.relay_next == 0 and b.units[0].acts == 3, "occupied path consumes turns, no free win")

func natural_checks() -> void:
	for ids: Array in [["milo","vang","bap","muc","lap"],["muc","tuyet","vang","bap","lap"]]:
		var st := Progression.encounter_from_row(ROW)
		var dogs := squad(ids)
		var cells: Array[int] = [22,15,19,20,24]
		var first := DogBattle.create(st,cells,dogs,5250)
		var expected := first.run()
		print("M80 pilot L50 star2 bare pm5250 ", ids, "@", cells, " ", expected.reason, " ticks=", expected.ticks, " steps=", expected.relay.visited)
		verify(expected.reason == "relay_delivered", "old roster natural clear: " + str(ids))
		for batch: int in [1,2,4]:
			var b := DogBattle.create(st,cells,dogs,5250)
			b.record_events = false
			while b.outcome == "":
				for n in batch: b.step()
			verify(b.result() == expected and b.events.is_empty(), "speed/recording invariant")

## Regression found independently: after a clean wipe two helpful dog bodies can still
## seal M81 cell 5. Moving only a dog parked on the goal does not solve this arrangement.
func yield_checks(cells: Array[int], level: int, expected_movers: Array) -> void:
	var row := {"id":81,"name":"Qua cầu tre","goal":"relay","relay":{"start":22,"waypoints":[11,5]},
		"blocked_cells":[6,8],"foes":[{"foe":"coc","cell":10},{"foe":"chuot-lau","cell":14},
			{"foe":"doi-kho","cell":2},{"foe":"bo","cell":9}]}
	var ids := ["muc","vang","milo","bap","may"]
	var b := DogBattle.create(Progression.encounter_from_row(row),cells,squad(ids,level),5600)
	var actors := {}
	var cleared := false
	var occupied := {}
	for unit in b.units: occupied[unit.id] = unit.cell
	var alive_foes := b.units.size()-ids.size()
	while b.outcome == "":
		var before := b.events.size()
		var previous := b.relay_next
		b.step()
		for i in range(before, b.events.size()):
			var ev := b.events[i]
			var yields := 0
			for fx: Dictionary in ev.effects:
				if fx.kind == "faint":
					occupied.erase(fx.unit)
					if fx.unit >= ids.size(): alive_foes -= 1
				if fx.kind not in ["push","move"]: continue
				if fx.get("source") == "relay_yield":
					var goal := int(row.relay.waypoints[previous])
					var old := route_cost(occupied,row.blocked_cells,int(occupied[b.relay_carrier]),goal)
					verify(ev.actor == fx.unit and fx.unit != b.relay_carrier and ev.kind == "move" and ev.skill == "", "own spent noncarrier action")
					verify(alive_foes == 0 and not occupied.values().has(fx.to) and not row.blocked_cells.has(fx.to), "yield after wipe into free cell")
					verify(LateTerrain.distance(fx.from,fx.to) == 1 and occupied[fx.unit] == fx.from, "only adjacent occupied source")
					occupied[fx.unit] = fx.to
					var newer := route_cost(occupied,row.blocked_cells,int(occupied[b.relay_carrier]),goal)
					verify(newer < old and old >= DogBattle.CELLS, "monotonic decrease in obstructed route cost")
					cleared = cleared or newer < DogBattle.CELLS
					actors[ids[fx.unit]] = true
					yields += 1
				else:
					occupied[fx.unit] = fx.to
			if yields: verify(yields == 1 and ev.effects.size() == 1, "exactly one yield, no chained action")
	verify(actors.size() == expected_movers.size() and cleared, "natural replay clears obstruction: " + str(actors))
	for id: String in expected_movers: verify(actors.has(id), "expected real blocker: "+id)
	verify(b.reason == "relay_delivered" and b.relay_next == 2, "actual M81 two-blocker receipt")
	print("M81 yield pilot L",level," cells=",cells," ",actors," cleared=",cleared," ticks=",b.tick)


## Independent small-board relaxation (different implementation from runtime Dijkstra).
func route_cost(units_by_id: Dictionary, walls: Array, start: int, target: int) -> int:
	var costs: Array[int] = []
	costs.resize(30)
	costs.fill(100000)
	costs[start] = 0
	var occupied := units_by_id.values()
	for pass_num in 29:
		var changed := false
		for cell in 30:
			if cell in walls or cell == start: continue
			var penalty := 1 + (30 if cell in occupied else 0)
			for prev: int in [cell-5,cell-1,cell+1,cell+5]:
				if not LateTerrain.valid_cell(prev) or LateTerrain.distance(cell,prev)!=1: continue
				if costs[prev]+penalty < costs[cell]:
					costs[cell] = costs[prev]+penalty
					changed = true
		if not changed: break
	return costs[target]


func _init() -> void:
	init_checks()
	edge_checks()
	yield_checks([22,21,23,15,26],45,["bap"])
	yield_checks([22,16,18,25,29],60,["bap","milo"])
	natural_checks()
	if failures == 0: print("PASS test_c13_relay_pilot: ", checks)
	quit(1 if failures else 0)
