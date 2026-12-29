extends SceneTree
## UX-002: ở trang cún, ảnh ở lại trên và thao tác bên dưới; 3 biểu tượng luôn có nhãn.
const SAVE_DIR := "user://test_ui_profile"
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL " + what)

func frames(n: int = 3) -> void:
	for i: int in n:
		await process_frame

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	for f: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(f))
	var main: Control = load("res://ui/main.tscn").instantiate()
	main.save_directory = SAVE_DIR
	root.add_child(main)
	await frames()
	main.player.set_dog_name("Bơ Đậu Phộng")
	main.player.claim_stage(1)
	# Post-chapter roster is a fixture, not proof that every dog is already unlocked.
	for d: Dictionary in GameData.dogs():
		main.player.state.dogs[d.id] = {"level":2,"star":1,"gear":{"collar":{"item":"red-collar","tier":1}}}
	for dims: Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915)]:
		root.size = dims
		await frames()
		var tested := 0
		for d: Dictionary in GameData.dogs():
			main.go("dog", {"dog":d.id})
			await frames()
			var scroll: ScrollContainer = main.screen.body.get_parent()
			var picture: Control = main.screen.view
			var y := picture.global_position.y
			var loadout: Control = main.screen.find_child("ProfileLoadout",true,false)
			var slots := loadout.find_children("Slot_*","VBoxContainer",true,false)
			var start := loadout.global_position
			check(slots.size() == 4 and loadout.find_children("*","Button",true,false).is_empty(), "exact four real read-only gear slots")
			for key: String in GameData.SLOTS:
				var slot := loadout.find_child("Slot_" + key,true,false) as Control
				var caption := slot.get_node("SlotCaption") as Label
				check(loadout.get_global_rect().encloses(slot.get_global_rect()) and not slot.get_global_rect().intersects(picture.get_global_rect()), "gear slot bounds and hero disjoint "+key)
				check(slot.get_global_rect().encloses(caption.get_global_rect()) and caption.get_visible_line_count() == caption.get_line_count(), "full visible item caption "+key)
			scroll.scroll_vertical = 10000
			await frames()
			check(not scroll.is_ancestor_of(loadout) and loadout.global_position == start, "gear remains pinned with hero")
			check(not scroll.is_ancestor_of(picture) and is_equal_approx(y,picture.global_position.y), "%s %s: profile portrait stays pinned" % [dims,d.id])
			check(main.screen.find_child("ProfileGearStatus", true, false) == null and main.screen.find_child("SkillPreview", true, false) != null, "profile no gear controls, retains skill")
			for stat: String in ["hp","power","speed"]:
				var icon := main.screen.find_child("Stat_" + stat, true, false) as TextureRect
				check(icon != null and icon.texture != null and icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, "runtime stat icon " + stat)
			check(picture.get_global_rect().end.y <= scroll.global_position.y + 1 and scroll.size.y >= 116, "details remain accessible")
			main.go("home")
			main.screen.bag_button.pressed.emit()
			main.screen.dog_buttons[d.id].pressed.emit()
			await frames()
			check(main.screen_name == "bag" and main.screen.dog_id == d.id, "shared inventory selects this dog")
			var badge: Label = main.screen.find_child("WornGearStatus", true, false)
			var available := ResourceLoader.exists("res://assets/gear/%s/red-collar.png" % d.art)
			check(badge != null and (badge.text.to_lower().contains("chưa có hình") != available), "worn item coverage visible in inventory")
			tested += 1
		print("PROFILE %s: checked %d dogs" % [dims,tested])
	# Every canonical item caption, both locales and all three widths. This
	# exercises the actual pinned rail layout, including long raw starter names.
	for lang: String in ["vi", "en"]:
		OdLocale.language = lang
		TranslationServer.set_locale(lang)
		for dims: Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915)]:
			root.size=dims
			for item: Dictionary in GameData.gear().items:
				main.player.state.dogs.vang.gear={item.slot:{"item":item.id,"tier":1}}
				main.go("dog",{"dog":"vang"})
				await frames()
				var profile: Control = main.screen
				var loadout: Control = profile.find_child("ProfileLoadout",true,false)
				var slot: Control = loadout.find_child("Slot_"+item.slot,true,false)
				var caption: Label = slot.get_node("SlotCaption")
				var expect_name := OdLocale.text(item.name)
				check(caption.text == expect_name and caption.get_visible_line_count() == caption.get_line_count() and caption.get_visible_line_count() > 0, "%s %s %s full item caption" % [lang,dims,item.id])
				check(slot.get_global_rect().encloses(caption.get_global_rect()) and not slot.get_global_rect().intersects(profile.view.get_global_rect()), "item slot bounds and hero disjoint")
				check(profile.title_label.get_visible_line_count() > 0 and profile.title_label.accessibility_name == profile.title_label.text and profile.title_label.tooltip_text == profile.title_label.text, "raw profile identity remains visible and accessible")
	for a: Node in root.find_children("*","AudioStreamPlayer",true,false):
		a.stop()
		a.stream = null
	await create_timer(0.25,true,false,true).timeout
	main.free()
	await frames()
	for f: String in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(f))
	DirAccess.remove_absolute(SAVE_DIR)
	print("%s profile: %d checks; %d failures" % ["PASS" if failures==0 else "FAIL",checks,failures])
	quit(int(failures!=0))
