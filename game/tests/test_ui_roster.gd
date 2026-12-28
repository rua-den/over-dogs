extends SceneTree
## UX-003: 12-character name legal in data must not cross another dog's card.
const SAVE_DIR := "user://test_ui_roster"
var main: Control
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + what)
func frames(n: int=3) -> void:
	for i: int in n:
		await process_frame
func run() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	for f: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(f))
	main=load("res://ui/main.tscn").instantiate()
	main.save_directory=SAVE_DIR
	root.add_child(main)
	await frames()
	main.player.set_dog_name("WWWWWWWWWWWW")
	for n: int in range(1,21):
		main.player.claim_stage(n)
	check(main.player.state.claimed == 20, "post-level20 fixture")
	await check_formation_transactions()
	# Explicit post-chapter test fixture: do not imply all twelve dogs unlock in 20 stages.
	for dog: Dictionary in GameData.dogs():
		if not main.player.state.dogs.has(dog.id):
			main.player.state.dogs[dog.id]={"level":2,"star":1,"gear":{}}
	for dims: Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915),Vector2i(1100,700),Vector2i(640,360)]:
		root.size=dims
		await frames(5)
		main.go("home")
		await frames(8)
		var home: Control = main.screen
		check(home.dogs.size() == 13, "yard all fixture identities")
		for dog: Control in home.dogs:
			check(home.get_global_rect().encloses(dog.get_global_rect()), "%s yard %s stays in host" % [dims,dog.dog_id])
			check(not dog.get_global_rect().intersects(home._bottom.get_global_rect()), "%s dog doesn't block controls" % dims)
		for prop: Control in [home.bowl_button,home.chest_button,home.photo_button]:
			check(home.get_global_rect().encloses(prop.get_global_rect()), "%s prop fits" % dims)
		check(home.primary_button.text == ("Đi tiếp: Màn 21" if GameData.stage_count() > 20 else "Chơi lại màn 20"), "save20 offers new stage if present, otherwise replay")
		for screen: String in ["dogs","team"]:
			main.go(screen)
			await frames()
			var panel: Control = main.screen
			check(panel.dog_buttons.size() == 13, "full fixture roster")
			for d: Dictionary in GameData.dogs():
				var card: Button = panel.dog_buttons[d.id]
				var labels := card.find_children("*","Label",true,false)
				var title: Label = labels[0]
				var bounds := card.get_global_rect()
				check(bounds.encloses(title.get_global_rect()), "%s %s %s name fits card (%.1f vs %.1f)" % [dims,screen,d.id,title.size.x,bounds.size.x])
				check(title.text == main.player.dog_name(d.id), "keeps full legal name")
				check(title.get_visible_line_count() >= title.get_line_count(), "no hidden line")
				for part: Control in card.find_children("*","TextureRect",true,false):
					check(bounds.encloses(part.get_global_rect()), "portrait fits")
			if screen == "dogs":
				panel.dog_buttons["bong"].pressed.emit()
				check(main.screen_name == "dog" and main.screen.dog_id == "bong", "dog click retains identity")
			else:
				var original: String = panel.picked[0]
				var replace: String = "bong" if not panel.picked.has("bong") else "xu"
				panel.dog_buttons[replace].pressed.emit()
				check(panel.picked[0] == original and not panel.picked.has(replace), "reserve is not committed before placement")
				panel.board_cells[panel.cells[0]].pressed.emit()
				check(panel.picked.has(replace) and not panel.primary_button.disabled, "dog selection remains correct")
				# Do not permanently modify actual selected team for next width.
		print("ROSTER ",dims,": yard/post-stage20, cards, identity")
	# At the actual deployed end, the CTA must still replay the last stage.
	# Claim remaining test stages once; never equate stage20 to an expanded campaign end.
	for n: int in range(21, GameData.stage_count() + 1):
		if n in [Player.CORE_STAGE_COUNT + 1, Player.SPACE_STAGE_COUNT + 1, 87, 91]:
			for epilogue: Dictionary in main.player.unseen_epilogues():
				main.player.see("epilogue:" + epilogue.id)
		if n > 78:
			var ids:=["milo","vang","bap","muc","lap"]
			main.player.state.team=ids
			for id:String in ids: main.player.state.dogs[id]={"level":50,"star":2,"gear":{}}
			var cells:Array[int]=[22,15,19,20,24]
			var encounter := Progression.stage_for_battle(n)
			if encounter.goal == "paired_repair":
				# The old C13 satchel layout has neither C14 keeper. Use two real owned keepers.
				cells.assign([16,18,15,20,24])
				if n == 85: cells.assign([16,18,15,23,24])
				if n == 86: cells.assign([16,15,23,18,24])
			elif encounter.goal == "supply_guard":
				# Use the authored legal C15 default; the old satchel cells 20/24 are blocked stores.
				cells.assign([22,16,18,25,29])
			var squad: Array[Dictionary] = main.player.restoration_squad(n,ids)
			var legal := DogBattle.check(encounter,cells,squad,Progression.foe_pm(n))
			check(legal.is_empty(),"legal real formation for stage %d: %s" % [n,legal])
			if not legal.is_empty(): break
			var b:=DogBattle.create(encounter,cells,squad,Progression.foe_pm(n))
			b.run()
			check(main.player.claim_stage(n,b).ok,"finish actual restoration stage %d"%n)
		else: check(main.player.claim_stage(n).ok, "finish fixture stage %d" % n)
	for dims: Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915),Vector2i(1100,700),Vector2i(640,360)]:
		root.size = dims
		await frames(5)
		main.go("home")
		await frames(8)
		check(main.screen.primary_button.text == "Chơi lại màn %d" % GameData.stage_count(), "finished campaign replays deployed final stage")
	for a: Node in root.find_children("*","AudioStreamPlayer",true,false):
		a.stop()
		a.stream = null
	await create_timer(0.25,true,false,true).timeout
	main.free()
	await frames()
	for f: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(f))
	DirAccess.remove_absolute(SAVE_DIR)
	print("%s roster: %d checks; %d failures" % ["PASS" if failures==0 else "FAIL",checks,failures])
	quit(int(failures!=0))

