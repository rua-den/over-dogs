extends SceneTree
## Native Bag and Yard share one sprite/atlas between two owned dog IDs
## in this process-only fixture. Verifies draw inputs, not raster/device QA.
const MainScene := preload("res://ui/main.tscn")
const OWNER := "bap"
const OTHER := "dau"
const ART := "golden-retriever"
const ITEM := "field-vest"
const SLOT := "vest"
const KEY := ITEM + ":1"
const IDLE := "res://assets/gear/" + ART + "/" + ITEM + ".png"
const RUN := "res://assets/gear/" + ART + "/run/" + ITEM + ".png"
var scratch := "user://test_gear_shared_art_%s" % Time.get_ticks_usec()
var app: Control
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _ck(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + label)


func _frames() -> void:
	for i: int in 4:
		await process_frame


func _dispose() -> void:
	if is_instance_valid(app):
		for node: Node in app.find_children("*", "AudioStreamPlayer", true, false):
			node.stop()
			node.stream = null
		await create_timer(0.1, true, false, true).timeout
		app.free()
		await _frames()


func _boot() -> void:
	await _dispose()
	app = MainScene.instantiate()
	app.save_directory = scratch
	app.today = func() -> String: return "2026-12-25"
	root.add_child(app)
	await _frames()


func _select_in_bag(dog: String, key: String) -> void:
	app.go("bag", {"dog": dog, "slot": SLOT})
	await _frames()
	var button: Button = app.screen.item_buttons.get(key)
	_ck(button != null and button.is_visible_in_tree() and not button.disabled,
		"native Bag has usable %s for %s" % [key, dog])
	if button != null and not button.disabled:
		button.pressed.emit()
		app.screen.selected_action.pressed.emit()
		await _frames()


func _paths(dog: Button) -> Array:
	return dog.view._draw_plan().layers.map(func(layer: Texture2D) -> String: return layer.resource_path)


func _yard(wearer: String) -> void:
	app.go("home")
	await _frames()
	var by_id: Dictionary = {}
	for dog: Button in app.screen.dogs:
		by_id[dog.dog_id] = dog
		dog.wander = false
		dog.view.animate = false
	_ck(by_id.has(OWNER) and by_id.has(OTHER), "both owned IDs appear in the real yard")
	if not by_id.has(OWNER) or not by_id.has(OTHER):
		return
	var a: Button = by_id[OWNER]
	var b: Button = by_id[OTHER]
	for dog: Button in [a, b]:
		dog._stand()
		dog.view.facing = "right"
	_ck(a.view.art == ART and b.view.art == ART and
		a.view._draw_plan().body == b.view._draw_plan().body, "same art and same body texture, different dog IDs")
	_ck(_paths(a) == ([IDLE] if wearer == OWNER else []) and _paths(b) == ([IDLE] if wearer == OTHER else []),
		"Idle layer belongs only to the actual wearer: " + wearer)
	for dog: Button in [a, b]:
		dog.run_toward(dog.position + Vector2.RIGHT * 20)
		dog.view.frame_offset = 0
		dog.view._ms = 95.0
	_ck(a.view._draw_plan().body == b.view._draw_plan().body and
		a.view._draw_plan().region == b.view._draw_plan().region, "same exact authored Run body/frame")
	_ck(_paths(a) == ([RUN] if wearer == OWNER else []) and _paths(b) == ([RUN] if wearer == OTHER else []),
		"Run layer belongs only to the actual wearer: " + wearer)


func _run() -> void:
	# Authored game dogs have unique art keys today; deliberately alias only the
	# in-memory fixture after native loads, not GameData JSON or external saves.
	var other_entry := GameData.dog(OTHER)
	var original_art: String = other_entry.art
	other_entry.art = ART
	root.size = Vector2i(390, 844)
	await _boot()
	for n: int in range(1, 21):
		_ck(app.player.claim_stage(n).ok, "seed stage receipt %d (not a played match)" % n)
	for id: String in app.player.unseen_stories():
		app.player.see("story:" + id)
	app.player.state.sound = false
	_ck(app.save_now() == OK, "save two owned dogs and earned gear")
	var bag_before: int = app.player.state.bag.get(KEY, 0)
	_ck(bag_before > 0, "compatible tier-1 gear earned via receipts")
	await _select_in_bag(OWNER, KEY)
	_ck(app.player.state.dogs[OWNER].gear.get(SLOT, {}) == {"item": ITEM, "tier": 1} and
		not app.player.state.dogs[OTHER].gear.has(SLOT) and app.player.state.bag.get(KEY, 0) == bag_before - 1,
		"only owner changes and exactly one bag copy is consumed")
	await _yard(OWNER)
	await _boot()
	_ck(app.store.last_load_status == "ok" and
		app.player.state.dogs[OWNER].gear.get(SLOT, {}) == {"item": ITEM, "tier": 1} and
		not app.player.state.dogs[OTHER].gear.has(SLOT), "mounted new Main reads gear by dog ID from disk")
	await _yard(OWNER)
	await _select_in_bag(OWNER, KEY + ":worn")
	_ck(app.player.state.bag.get(KEY, 0) == bag_before, "removal returns exactly one copy")
	await _yard("")
	await _select_in_bag(OTHER, KEY)
	_ck(not app.player.state.dogs[OWNER].gear.has(SLOT) and
		app.player.state.dogs[OTHER].gear.get(SLOT, {}) == {"item": ITEM, "tier": 1}, "same item transfers only through bag")
	await _yard(OTHER)
	await _boot()
	await _yard(OTHER)
	other_entry.art = original_art
	await _dispose()
	for file: String in DirAccess.get_files_at(scratch):
		DirAccess.remove_absolute(scratch.path_join(file))
	DirAccess.remove_absolute(scratch)
	print("%s shared-art native wardrobe: %d/%d checks" % ["PASS" if failures == 0 else "FAIL", checks-failures, checks])
	quit(int(failures != 0))
