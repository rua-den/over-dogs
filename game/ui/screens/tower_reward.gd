extends "res://ui/screens/screen.gd"
## Biên nhận riêng của Tháp. Không gọi API thưởng chiến dịch.

var home_button: Button
var _dog: String
var _floor: int


func build() -> void:
	frame("Thưởng Tháp đèn", true, false)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	var receipt: Dictionary = args.get("receipt", {})
	_floor = int(args.get("floor", 1))
	_dog = String(receipt.get("dog", ""))
	if app.unsaved != "":
		body.add_child(wrapped("Chưa lưu được biên nhận. Đừng đóng game.", 18, UiTheme.INK, true, true))
		primary("Tải lại" if app.unsaved == "conflict" else "Thử lại", app.retry_save)
		return
	body.add_child(wrapped(OdLocale.text("Qua tầng %d!", _floor), 28, UiTheme.GOLD, true, true))
	var box := card(body, UiTheme.GOLD)
	box.add_child(wrapped(OdLocale.text("+%s xu", Player.group(int(receipt.get("coins", 0)))), 22, UiTheme.INK, true, true))
	box.add_child(wrapped(OdLocale.text("+%s bánh thưởng", Player.group(int(receipt.get("treats", 0)))), 18, UiTheme.INK, true, true))
	if _dog != "":
		var portrait_row := row(box, 0)
		portrait_row.alignment = BoxContainer.ALIGNMENT_CENTER
		portrait_row.add_child(DogView.make(GameData.dog(_dog).art, 96, {}, "down"))
		box.add_child(wrapped("Tuyết đợi dưới ngọn đèn trên đỉnh tháp. Cả đàn tìm được đường về cùng bạn mới.", 16, UiTheme.HP, true, true))
	body.add_child(wrapped("Đã nhận quà một lần. Tháp không đổi tiến trình chiến dịch.", 14, UiTheme.MUTED, false, true))
	home_button = button("Về sân", _continue.bind("home"), 86)
	UiTheme.icon_only(home_button, "home", "Về sân")
	bar.add_child(home_button)
	primary("Về tháp" if player.state.tower_cleared >= 30 else "Tầng kế", _continue.bind("tower"))


func back() -> void:
	_continue("tower")


func _continue(destination: String) -> void:
	if app.unsaved != "":
		return
	if _dog != "":
		player.see("story:" + _dog)
		if app.save_now() != OK:
			app.go("tower_reward", args)
			return
	app.go(destination)
