class_name Expedition
extends RefCounted
## Post-campaign procedural encounters. Version one is a stable seed/wave rule, not a campaign stage.
## No mutable RNG, player state, wall clock, or battle engine of its own.
const SEED := 20261228
const RULE_VERSION := 1
const MAX_WAVE := 1000000
const MAX_SEED := 2147483646
const DATA := preload("res://data/expedition.json")
const _PRIME := 2147483647
const _RNG_MULTIPLIER := 48271

@warning_ignore_start("integer_division")

static func is_valid_seed(seed: int) -> bool:
	return seed >= 1 and seed <= MAX_SEED


static func is_valid_wave(wave: int) -> bool:
	return wave >= 1 and wave <= MAX_WAVE


## Local Park–Miller stream, mixed by wave. All products are exact and below int64 limits.
static func _advance(state: Array[int]) -> int:
	state[0] = (state[0] * _RNG_MULTIPLIER) % _PRIME
	return state[0]


static func _pick(values: Array, rng: Array[int]) -> Variant:
	return values[_advance(rng) % values.size()]


static func _budget(wave: int, boss: bool, config: Dictionary) -> int:
	var result: int
	match wave:
		1: result = int(config.budget_first)
		2: result = int(config.budget_warmup)
		3: result = int(config.budget_tutorial)
		_: result = mini(int(config.budget_plateau), int(config.budget_tutorial) + (wave - 3) * int(config.budget_step))
	return Fx.mul(result, int(config.boss_budget_pm)) if boss else result


## Normalise approximate threat across compositions without changing authored foe rows.
## Weight HP + power, range, shells and generic boss behaviour. This is an estimate,
## not a claim that every layout has identical difficulty in the real battle simulation.
static func _threat(foe: Dictionary, config: Dictionary) -> int:
	var points: int = foe.hp + foe.power * int(config.power_weight)
	points += (foe.range - 1) * int(config.range_weight)
	if foe.get("shell", false):
		points += int(config.shell_weight)
	if foe.pattern == "boss":
		points += int(config.boss_weight)
	return points


## Returns a fresh detached DogBattle input. A repeat (same version, seed, wave) is exact.
## arena_stage refers to approved existing visual backgrounds only; no terrain/goal
## rules are inherited from that source stage.
static func stage(seed: int, wave: int) -> Dictionary:
	if not is_valid_seed(seed) or not is_valid_wave(wave):
		return {}
	var rules: Dictionary = DATA.data
	var count_rule: Dictionary = rules.foe_count
	var balance: Dictionary = rules.balance
	var rng: Array[int] = [1 + (seed - 1 + wave * 104729 + RULE_VERSION * 65537) % (_PRIME - 1)]
	var biome: Dictionary = rules.biomes[0] if wave == 1 else _pick(rules.biomes, rng)
	var layout: Dictionary = _pick(rules.layouts, rng)
	var boss := wave % int(count_rule.boss_every) == 0
	var foe_count := int(count_rule.early)
	if wave == 1:
		foe_count = int(count_rule.scout)
	elif wave >= int(count_rule.full_from):
		foe_count = int(count_rule.full)
	elif wave >= int(count_rule.medium_from):
		foe_count = int(count_rule.medium)
	var foes: Array[Dictionary] = []
	var used := {}
	var total_threat := 0
	for i: int in range(foe_count):
		var id: String
		if i == 0 and boss:
			id = biome.boss
		else:
			# Front+front, back+back, front, back. At most two of one species.
			var pool: Array = biome.back if i in [2, 3, 5] else biome.front
			var offset := _advance(rng) % pool.size()
			for j: int in range(pool.size()):
				id = pool[(offset + j) % pool.size()]
				if int(used.get(id, 0)) < 2:
					break
		var foe := GameData.foe(id).duplicate(true)
		if foe.is_empty():
			return {}
		used[id] = int(used.get(id, 0)) + 1
		foe.cell = int(layout.cells[i])
		foes.append(foe)
		total_threat += _threat(foe, balance)
	var budget := _budget(wave, boss, balance)
	var foe_pm := clampi((budget + total_threat / 2) / total_threat, int(balance.min_foe_pm), int(balance.max_foe_pm))
	return {
		"id": "expedition:%d:%d:%d" % [RULE_VERSION, seed, wave],
		"mode": "expedition", "rules_version": RULE_VERSION, "seed": seed, "wave": wave,
		"arena_stage": int(biome.arena_stage), "biome": biome.id, "layout": layout.id,
		"name": "Viễn chinh · Đợt %d" % wave, "goal": "eliminate",
		"tip": "Có trùm. Tránh dồn cả đàn vào một hàng." if boss else "Xem đội hình đối thủ trước khi vào trận.",
		"max_ticks": DogBattle.MAX_TICKS, "boss": boss, "foes": foes, "foe_pm": foe_pm
	}


## Only a quote. The first-clear settlement and persistence owner decides whether it is paid.
static func reward(wave: int) -> Dictionary:
	if not is_valid_wave(wave):
		return {}
	var boss := wave % int(DATA.data.foe_count.boss_every) == 0
	return {"rice": 450 + mini(wave, 25) * 20 + (250 if boss else 0), "stone": 3 + (2 if boss else 0)}
