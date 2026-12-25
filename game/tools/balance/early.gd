## Phiên chơi đầu (màn 1-9) như người chơi thật: Player, Progression, DogBattle.
extends RefCounted

const Lib := preload("res://tools/balance/lib.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
const DEFAULT: Array[int] = [22, 16, 18, 25, 29]
const MEALS := ["", "chao", "comnam", "xuong"]


## Trạng thái người chơi bình thường lúc tới màn n: nhận quà ngày đầu, qua từng màn, lên cấp và mặc đồ.
static func arrival(n: int) -> Player:
	var player := Player.new(Player.default_state(), func() -> String: return "2027-01-01")
	player.claim_daily()
	for k in range(1, n):
		Pacing.spend(player, {})
		player.claim_stage(k)
	Pacing.spend(player, {})
	return player


## Cùng đàn đó nhưng đổi cấp: delta < 0 bớt cấp; raw = cấp 1, không đồ (chưa nâng gì).
static func variant(player: Player, delta: int, raw: bool, meal: String = "") -> Player:
	var state: Dictionary = player.state.duplicate(true)
	for id: String in state.dogs:
		state.dogs[id].level = 1 if raw else maxi(1, state.dogs[id].level + delta)
		if raw:
			state.dogs[id].gear = {}
	if raw:
		for slot: String in state.slots:
			state.slots[slot] = 1
	if meal != "":
		state.meal = {"id": meal, "left": 5}
	return Player.new(state, func() -> String: return "2027-01-01")


static func fight(n: int, squad: Array[Dictionary], cells: Array[int]) -> Array:
	var battle := Lib.fight(Progression.stage_for_battle(n), cells, squad, Progression.foe_pm(n))
	var taken := 0.0
	var total := 0.0
	for i in squad.size():
		taken += battle.units[i].stat_taken
		total += battle.units[i].max_hp
	return [int(battle.outcome == "won"), squad.size() - int(battle.result().units_left), roundi(100.0 * taken / total)]


## Số thế "một nước" (50 lần dời, 10 lần đổi chỗ) từ thế mặc định mà thắng.
static func singles(n: int, squad: Array[Dictionary]) -> int:
	var wins := 0
	for i in 5:
		for cell in range(15, 30):
			if cell in DEFAULT:
				continue
			var moved := DEFAULT.duplicate()
			moved[i] = cell
			wins += fight(n, squad, moved)[0]
		for j in range(i + 1, 5):
			var swapped := DEFAULT.duplicate()
			swapped[i] = DEFAULT[j]
			swapped[j] = DEFAULT[i]
			wins += fight(n, squad, swapped)[0]
	return wins


## Mọi số của một màn ở một tune. foes rỗng thì giữ đội quái trong dữ liệu.
static func measure(n: int, tune: int, foes: Array, with_singles: bool) -> Dictionary:
	var stage := GameData.stage(n)
	stage.tune_pm = tune
	if not foes.is_empty():
		stage.foes = foes
	var player := arrival(n)
	var levels: Array = player.state.team.map(func(id: String) -> int: return player.state.dogs[id].level)
	var out := {"tune": tune, "levels": levels}
	var cases := {"raw": variant(player, 0, true), "normal": variant(player, 0, false), "minus2": variant(player, -2, false)}
	for name: String in cases:
		out[name] = fight(n, cases[name].squad_for_stage(n), DEFAULT)
		if with_singles:
			out[name + "_singles"] = singles(n, cases[name].squad_for_stage(n))
	for meal: String in MEALS.slice(1):
		out["raw_" + meal] = fight(n, variant(player, 0, true, meal).squad_for_stage(n), DEFAULT)
		out["normal_" + meal] = fight(n, variant(player, 0, false, meal).squad_for_stage(n), DEFAULT)
		if with_singles:
			out["normal_%s_singles" % meal] = singles(n, variant(player, 0, false, meal).squad_for_stage(n))
	return out
