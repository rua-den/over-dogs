extends SceneTree
## Compact Home still exposes the right next action at both ends of progression.
const MAIN := preload("res://ui/main.tscn")
const YardDisplay := preload("res://ui/i18n/yard_display.gd")
var app: Control
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func frames() -> void:
	for i: int in 7:
		await process_frame

func click(b: Button) -> void:
	await click_at(b.get_global_rect().get_center())

func click_at(point: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = point
	e.pressed = true
	root.push_input(e, true)
	var release := e.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)
	await frames()

func home() -> Control:
	app.go("home")
	await frames()
	return app.screen

func run() -> void:
	var profile := "user://yard_actions_%d" % OS.get_process_id()
	OdLocale.preference_path = profile + ".cfg"
	for lang: String in ["vi", "en"]:
		OdLocale.change(lang)
		app = MAIN.instantiate()
		app.save_directory = profile + "_" + lang
		app.playtest_enabled = false
		app.bench_enabled = false
		root.add_child(app)
		await frames()
		root.size = Vector2i(320, 568)
		app.player.set_dog_name("Bản đồ")
		var h: Control = await home()
		check(h.lesson_button == null and h.goal_button == null and h.reward_button == null, "no duplicate new-player lesson or unavailable tasks")
		check(h.primary_button.text == OdLocale.text("Học chơi · Màn 1"), "first Home teaches via gold CTA")
		await click(h.primary_button)
		check(app.screen_name == "map" and app.screen.lesson and not app.practice_lesson, "fresh tap opens real stage lesson")
		for n: int in range(1, 21):
			app.player.claim_stage(n)
		for id: String in app.player.unseen_stories():
			app.player.see("story:" + id)
		app.player.state.rice = 0
		app._yard_receipts.append({"stage":1,"first":false,"reason":"","reward":{"rice":20,"stone":0,"shards":{}}})
		for sz: Vector2i in [Vector2i(320,568), Vector2i(360,640), Vector2i(412,915), Vector2i(1280,720)]:
			root.size = sz
			h = await home()
			var goal: Dictionary = app.player.next_goal()
			check(h.goal_button.accessibility_name == YardDisplay.goal(app.player, goal), "full localized status retained")
			check(h.goal_button.text.contains(OdLocale.text("Thiếu %s cơm", Player.group(goal.missing))), "shortfall visible without hover")
			check(h.goal_button.get_parent() == h.reward_button.get_parent(), "one shared status row")
			check(h.reward_button.accessibility_name == OdLocale.text("Xem phần thưởng") and h.reward_button.text == OdLocale.text("Quà trận"), "visible and announced reward receipt")
			check(h.lesson_button.text == "" and h.lesson_button.icon != null and h.lesson_button.tooltip_text == OdLocale.text("Học chơi"), "one-tap localized practice replay")
			check(h._bottom.size.y <= 112 and h.primary_button.global_position.y < h.map_button.global_position.y, "CTA above dock in two-row budget")
			var before: Dictionary = app.state.duplicate(true)
			await click(h.modes_button)
			var tower: Button = app.overlay.find_child("Mode_tower",true,false)
			check(tower != null and app.overlay.find_child("Mode_weekly",true,false) == null and app.overlay.find_child("Mode_expedition",true,false) == null,"only unlocked mode offered")
			await click(app.overlay.find_child("CloseModes",true,false))
			check(app.overlay == null and app.state == before and root.gui_get_focus_owner() == h.modes_button,"opening and canceling restores launcher focus")
			await click(h.modes_button)
			await click_at(Vector2(2, 2))
			check(app.overlay == null and app.state == before and root.gui_get_focus_owner() == h.modes_button,"outside tap restores launcher focus without save")
			var yard: Rect2 = h.yard_rect()
			for b: Button in [h.goal_button,h.reward_button,h.lesson_button,h.map_button,h.dogs_button,h.bag_button,h.team_button,h.settings_button,h.primary_button,h.modes_button]:
				var r := b.get_global_rect()
				check(h.get_global_rect().encloses(r) and minf(r.size.x,r.size.y) >= 52, "touch targets fit")
			for b: Button in [h.bowl_button,h.photo_button,h.chest_button]:
				check(not b.get_global_rect().intersects(h._tasks.get_global_rect()), "yard items clear tasks")
			check(not h._bottom.get_global_rect().intersects(Rect2(h.global_position + yard.position, yard.size)), "clear walking area")
			print("YARD_COMPACT ",lang," ",sz," dog-area=",yard.size," dock-height=",h._bottom.size.y)
		await click(h.goal_button)
		check(app.screen_name == "map","rice shortfall goes to map")
		app.player.state.rice = 90000
		h = await home()
		await click(h.goal_button)
		check(app.screen_name == "dog","available upgrade goes to dog")
		h = await home()
		await click(h.reward_button)
		check(app.screen_name == "reward","receipt presented")
		h = await home()
		await click(h.lesson_button)
		check(app.screen_name == "map" and app.practice_lesson,"mature practice kept separate")
		app.free()
	print("%s yard compact actions: %d/%d" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(int(failures != 0))
