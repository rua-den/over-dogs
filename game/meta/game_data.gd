class_name GameData
extends RefCounted
## Dữ liệu trong res://data, đọc một lần rồi giữ lại. Người gọi không được sửa.

const FILES: Array[String] = ["dogs", "foes", "gear", "campaign", "economy"]
const DOG_IDS: Array[String] = ["vang", "muc", "tuyet", "milo", "lap", "xoay", "bap", "dau", "xu", "may", "bao", "bong", "dom"]
const ROLES: Array[String] = ["do", "can", "sua", "ho"]
const RANKS: Array[String] = ["quen", "kheo", "doc"]
const TAGS: Array[String] = ["rat", "toad", "crow", "wisp", "shell", "boss"]
const PATTERNS: Array[String] = ["near", "weak", "boss", "far"]
const GOALS: Array[String] = ["eliminate", "hold", "relay", "paired_repair", "supply_guard"]
const SLOTS: Array[String] = ["collar", "vest", "band", "paws"]
const SKILL_KINDS: Array[String] = [
	"guard", "herd", "aura", "nip", "dig", "leap", "bark", "mark", "trick", "howl", "nap", "zoom", "brace",
]
const SKILL_NUMBERS: Array[String] = [
	"hit_pm", "cut", "shield_pm", "heal_pm", "splash_pm", "reach", "gauge", "turns", "targets",
	"kill_gauge", "fetch_pm", "first", "need_pm", "self_pm", "below_pm", "mark_pm", "duration_ticks",
]

static var _data: Dictionary = {}


## {dogs: {dogs: [...]}, foes: {...}, gear: {...}, campaign: {...}, economy: {...}}; số nguyên là int.
static func data() -> Dictionary:
	if _data.is_empty():
		for file: String in FILES:
			var resource := load("res://data/%s.json" % file) as JSON
			_data[file] = _ints(resource.data) if resource != null else {}
	return _data


static func dogs() -> Array:
	return data().dogs.dogs


static func dog(id: String) -> Dictionary:
	return _find(dogs(), id)


static func foe(id: String) -> Dictionary:
	return _find(data().foes.foes, id)


static func gear() -> Dictionary:
	return data().gear


static func item(id: String) -> Dictionary:
	return _find(data().gear.items, id)


static func stage_count() -> int:
	return data().campaign.stages.size()


## {} nếu không có màn n.
static func stage(n: int) -> Dictionary:
	if n < 1 or n > stage_count():
		return {}
	return data().campaign.stages[n - 1]


static func economy() -> Dictionary:
	return data().economy


static func _find(list: Array, id: String) -> Dictionary:
	for entry: Dictionary in list:
		if entry.id == id:
			return entry
	return {}


static func _ints(value: Variant) -> Variant:
	if value is float and value == floorf(value):
		return int(value)
	if value is Array:
		return value.map(func(v: Variant) -> Variant: return _ints(v))
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[key] = _ints(value[key])
		return out
	return value


## Danh sách lỗi, rỗng là đúng. Truyền bộ dữ liệu khác để kiểm tra nó.
static func validate(source: Dictionary = {}) -> Array[String]:
	var all := data() if source.is_empty() else source
	var errors: Array[String] = []
	for file: String in FILES:
		if not all.get(file) is Dictionary or all[file].is_empty():
			errors.append("%s: thiếu hoặc không đọc được" % file)
	if not errors.is_empty():
		return errors
	var dog_ids := _check_dogs(all.dogs, errors)
	var foe_ids := _check_foes(all.foes, errors)
	var item_ids := _check_gear(all.gear, errors)
	_check_campaign(all.campaign, foe_ids, errors, all.foes)
	_check_economy(all.economy, dog_ids, item_ids, errors)
	return errors


## Các phần tử có đủ khóa và mã không trùng. Phần tử hỏng bị bỏ khỏi kết quả.
static func _entries(holder: Dictionary, key: String, keys: Array, errors: Array[String]) -> Array:
	var out := []
	var seen := {}
	if not holder.get(key) is Array or holder[key].is_empty():
		errors.append("thiếu danh sách " + key)
		return out
	for entry: Variant in holder[key]:
		if not entry is Dictionary:
			errors.append("%s: phần tử không phải từ điển" % key)
			continue
		var missing := keys.filter(func(k: String) -> bool: return not entry.has(k))
		if not missing.is_empty():
			errors.append("%s %s: thiếu khóa %s" % [key, entry.get("id", "?"), missing])
			continue
		if keys.has("id"):
			if seen.has(entry.id):
				errors.append("%s: trùng mã %s" % [key, entry.id])
			seen[entry.id] = true
		out.append(entry)
	return out


