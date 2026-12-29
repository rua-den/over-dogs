extends SceneTree
## Real profile buttons, both languages, every skill, every threshold.
const ART := preload("res://ui/screens/dog_skill_art.gd")
const TEXTS := preload("res://ui/battle_fx/texts.gd")
var checks := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL: ", message)

func frames() -> void:
	for i: int in 4:
		await process_frame

func click(b: Button) -> void:
	var event := InputEventMouseButton.new()
	event.position = b.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await frames()

func press_key(code: Key, shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.shift_pressed = shift
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await frames()

func run() -> void:
	var app: Control = load("res://ui/main.tscn").instantiate()
	app.save_directory = "user://skill_milestones_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(app.save_directory)
	app.playtest_enabled = false
	root.add_child(app)
	await frames()
	app.player.set_dog_name("Milo")
	app.player.claim_stage(1)
	for dims: Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915)]:
		root.size = dims
		for lang: String in ["vi", "en"]:
			OdLocale.preference_path = "user://skill_milestones_%d.cfg" % OS.get_process_id()
			OdLocale.change(lang)
			for data: Dictionary in GameData.dogs():
				var dog: Dictionary = {"level":17,"star":1,"gear":{}}
				app.player.state.dogs[data.id] = dog
				app.player.state.rice = 100000
				var before: Dictionary = app.player.state.duplicate(true)
				app.go("dog", {"dog":data.id})
				await frames()
				var context := "%s %s %s" % [dims,lang,data.id]
				var entry: Button = app.screen.find_child("SkillDetails", true, false)
				ck(entry.icon == ART.BY_KIND[data.skill.kind] and not entry.accessibility_name.is_empty(), context + " exact skill control")
				var scroll: ScrollContainer = app.screen.body.get_parent()
				scroll.ensure_control_visible(entry)
				await frames()
				ck(app.unlocked("level") and not app.screen.primary_button.disabled and app.player.state.rice >= Progression.level_cost(dog.level), context + " affordable primary is live")
				entry.grab_focus()
				await press_key(KEY_ENTER)
				ck(app.overlay != null and app.player.state == before, context + " keyboard confirm opens once without spending")
				if app.overlay != null:
					var future: Button = app.overlay.find_child("Tier40", true, false)
					future.grab_focus()
					await press_key(KEY_ENTER)
					ck(app.overlay != null and future.button_pressed and app.player.state == before, context + " keyboard future tier does not close or spend")
					for code: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB]:
						await press_key(code)
						ck(app.overlay != null and app.overlay.is_ancestor_of(root.gui_get_focus_owner()) and app.player.state == before, context + " direction/Tab stays in read-only modal")
					await press_key(KEY_TAB,true)
					ck(app.overlay != null and app.overlay.is_ancestor_of(root.gui_get_focus_owner()) and app.player.state == before, context + " Shift+Tab stays in modal")
					await press_key(KEY_ESCAPE)
					ck(app.overlay == null and entry.has_focus(), context + " Cancel returns to profile control")
				await click(entry)
				ck(app.overlay != null, context + " actual entry tap")
				if app.overlay == null:
					continue
				var modal: Control = app.overlay
				var rail: HBoxContainer = modal.find_child("SkillMilestones", true, false)
				var status: Label = modal.find_child("TierStatus", true, false)
				var effect: Label = modal.find_child("TierEffect", true, false)
				var desc: Label = modal.find_child("SkillExplanation", true, false)
				ck(rail.get_child_count() == 4 and rail.get_child(1).button_pressed, context + " default highest reached")
				var hero: TextureRect = modal.find_child("InspectedSkillIcon", true, false)
				ck(hero.texture == entry.icon and root.get_visible_rect().encloses(hero.get_global_rect()), context + " correct modal art")
				ck(root.get_visible_rect().encloses(desc.get_global_rect()) and desc.size.x >= 180, context + " readable explanation width")
				ck(desc.text == OdLocale.text(TEXTS.SKILLS[data.skill.kind][1]), context + " full written explanation")
				for threshold: int in [1,10,25,40]:
					var tab := rail.get_node("Tier%d" % threshold) as Button
					var reached: bool = threshold <= dog.level
					var state := OdLocale.text("Đã đạt" if reached else "Chưa đạt")
					var label := OdLocale.text("Cấp %d", threshold)
					ck(tab.icon != null and (tab.icon == ART.LOCK) == (not reached), context + " icon state")
					ck(tab.accessibility_name == label + " · " + state and tab.focus_mode == Control.FOCUS_ALL, context + " semantic label")
					ck(root.get_visible_rect().encloses(tab.get_global_rect()) and tab.size.x * root.get_final_transform().get_scale().x >= 44, context + " touch target")
					await click(tab)
					var trial := dog.duplicate()
					trial.level = threshold
					var unit := Progression.build_unit(data.id, trial, app.player.state.slots, app.player.state.team)
					ck(tab.button_pressed and status.text == "%s · %s · ×%.2f" % [label, state, unit.skill_pm / 1000.0], context + " selected tier")
					ck(effect.text == DogBattle.skill_preview(unit) and root.get_visible_rect().encloses(effect.get_global_rect()), context + " accurate numeric text")
				var close := modal.find_children("*", "Button", true, false).back() as Button
				await click(close)
				ck(app.overlay == null and app.player.state == before, context + " close without progress mutation")
	for node: Node in root.find_children("*", "AudioStreamPlayer", true, false):
		node.stop()
		node.stream = null
	var folder: String = app.save_directory
	app.free()
	await create_timer(0.35,true,false,true).timeout
	await frames()
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(OdLocale.preference_path)
	print("PASS " if failed == 0 else "FAIL ", "skill milestone profile: ", checks-failed, "/", checks)
	quit(1 if failed else 0)
