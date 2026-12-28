class_name LateTerrain
extends RefCounted
## Pure rules for CH5–6; no mutation of units, board, RNG, save or UI.
## Caller validates fields before using them and applies effects through DogBattle.
const COLS := 5
const ROWS := 6
const CELLS := COLS * ROWS
const MAX_SCARE_TARGETS := 2

static func _integer(value: Variant, low: int, high: int) -> bool:
	if value is int:
		return value >= low and value <= high
	return value is float and value == floorf(value) and value >= low and value <= high


static func valid_cell(cell: int) -> bool:
	return cell >= 0 and cell < CELLS


## Manhattan distance; no horizontal wrap on the 5×6 grid.
static func distance(from_cell: int, to_cell: int) -> int:
	if not valid_cell(from_cell) or not valid_cell(to_cell):
		return CELLS
	@warning_ignore("integer_division")
	return absi(from_cell / COLS - to_cell / COLS) + absi(from_cell % COLS - to_cell % COLS)


## Only call with validated values. Absent fields give mask 0 and penalty 0.
static func cell_mask(cells: Array) -> int:
	var mask := 0
	for value: Variant in cells:
		mask |= 1 << int(value)
	return mask


## The sole allowed combination of mirror + split: explicitly authored final boss.
static func final_split(stage: Dictionary) -> bool:
	var rule: Variant = stage.get("split_rule")
	return _integer(stage.get("id"),78,78) and stage.get("split_actor") is String and stage.get("mirror_actor")==stage.get("split_actor") and rule is Dictionary and _integer(rule.get("trigger_hp_pm"),500,500) and not rule.has("warn_actor_turn")


## Common validation for authored campaign rows and runtime encounters.
## Check static connectivity here; actual turn movement also respects live unit occupancy.
static func check_relay(stage: Dictionary) -> String:
	var goal: Variant = stage.get("goal")
	if not goal is String:
		return "invalid relay goal type"
	if goal != "relay":
		return "relay metadata requires relay goal" if stage.has("relay") else ""
	var spec: Variant = stage.get("relay")
	if not spec is Dictionary or not _integer(spec.get("start"), 15, CELLS - 1):
		return "relay requires a legal allied start"
	var route: Variant = spec.get("waypoints")
	if not route is Array or route.is_empty() or route.size() >= CELLS:
		return "relay requires a nonempty ordered route"
	var walls: Variant = stage.get("blocked_cells", [])
	if not walls is Array:
		return "relay requires valid blocked cells"
	for wall: Variant in walls:
		if not _integer(wall, 0, CELLS - 1):
			return "invalid relay wall"
	var blocked := cell_mask(walls)
	var start := int(spec.start)
	var seen := 1 << start
	if blocked & seen:
		return "blocked relay start"
	for value: Variant in route:
		if not _integer(value, 0, CELLS - 1):
			return "invalid relay waypoint"
		var bit := 1 << int(value)
		if (seen | blocked) & bit:
			return "duplicate or blocked relay waypoint"
		seen |= bit
	var reachable := 1 << start
	var queue: Array[int] = [start]
	var index := 0
	while index < queue.size():
		var at := queue[index]
		index += 1
		for cell: int in [at - COLS, at - 1, at + 1, at + COLS]:
			if not valid_cell(cell) or distance(at, cell) != 1:
				continue
			var bit := 1 << cell
			if (blocked | reachable) & bit:
				continue
			reachable |= bit
			queue.append(cell)
	if seen & ~reachable:
		return "disconnected relay route"
	return ""


