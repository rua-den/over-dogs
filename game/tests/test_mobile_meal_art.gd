extends SceneTree
## Runtime content, selection, pointer targets, and locale. Run this on the compiled
## Web pack as well if available. A headless pass does not prove Android visuals.
const App := preload("res://ui/main.tscn")
const ThemeKit := preload("res://ui/ui_theme.gd")
var app: Control
var total := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func ck(value: bool, label: String) -> void:
	total += 1
	if not value:
		failed += 1
		printerr("FAIL ", label)

func settle() -> void:
	for n: int in 6:
		await process_frame

func tap(b: Button) -> void:
	var at := b.get_global_rect().get_center()
	for down: bool in [true,false]:
		var evt := InputEventMouseButton.new()
		evt.position = at
		evt.global_position = at
		evt.button_index = MOUSE_BUTTON_LEFT
		evt.pressed = down
		root.push_input(evt, true)
		await process_frame
	await settle()

func run() -> void:
	var folder := "user://mobile_meal_art_" + str(OS.get_process_id())
	var s := SaveStore.default_state()
	var player := Player.new(s.player, func() -> String: return "2026-12-25")
	for n: int in range(1,11):
		player.claim_stage(n)
	for story: String in player.unseen_stories():
		player.see("story:"+story)
	player.state.sound = false
	player.state.imported = true
	SaveStore.new(folder).save_state(s)
	OdLocale.preference_path = folder+".cfg"
	app = App.instantiate()
	app.save_directory = folder
	app.today = func() -> String: return "2026-12-25"
	root.add_child(app)
	for f: Font in [ThemeKit.REGULAR,ThemeKit.BOLD]:
		for c: String in "✓○●▲▼★☆◎→":
			ck(not f.fallbacks.is_empty() and f.fallbacks[0].has_char(c.unicode_at(0)), "bundled glyph "+c)
	for lang: String in ["vi","en"]:
		OdLocale.change(lang)
		for dims: Vector2i in [Vector2i(320,568),Vector2i(360,640),Vector2i(412,915)]:
			root.size = dims
			app.go("home")
			await settle()
			var nav: Button = app.screen.map_button
			var scale_by := root.get_screen_transform().get_scale().abs()
			var dock := nav.get_parent() as HBoxContainer
			var available := dock.size.x - 3 * dock.get_theme_constant("separation")
			ck(dock.get_child_count() == 4 and absf(nav.size.x - available / 4.0) <= 1 and nav.size.y >= 52, "four destinations evenly share the available dock")
			for destination: Button in [app.screen.dogs_button, app.screen.bag_button, app.screen.team_button, nav]:
				ck(absf(destination.size.x - nav.size.x) <= 1 and dock.get_global_rect().encloses(destination.get_global_rect()), "each destination fits its equal share")
			ck(minf(nav.size.x*scale_by.x,nav.size.y*scale_by.y)>=44, "yard map tap >=44 physical px")
			ck(nav.icon.get_width()>=64 and nav.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR,"sharp hi-DPI nav")
			for id: String in Player.MEALS:
				await tap(app.screen.bowl_button)
				var b: Button = app.overlay.find_child("Meal_"+id,true,false)
				ck(b!=null and b.icon!=null and b.icon.resource_path.ends_with("/meal_"+id+".svg"),"meal and effect artwork "+id)
				ck(b.icon.get_width()>=92 and b.get_theme_constant("icon_max_width")==46,"high density food art")
				ck(b.text.contains(OdLocale.text(Player.MEALS[id].text)) and b.accessibility_name.contains(OdLocale.text(Player.MEALS[id].name)), "localized effect and name "+id)
				var pixel_size := b.size * scale_by
				ck(pixel_size.y>=44 and pixel_size.x>=44, "physical choice size")
				var mapped := Rect2(b.global_position*scale_by,pixel_size)
				ck(mapped.position.x>=0 and mapped.end.x<=dims.x+1 and mapped.end.y<=dims.y+1,"choice fits screen")
				# Second line must fit to the right of the art within one line at 320x568.
				var font := b.get_theme_font("font")
				var font_size := b.get_theme_font_size("font_size")
				var room := b.size.x-46-b.get_theme_constant("h_separation")-b.get_theme_stylebox("normal").get_minimum_size().x
				ck(font.get_string_size(OdLocale.text(Player.MEALS[id].text),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x<=room, "readable effect line "+id)
				await tap(b)
				ck(app.overlay==null and app.player.state.meal.id==id and app.player.state.meal.left==Player.MEAL_FIGHTS,"chooses correct buff "+id)
			app.go("bag",{"dog":"vang","slot":"collar"})
			await settle()
			var tab: Button = app.screen.tab_buttons.collar
			var alt: Button = app.screen.tab_buttons.vest
			ck(not tab.has_theme_color_override("icon_normal_color") and not alt.has_theme_color_override("icon_normal_color") and tab.icon == ThemeKit.icon("collar") and alt.icon == ThemeKit.icon("vest"), "selected and unselected tab preserve distinct illustrated art")
			var back: Button = app.screen.back_button
			ck(back.text=="" and back.icon==ThemeKit.BACK_ICON and back.icon.get_width()>=64 and back.accessibility_name==OdLocale.text("Lùi"), "real Back graphic")
			await tap(back)
			ck(app.screen_name=="dog" and app.screen.dog_id=="vang","real Back pointer callback")
	app.free()
	print("PASS " if failed == 0 else "FAIL ", "mobile meal art/navigation: ",total-failed,"/",total)
	quit(1 if failed else 0)
