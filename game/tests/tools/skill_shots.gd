extends SceneTree
## Chụp 6 khung cho mỗi chiêu, ghép một tấm. Cần cửa sổ thật:
## godot --path game -s res://tests/tools/skill_shots.gd -- <thư mục ra> [chiêu...]

const Scenarios := preload("res://tests/skill_scenarios.gd")
const UiTheme := preload("res://ui/ui_theme.gd")
const TIMES_MS: Array[int] = [40, 150, 260, 360, 470, 640]
## Cảnh cứu bạn dài hơn.
const GUARD_TIMES_MS: Array[int] = [80, 300, 440, 620, 750, 900]


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	for i: int in 10:
		await process_frame
	root.size = Vector2i(360, 640)
	var host := Control.new()
	host.theme = UiTheme.make()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = UiTheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	root.add_child(host)
	await process_frame
	var skills: Array = args.slice(1) if args.size() > 1 else Scenarios.ALL.keys()
	for skill: String in skills:
		var battle := Scenarios.make(skill, host)
		battle.sfx.queue_free()
		battle.sfx = preload("res://ui/battle_fx/sfx.gd").new()
		for i: int in 3:
			await process_frame
		Scenarios.cast(battle)
		var at := 0
		var sheet: Image = null
		var times := GUARD_TIMES_MS if skill == "guard" else TIMES_MS
		for i: int in times.size():
			while at < times[i]:
				var dt := mini(10, times[i] - at)
				battle.board.advance(dt, 1)
				at += dt
			await process_frame
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image().get_region(Rect2i(battle.board.get_global_rect()))
			if sheet == null:
				sheet = Image.create_empty(shot.get_width() * 3 + 16, shot.get_height() * 2 + 8, false, shot.get_format())
				sheet.fill(Color.WHITE)
			@warning_ignore("integer_division")
			var cell := Vector2i(i % 3, i / 3)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), cell * (shot.get_size() + Vector2i(8, 8)))
		sheet.save_png("%s/%s.png" % [out, skill])
		host.remove_child(battle)
		battle.free()
	quit(0)
