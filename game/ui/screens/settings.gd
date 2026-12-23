extends "res://ui/screens/screen.gd"
## Âm thanh, tốc độ mặc định, xóa bản lưu (hỏi hai lần).

var sound_button: Button
var speed_buttons: Dictionary = {}
var erase_button: Button
var bench_button: Button


func build() -> void:
	frame("Cài đặt")
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	var pup := DogView.make("vang-battle", 104, player.state.dogs.vang.gear, "down")
	pup.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(pup)
	var audio := card(body)
	sound_button = button("", func() -> void:
		player.state.sound = not player.state.sound
		app.apply_sound()
		app.save_now()
		_refresh())
	audio.add_child(sound_button)
	var pace := card(body)
	pace.add_child(wrapped("Tốc độ trận mặc định", 15, UiTheme.INK, true))
	var line := row(pace)
	for value: int in SaveStore.SPEEDS:
		var node := button("×%d" % value, func() -> void:
			app.state.speed = value
			app.save_now()
			_refresh())
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(node)
		speed_buttons[value] = node
	if app.bench_enabled:
		bench_button = button("Đo máy (bản debug)", app.open_bench)
		body.add_child(bench_button)
	var danger := card(body, UiTheme.FOE)
	danger.add_child(wrapped("Xóa bản lưu thì mất cả đàn và tiến trình. Ảnh đã chụp vẫn còn.", 14, UiTheme.MUTED))
	erase_button = button("Xóa bản lưu", _ask)
	danger.add_child(erase_button)
	_refresh()


func _refresh() -> void:
	sound_button.text = "Âm thanh: %s" % ("Bật" if player.state.sound else "Tắt")
	for value: int in speed_buttons:
		UiTheme.set_gold(speed_buttons[value], value == int(app.state.speed))


func _ask() -> void:
	app.popup("Xóa bản lưu?", [wrapped("Cả đàn sẽ phải làm lại từ đầu.", 15, UiTheme.INK, false, true)],
			[["Giữ lại", func() -> void: pass, true], ["Xóa", _ask_again]])


func _ask_again() -> void:
	app.popup("Chắc chắn chứ?", [wrapped("Không lấy lại được đâu.", 15, UiTheme.HP_LOW, true, true)],
			[["Thôi, giữ đàn", func() -> void: pass, true], ["Xóa thật", app.erase_save]])
