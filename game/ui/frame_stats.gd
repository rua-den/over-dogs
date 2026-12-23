extends RefCounted
## Thống kê thời gian khung bằng biểu đồ cột cố định: add() không cấp phát.
## Trung vị và p95 theo hạng gần nhất, làm tròn lên bội của BIN_USEC.

const BIN_USEC := 100
## 5000 cột × 0,1 ms = 500 ms; khung chậm hơn vào cột tràn.
const BINS := 5000
const SMOOTH_USEC := 33300

var frames: int = 0
var smooth_frames: int = 0
var worst_usec: int = 0
var total_usec: int = 0

var _bins := PackedInt32Array()


func _init() -> void:
	_bins.resize(BINS + 1)
	_bins.fill(0)


func add(usec: int) -> void:
	frames += 1
	total_usec += usec
	if usec <= SMOOTH_USEC:
		smooth_frames += 1
	if usec > worst_usec:
		worst_usec = usec
	_bins[mini(maxi(usec - 1, 0) / BIN_USEC, BINS)] += 1


func smooth_percent() -> float:
	return 100.0 * smooth_frames / frames if frames > 0 else 0.0


## percent từ 1 đến 100. Trả microgiây; 0 khi chưa có khung nào.
func percentile_usec(percent: int) -> int:
	if frames == 0:
		return 0
	var rank := maxi(1, (frames * percent + 99) / 100)
	var seen := 0
	for i: int in BINS:
		seen += _bins[i]
		if seen >= rank:
			return mini((i + 1) * BIN_USEC, worst_usec)
	return worst_usec
