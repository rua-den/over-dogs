## Một tiến trình của máy cân bằng: godot --headless --path game --script res://tools/balance/worker.gd
##   -- --spec=<tệp> --part=i/n --out=<tệp>
## Mỗi việc trả {khóa: [số]}; run.mjs cộng các phần theo khóa.
extends SceneTree

const Lib := preload("res://tools/balance/lib.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
const Early := preload("res://tools/balance/early.gd")

var _out := {}
var _lineups := {}
var _teams := []


func _init() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1]
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args.spec))
	var part := int(args.part.get_slice("/", 0))
	var parts := int(args.part.get_slice("/", 1))
	var all := Lib.lineups()
	for group: String in all:
		for lineup: Dictionary in all[group]:
			_lineups[lineup.name] = lineup
	_teams = Lib.team_list()
	var jobs: Array = spec.jobs
	for index in jobs.size():
		if index % parts == part:
			var job: Dictionary = jobs[index]
			Lib.patch(job.get("patch", {}))
			call("_job_" + job.task, job)
	var file := FileAccess.open(args.out, FileAccess.WRITE)
	file.store_string(JSON.stringify(_out))
	file.close()
	quit()


func _add(key: String, values: Array) -> void:
	if not _out.has(key):
		_out[key] = values
		return
	for i in values.size():
		_out[key][i] += values[i]


## foe_pm để trung bình mọi đội thắng 50% trước một đội hình quái.
func _job_calibrate(job: Dictionary) -> void:
	var stage := Lib.stage_from(_lineups[job.lineup])
	var sample := []
	for i in range(0, _teams.size(), int(job.get("every", 4))):
		var team: Array = _teams[i]
		var units := Lib.squad(team, job.phase)
		for f: float in job.formations:
			sample.append([Lib.cells_for(team, int(f)), units])
	var low := log(100.0)
	var high := log(60000.0)
	for step in 9:
		var pm := int(exp((low + high) / 2.0))
		var wins := 0
		for entry: Array in sample:
			wins += int(Lib.fight(stage, entry[0], entry[1], pm).outcome == "won")
		if wins * 2 > sample.size():
			low = (low + high) / 2.0
		else:
			high = (low + high) / 2.0
	_add("%s|%s" % [job.phase, job.lineup], [int(exp((low + high) / 2.0))])


## Mọi đội (hoặc 1/every số đội) trước một đội hình quái: [thắng, trận, lượt quái, thanh quái bị lùi].
func _job_teams(job: Dictionary) -> void:
	var stage := Lib.stage_from(_lineups[job.lineup])
	for i in range(int(job.get("from", 0)), _teams.size(), int(job.get("every", 1))):
		var team: Array = _teams[i]
		var units := Lib.squad(team, job.phase)
		var row := [0, 0, 0, 0]
		for f: float in job.formations:
			var battle := Lib.fight(stage, Lib.cells_for(team, int(f)), units, int(job.foe_pm))
			row[0] += int(battle.outcome == "won")
			row[1] += 1
			for u in battle.units:
				if u.is_foe:
					row[2] += u.acts
				else:
					row[3] += u.stat_gauge_cut
		_add("%s|%s|%d" % [job.get("tag", ""), job.phase, i], row)


## Một con mặc từng bộ, bốn con kia mặc đồ trung tính.
func _job_gear(job: Dictionary) -> void:
	var stage := Lib.stage_from(_lineups[job.lineup])
	var with_dog := _teams.filter(func(team: Array) -> bool: return job.dog in team)
	for i in range(0, with_dog.size(), int(job.every)):
		var team: Array = with_dog[i]
		for build: String in Lib.BUILDS:
			var units := Lib.squad(team, "late", job.dog, build)
			for f: float in job.formations:
				var battle := Lib.fight(stage, Lib.cells_for(team, int(f)), units, int(job.foe_pm))
				_add("%s|%s" % [job.dog, build], [int(battle.outcome == "won"), 1])


## Đội tham chiếu của một màn: từng đội x từng mẫu đội hình, ở cùng cấp.
func _reference(job: Dictionary) -> Array:
	var sample := []
	var slots := {"collar": 1, "vest": 1, "band": 1, "paws": 1}
	for team: Array in job.teams:
		var units: Array[Dictionary] = []
		for id: String in team:
			var unit := Progression.build_unit(id, {"level": int(job.level), "star": 1, "gear": {}}, slots, team)
			if job.has("skill_tier"):
				unit.skill_pm = GameData.dog(id).tier_pm[int(job.skill_tier) - 1]
			units.append(unit)
		for f: float in job.formations:
			sample.append([Lib.cells_for(team, int(f)), units])
	return sample


## foe_pm (chưa kể tune) để đội tham chiếu thắng 50% màn n, và sức mạnh của đội đó.
func _job_stage(job: Dictionary) -> void:
	var stage := Progression.stage_for_battle(int(job.n))
	var sample := _reference(job)
	var low := log(100.0)
	var high := log(30000.0)
	for step in 11:
		var pm := int(exp((low + high) / 2.0))
		var wins := 0
		for entry: Array in sample:
			wins += int(Lib.fight(stage, entry[0], entry[1], pm).outcome == "won")
		if wins * 2 > sample.size():
			low = (low + high) / 2.0
		else:
			high = (low + high) / 2.0
	var power := 0.0
	var slots := {"collar": 1, "vest": 1, "band": 1, "paws": 1}
	for team: Array in job.teams:
		for id: String in team:
			power += Pacing.dog_power(id, {"level": int(job.level), "star": 1, "gear": {}}, slots, team, [1, 1, 1, 1])
	_add(str(job.key), [int(exp((low + high) / 2.0)), power / (job.teams.size() * 5), GameData.stage(int(job.n)).tune_pm])


func _job_player(job: Dictionary) -> void:
	_out[str(job.key)] = [Pacing.simulate(job)]


func _job_early(job: Dictionary) -> void:
	_out[str(job.key)] = [Early.measure(int(job.n), int(job.tune), job.get("foes", []), job.get("singles", false))]
