## Người chơi mô phỏng dùng Player, Progression và DogBattle thật. Màn đã ra đánh thật;
## màn chưa có tới 60 tạm qua khi sức mạnh đội đủ theo đường khớp (P cần = hệ số quái của màn x need_ratio).
extends RefCounted

const Lib := preload("res://tools/balance/lib.gd")
const DAYS := 90
const SAMPLES := [1, 3, 7, 14, 21]


## Sức mạnh một con so với cấp 1: căn (máu x lực), nhân hệ số bậc chiêu đã đo.
static func dog_power(id: String, build: Dictionary, slots: Dictionary, team: Array, skill: Array) -> float:
	var stats := Progression.stats(id, build, slots, team)
	var dog := GameData.dog(id)
	return sqrt(float(stats.hp) * stats.power_m / (float(dog.hp) * dog.power * 1000.0)) * float(skill[Progression.skill_tier(build.level) - 1])


static func team_power(state: Dictionary, team: Array, skill: Array) -> float:
	var total := 0.0
	for id: String in team:
		total += dog_power(id, state.dogs.get(id, {"level": 1, "star": 1, "gear": {}}), state.slots, team, skill)
	return total / team.size()


## Chỉ trong bộ nhớ: thêm màn giả 21-60 và đồ rơi của chúng để Player phát thưởng như màn thật.
static func extend_data() -> void:
	var data := GameData.data()
	var stages: Array = data.campaign.stages
	var drops: Array = data.economy.drops
	for n in range(stages.size() + 1, 61):
		stages.append({"id": n, "goal": "eliminate", "foes": [], "tune_pm": 1000})
	# Đồ rơi nằm trong economy, mà lib.patch() có thể đã trả nó về bản gốc: kiểm riêng.
	for n in range(drops.size(), 60):
		drops.append(drops[n % 20])


static func spend(player: Player, pref: Dictionary) -> void:
	var state := player.state
	for id: String in state.team:
		while player.star_up(id).ok:
			pass
	# Mảnh dồn cho con trong đội ít sao nhất.
	var focus: String = state.team[0]
	for id: String in state.team:
		if state.dogs[id].star < state.dogs[focus].star:
			focus = id
	player.set_focus(focus)
	while true:
		var low: String = state.team[0]
		for id: String in state.team:
			if state.dogs[id].level < state.dogs[low].level:
				low = id
		if not player.level_up(low).ok:
			break
	while true:
		var slot: String = GameData.SLOTS[0]
		for other: String in GameData.SLOTS:
			if state.slots[other] < state.slots[slot]:
				slot = other
		if not player.slot_up(slot).ok:
			break
	for id: String in state.team:
		for slot: String in GameData.SLOTS:
			var best := ""
			var best_score := _score(state.dogs[id].gear.get(slot, {}), slot, pref.get(id, ""))
			for key: String in state.bag:
				var item := GameData.item(key.get_slice(":", 0))
				if item.slot != slot:
					continue
				var score := _score({"item": item.id, "tier": int(key.get_slice(":", 1))}, slot, pref.get(id, ""))
				if score > best_score:
					best = key
					best_score = score
			if best != "":
				player.equip(id, slot, best.get_slice(":", 0), int(best.get_slice(":", 1)))


static func _score(worn: Dictionary, slot: String, build: String) -> int:
	if worn.is_empty():
		return 0
	var wanted := false
	if build != "":
		var index := GameData.SLOTS.find(slot)
		wanted = GameData.item(worn.item).set == Lib.BUILDS[build][index / 2]
	return int(worn.tier) * 2 + int(wanted)