## Two distinct owned runners are assigned to exact, reachable plates in fixed order.
## Reuse the relay's static connectivity check; no relay state is installed in the sim.
static func check_pair(stage: Dictionary) -> String:
	if not stage.get("goal") is String: return "invalid paired goal type"
	var fields := ["paired_starts", "paired_plates", "paired_need_ticks"]
	if stage.get("goal") != "paired_repair":
		for key in fields:
			if stage.has(key): return "paired metadata requires paired_repair"
		return ""
	if not stage.has_all(fields) or not _integer(stage.paired_need_ticks, 20, 20):
		return "two lamps require twenty consecutive ticks"
	var starts: Variant = stage.paired_starts
	var plates: Variant = stage.paired_plates
	if not starts is Array or not plates is Array or starts.size() != 2 or plates.size() != 2:
		return "paired repair requires two starts and two plates"
	var used := {}
	for i in 2:
		if not _integer(starts[i], 15, CELLS-1) or not _integer(plates[i], 0, CELLS-1):
			return "invalid lamp assignment"
		for cell: int in [int(starts[i]), int(plates[i])]:
			if used.has(cell): return "lamp markers must be distinct"
			used[cell] = true
		var err := check_relay({"goal":"relay", "relay":{"start":starts[i], "waypoints":[plates[i]]}, "blocked_cells":stage.get("blocked_cells",[])})
		if err != "": return err
	return ""


## Private C15 supply contract, shared by detached authored rows and runtime
## encounters. Crates remain blocked even after a theft; no special-terrain mix.
static func check_supply(stage: Dictionary, catalog: Variant = [], compiled: bool = false) -> String:
	if stage.get("goal") != "supply_guard":
		return "supply metadata requires supply_guard" if stage.has("supply") else ""
	if not _integer(stage.get("id"),1,100000) or not stage.get("name") is String or stage.name.is_empty():
		return "invalid supply encounter id or name"
	var spec: Variant = stage.get("supply")
	if not spec is Dictionary or spec.size() != 3 or not spec.has_all(["cells","keep_min","raider_starts"]):
		return "invalid supply specification"
	var crates: Variant = spec.cells
	var starts: Variant = spec.raider_starts
	if not crates is Array or crates.size() != 3 or not _integer(spec.keep_min,2,2) or not starts is Array or starts.is_empty() or starts.size() > 3:
		return "supply needs three crates, two intact, and one to three raider starts"
	if not _integer(stage.get("max_ticks",300),300,300):
		return "supply has an inclusive 300 tick limit"
	for key: String in ["hot_cells","conceal_cells","current_cells","light_cells","range_penalty","paired_starts","paired_plates","paired_need_ticks","relay","split_rule","split_actor","summon","scare","magnet_actor","magnet_anchor","magnet_radius","mirror_actor","mirror_initial_side","gust_actor","gust_pattern","net_charge_actor","cable_poles","cable_charge_actor","mode"]:
		if stage.has(key): return "supply pilot cannot combine special terrain or modes"
	if stage.has("first_clear_epilogue"):
		var ep: Variant = stage.first_clear_epilogue
		if int(stage.id)!=90 or not ep is Dictionary or ep.size()!=2 or ep.get("id")!="bua-com-chung" or ep.get("text")!="Cơm đã đủ cho một bữa. Cả xóm kê ghế dưới mái hiên. Hôm nay, ai cũng có chỗ ăn.":
			return "only canonical M90 ending is allowed in supply"
	var crate_set := {}
	for cell: Variant in crates:
		if not _integer(cell,15,29) or crate_set.has(int(cell)) or int(cell) in [22,16,18,25,29]:
			return "supply crates must be distinct allied-side cells outside default deployment"
		crate_set[int(cell)] = true
	var walls: Variant = stage.get("blocked_cells")
	if not walls is Array or walls.size() > 12: return "invalid supply blocked cells"
	var blocked := {}
	for cell: Variant in walls:
		if not _integer(cell,0,29) or blocked.has(int(cell)):
			return "invalid or duplicate supply wall"
		if int(cell) >= 15 and not crate_set.has(int(cell)): return "only supply crates may block allied deployment"
		if int(cell) in [10,12,14]: return "supply wall on stake"
		blocked[int(cell)] = true
	for cell: int in crate_set:
		if not blocked.has(cell): return "each supply crate must be a permanent obstacle"
	var foes: Variant = stage.get("foes")
	if not foes is Array or foes.is_empty(): return "supply needs authored foes"
	if not catalog is Array or catalog.is_empty(): return "missing supply foe catalog"
	var by_id := {}
	for entry: Variant in catalog:
		if entry is Dictionary and entry.get("id") is String:
			if by_id.has(entry.id): return "ambiguous supply foe catalog"
			by_id[entry.id] = entry
	var placements := {}
	for placed: Variant in foes:
		if not placed is Dictionary or not _integer(placed.get("cell"),0,14): return "invalid supply foe placement"
		var cell := int(placed.cell)
		if placements.has(cell) or blocked.has(cell): return "supply foe overlaps wall or unit"
		var id: Variant = placed.get("id" if compiled else "foe")
		if not id is String or id.is_empty() or placed.has("foe" if compiled else "id") or not by_id.has(id):
			return "invalid or unknown supply foe identity or source shape"
		var canonical: Dictionary = by_id[id]
		if not canonical.has_all(["id","name","art","tag","hp","power","speed","range","pattern"]):
			return "incomplete supply foe catalog row"
		if compiled and not placed.has_all(["id","name","art","tag","hp","power","speed","range","pattern"]):
			return "incomplete compiled supply foe row"
		if placed.has("shell_plates"): return "supply pilot cannot use special armored actors"
		placements[cell] = placed
	var seen_starts := {}
	for start: Variant in starts:
		if not _integer(start,0,14) or seen_starts.has(int(start)) or not placements.has(int(start)):
			return "supply raider start must designate one unique foe"
		var cell := int(start)
		seen_starts[cell] = true
		var placed: Dictionary = placements[cell]
		var id: Variant = placed.get("id",placed.get("foe"))
		if not id is String or not id in ["chuot","chuot-lau"]: return "supply raider must be ordinary melee rat"
		var actor: Dictionary = placed if compiled else by_id[id]
		if actor.get("id") != id or actor.get("tag") != "rat" or not _integer(actor.get("range"),1,1) or actor.get("pattern") != ("weak" if id=="chuot-lau" else "near") or placed.has("shell_plates"):
			return "supply raider catalog must match normal melee rat"
		# Static connectivity counts distinct stores with a reachable adjacent cell.
		# Ignore movable units here; actual BFS respects all current grid occupancy.
		var queue: Array[int] = [cell]
		var reached := {}
		reached[cell] = true
		var visited_stores := {}
		var index := 0
		while index < queue.size():
			var at := queue[index]
			index += 1
			for near: int in [at+COLS, at-1, at+1, at-COLS]:
				if not valid_cell(near) or distance(at,near) != 1: continue
				if crate_set.has(near): visited_stores[near] = true
				if not blocked.has(near) and not reached.has(near):
					reached[near] = true
					queue.append(near)
		if visited_stores.size() < 2: return "raider cannot reach two distinct supply crates"
	return ""


