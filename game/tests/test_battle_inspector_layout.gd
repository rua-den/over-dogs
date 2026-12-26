extends SceneTree
## Real pointer route plus exact geometry: no part of the inspector can cover a tile.
const MAIN := preload("res://ui/main.tscn")
const Battle := preload("res://ui/battle_screen.gd")
var checks := 0
var failures := 0
var min_logical: float = INF
var min_physical: float = INF
var max_card_height: float = 0.0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL inspector: ", why)

func frames() -> void:
	for i: int in 8:
		await process_frame

func click(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await frames()

func cell_at(b: Battle, cell: int) -> Vector2:
	return b.board.global_position + b.board.centre(cell)

func geometry(b: Battle, context: String) -> void:
	var card := b.board.card
	var rect := card.get_global_rect()
	var viewport := root.get_visible_rect()
	ck(card.visible and viewport.encloses(rect), context + " visible entire inspector")
	ck(viewport.encloses(b.start_button.get_global_rect()), context + " Start reachable")
	ck(viewport.encloses(b._text_label.get_global_rect()), context + " instructions reachable")
	var overlapped := false
	for c: int in 30:
		var tile := Rect2(b.board.global_position + b.board.cell_position(c), Vector2.ONE * b.board.cell_px)
		overlapped = overlapped or rect.intersects(tile)
	ck(not overlapped, context + " all 30 tiles clear")
	min_logical = minf(min_logical, b.board.cell_px)
	min_physical = minf(min_physical, b.board.cell_px * root.get_final_transform().get_scale().x)
	max_card_height = maxf(max_card_height, rect.size.y)
	ck(b.board.cell_px >= 44.0, context + " tile >=44 logical px (%s)" % b.board.cell_px)
	ck(b.board.cell_px * root.get_final_transform().get_scale().x >= 44.0, context + " tile >=44 physical px")
	var title := b.board._card_title
	var details := b.board._card_text
	ck(rect.encloses(title.get_global_rect()) and rect.encloses(details.get_global_rect()), context + " card content not clipped")
	ck(title.get_total_character_count() == title.text.length() and details.get_total_character_count() == details.text.length(), context + " complete shaped text")

func run() -> void:
	for dims: Vector2i in [Vector2i(320,568), Vector2i(360,640), Vector2i(412,915)]:
		root.size = dims
		for lang: String in ["vi","en"]:
			var prefix := "%s %s" % [dims, lang]
			OdLocale.preference_path = "user://inspector_%s_%s_%d.cfg" % [str(dims.x),lang,OS.get_process_id()]
			OdLocale.change(lang)
			var app: Control = MAIN.instantiate()
			app.save_directory = "user://inspector_%s_%s_%d" % [str(dims.x),lang,OS.get_process_id()]
			app.playtest_enabled = false
			app.bench_enabled = false
			root.add_child(app)
			await frames()
			for i: int in 3:
				var button: Button = app.screen.primary_button
				var deadline := Time.get_ticks_msec()+1000
				while button.disabled and Time.get_ticks_msec()<deadline:
					await process_frame
				ck(not button.disabled, "deliberate Intro input available")
				await click(button.get_global_rect().get_center())
			await click(app.screen.stage_buttons[1].get_global_rect().get_center())
			await click(app.screen.fight_button.get_global_rect().get_center())
			var b: Battle = app.battle
			b.finish_loading()
			b.set_process(false)
			for idx: int in b.formation.size():
				await click(cell_at(b, b.formation[idx]))
				geometry(b, prefix + " pup %d" % idx)
				var skill_name := OdLocale.text(Battle.Texts.SKILLS[b.sim.units[idx].skill][0])
				ck(b.board._card_text.text.contains(skill_name), prefix + " actual skill")
				ck(b.board._card_text.text.contains(DogBattle.skill_preview(b.squad[idx])), prefix + " real strength/turn frequency")
				await click(cell_at(b, b.formation[idx]))
				ck(not b.board.card.visible, prefix + " deselect closes")
			# Both foe and allied details are in the same non-overlapping dock.
			for unit: DogUnit in b.sim.units:
				if unit.is_foe:
					await click(cell_at(b, unit.cell))
					geometry(b, prefix + " enemy")
			await click(cell_at(b, b.formation[0]))
			geometry(b, prefix + " re-selected ally")
			if b.coach_step == 1:
				var previous := b.formation.duplicate()
				await click(cell_at(b, b.board.coach_cell))
				ck(previous != b.formation and b.coach_step == 2 and not b.board.card.visible, prefix + " actual suggested move")
			await click(b.start_button.get_global_rect().get_center())
			b.skip_intro()
			ck(b.mode == Battle.Mode.FIGHT and not b.board.card.visible, prefix + " fight full board")
			b.set_speed(4)
			for tick: int in 8000:
				if b.mode == Battle.Mode.RESULT:
					break
				b._process(0.125)
			await frames()
			ck(b.mode == Battle.Mode.RESULT and b.sim.outcome == "won", prefix + " actual win")
			if b.mode == Battle.Mode.RESULT:
				await click(b.result_panel.stats_button.get_global_rect().get_center())
				await click(b.result_panel.list_button.get_global_rect().get_center())
				ck(app.screen_name == "reward" and app.player.state.claimed == 1, prefix + " actual reward")
			# Exercise the extra hold timer and a long enemy description in a later
			# map, using the same BattleScreen layout without modifying progression.
			for stage_n: int in [77, 78]:
				var late := Progression.stage_for_battle(stage_n)
				ck(late.get("goal", "") == "hold" if stage_n == 77 else bool(GameData.stage(stage_n).get("boss", false)), prefix + " late hold/boss fixture")
				if not late.is_empty():
					var player := Player.new(Player.default_state())
					var squad: Array[Dictionary] = player.squad_for_stage(1)
					squad[0]["name"] = "Nguyễn Ánh D"
					var host := Control.new()
					root.add_child(host)
					host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
					host.theme = Battle.UiTheme.make()
					var constrained := Battle.new()
					host.add_child(constrained)
					constrained.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
					constrained.build(late, Battle.DEFAULT_CELLS, squad, Progression.foe_pm(int(late.id)), 1, host)
					constrained.set_process(false)
					constrained.finish_loading()
					await frames()
					ck(constrained._hold_box.visible == (stage_n == 77), prefix + " correct hold timer")
					await click(cell_at(constrained, constrained.formation[0]))
					geometry(constrained, prefix + " long-name late pup")
					for enemy: DogUnit in constrained.sim.units:
						if enemy.is_foe:
							await click(cell_at(constrained, enemy.cell))
							geometry(constrained, prefix + " late enemy")
					host.queue_free()
					await frames()
			app.queue_free()
			await frames()
	print("Inspector: min logical cell ", min_logical, ", min physical cell ", min_physical, ", max card height ", max_card_height)
	print("PASS " if failures == 0 else "FAIL ", checks - failures, "/", checks, " inspector layout checks")
	quit(0 if failures == 0 else 1)
