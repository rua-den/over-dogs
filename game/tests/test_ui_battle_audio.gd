extends SceneTree
## Nhạc trận: chỉ một bộ phát qua mọi lần đánh lại, lùi, xuống nền; tắt âm thì im. Nền theo chương.

const Scenarios := preload("res://tests/skill_scenarios.gd")
const BattleMusic := preload("res://ui/battle_fx/music.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const Board := preload("res://ui/board.gd")
const BattleScreen := preload("res://ui/battle_screen.gd")

var _failures := 0
var _host: Control


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _players() -> Array[Node]:
	return root.find_children("*", "AudioStreamPlayer", true, false).filter(
			func(n: Node) -> bool: return n.stream == BattleMusic.TRACK)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	await process_frame


func _open() -> Scenarios.BattleScreen:
	var battle := Scenarios.make("herd", _host)
	await process_frame
	await process_frame
	return battle


func _close(battle: Node) -> void:
	_host.remove_child(battle)
	battle.queue_free()


func _run() -> void:
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	await process_frame

	# Chưa nạp hình thì bàn và quân vẫn dựng ngay, hình gắn sau.
	var fresh := BattleScreen.new()
	_host.add_child(fresh)
	var owner := Player.new(Player.default_state())
	fresh.build(Progression.stage_for_battle(6), [], owner.squad_for_stage(6), Progression.foe_pm(6), 1, _host)
	_check(fresh.is_loading() and fresh.board.tokens.size() > 6, "bàn hiện trước khi nạp xong hình")
	for i: int in 300:
		if not fresh.is_loading():
			break
		await process_frame
	_check(not fresh.is_loading() and fresh.board.tokens.all(func(t: Board.UnitToken) -> bool: return not t.art.is_empty()),
			"nạp nền xong thì mọi quân có hình")
	_close(fresh)

	var battle := await _open()
	await _wait(0.7)
	_check(_players().size() == 1 and BattleMusic.current.playing, "mở trận: một bộ phát đang chạy")
	_check((BattleMusic.current.stream as AudioStreamOggVorbis).loop, "nhạc lặp")
	_check(BattleMusic.current.volume_db <= Sfx.CEILING_DB, "nhạc không to hơn tiếng báo")
	_check(BattleMusic.current.bus == &"Master", "theo nút tắt âm của màn gốc (bus Master)")

	battle.start()
	battle.start()
	battle.go_back()
	await process_frame
	_check(_players().size() == 1, "đánh lại: vẫn một bộ phát")

	BattleMusic.current.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(BattleMusic.current.stream_paused, "app xuống nền thì dừng")
	BattleMusic.current.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_check(not BattleMusic.current.stream_paused and _players().size() == 1, "quay lại thì chạy tiếp, một bộ")

	# Màn mới mở trước khi màn cũ bị gỡ: màn cũ không được tắt nhạc của màn mới.
	var second := await _open()
	_close(battle)
	await _wait(0.6)
	_check(_players().size() == 1 and BattleMusic.current.playing, "màn cũ đóng, nhạc màn mới còn")
	_close(second)
	await _wait(0.6)
	_check(not BattleMusic.current.playing, "rời trận thì tắt dần rồi dừng")

	battle = await _open()
	await _wait(0.1)
	_check(_players().size() == 1 and BattleMusic.current.playing, "vào lại: dùng lại bộ phát cũ")
	_close(battle)
	await _wait(0.6)

	Sfx.volume = 0.0
	battle = await _open()
	battle.sfx.play("hit")
	await _wait(0.1)
	var sounding := root.find_children("*", "AudioStreamPlayer", true, false).filter(
			func(n: Node) -> bool: return n.playing)
	_check(sounding.is_empty(), "âm lượng 0 thì im")
	_close(battle)
	Sfx.volume = 0.8

	_check(Board.background_for(1) != Board.background_for(11), "chương 1 và 2 khác nền")
	_check(Board.background_for(4).resource_path.ends_with("san-phoi.webp"), "Sân phơi dùng đúng nền")
	_check(Board.background_for(15).resource_path.ends_with("ground-ben-nuoc.webp"), "Bến gạch dùng nền bến")
	for n: int in range(1, GameData.stage_count() + 1):
		_check(Board.background_for(n) != null, "màn %d có nền" % n)

	print("PASS test_ui_battle_audio" if _failures == 0 else "HỎNG test_ui_battle_audio: %d lỗi" % _failures)
	quit(1 if _failures > 0 else 0)
