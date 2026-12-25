extends SceneTree
## Replay genuine dog skills, then saturate the contact-only presentation budget.
const Scenarios := preload("res://tests/skill_scenarios.gd")
const Effect := preload("res://ui/battle_fx/effect.gd")
const Board := preload("res://ui/board.gd")
var checks := 0
var failures := 0


func check(condition: bool, name_: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + name_)


func _initialize() -> void:
	run()


func run() -> void:
	var sfx := preload("res://ui/battle_fx/sfx.gd")
	sfx.volume = 0.0
	root.size = Vector2i(320,568)
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	await process_frame
	check(Effect.VOID_CONTACT.get_size() == Vector2(384,128), "3x128px source atlas loaded")
	for pair: Array in [[-1,-1],[0,0],[39,0],[40,1],[119,1],[120,2],[199,2],[200,-1]]:
		check(Effect.contact_frame(pair[0]) == pair[1], "contact frame at %d ms" % pair[0])
	for cell: float in [44.0, 50.0, 64.0, 80.0]:
		var dest := Effect.contact_rect(Vector2.ONE * cell * 0.5, cell)
		check(dest.position.y + dest.size.y * 91.0 / 128.0 < cell - 15.0, "ink clears HP bars at cell %d" % cell)
		check(dest.position.x + dest.size.x * 118.0 / 128.0 < cell, "ink stays inside target cell %d" % cell)
	for skill: String in ["nip", "aura", "guard", "howl", "trick"]:
		var battle := Scenarios.make(skill, host)
		await process_frame
		Scenarios.cast(battle)
		var event: Dictionary = battle.sim.events[0]
		check(event.skill == skill, "%s: actual skill" % skill)
		var hits := 0
		var damage := 0
		for effect: Dictionary in event.effects:
			if effect.kind == "damage" and effect.amount > 0:
				damage += 1
		for node: Effect in battle.board._fx_layer.get_children():
			if node.contact_art:
				hits += 1
				check(node.fx_kind == "num_damage", "%s: only HP lost" % skill)
				check(node.visible == (node.delay <= 0.0), "%s: respects contact delay" % skill)
		check(hits == mini(damage, Board.MAX_CONTACT_ART), "%s: art count = damage count within budget" % skill)
		check(battle.board.label_overlap() == "", "%s: no overlapping result labels" % skill)
		host.remove_child(battle)
		battle.free()
	var board := Board.new()
	host.add_child(board)
	board.size = Vector2(320,400)
	for i: int in 10:
		board.spawn("num_damage", Vector2.ZERO, board.centre(i), 500.0, 60.0, "2")
	check(board._fx_layer.get_child_count() == 10, "no extra effect nodes")
	check(board.label_nodes().filter(func(n: Effect) -> bool: return n.contact_art).size() == 3, "three including pending")
	board.advance(260.0, 4)
	board.spawn("num_damage", Vector2.ZERO, board.centre(12), 500, 0, "3")
	check(board.label_nodes().back().contact_art, "slot reusable before number expires")
	board.clear_effects()
	board.reduce_contact_motion = true
	board.spawn("num_damage", Vector2.ZERO, board.centre(1), 500, 0, "4")
	check(board.label_nodes().size() == 1 and not board.label_nodes()[0].contact_art, "reduced motion retains HP number only")
	board.reduce_contact_motion = false
	board.spawn("num_damage", Vector2.ZERO, board.centre(1), 500, 0, "0")
	check(not board.label_nodes().back().contact_art, "zero amount never gets impact")
	host.free()
	await create_timer(0.65).timeout
	print("%s test_void_contact: %d/%d checks" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(int(failures != 0))