## C16 M91 only, including its detached regression fixtures. Exact authored geometry and ordinary actors. The three physical gate states must
## connect all passable cells even before actual unit-occupancy safety checks.
static func check_gate_routes(stage: Dictionary, catalog: Variant = [], compiled: bool = false) -> String:
	if not stage.has("gate_routes"): return ""
	if not _integer(stage.get("id"),91,91) or stage.get("goal")!="eliminate" or not stage.get("name") is String or stage.name.is_empty():
		return "route gates are private M91 eliminate only"
	var allowed := ["id","name","goal","foes","blocked_cells","gate_routes","max_ticks","first_clear_epilogue"]
	if not compiled: allowed.append_array(["tune_pm","chapter","tip","boss"])
	for key: Variant in stage:
		if not key in allowed: return "route gate pilot cannot combine terrain, modes or rewards"
	if stage.has("boss") and (not stage.boss is bool or stage.boss): return "M91 cannot be a boss"
	if stage.has("chapter") and not _integer(stage.chapter,16,16): return "M91 chapter changed"
	if stage.has("first_clear_epilogue"):
		var ep: Variant=stage.first_clear_epilogue
		if not ep is Dictionary or ep.size()!=2 or ep.get("id")!="loi-xom-mo-lai" or not ep.get("text") is String or ep.text.is_empty():
			return "invalid M91 epilogue"
	if not compiled and not _integer(stage.get("tune_pm"),404,404): return "private M91 tune changed"
	if not _integer(stage.get("max_ticks",300),300,300): return "route gate pilot has inclusive 300 ticks"
	var spec: Variant = stage.gate_routes
	if not spec is Dictionary or spec.size()!=3 or not spec.has_all(["gates","plates","initial"]):
		return "invalid route gate specification"
	if not spec.gates is Array or not spec.plates is Array or spec.gates.size()!=2 or spec.plates.size()!=2:
		return "route gates require two gates and two plates"
	if not _integer(spec.gates[0],11,11) or not _integer(spec.gates[1],13,13) or not _integer(spec.plates[0],15,15) or not _integer(spec.plates[1],19,19) or not spec.initial is String or not spec.initial in ["left","right"]:
		return "route gate cells or authored default changed"
	var walls: Variant = stage.get("blocked_cells",[])
	if not walls is Array or not walls.is_empty(): return "private M91 has no static walls"
	var foes: Variant = stage.get("foes")
	if not foes is Array or foes.size()!=4 or not catalog is Array: return "route gate pilot needs exact four ordinary foes"
	var by_id := {}
	for row: Variant in catalog:
		if row is Dictionary and row.get("id") is String:
			if by_id.has(row.id): return "ambiguous route gate foe catalog"
			by_id[row.id]=row
	var ids := ["chuot-lau","bo","coc","doi-kho"]
	var cells := [6,8,12,2]
	var fields := ["id","name","art","tag","hp","power","speed","range","pattern"]
	for i: int in 4:
		var placed: Variant=foes[i]
		var id: String=ids[i]
		if not placed is Dictionary or not _integer(placed.get("cell"),cells[i],cells[i]) or not by_id.has(id):
			return "route gate foe placement changed"
		var canonical: Dictionary=by_id[id]
		if not canonical.has_all(fields): return "incomplete route gate foe catalog"
		if compiled:
			if placed.size()!=fields.size()+2 or not placed.has_all(fields) or placed.get("id")!=id or typeof(placed.get("shell"))!=TYPE_BOOL or placed.shell!=canonical.get("shell",false):
				return "invalid compiled route gate foe"
			for field: String in fields:
				if placed[field]!=canonical[field]: return "compiled route gate foe must match canonical catalog"
		elif placed.size()!=2 or placed.get("foe")!=id:
			return "invalid authored route gate foe"
	for blocked: int in [0,1<<11,1<<13]:
		if not _gate_static_connected(blocked): return "route gates disconnect static board"
	return ""


