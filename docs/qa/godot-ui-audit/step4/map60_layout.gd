extends SceneTree
## Geometry/signal audit on real campaign data (not screenshot or played victories).
const MAIN := preload("res://ui/main.tscn")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("_run")

func _check(ok: bool, desc: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", desc)

func settle() -> void:
	for i in 8: await process_frame

func _run() -> void:
	_check(GameData.stage_count() == 60, "real campaign 60")
	var app: Control = MAIN.instantiate()
	app.save_directory = "user://map60_layout_%d" % OS.get_process_id()
	app.playtest_enabled = false
	app.today = func() -> String: return "2026-12-24"
	root.add_child(app)
	await settle()
	var cases := [0,19,20,29,30,39,40,49,50,59,60]
	for dims: Vector2i in [Vector2i(320,568), Vector2i(390,844), Vector2i(1280,720)]:
		root.size = dims
		for cleared: int in cases:
			# Only the view boundary is tested. Do not claim rewards/mutate the data table.
			app.player.state.claimed = cleared
			var next := mini(cleared + 1,60)
			app.go("map", {"stage": next})
			await settle()
			var map: Control = app.screen
			var chapter := int((next - 1) / 10.0) + 1
			_check(map.selected == next and map.chapter == chapter, "next %s @%d" % [dims,cleared])
			_check(map.chapter_buttons.size() == 6 and map.stage_buttons.keys() == range(chapter * 10 - 9,chapter * 10 + 1), "only 10 live stages %s @%d" % [dims,cleared])
			_check(map._field.texture != null and (map.route_status.text.ends_with("Nền tạm") == (chapter >= 4)), "temporary art truth %s @%d" % [dims,cleared])
			var tab: Button = map.chapter_buttons[chapter-1]
			_check(map.chapter_scroll.get_global_rect().encloses(tab.get_global_rect()), "active chapter scrolled into view %s @%d" % [dims,cleared])
			_check(tab.size.y >= 44 and map.fight_button.size.y >= 44 and map.get_global_rect().encloses(map.fight_button.get_global_rect()), "CTA bounds %s @%d" % [dims,cleared])
			for i: int in range(6):
				_check(map.chapter_buttons[i].disabled == (i >= chapter), "chapter lock %s @%d/%d" % [dims,cleared,i+1])
			for n: int in map.stage_buttons:
				_check(map.stage_buttons[n].disabled == (n > next), "stage lock %s @%d/%d" % [dims,cleared,n])
			_check(map.head_marker != null or cleared == 60, "current marker %s @%d" % [dims,cleared])
			# Click previous available chapter, then return to current; verify the design flow.
			if chapter > 1:
				map.chapter_buttons[chapter-2].pressed.emit()
				await settle()
				_check(map.chapter == chapter-1 and map.selected == (chapter-1)*10, "previous real tab %s @%d" % [dims,cleared])
				tab.pressed.emit()
				await settle()
				_check(map.chapter == chapter and map.selected == next, "return real tab %s @%d" % [dims,cleared])
		print("MAP60 layout ", dims, ": 11 route anchors, 6 actual chapters")
	print("MAP60 ", checks, " checks, ", failures, " failures; fixture progress, native signals and geometry, no rendered screenshot")
	app.free()
	await settle()
	quit(1 if failures else 0)
