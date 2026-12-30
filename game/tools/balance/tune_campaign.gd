extends SceneTree
## Đo và chỉnh tune_pm màn 22-78 bằng Player, Progression và DogBattle thật.
## Người chơi tham chiếu là sàn "không cày": quà ngày một lần, thưởng từng màn, không đánh lại.
## Màn đố: thế mặc định và thế giữ từ màn trước đều thua, 6..24 trong 60 nước đi một con thắng,
## ưu tiên mức có ít nhất một kiểu xếp theo vai (Lib.FORMATIONS) thắng để không thành tường.
## Màn nghỉ (x1, x4, x8), màn 1-21 và màn 79-91 (dạy luật riêng, đội mặc định phải qua được) giữ nguyên.
##   godot --headless --path game -s res://tools/balance/tune_campaign.gd -- kết-quả.json [check]
const Pacing := preload("res://tools/balance/pacing.gd")
const Lib := preload("res://tools/balance/lib.gd")
const DEFAULT: Array[int] = [22, 16, 18, 25, 29]
const FIRST := 22
const LAST := 78
const LOW := 6.0 / 60.0
const HIGH := 24.0 / 60.0
const AIM := 10.0 / 60.0
## Nhân sức quái quá mức này nghĩa là màn cần đổi đội quái hay luật, không phải đổi số.
const MAX_RATIO := 4.5
static func breather(n: int) -> bool:
	return n % 10 in [1, 4, 8]


