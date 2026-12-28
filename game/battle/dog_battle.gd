class_name DogBattle
extends RefCounted
## Luật trận 12 cún (game/CONTRACT_2.md). Tất định, chỉ số nguyên, không Node, giờ thật hay ngẫu nhiên.
## Đặt record_events = false ngay sau create() khi chỉ cần kết quả (máy cân bằng).
##
## Phát lại từ sự kiện: mỗi nhịp mọi con còn sống cộng speed vào gauge; mỗi sự kiện thì actor
## trừ 1000 gauge, giảm 1 dấu; sau đó gán giá trị `to` của từng hiệu ứng.
## damage/heal: from-to là máu. blocked/shield: khiên. gauge: thanh. push/move: ô.
## mark: số lượt dấu. focus: mã con bị nhắm (-1 là hết). faint: máu 0.

@warning_ignore_start("integer_division")

const RULES_VERSION := "dogs-4-assist"
const TICK_MS := 300
const COLS := 5
const ROWS := 6
const CELLS := 30
## Giới hạn mặc định (90 giây); màn có thể ghi đè bằng khóa max_ticks.
const MAX_TICKS := 300
const STAKE_CELLS: Array[int] = [10, 12, 14]
const HOLD_MS := 20000
const LIMIT_MS := 90000
const MAX_TEAM := 5
const MAX_FOES := 15

const COUNTER_PM := 1250
const SHELL_PM := 850
const KILN_PLATE_PM := 350
const HOT_CELL_HP_PM := 50
const SAN_PM := 1400
const CANH_BELOW_PM := 400
const CANH_SHIELD_PM := 120
const FOE_SPECIAL_PM := 1300
const SWEEP_SIDE_PM := 550
const MIRROR_GUARD_PM := 650

enum Kind { NONE, GUARD, HERD, AURA, NIP, DIG, LEAP, BARK, MARK, TRICK, HOWL, NAP, ZOOM, BRACE }
const KINDS: Array[String] = ["", "guard", "herd", "aura", "nip", "dig", "leap", "bark", "mark", "trick", "howl", "nap", "zoom", "brace"]

## Khóa skill{} mỗi chiêu đọc, kèm số mặc định (đúng CONTRACT_2).
## Chiêu nào cũng đọc thêm `every` (bắt buộc) và `first` (mặc định bằng every). Cờ: true/false hoặc 1/0.
const SKILL_KEYS := {
	"brace": {"reach": 2, "duration_ticks": 10},
	"guard": {"reach": 4, "below_pm": 500, "shield_pm": 1800, "self_pm": 900, "hit_pm": 1100},
	"herd": {"hit_pm": 1200, "cut": 450},
	"aura": {"reach": 1, "heal_pm": 1100, "need_pm": 850},
	"nip": {"hit_pm": 1600, "cut": 500},
	"dig": {"hit_pm": 1900, "draws": 0},
	"leap": {"reach": 4, "hit_pm": 1900, "kill_gauge": 400, "kill_any": 0, "draws": 0},
	"bark": {"hit_pm": 1100, "splash_pm": 500, "fetch_pm": 800},
	"mark": {"hit_pm": 1000, "turns": 3, "mark_pm": 1200},
	"trick": {"targets": 2, "cut": 550},
	"howl": {"reach": 2, "gauge": 550},
	"nap": {"reach": 2, "heal_pm": 1400, "need_pm": 850},
	"zoom": {"reach": 2, "shield_pm": 1250},
}

const _MAX_RANGE := 9
const _DOG_LIMITS := [["hp", 1, 1000000], ["power_m", 1, 100000000], ["speed", 1, 1000],
	["range", 1, 8], ["armor_pm", 0, 1000], ["skill_pm", 0, 10000], ["start_gauge", 0, 1000]]
const _FOE_LIMITS := [["hp", 1, 1000000], ["power", 1, 100000], ["speed", 1, 1000], ["range", 1, 8], ["cell", 0, 14]]
## Bảng dùng chung: khoảng cách giữa hai ô, và mặt nạ bit các ô trong tầm r của một ô.
static var _dist: PackedInt32Array = PackedInt32Array()
static var _within: PackedInt64Array = PackedInt64Array()

var units: Array[DogUnit] = []
var events: Array[Dictionary] = []
var record_events: bool = true
var tick: int = 0
var outcome: String = ""
var reason: String = ""
## Thời gian giữ cộng dồn: [cún, quái].
var hold_ms: Array[int] = [0, 0]
var stakes: Array[Dictionary] = []
var stage: Dictionary = {}

var _allies: Array[DogUnit] = []
var _foes: Array[DogUnit] = []
var _ally_alive := 0
var _foe_alive := 0
var _current_mask: int = 0
var _light_mask: int = 0
var _cable_span: Array[int] = []
var _hot_mask: int = 0
var _scale_foes: int = 1000
var _called_pack := false
## Weekly and Expedition settlements need the exact initial stats, before
## starting gauge is spent. No dependency on rewards here.
var _challenge_start_squad: Array[Dictionary] = []
# Expedition owns only ephemeral receipts. No save/scaling/reward authority here.
# A setup preview, forced outcome, borrowed squad or mutated stage cannot pay.
var _expedition_live := false
var _expedition_launch_stage: Dictionary = {}
var _expedition_launch_formation: Array[int] = []
var _expedition_terminal_result: Dictionary = {}
var _restoration_squad: Array[Dictionary] = []
var _supply_launch_formation: Array[int] = []
var _supply_receipt_used := false
var _conceal_mask: int = 0
var _scare_rule: Dictionary = {}
# Relay state exists only in opted-in encounters. relay_next counts delivered checkpoints.
# Empty outside the paired encounter; in setup missing/guest maps to -1 by slot.
var paired_holders: Array[int] = []
var paired_ticks := 0
var _paired_plates: Array[int] = []
var relay_carrier := -1
var relay_next := 0
var _route: Array[int] = []
var _committed_destination := -1
# At most one plan per unchanged 30-cell layout / destination; stores exactly one
# lawful helper move and never advances the route or moves a not-yet-due actor.
var _relay_yield_key := ""
var _relay_yield_move := Vector2i(-1,-1)
var _relay_plateau := false
var _relay_strict := {}
# Supply state is empty on every other goal; stable actual unit IDs, never species.
var supply_intact: Dictionary = {}
var supply_pending: Dictionary = {}
var supply_raider_ids: Array[int] = []
# Private M91 route state, absent from every old encounter and saved data.
const _GATE_CELLS: Array[int]=[11,13]
const _GATE_PLATES: Array[int]=[15,19]
var _gate_initial: int=-1
var _gate_desired: int=-1
var _gate_pending: int=-1
var _gate_actor: int=-1
var _gate_turn_start: int=-1
var _gate_last_move: String=""
var _gate_launch_formation: Array[int]=[]
var _gate_receipt_used:=false
var _gate_preview:=false
var _gate_launch_stage: Dictionary={}
var _gate_terminal_result: Dictionary={}
var _hold := false
var _max_ticks := MAX_TICKS
## Ô -> mã con đang đứng, -1 khi trống.
var _grid: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _first: PackedInt32Array = PackedInt32Array()
# Sự kiện đang dựng.
var _fx: Array = []
var _ev_kind := ""
var _ev_skill := ""
var _ev_target := -1


## Repeat-cast values before armor, target caps, counters and temporary effects.
static func skill_preview(unit: Dictionary) -> String:
	var skill: Dictionary = unit.get("skill", {})
	var kind: String = skill.get("kind", "")
	if not SKILL_KEYS.has(kind):
		return ""
	var values: Dictionary = SKILL_KEYS[kind].duplicate()
	values.merge(skill, true)
	var parts: Array[String] = []
	var tier := int(unit.skill_pm)
	for key: String in ["hit_pm", "heal_pm", "shield_pm"]:
		if values.has(key):
			var points := Fx.points(Fx.mul(Fx.mul(unit.power_m, values[key]), tier))
			var fmt: String = {"hit_pm":"Đòn %d", "heal_pm":"Hồi %d", "shield_pm":"Khiên %d"}[key]
			parts.append(OdLocale.text(fmt, points))
	if values.has("cut"):
		parts.append("−%d%% ATB" % (mini(1000, Fx.mul(values.cut, tier) if kind == "trick" else int(values.cut)) / 10))
	if values.has("gauge"):
		parts.append("+%d%% ATB" % (Fx.mul(values.gauge, tier) / 10))
	if kind == "brace": parts.append(OdLocale.text("Trụ %d nhịp", Fx.mul(values.duration_ticks,tier)))
	parts.append(OdLocale.text("%d lượt", skill.every))
	return " · ".join(parts)


static func create(stage_data: Dictionary, formation: Array[int], squad: Array[Dictionary], foe_pm: int) -> DogBattle:
	var error := check(stage_data, formation, squad, foe_pm)
	if error != "":
		push_error(error)
		return null
	_build_tables()
	var battle := DogBattle.new()
	battle._setup(stage_data, formation, squad, foe_pm)
	battle._expedition_live = stage_data.get("mode") == "expedition"
	return battle


func step() -> void:
	if outcome != "":
		return
	tick += 1
	for u in units:
		if u.hp > 0:
			u.gauge += u.speed
	# Các quân mới do lượt gọi đàn sinh ra chưa nhận thanh của tick này.
	for i: int in units.size():
		var u := units[i]
		if u.hp <= 0 or u.gauge < 1000:
			continue
		_turn(u)
		if not supply_intact.is_empty():
			_supply_resolve()
			if outcome != "": return
		elif not _hold and relay_carrier < 0 and paired_holders.is_empty():
			if _foe_alive == 0:
				_finish("won", "elimination")
				# This exact live step is the only Expedition terminal authority.
				# The shared _finish routine alone can never mint a receipt.
				if _expedition_live: _expedition_terminal_result = result()
				return
			if _ally_alive == 0:
				_finish("lost", "elimination")
				return
	if not paired_holders.is_empty():
		_resolve_pair_tick()
	if relay_carrier >= 0:
		_resolve_relay_tick()
	if _hold:
		_update_stakes()
	if outcome == "" and tick >= _max_ticks:
		_finish("lost", "timeout")


func run() -> Dictionary:
	while outcome == "":
		step()
	return result()


func result() -> Dictionary:
	var stats: Array[Dictionary] = []
	for u in _allies:
		stats.append({
			"id": u.roster_id, "unit": u.id, "damage": u.stat_damage, "taken": u.stat_taken,
			"healed": u.stat_healed, "shielded": u.stat_shielded, "gauge_given": u.stat_gauge_given,
			"gauge_cut": u.stat_gauge_cut, "set_value": u.stat_set,
		})
	var summary := {"outcome": outcome, "reason": reason, "ticks": tick, "units_left": _ally_alive, "stats": stats}
	if relay_carrier >= 0:
		summary.relay = {"carrier": relay_carrier, "visited": relay_next, "total": _route.size()}
	if not paired_holders.is_empty():
		summary.paired = {"holders":paired_holders.duplicate(), "ticks":paired_ticks, "needed":stage.paired_need_ticks}
	if not supply_intact.is_empty():
		var stolen := _supply_stolen()
		summary.supply = {"intact":supply_intact.size()-stolen.size(),"required":int(stage.supply.keep_min),"stolen_cells":stolen}
	if _gate_desired>=0: summary.gate_routes=gate_state()
	return summary


# --- Kiểm đầu vào và dựng trận ---

static func _is_int(value: Variant, low: int, high: int) -> bool:
	if value is int:
		return value >= low and value <= high
	# JSON trả mọi số thành float.
	if value is float:
		return value == floorf(value) and value >= low and value <= high
	return false


## Trả câu lỗi, rỗng khi đầu vào dùng được. create() gọi hàm này.
static func check(stage_data: Dictionary, formation: Array[int], squad: Array[Dictionary], foe_pm: int) -> String:
	return _check(stage_data, formation, squad, foe_pm, false)


