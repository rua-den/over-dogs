extends SceneTree
## Bắp's real Bag -> equipped Home dog -> Run/stand/reopen path. No generated art
## and no test edits to a real save. Linux headless tests the draw plan, not pixels on a device.
const View := preload("res://ui/screens/dog_view.gd")
const Db := preload("res://ui/sprite_db.gd")
const ART := "golden-retriever"
const DIR := "res://assets/gear/golden-retriever/"
const BODY := "res://assets/sprites/golden-retriever_run.webp"
const MOVES := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
const HEADINGS := ["down","left","right","up"]
var app: Control
var checks := 0
var failures := 0
var save_dir := "user://golden_yard_run_%s" % Time.get_ticks_usec()

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func settle() -> void:
	await process_frame
	await process_frame

func launch() -> void:
	app=load("res://ui/main.tscn").instantiate()
	app.save_directory=save_dir
	root.add_child(app)
	await settle()

func home() -> Button:
	app.go("home")
	await settle()
	for dog: Button in app.screen.dogs:
		if dog.dog_id=="bap":
			dog.wander=false
			dog.view.animate=false
			return dog
	return null

func bag(slot: String, key: String) -> void:
	app.go("bag", {"dog":"bap","slot":slot})
	await settle()
	if not app.screen.item_buttons.has(key):
		ck(false, "bag item " + key)
		return
	var button: Button=app.screen.item_buttons[key]
	ck(button.is_visible_in_tree() and not button.disabled, "usable bag item " + key)
	button.pressed.emit()
	app.screen.selected_action.pressed.emit()
	await settle()

func layers(plan: Dictionary) -> Array:
	return plan.layers.map(func(t: Texture2D) -> String: return t.resource_path)

func run() -> void:
	root.size=Vector2i(360,640)
	var manifest: Dictionary=(load(DIR+"run/manifest.json") as JSON).data
	var clip: Dictionary=Db.get_art(ART).run
	var source: Dictionary=View._run_source(ART)
	ck(View.matches_run_manifest(manifest,source,clip),"exact native Golden registration")
	for key: String in ["bodySHA256","bodyFile","scope","art"]:
		var wrong:=manifest.duplicate(true)
		wrong[key]="mismatch"
		ck(not View.matches_run_manifest(wrong,source,clip),"reject bad "+key)
	var mismatched:=source.duplicate(true)
	mismatched.asset.sha256="wrong"
	ck(not View.matches_run_manifest(manifest,mismatched,clip),"reject wrong source hash")
	mismatched=source.duplicate(true)
	mismatched.frames[15].rect=[0,0,128,128]
	ck(not View.matches_run_manifest(manifest,mismatched,clip),"reject shifted frame registration")
	var wrong:=manifest.duplicate(true)
	wrong.pivot=manifest.legacyReviewPivot
	ck(not View.matches_run_manifest(wrong,source,clip),"reject review pivot")
	wrong=manifest.duplicate(true)
	wrong.frames[1].ms=77
	ck(not View.matches_run_manifest(wrong,source,clip),"reject archival timing")
	ck(not View.matches_run_manifest(manifest,source,Db.get_art("vang-battle").run),"reject other dog's body")
	await launch()
	var p: Player=app.player
	p.state.name="Bắp Run test"
	p.state.dogs["bap"]=Player._new_dog(1)
	for id: String in manifest.items:
		p.state.bag[id+":1"]=1
	ck(app.save_now()==OK,"seed isolated save")
	for id: String in manifest.items:
		var slot: String=manifest.items[id].slot
		await bag(slot,id+":1")
		var dog:=await home()
		if dog==null:
			ck(false,"owned Bắp in yard"); break
		ck(p.state.dogs.bap.gear[slot].item==id and dog.view.art==ART,"correct item/owner")
		for row: int in 4:
			dog.run_toward(dog.position+MOVES[row]*24.0)
			ck(dog.view.running and dog.view.facing==HEADINGS[row],"real yard heading "+id)
			for phase: int in 2:
				dog.view.frame_offset=phase
				for ms: float in [0.0,94.99,95.0,189.99,190.0,284.99,285.0,379.99,380.0]:
					dog.view._ms=ms
					var plan: Dictionary=dog.view._draw_plan()
					var col: int=(floori(ms/95.0)+phase)%4
					var scale_by: float=dog.view.size.x/128.0
					var target:=Rect2(Vector2(dog.view.size.x/2.0,dog.view.size.y*0.96)-Vector2(64,114)*scale_by, Vector2(128,128)*scale_by)
					ck(plan.body.resource_path==BODY and plan.region==Rect2(col*128,row*128,128,128) and plan.target.is_equal_approx(target), "native body target/clock "+id)
					ck(layers(plan)==[DIR+"run/"+id+".png"], "native registered overlay "+id)
			dog._stand()
			ck(layers(dog.view._draw_plan())==[DIR+id+".png"],"return to correct idle "+id)
		await bag(slot,id+":1:worn")
		ck(not p.state.dogs.bap.gear.has(slot),"removed "+id)
	var order: Array=[]
	for id: String in ["field-vest","soft-paws","cloth-band","red-collar"]:
		ck(p.equip("bap",manifest.items[id].slot,id,1).ok,"equip kit "+id)
		order.append(DIR+"run/"+id+".png")
	ck(app.save_now()==OK,"save equipped four-slot Bắp")
	app.free()
	await settle()
	await launch()
	var loaded:=await home()
	if loaded==null:
		ck(false,"reload Bắp"); finish(); return
	loaded.run_toward(loaded.position+Vector2.RIGHT*10)
	ck(layers(loaded.view._draw_plan())==order,"four slots retain paint order after relaunch")
	# Unsupported coats or wrong slot cannot borrow other items' run art.
	for id: String in ["rain-coat","leather-vest","red-collar"]:
		loaded.view.setup(ART,{"vest":{"item":id,"tier":1}})
		ck(layers(loaded.view._draw_plan()).is_empty(),"reject unregistered/wrong-slot "+id)
	loaded.view.setup(ART,{})
	ck(layers(loaded.view._draw_plan()).is_empty(),"remove every item during run")
	loaded._stand()
	ck(layers(loaded.view._draw_plan()).is_empty(),"no ghost after stop")
	finish()

func finish() -> void:
	app.free()
	print("%s Golden Yard Run: %d checks, %d failures (actual Bag/YardDog/draw plan/reload)" % ["PASS" if failures==0 else "FAIL",checks,failures])
	quit(0 if failures==0 else 1)