static func _number(value: Variant, low: int, high: int, label: String, errors: Array[String]) -> void:
	if not value is int or value < low or value > high:
		errors.append("%s: số ngoài khoảng hoặc không nguyên (%s)" % [label, value])


static func _one_of(value: Variant, allowed: Array, label: String, errors: Array[String]) -> void:
	if not value in allowed:
		errors.append("%s: mã lạ %s" % [label, value])


static func _check_stats(entry: Dictionary, errors: Array[String]) -> void:
	_number(entry.hp, 1, 5000, "%s.hp" % entry.id, errors)
	_number(entry.power, 1, 500, "%s.power" % entry.id, errors)
	_number(entry.speed, 1, 300, "%s.speed" % entry.id, errors)
	_number(entry.range, 1, 6, "%s.range" % entry.id, errors)
	if not entry.art is String or entry.art.is_empty():
		errors.append("%s: thiếu art" % entry.id)


static func _check_dogs(holder: Dictionary, errors: Array[String]) -> Array:
	var ids := []
	var keys := ["id", "name", "breed", "art", "role", "rank", "hp", "power", "speed", "range", "armor_pm", "skill", "tier_pm"]
	for entry: Dictionary in _entries(holder, "dogs", keys, errors):
		ids.append(entry.id)
		_one_of(entry.id, DOG_IDS, "dogs", errors)
		_one_of(entry.role, ROLES, "%s.role" % entry.id, errors)
		_one_of(entry.rank, RANKS, "%s.rank" % entry.id, errors)
		_check_stats(entry, errors)
		_number(entry.armor_pm, 100, 1000, "%s.armor_pm" % entry.id, errors)
		if not entry.tier_pm is Array or entry.tier_pm.size() != 4:
			errors.append("%s: tier_pm phải có 4 mức" % entry.id)
		else:
			for value: Variant in entry.tier_pm:
				_number(value, 1000, 3000, "%s.tier_pm" % entry.id, errors)
		if not entry.skill is Dictionary or not entry.skill.has("kind") or not entry.skill.has("every"):
			errors.append("%s: chiêu thiếu kind hoặc every" % entry.id)
			continue
		_one_of(entry.skill.kind, SKILL_KINDS, "%s.skill" % entry.id, errors)
		for name: String in entry.skill:
			if name == "every" or name in SKILL_NUMBERS:
				_number(entry.skill[name], 1, 5000, "%s.%s" % [entry.id, name], errors)
			elif name != "kind" and name != "draws" and name != "kill_any":
				errors.append("%s: khóa chiêu lạ %s" % [entry.id, name])
	for id: String in DOG_IDS:
		if not id in ids:
			errors.append("dogs: thiếu cún " + id)
	return ids


static func _check_foes(holder: Dictionary, errors: Array[String]) -> Array:
	var ids := []
	var keys := ["id", "name", "art", "tag", "hp", "power", "speed", "range", "pattern"]
	for entry: Dictionary in _entries(holder, "foes", keys, errors):
		ids.append(entry.id)
		_one_of(entry.tag, TAGS, "%s.tag" % entry.id, errors)
		_one_of(entry.pattern, PATTERNS, "%s.pattern" % entry.id, errors)
		_check_stats(entry, errors)
	return ids


static func _check_gear(holder: Dictionary, errors: Array[String]) -> Array:
	var ids := []
	var sets := {}
	for entry: Dictionary in _entries(holder, "sets", ["id", "name", "two", "four"], errors):
		sets[entry.id] = []
		if not entry.two is Dictionary:
			errors.append("%s: thiếu thưởng 2 món" % entry.id)
			continue
		_one_of(entry.two.get("stat"), ["hp", "power", "speed"], "%s.two" % entry.id, errors)
		_number(entry.two.get("pm"), 1, 500, "%s.two" % entry.id, errors)
	for entry: Dictionary in _entries(holder, "tiers", ["tier", "name", "pm"], errors):
		_number(entry.pm, 1, 500, "tiers.pm", errors)
	if holder.get("tiers") is Array and holder.tiers.size() != 3:
		errors.append("gear: phải có 3 bậc")
	for entry: Dictionary in _entries(holder, "items", ["id", "name", "slot", "set", "art"], errors):
		ids.append(entry.id)
		_one_of(entry.slot, SLOTS, "%s.slot" % entry.id, errors)
		if sets.has(entry.set):
			sets[entry.set].append(entry.slot)
		else:
			errors.append("%s: bộ lạ %s" % [entry.id, entry.set])
	for id: String in sets:
		for slot: String in SLOTS:
			if sets[id].count(slot) != 1:
				errors.append("bộ %s: ô %s phải có đúng một món" % [id, slot])
	return ids