## Render a setup grid for a valid authored relay even when the satchel is empty or
## occupied by a guest. A preview is terminal, never ticks and never pays a reward.
## Never mutates caller input and does not weaken create()'s live formation guard.
static func setup_view(stage_data: Dictionary, formation: Array[int], squad: Array[Dictionary], foe_pm: int) -> DogBattle:
	if stage_data.get("mode") == "expedition": return null
	if (stage_data.get("goal") not in ["relay","paired_repair"] and not stage_data.has("gate_routes")) or _check(stage_data, formation, squad, foe_pm, true) != "":
		return null
	_build_tables()
	var view := DogBattle.new()
	view._setup(stage_data, formation, squad, foe_pm)
	if view.relay_carrier >= 0 and squad[view.relay_carrier].loaned:
		view.relay_carrier = -1
	view._gate_preview=stage_data.has("gate_routes")
	view._finish("preview", "setup_only")
	return view


static func _check(stage_data: Dictionary, formation: Array[int], squad: Array[Dictionary], foe_pm: int, preview: bool) -> String:
	if not stage_data.has_all(["id", "goal", "foes"]):
		return "Màn thiếu id, goal hoặc foes."
	if not stage_data["goal"] is String or not GameData.GOALS.has(stage_data["goal"]):
		return "Mục tiêu màn không hợp lệ."
	if not _is_int(stage_data.get("max_ticks", MAX_TICKS), 1, 100000):
		return "max_ticks không hợp lệ."
	if foe_pm < 1 or foe_pm > 1000000:
		return "foe_pm ngoài khoảng."
	if squad.is_empty() or squad.size() > MAX_TEAM or formation.size() != squad.size():
		return "Đội phải có 1 tới 5 cún, mỗi con một ô."
	var hot: Variant = stage_data.get("hot_cells", [])
	if not hot is Array or hot.size() > CELLS:
		return "Danh sách ô nóng không hợp lệ."
	var seen_hot := 0
	for cell: Variant in hot:
		if not _is_int(cell, 0, CELLS - 1) or seen_hot & (1 << int(cell)):
			return "Ô nóng ngoài bàn hoặc trùng."
		seen_hot |= 1 << int(cell)
	var late_error := LateTerrain.check_stage(stage_data)
	if late_error != "":
		return late_error
	var supply_error := LateTerrain.check_supply(stage_data, GameData.data().foes.foes, true) if stage_data.goal == "supply_guard" else LateTerrain.check_supply(stage_data)
	if supply_error != "": return supply_error
	if stage_data.has("gate_routes"):
		var gate_error:=LateTerrain.check_gate_routes(stage_data,GameData.data().foes.foes,true)
		if gate_error!="": return gate_error
		if foe_pm!=6631: return "private M91 foe scale changed"
		for member: Dictionary in squad:
			if typeof(member.get("loaned"))!=TYPE_BOOL or member.loaned: return "route gates require owned cún"
	var pair_error := LateTerrain.check_pair(stage_data)
	if pair_error != "": return pair_error
	if stage_data.goal == "paired_repair":
		for cell: int in stage_data.paired_starts:
			var idx := formation.find(cell)
			if idx >= 0 and typeof(squad[idx].get("loaned")) != TYPE_BOOL:
				return "Không xác định được cún giữ đèn."
			if not preview and (idx < 0 or squad[idx].loaned):
				return "Đặt hai cún của bạn lên hai dấu đèn."
	var relay_error := LateTerrain.check_relay(stage_data)
	if relay_error != "":
		return relay_error
	if stage_data.goal == "relay":
		var carrier := formation.find(int(stage_data.relay.start))
		if carrier >= 0 and typeof(squad[carrier].get("loaned")) != TYPE_BOOL:
			return "Không xác định được cún mang thư."
		if not preview and (carrier < 0 or squad[carrier].loaned):
			return "Cần một cún của bạn đứng tại túi thư."
	var used := {}
	for cell in formation:
		if cell < 15 or cell >= CELLS or used.has(cell):
			return "Đội hình không hợp lệ."
		used[cell] = true
	var ids := {}
	for u in squad:
		if not u.get("id") is String or u["id"] == "" or ids.has(u["id"]):
			return "Mã cún thiếu hoặc trùng."
		ids[u["id"]] = true
		for limit: Array in _DOG_LIMITS:
			if not _is_int(u.get(limit[0]), limit[1], limit[2]):
				return "Chỉ số %s không hợp lệ cho %s." % [limit[0], u["id"]]
		if not ["", "canh", "chay", "san"].has(u.get("set4")):
			return "set4 không hợp lệ cho %s." % u["id"]
		# Khóa tùy chọn từ món ăn.
		if not _is_int(u.get("start_shield", 0), 0, 1000000) or not _is_int(u.get("first_skill_pm", 1000), 1000, 3000):
			return "Món ăn không hợp lệ cho %s." % u["id"]
		var skill: Variant = u.get("skill")
		if not skill is Dictionary or not KINDS.has(skill.get("kind", "")):
			return "Chiêu không hợp lệ cho %s." % u["id"]
		if skill.get("kind", "") != "":
			if not _is_int(skill.get("every"), 1, 100) or not _is_int(skill.get("first", 1), 1, 100):
				return "every/first của chiêu không hợp lệ cho %s." % u["id"]
			var keys: Dictionary = SKILL_KEYS[skill["kind"]]
			for key: String in keys:
				var value: Variant = skill.get(key, keys[key])
				if not value is bool and not _is_int(value, 0, 100000):
					return "Số %s của chiêu %s không hợp lệ." % [key, skill["kind"]]
	var foes: Variant = stage_data["foes"]
	if not foes is Array or foes.is_empty() or foes.size() > MAX_FOES:
		return "Danh sách quái không hợp lệ."
	for f: Variant in foes:
		if not f is Dictionary:
			return "Quái không hợp lệ."
		for limit: Array in _FOE_LIMITS:
			if not _is_int(f.get(limit[0]), limit[1], limit[2]):
				return "Chỉ số %s của quái không hợp lệ." % limit[0]
		if f.has("shell_plates") and (not _is_int(f.shell_plates, 1, 3) or f.get("shell") != true):
			return "Giáp nung cần 1–3 mảnh và quái có vỏ."
		if used.has(int(f["cell"])):
			return "Hai con trùng một ô."
		used[int(f["cell"])] = true
		if not ["near", "weak", "boss", "far"].has(f.get("pattern", "near")):
			return "pattern không hợp lệ."
	if stage_data.has("blocked_cells"):
		var walls: Variant = stage_data.blocked_cells
		if not walls is Array or walls.size() > 12: return "Danh sách bao thóc sai."
		var marked := {}
		for cell: Variant in walls:
			var supply_wall: bool = stage_data.goal == "supply_guard" and _is_int(cell,15,29) and int(cell) in stage_data.supply.cells
			if not _is_int(cell,0,29 if supply_wall else 14) or int(cell) in STAKE_CELLS or marked.has(int(cell)) or used.has(int(cell)):
				return "Bao thóc không được chặn cọc, chồng quân hoặc trùng."
			marked[int(cell)] = true
	if stage_data.has("split_rule"):
		var split: Dictionary = stage_data.split_rule
		var reserve: Variant = split.get("template")
		if not reserve is Dictionary or reserve.get("id","")!=split.foe or not reserve.get("pattern","near") in ["near","weak"]:
			return "Nguồn bào tử con sai."
		for limit: Array in _FOE_LIMITS:
			if limit[0]!="cell" and not _is_int(reserve.get(limit[0]),limit[1],limit[2]):
				return "Chỉ số bào tử con sai."
		if LateTerrain.final_split(stage_data):
			for foe: Dictionary in foes:
				if foe.get("id")==stage_data.split_actor and foe.get("pattern")!="boss":
					return "Hai pha chỉ dành cho trùm cuối."
	if stage_data.has("summon"):
		var rule: Variant = stage_data.summon
		if not rule is Dictionary or not rule.get("actor") is String or not rule.get("template") is Dictionary:
			return "Nguồn gọi đàn sai."
		var callers := 0
		for f: Dictionary in foes:
			if f.get("id") == rule.actor: callers += 1
		if callers != 1 or not _is_int(rule.get("attempt_actor_turn"),1,20) or not _is_int(rule.get("max_count"),1,2):
			return "Cần một chủ đàn và một nhịp gọi hợp lệ."
		var reserve: Dictionary = rule.template
		if reserve.get("id", "") == "" or reserve.get("id") != rule.get("foe") or reserve.get("id") == rule.actor:
			return "Mã quân tiếp viện sai."
		for limit: Array in _FOE_LIMITS:
			if limit[0] != "cell" and not _is_int(reserve.get(limit[0]),limit[1],limit[2]):
				return "Chỉ số quân tiếp viện sai."
		if not ["near","weak"].has(reserve.get("pattern","near")) or foes.size()+int(rule.max_count)>MAX_FOES:
			return "Kiểu/giới hạn quân tiếp viện sai."
		if not rule.get("candidate_cells") is Array or rule.candidate_cells.is_empty() or rule.candidate_cells.size() > 15:
			return "Danh sách ô gọi đàn sai."
		var checked := {}
		for cell: Variant in rule.candidate_cells:
			if not _is_int(cell,0,14) or checked.has(int(cell)): return "Ô tiếp viện sai hoặc trùng."
			checked[int(cell)] = true
	return ""


static func _build_tables() -> void:
	if not _dist.is_empty():
		return
	var dist := PackedInt32Array()
	dist.resize(CELLS * CELLS)
	var within := PackedInt64Array()
	within.resize(CELLS * _MAX_RANGE)
	for a in CELLS:
		for b in CELLS:
			var d := absi(a % COLS - b % COLS) + absi(a / COLS - b / COLS)
			dist[a * CELLS + b] = d
			for r in range(d, _MAX_RANGE):
				within[a * _MAX_RANGE + r] |= 1 << b
	_within = within
	_dist = dist


## The committed roster may be a proper ordered subset for this encounter only.
## Snapshot exactly the input units (including first-fight meals and ownership), not
## their mutated combat stats, and do not accept a setup preview or a side-mode build.
func restoration_ids() -> Array[String]:
	var ids: Array[String] = []
	for member in _restoration_squad: ids.append(member.id)
	return ids


func restoration_matches(canonical: Dictionary, expected: Array[Dictionary], pm: int) -> bool:
	if canonical.is_empty() or stage != canonical or _scale_foes != pm or _restoration_squad.is_empty():
		return false
	return _restoration_squad == expected


func restoration_formation() -> Array[int]:
	return _gate_launch_formation.duplicate() if _gate_desired>=0 else _supply_launch_formation.duplicate()


func supply_receipt_consumed() -> bool:
	return _supply_receipt_used


## Ephemeral exactly-once token for C15 terminal attempts only. It does not
## falsify terminal proof, alter the sim result, or become a saved field.
func consume_supply_receipt() -> bool:
	if stage.get("goal") != "supply_guard" or _supply_receipt_used or not restoration_finished(): return false
	_supply_receipt_used = true
	return true


func gate_receipt_consumed() -> bool:
	return _gate_receipt_used


func gate_launch_valid() -> bool:
	return _gate_desired>=0 and not _gate_preview and not _gate_launch_formation.is_empty() and stage==_gate_launch_stage and check(stage,_gate_launch_formation,_restoration_squad,_scale_foes)==""


func consume_gate_receipt() -> bool:
	if _gate_desired<0 or _gate_receipt_used or not restoration_finished(): return false
	_gate_receipt_used=true
	return true


