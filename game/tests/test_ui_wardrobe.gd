extends SceneTree
## UX-001: lướt đồ vẫn thấy đúng cún, đúng lớp trang bị; không dùng ảnh chụp giả.
# Three wrappers call the same real equip/remove test on disjoint slices.
# Keep each native invocation within the normal timeout without skipping pairs.
const SHARDS := 3
var save_dir: String

func shard_index() -> int:
	return 0
const DogView := preload("res://ui/screens/dog_view.gd")
var main: Control
var checks := 0
var failures := 0

func _initialize() -> void:
	save_dir = "user://test_ui_wardrobe_%d" % shard_index()
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + what)

func frames(n: int = 3) -> void:
	for i: int in n:
		await process_frame

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(save_dir)
	for file: String in DirAccess.get_files_at(save_dir):
		DirAccess.remove_absolute(save_dir.path_join(file))
	main = load("res://ui/main.tscn").instantiate()
	main.save_directory = save_dir
	root.add_child(main)
	await frames()
	main.player.set_dog_name("Vàng")
	for n: int in range(1, GameData.stage_count() + 1):
		main.player.claim_stage(n)
	# Coverage fixture includes post-chapter dogs, not a claim of playable unlocks.
	for dog: Dictionary in GameData.dogs():
		if not main.player.state.dogs.has(dog.id):
			main.player.state.dogs[dog.id] = {"level":1,"star":1,"gear":{}}
	var shard := shard_index()
	if shard < 0 or shard >= SHARDS:
		printerr("FAIL invalid wardrobe test shard: ", shard)
		quit(1)
		return
	var viewports: Array[Vector2i] = [Vector2i(320,568), Vector2i(360,640), Vector2i(412,915)]
	if shard != 0:
		# The old three viewport checks remain in shard 1. Every shard still
		# equips/removes at the same final 412×915 viewport as the old loop.
		viewports.clear()
		root.size = Vector2i(412,915)
		await frames()
	for size: Vector2i in viewports:
		root.size = size
		main.go("bag", {"dog":"vang"})
		await frames()
		var hero := main.screen.find_child("WornDogPreview", true, false) as DogView
		check(hero != null, "native worn preview exists at " + str(size))
		if hero == null:
			continue
		var scroll: ScrollContainer = main.screen.body.get_parent()
		var y := hero.global_position.y
		scroll.scroll_vertical = 9000
		await frames()
		check(not scroll.is_ancestor_of(hero) and is_equal_approx(y, hero.global_position.y), "dog stays on screen when scrolling")
		check(hero.get_global_rect().end.y <= scroll.get_global_rect().position.y + 1 and scroll.size.y >= 116, "pinned header leaves usable list height")
	if failures == 0:
		var fitted := 0
		var total := 0
		var roster: Array = GameData.dogs()
		var dog_ids := PackedStringArray()
		for index: int in range(shard, roster.size(), SHARDS):
			var dog: Dictionary = roster[index]
			dog_ids.append(dog.id)
			for item: Dictionary in GameData.gear().items:
				total += 1
				main.player.state.dogs[dog.id].gear = {}
				main.player.state.bag["%s:1" % item.id] = 1
				main.go("bag", {"dog":dog.id,"slot":item.slot})
				var wear: Button = main.screen.item_buttons["%s:1" % item.id]
				wear.pressed.emit()
				main.screen.selected_action.pressed.emit()
				var view := main.screen.find_child("WornDogPreview", true, false) as DogView
				var caption := main.screen.find_child("WornGearStatus", true, false) as Label
				var has_layer := ResourceLoader.exists("res://assets/gear/%s/%s.png" % [dog.art,item.id])
				check(view.art == dog.art and view.gear[item.slot].item == item.id, "right dog/item " + dog.id + "/" + item.id)
				check(view.layer_count() == int(has_layer), "matched actual resource")
				check(caption.text.contains(item.name) and caption.text.contains("Chưa có hình") != has_layer, "honest current item label")
				var remove: Button = main.screen.item_buttons["%s:1:worn" % item.id]
				remove.pressed.emit()
				main.screen.selected_action.pressed.emit()
				var bare := main.screen.find_child("WornDogPreview", true, false) as DogView
				check(bare.layer_count() == 0 and not bare.gear.has(item.slot), "remove clears matched layer")
				fitted += int(has_layer)
				await frames(1)
		check(total > 0 and total == range(shard, roster.size(), SHARDS).size() * GameData.gear().items.size(), "complete shard coverage")
		print("WARDROBE SHARD %d/%d dogs=%s fitted=%d total=%d" % [shard + 1, SHARDS, ",".join(dog_ids), fitted, total])
	for node: Node in root.find_children("*", "AudioStreamPlayer", true, false):
		node.stop()
		node.stream = null
	await create_timer(0.25, true, false, true).timeout
	main.free()
	await frames(3)
	for file: String in DirAccess.get_files_at(save_dir):
		DirAccess.remove_absolute(save_dir.path_join(file))
	DirAccess.remove_absolute(save_dir)
	print("%s wardrobe: %d checks, %d failures" % ["PASS" if failures == 0 else "FAIL",checks,failures])
	quit(int(failures != 0))
