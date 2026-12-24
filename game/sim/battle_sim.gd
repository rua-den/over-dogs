class_name BattleSim
extends RefCounted
## Luật trận tất định, chuyển nguyên từ prototypes/p0a5-04/campaign/battle.js.
## Không dùng Node, thời gian thật, ngẫu nhiên hay tệp lưu.

## Phiên bản luật; không nằm trong result() để giữ đúng cấu trúc bản web.
const RULES_VERSION := "web-p0a5-04"
const TICK_MS := 300
const COLS := 5
const ROWS := 6
const STANDARD: Array[int] = [22, 16, 18, 25, 29]
const STAKE_CELLS: Array[int] = [10, 12, 14]
const STAKE_NAMES: Array[String] = ["Trái", "Giữa", "Phải"]
const HOLD_MS := 20000
const LIMIT_MS := 90000
const DURATION_GUARD_TICKS := 600

const _ART_ALIASES := {
	"vang": "vang-battle", "collie": "border-collie", "husky": "siberian-husky",
	"golden": "golden-retriever", "pembroke": "pembroke-corgi", "beagle": "beagle", "cardigan": "cardigan",
}
const _ART_IDS: Array[String] = [
	"vang-battle", "na", "milo", "co-vang", "golden-retriever", "pembroke-corgi", "siberian-husky",
	"border-collie", "beagle", "cardigan", "phu-quoc", "chihuahua", "pug", "dachshund",
]
const _FOE_VERBS := {
	"rat": "vồ", "beetle": "húc", "kiln-crab": "kẹp", "crow": "mổ", "bog-toad": "phóng lưỡi trúng",
	"coc-tia": "phóng lưỡi trúng",
	"wisp": "phóng lửa về phía", "root-guardian": "quật rễ trúng",
}
## Các ký tự mà String.prototype.trim của JavaScript cắt bỏ.
const _JS_SPACES: Array[int] = [
	9, 10, 11, 12, 13, 32, 0xA0, 0x1680, 0x2000, 0x2001, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006,
	0x2007, 0x2008, 0x2009, 0x200A, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF,
]
const _MAX_SAFE_INTEGER := 9007199254740991

var units: Array[BattleUnit] = []
var events: Array[Dictionary] = []
var tick: int = 0
var outcome: String = ""
var reason: String = ""
## Thời gian giữ cộng dồn: [cún, quái].
var hold_ms: Array[int] = [0, 0]
var stakes: Array[Dictionary] = []
var stage: Dictionary = {}

var _formation: Array[int] = []
var _timed_out := false


static func create(stage_data: Dictionary, formation: Array[int], squad: Array[Dictionary]) -> BattleSim:
	if not stage_data.has_all(["id", "goal", "foes"]):
		push_error("Không tìm thấy stage.")
		return null
	if not is_legal_formation(formation):
		push_error("Đội hình không hợp lệ.")
		return null
	var allies := _validate_squad(squad)
	if allies.is_empty():
		return null
	var sim := BattleSim.new()
	sim._setup(stage_data, formation, allies)
	return sim


static func is_legal_formation(cells: Array[int]) -> bool:
	if cells.size() != 5:
		return false
	var seen := {}
	for cell in cells:
		if cell < 15 or cell >= 30 or seen.has(cell):
			return false
		seen[cell] = true
	return true


func step() -> void:
	if outcome != "":
		return
	tick += 1
	var active: Array[BattleUnit] = []
	for u in units:
		if u.hp > 0:
			active.append(u)
	for u in active:
		u.gauge += u.speed
	for u in active:
		if u.hp <= 0 or u.gauge < 1000:
			continue
		u.gauge -= 1000
		u.acts += 1
		events.append(_act(u))
		if stage["goal"] == "eliminate" and not _any_enemy_alive(u):
			_finish("lost" if u.is_foe else "won", "elimination")
			return
	if stage["goal"] == "hold":
		_update_stakes()
		return
	# Chặn an toàn của P4, tách khỏi luật 90 giây của màn giữ sân.
	if tick >= DURATION_GUARD_TICKS:
		_timed_out = true
		_finish("draw", "duration-guard")


func run() -> Dictionary:
	while outcome == "":
		step()
	return result()