func _gate_terminal_valid() -> bool:
	if _gate_terminal_result.is_empty() or result()!=_gate_terminal_result or not gate_launch_valid() or _gate_initial not in [0,1] or _gate_desired not in [0,1] or _max_ticks!=300 or tick>_max_ticks: return false
	var wanted:=_GATE_CELLS[_gate_desired]
	var opposite:=_GATE_CELLS[1-_gate_desired]
	if _grid[wanted]==-2 or (_gate_pending==-1 and _grid[opposite]!=-2) or (_gate_pending!=-1 and (_gate_pending!=opposite or _grid[opposite]==-2)): return false
	var allies:=0
	var foes:=0
	for u: DogUnit in units:
		if u.hp>0:
			if u.cell<0 or u.cell>=CELLS or _grid[u.cell]!=u.id: return false
			if u.is_foe: foes+=1
			else: allies+=1
	for cell: int in CELLS:
		var at:=_grid[cell]
		if at>=0 and (at>=units.size() or units[at].hp<=0 or units[at].cell!=cell): return false
		if at < -2 or (at==-2 and cell not in _GATE_CELLS): return false
	if allies!=_ally_alive or foes!=_foe_alive: return false
	if _foe_alive==0: return outcome=="won" and reason=="elimination"
	if _ally_alive==0: return outcome=="lost" and reason=="elimination"
	return outcome=="lost" and reason=="timeout" and tick==_max_ticks


func restoration_finished() -> bool:
	if tick <= 0 or outcome not in ["won","lost"]:
		return false
	if _gate_desired>=0: return _gate_terminal_valid()
	if stage.goal == "supply_guard":
		var spec: Variant = stage.get("supply")
		if not spec is Dictionary or not spec.get("cells") is Array or supply_intact.size()!=3 or _max_ticks!=300 or tick>_max_ticks: return false
		for cell: int in spec.cells:
			if not supply_intact.has(cell) or not supply_intact[cell] is bool or _grid[cell]!=-2: return false
		if _ally_alive<0 or _foe_alive<0: return false
		var live_allies := 0
		var live_foes := 0
		for u: DogUnit in units:
			if u.hp>0:
				if u.is_foe: live_foes+=1
				else: live_allies+=1
		if live_allies!=_ally_alive or live_foes!=_foe_alive: return false
		var intact := supply_intact.size()-_supply_stolen().size()
		if _ally_alive==0: return outcome=="lost" and reason=="allies_ko"
		if intact<int(spec.keep_min): return outcome=="lost" and reason=="supplies_lost"
		if _foe_alive==0: return outcome=="won" and reason=="supplies_secured" and supply_pending.is_empty()
		return outcome=="lost" and reason=="timeout" and tick==_max_ticks
	if stage.goal == "paired_repair":
		if paired_holders.size() != 2 or -1 in paired_holders: return false
		if outcome == "won":
			return reason == "paired_complete" and paired_ticks == stage.paired_need_ticks and _pair_clear()
		return (reason == "holder_ko" and (units[paired_holders[0]].hp <= 0 or units[paired_holders[1]].hp <= 0)) or (reason == "timeout" and tick >= _max_ticks)
	if stage.goal == "hold":
		var leader := "won" if hold_ms[0] > hold_ms[1] else "lost"
		return outcome == leader and ((reason == "hold-target" and maxi(hold_ms[0],hold_ms[1]) >= HOLD_MS) or (reason == "timeout" and tick*TICK_MS >= LIMIT_MS))
	if stage.goal == "relay":
		if relay_carrier < 0 or _route.is_empty(): return false
		if outcome == "won":
			return reason == "relay_delivered" and relay_next == _route.size() and units[relay_carrier].hp > 0
		return (reason == "relay_carrier_ko" and units[relay_carrier].hp <= 0) or (reason == "timeout" and tick >= _max_ticks)
	return stage.goal == "eliminate" and ((reason == "elimination" and ((_foe_alive == 0 and outcome == "won") or (_ally_alive == 0 and outcome == "lost"))) or (outcome == "lost" and reason == "timeout" and tick >= _max_ticks))


func started_with_squad(expected: Array[Dictionary]) -> bool:
	return not _challenge_start_squad.is_empty() and _challenge_start_squad == expected


## Validate a genuine terminal elimination from the original canonical mode
## snapshot. The Player supplies its *current* authoritative stage and squad.
## No proof for a mere preview, forced outcome, old wave, altered multiplier,
## borrowed/personal-vs-normalized build mismatch, or missing/forged unit.
func expedition_receipt_matches(expected: Dictionary, squad: Array[Dictionary]) -> bool:
	if not _expedition_live or expected.is_empty() or expected.get("mode") != "expedition" or expected.get("goal") != "eliminate" or stage != expected or _expedition_launch_stage != expected:
		return false
	if outcome != "won" or reason != "elimination" or tick <= 0 or tick > _max_ticks or _expedition_terminal_result.is_empty() or result() != _expedition_terminal_result:
		return false
	if _scale_foes != int(expected.get("foe_pm", 0)) or not started_with_squad(squad) or check(expected, _expedition_launch_formation, squad, _scale_foes) != "":
		return false
	if _max_ticks != int(expected.get("max_ticks", MAX_TICKS)) or not restoration_finished() or _grid.size() != CELLS:
		return false
	# Expedition v1 uses existing ordinary authored elimination foes only;
	# verify both launch-sized populations and actual terminal live counts.
	if units.size() != squad.size() + expected.foes.size() or _allies.size() != squad.size() or _foes.size() != expected.foes.size():
		return false
	var allies := 0
	var foes := 0
	for i: int in units.size():
		var u := units[i]
		if u == null or u.id != i or u.hp < 0 or u.hp > u.max_hp:
			return false
		if i < squad.size():
			if u.is_foe or u != _allies[i] or u.roster_id != squad[i].id or u.max_hp != int(squad[i].hp) or u.power_m != int(squad[i].power_m):
				return false
			if u.hp > 0: allies += 1
		else:
			var n := i - squad.size()
			var src: Dictionary = expected.foes[n]
			if not u.is_foe or u != _foes[n] or u.roster_id != src.id or u.max_hp != maxi(1, Fx.mul(int(src.hp), _scale_foes)) or u.power_m != maxi(1, Fx.mul(int(src.power) * Fx.ONE, _scale_foes)):
				return false
			if u.hp > 0: foes += 1
		if u.hp > 0 and (u.cell < 0 or u.cell >= CELLS or _grid[u.cell] != u.id):
			return false
	for cell: int in CELLS:
		var occupant := _grid[cell]
		if occupant >= 0 and (occupant >= units.size() or units[occupant].hp <= 0 or units[occupant].cell != cell):
			return false
		if occupant < -2 or (occupant == -2 and cell not in expected.get("blocked_cells", [])):
			return false
	return allies > 0 and allies == _ally_alive and foes == 0 and foes == _foe_alive


func _setup(stage_data: Dictionary, formation: Array[int], squad: Array[Dictionary], foe_pm: int) -> void:
	stage = stage_data.duplicate(true) if stage_data.has("gate_routes") or stage_data.get("mode") == "expedition" else stage_data
	_conceal_mask = LateTerrain.cell_mask(stage_data.get("conceal_cells", []))
	_scare_rule = stage_data.get("scare", {})
	_current_mask = LateTerrain.cell_mask(stage_data.get("current_cells", []))
	_cable_span = LateTerrain.cable_span(stage_data)
	for cell: int in stage_data.get("light_cells", []):
		_light_mask |= _within[cell * _MAX_RANGE + 1]
	for cell: int in stage_data.get("hot_cells", []):
		_hot_mask |= 1 << cell
	if stage_data.get("mode") in ["weekly", "expedition"]:
		_challenge_start_squad = squad.duplicate(true)
	if stage_data.get("mode") == "expedition":
		_expedition_launch_stage = stage_data.duplicate(true)
		_expedition_launch_formation.assign(formation)
	if stage_data.id is int and stage_data.id >= 79 and stage_data.id <= 91 and not stage_data.has("mode"):
		_restoration_squad = squad.duplicate(true)
		if stage_data.goal=="supply_guard": _supply_launch_formation.assign(formation)
		if stage_data.has("gate_routes"):
			_gate_launch_formation.assign(formation)
			_gate_launch_stage=stage_data.duplicate(true)
	_hold = stage_data["goal"] == "hold"
	if stage_data.goal == "paired_repair":
		_paired_plates.assign(stage_data.paired_plates)
		for cell: int in stage_data.paired_starts:
			var idx := formation.find(cell)
			paired_holders.append(idx if idx >= 0 and not squad[idx].loaned else -1)
	if stage_data["goal"] == "relay":
		relay_carrier = formation.find(int(stage_data.relay.start))
		_route.assign(stage_data.relay.waypoints)
	var range_penalty := int(stage_data.get("range_penalty", 0))
	_max_ticks = int(stage_data.get("max_ticks", MAX_TICKS))
	_grid.resize(CELLS)
	_grid.fill(-1)
	_scale_foes = foe_pm
	for cell: int in stage_data.get("blocked_cells", []):
		_grid[cell] = -2 # Khác cả quân thật (>=0) và ô trống (-1); chung một luật cho tất cả loại di chuyển.
	_queue.resize(CELLS)
	_first.resize(CELLS)
	for i in squad.size():
		var source: Dictionary = squad[i]
		var u := DogUnit.new()
		u.roster_id = source["id"]
		u.name = str(source.get("name", u.roster_id))
		u.art = str(source.get("art", ""))
		u.role = str(source.get("role", ""))
		u.max_hp = int(source["hp"])
		u.power_m = int(source["power_m"])
		u.speed = int(source["speed"])
		u.range = LateTerrain.effective_range(int(source["range"]), range_penalty)
		u.armor_pm = int(source["armor_pm"])
		u.skill_pm = int(source["skill_pm"])
		u.set4 = source["set4"]
		u.set_canh = u.set4 == "canh"
		u.set_san = u.set4 == "san"
		u.gauge = int(source["start_gauge"])
		u.shield = int(source.get("start_shield", 0))
		u.first_skill_pm = int(source.get("first_skill_pm", 1000))
		# Bộ Chạy Đồng đã nằm trong start_gauge do Progression tính.
		if u.set4 == "chay":
			u.stat_set = u.gauge
		_load_skill(u, source["skill"])
		u.cell = formation[i]
		_add(u, _allies)
	for source: Dictionary in stage_data["foes"]:
		_build_foe(source, int(source.cell))
	_ally_alive = _allies.size()
	_foe_alive = _foes.size()
	if stage_data.has("gate_routes"):
		var left:=_GATE_PLATES[0] in formation
		var right:=_GATE_PLATES[1] in formation
		_gate_initial=(0 if left else 1) if left!=right else (0 if stage_data.gate_routes.initial=="left" else 1)
		_gate_desired=_gate_initial
		_grid[_GATE_CELLS[1-_gate_desired]]=-2
	if stage_data.goal == "supply_guard":
		for cell: int in stage_data.supply.cells: supply_intact[cell] = true
		for foe: DogUnit in _foes:
			if foe.cell in stage_data.supply.raider_starts: supply_raider_ids.append(foe.id)
	if _hold:
		_assign_stakes(_allies)
		_assign_stakes(_foes)
	for cell in STAKE_CELLS:
		stakes.append({"cell": cell, "owner": null, "contested": false})


