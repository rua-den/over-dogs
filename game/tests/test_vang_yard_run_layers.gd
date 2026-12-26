extends SceneTree
## Integration: true player equipment and real Home/YardDog run transitions through DogView's draw plan.
## Headless checks native textures, exact draw regions and clock; not a physical screenshot.
const DogView = preload("res://ui/screens/dog_view.gd")
const SpriteDb = preload("res://ui/sprite_db.gd")
var app: Control
var checks := 0
var failures := 0
var save_dir := "user://test_vang_run_layers_%s" % Time.get_ticks_usec()
var samples: Array = [[0.0,0],[89.0,0],[90.0,1],[184.0,1],[185.0,2],[264.0,2],[265.0,3],[359.0,3],[360.0,0]]
var directions := ["down","left","right","up"]
var moves := [Vector2(0,50),Vector2(-50,0),Vector2(50,0),Vector2(0,-50)]

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",what)

func frames() -> void:
	await process_frame
	await process_frame

func paths(plan: Dictionary) -> Array[String]:
	var out: Array[String]=[]
	for tex: Texture2D in plan.get("layers", []):
		out.append(tex.resource_path)
	return out

func layer_path(art: String, item: String, run_pose: bool) -> String:
	return "res://assets/gear/%s/%s%s.png" % [art, "run/" if run_pose else "", item]

func open_home(id: String) -> Button:
	app.go("home")
	await frames()
	for dog: Button in app.screen.dogs:
		dog.wander=false
		dog.view.animate=false
	for dog: Button in app.screen.dogs:
		if dog.dog_id==id:
			return dog
	ck(false,"have real yard dog "+id)
	return null

func gear_click(id: String, slot: String, key: String) -> void:
	app.go("bag",{"dog":id,"slot":slot})
	await frames()
	ck(app.screen.item_buttons.has(key),"real bag button "+key)
	if app.screen.item_buttons.has(key):
		var b: Button=app.screen.item_buttons[key]
		ck(not b.disabled and b.is_visible_in_tree(),"button usable "+key)
		b.pressed.emit()
		app.screen.selected_action.pressed.emit()
		await frames()

func exercise(dog: Button, item: String) -> void:
	var v: Control=dog.view
	v.frame_offset=0
	v.running=false
	ck(v.layer_count()==1 and paths(v._draw_plan())==[layer_path("vang-battle",item,false)],item+" initially Idle")
	for row: int in 4:
		dog.run_toward(dog.position+moves[row])
		ck(v.running and v.facing==directions[row],item+" real YardDog.run_toward "+directions[row])
		for pair: Array in samples:
			v._ms=float(pair[0])
			var plan: Dictionary=v._draw_plan()
			var frame: int=pair[1]
			ck(plan.body.resource_path=="res://assets/sprites/vang-battle_run.png",item+" correct live body")
			ck(plan.region==Rect2(frame*128,row*128,128,128),item+" follows actual body clock/region "+directions[row]+str(pair[0]))
			var scale_by: float=v.size.x/128.0
			var target:=Rect2(Vector2(v.size.x/2.0,v.size.y*0.96)-Vector2(64,119)*scale_by,Vector2(128,128)*scale_by)
			ck(plan.target.is_equal_approx(target),item+" same shared draw pivot")
			ck(paths(plan)==[layer_path("vang-battle",item,true)],item+" correct Run-only item layer")
			ck(v.layer_count()==1,item+" preserved Idle coverage API")
		v.frame_offset=1
		v._ms=0.0
		ck(v._draw_plan().region==Rect2(128,row*128,128,128),item+" actual frame offset")
		v.frame_offset=0
		dog._stand()
		ck(not v.running and v._draw_plan().body.resource_path=="res://assets/sprites/vang-battle_idle.png" and paths(v._draw_plan())==[layer_path("vang-battle",item,false)],item+" return to correct Idle")
		await frames()

func absent_during_run(dog: Button, item: String, art: String) -> void:
	var v: Control=dog.view
	var expected: Array=[layer_path(art,item,false)] if item!="" else []
	ck(paths(v._draw_plan())==expected,art+" Idle "+item)
	dog.run_toward(dog.position+Vector2(60,0))
	ck(v.running and paths(v._draw_plan()).is_empty(),art+" missing Run art stays bare "+item)
	dog._stand()
	ck(paths(v._draw_plan())==expected,art+" missing Run art returns to own Idle")