## Xếp lại đội hình cho hợp màn có ô chặn, người đưa thư hoặc ô giữ đèn.
static func legal(cells: Array[int], size: int, stage: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var walls: Array = stage.get("blocked_cells", []).map(func(x: Variant) -> int: return int(x))
	for cell: int in cells + DEFAULT + range(15, 30):
		if out.size() < size and not cell in out and not cell in walls:
			out.append(cell)
	var need: Array = []
	if stage.goal == "relay":
		need = [int(stage.relay.start)]
	if stage.goal == "paired_repair":
		need = stage.paired_starts.map(func(x: Variant) -> int: return int(x))
	for i: int in need.size():
		if not need[i] in out and i < out.size():
			out[i] = need[i]
	return out


static func fight(n: int, squad: Array[Dictionary], cells: Array[int]) -> DogBattle:
	var stage := Progression.stage_for_battle(n)
	if DogBattle.check(stage, cells, squad, Progression.foe_pm(n)) != "":
		return null
	var battle := DogBattle.create(stage, cells, squad, Progression.foe_pm(n))
	battle.record_events = false
	battle.run()
	return battle


static func won(battle: DogBattle) -> bool:
	return battle != null and battle.outcome == "won"


## Kết quả một màn ở tune hiện tại.
static func look(n: int, squad: Array[Dictionary], carried: Array[int]) -> Dictionary:
	var stage := Progression.stage_for_battle(n)
	var base := legal(DEFAULT, squad.size(), stage)
	var kept := legal(carried, squad.size(), stage)
	var wins: Array = []
	var tried := 0
	for i: int in squad.size():
		for cell: int in range(15, 30):
			if cell in base:
				continue
			var moved := base.duplicate()
			moved[i] = cell
			var battle := fight(n, squad, moved)
			if battle != null:
				tried += 1
				if won(battle):
					wins.append([moved, battle])
		for j: int in range(i + 1, squad.size()):
			var swapped := base.duplicate()
			swapped[i] = base[j]
			swapped[j] = base[i]
			var battle := fight(n, squad, swapped)
			if battle != null:
				tried += 1
				if won(battle):
					wins.append([swapped, battle])
	var by_role: Array = []
	var team: Array = squad.map(func(unit: Dictionary) -> String: return unit.id)
	for template: int in Lib.FORMATIONS.size():
		var cells := legal(Lib.cells_for(team, template), squad.size(), stage)
		var battle := fight(n, squad, cells)
		if won(battle):
			by_role.append([cells, battle])
	var first := fight(n, squad, base)
	var again := fight(n, squad, kept)
	return {"base": base, "kept": kept, "base_battle": first, "kept_battle": again,
		"default": won(first), "carried": won(again), "wins": wins, "roles": by_role,
		"share": float(wins.size()) / maxi(1, tried)}


static func puzzle_ok(seen: Dictionary, strict: bool) -> bool:
	return not seen.default and seen.share >= LOW and seen.share <= HIGH \
		and not (strict and (seen.carried or seen.roles.is_empty()))


static func _tune(n: int, squad: Array[Dictionary], carried: Array[int]) -> Dictionary:
	var row := GameData.stage(n)
	var original := int(row.tune_pm)
	var seen := look(n, squad, carried)
	if puzzle_ok(seen, true):
		return seen
	var best := {}
	var best_score := INF
	# Đường lui khi dải 6..24 bị nhảy cóc: thế mặc định thua mà vẫn còn cách thắng.
	var spare := {}
	var easy := 0
	var hard := 0
	var tune := original
	for step: int in 28:
		row.tune_pm = tune
		if step > 0:
			seen = look(n, squad, carried)
		if not seen.default and not seen.wins.is_empty() and (spare.is_empty() or seen.share > spare.share):
			spare = seen
			spare["tune"] = tune
		if puzzle_ok(seen, false) and tune <= original * MAX_RATIO:
			var score: float = absf(seen.share - AIM) + (1.0 if seen.carried else 0.0) + (0.5 if seen.roles.is_empty() else 0.0)
			if score < best_score:
				best = seen
				best["tune"] = tune
				best_score = score
			if not seen.carried and not seen.roles.is_empty() and absf(seen.share - AIM) <= 6.0 / 60.0:
				break
		# Quá dễ: thế mặc định thắng, quá nhiều nước thắng, hoặc thế cũ vẫn thắng.
		if seen.default or seen.share > HIGH or (seen.carried and seen.share >= LOW):
			easy = tune
			tune = (tune + hard) / 2 if hard > 0 else roundi(tune * 1.15)
		else:
			hard = tune
			tune = (tune + easy) / 2 if easy > 0 else roundi(tune / 1.15)
		if easy > 0 and hard > 0 and hard - easy <= 2:
			break
	if best.is_empty():
		best = spare
	row.tune_pm = best.get("tune", original)
	return best if not best.is_empty() else look(n, squad, carried)


## Đi hết các màn đố. check_only: chỉ đo, không đổi tune_pm.
static func walk(check_only: bool, quiet: bool = false) -> Array:
	var player := Player.new(Player.default_state(), func() -> String: return "2027-01-01")
	var state := player.state
	player.claim_daily()
	var carried: Array[int] = DEFAULT.duplicate()
	var out: Array = []
	for n: int in range(1, LAST + 1):
		if player.frontier_story_pending():
			var meta: Dictionary = GameData.stage(state.claimed).get("first_clear_epilogue", {})
			player.see("epilogue:" + str(meta.get("id", "")))
		Pacing.spend(player, {})
		var squad := player.squad_for_stage(n)
		var old := int(GameData.stage(n).tune_pm)
		var seen := look(n, squad, carried) if check_only or n < FIRST or breather(n) else _tune(n, squad, carried)
		var level := 0
		for id: String in state.team:
			level += int(state.dogs[id].level)
		# Người biết đổi: giữ được thì giữ, rồi mặc định, rồi xếp theo vai, rồi một nước.
		var pick: DogBattle = null
		var cells: Array[int] = []
		for option: Array in [[seen.kept, seen.kept_battle], [seen.base, seen.base_battle]] + seen.roles + seen.wins:
			if won(option[1]):
				cells.assign(option[0])
				pick = option[1]
				break
		var row := {"n": n, "old": old, "new": int(GameData.stage(n).tune_pm), "default": seen.default,
			"carried": seen.carried, "share": snappedf(seen.share, 0.001), "wins": seen.wins.size(),
			"level": level / state.team.size(), "breather": breather(n), "goal": GameData.stage(n).goal, "roles": seen.roles.size()}
		out.append(row)
		if not quiet:
			print("ROW ", JSON.stringify(row))
		if pick == null:
			# Không còn cách thắng nào đã thử: dừng để báo.
			print("STUCK ", n)
			break
		var got := player.claim_stage(n, pick)
		if not got.ok:
			print("CLAIM_FAIL ", n, " ", got.reason)
			break
		carried = cells
	return out


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := walk(args.size() > 1 and args[1] == "check")
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	quit(0)