func _build_foe(source: Dictionary, cell: int) -> DogUnit:
	var u := DogUnit.new()
	u.is_foe = true
	u.facing = -1
	u.roster_id = str(source.get("id", ""))
	u.name = str(source.get("name", u.roster_id))
	u.art = str(source.get("art", ""))
	u.tag = str(source.get("tag", ""))
	u.pattern = source.get("pattern", "near")
	u.shell = u.tag == "shell" or source.get("shell", false) == true
	u.shell_plates = int(source.get("shell_plates", 0))
	u.prey_bite = u.tag == "rat" or u.tag == "toad"
	u.prey_bark = u.tag == "crow" or u.tag == "wisp"
	u.max_hp = maxi(1, Fx.mul(int(source["hp"]), _scale_foes))
	u.power_m = maxi(1, Fx.mul(int(source["power"]) * Fx.ONE, _scale_foes))
	u.speed = int(source["speed"])
	u.range = LateTerrain.effective_range(int(source["range"]), int(stage.get("range_penalty", 0)))
	u.cell = cell
	u.split_caster = stage.has("split_actor") and u.roster_id==stage.split_actor
	if u.split_caster and LateTerrain.final_split(stage): u.split_phase=1
	u.magnet_caster = stage.has("magnet_actor") and u.roster_id == stage.magnet_actor
	if stage.has("mirror_actor") and u.roster_id == stage.mirror_actor:
		u.mirror_side = int(stage.mirror_initial_side)
	u.gust_caster = stage.has("gust_actor") and u.roster_id == stage.gust_actor
	u.cable_caster = stage.has("cable_charge_actor") and u.roster_id == stage.cable_charge_actor
	u.net_caster = stage.has("net_charge_actor") and u.roster_id == stage.net_charge_actor
	u.summoner = stage.has("summon") and u.roster_id == stage.summon.actor
	_add(u, _foes)
	return u


func _add(u: DogUnit, team: Array[DogUnit]) -> void:
	u.id = units.size()
	u.hp = u.max_hp
	_grid[u.cell] = u.id
	units.append(u)
	team.append(u)


func _load_skill(u: DogUnit, data: Dictionary) -> void:
	u.skill = data.get("kind", "")
	u.kind = KINDS.find(u.skill)
	if u.kind == Kind.NONE:
		return
	var defaults: Dictionary = SKILL_KEYS[u.skill]
	var n := {}
	for key: String in defaults:
		n[key] = int(data.get(key, defaults[key]))
	u.every = int(data["every"])
	u.first = int(data.get("first", u.every))
	u.hit_pm = n.get("hit_pm", 0)
	u.cut = n.get("cut", 0)
	u.shield_pm = n.get("shield_pm", 0)
	u.self_pm = n.get("self_pm", 0)
	u.heal_pm = n.get("heal_pm", 0)
	u.need_pm = n.get("need_pm", 0)
	u.splash_pm = n.get("splash_pm", 0)
	u.fetch_pm = n.get("fetch_pm", 0)
	u.reach = n.get("reach", 0)
	u.gauge_gain = n.get("gauge", 0)
	u.turns = n.get("turns", 0)
	u.targets = n.get("targets", 0)
	u.kill_gauge = n.get("kill_gauge", 0)
	u.kill_any = n.get("kill_any", 0) != 0
	u.draws = n.get("draws", 0) != 0
	u.below_pm = n.get("below_pm", 0)
	u.duration_ticks = n.get("duration_ticks", 0)
	u.new_mark_pm = n.get("mark_pm", 0)


## Cánh trái/phải lúc dàn trận quyết định con nào tới cọc nào; năm con thì chia 2-1-2 như bản web.
func _assign_stakes(team: Array[DogUnit]) -> void:
	var flank := team.duplicate()
	flank.sort_custom(func(a: DogUnit, b: DogUnit) -> bool:
		if a.cell % COLS != b.cell % COLS:
			return a.cell % COLS < b.cell % COLS
		return a.id < b.id)
	var n := flank.size()
	for i in n:
		flank[i].stake = STAKE_CELLS[(2 * i + 1) * 3 / (2 * n)]


func _finish(new_outcome: String, new_reason: String) -> void:
	outcome = new_outcome
	reason = new_reason
	if _gate_desired>=0 and not _gate_preview and tick>0: _gate_terminal_result=result()


func _update_stakes() -> void:
	var held_ally := 0
	var held_foe := 0
	for stake in stakes:
		var mask := _within[int(stake["cell"]) * _MAX_RANGE + 1]
		var ally := false
		var foe := false
		for u in units:
			if u.hp > 0 and mask & (1 << u.cell):
				if u.is_foe:
					foe = true
				else:
					ally = true
		stake["contested"] = ally and foe
		if ally != foe:
			stake["owner"] = "ally" if ally else "foe"
		if not stake["contested"] and stake["owner"] != null:
			if stake["owner"] == "ally":
				held_ally += 1
			else:
				held_foe += 1
	if held_ally >= 2:
		hold_ms[0] = mini(HOLD_MS, hold_ms[0] + TICK_MS)
	if held_foe >= 2:
		hold_ms[1] = mini(HOLD_MS, hold_ms[1] + TICK_MS)
	# Chỉ cún giữ nhiều hơn mới là thắng; hòa tính là thua.
	var leader := "won" if hold_ms[0] > hold_ms[1] else "lost"
	if hold_ms[0] >= HOLD_MS or hold_ms[1] >= HOLD_MS:
		_finish(leader, "hold-target")
	elif tick * TICK_MS >= LIMIT_MS:
		_finish(leader, "timeout")


# --- Một lượt ---

func _turn(u: DogUnit) -> void:
	if _gate_desired>=0:
		_gate_actor=u.id
		_gate_turn_start=u.cell
		_gate_last_move=""
	u.gauge -= 1000
	u.acts += 1
	u.cuts = 0
	if u.mark_turns > 0:
		u.mark_turns -= 1
	if record_events:
		_fx = []
		_ev_kind = "wait"
		_ev_skill = ""
		_ev_target = -1
	if u.is_foe:
		if u.id in supply_raider_ids:
			_supply_raider_turn(u)
		else:
			_foe_turn(u)
		# Kéo chú ý hết sau lượt kế, đánh được hay không.
		if u.focus >= 0:
			_set_focus(u, -1)
	elif u.id in paired_holders:
		_pair_turn(u)
	elif not paired_holders.is_empty() and _foe_alive == 0:
		_pair_postwipe_helper(u)
	elif u.id == relay_carrier:
		_relay_turn(u)
	else:
		var before_cell := u.cell
		var before_foes := _foe_alive
		u.charge += 1
		var used := false
		var yielded := false
		if relay_carrier >= 0 and _foe_alive == 0:
			var plan := _relay_postwipe_plan()
			if plan.x == u.cell and plan.y >= 0:
				_move(u,plan.y,"move")
				_ev_kind = "move"
				if record_events: _fx.back()["source"] = "relay_yield"
				yielded = true
			# A guard/zoom can park directly on the destination before its next
			# action. Stationary support still runs when not assigned a move.
		if not yielded and u.kind != Kind.NONE and u.charge >= (u.every if u.skill_used else u.first):
			var plain_pm := u.skill_pm
			if not u.skill_used and u.kind != Kind.BRACE: # protection duration is fixed per tier
				u.skill_pm = Fx.mul(plain_pm, u.first_skill_pm)
			used = _use_skill(u)
			if u.kind == Kind.BRACE: u.charge = 0 # every fourth turn, success or otherwise
			u.skill_pm = plain_pm
		if used:
			u.charge = 0
			u.skill_used = true
			_ev_kind = "skill"
			_ev_skill = u.skill
		elif not yielded:
			var t := _pick(u)
			if t != null:
				_basic_attack(u, t, Fx.ONE)
			else:
				_advance(u)
				if relay_carrier >= 0 and _foe_alive == 0 and before_cell == u.cell and _relay_strict.has(u.cell):
					_move(u,int(_relay_strict[u.cell]),"move")
					_ev_kind = "move"
					if record_events: _fx.back()["source"] = "relay_yield"
		# After a knockout, take one step toward the nearest reachable fight.
		# Never chain attacks, abandon a stake or double-move after a leap.
		var clear_sight := _conceal_mask == 0 and int(stage.get("range_penalty", 0)) == 0
		if clear_sight and not _hold and _foe_alive > 0 and _foe_alive < before_foes and u.cell == before_cell and _pick(u) == null:
			var action := _ev_kind
			_advance(u)
			_ev_kind = action
			if record_events and u.cell != before_cell:
				_fx.back()["source"] = "assist"
	# Gạch nóng tính sau lượt thật, trên ô kết lượt. Không có lượt phụ và không nhân với tốc độ UI.
	if _hot_mask & (1 << u.cell) and (_hold or relay_carrier >= 0 or not paired_holders.is_empty() or (_ally_alive > 0 and _foe_alive > 0)):
		_kiln_heat(u)
	if _current_mask & (1 << u.cell) and u.hp > 0 and _ally_alive > 0 and (_foe_alive > 0 or relay_carrier >= 0 or not paired_holders.is_empty()):
		# One cell per actor turn; never chain through the next arrow, displace another unit or walk off board.
		var next := u.cell - COLS
		if next >= 0 and _grid[next] == -1 and not (u.is_foe and u.roster_id == "bo-beo" and u.cell in STAKE_CELLS):
			_move(u, next, "push")
			if record_events: _fx.back()["source"] = "current"
	if not supply_pending.is_empty(): _supply_cancel_invalid()
	if _gate_desired>=0: _gate_after_turn(u)
	if record_events:
		events.append({"tick": tick, "actor": u.id, "kind": _ev_kind, "skill": _ev_skill, "target": _ev_target, "effects": _fx})


## Snapshot only, never expose a mutable gate array or write a save/proof.
func gate_state() -> Dictionary:
	if _gate_desired<0: return {}
	return {"desired":_gate_desired,"open":[_grid[_GATE_CELLS[0]]!=-2,_grid[_GATE_CELLS[1]]!=-2],"pending":_gate_pending,"initial":_gate_initial}


## Test whether the still-live actor can reach a cardinal neighbor of any live
## opponent through actual empty cells. Own start counts; all other occupied
## cells are obstacles. Independent of movement tie-break, attack range or LOS.
func _gate_reaches_opponent(u: DogUnit, extra_wall: int) -> bool:
	var seen:=1<<u.cell
	var queue: Array[int]=[u.cell]
	var index:=0
	while index<queue.size():
		var at:=queue[index]
		index+=1
		for near: int in [at-COLS,at-1,at+1,at+COLS]:
			if LateTerrain.distance(at,near)!=1 or near==extra_wall: continue
			var occupant:=_grid[near]
			if occupant>=0:
				if units[occupant].hp>0 and units[occupant].is_foe!=u.is_foe: return true
			elif occupant==-1 and not (seen&(1<<near)):
				seen|=1<<near
				queue.append(near)
	return false


## Stable unit ID order. Only defer when closing this vacant gate would remove
## every previously reachable opponent-adjacent cell, not when already isolated.
func _gate_protected_actor(cell: int) -> int:
	for u: DogUnit in units:
		if u.hp>0 and not _gate_reaches_opponent(u,cell) and _gate_reaches_opponent(u,-1): return u.id
	return -1


## Reconcile once after the actual actor completes all usual effects, before
## its (single) event is appended. Never use _fx to decide: record-off is exact.
func _gate_after_turn(u: DogUnit) -> void:
	if not u.is_foe and u.hp>0 and u.cell!=_gate_turn_start and _gate_last_move=="move":
		var side:=_GATE_PLATES.find(u.cell)
		if side>=0 and side!=_gate_desired:
			_effect(u.id,"gate_select",side,_GATE_CELLS[_gate_desired],_GATE_CELLS[side])
			_gate_desired=side
			if _gate_pending==_GATE_CELLS[side]:
				_effect(u.id,"gate_cancel_defer",0,_gate_pending,-1)
				_gate_pending=-1
	var wanted:=_GATE_CELLS[_gate_desired]
	var opposite:=_GATE_CELLS[1-_gate_desired]
	# Open first so the board never passes through a both-closed state.
	if _grid[wanted]==-2:
		_grid[wanted]=-1
		_effect(u.id,"gate_open",0,wanted,-1)
	if _grid[opposite]!=-2:
		var who:=_grid[opposite]
		var cause:=0
		if who==-1:
			who=_gate_protected_actor(opposite)
			cause=1
		if who>=0:
			if _gate_pending!=opposite:
				_gate_pending=opposite
				_effect(who,"gate_defer",cause,opposite,-1)
		else:
			_grid[opposite]=-2
			_gate_pending=-1
			_effect(u.id,"gate_close",0,opposite,-1)
	_gate_actor=-1
	_gate_turn_start=-1
	_gate_last_move=""


