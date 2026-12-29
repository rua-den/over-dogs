extends SceneTree
## Icon-first category and equipment actions, real Main controls, isolated fixture.
var app: Control
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", what)

func settle() -> void:
	for i: int in 5:
		await process_frame

func icon_button(b: Button, semantic: String, icon_key: String) -> void:
	ck(b.text.is_empty() and b.icon != null and b.icon.resource_path.ends_with("/" + icon_key + ".svg"), "icon-only " + semantic)
	ck(b.accessibility_name == semantic and b.tooltip_text == semantic, "accessible " + semantic)
	ck(b.size.x >= 52 and b.size.y >= 52, "touch target " + semantic)

func _run() -> void:
	app = load("res://ui/main.tscn").instantiate()
	app.save_directory = "user://icon_gear_%d" % OS.get_process_id()
	root.add_child(app)
	app.player.state = Player.default_state()
	app.player.set_dog_name("Vàng")
	for lang: String in ["vi", "en"]:
		OdLocale.language = lang
		TranslationServer.set_locale(lang)
		app.go("team", {"stage":1})
		await settle()
		var actual_loans := 0
		for id: String in app.player.team_for_stage(1):
			if app.player.state.dogs.has(id):
				continue
			actual_loans += 1
			var guest: Control = app.screen.find_child("Loan_" + id, true, false)
			ck(guest != null and guest.accessibility_name.ends_with(OdLocale.text(" · Mượn")), "loan distinct and labeled")
			var badge := guest.get_node_or_null("LoanBadge") as TextureRect if guest != null else null
			ck(badge != null and badge.texture != null and badge.texture.resource_path.ends_with("/loan.svg"), "loan badge uses dedicated icon")
			ck(not app.screen.dog_buttons.has(id), "loan not selectable as owned")
		ck(actual_loans > 0, "loan fixture exercised")
	for i: int in range(1, 9):
		app.player.claim_stage(i)
	var slots := {"collar":"Vòng cổ", "vest":"Áo", "band":"Khăn", "paws":"Giày"}
	for lang: String in ["vi", "en"]:
		OdLocale.language = lang
		TranslationServer.set_locale(lang)
		for dims: Vector2i in [Vector2i(320,568), Vector2i(360,640), Vector2i(412,915)]:
			root.size = dims
			app.player.state.dogs.vang.gear = {}
			app.go("dog", {"dog":"vang"})
			await settle()
			ck(app.screen.find_child("SkillDetails", true, false) != null and app.screen.find_child("ProfileLoadout", true, false).find_children("Slot_*", "VBoxContainer", true, false).size() == 4, "skills and four read-only slots")
			app.go("home")
			app.screen.bag_button.pressed.emit()
			app.screen.dog_buttons.vang.pressed.emit()
			await settle()
			ck(app.screen_name == "bag" and app.screen.slot == "collar", "Home Inventory opens correct slot")
			for key: String in slots:
				icon_button(app.screen.tab_buttons[key], OdLocale.text(slots[key]), key)
				app.screen.tab_buttons[key].pressed.emit()
				await settle()
				ck(app.screen.track_buttons.keys() == [key], "only active slot is upgradable")
				ck(not app.screen.track_buttons[key].is_visible_in_tree(), "category leaves upgrade collapsed")
				app.screen.find_child("UpgradeToggle",true,false).pressed.emit()
				await settle()
				var upgrade: Button = app.screen.track_buttons[key]
				ck(upgrade.is_visible_in_tree(), "explicit upgrade toggle")
				ck(upgrade.custom_minimum_size.y >= 52 and upgrade.accessibility_name.contains(OdLocale.text(slots[key])), "Upgrade semantic")
				ck(upgrade.icon != null, "Upgrade category and stone icon")
			app.screen.tab_buttons.vest.pressed.emit()
			await settle()
			ck(app.screen.slot == "vest", "Vest tab route")
			app.player.state.bag["tin-collar:1"] = 1
			app.screen.tab_buttons.collar.pressed.emit()
			await settle()
			app.screen.item_buttons["tin-collar:1"].pressed.emit()
			await settle()
			var equip: Button = app.screen.selected_action
			ck(equip.icon.resource_path.ends_with("/plus.svg") and equip.accessibility_name == OdLocale.text("Mặc") and equip.size.y >= 52, "clear explicit modal equip action")
			equip.pressed.emit()
			await settle()
			ck(app.player.state.dogs.vang.gear.collar.item == "tin-collar", "Equip exact gear")
			app.screen.item_buttons["tin-collar:1:worn"].pressed.emit()
			await settle()
			var remove: Button = app.screen.selected_action
			ck(remove.icon.resource_path.ends_with("/remove.svg") and remove.accessibility_name == OdLocale.text("Cởi") and remove.size.y >= 52, "clear explicit modal remove action")
			remove.pressed.emit()
			await settle()
			ck(not app.player.state.dogs.vang.gear.has("collar"), "Remove exact gear")
			app.go_back()
			ck(app.screen_name == "home", "Return to home from inventory")
	app.free()
	await settle()
	print("%s icon dog/gear: %d checks, %d failures" % ["PASS" if failures == 0 else "FAIL", checks, failures])
	quit(int(failures > 0))
