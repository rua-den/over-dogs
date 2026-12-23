extends SceneTree
## Chạy trận nối trận qua BattleSim, theo dõi bộ nhớ và số đối tượng.
## Chạy: godot --headless --path game --script res://tests/tools/soak.gd -- [tùy chọn]
##   --seconds=600   thời lượng thật
##   --speed=4       nhịp x4: một bước 300 ms của trận mỗi 75 ms thật
##   --turbo         bỏ nhịp, chạy nhiều bước mỗi khung hình (kiểm tra nhanh)
##   --sample=5      số giây giữa hai lần lấy mẫu
## Chỉ đo phần luật trận, không đo vẽ hình hay thời gian khung trên máy thật.

const Sim := preload("res://sim/battle_sim.gd")
const Catalog := preload("res://sim/stage_catalog.gd")

## Ngưỡng tăng cho phép từ mẫu đầu (sau khởi động) tới mẫu cuối.
const MAX_OBJECT_GROWTH := 50
const MAX_MEMORY_GROWTH := 2 * 1024 * 1024
const TURBO_BUDGET_MS := 12

var _seconds := 600.0
var _speed := 4.0
var _turbo := false
var _sample := 5.0

var _stages: Array[Dictionary]
var _squad: Array[Dictionary]
var _random := RandomNumberGenerator.new()
var _sim: Sim
var _fights := 0
var _steps := 0
var _outcomes := {}
var _elapsed := 0.0
var _owed := 0.0
var _next_sample := 0.0
var _started := 0
var _samples: Array[PackedInt64Array] = []


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--seconds": _seconds = float(value)
			"--speed": _speed = float(value)
			"--turbo": _turbo = true
			"--sample": _sample = float(value)
	_stages = Catalog.all()
	_squad = Catalog.demo_squad()
	_random.seed = 1
	_started = Time.get_ticks_msec()
	# Mẫu đầu lấy sau một chu kỳ để bộ đệm và dữ liệu màn đã nạp xong.
	_next_sample = _sample
	if not _new_fight():
		quit(1)


func _process(delta: float) -> bool:
	if _turbo:
		var until := Time.get_ticks_msec() + TURBO_BUDGET_MS
		while Time.get_ticks_msec() < until:
			_advance()
	else:
		_owed += delta * 1000.0 * _speed
		while _owed >= Sim.TICK_MS:
			_owed -= Sim.TICK_MS
			_advance()
	_elapsed = (Time.get_ticks_msec() - _started) / 1000.0
	if _elapsed >= _next_sample or _elapsed >= _seconds:
		_take_sample()
		_next_sample += _sample
	if _elapsed >= _seconds:
		_report()
		return true
	return false


func _advance() -> void:
	if _sim.outcome != "":
		_fights += 1
		_outcomes[_sim.outcome] = int(_outcomes.get(_sim.outcome, 0)) + 1
		_new_fight()
	_sim.step()
	_steps += 1


func _new_fight() -> bool:
	var cells: Array = range(15, 30)
	var formation: Array[int] = []
	for index: int in 5:
		formation.append(cells.pop_at(_random.randi_range(0, cells.size() - 1)))
	_sim = Sim.create(_stages[_fights % _stages.size()], formation, _squad)
	return _sim != null


func _take_sample() -> void:
	var sample := PackedInt64Array([
		OS.get_static_memory_usage(),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
	])
	_samples.append(sample)
	print("%6.1f s | %6d trận | bộ nhớ %d B | đối tượng %d | tài nguyên %d | nút mồ côi %d" % [
		_elapsed, _fights, sample[0], sample[1], sample[2], sample[3],
	])


func _report() -> void:
	var first := _samples[0]
	var last := _samples[-1]
	var memory := last[0] - first[0]
	var objects := last[1] - first[1]
	var passed := _samples.size() >= 3 and _fights > 0 \
			and memory <= MAX_MEMORY_GROWTH and objects <= MAX_OBJECT_GROWTH
	print("%s soak (%s): %.1f s, %d trận, %d bước, %s; bộ nhớ %+d B, đối tượng %+d, tài nguyên %+d, nút mồ côi %d" % [
		"PASS" if passed else "FAIL", "turbo" if _turbo else "x%s" % _speed, _elapsed, _fights, _steps,
		_outcomes, memory, objects, last[2] - first[2], last[3],
	])
	_sim = null
	quit(0 if passed else 1)