## A designated raider can spend its own earned action warning or stealing,
## never both. Any nearby live dog contests the attempt and forces stock combat.
func _supply_contested(u: DogUnit) -> bool:
	for ally: DogUnit in _allies:
		if ally.hp > 0 and LateTerrain.distance(u.cell,ally.cell) == 1: return true
	return false


func _supply_cancel(u_id: int) -> void:
	if not supply_pending.has(u_id): return
	var cell: int = supply_pending[u_id]
	supply_pending.erase(u_id)
	_effect(u_id,"supply_cancel",0,cell,-1)


func _supply_can_warn(u: DogUnit, cell: int) -> bool:
	return u.hp > 0 and supply_intact.get(cell,false) and LateTerrain.distance(u.cell,cell) == 1 and not _supply_contested(u)


## Called once at the completed action boundary, following all stock changes,
## before the same actor's event is published. Independent of recording mode.
func _supply_cancel_invalid() -> void:
	for id: int in supply_raider_ids:
		if supply_pending.has(id) and not _supply_can_warn(units[id],supply_pending[id]):
			_supply_cancel(id)


## Return [crate,first step] using one real-grid BFS, shortest distance, lower
## crate cell tie-break, then stock foe direction +row,left,right,-row.
func _supply_path(u: DogUnit) -> Vector2i:
	var dist := PackedInt32Array()
	dist.resize(CELLS)
	dist.fill(-1)
	dist[u.cell] = 0
	var q: Array[int] = [u.cell]
	_first[0] = -1
	var index := 0
	var best := CELLS + 1
	var target := -1
	var step_to := -1
	while index < q.size():
		var at := q[index]
		var first := _first[index]
		index += 1
		var cost := dist[at]
		if cost > best: break
		for cell: int in [at+COLS,at-1,at+1,at-COLS]:
			if not LateTerrain.valid_cell(cell) or LateTerrain.distance(at,cell) != 1: continue
			if supply_intact.get(cell,false) and (cost < best or (cost == best and cell < target)):
				best = cost
				target = cell
				step_to = first
			if _grid[cell] != -1 or dist[cell] >= 0: continue
			dist[cell] = cost + 1
			_first[q.size()] = cell if first < 0 else first
			q.append(cell)
	return Vector2i(target,step_to)


func _supply_raider_turn(u: DogUnit) -> void:
	if _supply_contested(u):
		_supply_cancel(u.id)
		_foe_turn(u)
		return
	if supply_pending.has(u.id):
		var pending: int = supply_pending[u.id]
		if _supply_can_warn(u,pending):
			supply_intact[pending] = false
			supply_pending.erase(u.id)
			_ev_kind = "supply_steal"
			_effect(u.id,"supply_steal",0,pending,-1)
			return
		_supply_cancel(u.id)
	var path := _supply_path(u)
	if path.x < 0:
		_foe_turn(u)
	elif path.y >= 0:
		_move(u,path.y,"move")
		_ev_kind = "move"
		if record_events: _fx.back()["source"] = "supply_approach"
	elif _supply_can_warn(u,path.x):
		supply_pending[u.id] = path.x
		_ev_kind = "supply_warn"
		_effect(u.id,"supply_warn",0,path.x,-1)
	else:
		_foe_turn(u)


func _supply_stolen() -> Array[int]:
	var stolen: Array[int] = []
	for cell: int in supply_intact:
		if not supply_intact[cell]: stolen.append(cell)
	stolen.sort()
	return stolen


## Only after a completed actor action; last eligible tick can win before timeout.
func _supply_resolve() -> void:
	if _ally_alive == 0:
		_finish("lost","allies_ko")
	elif supply_intact.size() - _supply_stolen().size() < int(stage.supply.keep_min):
		_finish("lost","supplies_lost")
	elif _foe_alive == 0:
		_finish("won","supplies_secured")


## Every holder gets one ordinary ATB action, never an extra path step, teleport,
## assist or moving attack. A reachable plate is the first choice; if blocked,
## fight a target in range. On the plate attacks are stationary.
func _pair_turn(u: DogUnit) -> void:
	var p := _paired_plates[paired_holders.find(u.id)]
	if u.cell != p:
		var next := _path(u, 1 << p)
		if next >= 0:
			_move(u,next,"move")
			_ev_kind = "move"
			if record_events: _fx.back()["source"] = "paired_approach"
			return
	var target := _pick(u)
	if target != null: _basic_attack(u,target,Fx.ONE)


## On an empty battlefield, give way only if one runner has no available path.
## Choose a legal cardinal neighbour which reduces occupied cost without parking
## on either repair plate. Never move an actor on someone else's action.
func _pair_postwipe_helper(u: DogUnit) -> void:
	var best := -1
	var gain := 0
	for i in 2:
		var holder := units[paired_holders[i]]
		var goal := 1 << _paired_plates[i]
		if holder.cell == _paired_plates[i] or _path(holder,goal) >= 0: continue
		var old := _relay_route_cost(holder.cell,goal,-1,-1)
		for to: int in [u.cell+COLS,u.cell-1,u.cell+1,u.cell-COLS]:
			if not LateTerrain.valid_cell(to) or LateTerrain.distance(u.cell,to) != 1 or _grid[to] != -1 or to in _paired_plates: continue
			var next := _relay_route_cost(holder.cell,goal,u.cell,to)
			if old-next > gain:
				gain = old-next
				best = to
	if best >= 0:
		_move(u,best,"move")
		_ev_kind = "move"
		if record_events: _fx.back()["source"] = "paired_yield"


func _pair_clear() -> bool:
	for i in 2:
		var holder := units[paired_holders[i]]
		if holder.hp <= 0 or holder.cell != _paired_plates[i]: return false
		for foe in _foes:
			if foe.hp > 0 and LateTerrain.distance(foe.cell,holder.cell) == 1: return false
	return true


func _resolve_pair_tick() -> void:
	for id in paired_holders:
		if units[id].hp <= 0:
			paired_ticks = 0
			_finish("lost","holder_ko")
			return
	paired_ticks = paired_ticks + 1 if _pair_clear() else 0
	if paired_ticks >= stage.paired_need_ticks: _finish("won","paired_complete")


## A carrier spends the entire turn on its route, including a wait if dynamically blocked.
## Even skills which would ordinarily leap/zoom, or a pending assist, do not take this turn.
func _relay_turn(u: DogUnit) -> void:
	var target := _route[relay_next]
	var goal_mask := 1 << target
	if u.cell == target:
		# Forcibly pushed onto an undelivered marker: leave via the first legal cardinal
		# neighbour, then return under the normal voluntary rule on another full action.
		goal_mask = _within[u.cell * _MAX_RANGE + 1] & ~(1 << target)
	var step_to := _path(u, goal_mask)
	if step_to < 0:
		return
	_move(u, step_to, "move")
	_ev_kind = "move"
	if record_events:
		_fx.back()["source"] = "relay"
	if step_to == target:
		_committed_destination = target


## Post-wipe only; a cached deterministic request, not a movement scheduler.
## Find a cheapest terrain path (first minimize occupied tiles, then distance).
## If its first blocker cannot step aside, relay a vacancy along a chain of
## off-route allies. The ally beside the vacancy takes one step on its own ATB.
## No formation-state search: ≤4 allies × 4 neighbours, 30 cells per route;
## on a strict local plateau one more 30-cell route and a 30-cell vacancy BFS.
func _relay_postwipe_plan() -> Vector2i:
	var carrier := units[relay_carrier]
	var target := _route[relay_next]
	var key := str(target,":",_committed_destination,":",_grid,":",carrier.cell)
	if key == _relay_yield_key: return _relay_yield_move
	_relay_yield_key = key
	_relay_yield_move = Vector2i(-1,-1)
	_relay_plateau = false
	_relay_strict.clear()
	if carrier.hp <= 0 or (_committed_destination == target and carrier.cell == target):
		return _relay_yield_move
	var goal := 1 << target
	if carrier.cell == target: goal = _within[target * _MAX_RANGE + 1] & ~(1 << target)
	if _path(carrier,goal)>=0: return _relay_yield_move
	# Keep the earlier single-step rule and its action order for layouts where
	# a strictly improving move exists. A neutral vacancy chain is the fallback.
	var origin_cost := _relay_route_cost(carrier.cell,goal,-1,-1)
	for ally: DogUnit in _allies:
		if ally.hp<=0 or ally==carrier: continue
		var lowest:=origin_cost
		for p: int in [ally.cell-COLS,ally.cell-1,ally.cell+1,ally.cell+COLS]:
			if not LateTerrain.valid_cell(p) or LateTerrain.distance(ally.cell,p)!=1 or _grid[p]!=-1: continue
			var candidate:=_relay_route_cost(carrier.cell,goal,ally.cell,p)
			if candidate<lowest:
				lowest=candidate
				_relay_strict[ally.cell]=p
	if not _relay_strict.is_empty(): return _relay_yield_move
	_relay_plateau = true
	var previous := PackedInt32Array()
	previous.resize(CELLS)
	previous.fill(-1)
	var end := _relay_route_search(carrier.cell,goal,previous)
	if end<0: return _relay_yield_move
	var route: Array[int] = []
	var mask := 1 << carrier.cell
	while end != carrier.cell:
		route.push_front(end)
		mask |= 1 << end
		end = previous[end]
	for block: int in route:
		if _grid[block]<0: continue
		var queue: Array[int] = [block]
		var seen := mask
		var head := 0
		while head<queue.size():
			var here := queue[head]; head += 1
			for p: int in [here-COLS,here-1,here+1,here+COLS]:
				if not LateTerrain.valid_cell(p) or LateTerrain.distance(here,p)!=1 or (seen & (1<<p)) or _grid[p]==-2: continue
				seen |= 1<<p
				if _grid[p]==-1:
					_relay_yield_move=Vector2i(here,p)
					return _relay_yield_move
				queue.append(p)
	return _relay_yield_move


func _relay_route_search(origin: int, goal: int, previous: PackedInt32Array) -> int:
	const INF := 100000
	var cost := PackedInt32Array()
	cost.resize(CELLS);cost.fill(INF);cost[origin]=0
	var settled:=0
	for iteration in CELLS:
		var here := -1; var best := INF
		for i in CELLS:
			if not (settled & (1<<i)) and cost[i]<best: here=i;best=cost[i]
		if here<0: break
		if goal & (1<<here): return here
		settled |= 1<<here
		for p: int in [here-COLS,here-1,here+1,here+COLS]:
			if not LateTerrain.valid_cell(p) or LateTerrain.distance(here,p)!=1 or _grid[p]==-2: continue
			var trial := best+1+(CELLS if _grid[p]>=0 else 0)
			if trial<cost[p]: cost[p]=trial;previous[p]=here
	return -1


## Finite 5×6 cost: first minimize live blockers, then cardinal distance. An occupied
## goal is also a blocker. Substitute one trial position without mutating grid/state.
func _relay_route_cost(origin: int, goal: int, vacated: int, parked: int) -> int:
	const INF := 100000
	var cost := PackedInt32Array()
	cost.resize(CELLS)
	cost.fill(INF)
	cost[origin] = 0
	var settled := 0
	for iteration in CELLS:
		var here := -1
		var lowest := INF
		for i in CELLS:
			if not (settled & (1 << i)) and cost[i] < lowest:
				lowest = cost[i]
				here = i
		if here < 0: break
		if goal & (1 << here): return lowest
		settled |= 1 << here
		for p: int in [here - COLS, here - 1, here + 1, here + COLS]:
			if not LateTerrain.valid_cell(p) or LateTerrain.distance(here, p) != 1 or _grid[p] == -2:
				continue
			var occupied := p == parked or (_grid[p] >= 0 and p != vacated)
			cost[p] = mini(cost[p], lowest + 1 + (CELLS if occupied else 0))
	return INF