static func _gate_static_connected(blocked: int) -> bool:
	var seen := 1
	var queue: Array[int]=[0]
	var i:=0
	while i<queue.size():
		var at:=queue[i]
		i+=1
		for near: int in [at-COLS,at-1,at+1,at+COLS]:
			if distance(at,near)!=1 or (blocked|seen)&(1<<near): continue
			seen|=1<<near
			queue.append(near)
	return (seen|blocked)==((1<<CELLS)-1)


static func check_stage(stage: Dictionary) -> String:
	if stage.has("conceal_cells"):
		var cells: Variant = stage.conceal_cells
		if not cells is Array:
			return "conceal_cells must be an array"
		var visited := {}
		for cell: Variant in cells:
			if not _integer(cell, 0, CELLS - 1) or visited.has(int(cell)):
				return "conceal_cells must contain unique board cells"
			visited[int(cell)] = true
	if stage.has("current_cells"):
		var cells: Variant = stage.current_cells
		if not cells is Array or cells.is_empty() or cells.size() > CELLS - COLS:
			return "invalid river current cells"
		var marked := 0
		for cell: Variant in cells:
			if not _integer(cell, COLS, CELLS - 1) or marked & (1 << int(cell)):
				return "river current points off board or shares a cell"
			marked |= 1 << int(cell)
	if stage.has("light_cells"):
		var lamps: Variant = stage.light_cells
		var obstacles: Variant = stage.get("blocked_cells", [])
		if not obstacles is Array: return "invalid blocked cells"
		if not lamps is Array or lamps.is_empty() or lamps.size() > CELLS:
			return "invalid lamp cells"
		var marked := 0
		for cell: Variant in lamps:
			if not _integer(cell, 0, CELLS - 1) or marked & (1 << int(cell)) or cell in obstacles:
				return "lamp cells must be unique and unblocked"
			marked |= 1 << int(cell)
	if stage.has("split_actor") or stage.has("split_rule"):
		var who: Variant = stage.get("split_actor")
		var rule: Variant = stage.get("split_rule")
		if not who is String or who.is_empty() or not rule is Dictionary or not stage.get("foes") is Array:
			return "invalid split actor or rule"
		if not rule.get("foe") is String or rule.foe.is_empty() or rule.foe==who or not _integer(rule.get("max_count"),1,2):
			return "invalid split recruit or bound"
		var cells: Variant = rule.get("candidate_cells")
		if not cells is Array or cells.is_empty() or cells.size()>15 or cells.size()<int(rule.max_count) or stage.foes.size()+int(rule.max_count)>15:
			return "invalid split candidate count or unit cap"
		var seen := {}
		for cell: Variant in cells:
			if not _integer(cell,0,14) or seen.has(int(cell)): return "split candidate cells must be unique on foe rows"
			seen[int(cell)]=true
		var count := 0
		for foe: Variant in stage.foes:
			if foe is Dictionary and foe.get("id",foe.get("foe",""))==who: count+=1
		var final := final_split(stage)
		if count != 1 or stage.has("magnet_actor") or stage.has("gust_actor") or stage.has("net_charge_actor") or stage.has("cable_charge_actor") or stage.has("scare") or stage.has("summon"):
			return "split actor must occur once and avoid other charge rules"
		if not final and (stage.has("mirror_actor") or rule.has("trigger_hp_pm") or not _integer(rule.get("warn_actor_turn"),1,20)):
			return "only final same-actor boss may combine threshold split with mirror"
	if stage.has("magnet_actor") or stage.has("magnet_anchor") or stage.has("magnet_radius"):
		var who: Variant = stage.get("magnet_actor")
		var anchor: Variant = stage.get("magnet_anchor")
		var radius: Variant = stage.get("magnet_radius")
		if not who is String or who.is_empty() or not _integer(anchor,0,CELLS-1) or not int(anchor) in [10,12,14] or not _integer(radius,2,3) or not stage.get("foes") is Array:
			return "invalid magnet actor, anchor or radius"
		var count := 0
		for foe: Variant in stage.foes:
			if foe is Dictionary and foe.get("id",foe.get("foe",""))==who: count+=1
		if count != 1 or stage.has("mirror_actor") or stage.has("gust_actor") or stage.has("cable_charge_actor") or stage.has("net_charge_actor") or stage.has("scare") or stage.has("summon"):
			return "magnet actor must occur once and exclusively use magnet"
	if stage.has("mirror_actor") or stage.has("mirror_initial_side"):
		var who: Variant = stage.get("mirror_actor")
		var side: Variant = stage.get("mirror_initial_side")
		if not who is String or who.is_empty() or not _integer(side,-1,1) or int(side)==0 or not stage.get("foes") is Array:
			return "invalid mirror actor or initial side"
		var count := 0
		for foe: Variant in stage.foes:
			if foe is Dictionary and foe.get("id",foe.get("foe",""))==who: count+=1
		if count != 1 or stage.has("gust_actor") or stage.has("cable_charge_actor") or stage.has("net_charge_actor") or stage.has("scare") or stage.has("summon"):
			return "mirror actor must occur once and exclusively use mirror"
	if stage.has("gust_actor") or stage.has("gust_pattern"):
		var who: Variant = stage.get("gust_actor")
		var pattern: Variant = stage.get("gust_pattern")
		if not who is String or who.is_empty() or not pattern is Array or pattern.is_empty() or pattern.size() > ROWS or not stage.get("foes") is Array:
			return "invalid gust actor or pattern"
		var rows := {}
		for gust: Variant in pattern:
			if not gust is Dictionary or not _integer(gust.get("row"), 0, ROWS-1) or not _integer(gust.get("direction"), -1, 1) or int(gust.direction) == 0 or rows.has(int(gust.row)):
				return "gust needs unique rows and signed horizontal directions"
			rows[int(gust.row)] = true
		var count := 0
		for foe: Variant in stage.foes:
			if foe is Dictionary and foe.get("id",foe.get("foe","")) == who: count += 1
		if count != 1 or stage.has("cable_charge_actor") or stage.has("net_charge_actor") or stage.has("scare") or stage.has("summon"):
			return "gust actor must occur once and exclusively use gust"
	if stage.has("cable_poles") or stage.has("cable_charge_actor"):
		var poles: Variant = stage.get("cable_poles")
		var who: Variant = stage.get("cable_charge_actor")
		if not poles is Array or poles.size() != 2 or not who is String or who.is_empty() or not stage.get("foes") is Array:
			return "invalid cable span"
		if not _integer(poles[0], 6, 21) or not _integer(poles[1], 8, 23) or int(poles[0]) % COLS != 1 or int(poles[1]) != int(poles[0]) + 2:
			return "cable needs fixed ordered interior poles on one row"
		var found := 0
		for foe: Variant in stage.foes:
			if foe is Dictionary and foe.get("id", foe.get("foe", "")) == who:
				found += 1
		if found != 1 or stage.has("net_charge_actor"):
			return "cable charge actor must occur once and use only one charge behavior"
	if stage.has("net_charge_actor"):
		var who: Variant = stage.net_charge_actor
		if not who is String or who.is_empty() or not stage.get("foes") is Array:
			return "invalid river charge actor"
		var found := 0
		for foe: Variant in stage.foes:
			if foe is Dictionary and foe.get("id", foe.get("foe", "")) == who:
				found += 1
		if found != 1:
			return "river charge actor must occur exactly once"
	if stage.has("range_penalty") and not _integer(stage.range_penalty, 0, 1):
		return "range_penalty must be 0 or 1"
	if stage.has("scare"):
		var rule: Variant = stage.scare
		if not rule is Dictionary or not rule.has_all(["actor", "first_actor_turn", "repeat_actor_turns", "distance", "max_targets", "retreat_cells"]):
			return "invalid scare configuration"
		if not rule.actor is String or rule.actor.is_empty():
			return "invalid scare actor"
		if not _integer(rule.first_actor_turn, 1, 100) or not _integer(rule.repeat_actor_turns, 1, 100):
			return "invalid scare schedule"
		if not _integer(rule.distance, 1, 9) or not _integer(rule.max_targets, 1, MAX_SCARE_TARGETS) or not _integer(rule.retreat_cells, 1, 1):
			return "invalid scare geometry"
		var foe_list: Variant = stage.get("foes", [])
		if not foe_list is Array:
			return "invalid scare foe list"
		var count := 0
		for foe: Variant in foe_list:
			if foe is Dictionary and str(foe.get("id", foe.get("foe", ""))) == rule.actor:
				count += 1
		if count != 1:
			return "scare actor must occur exactly once among foes"
	return ""


