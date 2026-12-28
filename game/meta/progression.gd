class_name Progression
extends RefCounted
## Tính chỉ số, giá và độ khó. Chỉ số nguyên, không giữ trạng thái.


static func level_pm(level: int) -> int:
	return 1000 + GameData.economy().growth.level_step_pm * (level - 1)


static func star_pm(star: int) -> int:
	return 1000 + GameData.economy().growth.star_step_pm * (star - 1)


## Cơm để lên từ cấp `level`.
static func level_cost(level: int) -> int:
	return GameData.economy().level_cost_per_level * level


## Mảnh để lên từ sao `star`; 0 nếu đã tối đa.
static func star_cost(star: int) -> int:
	var costs: Array = GameData.economy().star_cost
	return costs[star - 1] if star >= 1 and star <= costs.size() else 0


## Đá rèn để nâng một rãnh từ cấp `level`.
static func slot_cost(level: int) -> int:
	return GameData.economy().slot_cost_per_level * level


## Bậc chiêu 1..4.
static func skill_tier(level: int) -> int:
	var tier := 1
	for need: int in GameData.economy().skill_tier_levels:
		if level >= need:
			tier += 1
	return tier


## Hệ số quái của màn, phần nghìn, gồm cả tune_pm của màn.
static func foe_pm(stage: int) -> int:
	return foe_pm_with_tune(stage, int(GameData.stage(stage).get("tune_pm",1000)))


## Detached authored fixtures use the same historical integer-round curve.
static func foe_pm_with_tune(stage: int, tune_pm: int) -> int:
	var rule: Dictionary = GameData.economy().foe_pm
	var pm := 1000
	for n: int in range(2, stage + 1):
		pm = _mul(pm, rule.early_pm if n <= rule.early_last else rule.late_pm)
	if stage % int(rule.boss_every) == 0:
		pm = _mul(pm, rule.boss_pm)
	return _mul(pm, tune_pm)


## Phần cộng của đồ trên một cún, đơn vị 1/20000 (giữ được nửa của khăn).
## gear: {slot: {item, tier}}, slot_levels: {slot: cấp rãnh}.
static func gear_bonus(gear: Dictionary, slot_levels: Dictionary) -> Dictionary:
	var out := {"hp": 0, "power": 0, "speed": 0}
	var eco: Dictionary = GameData.economy().growth
	for slot: String in gear:
		var worn: Dictionary = gear[slot]
		var tier_pm: int = GameData.gear().tiers[int(worn.tier) - 1].pm
		var v: int = tier_pm * 10 + int(eco.slot_step_per_10000) * int(slot_levels.get(slot, 1))
		match slot:
			"collar":
				out.power += 2 * v
			"vest":
				out.hp += 2 * v
			"band":
				out.hp += v
				out.power += v
			"paws":
				out.speed += _mul(2 * v, eco.paws_speed_pm)
	return out


## Số món của mỗi bộ đang mặc.
static func set_counts(gear: Dictionary) -> Dictionary:
	var counts := {}
	for slot: String in gear:
		var id: String = GameData.item(gear[slot].item).set
		counts[id] = int(counts.get(id, 0)) + 1
	return counts


## Thưởng phối hợp {hp, power}, phần nghìn. Cùng vai thì lấy mức cao nhất đã đạt.
static func synergy(team_ids: Array) -> Dictionary:
	var roles := {}
	for id: String in team_ids:
		var role: String = GameData.dog(id).role
		roles[role] = int(roles.get(role, 0)) + 1
	var best := {}
	for rule: Dictionary in GameData.economy().synergy:
		var have: int = roles.size() if rule.role == "all" else int(roles.get(rule.role, 0))
		if have >= rule.count:
			best[rule.role] = rule
	var out := {"hp": 0, "power": 0}
	for rule: Dictionary in best.values():
		for stat: String in out:
			if rule.stat == stat or rule.stat == "both":
				out[stat] += rule.pm
	return out


## Chỉ số của một cún. with_sets = false để xem riêng phần đồ.
static func stats(dog_id: String, build: Dictionary, slot_levels: Dictionary, team_ids: Array,
		with_sets: bool = true) -> Dictionary:
	var dog := GameData.dog(dog_id)
	var gear: Dictionary = build.get("gear", {})
	var bonus := gear_bonus(gear, slot_levels)
	var set4 := ""
	if with_sets:
		var counts := set_counts(gear)
		for entry: Dictionary in GameData.gear().sets:
			var count: int = counts.get(entry.id, 0)
			if count >= 2:
				bonus[entry.two.stat] += 20 * int(entry.two.pm)
			if count >= 4:
				set4 = entry.four
	var team := synergy(team_ids)
	var grown: int = level_pm(build.level) * star_pm(build.star)
	# Một lần làm tròn duy nhất: cấp × sao (1/10^6) × đồ (1/20000) × phối hợp (1/1000).
	var hp: int = int(dog.hp) * grown * (20000 + bonus.hp) * (1000 + team.hp)
	var power: int = int(dog.power) * grown * (20000 + bonus.power) * (1000 + team.power)
	return {
		"hp": _div(hp, 20_000_000_000_000),
		"power_m": _div(power, 20_000_000_000),
		"speed": _div(int(dog.speed) * (20000 + bonus.speed), 20000),
		"set4": set4,
	}