func _resolve_relay_tick() -> void:
	# Every unit with a due action and its terrain effects has finished. Thus a same-tick
	# knock-out beats arrival; a genuine final arrival beats the inclusive timeout.
	var carrier := units[relay_carrier]
	if carrier.hp <= 0:
		_finish("lost", "relay_carrier_ko")
	elif _committed_destination == _route[relay_next] and carrier.cell == _committed_destination:
		relay_next += 1
		if relay_next == _route.size():
			_finish("won", "relay_delivered")
	_committed_destination = -1


func _foe_turn(u: DogUnit) -> void:
	if u.split_caster and not u.split_used:
		var rule: Dictionary = stage.split_rule
		if u.split_armed or (u.split_phase==1 and u.hp*1000 <= u.max_hp*int(rule.trigger_hp_pm)) or (u.split_phase==0 and u.acts==int(rule.get("warn_actor_turn",-1))):
			if _ally_alive > 0 and _foe_alive > 0: _split_turn(u)
			return
	if u.magnet_caster and (u.magnet_armed or u.acts % 4 == 1):
		if _ally_alive > 0 and _foe_alive > 0: _magnet_turn(u)
		return
	if u.mirror_side != 0 and (u.mirror_pending != 0 or u.acts % 4 == 1):
		if _ally_alive > 0 and _foe_alive > 0: _mirror_turn(u)
		return
	if u.gust_caster and (u.gust_index >= 0 or u.acts % 4 == 1):
		if _ally_alive > 0 and _foe_alive > 0: _gust_turn(u)
		return
	if u.cable_caster and (u.cable_armed or u.acts % 4 == 1):
		_cable_turn(u)
		return
	if u.net_caster and (u.net_column >= 0 or u.acts % 4 == 1):
		_net_charge_turn(u)
		return
	if u.summoner and not _called_pack and u.acts == int(stage.summon.attempt_actor_turn):
		_called_pack = true
		_ev_kind = "summon"
		var count := 0
		for cell: int in stage.summon.candidate_cells:
			if _grid[cell] != -1: continue
			var recruit := _build_foe(stage.summon.template, cell)
			_foe_alive += 1
			_effect(recruit.id, "spawn", recruit.max_hp, -1, cell)
			count += 1
			if count >= int(stage.summon.max_count): break
		return
	if not _scare_rule.is_empty() and LateTerrain.scare_due(_scare_rule, u):
		_scare(u)
		return
	var t := _pick(u)
	if u.focus >= 0:
		var wanted := units[u.focus]
		if wanted.hp > 0 and _dist[u.cell * CELLS + wanted.cell] <= u.range and _can_see(u, wanted):
			t = wanted
	if t == null:
		_advance(u)
		return
	var boss := u.pattern == "boss" and not u.net_caster and not u.cable_caster and not u.gust_caster and u.mirror_side == 0 and not u.magnet_caster and not u.split_caster
	if boss and not u.windup and u.acts % 3 == 0:
		u.windup = true
		_ev_kind = "windup"
		_ev_target = t.id
		return
	if boss and u.windup:
		u.windup = false
		var centre := t.cell
		_face(u, centre)
		_hit(u, t, Fx.ONE, false)
		for v in _allies:
			if v != t and v.hp > 0 and _dist[centre * CELLS + v.cell] == 1:
				_hit(u, v, SWEEP_SIDE_PM, false)
		_ev_kind = "sweep"
		_ev_target = t.id
		return
	# The final broodmother gives up her mirror and charged attacks after the hatch.
	# Keep the ordinary-foe cadence everywhere else, including stage 76.
	var charged := not boss and u.split_phase != 2 and u.acts % 3 == 1
	_basic_attack(u, t, FOE_SPECIAL_PM if charged else Fx.ONE)


## Telegraph on one actor turn and resolve on the next even if the chosen column is now empty.
## Most occupied column; tie -> nearest to the eel, then left. Never re-target mid-charge.
func _net_charge_turn(u: DogUnit) -> void:
	if u.net_column < 0:
		var counts: Array[int] = [0, 0, 0, 0, 0]
		for ally in _allies:
			if ally.hp > 0: counts[ally.cell % COLS] += 1
		var best := -1
		for col: int in COLS:
			if counts[col] == 0: continue
			if best < 0 or counts[col] > counts[best] or (counts[col] == counts[best] and absi(col - u.cell % COLS) < absi(best - u.cell % COLS)):
				best = col
		if best < 0: return
		u.net_column = best
		_ev_kind = "net_warn"
		_effect(u.id, "net_column", 0, -1, best)
		return
	var locked := u.net_column
	u.net_column = -1
	_ev_kind = "net_surge"
	_effect(u.id, "net_column", 0, locked, -1)
	for ally in _allies:
		if ally.hp > 0 and ally.cell % COLS == locked:
			if _ev_target < 0: _ev_target = ally.id
			_hit(u, ally, FOE_SPECIAL_PM, false)
	# Surf to the foot of the marked column without occupying another unit/obstacle.
	# If there's no landing slot, the wake still traverses the marked column.
	if _ally_alive > 0:
		for row_index: int in range(ROWS - 1, -1, -1):
			var cell := row_index * COLS + locked
			if cell == u.cell: break
			if _grid[cell] == -1:
				_move(u, cell, "move")
				if record_events: _fx.back()["source"] = "net_surge"
				break


## One warning turn, next actor turn resolves this authored span even if it is empty.
## No teleport, pull or retarget; the two outer columns remain safe from this cable.
func _cable_turn(u: DogUnit) -> void:
	if not u.cable_armed:
		u.cable_armed = true
		_ev_kind = "cable_warn"
		_effect(u.id, "cable_armed", 0, 0, 1)
		return
	u.cable_armed = false
	_ev_kind = "cable_strike"
	_effect(u.id, "cable_armed", 0, 1, 0)
	for ally in _allies:
		if ally.hp > 0 and ally.cell in _cable_span:
			if _ev_target < 0: _ev_target = ally.id
			_hit(u, ally, FOE_SPECIAL_PM, false)


## Fixed row/direction warning for one actor turn. The release samples actual living
## occupants and occupancy before ANY hit/push, preventing chain pushes into vacated cells.
func _gust_turn(u: DogUnit) -> void:
	var pattern: Array = stage.gust_pattern
	if u.gust_index < 0:
		u.gust_index = u.gust_next
		u.gust_next = (u.gust_next + 1) % pattern.size()
		_ev_kind = "gust_warn"
		_effect(u.id, "gust_index", 0, -1, u.gust_index)
		return
	var locked := u.gust_index
	u.gust_index = -1
	_ev_kind = "gust_release"
	_effect(u.id, "gust_index", 0, locked, -1)
	var row := int(pattern[locked].row)
	var direction := int(pattern[locked].direction)
	var victims: Array[DogUnit] = []
	var destinations: Dictionary = {}
	for ally in _allies:
		if ally.hp <= 0 or ally.cell / COLS != row: continue
		victims.append(ally)
		var next_col := ally.cell % COLS + direction
		if next_col >= 0 and next_col < COLS:
			var dest := ally.cell + direction
			if _grid[dest] == -1: destinations[ally.id] = dest
	if u.pattern == "boss":
		for ally: DogUnit in victims:
			if _ev_target < 0: _ev_target = ally.id
			_hit(u, ally, Fx.ONE, false)
	if _ally_alive == 0 or _foe_alive == 0: return
	for ally: DogUnit in victims:
		if ally.hp <= 0 or not destinations.has(ally.id): continue
		var dest: int = destinations[ally.id]
		if _grid[dest] != -1: continue
		if _ev_target < 0: _ev_target = ally.id
		if _consume_brace(ally,"gust"): continue
		_move(ally, dest, "push")
		if record_events: _fx.back()["source"] = "gust"


## One turn of warning, then rotate only to the locked opposing world side.
## The old plate remains active throughout warning; no added damage or movement on either turn.
func _mirror_turn(u: DogUnit) -> void:
	if u.mirror_pending == 0:
		u.mirror_pending = -u.mirror_side
		_ev_kind = "mirror_warn"
		_effect(u.id,"mirror_pending",0,0,u.mirror_pending)
		return
	var before := u.mirror_side
	var into := u.mirror_pending
	u.mirror_side = into
	u.mirror_pending = 0
	_ev_kind = "mirror_rotate"
	_effect(u.id,"mirror_side",0,before,into)
	_effect(u.id,"mirror_pending",0,into,0)


## Fixed anchor, one warning turn then pull. Use the occupancy snapshot, closest
## eligible dog first (stable id for ties), one reserved free destination per dog.
func _magnet_turn(u: DogUnit) -> void:
	if not u.magnet_armed:
		u.magnet_armed = true
		_ev_kind = "magnet_warn"
		_effect(u.id,"magnet_armed",0,0,1)
		return
	u.magnet_armed = false
	_ev_kind = "magnet_release"
	_effect(u.id,"magnet_armed",0,1,0)
	var anchor := int(stage.magnet_anchor)
	var radius := int(stage.magnet_radius)
	var snapshot := _grid.duplicate()
	var victims: Array[DogUnit] = []
	for dog in _allies:
		var distance := LateTerrain.distance(dog.cell,anchor)
		if dog.hp > 0 and distance > 0 and distance <= radius: victims.append(dog)
	victims.sort_custom(func(a: DogUnit,b: DogUnit)->bool:
		var da := LateTerrain.distance(a.cell,anchor)
		var db := LateTerrain.distance(b.cell,anchor)
		return a.id < b.id if da == db else da < db)
	var reserved := {}
	for dog: DogUnit in victims:
		for dest: int in LateTerrain.magnet_steps(dog.cell,anchor):
			if snapshot[dest] != -1 or reserved.has(dest) or _grid[dest] != -1: continue
			if _consume_brace(dog,"magnet"): break
			reserved[dest] = true
			if _ev_target < 0: _ev_target = dog.id
			_move(dog,dest,"push")
			if record_events: _fx.back()["source"] = "magnet"
			break


## Fixed authored candidates; one warning turn then spawn in source order only on
## cells free at release. Even blocked-all consumes this single attempt.
func _split_turn(u: DogUnit) -> void:
	if not u.split_armed:
		_ev_kind = "split_warn"
		if u.split_phase==1:
			u.split_phase=2
			_effect(u.id,"split_phase",0,1,2)
			if u.mirror_pending!=0:
				_effect(u.id,"mirror_pending",0,u.mirror_pending,0)
				u.mirror_pending=0
			if u.mirror_side!=0:
				_effect(u.id,"mirror_side",0,u.mirror_side,0)
				u.mirror_side=0
		u.split_armed=true
		_effect(u.id,"split_armed",0,0,1)
		return
	u.split_armed=false
	u.split_used=true
	_ev_kind = "split_release"
	_effect(u.id,"split_armed",0,1,0)
	var count := 0
	for cell: int in stage.split_rule.candidate_cells:
		if _grid[cell]!=-1: continue
		var recruit := _build_foe(stage.split_rule.template,cell)
		_foe_alive+=1
		_effect(recruit.id,"spawn",recruit.max_hp,-1,cell)
		count+=1
		if count>=int(stage.split_rule.max_count): break


## Chỉ kiểm mục tiêu trực tiếp. Vùng đánh lan đã định vẫn trúng trong bụi.
func _can_see(u: DogUnit, target: DogUnit) -> bool:
	return _conceal_mask == 0 or LateTerrain.visible(_conceal_mask, u.cell, target.cell)


