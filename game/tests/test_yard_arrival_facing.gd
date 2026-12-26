extends SceneTree
## Regression: stopping a natural yard run keeps its authored cardinal facing.
const YardDog := preload("res://ui/screens/yard_dog.gd")
const SpriteDb := preload("res://ui/sprite_db.gd")
const DIRECTIONS := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
var checks := 0
var failures := 0
var wrong := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", text)

func run() -> void:
	var roster: Array = GameData.dogs()
	ck(roster.size() == 12, "current playable roster")
	for entry: Dictionary in roster:
		var dog := YardDog.new()
		root.add_child(dog)
		dog.setup(entry.id, {})
		dog.place(Rect2(0, 0, 500, 500), Vector2(200, 200))
		var idle: Dictionary = SpriteDb.get_art(entry.art).idle
		var original := Image.load_from_file(ProjectSettings.globalize_path(idle.texture.resource_path))
		ck(not original.is_empty(), entry.id + " actual idle atlas readable")
		for direction: String in DIRECTIONS:
			var goal: Vector2 = dog.position + 8.0 * DIRECTIONS[direction]
			dog._wait = 0.0
			dog._target = goal
			dog.run_toward(goal)
			ck(dog.view.running and dog.view.facing == direction, entry.id + " run towards " + direction)
			# Same deterministic RNG order as the old stop: rest pose draw then wait draw.
			seed(713)
			var reaction_face: String = ["down", "left", "right"].pick_random()
			var wait_after_stop := randf_range(0.8, 3.5)
			var after := randi()
			seed(713)
			for step in 60:
				dog._process(1.0 / 60.0)
				if not dog.view.running:
					break
			ck(not dog.view.running and dog.position.distance_to(goal) < 2.0, entry.id + " arrived")
			if dog.view.facing != direction:
				wrong += 1
			ck(dog.view.facing == direction, "%s %s arrives facing %s" % [entry.id, direction, dog.view.facing])
			ck(is_equal_approx(dog._wait, wait_after_stop) and randi() == after, "unchanged visual wait and RNG progression")
			var row: int = idle.rows.find(direction)
			var draw: Dictionary = dog.view._draw_plan()
			ck(row >= 0 and draw.body == idle.texture and draw.region.position.y == row * int(idle.cell), "real Idle direction selected")
			if row >= 0 and not original.is_empty():
				var cell: int = idle.cell
				ck(original.get_region(Rect2i(0, row * cell, cell, cell)).get_used_rect().has_area(), "authored visible pose")
			dog._process(0.1)
			ck(not dog.view.running and dog.view.facing == direction, "idle keeps heading while waiting")
			seed(713)
			dog._stand()
			ck(dog.view.facing == reaction_face, "explicit/scripted stand still chooses original look-at pose")
		dog.free()
	print("Natural arrivals: ", wrong, " / ", roster.size() * 4, " stop-facing mismatches")
	print("PASS " if failures == 0 else "FAIL ", checks - failures, "/", checks, " yard facing checks")
	quit(1 if failures else 0)
