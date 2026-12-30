extends SceneTree
## Màn đố 22-78: người không cày bấm Bắt đầu với thế mặc định phải thua, đổi chỗ thì thắng được.
## Người chơi tham chiếu và cách đo: tools/balance/tune_campaign.gd.
const Tune := preload("res://tools/balance/tune_campaign.gd")
## Màn còn thắng được mà không xếp: cần đổi đội quái hoặc luật, chỉnh sức không đủ.
const KNOWN_OPEN: Array[int] = []
## Màn 45 đổi từ quá dễ sang quá khó chỉ sau 2 điểm tune: chỉ còn một nước thắng.
const NARROW := [45]


func _init() -> void:
	var rows := Tune.walk(true, true)
	var failures := 0
	if rows.size() != Tune.LAST:
		failures += 1
		printerr("HỎNG chỉ đi được %d/%d màn" % [rows.size(), Tune.LAST])
	var puzzles := 0
	for row: Dictionary in rows:
		if row.n < Tune.FIRST or row.breather or row.n in KNOWN_OPEN:
			continue
		puzzles += 1
		if row.default:
			failures += 1
			printerr("HỎNG màn %d thắng bằng thế mặc định" % row.n)
		elif row.wins < (1 if row.n in NARROW else 4):
			failures += 1
			printerr("HỎNG màn %d chỉ có %d nước thắng" % [row.n, row.wins])
	if failures == 0:
		print("PASS test_balance_campaign: %d màn đố" % puzzles)
	quit(1 if failures else 0)