## spec: per_day, seed, pref {cún: bộ}, skill [4 hệ số], need_ratio. Trả số liệu một người chơi.
static func simulate(spec: Dictionary) -> Dictionary:
	extend_data()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.seed)
	var day := [0]
	var today := func() -> String: return Time.get_date_string_from_unix_time(1800000000 + day[0] * 86400)
	var player := Player.new(Player.default_state(), today)
	var state := player.state
	var per_day := int(spec.per_day)
	var reached := {}
	var tried := {}
	var last_new := 0
	var gap := 0
	var wall := 0
	var wall_stage := 0
	var stage_since := 0
	var clear_day := 0
	var losses := {}
	var marks := ""
	var trace := []
	for d in range(1, DAYS + 1):
		day[0] = d
		player.claim_daily()
		for battle_index in per_day:
			spend(player, spec.pref)
			var n: int = state.claimed + 1
			if n > 60:
				break
			var mark := str(state.dogs, state.slots)
			if mark != marks:
				marks = mark
				tried.clear()
			var won := false
			var attempted := false
			if not GameData.stage(n).foes.is_empty():
				var choice := _choose(player, n, tried, rng)
				if not choice.is_empty():
					attempted = true
					var squad: Array[Dictionary] = choice.squad
					var stage := Progression.stage_for_battle(n)
					won = Lib.fight(stage, Lib.cells_for(choice.team, choice.template), squad, Progression.foe_pm(n)).outcome == "won"
					if not won:
						losses[n] = int(losses.get(n, 0)) + 1
			else:
				var power := team_power(state, state.team, spec.skill)
				won = power >= float(spec.need_ratio) * Progression.foe_pm(n)
				attempted = won
			if won:
				player.claim_stage(n)
				wall = maxi(wall, d - stage_since)
				if d - stage_since >= wall:
					wall_stage = n
				stage_since = d
				tried.clear()
				if n == 60:
					clear_day = d
			elif not attempted:
				player.replay_reward(maxi(1, state.claimed))
		# "Có gì mới": qua màn mới, lên sao hoặc lên bậc chiêu.
		var news := str(state.claimed)
		for id: String in state.team:
			news += "|%d:%d" % [state.dogs[id].star, Progression.skill_tier(state.dogs[id].level)]
		if news != tried.get("news", "") and news != str(reached.get("news", "")):
			if clear_day == 0 or clear_day == d:
				gap = maxi(gap, d - last_new)
			last_new = d
			reached["news"] = news
		# [ngày, màn đã qua, sức đội, sức màn kế cần (màn 21+)].
		trace.append([d, state.claimed, snappedf(team_power(state, state.team, spec.skill), 0.01),
			snappedf(float(spec.need_ratio) * Progression.foe_pm(mini(60, state.claimed + 1)), 0.01)])
		if d in SAMPLES:
			reached["d%d" % d] = state.claimed
		if clear_day > 0:
			break
	for sample: int in SAMPLES:
		if not reached.has("d%d" % sample):
			reached["d%d" % sample] = state.claimed
	if clear_day == 0:
		wall = maxi(wall, DAYS - stage_since)
		wall_stage = state.claimed + 1
	reached.erase("news")
	reached.merge({"clear_day": clear_day if clear_day > 0 else DAYS + 1, "wall": wall, "wall_stage": wall_stage,
		"gap": gap, "stuck": int(clear_day == 0), "final": state.claimed})
	var max_build := {"level": 60, "star": 5, "gear": Lib.gear_for("san4", 3)}
	var max_state := {"dogs": {}, "slots": {"collar": 20, "vest": 20, "band": 20, "paws": 20}}
	for id: String in state.team:
		max_state.dogs[id] = max_build
	reached["margin"] = team_power(max_state, state.team, spec.skill) / (float(spec.need_ratio) * Progression.foe_pm(60))
	reached["at60_level"] = state.dogs[state.team[0]].level
	reached["at60_star"] = state.dogs[state.team[0]].star
	reached["at60_slot"] = state.slots.collar
	reached["losses"] = losses
	reached["trace"] = trace
	return reached


## Người chơi không hoàn hảo: lần đầu xếp kiểu quen, thua thì thử kiểu khác (ngẫu nhiên),
## đôi khi đổi Bánh Bao hoặc Đậu vào. Đã thử hết thì trả {} (đi đánh lại màn cũ).
static func _choose(player: Player, n: int, tried: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var state := player.state
	var base: Array = player.team_for_stage(n)
	var options := []
	for template in 6:
		options.append([template, ""])
		for swap: Array in [["bao", "lap"], ["dau", "bap"]]:
			if state.dogs.has(swap[0]) and swap[1] in base and not swap[0] in base:
				options.append([template, swap[0]])
	options = options.filter(func(o: Array) -> bool: return not tried.has("%s%s" % [o[0], o[1]]))
	if options.is_empty() or tried.size() >= 10:
		return {}
	var pick: Array = [0, ""] if tried.is_empty() else options[rng.randi_range(0, options.size() - 1)]
	tried["%s%s" % [pick[0], pick[1]]] = true
	var team := base.duplicate()
	var squad := player.squad_for_stage(n)
	if pick[1] != "":
		var out: String = "lap" if pick[1] == "bao" else "bap"
		team[team.find(out)] = pick[1]
		squad.clear()
		for id: String in team:
			var build: Dictionary = state.dogs[id] if state.dogs.has(id) else {"level": 1, "star": 1, "gear": {}}
			squad.append(Progression.build_unit(id, build, state.slots, team))
	return {"team": team, "squad": squad, "template": pick[0]}