## Cùng khóa với resultData của bản web. Trong trace, mục tiêu trống là -1.
func result() -> Dictionary:
	var final_hp: Array[int] = []
	for u in units:
		final_hp.append(u.hp)
	var squad_ids: Array = []
	for i in 5:
		squad_ids.append(units[i].roster_id)
	var trace: Array = []
	for e in events:
		trace.append([e["tick"], e["actor"], e["target"], e["damage"], e["type"], e["splash"].duplicate(true)])
	var objective := {"goal": stage["goal"]}
	if stage["goal"] == "hold":
		objective = {
			"goal": "hold", "targetMs": HOLD_MS, "limitMs": LIMIT_MS,
			"allyMs": hold_ms[0], "foeMs": hold_ms[1], "stakes": stakes.duplicate(true),
		}
	return {
		"stageId": stage["id"], "battleKey": stage["id"], "formation": _formation.duplicate(),
		"outcome": outcome, "reason": reason, "rounds": tick, "turns": events.size(),
		"detail": {
			"seconds": tick * TICK_MS / 1000.0, "finalHp": final_hp, "squadIds": squad_ids,
			"trace": trace, "timedOut": _timed_out, "objective": objective,
		},
	}


static func _is_safe_integer(value: Variant) -> bool:
	if value is int:
		return value >= -_MAX_SAFE_INTEGER and value <= _MAX_SAFE_INTEGER
	if value is float:
		return is_finite(value) and value == floorf(value) and absf(value) <= _MAX_SAFE_INTEGER
	return false


static func _js_trim(text: String) -> String:
	var from := 0
	var to := text.length()
	while from < to and _JS_SPACES.has(text.unicode_at(from)):
		from += 1
	while to > from and _JS_SPACES.has(text.unicode_at(to - 1)):
		to -= 1
	return text.substr(from, to - from)


## Trả mảng rỗng và push_error khi đội không hợp lệ.
static func _validate_squad(squad: Array[Dictionary]) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if squad.size() != 5:
		push_error("Chọn đúng năm cún.")
		return none
	var ids := {}
	for u in squad:
		var key: Variant = u.get("id")
		if _is_safe_integer(key):
			key = int(key)
		ids[key] = true
	if ids.size() != 5:
		push_error("Không xếp cùng một cá thể hai lần.")
		return none
	var out: Array[Dictionary] = []
	var limits := {"health": 2000, "power": 300, "speed": 1000, "range": 4}
	for i in squad.size():
		var u := squad[i]
		var raw_id: Variant = u.get("id")
		var id_ok: bool = (raw_id is String and not raw_id.is_empty()) or _is_safe_integer(raw_id)
		var raw_name: Variant = u.get("name")
		if not id_ok or not raw_name is String or _js_trim(raw_name).is_empty():
			push_error("Thiếu thông tin cún thứ %d" % (i + 1))
			return none
		var clean := {}
		for stat: String in limits:
			var value: Variant = u.get(stat)
			if not _is_safe_integer(value) or value < 1 or value > limits[stat]:
				push_error("Chỉ số %s ngoài phạm vi cho %s" % [stat, raw_name])
				return none
			clean[stat] = int(value)
		var raw_art: Variant = u.get("art")
		var art: String = ""
		if raw_art is String:
			art = _ART_ALIASES.get(raw_art, raw_art)
		var raw_breed: Variant = u.get("breed")
		var breed: String = "Chó cỏ"
		if raw_breed is String and not raw_breed.is_empty():
			breed = raw_breed
		clean["id"] = raw_id if raw_id is String else int(raw_id)
		clean["name"] = _js_trim(raw_name).left(54)
		clean["breed"] = breed.left(44)
		clean["art"] = art if _ART_IDS.has(art) else "co-vang"
		out.append(clean)
	return out


