extends RefCounted
## Sau khi thua: thử đổi chỗ một lần (dời hoặc hoán đổi), rồi thử nâng cấp một con,
## bằng chính DogBattle. Chỉ gợi ý điều đã thử và thắng. Chia nhỏ theo khung hình.

## Tổng thời gian được tính, micro giây.
const BUDGET := 1_500_000
const COUNT: Array[String] = ["", "một", "hai", "ba", "bốn"]

var done: bool = false
## {} nếu không tìm ra; {text, cells} hoặc {text, dog}.
var result: Dictionary = {}
var tried: int = 0

var _stage: Dictionary
var _foe_pm: int
var _queue: Array[Dictionary] = []
var _sim: DogBattle
var _spent: int = 0


## levels: [{dog, level, name, squad}] để thử sau khi hết cách xếp.
func _init(stage: Dictionary, cells: Array[int], squad: Array[Dictionary], foe_pm: int,
		levels: Array[Dictionary] = []) -> void:
	_stage = stage
	_foe_pm = foe_pm
	var moves: Array[Dictionary] = []
	for i: int in squad.size():
		for cell: int in range(15, 30):
			if cells.has(cell) or (stage.get("goal")=="supply_guard" and cell in stage.get("blocked_cells",[])):
				continue
			var next := cells.duplicate()
			next[i] = cell
			moves.append({"cost": _distance(cells[i], cell), "cells": next, "squad": squad,
				"text": "Thử đổi chỗ: %s %s" % [squad[i].name, _way(cells[i], cell)],
				"display": {"kind": "move", "name": squad[i].name, "from": cells[i], "to": cell}})
		for j: int in range(i + 1, squad.size()):
			var next := cells.duplicate()
			next[i] = cells[j]
			next[j] = cells[i]
			moves.append({"cost": 1.5, "cells": next, "squad": squad,
				"text": "Thử đổi chỗ: %s với %s" % [squad[i].name, squad[j].name],
				"display": {"kind": "swap", "names": [squad[i].name, squad[j].name]}})
	# Cách ít xáo trộn nhất được thử trước.
	moves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
	_queue = moves
	# C15 protects crates through legal same-power deployment; no grind suggestion.
	if stage.get("goal")=="supply_guard": return
	for entry: Dictionary in levels:
		_queue.append({"cells": cells, "squad": entry.squad, "dog": entry.dog,
			"text": "Đổi chỗ chưa đủ. Thử nâng %s lên cấp %d" % [entry.name, entry.level],
			"display": {"kind": "level", "name": entry.name, "level": entry.level}})


## Tính tối đa chừng `slice` micro giây rồi trả lại khung hình.
func step(slice: int) -> void:
	if done:
		return
	var started := Time.get_ticks_usec()
	while Time.get_ticks_usec() - started < slice:
		if _sim == null:
			if _queue.is_empty():
				done = true
				return
			var cells: Array[int] = []
			cells.assign(_queue[0].cells)
			if _stage.get("goal") in ["relay","supply_guard"] and DogBattle.check(_stage, cells, _queue[0].squad, _foe_pm) != "":
				_queue.pop_front()
				continue
			_sim = DogBattle.create(_stage, cells, _queue[0].squad, _foe_pm)
			if _sim == null:
				_queue.pop_front()
				continue
			_sim.record_events = false
		_sim.step()
		if _sim.outcome == "":
			continue
		tried += 1
		if _sim.outcome == "won":
			var found: Dictionary = _queue[0]
			result = {"text": found.text, "display": found.display}
			if found.has("dog"):
				result.dog = found.dog
			else:
				result.cells = found.cells
			done = true
			return
		_sim = null
		_queue.pop_front()
	_spent += Time.get_ticks_usec() - started
	if _spent >= BUDGET:
		done = true


static func _distance(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	return absi(a / 5 - b / 5) + absi(a % 5 - b % 5)


## Hàng số lớn hơn là xa quái hơn.
static func _way(from: int, to: int) -> String:
	@warning_ignore("integer_division")
	var rows := to / 5 - from / 5
	var columns := to % 5 - from % 5
	var parts: Array[String] = []
	if rows != 0:
		parts.append("%s %s hàng" % ["lùi" if rows > 0 else "lên", COUNT[absi(rows)]])
	if columns != 0:
		parts.append("sang %s %s ô" % ["phải" if columns > 0 else "trái", COUNT[absi(columns)]])
	return ", ".join(parts)
