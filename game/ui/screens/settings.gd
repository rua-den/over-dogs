extends "res://ui/screens/screen.gd"
## Âm thanh, tốc độ mặc định, xóa bản lưu (hỏi hai lần).

var sound_button: Button
var speed_buttons: Dictionary = {}
var language_buttons: Dictionary = {}
var erase_button: Button
var bench_button: Button
var log_button: Button
var clear_log_button: Button
var new_player_button: Button
var version_label: Label
var handbook_button: Button


func build() -> void:
	frame("Cài đặt")
	# Keep the build identifier pinned beside Back, even above a long scroll.
	version_label = UiTheme.label("", 14, UiTheme.MUTED)
	version_label.name = "BuildVersion"
	version_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(version_label)
	# The ordinary controls take precedence over decorative art and diagnostics.
	body.alignment = BoxContainer.ALIGNMENT_BEGIN
	body.add_theme_constant_override("separation", 6)
	var language := card(body)
	language.add_theme_constant_override("separation", 4)
	language.add_child(wrapped("Ngôn ngữ", 15, UiTheme.INK, true))
	var languages := row(language)
	for code: String in ["vi", "en"]:
		var choice := button("Tiếng Việt" if code == "vi" else "English", _set_language.bind(code))
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		languages.add_child(choice)
		language_buttons[code] = choice
	var audio := card(body)
	sound_button = button("", func() -> void:
		player.state.sound = not player.state.sound
		app.apply_sound()
		app.save_now()
		_refresh())
	audio.add_child(sound_button)
	var pace := card(body)
	pace.add_theme_constant_override("separation", 4)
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
	handbook_button = button("Sổ tay", func() -> void: app.go("home", {"handbook": true}))
	handbook_button.name = "HandbookButton"
	UiTheme.decorate(handbook_button, "guide", 24)
	body.add_child(handbook_button)
	if app.bench_enabled:
		bench_button = button("Đo máy (bản debug)", app.open_bench)
		body.add_child(bench_button)
	if app.playtest_enabled:
		_playtest()
	var danger := card(body, UiTheme.FOE)
	danger.add_child(wrapped("Xóa bản lưu thì mất cả đàn và tiến trình. Ảnh đã chụp vẫn còn.", 14, UiTheme.MUTED))
	erase_button = button("Xóa bản lưu", _ask)
	danger.add_child(erase_button)
	_refresh()


## Chỉ bản debug: nhật ký chơi thử và đổi người chơi.
func _playtest() -> void:
	var box := card(body)
	box.add_child(wrapped("Bản thử ghi thao tác trong game (màn, thắng thua, nâng cấp) vào playtest/log.csv trên máy này. "
			+ "Không gửi đi, không ghi tên.", 14, UiTheme.MUTED))
	log_button = button("", func() -> void:
		app.play_log.set_enabled(not app.play_log.enabled())
		_refresh())
	box.add_child(log_button)
	if OS.has_feature("web_playtest"):
		var download := button("Tải log CSV", _download_log)
		download.name = "DownloadLogCSV"
		UiTheme.decorate(download, "download", 24)
		box.add_child(download)
	clear_log_button = button("Xóa nhật ký", func() -> void:
		app.play_log.clear()
		app.show_toast("Đã xóa nhật ký."))
	box.add_child(clear_log_button)
	# The log group is distinct from starting another save.
	new_player_button = button("Người chơi mới", _ask_new_player)
	body.add_child(new_player_button)


func _download_log() -> void:
	var path: String = app.play_log.directory.path_join(app.play_log.FILE)
	if not FileAccess.file_exists(path):
		app.show_toast("Chưa có nhật ký.")
		return
	JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(path), "overdogs-log.csv", "text/csv")


func _ask_new_player() -> void:
	app.popup("Người chơi mới?", [wrapped("Bản lưu đang chơi được cất riêng, game bắt đầu lại từ đầu.", 15,
			UiTheme.INK, false, true)],
			[["Thôi", func() -> void: pass, true], ["Đổi người", _ask_new_player_again]])


func _ask_new_player_again() -> void:
	app.popup("Đưa máy cho người khác?", [wrapped("Người đang chơi sẽ không thấy đàn của mình nữa.", 15,
			UiTheme.HP_LOW, true, true)],
			[["Chưa", func() -> void: pass, true], ["Bắt đầu mới", app.new_player]])


func _refresh() -> void:
	version_label.text = OdLocale.text("Phiên bản %s", str(ProjectSettings.get_setting("application/config/version")))
	# The tooltip is not auto-translated when the current screen switches locale.
	if back_button != null:
		UiTheme.icon_only(back_button, "back", "Lùi")
	sound_button.text = OdLocale.text("Âm thanh: %s", OdLocale.text("Bật" if player.state.sound else "Tắt"))
	UiTheme.decorate(sound_button, "volume" if player.state.sound else "mute", 24)
	if log_button != null:
		log_button.text = OdLocale.text("Ghi nhật ký: %s", OdLocale.text("Bật" if app.play_log.enabled() else "Tắt"))
		UiTheme.decorate(log_button, "log" if app.play_log.enabled() else "log_off", 24)
	handbook_button.accessibility_name = OdLocale.text("Sổ tay")
	handbook_button.tooltip_text = handbook_button.accessibility_name
	for value: int in speed_buttons:
		_selected_choice(speed_buttons[value], value == int(app.state.speed))
	for code: String in language_buttons:
		_selected_choice(language_buttons[code], OdLocale.language == code)


func _selected_choice(node: Button, selected: bool) -> void:
	# Use both the existing color and a real check icon/semantic indicator.
	if selected:
		UiTheme.decorate(node, "check", 18)
	else:
		node.icon = null
	UiTheme.set_gold(node, selected)
	node.accessibility_name = node.text + (" · " + OdLocale.text("Đã chọn") if selected else "")
	node.tooltip_text = node.accessibility_name


func _set_language(code: String) -> void:
	if OdLocale.change(code) == OK:
		_refresh()
	else:
		app.show_toast("Không lưu được ngôn ngữ.")



func _ask() -> void:
	app.popup("Xóa bản lưu?", [wrapped("Cả đàn sẽ phải làm lại từ đầu.", 15, UiTheme.INK, false, true)],
			[["Giữ lại", func() -> void: pass, true], ["Xóa", _ask_again]])


func _ask_again() -> void:
	app.popup("Chắc chắn chứ?", [wrapped("Không lấy lại được đâu.", 15, UiTheme.HP_LOW, true, true)],
			[["Thôi, giữ đàn", func() -> void: pass, true], ["Xóa thật", app.erase_save]])
