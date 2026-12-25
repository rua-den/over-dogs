extends SceneTree
## Kiểm tra phép tính phần trăm của biểu đồ thời gian khung.

const FrameStats := preload("res://ui/frame_stats.gd")

var _failures: int = 0


func _check(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		_failures += 1
		printerr("FAIL: %s: %s, cần %s" % [what, got, want])


func _initialize() -> void:
	var empty := FrameStats.new()
	_check(empty.percentile_usec(50), 0, "rỗng")
	_check(empty.smooth_percent(), 0.0, "rỗng %")

	# 1..100 ms, cố tình thêm theo thứ tự ngược.
	var ramp := FrameStats.new()
	for ms: int in range(100, 0, -1):
		ramp.add(ms * 1000)
	_check(ramp.frames, 100, "số khung")
	_check(ramp.percentile_usec(50), 50000, "trung vị")
	_check(ramp.percentile_usec(95), 95000, "p95")
	_check(ramp.percentile_usec(100), 100000, "p100")
	_check(ramp.percentile_usec(1), 1000, "p1")
	_check(ramp.worst_usec, 100000, "tệ nhất")
	_check(ramp.smooth_percent(), 33.0, "% <= 33,3 ms")

	var edge := FrameStats.new()
	edge.add(33300)
	edge.add(33301)
	_check(edge.smooth_percent(), 50.0, "ngưỡng 33,3 ms tính cả bằng")

	# Số khung lẻ: hạng gần nhất làm tròn lên.
	var odd := FrameStats.new()
	for usec: int in [10000, 20000, 30000]:
		odd.add(usec)
	_check(odd.percentile_usec(50), 20000, "trung vị 3 khung")
	_check(odd.percentile_usec(95), 30000, "p95 3 khung")

	# Trong cột 0,1 ms: làm tròn lên nhưng không vượt khung tệ nhất.
	var fine := FrameStats.new()
	fine.add(16667)
	_check(fine.percentile_usec(50), 16667, "không vượt khung tệ nhất")

	# Khung chậm hơn phạm vi biểu đồ.
	var slow := FrameStats.new()
	slow.add(2000000)
	_check(slow.percentile_usec(95), 2000000, "cột tràn")

	print("PASS test_ui_frame_stats" if _failures == 0 else "HỎNG test_ui_frame_stats: %d lỗi" % _failures)
	quit(1 if _failures > 0 else 0)