## Dọa lùi đúng thứ tự chọn trước; _move cập nhật grid/effect như mọi đòn đẩy.
func _scare(u: DogUnit) -> void:
	_ev_kind = "scare"
	var targets := LateTerrain.scare_targets(_scare_rule, u, _allies, _conceal_mask)
	if not targets.is_empty():
		_ev_target = targets[0].id
	for target: DogUnit in targets:
		var spot := LateTerrain.retreat_cell(target, _grid)
		if spot >= 0:
			_move(target, spot, "push")


## Inspect the CURRENT starting positions, not a forecast of the next turn/skill.
## No advancement, effects, random draws, or mutations of the sim's unit arrays.
func setup_basic_preview(unit_id: int) -> Dictionary:
	var eligible: Array[int] = []
	var preview := {"target": -1, "eligible": eligible}
	if tick != 0 or unit_id < 0 or unit_id >= units.size():
		return preview
	var actor: DogUnit = units[unit_id]
	if actor.hp <= 0:
		return preview
	for opponent: DogUnit in (_allies if actor.is_foe else _foes):
		if opponent.hp <= 0:
			continue
		# Exactly the spatial eligibility guard used by _pick. Leave the actual
		# combat hot loop unchanged; do not duplicate its scoring/tie decisions.
		if _dist[actor.cell * CELLS + opponent.cell] <= actor.range and _can_see(actor, opponent):
			eligible.append(opponent.id)
	var picked := _pick(actor)
	preview.target = -1 if picked == null else picked.id
	return preview


## Con trong tầm: gần nhất, ít máu, mã nhỏ. `weak`: ít máu, gần, mã nhỏ.
func _pick(u: DogUnit) -> DogUnit:
	var best: DogUnit = null
	var best_score := 0
	var weak := u.pattern == "weak"
	var row := u.cell * CELLS
	for v in (_allies if u.is_foe else _foes):
		if v.hp <= 0:
			continue
		var d := _dist[row + v.cell]
		if d > u.range or not _can_see(u, v):
			continue
		var score := v.hp * 64 + d if weak else d * 16777216 + v.hp
		if u.pattern == "far":
			score = -d * 16777216 + v.hp # Farthest in range, then weakest; equal -> stable unit ordering.
		if best == null or score < best_score:
			best = v
			best_score = score
	return best


func _basic_attack(u: DogUnit, t: DogUnit, hit_pm: int) -> void:
	_face(u, t.cell)
	_hit(u, t, hit_pm, false)
	_ev_kind = "attack"
	_ev_target = t.id


func _face(u: DogUnit, cell: int) -> void:
	if cell % COLS != u.cell % COLS:
		u.facing = 1 if cell % COLS > u.cell % COLS else -1


func _advance(u: DogUnit) -> void:
	if u.stake != -1:
		if _dist[u.cell * CELLS + u.stake] <= 1:
			return
		var to_stake := _path(u, _within[u.stake * _MAX_RANGE + 1])
		if to_stake != -1:
			_move(u, to_stake, "move")
			_ev_kind = "move"
			if record_events and u.is_foe and u.roster_id == "buom-den" and _light_mask & (1 << to_stake):
				_fx.back()["source"] = "lamp"
			return
	var enemies := _allies if u.is_foe else _foes
	var next := -1
	if u.pattern == "weak":
		var desired: DogUnit = null
		for v in enemies:
			if v.hp > 0 and (desired == null or v.hp < desired.hp):
				desired = v
		if desired != null:
			var reach := LateTerrain.pursuit_range(_conceal_mask, desired.cell, u.range)
			next = _path(u, _within[desired.cell * _MAX_RANGE + reach])
	if next == -1:
		var goal := 0
		for v in enemies:
			if v.hp > 0:
				var reach := LateTerrain.pursuit_range(_conceal_mask, v.cell, u.range)
				goal |= _within[v.cell * _MAX_RANGE + reach]
		if goal != 0:
			next = _path(u, goal)
	if next != -1:
		_move(u, next, "move")
		_ev_kind = "move"
		if record_events and u.is_foe and u.roster_id == "buom-den" and _light_mask & (1 << next):
			_fx.back()["source"] = "lamp"


## Tìm đường theo chiều rộng tới ô thuộc `goal`; trả bước đầu tiên, -1 khi không có.
func _path(u: DogUnit, goal: int) -> int:
	var seen := 1 << u.cell
	if goal & seen:
		return -1
	var forward := COLS if u.is_foe else -COLS
	_queue[0] = u.cell
	_first[0] = -1
	var head := 0
	var tail := 1
	while head < tail:
		var cell := _queue[head]
		var first := _first[head]
		head += 1
		if first != -1 and goal & (1 << cell):
			return first
		# Queue lit first steps first, but keep breadth-first distances. This is a lure,
		# not an extra walk: a lamp cannot lengthen the route or trap an attacker in a loop.
		var prefer_light := first == -1 and u.is_foe and u.roster_id == "buom-den" and _light_mask != 0
		for order: int in (8 if prefer_light else 4):
			var k := order % 4
			var p: int
			if k == 0:
				p = cell + forward
			elif k == 1:
				p = cell - 1 if cell % COLS > 0 else -1
			elif k == 2:
				p = cell + 1 if cell % COLS < COLS - 1 else -1
			else:
				p = cell - forward
			if p < 0 or p >= CELLS or seen & (1 << p) or _grid[p] != -1:
				continue
			if prefer_light and bool(_light_mask & (1 << p)) != (order < 4):
				continue
			seen |= 1 << p
			_queue[tail] = p
			_first[tail] = p if first == -1 else first
			tail += 1
	return -1


# --- Thay đổi trạng thái; mỗi thay đổi ghi một hiệu ứng ---

func _effect(unit: int, kind: String, amount: int, from: int, to: int) -> void:
	if record_events:
		_fx.append({"unit": unit, "kind": kind, "amount": amount, "from": from, "to": to})


func _move(u: DogUnit, cell: int, kind: String) -> void:
	if _gate_desired>=0 and u.id==_gate_actor: _gate_last_move=kind
	if u.id == relay_carrier:
		# Any subsequent forced movement invalidates a prior commitment, even if a second
		# displacement happens to put the carrier back on the marker in the same tick.
		_committed_destination = -1
	_face(u, cell)
	_effect(u.id, kind, 0, u.cell, cell)
	_grid[u.cell] = -1
	_grid[cell] = u.id
	u.cell = cell


## Một đòn: lực × hệ số × bậc chiêu, khắc chế, vỏ, Săn Đêm, dấu, giảm sát thương, làm tròn, khiên, máu.
func _hit(a: DogUnit, t: DogUnit, hit_pm: int, is_skill: bool) -> void:
	var v := Fx.mul(a.power_m, hit_pm)
	if is_skill:
		v = Fx.mul(v, a.skill_pm)
	if (t.prey_bite and a.role == "can") or (t.prey_bark and a.role == "sua"):
		v = Fx.mul(v, COUNTER_PM)
	if t.shell_plates > 0:
		if is_skill:
			var before := t.shell_plates
			t.shell_plates -= 1
			_effect(t.id, "shell_crack", 1, before, t.shell_plates)
			if t.shell_plates == 0:
				t.shell = false
		if t.shell_plates > 0:
			v = Fx.mul(v, KILN_PLATE_PM)
	elif t.shell and not is_skill:
		v = Fx.mul(v, SHELL_PM)
	# Direction is the actual attacker's current world column at impact, not a facing
	# sprite or intended input. Same-column and open side receive the original formula.
	if t.mirror_side != 0 and signi(a.cell % COLS - t.cell % COLS) == t.mirror_side:
		var before := v
		v = Fx.mul(v,MIRROR_GUARD_PM)
		_effect(t.id,"mirror_guarded",before-v,before,v)
	var plain := -1
	if a.set_san and not a.san_mask & (1 << t.id):
		a.san_mask |= 1 << t.id
		plain = v
		v = Fx.mul(v, SAN_PM)
	if t.mark_turns > 0:
		v = Fx.mul(v, t.mark_pm)
		if plain >= 0:
			plain = Fx.mul(plain, t.mark_pm)
	v = Fx.mul(v, t.armor_pm)
	var amount := Fx.points(v)
	if plain >= 0:
		var pool := t.hp + t.shield
		a.stat_set += mini(pool, amount) - mini(pool, Fx.points(Fx.mul(plain, t.armor_pm)))
	if t.shield > 0:
		var blocked := mini(t.shield, amount)
		_effect(t.id, "blocked", blocked, t.shield, t.shield - blocked)
		t.shield -= blocked
		amount -= blocked
		if t.canh_shield:
			t.stat_set += blocked
	var dealt := mini(t.hp, amount)
	if dealt <= 0:
		return
	_effect(t.id, "damage", dealt, t.hp, t.hp - dealt)
	t.hp -= dealt
	a.stat_damage += dealt
	t.stat_taken += dealt
	if t.hp == 0:
		_faint(a, t, is_skill)
	else:
		_canh_after_damage(t)


func _canh_after_damage(t: DogUnit) -> void:
	if t.set_canh and not t.canh_used and t.hp * 1000 < t.max_hp * CANH_BELOW_PM:
		t.canh_used = true
		if _give_shield(t, Fx.mul(t.max_hp, CANH_SHIELD_PM)) > 0:
			t.canh_shield = true


## Ô nóng đốt 5% máu tối đa, qua khiên trước; không tính là đòn đánh hoặc hạ quái của bất kỳ con nào.
func _kiln_heat(u: DogUnit) -> void:
	var amount := maxi(1, Fx.mul(u.max_hp, HOT_CELL_HP_PM))
	if u.shield > 0:
		var blocked := mini(u.shield, amount)
		_effect(u.id, "blocked", blocked, u.shield, u.shield - blocked)
		if record_events:
			_fx.back()["source"] = "kiln"
		u.shield -= blocked
		amount -= blocked
		if u.canh_shield:
			u.stat_set += blocked
	if amount == 0:
		return
	var dealt := mini(u.hp, amount)
	_effect(u.id, "damage", dealt, u.hp, u.hp - dealt)
	if record_events:
		_fx.back()["source"] = "kiln"
	u.hp -= dealt
	u.stat_taken += dealt
	if u.hp == 0:
		_remove_fallen(u)
		if record_events:
			_fx.back()["source"] = "kiln"
	else:
		_canh_after_damage(u)


func _remove_fallen(t: DogUnit) -> void:
	t.brace_until = -1
	_effect(t.id, "faint", 0, 0, 0)
	_grid[t.cell] = -1
	if t.is_foe:
		_foe_alive -= 1
	else:
		_ally_alive -= 1


func _faint(a: DogUnit, t: DogUnit, by_skill: bool) -> void:
	_remove_fallen(t)
	if not t.is_foe:
		return
	if a.kind == Kind.LEAP and (by_skill or a.kill_any):
		_effect(a.id, "gauge", a.kill_gauge, a.gauge, a.gauge + a.kill_gauge)
		a.gauge += a.kill_gauge
	elif a.kind == Kind.BARK:
		var weakest: DogUnit = null
		for v in _allies:
			if v != a and v.hp > 0 and v.hp < v.max_hp and (weakest == null or v.hp < weakest.hp):
				weakest = v
		if weakest != null:
			_heal(a, weakest, a.fetch_pm)


## Trả lượng máu hồi được.
func _heal(a: DogUnit, t: DogUnit, pm: int) -> int:
	var amount := mini(t.max_hp - t.hp, Fx.points(Fx.mul(Fx.mul(a.power_m, pm), a.skill_pm)))
	if amount <= 0:
		return 0
	_effect(t.id, "heal", amount, t.hp, t.hp + amount)
	t.hp += amount
	a.stat_healed += amount
	return amount


