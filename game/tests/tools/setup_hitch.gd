extends SceneTree
## Đo độ khựng khi mở màn xếp đội (nạp nguội, không phải "Đo máy"): từ lúc dựng BattleScreen
## đến khung vẽ đầu. Dựng thẳng màn trận, không qua màn gốc. Mỗi lần chạy là một tiến trình mới.
## godot --path game -s res://tests/tools/setup_hitch.gd [-- <màn>]


func _initialize() -> void:
	_run()


func _run() -> void:
	for i: int in 10:
		await process_frame
	root.size = Vector2i(360, 640)
	# Bỏ vsync và đợi qua lúc khởi động, để thời gian chờ của cửa sổ không lẫn vào số đo.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 120
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var BattleScreen: GDScript = load("res://ui/battle_screen.gd")
	var Player: GDScript = load("res://meta/player.gd")
	var Progression: GDScript = load("res://meta/progression.gd")
	await create_timer(3.0).timeout
	var stage := 6
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		stage = int(args[0])
	var idle := 0.0
	for i: int in 60:
		var t := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		idle = maxf(idle, (Time.get_ticks_usec() - t) / 1000.0)
	await process_frame
	var began := Time.get_ticks_usec()
	var owner: RefCounted = Player.new(Player.default_state())
	var battle: Control = BattleScreen.new()
	host.add_child(battle)
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var formation: Array[int] = []
	battle.build(Progression.stage_for_battle(stage), formation, owner.squad_for_stage(stage),
			Progression.foe_pm(stage), 1, host)
	var built := Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	var drawn := Time.get_ticks_usec()
	var worst := 0.0
	var last := drawn
	while battle.is_loading():
		await RenderingServer.frame_post_draw
		worst = maxf(worst, (Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
	var sprites := Time.get_ticks_usec()
	print("màn %d: %d cún, %d quái; đứng yên tệ nhất %.1f ms; dựng %.1f ms, khung đầu %.1f ms, hình quân hiện sau %.1f ms, khung tệ nhất khi nạp %.1f ms" % [
			stage, battle.squad.size(), battle.stage.foes.size(), idle, (built - began) / 1000.0,
			(drawn - began) / 1000.0, (sprites - began) / 1000.0, worst])
	quit(0)
