extends SceneTree
## Chụp màn trận ở vài cỡ cửa sổ. Cần cửa sổ thật (không --headless):
## godot --path game -s res://tests/tools/ui_shots.gd -- <thư mục ra>

const SIZES: Array[Vector2i] = [Vector2i(360, 640), Vector2i(320, 568), Vector2i(412, 915)]
const BattleScreen := preload("res://ui/battle_screen.gd")
const UiTheme := preload("res://ui/ui_theme.gd")

var _out: String
var _host: Control


func _initialize() -> void:
	_run()


func _shot(name: String) -> void:
	for i: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var size := root.size
	root.get_texture().get_image().save_png("%s/%dx%d_%s.png" % [_out, size.x, size.y, name])


func _advance(battle: BattleScreen, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and battle.mode != BattleScreen.Mode.RESULT:
		battle._process(1.0 / 60.0)
		left -= 1.0 / 60.0


## Đội 5 cún cấp `level` vào màn n của chiến dịch.
func _open(n: int, team: Array, level: int) -> BattleScreen:
	for child: Node in _host.get_children():
		_host.remove_child(child)
		child.free()
	var battle := BattleScreen.new()
	_host.add_child(battle)
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var slots := {"collar": 1, "vest": 1, "band": 1, "paws": 1}
	var squad: Array[Dictionary] = []
	for id: String in team:
		squad.append(Progression.build_unit(id, {"level": level, "star": 1, "gear": {}}, slots, team))
	var stage := Progression.stage_for_battle(n)
	stage["name"] = GameData.stage(n).name
	var formation: Array[int] = [22, 16, 18, 25, 29]
	battle.build(stage, formation, squad, Progression.foe_pm(n), 1, _host)
	battle.set_process(false)
	await process_frame
	await process_frame
	return battle


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	for i: int in 10:
		await process_frame
	var background := ColorRect.new()
	background.color = UiTheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	_host = Control.new()
	_host.theme = UiTheme.make()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	for size: Vector2i in SIZES:
		root.size = size
		await process_frame
		var battle: BattleScreen = await _open(10, ["vang", "muc", "milo", "bap", "lap"], 10)
		battle.tap_cell(battle.formation[3])
		battle.board.advance(16.0, 1)
		await _shot("1card_dog")
		battle.tap_cell(battle.formation[3])
		battle.tap_cell(battle.sim.units[5].cell)
		await _shot("2card_boss")
		battle.start()
		_advance(battle, 7.6)
		await _shot("3fight")
		_advance(battle, 400.0)
		await _shot("5result")
		battle = await _open(14, ["may", "dau", "xu", "bao", "tuyet"], 14)
		battle.start()
		battle.set_speed(2)
		_advance(battle, 7.0)
		await _shot("4hold")
		battle = await _open(18, ["vang", "muc", "milo", "bap", "lap"], 1)
		battle.start()
		battle.set_speed(4)
		_advance(battle, 400.0)
		await _shot("6loss")
	quit(0)