static func _check_campaign(holder: Dictionary, foe_ids: Array, errors: Array[String], foe_holder: Dictionary) -> void:
	var number := 0
	var epilogue_ids := {}
	var chapter_ids := []
	for chapter: Dictionary in _entries(holder, "chapters", ["id", "name"], errors):
		chapter_ids.append(chapter.id)
		if not chapter.id is int or chapter.id != chapter_ids.size():
			errors.append("chapters: mã chương phải liên tục từ 1")
	for entry: Dictionary in _entries(holder, "stages", ["id", "chapter", "name", "goal", "foes", "tune_pm", "tip"], errors):
		number += 1
		var label := "màn %s" % entry.id
		if not entry.id is int or entry.id != number:
			errors.append("%s: mã màn phải liên tục từ 1" % label)
		_one_of(entry.chapter, chapter_ids, label + ".chapter", errors)
		_number(entry.tune_pm, 100, 5000, label + ".tune_pm", errors)
		_one_of(entry.goal, GOALS, label + ".goal", errors)
		var supply_error := LateTerrain.check_supply(entry, foe_holder.get("foes", []))
		if supply_error != "": errors.append(label + ": " + supply_error)
		if entry.id==91 and (not entry.has_all(["gate_routes","first_clear_epilogue","boss"]) or entry.chapter!=16):
			errors.append(label+": missing canonical M91 postlude metadata")
		if entry.has("gate_routes"):
			var gate_error:=LateTerrain.check_gate_routes(entry,foe_holder.get("foes",[]))
			if gate_error!="": errors.append(label+": "+gate_error)
		var pair_error := LateTerrain.check_pair(entry)
		if pair_error != "": errors.append(label + ": " + pair_error)
		var relay_error := LateTerrain.check_relay(entry)
		if relay_error != "":
			errors.append(label + ": " + relay_error)
		if not entry.foes is Array or entry.foes.size() < 4 or entry.foes.size() > 6:
			errors.append("%s: phải có 4 đến 6 quái" % label)
			continue
		var hot: Variant = entry.get("hot_cells", [])
		if not hot is Array:
			errors.append("%s: danh sách gạch nóng sai dạng" % label)
		else:
			var distinct := {}
			for cell: Variant in hot:
				_number(cell, 0, 29, label + ".hot_cells", errors)
				if distinct.has(cell):
					errors.append("%s: ô nóng trùng" % label)
				distinct[cell] = true
		var late_error := LateTerrain.check_stage(entry)
		if late_error != "":
			errors.append(label + ": " + late_error)
		if entry.has("first_clear_epilogue"):
			var ep: Variant = entry.first_clear_epilogue
			if not entry.id in [60,78,86,90,91] or not ep is Dictionary or not ep.get("id") is String or ep.id.is_empty() or not ep.get("text") is String or ep.text.is_empty():
				errors.append(label + ": kết truyện sai dạng")
			elif epilogue_ids.has(ep.id) or (entry.id==78 and ep.id!="trai-dat-an-toan") or (entry.id==86 and ep.id!="vuon-den-sang") or (entry.id==90 and (entry.goal!="supply_guard" or ep.id!="bua-com-chung")) or (entry.id==91 and (not entry.has("gate_routes") or ep.id!="loi-xom-mo-lai")):
				errors.append(label + ": mã kết truyện trùng hoặc sai")
			else:
				epilogue_ids[ep.id]=true
		var cells := {}
		for placed: Variant in entry.foes:
			if not placed is Dictionary:
				errors.append("%s: quái sai dạng" % label)
				continue
			_one_of(placed.get("foe"), foe_ids, label + ".foe", errors)
			if placed.has("shell_plates"):
				_number(placed.shell_plates, 1, 3, label + ".shell_plates", errors)
			_number(placed.get("cell"), 0, 14, label + ".cell", errors)
			if cells.has(placed.get("cell")):
				errors.append("%s: ô trùng %s" % [label, placed.get("cell")])
			cells[placed.get("cell")] = true
		if entry.has("blocked_cells"):
			var walls: Variant = entry.blocked_cells
			if not walls is Array:
				errors.append("%s: danh sách bao thóc sai dạng" % label)
			else:
				var seen_walls := {}
				for cell: Variant in walls:
					var supply_wall: bool = entry.goal == "supply_guard" and supply_error == "" and LateTerrain._integer(cell,15,29) and int(cell) in entry.supply.cells
					_number(cell, 0, 29 if supply_wall else 14, label + ".blocked_cells", errors)
					if seen_walls.has(cell) or cells.has(cell) or cell in [10,12,14]:
						errors.append("%s: bao thóc trùng quân, cọc hoặc ô" % label)
					seen_walls[cell] = true
		if entry.has("split_rule") and entry.split_rule is Dictionary:
			_one_of(entry.split_rule.get("foe"),foe_ids,label+".split.foe",errors)
			var catalog: Variant = foe_holder.get("foes",[])
			if catalog is Array:
				for foe: Variant in catalog:
					if not foe is Dictionary: continue
					if foe.get("id")==entry.split_rule.get("foe") and not foe.get("pattern") in ["near","weak"]:
						errors.append(label+": bào tử con phải đánh thường")
					if LateTerrain.final_split(entry) and foe.get("id")==entry.get("split_actor") and foe.get("pattern")!="boss":
						errors.append(label+": chỉ trùm cuối có hai pha")
		if entry.has("summon"):
			var rule: Variant = entry.summon
			if not rule is Dictionary or not rule.has_all(["actor","foe","max_count","attempt_actor_turn","candidate_cells"]):
				errors.append("%s: sai luật gọi đàn" % label)
			else:
				_one_of(rule.foe,foe_ids,label + ".summon.foe",errors)
				_number(rule.max_count,1,2,label + ".summon.max_count",errors)
				_number(rule.attempt_actor_turn,1,20,label + ".summon.attempt_actor_turn",errors)
				var callers := 0
				for placed: Variant in entry.foes:
					if placed is Dictionary and placed.get("foe") == rule.actor: callers += 1
				if callers != 1 or rule.actor == rule.foe: errors.append("%s: chủ đàn không hợp lệ" % label)
				if not rule.candidate_cells is Array or rule.candidate_cells.is_empty():
					errors.append("%s: thiếu ô tiếp viện" % label)
				else:
					var destinations := {}
					for cell: Variant in rule.candidate_cells:
						_number(cell,0,14,label + ".summon.candidate_cells",errors)
						if destinations.has(cell): errors.append("%s: trùng ô tiếp viện" % label)
						destinations[cell] = true


