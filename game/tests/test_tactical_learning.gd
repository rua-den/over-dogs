extends SceneTree
## Guarded authored context + actual setup pointer decision; independent of the solver.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
const Cue := preload("res://ui/battle_fx/tactical_cue.gd")
const Report := preload("res://ui/battle_fx/report.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL tactical learning ", message)

func frames(n: int = 6) -> void:
	for i: int in n:
		await process_frame

func pointer(at: Vector2) -> void:
	ck(root.get_visible_rect().has_point(at), "actual pointer within viewport")
	var e := InputEventMouseButton.new()
	e.position = at
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	root.push_input(e, true)
	e = e.duplicate()
	e.pressed = false
	root.push_input(e, true)
	await frames()

func press(button: Button) -> void:
	ck(button.is_visible_in_tree() and not button.disabled and root.get_visible_rect().encloses(button.get_global_rect()), "actual CTA visible and enabled")
	await pointer(button.get_global_rect().get_center())

func cell(b: Battle, n: int) -> void:
	await pointer(b.board.global_position + b.board.centre(n))

func center_dog(sim: DogBattle) -> DogUnit:
	for u: DogUnit in sim.units:
		if not u.is_foe and u.stake == DogBattle.STAKE_CELLS[1]:
			return u
	return null

func fit(b: Battle) -> void:
	var vp := root.get_visible_rect()
	ck(vp.encloses(b._text_label.get_global_rect()) and vp.encloses(b.start_button.get_global_rect()), "setup tip/CTA fully visible")
	ck(vp.encloses(b._learning_row.get_global_rect()), "cue wholly visible")
	ck(b.board.cell_px * root.get_final_transform().get_scale().x >= 44.0, "44px minimum actual board cell")
	var text_: Label = b._learning_row.get_node("TacticalCueText")
	ck(text_.get_visible_line_count() >= text_.get_line_count() and not b._learning_row.accessibility_name.is_empty(), "all cue text visible and accessible")

