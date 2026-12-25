extends SceneTree
const MAIN := preload("res://ui/main.tscn")
const TODAY := "2026-12-24"
var app: Control
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + name)

func frames() -> void:
	for i: int in 6:
		await process_frame

func icon_check(node: Button, name: String) -> void:
	check(node != null and node.icon != null and node.text == "", name + " icon only")
	check(not node.accessibility_name.is_empty() and node.tooltip_text == node.accessibility_name, name + " semantics")
	check(minf(node.size.x,node.size.y) >= 52, name + " touch size")

func _run() -> void:
	var profile := "user://icon_nav_lane_%d" % OS.get_process_id()
	var state := SaveStore.default_state()
	var p := Player.new(state.player, func() -> String: return TODAY)
	for n: int in range(1,11):
		p.claim_stage(n)
	for id: String in p.unseen_stories():
		p.see("story:"+id)
	p.state.sound = false
	p.state.imported = true
	SaveStore.new(profile).save_state(state)
	OdLocale.preference_path = profile + ".cfg"
	app = MAIN.instantiate()
	app.save_directory = profile
	app.today = func() -> String: return TODAY
	root.add_child(app)
	for lang: String in ["vi","en"]:
		OdLocale.change(lang)
		for resolution: Vector2i in [Vector2i(320,568), Vector2i(360,640), Vector2i(412,915)]:
			root.size = resolution
			app.go("home")
			await frames()
			for pair: Array in [[app.screen.dogs_button,"Đàn chó"], [app.screen.bag_button,"Kho đồ"], [app.screen.team_button,"Đội"], [app.screen.map_button,"Bản đồ"]]:
				var nav: Button = pair[0]
				icon_check(nav, lang + " " + pair[1])
				check(nav.tooltip_text == OdLocale.text(pair[1]), "localized semantic")
			check(app.screen.settings_button.accessibility_name == OdLocale.text("Cài đặt"), "settings title")
			for dog: Button in app.screen.dogs:
				check(not dog.accessibility_name.is_empty(), "dog name available")
			app.screen._guide(1)
			await frames()
			var back: Button
			for b: Button in app.overlay.find_children("*","Button",true,false):
				if b.tooltip_text == OdLocale.text("Lùi"):
					back = b
			icon_check(back, "guide previous")
			back.pressed.emit()
			await frames()
			check(app.overlay != null, "guide previous navigates")
			app.close_popup()
			app.screen.map_button.pressed.emit()
			await frames()
			check(app.screen_name == "map", "map icon route")
			app.go("photo")
			await frames()
			icon_check(app.screen.pose_button,"pose")
			app.screen.pose_button.pressed.emit()
			check(app.screen.pose == 1, "pose action")
			check(app.screen.primary_button.icon != null, "camera CTA")
			app.go("settings")
			await frames()
			check(app.screen.sound_button.icon != null and not app.screen.sound_button.text.is_empty(), "sound maintains explicit state")
			# Switch language without rebuilding Settings; the Back icon must keep current semantics.
			var other := "en" if lang == "vi" else "vi"
			app.screen.language_buttons[other].pressed.emit()
			await frames()
			check(app.screen.back_button.accessibility_name == OdLocale.text("Lùi")
				and app.screen.back_button.tooltip_text == OdLocale.text("Lùi"), "live locale Back semantics")
			app.screen.language_buttons[lang].pressed.emit()
			await frames()
			check(app.screen.back_button.accessibility_name == OdLocale.text("Lùi")
				and app.screen.back_button.tooltip_text == OdLocale.text("Lùi"), "restored locale Back semantics")
	app.free()
	print("%s icon nav lane: %d/%d" % ["PASS" if failures == 0 else "FAIL", checks-failures,checks])
	quit(0 if failures == 0 else 1)
