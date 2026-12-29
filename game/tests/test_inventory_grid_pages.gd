extends SceneTree
## Real Home -> Bag; one visible grid page regardless of quantities, even near
## SaveStore's maximum. Selection, navigation, and opening a profile are read-only.

var good := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	good += int(ok)
	failed += int(not ok)
	if not ok:
		printerr("FAIL ", msg)

func frames() -> void:
	for i in 4:
		await process_frame

func key(code: Key) -> void:
	var evt := InputEventKey.new()
	evt.keycode = code
	evt.pressed = true
	root.push_input(evt, true)
	evt = evt.duplicate()
	evt.pressed = false
	root.push_input(evt, true)
	await frames()


func run() -> void:
	var app: Control = load("res://ui/main.tscn").instantiate()
	app.save_directory = "user://grid_pages_" + str(OS.get_process_id())
	root.add_child(app)
	app.player.state.sound = false
	app.player.set_dog_name("Bơ Đậu Phộng")
	for i in range(1,9):
		app.player.claim_stage(i)
	app.player.state.team = ["vang"]
	app.player.state.bag = {"red-collar:1": 1000000000, "rain-coat:2": 1}
	for id: String in app.player.state.dogs:
		app.player.state.dogs[id].gear = {}
	for id: String in ["vang", "milo"]:
		app.player.state.dogs[id].gear.collar = {"item": "red-collar", "tier": 1}
	var unchanged: Dictionary = app.player.state.duplicate(true)
	for lang: String in ["vi", "en"]:
		OdLocale.language = lang
		TranslationServer.set_locale(lang)
		for size: Vector2i in [Vector2i(320,568), Vector2i(360,640), Vector2i(412,915)]:
			root.size = size
			app.go("home")
			app.screen.bag_button.pressed.emit()
			await frames()
			var bag: Control = app.screen
			check(bag.owned_count == 1000000003 and bag.worn_count == 2, "actual free + all dogs including benched")
			check(bag.grid.columns == 5 and bag.grid.get_child_count() == 100, "no unbounded allocation")
			var last: Control = bag.grid.get_child(4)
			check(last.global_position.x + last.size.x <= bag.get_global_rect().end.x + 1, "five columns fit")
			check(bag.grid.get_child(0).size.y >= 50, "usable touch target")
			var scroll: ScrollContainer = bag.body.get_parent()
			check(bag.grid.get_child(19).get_global_rect().end.y <= scroll.get_global_rect().end.y + 1, "first four full rows on entrance")
			var summary: Label = bag.find_child("InventoryCount",true,false)
			check(not scroll.is_ancestor_of(summary) and summary.global_position.y < scroll.global_position.y, "counts pinned above inventory")
			check(not bag.track_buttons.collar.is_visible_in_tree(), "upgrade detail collapsed on entry")
			bag.find_child("UpgradeToggle",true,false).pressed.emit()
			check(bag.track_buttons.collar.is_visible_in_tree(), "one tap opens active upgrade")
			bag.find_child("UpgradeToggle",true,false).pressed.emit()
			print("Grid entry logical: ", size, " ",lang," count y=",summary.global_position.y," grid y=",bag.grid.global_position.y," fourth row end=",bag.grid.get_child(19).get_global_rect().end.y," viewport bottom=",scroll.get_global_rect().end.y)
			var worn: Button = bag.item_buttons["red-collar:1:worn:milo"]
			var spare: Button = bag.item_buttons["red-collar:1"]
			check(worn.get_meta("wearer") == "milo" and worn.find_child("WearerBadge", true, false) != null and worn.accessibility_name.contains("Milo"), "equipped dog identity")
			check(bag.item_buttons["red-collar:1:worn"].accessibility_name.contains("Bơ Đậu Phộng"), "custom owner name")
			check(spare.get_meta("wearer") == "" and spare.find_child("WearerBadge", true, false) == null, "spare never mistaken for equipped")
			check(bag.item_buttons.has("rain-coat:2"), "rare distinct item not buried behind mass stack")
			spare.grab_focus()
			var e := InputEventKey.new()
			e.keycode = KEY_ENTER
			e.pressed = true
			root.push_input(e, true)
			e = e.duplicate()
			e.pressed = false
			root.push_input(e, true)
			await frames()
			check(app.overlay != null and bag.selected_action.disabled, "keyboard inspects same-as-worn spare without equipping")
			for code: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB]:
				await key(code)
				check(app.overlay != null and app.overlay.is_ancestor_of(root.gui_get_focus_owner()), "disabled-action modal traps keyboard")
			await key(KEY_ESCAPE)
			check(app.overlay == null and root.gui_get_focus_owner() == spare, "exact inspected spare regains focus")
			var duplicate := bag.grid.get_children().filter(func(n: Node): return n.get_meta("item_key", "") == "red-collar:1")[1] as Button
			duplicate.grab_focus()
			await key(KEY_ENTER)
			check(app.overlay != null and bag.selected_action.disabled, "separate duplicate inspected")
			await key(KEY_ESCAPE)
			check(root.gui_get_focus_owner() == duplicate, "same-key distinct tile regains focus")
			worn.pressed.emit()
			check(bag.selected_action.accessibility_name == OdLocale.text("Xem %s", "Milo"), "other wearer's copy is not silently taken")
			for code: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB]:
				await key(code)
				check(app.overlay != null and app.overlay.is_ancestor_of(root.gui_get_focus_owner()), "enabled-action modal traps keyboard")
			await key(KEY_ESCAPE)
			check(app.overlay == null and root.gui_get_focus_owner() == worn, "exact inspected worn copy regains focus")
			bag.find_child("NextPage", true, false).pressed.emit()
			await frames()
			check(app.screen.page == 1 and app.screen.grid.get_child_count() == 100 and not app.screen.item_buttons.has("red-collar:1:worn"), "next page of actual free copies")
			app.go("bag", {"dog":"vang", "page":999999999})
			await frames()
			check(app.screen.page == 10000000 and app.screen.grid.get_children().filter(func(n: Node): return n is Button).size() == 3, "last page contains exactly three real copies")
			app.go("dog", {"dog":"milo"})
			await frames()
			var slots: Control = app.screen.find_child("ProfileLoadout", true, false)
			var actual_slots := slots.find_children("Slot_*","VBoxContainer",true,false)
			check(actual_slots.size() == 4 and slots.find_children("*","Button",true,false).is_empty(), "profile has four actual inspect-only tiles")
			for tile: Control in actual_slots:
				var caption: Label = tile.get_node("SlotCaption")
				var line_h := caption.get_theme_font("font").get_height(caption.get_theme_font_size("font_size"))
				check(caption.size.y >= line_h and caption.get_visible_line_count() > 0, "visible legible slot caption " + tile.name)
			check(slots.find_child("Slot_collar",true,false).accessibility_name.contains(OdLocale.text(GameData.item("red-collar").name)), "worn item name resolved")
			check(slots.find_child("Slot_paws",true,false).accessibility_name.contains(OdLocale.text("Ô này đang trống.")), "empty slot status localized")
			check(app.player.state == unchanged, "all browse interactions leave save untouched")
	for player: Node in app.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	await create_timer(0.25, true, false, true).timeout
	app.free()
	await frames()
	print(("%s grid pages %d/%d" % ["PASS" if failed==0 else "FAIL", good, good+failed]))
	quit(int(failed>0))