func run() -> void:
	root.size=Vector2i(360,640)
	var manifest: Dictionary=(load("res://assets/gear/vang-battle/run/manifest.json") as JSON).data
	var source: Dictionary=(load("res://assets/sprites/vang-battle_run.json") as JSON).data
	var clip: Dictionary=SpriteDb.get_art("vang-battle").run
	ck(DogView.matches_run_manifest(manifest,source,clip),"positive manifest compatibility")
	var bad: Dictionary=manifest.duplicate(true)
	bad.bodySHA256="wrong"
	ck(not DogView.matches_run_manifest(bad,source,clip),"reject wrong body hash")
	var other: Dictionary=source.duplicate(true)
	other.asset.sha256="wrong"
	ck(not DogView.matches_run_manifest(bad,other,clip),"reject both matching new unapproved hashes")
	bad=manifest.duplicate(true); bad.frames[0].index=1
	ck(not DogView.matches_run_manifest(bad,source,clip),"reject frame definition drift")
	bad=manifest.duplicate(true);bad.pivot=[64,118]
	ck(not DogView.matches_run_manifest(bad,source,clip),"reject pivot drift")
	bad=manifest.duplicate(true);bad.directions.reverse()
	ck(not DogView.matches_run_manifest(bad,source,clip),"reject row order drift")
	var newer: Dictionary=clip.duplicate(true);newer.ms.resize(12)
	ck(not DogView.matches_run_manifest(manifest,source,newer),"reject future 12-frame clip")
	newer=clip.duplicate(true);newer.ms[0]=100
	ck(not DogView.matches_run_manifest(manifest,source,newer),"reject altered Run clock")
	ck(not DogView.matches_run_manifest(manifest,source,SpriteDb.get_art("milo").run),"reject mismatched Milo")

	app=load("res://ui/main.tscn").instantiate()
	app.save_directory=save_dir
	root.add_child(app)
	await frames()
	var p: Player=app.player
	p.state.name="Run wardrobe";p.state.dogs["vang"]=Player._new_dog(1);p.state.dogs["milo"]=Player._new_dog(1)
	for item: String in manifest.items:
		p.state.bag[item+":1"]=1
	p.state.bag["rain-coat:1"]=1
	p.state.bag["leather-vest:1"]=1
	ck(app.save_now()==OK,"seed isolated ownership and item fixture")
	for item: String in manifest.items:
		var slot: String=manifest.items[item].slot
		await gear_click("vang",slot,item+":1")
		ck(p.state.dogs.vang.gear.get(slot,{}).get("item")==item,item+" equipped from official UI")
		var dog:=await open_home("vang")
		await exercise(dog,item)
		await gear_click("vang",slot,item+":1:worn")
		ck(not p.state.dogs.vang.gear.has(slot),item+" removed from official UI")
	for item: String in ["rain-coat","leather-vest"]:
		await gear_click("vang","vest",item+":1")
		var dog:=await open_home("vang")
		absent_during_run(dog,item,"vang-battle")
		await gear_click("vang","vest",item+":1:worn")
	var dog:=await open_home("vang")
	absent_during_run(dog,"","vang-battle")
	await gear_click("milo","collar","red-collar:1")
	var milo:=await open_home("milo")
	ck(paths(milo.view._draw_plan())==[layer_path("milo","red-collar",false)],"Milo unchanged red-collar Idle")
	milo.run_toward(milo.position+Vector2(60,0))
	ck(milo.view.running and paths(milo.view._draw_plan())==[layer_path("milo","red-collar",true)],"explicit admitted v002 red-collar Run")
	milo._stand()
	ck(paths(milo.view._draw_plan())==[layer_path("milo","red-collar",false)],"Milo returns to its own Idle")
	await gear_click("milo","collar","red-collar:1:worn")
	await gear_click("milo","collar","reed-collar:1")
	milo=await open_home("milo")
	absent_during_run(milo,"reed-collar","milo")
	await gear_click("milo","collar","reed-collar:1:worn")

	# All four slots render in the established order, not multiple clocks.
	var kit:=["field-vest","soft-paws","cloth-band","red-collar"]
	var want: Array[String]=[]
	for item: String in kit:
		ck(p.equip("vang",manifest.items[item].slot,item,1).ok,"actual player equip combined kit")
		want.append(layer_path("vang-battle",item,true))
	dog=await open_home("vang")
	dog.run_toward(dog.position+Vector2(50,0))
	ck(paths(dog.view._draw_plan())==want,"canonical vest-paws-band-collar painter order")
	var saved: Dictionary=p.state.dogs.vang.gear.duplicate(true)
	ck(p.equip("vang","vest","rain-coat",1).ok,"switch to unfitted Run coat in player")
	dog.view.setup("vang-battle",p.state.dogs.vang.gear)
	ck(paths(dog.view._draw_plan())==want.slice(1),"re-setup clears stale vest immediately even during Run")
	for slot: String in saved:
		ck(p.equip("vang",slot,"").ok,"remove each worn item")
	dog.view.setup("vang-battle",p.state.dogs.vang.gear)
	ck(paths(dog.view._draw_plan()).is_empty(),"removal while running clears all ghost layers")
	dog._stand()
	ck(paths(dog.view._draw_plan()).is_empty(),"no ghost layers after return to Idle")

	await create_timer(1.2).timeout
	app.free();app=null
	await frames()
	print("%s Vang Yard Run integration: %d checks, %d failures (headless actual bag+YardDog+draw plan)" % ["PASS" if failures==0 else "FAIL",checks,failures])
	quit(0 if failures==0 else 1)
