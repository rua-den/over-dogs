extends SceneTree
## Actual English Home → dog/gear/team/map → battle/reward, return to VI and reopen locale.
const MAIN := preload("res://ui/main.tscn")
const BattleScreen := preload("res://ui/battle_screen.gd")
const YardDog := preload("res://ui/screens/yard_dog.gd")
const Catalog := preload("res://ui/i18n/catalog.gd")
const YardCatalog := preload("res://ui/i18n/catalog_yard.gd")
const YardDisplay := preload("res://ui/i18n/yard_display.gd")
const TODAY := "2026-12-24"
const USER_NAME := "Bản đồ"
var app: Control
var checks := 0
var failures := 0
var profile := "user://locale_yard_%d" % OS.get_process_id()
var original_locale_path: String


func _initialize() -> void:
	_run.call_deferred()


func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL locale yard: " + label)


func frames(n: int = 5) -> void:
	for i: int in n:
		await process_frame


func labels(where: Node) -> Array[String]:
	var out: Array[String] = []
	for node: Node in where.find_children("*", "Label", true, false):
		if node.is_visible_in_tree():
			out.append(node.text)
	return out


func includes(where: Node, text: String) -> bool:
	for line: String in labels(where):
		if line.contains(text):
			return true
	return false


func write_profile(path: String, n: int) -> void:
	var state := SaveStore.default_state()
	var p := Player.new(state.player, func() -> String: return TODAY)
	for i: int in range(1, n+1):
		p.claim_stage(i)
	for id: String in p.unseen_stories():
		p.see("story:"+id)
	p.state.name = USER_NAME
	p.state.imported = true
	p.state.sound = false
	p.refresh_day()
	p.state.rice = 100000
	p.state.stone = 3000
	for dog: Dictionary in p.state.dogs.values():
		dog.level = 60 if n >= 20 else 9
		dog.star = 5 if n >= 20 else 2
	p.equip("vang", "collar", "tin-collar", 1)
	state.speed = 4
	ck(SaveStore.new(path).save_state(state) == OK, "seed isolated profile")


func mount(path: String) -> void:
	if app != null:
		app.free()
	app = MAIN.instantiate()
	app.save_directory = path
	app.today = func() -> String: return TODAY
	root.add_child(app)
	await frames()


func name_label(where: Node) -> Label:
	for node: Node in where.find_children("*", "Label", true, false):
		if node.text == USER_NAME:
			return node as Label
	return null


func audit(width: Vector2i, title: String) -> void:
	var scale_by := float(root.size.x) / root.get_visible_rect().size.x
	for node: Node in app.screen.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree() or node is ScrollBar:
			continue
		var r := (node as Control).get_global_rect()
		var ancestor := node.get_parent()
		var scroll: ScrollContainer
		while ancestor != null and ancestor != app:
			if ancestor is ScrollContainer:
				scroll = ancestor
				break
			ancestor = ancestor.get_parent()
		if node is BaseButton and not node is YardDog:
			ck(minf(r.size.x, r.size.y) * scale_by >= 44, "%s %s touch" % [width,title])
		if node is Button and node.clip_text and node.text != "":
			var font: Font = node.get_theme_font("font")
			var measured: float = font.get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, node.get_theme_font_size("font_size")).x
			ck(measured <= r.size.x + 0.5, "%s %s text not clipped: %s" % [width,title,node.text])
		if node is Button and scroll == null:
			ck(r.position.x >= app.screen.get_global_rect().position.x - 0.5 and r.end.x <= app.screen.get_global_rect().end.x + 0.5,
				"%s %s button inside screen: %s" % [width,title,node.text])


