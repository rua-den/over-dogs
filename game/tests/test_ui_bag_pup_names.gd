extends SceneTree
## Player-facing Bag portrait buttons require an actual pup name, not an empty icon.
const MAIN := preload("res://ui/main.tscn")
var checks := 0
var bad := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		bad+=1
		printerr("FAIL ",label)

func key(code: Key) -> void:
	var press:=InputEventKey.new()
	press.keycode=code;press.pressed=true
	root.push_input(press,true)
	press=press.duplicate();press.pressed=false
	root.push_input(press,true)
	for i:int in 3:await process_frame

## Optional native screenshot; never try to capture pixels with the headless driver.
func capture(filename: String) -> void:
	var folder := OS.get_environment("OD_BAG_CAPTURE")
	if folder == "":
		return
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	ck(pic != null and not pic.is_empty() and pic.save_png(folder.path_join(filename+".png"))==OK, "captured "+filename)

func run() -> void:
	root.size=Vector2i(390,844)
	var app:Control=MAIN.instantiate()
	app.save_directory="user://bag_names_%d" % OS.get_process_id()
	app.today=func()->String:return "2026-12-25"
	root.add_child(app)
	app.player.set_dog_name("Bơ Đậu Phộng")
	app.player.state.sound=false
	for n:int in range(1,9):app.player.claim_stage(n)
	for dog:Dictionary in GameData.dogs():
		if not app.player.state.dogs.has(dog.id):
			app.player.state.dogs[dog.id]={"level":1,"star":1,"gear":{}}
	for lang:String in ["vi","en"]:
		OdLocale.language=lang;TranslationServer.set_locale(lang)
		app.go("home");app.screen.bag_button.pressed.emit()
		ck(app.screen_name=="bag" and app.screen.dog_buttons.size()==12,"real Home -> Bag owned 12-pup fixture")
		# No direct grabs or simulated button signals here: Tab and Enter traverse actual GUI.
		for i:int in 3:await process_frame
		await key(KEY_TAB)
		ck(root.gui_get_focus_owner()==app.screen.dog_buttons.vang,"Tab can identify/focus first pup")
		await key(KEY_TAB)
		ck(root.gui_get_focus_owner()==app.screen.dog_buttons.muc,"Tab reaches second named pup")
		await capture(lang+"-tab-tab")
		var before:Dictionary=app.player.state.duplicate(true)
		await key(KEY_ENTER)
		ck(app.screen.dog_id=="muc","Enter selects focused Mực instead of firing global Quick equip")
		ck(app.player.state==before,"keyboard selection never auto-equips other gear")
		await capture(lang+"-enter")
		ck(root.gui_get_focus_owner()==app.screen.dog_buttons.muc,"focus remains on chosen pup after rebuild")
		await key(KEY_TAB)
		ck(root.gui_get_focus_owner()==app.screen.dog_buttons.milo,"next Tab advances to Milo")
		for id:String in app.screen.dog_buttons.keys():
			var b:Button=app.screen.dog_buttons[id]
			var expected:String=app.player.dog_name(id)
			ck(b.accessibility_name==expected and b.tooltip_text==expected,"%s %s name='%s' tooltip='%s' expected '%s'" % [lang,id,b.accessibility_name,b.tooltip_text,expected])
			b.pressed.emit()
			ck(app.screen.dog_id==id and app.screen.find_child("WornDogPreview",true,false).art==GameData.dog(id).art,"%s %s actual native selected pup" % [lang,id])
	for node: Node in app.find_children("*","AudioStreamPlayer",true,false):
		node.stop()
		node.stream=null
	await create_timer(0.15,true,false,true).timeout
	app.free()
	await process_frame
	print("%s Bag pup names %d/%d; %d errors; not device screen-reader certification" % ["PASS" if bad==0 else "FAIL",checks-bad,checks,bad])
	quit(int(bad!=0))
