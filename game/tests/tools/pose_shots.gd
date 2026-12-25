extends SceneTree
## Bảng khung hình dáng đánh, trúng đòn, gục, ăn mừng, trùm lấy đà. Cần cửa sổ thật:
## godot --path game -s res://tests/tools/pose_shots.gd -- <thư mục ra>

const BattleScreen := preload("res://ui/battle_screen.gd")
const Director := preload("res://ui/battle_fx/director.gd")

var _host: Control
var _out: String


func _initialize() -> void:
	_run()


func _open(dogs: Array, foes: Array) -> BattleScreen:
	var slots := {"collar": 1, "vest": 1, "band": 1, "paws": 1}
	var team: Array = dogs.map(func(d: Array) -> String: return d[1])
	var squad: Array[Dictionary] = []
	var formation: Array[int] = []
	for d: Array in dogs:
		formation.append(d[0])
		squad.append(Progression.build_unit(d[1], {"level": 1, "star": 1, "gear": {}}, slots, team))
	var entries: Array[Dictionary] = []
	for f: Array in foes:
		var entry := GameData.foe(f[1]).duplicate()
		entry["cell"] = f[0]
		entries.append(entry)
	var battle := BattleScreen.new()
	_host.add_child(battle)
	battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battle.build({"id": 1, "name": "Dáng", "goal": "eliminate", "foes": entries}, formation, squad, 1000, 1, _host)
	await process_frame
	await process_frame
	battle.finish_loading()
	battle.set_process(false)
	battle.start()
	battle.skip_intro()
	battle.board.advance(1000.0, 1)
	return battle


func _close(battle: BattleScreen) -> void:
	_host.remove_child(battle)
	battle.free()


func _role(role: String) -> String:
	for dog: Dictionary in GameData.dogs():
		if dog.role == role:
			return dog.id
	return ""


## Con thứ năm: không trùng bốn con đại diện cho bốn vai.
func _other() -> String:
	var used: Array = ["do", "can", "sua", "ho"].map(_role)
	for id: String in GameData.DOG_IDS:
		if not id in used:
			return id
	return ""


## Chụp vùng các ô [cột, hàng] ở các mốc thời gian (ms) sau khi gọi.
func _strip(battle: BattleScreen, area: Rect2i, times: Array) -> Image:
	var board := battle.board
	var rect := Rect2(board.global_position + board.origin + Vector2(area.position) * board.cell_px,
			Vector2(area.size) * board.cell_px)
	var to_pixels := root.get_final_transform()
	var crop := Rect2i(to_pixels * rect)
	var frames: Array[Image] = []
	var at := 0
	for t: int in times:
		while at < t:
			var dt := mini(10, t - at)
			battle.board.advance(dt, 1)
			at += dt
		await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		frames.append(shot.get_region(crop.intersection(Rect2i(Vector2i.ZERO, shot.get_size()))))
	var w := frames[0].get_width()
	var h := frames[0].get_height()
	var sheet := Image.create((w + 6) * frames.size(), h, false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	for i: int in frames.size():
		sheet.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i(i * (w + 6), 0))
	return sheet