## Only use after stage validation. Poles are inclusive nonblocking terrain markers.
static func cable_span(stage: Dictionary) -> Array[int]:
	var cells: Array[int] = []
	if stage.has("cable_poles"):
		for n: int in range(int(stage.cable_poles[0]), int(stage.cable_poles[1]) + 1):
			cells.append(n)
	return cells


## Only use after stage validation. Indices refer to authored immutable patterns.
static func gust_cells(stage: Dictionary, index: int) -> Array[int]:
	var cells: Array[int] = []
	var pattern: Array = stage.get("gust_pattern", [])
	if index >= 0 and index < pattern.size():
		var first := int(pattern[index].row) * COLS
		for cell: int in range(first, first + COLS): cells.append(cell)
	return cells


## Manhattan footprint, excluding the fixed anchor (already on it cannot be pulled).
static func magnet_cells(stage: Dictionary) -> Array[int]:
	var cells: Array[int] = []
	if stage.has("magnet_anchor"):
		var anchor := int(stage.magnet_anchor)
		var radius := int(stage.magnet_radius)
		for cell: int in CELLS:
			var d := distance(cell,anchor)
			if d > 0 and d <= radius: cells.append(cell)
	return cells


## Call only with valid board positions. Strictly distance-reducing alternatives.
## Larger delta first, horizontal on ties; never cross an edge or wrap a row.
static func magnet_steps(cell: int, anchor: int) -> Array[int]:
	var steps: Array[int] = []
	if not valid_cell(cell) or not valid_cell(anchor): return steps
	var dx := anchor % COLS - cell % COLS
	@warning_ignore("integer_division")
	var dy := anchor / COLS - cell / COLS
	var horizontal := cell + signi(dx)
	var vertical := cell + COLS * signi(dy)
	if absi(dx) >= absi(dy):
		if dx != 0: steps.append(horizontal)
		if dy != 0: steps.append(vertical)
	else:
		if dy != 0: steps.append(vertical)
		if dx != 0: steps.append(horizontal)
	return steps