func _setup(stage_data: Dictionary, formation: Array[int], allies: Array[Dictionary]) -> void:
	stage = stage_data
	_formation = formation.duplicate()
	var sources: Array = []
	sources.append_array(allies)
	sources.append_array(stage_data["foes"])
	for i in sources.size():
		var source: Dictionary = sources[i]
		var u := BattleUnit.new()
		u.id = i
		u.name = source["name"]
		u.breed = source["breed"]
		u.art = source["art"]
		u.max_hp = int(source["health"])
		u.hp = u.max_hp
		u.speed = int(source["speed"])
		u.power = int(source["power"])
		u.range = int(source["range"])
		u.is_foe = i >= 5
		u.roster_id = null if u.is_foe else source["id"]
		u.cell = int(source["pos"]) if u.is_foe else formation[i]
		u.facing = -1 if u.is_foe else 1
		u.pattern = source.get("pattern", "near")
		units.append(u)
	if stage["goal"] == "hold":
		_assign_stakes(units.slice(0, 5))
		_assign_stakes(units.slice(5))
	for cell in STAKE_CELLS:
		stakes.append({"cell": cell, "owner": null, "contested": false})


## Phân cọc cố định: cánh trái/phải lúc dàn đội quyết định cún nào tới cọc nào.
func _assign_stakes(team: Array[BattleUnit]) -> void:
	var flank := team.duplicate()
	flank.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		if _px(a.cell) != _px(b.cell):
			return _px(a.cell) < _px(b.cell)
		return a.id < b.id)
	for i in flank.size():
		flank[i].stake = STAKE_CELLS[0 if i == 0 else (2 if i == 4 else 1)]
	flank[1].stake = STAKE_CELLS[0]
	flank[3].stake = STAKE_CELLS[2]


static func _px(cell: int) -> int:
	return cell % COLS


static func _py(cell: int) -> int:
	@warning_ignore("integer_division")
	return cell / COLS


static func _distance(a: int, b: int) -> int:
	return absi(_px(a) - _px(b)) + absi(_py(a) - _py(b))


func _any_enemy_alive(u: BattleUnit) -> bool:
	for v in units:
		if v.is_foe != u.is_foe and v.hp > 0:
			return true
	return false


## Tìm đường theo chiều rộng; trả ô bước đầu tiên, -1 khi không có (hoặc đã ở đích).
func _path_to(u: BattleUnit, is_goal: Callable) -> int:
	var seen := {}
	for v in units:
		if v.hp > 0 and v.id != u.id:
			seen[v.cell] = true
	seen[u.cell] = true
	# x: ô đang xét, y: bước đầu tiên dẫn tới nó.
	var todo: Array[Vector2i] = [Vector2i(u.cell, -1)]
	var i := 0
	while i < todo.size():
		var cell := todo[i].x
		var first := todo[i].y
		i += 1
		if is_goal.call(cell):
			return first
		var forward := COLS if u.is_foe else -COLS
		for p: int in [cell + forward, cell - 1, cell + 1, cell - forward]:
			if p >= 0 and p < COLS * ROWS and not seen.has(p) and _distance(cell, p) == 1:
				seen[p] = true
				todo.append(Vector2i(p, p if first == -1 else first))
	return -1


func _set_facing(u: BattleUnit, cell: int) -> void:
	if _px(cell) != _px(u.cell):
		u.facing = 1 if _px(cell) > _px(u.cell) else -1


static func _damage(amount: int, target: BattleUnit) -> int:
	var dealt := mini(target.hp, amount)
	target.hp -= dealt
	return dealt


func _event(u: BattleUnit, type: String, text: String, target: int, damage: int = 0, splash: Array = []) -> Dictionary:
	return {
		"actor": u.id, "target": target, "damage": damage, "splash": splash,
		"type": type, "text": u.name + " " + text, "tick": tick,
	}