func _save(rows: Array[Image], file: String) -> void:
	var w := 0
	var h := 0
	for row: Image in rows:
		w = maxi(w, row.get_width())
		h += row.get_height() + 6
	var sheet := Image.create(w, h, false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	var y := 0
	for row: Image in rows:
		sheet.blit_rect(row, Rect2i(Vector2i.ZERO, row.get_size()), Vector2i(0, y))
		y += row.get_height() + 6
	sheet.save_png(_out.path_join(file + ".png"))


func _attack(battle: BattleScreen, actor: int, target: int, amount: int) -> void:
	var token := battle.board.tokens[target]
	Director.play(battle.board, {"kind": "attack", "actor": actor, "skill": "", "target": target,
			"effects": [{"unit": target, "kind": "damage", "amount": amount, "from": token.shown_hp,
			"to": maxi(0, token.shown_hp - amount)}]}, 1)


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(360, 640)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("#17332a")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.add_child(shade)
	root.add_child(_host)
	await process_frame
	var times := [60, 130, 210, 250, 330, 410]

	var rows: Array[Image] = []
	for role: String in ["do", "can", "sua", "ho"]:
		var far := role == "sua"
		var battle: BattleScreen = await _open([[22 if far else 17, _role(role)]], [[7 if far else 12, "coc"]])
		_attack(battle, 0, 1, 12)
		rows.append(await _strip(battle, Rect2i(1, 1 if far else 2, 3, 4 if far else 2), times))
		_close(battle)
	_save(rows, "attack_dogs")

	rows = []
	for foe: String in ["chuot", "coc", "qua", "lua", "bo"]:
		var far := foe in ["qua", "lua"]
		var battle: BattleScreen = await _open([[17, _role("do")]], [[2 if far else 12, foe]])
		_attack(battle, 1, 0, 14)
		rows.append(await _strip(battle, Rect2i(1, 0 if far else 2, 3, 4 if far else 2), times))
		_close(battle)
	_save(rows, "attack_foes")

	rows = []
	for amount: int in [8, 70]:
		var battle: BattleScreen = await _open([[17, _role("can")]], [[12, "coc"]])
		_attack(battle, 0, 1, amount)
		rows.append(await _strip(battle, Rect2i(1, 2, 3, 2), [200, 220, 260, 310, 380, 500]))
		_close(battle)
	_save(rows, "hit")

	var fallen: BattleScreen = await _open([[17, _role("can")]], [[12, "chuot"]])
	_attack(fallen, 1, 0, 9999)
	_attack(fallen, 0, 1, 9999)
	_save([await _strip(fallen, Rect2i(0, 1, 5, 4), [300, 420, 650, 900, 1250, 1500, 1750])], "fall")
	_close(fallen)

	var team := [[20, _role("do")], [21, _role("can")], [22, _role("sua")], [23, _role("ho")], [24, _other()]]
	var party: BattleScreen = await _open(team, [[2, "chuot"]])
	party.board.celebrate(1700.0)
	_save([await _strip(party, Rect2i(0, 3, 5, 2), [150, 350, 550, 800, 1050, 1300])], "victory")
	_close(party)
	var home: BattleScreen = await _open(team, [[2, "chuot"]])
	_attack(home, 5, 0, 9999)
	home.board.advance(2000.0, 1)
	home.board.walk_home(2000.0)
	_save([await _strip(home, Rect2i(0, 3, 5, 3), [50, 500, 1000, 1500, 1900])], "walk_home")
	_close(home)

	for boss: Array in [["coc-tia", "boss_coc_tia"], ["ho-ve", "boss_ho_ve"]]:
		var battle: BattleScreen = await _open(team, [[7, boss[0]], [6, "chuot"], [8, "chuot"]])
		battle.start()
		var entrance := await _strip(battle, Rect2i(0, 0, 5, 4), [300, 500, 650, 750, 900, 1200])
		var token := battle.board.tokens[5]
		# Lấy đà: đứng cách hai ô, nhắm cả hàng đầu.
		token.shown_cell = 12
		token.place(battle.board.cell_position(12))
		for i: int in 3:
			var dog := battle.board.tokens[i]
			dog.shown_cell = 16 + i
			dog.place(battle.board.cell_position(16 + i))
		token.shown_windup = true
		var windup := await _strip(battle, Rect2i(0, 1, 5, 4), [50, 250, 450, 650])
		var effects: Array = []
		for i: int in 3:
			effects.append({"unit": i, "kind": "damage", "amount": 30, "from": battle.board.tokens[i].shown_hp,
					"to": battle.board.tokens[i].shown_hp - 30})
		Director.play(battle.board, {"kind": "sweep", "actor": 5, "skill": "", "target": 1, "effects": effects}, 1)
		var sweep := await _strip(battle, Rect2i(0, 1, 5, 4), [100, 300, 430, 500, 650])
		_save([entrance, windup, sweep], boss[1])
		_close(battle)
	quit(0)