func run() -> void:
	var supported := [6,8,9,10,11]
	for n: int in range(1,GameData.stage_count()+1):
		var e := Progression.stage_for_battle(n)
		ck(not Cue.describe(n,e).is_empty() == (n in supported), "precise supported stage %d" % n)
		if not n in supported:
			continue
		var changed := e.duplicate(true)
		changed.mode = "tower"
		ck(Cue.describe(n,changed).is_empty(), "special mode does not inherit cue")
		changed = e.duplicate(true)
		changed.goal = "eliminate" if e.goal == "hold" else "hold"
		ck(Cue.describe(n,changed).is_empty(), "objective changed fails closed")
		if n != 8:
			changed = e.duplicate(true)
			for foe: Dictionary in changed.foes:
				foe.tag = "rat"
			ck(Cue.describe(n,changed).is_empty(), "changed foe fails closed")
	var altered_boss := Progression.stage_for_battle(10)
	altered_boss.net_charge_actor = 0
	ck(Cue.describe(10,altered_boss).is_empty(), "caster variant does not inherit ordinary boss sweep cue")
	# One deliberately low-level disposable M8 scenario at each phone size/language.
	# The player sees a real current center assignment, then makes a legal swap themselves.
	for spec: Array in [[Vector2i(320,568),"vi"],[Vector2i(390,844),"en"]]:
		root.size = spec[0]
		OdLocale.preference_path = "user://tactical_learning_%s_%d.cfg" % [spec[1],OS.get_process_id()]
		OdLocale.change(spec[1])
		var app: Control = MAIN.instantiate()
		app.today = func() -> String: return "2026-12-25"
		app.save_directory = "user://tactical_learning_%s_%d" % [spec[1],OS.get_process_id()]
		app.playtest_enabled = false
		app.bench_enabled = false
		root.add_child(app)
		await frames()
		app.player.set_dog_name("Vàng")
		app.player.see("fed")
		for n: int in range(1,8):
			ck(app.player.claim_stage(n).ok, "fixture unlock")
		for id: String in app.player.unseen_stories():
			app.player.see("story:" + id)
		app.state.formation.assign([18,16,17,25,29]) # Milo initially assigned the center.
		app.go("map",{"stage":8})
		await frames()
		var map_cue: HBoxContainer = app.screen._info.find_child("TacticalCue",true,false)
		ck(map_cue != null and map_cue.is_visible_in_tree(), "M8 map conveys center role cue")
		ck(root.get_visible_rect().encloses(app.screen.fight_button.get_global_rect()), "map CTA stays within viewport")
		await press(app.screen.fight_button)
		var b: Battle = app.battle
		b.finish_loading()
		b.set_process(false)
		await frames()
		fit(b)
		# Legal short teams: inspect actual simulator assignments, not a five-pup assumption.
		for sample: Array in [[1,1],[2,0],[3,1],[4,2],[5,1]]:
			var count: int = sample[0]
			var actors: Array[Dictionary] = b.squad.slice(0,count)
			var cells: Array[int] = b.formation.slice(0,count)
			var partial := DogBattle.create(b.stage,cells,actors,b.foe_pm)
			var assigned := Cue.center_assignments(partial)
			ck(assigned.size()==sample[1], "actual center count for %d-pup team" % count)
			var actual := Cue.message(8,partial)
			if assigned.is_empty():
				ck(actual==OdLocale.text("Cọc giữa: chưa có cún nhận"), "no static tank fallback for actual no-center team")
			else:
				ck(actual == OdLocale.text("Cọc giữa (%d)",assigned.size()), "visible count matches real center assignment")
				var row := Cue.make(8,partial)
				var position := 0
				for u: DogUnit in assigned:
					ck(not actual.contains(u.name) and row.accessibility_name.contains(u.name), "all real center assignees accessible, not printed")
					var face := row.get_node_or_null("AssignedPup%d" % u.id) as TextureRect
					position += 1
					ck(face != null and face.get_index() == position and face.texture.resource_path == "res://assets/portraits/%s.webp" % u.art, "portrait matches actual assignee")
				row.free()
		for counter_stage: int in [6,9,11]:
			var actual := Cue.message(counter_stage)
			ck(not actual.contains("+") and not actual.contains("%"), "visible counter is qualitative, not final damage")
		var old := center_dog(b.sim)
		ck(old != null and old.role != "do", "fixture actual wrong-role center")
		var old_name := old.name
		ck(b._learning_row.get_node("TacticalCueText").text == Cue.message(8,b.sim), "display actual current center")
		var before_formation := b.formation.duplicate()
		var before_state: Dictionary = app.player.state.duplicate(true)
		var tank := -1
		for u: DogUnit in b.sim.units:
			if not u.is_foe and u.role == "do":
				tank = u.id
				break
		ck(tank >= 0, "real tank available")
		var center_cell := old.cell
		await cell(b,b.formation[tank])
		ck(not b._learning_row.visible and b.board.card.visible, "inspection hides cue, keeps existing skill card")
		await cell(b,center_cell)
		ck(b.formation != before_formation and app.player.state == before_state and b.sim.tick == 0, "user-led legal swap, no player economy or battle change yet")
		var after := center_dog(b.sim)
		ck(after != null and after.role == "do", "actual center stake assigned tank after swap")
		ck(b._learning_row.get_node("TacticalCueText").text == Cue.message(8,b.sim) and not b._learning_row.get_node("TacticalCueText").text.contains(old_name) and b._learning_row.accessibility_name.contains(after.name) and b._learning_row.has_node("AssignedPup%d" % after.id) and not b._learning_row.has_node("AssignedPup%d" % old.id), "center cue updates to different actual pup")
		fit(b)
		await cell(b,b.stage.foes[0].cell)
		ck(not b._learning_row.visible and b.board.card.visible, "foe inspection hides cue")
		await cell(b,b.formation[tank])
		await cell(b,b.formation[tank])
		await press(b.start_button)
		ck(not b._learning_row.visible, "cue hidden during actual combat")
		b.skip_intro()
		for click_index in 3:
			if b.speed == 4: break
			await press(b.speed_button)
		for i: int in 8000:
			if b.mode == Battle.Mode.RESULT:
				break
			b._process(.125)
			await frames(1)
		ck(b.mode == Battle.Mode.RESULT, "actual battle completes after user-led move")
		if b.mode == Battle.Mode.RESULT:
			var observed_outcome := b.sim.outcome
			if b.sim.outcome == "lost":
				var observation := Report.first_loss_insight(b.sim)
				ck(not observation.is_empty() and b.result_panel.learning_label.text == observation, "first forward loss shows factual final stake status")
				ck(not b.result_panel.reason_label.text.contains("Thử") and b.result_panel.hint_button == null, "no premature solver")
				await press(b.result_panel.stats_button)
				ck(not b.result_panel.learning_label.visible, "stats opens without extra learning row")
				await press(b.result_panel.stats_button)
				ck(b.result_panel.learning_label.visible, "summary restores learning observation")
				await press(b.result_panel.formation_button)
				ck(b.mode == Battle.Mode.SETUP and b.sim.tick == 0, "existing formation CTA still works")
			else:
				ck(b.result_panel.learning_label == null, "win has no first-loss observation")
			print("OBS M8 player-led %s -> %s, outcome=%s" % [old_name,after.name,observed_outcome])
		for node: Node in root.find_children("*","AudioStreamPlayer",true,false):
			node.stop()
			node.stream = null
		app.queue_free()
		await frames()
	print("%s tactical learning %d/%d" % ["PASS" if failures == 0 else "FAIL",checks-failures,checks])
	quit(int(failures > 0))
