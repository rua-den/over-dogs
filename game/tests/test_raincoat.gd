extends SceneTree
## Pixel art has its own reproducible evidence. This verifies the real native menu and saves, not pixels.
const DogView = preload("res://ui/screens/dog_view.gd")
var app: Control
var checked := 0
var failed := 0
var dir := "user://test_worn_item_%s" % Time.get_ticks_usec()

func item_id() -> String: return "rain-coat"
func item_set() -> String: return "chay"

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		printerr("FAIL " + label)
		failed += 1

func frames() -> void:
	await process_frame
	await process_frame

func open_game() -> void:
	if app != null:
		app.free()
	app = load("res://ui/main.tscn").instantiate()
	app.save_directory = dir
	root.add_child(app)
	await frames()

func go_bag(id: String) -> void:
	app.go("bag", {"dog": id, "slot":"vest"})
	await frames()

func click_item(key: String) -> void:
	ck(app.screen.item_buttons.has(key), "bag button " + key)
	if app.screen.item_buttons.has(key):
		var b: Button = app.screen.item_buttons[key]
		ck(not b.disabled and b.is_visible_in_tree(), "button enabled and visible in tree " + key)
		b.pressed.emit()
		app.screen.selected_action.pressed.emit()
		await frames()

func actual_icon() -> bool:
	for n: Node in app.screen.find_children("*", "TextureRect", true, false):
		var tex := (n as TextureRect).texture
		if tex and tex.resource_path == "res://assets/gear/icon/%s.webp" % item_id():
			return true
	return false

func profile_has_wear(art: String) -> bool:
	for n: Node in app.screen.find_children("*","Control",true,false):
		if n.get_script() == DogView and n.art == art and n.layer_count()==1:
			if n.gear.get("vest",{}).get("item","") == item_id():
				return true
	return false

func run() -> void:
	await open_game()
	# Scoped replay fixture: both ownable shapes, one item, real user actions and save code thereafter.
	var p: Player = app.player
	p.state.name="Rain fit"
	p.state.dogs["vang"]=Player._new_dog(1)
	p.state.dogs["milo"]=Player._new_dog(1)
	p.state.bag[item_id()+":1"]=1
	ck(app.save_now()==OK,"seed isolated fixture")
	ck(GameData.item(item_id()).slot=="vest" and GameData.item(item_id()).set==item_set(),"stable slot/set")
	for id: String in ["vang","milo"]:
		var art: String = GameData.dog(id).art
		var sheet: Texture2D = load("res://assets/gear/%s/%s.png" % [art,item_id()])
		var body: Texture2D = load("res://assets/sprites/%s_idle.png" % art)
		ck(sheet != null and sheet.get_size()==body.get_size(),id+" aligned native atlas dimensions")
		await go_bag(id)
		ck(actual_icon(),id+" actual inventory webp selected ahead of SVG")
		await click_item(item_id()+":1")
		ck(app.player.state.dogs[id].gear.get("vest",{}).get("item")==item_id(),id+" equipped")
		ck(not app.player.state.bag.has(item_id()+":1"),id+" inventory decremented")
		app.go("dog", {"dog":id})
		await frames()
		ck(profile_has_wear(art),id+" profile fitted layer loaded")
		await open_game()
		ck(app.player.state.dogs[id].gear.get("vest",{}).get("item")==item_id(),id+" real save/reopen equipped")
		await go_bag(id)
		await click_item(item_id()+":1:worn")
		ck(not app.player.state.dogs[id].gear.has("vest"),id+" removed")
		ck(app.player.state.bag.get(item_id()+":1",0)==1,id+" returned once")
		await open_game()
		ck(not app.player.state.dogs[id].gear.has("vest") and app.player.state.bag.get(item_id()+":1",0)==1,id+" removal persisted")
	# Finish scene-owned timers before closing the test UI.
	await create_timer(1.2).timeout
	app.free()
	app=null
	await frames()
	print("%s %s: %d checks, %d failures (native menu signals/resources, headless)" % ["PASS" if failed==0 else "FAIL", item_id(), checked, failed])
	quit(0 if failed==0 else 1)