func _shield_amount(a: DogUnit, pm: int) -> int:
	return Fx.points(Fx.mul(Fx.mul(a.power_m, pm), a.skill_pm))


## Khiên không cộng dồn, lấy giá trị lớn hơn. Trả phần tăng thêm.
func _give_shield(t: DogUnit, amount: int) -> int:
	var gain := amount - t.shield
	if gain <= 0:
		return 0
	_effect(t.id, "shield", gain, t.shield, amount)
	t.shield = amount
	t.canh_shield = false
	return gain


## Lần lùi thứ k từ lượt gần nhất của quái chỉ còn 1/2^(k-1).
func _cut(a: DogUnit, t: DogUnit, amount: int) -> void:
	if t.hp <= 0:
		return
	var removed := mini(t.gauge, amount >> mini(t.cuts, 30))
	t.cuts += 1
	if removed <= 0:
		return
	_effect(t.id, "gauge", removed, t.gauge, t.gauge - removed)
	t.gauge -= removed
	a.stat_gauge_cut += removed


## Lần kéo sau thay lần trước.
func _set_focus(t: DogUnit, on: int) -> void:
	if t.hp <= 0 or t.focus == on:
		return
	_effect(t.id, "focus", 0, t.focus, on)
	t.focus = on


# --- Chiêu. Trả false (không đổi gì) khi chưa dùng được, chiêu được giữ lại. ---

func _warned_slide(target: DogUnit) -> bool:
	for foe: DogUnit in _foes:
		if foe.hp <= 0: continue
		if foe.gust_caster and foe.gust_index >= 0:
			var wind: Dictionary = stage.gust_pattern[foe.gust_index]
			var dest := target.cell + int(wind.direction)
			if target.cell / COLS == int(wind.row) and dest >= 0 and dest < CELLS and dest / COLS == target.cell / COLS and _grid[dest] == -1: return true
		if foe.magnet_caster and foe.magnet_armed:
			var anchor := int(stage.magnet_anchor)
			var dist := LateTerrain.distance(target.cell,anchor)
			if dist <= 0 or dist > int(stage.magnet_radius): continue
			for dest in LateTerrain.magnet_steps(target.cell,anchor):
				if _grid[dest] == -1: return true
	return false


func _brace(u: DogUnit) -> bool:
	var best: DogUnit
	var best_rank := 9999
	for ally: DogUnit in _allies:
		var d := LateTerrain.distance(u.cell,ally.cell)
		if ally == u or ally.hp <= 0 or d > u.reach or ally.brace_until > tick or not _warned_slide(ally): continue
		var rank := (0 if (relay_carrier == ally.id or ally.id in paired_holders) else 1000) + d*32 + ally.id
		if rank < best_rank:
			best_rank = rank
			best = ally
	if best == null: return false
	_face(u,best.cell)
	_ev_target = best.id
	best.brace_until = tick + maxi(1,Fx.mul(u.duration_ticks,u.skill_pm))
	_effect(best.id,"brace",1,0,best.brace_until)
	return true


func _consume_brace(u: DogUnit, source: String) -> bool:
	if u.brace_until <= tick: return false
	_effect(u.id,"brace_stop",1,u.brace_until,0)
	if record_events: _fx.back()["source"] = source
	u.brace_until = -1
	return true


func _use_skill(u: DogUnit) -> bool:
	match u.kind:
		Kind.BRACE:
			return _brace(u)
		Kind.GUARD:
			return _guard(u)
		Kind.AURA:
			if not _heal_around(u):
				return false
			_follow_up(u)
			return true
		Kind.NAP:
			return _heal_around(u)
		Kind.DIG:
			return _dig(u)
		Kind.LEAP:
			return _leap(u)
		Kind.TRICK:
			return _trick(u)
		Kind.HOWL:
			return _howl(u)
		Kind.ZOOM:
			return _zoom(u)
	# herd, nip, bark, mark: đánh mục tiêu thường trong tầm.
	var t := _pick(u)
	if t == null:
		return false
	_face(u, t.cell)
	_ev_target = t.id
	var centre := t.cell
	_hit(u, t, u.hit_pm, true)
	match u.kind:
		Kind.HERD:
			_cut(u, t, u.cut)
			var col := t.cell % COLS
			if t.hp > 0 and col != COLS / 2:
				var to := t.cell + (1 if col < COLS / 2 else -1)
				if _grid[to] == -1:
					_move(t, to, "push")
		Kind.NIP:
			_cut(u, t, u.cut)
			_set_focus(t, u.id)
		Kind.BARK:
			for v in _foes:
				if v != t and v.hp > 0 and _dist[centre * CELLS + v.cell] == 1:
					_hit(u, v, u.splash_pm, true)
		Kind.MARK:
			if t.hp > 0:
				_effect(t.id, "mark", u.turns, t.mark_turns, u.turns)
				t.mark_turns = u.turns
				t.mark_pm = u.new_mark_pm
	return true


## Đánh thường kèm theo chiêu, chỉ khi có quái trong tầm; không đi.
func _follow_up(u: DogUnit) -> void:
	var t := _pick(u)
	if t != null:
		_face(u, t.cell)
		_hit(u, t, Fx.ONE, false)
		_ev_target = t.id


## Ô kề đích để tới: ô đang đứng nếu đã kề, không thì ô trống gần nhất rồi số nhỏ. -1 khi kín.
func _cell_beside(u: DogUnit, target: int) -> int:
	if _dist[u.cell * CELLS + target] == 1:
		return u.cell
	var best := -1
	var best_d := 99
	var mask := _within[target * _MAX_RANGE + 1]
	for p in CELLS:
		if p != target and mask & (1 << p) and _grid[p] == -1 and _dist[u.cell * CELLS + p] < best_d:
			best = p
			best_d = _dist[u.cell * CELLS + p]
	return best


func _guard(u: DogUnit) -> bool:
	var amount := _shield_amount(u, u.shield_pm)
	var own := _shield_amount(u, u.self_pm)
	var friend: DogUnit = null
	var spot := -1
	for v in _allies:
		if v == u or v.hp <= 0 or v.hp * 1000 >= v.max_hp * u.below_pm:
			continue
		if _dist[u.cell * CELLS + v.cell] > u.reach or (v.shield >= amount and u.shield >= own):
			continue
		if friend != null and v.hp >= friend.hp:
			continue
		var p := _cell_beside(u, v.cell)
		if p != -1 and (not _relay_plateau or p == u.cell):
			friend = v
			spot = p
	if friend == null:
		var t := _pick(u)
		if t == null:
			return false
		_face(u, t.cell)
		_ev_target = t.id
		_hit(u, t, u.hit_pm, true)
		return true
	if spot != u.cell:
		_move(u, spot, "move")
	u.stat_shielded += _give_shield(friend, amount)
	u.stat_shielded += _give_shield(u, own)
	for f in _foes:
		if f.hp > 0 and _dist[f.cell * CELLS + friend.cell] <= f.range:
			_set_focus(f, u.id)
	_ev_target = friend.id
	return true


## Hồi cho mọi con trong tầm chiêu (cả mình), khi có ít nhất một con dưới need_pm máu.
func _heal_around(u: DogUnit) -> bool:
	var needed := false
	for v in _allies:
		if v.hp > 0 and v.hp * 1000 < v.max_hp * u.need_pm and _dist[u.cell * CELLS + v.cell] <= u.reach:
			needed = true
			break
	if not needed:
		return false
	var healed := 0
	for v in _allies:
		if v.hp > 0 and _dist[u.cell * CELLS + v.cell] <= u.reach:
			healed += _heal(u, v, u.heal_pm)
	return healed > 0


## Quái kề ô đáp quay sang con vừa đáp.
func _draw_neighbours(u: DogUnit) -> void:
	if not u.draws:
		return
	for f in _foes:
		if f.hp > 0 and _dist[u.cell * CELLS + f.cell] == 1:
			_set_focus(f, u.id)


func _dig(u: DogUnit) -> bool:
	var best: DogUnit = null
	var spot := -1
	for f in _foes:
		if f.hp <= 0 or not _can_see(u, f):
			continue
		if best != null and (f.range < best.range or (f.range == best.range and f.hp >= best.hp)):
			continue
		var p := u.cell if _dist[u.cell * CELLS + f.cell] == 1 else -1
		if p == -1:
			# Sau lưng (phía trên) trước, rồi hai bên, rồi trước mặt.
			if f.cell >= COLS and _grid[f.cell - COLS] == -1:
				p = f.cell - COLS
			elif f.cell % COLS > 0 and _grid[f.cell - 1] == -1:
				p = f.cell - 1
			elif f.cell % COLS < COLS - 1 and _grid[f.cell + 1] == -1:
				p = f.cell + 1
			elif f.cell + COLS < CELLS and _grid[f.cell + COLS] == -1:
				p = f.cell + COLS
		if p != -1:
			best = f
			spot = p
	if best == null:
		return false
	if spot != u.cell:
		_move(u, spot, "move")
	_face(u, best.cell)
	_ev_target = best.id
	_hit(u, best, u.hit_pm, true)
	_draw_neighbours(u)
	return true


func _leap(u: DogUnit) -> bool:
	var best: DogUnit = null
	var spot := -1
	for f in _foes:
		if f.hp <= 0 or _dist[u.cell * CELLS + f.cell] > u.reach or not _can_see(u, f):
			continue
		if best != null and f.hp >= best.hp:
			continue
		var p := _cell_beside(u, f.cell)
		if p != -1:
			best = f
			spot = p
	if best == null:
		return false
	if spot != u.cell:
		_move(u, spot, "move")
	_face(u, best.cell)
	_ev_target = best.id
	_hit(u, best, u.hit_pm, true)
	_draw_neighbours(u)
	return true


## Lùi thanh các quái trong tầm, chọn theo thứ tự nhắm thường (gần, ít máu, mã nhỏ).
func _trick(u: DogUnit) -> bool:
	var amount := Fx.mul(u.cut, u.skill_pm)
	var done := 0
	var taken := 0
	while done < u.targets:
		var best: DogUnit = null
		var best_score := 0
		for f in _foes:
			if f.hp <= 0 or taken & (1 << f.id) or not _can_see(u, f):
				continue
			var d := _dist[u.cell * CELLS + f.cell]
			if d > u.range:
				continue
			var score := d * 16777216 + f.hp
			if best == null or score < best_score:
				best = f
				best_score = score
		if best == null:
			break
		if done == 0:
			_face(u, best.cell)
			_ev_target = best.id
		taken |= 1 << best.id
		_cut(u, best, amount)
		done += 1
	return done > 0


func _howl(u: DogUnit) -> bool:
	var amount := Fx.mul(u.gauge_gain, u.skill_pm)
	var any := false
	for v in _allies:
		if v != u and v.hp > 0 and _dist[u.cell * CELLS + v.cell] <= u.reach:
			_effect(v.id, "gauge", amount, v.gauge, v.gauge + amount)
			v.gauge += amount
			u.stat_gauge_given += amount
			any = true
	if not any:
		return false
	for f in _foes:
		if f.hp > 0 and _dist[u.cell * CELLS + f.cell] <= u.range:
			_set_focus(f, u.id)
	_follow_up(u)
	return true


func _zoom(u: DogUnit) -> bool:
	var amount := _shield_amount(u, u.shield_pm)
	var gained := 0
	for v in _allies:
		if v.hp > 0 and _dist[u.cell * CELLS + v.cell] <= u.reach:
			gained += _give_shield(v, amount)
	if gained == 0:
		return false
	u.stat_shielded += gained
	var mirror := u.cell - u.cell % COLS + (COLS - 1 - u.cell % COLS)
	if _grid[mirror] == -1 and not _relay_plateau:
		_move(u, mirror, "move")
	_follow_up(u)
	return true
