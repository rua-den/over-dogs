extends "res://ui/screens/screen.gd"
## Lightweight routes to the existing management screens. No purchase UI of its own.
var recovery_buttons: Dictionary = {}
var return_button: Button

func build() -> void:
	DogView.yard_backdrop(self)
	frame(OdLocale.text("Chuẩn bị"))
	var status: Dictionary = app.recovery_options()
	var n: int = app.recovery_stage()
	if n <= 0:
		body.add_child(wrapped(OdLocale.text("Đội hoặc màn đã đổi. Hãy xếp đội lại trên bản đồ."), 15))
		primary(OdLocale.text("Bản đồ"), func() -> void: app.go("map"))
		return
	body.add_child(wrapped(OdLocale.text("Màn %d · Chuẩn bị đàn", n), 20, UiTheme.INK, true, true))
	body.add_child(wrapped(OdLocale.text("Tự chọn cách chuẩn bị. Chưa có cách thắng được xác nhận."), 14, UiTheme.MUTED, false, true))
	if not status.train.is_empty():
		_route("train", "upgrade", OdLocale.text("Nâng cấp · %d cún đủ cơm", status.train.size()))
	if not status.gear.is_empty():
		_route("gear", "bag", OdLocale.text("Kho · Có đồ phù hợp chưa mặc"))
	if status.meal:
		var caption := OdLocale.text("Bát cơm · Miễn phí")
		if status.meal_left > 0:
			caption += "\n" + OdLocale.text("%s · Còn %d trận", [OdLocale.text(Player.MEALS[status.meal_id].name), status.meal_left])
		_route("meal", "rice", caption)
	if recovery_buttons.is_empty():
		body.add_child(wrapped(OdLocale.text("Chưa có lựa chọn chuẩn bị này."), 14, UiTheme.MUTED, false, true))
	return_button = primary(OdLocale.text("Về màn %d", n), func() -> void: app.return_recovery(self))
	return_button.name = "RecoveryReturn"
	return_button.accessibility_name = return_button.text
	return_button.tooltip_text = return_button.text
	UiTheme.decorate(return_button, "sword", 20)
	return_button.disabled = app.unsaved != ""

func _route(kind: String, icon: String, caption: String) -> void:
	var node := button(caption, func() -> void: app.recovery_action(self, kind), 0, 56)
	node.name = {"train":"RecoveryTrain","gear":"RecoveryGear","meal":"RecoveryMeal"}[kind]
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.accessibility_name = caption.replace("\n", ". ")
	node.tooltip_text = node.accessibility_name
	node.disabled = app.unsaved != ""
	UiTheme.decorate(node, icon, 26)
	body.add_child(node)
	recovery_buttons[kind] = node

func back() -> void:
	app.cancel_recovery()

func show_meals() -> void:
	show_meal_picker(_eat)

func _eat(id: String) -> void:
	if app.screen != self or app.unsaved != "" or not app.unlocked("meals"):
		return
	if not app.recovery_valid():
		app.go("recovery")
		return
	if app.done(player.choose_meal(id), "feed"):
		app.go("recovery")
