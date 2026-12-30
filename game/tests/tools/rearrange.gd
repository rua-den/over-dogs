extends RefCounted
## Người chơi biết đổi: thế đang xếp không thắng thì dời bằng chạm thật sang một thế thắng
## (xếp theo vai hoặc một nước đi). Không tìm được thì để nguyên cho test báo đỏ.
const Tune := preload("res://tools/balance/tune_campaign.gd")


static func until_win(b: Control) -> void:
	var seen := Tune.look(int(b.stage.id), b.squad, b.formation)
	if seen.carried:
		return
	var options: Array = seen.roles + seen.wins
	if options.is_empty():
		return
	var cells: Array = options[0][0]
	for i: int in cells.size():
		if b.formation[i] != cells[i]:
			b.tap_cell(b.formation[i])
			b.tap_cell(cells[i])