## Cún đầy đủ cho DogBattle. build: {level, star, gear}; slot_levels: 4 rãnh chung của đội.
static func build_unit(dog_id: String, build: Dictionary, slot_levels: Dictionary,
		team_ids: Array) -> Dictionary:
	var dog := GameData.dog(dog_id)
	var out := stats(dog_id, build, slot_levels, team_ids)
	out.merge({
		"id": dog_id, "name": dog.name, "art": dog.art, "role": dog.role, "range": dog.range,
		"armor_pm": dog.armor_pm, "skill": dog.skill.duplicate(),
		"skill_pm": dog.tier_pm[skill_tier(build.level) - 1],
		"start_gauge": 500 if out.set4 == "chay" else 0,
	})
	# Gauge skills benefit from equipment speed; leave base cadence unchanged.
	for key: String in ["gauge", "cut"]:
		if out.skill.kind in ["howl", "trick"] and out.skill.has(key):
			out.skill[key] = _div(int(out.skill[key]) * int(out.speed), int(dog.speed))
	return out


## Màn n cho DogBattle, chỉ số quái chưa nhân foe_pm. {} nếu không có màn.
static func stage_for_battle(n: int) -> Dictionary:
	return encounter_from_row(GameData.stage(n))


## Compile the same authored row shape for both the campaign and private scenario tests.
static func encounter_from_row(stage: Dictionary) -> Dictionary:
	if stage.is_empty():
		return {}
	if stage.get("goal") == "supply_guard" or stage.has("supply"):
		if LateTerrain.check_supply(stage, GameData.data().foes.foes) != "": return {}
	if stage.has("gate_routes") and LateTerrain.check_gate_routes(stage, GameData.data().foes.foes)!="": return {}
	var foes: Array[Dictionary] = []
	for placed: Dictionary in stage.foes:
		var foe := GameData.foe(placed.foe)
		var entry := {"shell": foe.get("shell", false), "cell": placed.cell}
		for key: String in ["id", "name", "art", "tag", "hp", "power", "speed", "range", "pattern"]:
			entry[key] = foe[key]
		# Chỉ Cua Gốm ở cuối chương 3 mang giáp nung; giữ nguyên bản gặp ở màn 15.
		if placed.has("shell_plates"):
			entry.shell_plates = placed.shell_plates
			entry.pattern = "boss"
		foes.append(entry)
	var encounter := {"id": int(stage.id), "name": stage.name, "goal": stage.goal, "foes": foes}
	for key: String in ["hot_cells", "blocked_cells", "conceal_cells", "current_cells", "light_cells", "cable_poles", "gust_pattern", "paired_starts", "paired_plates"]:
		if stage.has(key):
			encounter[key] = stage[key].duplicate(true)
	if stage.get("goal") == "supply_guard":
		encounter.supply = stage.supply.duplicate(true)
	if stage.has("gate_routes"):
		encounter.gate_routes=stage.gate_routes.duplicate(true)
	if stage.has("paired_need_ticks"):
		encounter.paired_need_ticks = int(stage.paired_need_ticks)
	if stage.has("split_rule"):
		var split: Dictionary = stage.split_rule.duplicate(true)
		split.template = GameData.foe(split.foe).duplicate(true)
		encounter.split_actor = stage.split_actor
		encounter.split_rule = split
	if stage.has("summon"):
		var summon: Dictionary = stage.summon.duplicate(true)
		summon.template = GameData.foe(summon.foe).duplicate(true)
		encounter.summon = summon
	for key: String in ["scare", "first_clear_epilogue", "relay"]:
		if stage.has(key):
			encounter[key] = stage[key].duplicate(true)
	if stage.has("magnet_actor"):
		encounter.magnet_actor = stage.magnet_actor
		encounter.magnet_anchor = stage.magnet_anchor
		encounter.magnet_radius = stage.magnet_radius
	if stage.has("mirror_actor"):
		encounter.mirror_actor = stage.mirror_actor
		encounter.mirror_initial_side = stage.mirror_initial_side
	if stage.has("gust_actor"):
		encounter.gust_actor = stage.gust_actor
	if stage.has("cable_charge_actor"):
		encounter.cable_charge_actor = stage.cable_charge_actor
	if stage.has("net_charge_actor"):
		encounter.net_charge_actor = stage.net_charge_actor
	if stage.has("range_penalty"):
		encounter.range_penalty = stage.range_penalty
	return encounter


static func _mul(value: int, pm: int) -> int:
	return _div(value * pm, 1000)


## Chia làm tròn nửa lên, chỉ cho số không âm.
@warning_ignore("integer_division")
static func _div(value: int, by: int) -> int:
	return (value + by / 2) / by
