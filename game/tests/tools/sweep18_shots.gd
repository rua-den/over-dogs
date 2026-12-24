extends SceneTree
## Chụp hai nhịp thật của màn 18. Godot có renderer thực; --verify-only chỉ báo ô.
## godot --path game -s res://tests/tools/sweep18_shots.gd -- OUT
const BattleScreen := preload("res://ui/battle_screen.gd")
const Early := preload("res://tools/balance/early.gd")
var _out := ""
var _verify := false

func _initialize() -> void:
	call_deferred("run")

func capture(battle: BattleScreen, tick: int, label: String) -> Error:
	print("STAGE18 tick=%d %s danger=%s" % [tick,label,battle.board.danger_cells()])
	if _verify:
		return OK
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		printerr("Renderer did not return a frame.")
		return ERR_CANT_CREATE
	return image.save_png(_out.path_join("%02d-%s.png" % [tick,label]))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	_verify = "--verify-only" in args
	if not _verify:
		if args.is_empty() or DisplayServer.get_name() == "headless":
			printerr("A real rendered window and output directory are required.")
			quit(1)
			return
		_out = args[0]
		if _out.is_empty() or DirAccess.make_dir_recursive_absolute(_out) != OK:
			quit(1)
			return
	root.size = Vector2i(360,640)
	var host := Control.new()
	host.theme = preload("res://ui/ui_theme.gd").make()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var battle := BattleScreen.new()
	host.add_child(battle)
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battle.build(Progression.stage_for_battle(18), [16,22,18,25,29], Early.arrival(18).squad_for_stage(18), Progression.foe_pm(18), 1,host)
	await process_frame
	await process_frame
	battle.finish_loading()
	battle.set_process(false)
	battle.start()
	battle.skip_intro()
	var seen := {}
	var failed := false
	while battle.sim.outcome.is_empty() and seen.size() < 2 and not failed:
		battle.step_sim()
		var previous: Dictionary = {}
		while not battle._queue.is_empty():
			var event: Dictionary = battle._queue[0]
			battle._hold_left = 0.0
			battle._play_next()
			if event.tick == 32 and event.kind == "windup" and event.effects.is_empty() and previous.get("kind") == "windup" and previous.effects.is_empty() and previous.target != event.target:
				failed = (await capture(battle,32,"dual-windup")) != OK
				seen[32] = true
			if event.tick == 42 and event.kind == "sweep" and not seen.has(42):
				failed = (await capture(battle,42,"sweep-windup")) != OK
				seen[42] = true
			previous = event
		battle._hold_left = 0.0
		battle.board.advance(300.0,1)
	for audio: Node in root.find_children("*","AudioStreamPlayer",true,false):
		audio.stop()
		audio.stream = null
	await create_timer(0.25,true,false,true).timeout
	host.free()
	quit(int(failed or seen.size() != 2))