## Exercise real screen buttons and the guarded storage path under an actual
## write refusal. Tests never touch the user's save.
func check_formation_transactions() -> void:
	check(main.save_now() == OK, "checkpoint earned M20 roster")
	var team_before: Array = main.player.state.team.duplicate()
	var cells_before: Array = main.state.formation.duplicate()
	var revision: int = main.store.last_revision
	var before_bytes := FileAccess.get_file_as_bytes(SAVE_DIR.path_join(SaveStore.MAIN))
	var acted := [0]
	main.player.acted.connect(func(kind: String, _payload: Dictionary) -> void:
		if kind == "team": acted[0] += 1)
	main.go("team")
	var editor: Control = main.screen
	var first: int = editor.cells[0]
	var second: int = editor.cells[1]
	var empty: int = 15
	while empty in editor.cells: empty += 1
	editor.board_cells[first].pressed.emit()
	editor.board_cells[empty].pressed.emit()
	check(editor.cells[0] == empty and main.state.formation == cells_before, "move preview only")
	editor.board_cells[empty].pressed.emit()
	editor.board_cells[second].pressed.emit()
	check(editor.cells[0] == second and editor.cells[1] == empty, "two occupied pups swap")
	var reserve := ""
	for id: String in main.player.state.dogs:
		if id not in editor.picked: reserve = id; break
	check(not reserve.is_empty(), "earned reserve exists")
	editor.dog_buttons[reserve].pressed.emit()
	editor.board_cells[second].pressed.emit()
	check(editor.picked[0] == reserve and main.player.state.team == team_before, "one-action bench replacement is draft only")
	var expected_ids: Array = editor.picked.duplicate()
	var expected_cells: Array = editor.cells.duplicate()
	main.store.blocked_file = SaveStore.MAIN
	editor.primary_button.pressed.emit()
	check(main.screen == editor and main.unsaved == "failed", "denied Save stays in editor")
	check(acted[0] == 0 and main.store.last_revision == revision, "failed write has no success event/revision")
	check(main.state.formation == cells_before and main.player.state.team == team_before, "failed write rolls back both parts")
	check(editor.picked == expected_ids and editor.cells == expected_cells, "failed write retains both draft parts")
	check(FileAccess.get_file_as_bytes(SAVE_DIR.path_join(SaveStore.MAIN)) == before_bytes, "denied write leaves disk exact")
	main.store.blocked_file = ""
	main.save_button.pressed.emit()
	check(main.screen_name == "home" and main.unsaved == "", "retry uses editor draft and succeeds")
	check(acted[0] == 1 and main.store.last_revision == revision + 1, "one successful event and one durable revision")
	var loaded := SaveStore.new(SAVE_DIR).load_state()
	check(loaded.player.team == expected_ids and loaded.formation == expected_cells, "cold reload matches both draft fields")
	check(not main.save_team_formation(expected_ids,[15,15,17,18,19]), "duplicate cells rejected")
	var bad := expected_ids.duplicate(); bad[0] = "guest-not-owned"
	check(not main.save_team_formation(bad, expected_cells), "unowned guest rejected")
	main.open_stage(6)
	var setup: Control = main.battle
	var setup_slots: Array = setup.formation.duplicate()
	var setup_ids: Array = setup.squad.map(func(d: Dictionary) -> String: return d.id)
	setup.team_button.pressed.emit()
	check(main.screen_name == "team", "real map Setup opens Team")
	var ed: Control = main.screen
	ed.board_cells[ed.cells[0]].pressed.emit(); ed.board_cells[ed.cells[1]].pressed.emit()
	ed.back_button.pressed.emit()
	check(main.battle == setup and main.screen_name == "battle", "Back restores same Setup instance")
	check(main.battle.formation == setup_slots and main.battle.squad.map(func(d: Dictionary) -> String: return d.id) == setup_ids, "original map edits preserved")
	check(main.store.last_revision == revision + 1 and main.state.formation == expected_cells, "Cancel does not write")
	# Restore legacy fixture for subsequent viewport and late campaign assertions.
	main.player.state.team = team_before
	main.state.formation = cells_before