func _run() -> void:
	original_locale_path = OdLocale.preference_path
	OdLocale.preference_path = profile + ".cfg"
	OdLocale.load_preference()
	ck(OdLocale.change("en") == OK, "English preference saved")
	var spec := RegEx.new()
	spec.compile("%(?:%|[sd])")
	for source: String in YardCatalog.EN:
		var a := spec.search_all(source).map(func(m: RegExMatch) -> String: return m.get_string())
		var b := spec.search_all(YardCatalog.EN[source]).map(func(m: RegExMatch) -> String: return m.get_string())
		ck(a == b and OdLocale.text(source) != "", "valid yard translation format " + source)
	var data_before := GameData.data().duplicate(true)
	var path := profile.path_join("campaign")
	write_profile(path, 20)
	root.size = Vector2i(320,568)
	await mount(path)
	var before: Dictionary = app.state.duplicate(true)
	ck(app.screen_name == "home" and app.screen.primary_button.text == "Next: Stage 21" and app.screen.modes_button.text == "Modes", "actual Home buttons English")
	app.screen.modes_button.pressed.emit()
	ck(app.overlay.find_child("Mode_tower", true, false).text == "Lantern Tower", "real localized Tower inside Modes")
	app.close_popup()
	ck(includes(app.screen, USER_NAME + "'s pack") and app.player.state.name == USER_NAME, "Home raw user-selected collision name")
	app.screen.show_meals()
	await frames()
	ck(includes(app.overlay, "Choose a free meal") and includes(app.overlay, "Food bowl"), "meal dialogue English")
	var meal_found := false
	for node: Node in app.overlay.find_children("*", "Button", true, false):
		meal_found = meal_found or node.text.contains("Porridge")
	ck(meal_found, "actual translated meal choice")
	app.close_popup()
	for width: Vector2i in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		root.size = width
		await frames()
		for mode: String in ["home","dogs","dog","bag","team","map"]:
			app.go(mode, {"dog":"vang"} if mode in ["dog","bag"] else {})
			await frames()
			audit(width,mode)
			match mode:
				"dogs":
					var name := name_label(app.screen.dog_buttons.vang)
					ck(name != null and name.get_total_character_count() == USER_NAME.length(), "roster collision name not auto-translated")
					ck(includes(app.screen,"Lv. 60"), "real roster levels English")
				"dog":
					ck(app.screen.title_label.text == USER_NAME + " · Village dog" and not includes(app.screen,"Wearing 1 items"), "actual profile title, no equipment controls or status")
					ck(includes(app.screen,"Tank · range 1") and includes(app.screen,"HP"), "profile skill/stat labels English")
				"bag":
					ck(includes(app.screen,"Wearing: Tin Collar") and app.screen.tab_buttons.collar.text.is_empty() and app.screen.tab_buttons.collar.tooltip_text == "Collar" and app.screen.tab_buttons.collar.icon != null and app.screen.tab_buttons.collar.accessibility_name == "Collar", "actual inventory names and gear slot English")
					ck(name_label(app.screen) != null and name_label(app.screen).get_total_character_count() == USER_NAME.length(), "inventory raw user name")
				"team":
					ck(app.screen.primary_button.text == "Save team" and app.screen._bonus.accessibility_name == "Team synergy" and app.screen.detail_button.text == "Details", "team dynamic UI English")
					ck(name_label(app.screen.dog_buttons.vang) != null and name_label(app.screen.dog_buttons.vang).get_total_character_count() == USER_NAME.length(),"team raw user name")
					app.screen.detail_button.pressed.emit()
					await frames()
					ck(app.overlay != null and includes(app.overlay, "range"), "Team detail role and reach localized")
					app.close_popup()
	ck(app.state == before and GameData.data() == data_before, "locale/browsing does not change save or canonical data")
	ck(YardDisplay.hint({"text":"raw", "display":{"kind":"swap","names":[USER_NAME,"Milo"]}}) == "Try swapping Bản đồ and Milo", "loss hint names stay raw")

	root.size = Vector2i(320,568)
	app.go("map",{"stage":21})
	await frames()
	ck(app.screen.fight_button.text == "Fight stage 21", "native Map locale")
	app.screen.fight_button.pressed.emit()
	await frames()
	var battle: BattleScreen = app.battle
	ck(battle.stage_name == "Kiln Gate" and battle.squad[0].name == USER_NAME, "same stage data and raw name in English battle")
	battle.set_process(false)
	battle.start_button.pressed.emit()
	for click_index in 3:
		if battle.speed == 4: break
		battle.speed_button.pressed.emit()
	battle.skip_intro()
	for i: int in 2800:
		if battle.mode == BattleScreen.Mode.RESULT: break
		battle._process(0.25)
	ck(battle.mode == BattleScreen.Mode.RESULT and battle.sim.outcome == "won", "actual English battle victory")
	battle.result_panel.list_button.pressed.emit()
	await frames()
	ck(app.screen_name == "reward" and includes(app.screen,"Stage 21 cleared!") and includes(app.screen,"rice"), "actual dynamic reward English")
	if app.screen_name == "reward":
		app.screen.finish_reveal()
		await frames()
		ck(app.screen.primary_button.text == "Continue" and app.screen.map_button == null, "terrain-stage reward retains Map preview English")
		audit(Vector2i(320,568),"reward")
	var earned: Dictionary = app.state.duplicate(true)
	app.go("settings")
	await frames()
	app.screen.language_buttons.vi.pressed.emit()
	await frames()
	app.go("home")
	await frames()
	ck(app.screen.primary_button.text == "Đi tiếp: Màn 22" and app.state == earned, "VI restored with exact earned state")
	app.go("settings")
	await frames()
	app.screen.language_buttons.en.pressed.emit()
	await frames()
	OdLocale.language = "vi"
	TranslationServer.set_locale("vi")
	OdLocale.load_preference()
	await mount(path)
	ck(OdLocale.language == "en" and app.state == earned and app.screen.primary_button.text == "Next: Stage 22", "reopen preference and exact save")

	var finale := profile.path_join("finale")
	write_profile(finale,60)
	await mount(finale)
	ck(app.screen_name == "reward" and includes(app.screen,"A streak of light falls beyond the horizon."), "unread epilogue actual English")
	app.free()
	DirAccess.remove_absolute(OdLocale.preference_path)
	OdLocale.preference_path = original_locale_path
	OdLocale.load_preference()
	print("PASS locale yard route: %d checks" % checks if failures == 0 else "FAIL locale yard route: %d/%d" % [failures,checks])
	quit(0 if failures == 0 else 1)