static func effective_range(base: int, penalty: int) -> int:
	# Old stat values are already >=1. Absent field is exactly identity.
	return maxi(1, base - penalty)


## A concealed hostile needs adjacency. Friendly effects don't call this.
static func visible(mask: int, from_cell: int, target: int) -> bool:
	return valid_cell(from_cell) and valid_cell(target) and (
		not mask & (1 << target) or distance(from_cell, target) <= 1)


## Used for BFS goal radius, so a hidden target can't cause ranged AI to park.
static func pursuit_range(mask: int, target: int, effective_normal_range: int) -> int:
	if valid_cell(target) and mask & (1 << target):
		return 1
	return effective_normal_range


static func scare_due(rule: Dictionary, actor: DogUnit) -> bool:
	if rule.is_empty() or not actor.is_foe or actor.hp <= 0 or actor.roster_id != rule.get("actor", ""):
		return false
	var first := int(rule["first_actor_turn"])
	var repeat := int(rule["repeat_actor_turns"])
	return repeat > 0 and actor.acts >= first and (actor.acts - first) % repeat == 0


## Select before moving. Stable tie by unit id, independent of array order.
static func scare_targets(rule: Dictionary, actor: DogUnit, allies: Array[DogUnit], mask: int) -> Array[DogUnit]:
	var selected: Array[DogUnit] = []
	if not scare_due(rule, actor):
		return selected
	for ally: DogUnit in allies:
		if ally.hp > 0 and not ally.is_foe and distance(actor.cell, ally.cell) <= int(rule.distance) and visible(mask, actor.cell, ally.cell):
			selected.append(ally)
	selected.sort_custom(func(a: DogUnit, b: DogUnit) -> bool:
		var da := distance(actor.cell, a.cell)
		var db := distance(actor.cell, b.cell)
		return a.id < b.id if da == db else da < db)
	if selected.size() > int(rule.max_targets):
		selected.resize(int(rule.max_targets))
	return selected


## One square toward the ally spawn, applied one-by-one by the caller. -1 = no legal push.
## Current grid uses -1 for unoccupied. A separate blocked mask remains authoritative.
static func retreat_cell(unit: DogUnit, grid: PackedInt32Array, blocked_mask: int = 0) -> int:
	if unit.is_foe or unit.hp <= 0 or not valid_cell(unit.cell) or grid.size() != CELLS:
		return -1
	var destination := unit.cell + COLS
	if not valid_cell(destination) or blocked_mask & (1 << destination) or grid[destination] != -1:
		return -1
	return destination