func _act(u: BattleUnit) -> Dictionary:
	# sort_custom không ổn định, nên mọi phép so đều phải kết thúc bằng id.
	var enemies: Array[BattleUnit] = []
	for v in units:
		if v.hp > 0 and v.is_foe != u.is_foe:
			enemies.append(v)
	enemies.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		var da := _distance(u.cell, a.cell)
		var db := _distance(u.cell, b.cell)
		if da != db:
			return da < db
		if a.hp != b.hp:
			return a.hp < b.hp
		return a.id < b.id)
	var reachable: Array[BattleUnit] = []
	for v in enemies:
		if _distance(u.cell, v.cell) <= u.range:
			reachable.append(v)
	if u.pattern == "weak":
		reachable.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
			if a.hp != b.hp:
				return a.hp < b.hp
			var da := _distance(u.cell, a.cell)
			var db := _distance(u.cell, b.cell)
			if da != db:
				return da < db
			return a.id < b.id)
	var t: BattleUnit = null
	if not reachable.is_empty():
		t = reachable[0]
	elif not enemies.is_empty():
		t = enemies[0]
	var target_id := -1 if t == null else t.id
	if u.pattern == "boss" and not reachable.is_empty() and u.acts % 3 == 2:
		u.windup = true
		return _event(u, "windup", "nhấc rễ, sắp quét ngang!", target_id)
	if not reachable.is_empty():
		return _attack(u, t, enemies)
	if u.stake != -1:
		var stake_name := STAKE_NAMES[STAKE_CELLS.find(u.stake)]
		if _distance(u.cell, u.stake) <= 1:
			return _event(u, "guard", "giữ cọc " + stake_name, -1)
		var to_stake := _path_to(u, func(c: int) -> bool: return _distance(c, u.stake) <= 1)
		if to_stake != -1:
			_set_facing(u, to_stake)
			u.cell = to_stake
			return _event(u, "mark", "tới cọc " + stake_name, -1)
	if not enemies.is_empty():
		var next := -1
		if u.pattern == "weak":
			var desired: BattleUnit = enemies[0]
			for v in enemies:
				if v.hp < desired.hp or (v.hp == desired.hp and v.id < desired.id):
					desired = v
			next = _path_to(u, func(c: int) -> bool: return _distance(c, desired.cell) <= u.range)
		if next == -1:
			next = _path_to(u, func(c: int) -> bool:
				for v in enemies:
					if _distance(c, v.cell) <= u.range:
						return true
				return false)
		if next != -1:
			_set_facing(u, next)
			u.cell = next
			return _event(u, "move", "tiến lên", target_id)
	return _event(u, "wait", "chờ mở đường", target_id)


func _attack(u: BattleUnit, t: BattleUnit, enemies: Array[BattleUnit]) -> Dictionary:
	_set_facing(u, t.cell)
	if u.windup and u.pattern == "boss":
		u.windup = false
		var swept := _damage(u.power, t)
		var splash: Array = []
		for v in enemies:
			if v.id != t.id and _distance(t.cell, v.cell) == 1:
				splash.append([v.id, _damage(maxi(1, floori(u.power * 0.55)), v)])
		var text := "quét rễ trúng " + t.name + " −" + str(swept)
		if not splash.is_empty():
			text += " · " + str(splash.size()) + " cún lân cận"
		return _event(u, "splash", text, t.id, swept, splash)
	var special := u.acts % 3 == 0
	var dealt := _damage(u.power + (floori(u.power * 0.30) if special else 0), t)
	var verb: String
	if special:
		verb = "tung chiêu"
	elif u.is_foe:
		verb = _FOE_VERBS.get(u.art, "đánh")
	else:
		verb = "sủa" if u.range >= 2 else "cắn"
	return _event(u, "hit", verb + " " + t.name + " −" + str(dealt), t.id, dealt)


func _finish(new_outcome: String, new_reason: String) -> void:
	outcome = new_outcome
	reason = new_reason


func _update_stakes() -> void:
	for stake in stakes:
		var ally := false
		var foe := false
		for u in units:
			if u.hp > 0 and _distance(u.cell, stake["cell"]) <= 1:
				if u.is_foe:
					foe = true
				else:
					ally = true
		stake["contested"] = ally and foe
		if ally != foe:
			stake["owner"] = "ally" if ally else "foe"
	if _held("ally") >= 2:
		hold_ms[0] = mini(HOLD_MS, hold_ms[0] + TICK_MS)
	if _held("foe") >= 2:
		hold_ms[1] = mini(HOLD_MS, hold_ms[1] + TICK_MS)
	var a := hold_ms[0]
	var b := hold_ms[1]
	var leader := "draw" if a == b else ("won" if a > b else "lost")
	if a >= HOLD_MS or b >= HOLD_MS:
		_finish(leader, "hold-target")
	elif tick * TICK_MS >= LIMIT_MS:
		_timed_out = true
		_finish(leader, "hold-timeout")


func _held(side: String) -> int:
	var count := 0
	for stake in stakes:
		# owner có thể là null, nên so chuỗi sau khi ép kiểu.
		if not stake["contested"] and str(stake["owner"]) == side:
			count += 1
	return count