static func _check_economy(eco: Dictionary, dog_ids: Array, item_ids: Array, errors: Array[String]) -> void:
	var keys := [
		"growth", "skill_tier_levels", "level_cost_per_level", "star_cost", "slot_cost_per_level",
		"stage_reward", "story_shards", "daily", "replay", "foe_pm", "synergy", "start_dog",
		"guests", "arrivals", "drop_tier_last_stage", "drops",
	]
	var missing := keys.filter(func(k: String) -> bool: return not eco.has(k))
	if not missing.is_empty():
		errors.append("economy: thiếu khóa %s" % [missing])
		return
	for group: String in ["growth", "stage_reward", "daily", "replay", "foe_pm"]:
		for name: String in eco[group]:
			_number(eco[group][name], 0, 100000, "economy.%s.%s" % [group, name], errors)
	_number(eco.level_cost_per_level, 1, 100000, "level_cost_per_level", errors)
	_number(eco.slot_cost_per_level, 1, 100000, "slot_cost_per_level", errors)
	if eco.star_cost.size() != 4:
		errors.append("star_cost phải có 4 mức")
	for value: Variant in eco.star_cost:
		_number(value, 1, 100000, "star_cost", errors)
	_one_of(eco.start_dog, dog_ids, "start_dog", errors)
	for id: Variant in eco.guests + [eco.story_shards.get("dog")]:
		_one_of(id, dog_ids, "economy.dog", errors)
	var dom_count := 0
	for arrival: Dictionary in eco.arrivals:
		_one_of(arrival.get("dog"), dog_ids, "arrivals", errors)
		if arrival.get("dog") == "dom":
			dom_count += 1
			_number(arrival.get("stage"), 82, 82, "arrivals.dom", errors)
		else:
			_number(arrival.get("stage"), 1, 60, "arrivals.stage", errors)
	if dom_count != 1: errors.append("arrivals: M82 cần đúng một biên nhận Đốm")
	if not eco.drop_tier_last_stage is Array or eco.drop_tier_last_stage.is_empty() or not eco.drop_tier_last_stage.back() is int:
		errors.append("drops: thiếu giới hạn bậc đồ")
	elif eco.drops.size() > int(eco.drop_tier_last_stage.back()):
		errors.append("drops: màn rơi đồ vượt bậc đã có")
	for id: Variant in eco.drops:
		_one_of(id, item_ids, "drops", errors)
