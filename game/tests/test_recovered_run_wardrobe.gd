extends SceneTree
## Byte-exact legacy Run recovery through real Bag/YardDog/Player entry points.
## No fixtures touch a real save. Draw plan/clock here; framebuffer is separate.
const View := preload("res://ui/screens/dog_view.gd")
const Db := preload("res://ui/sprite_db.gd")
const BREEDS := {"muc": ["border-collie", 115], "lap": ["dachshund", 113], "bao": ["pug", 113]}
const MOVES := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
const FACING := ["down","left","right","up"]
const KIT := ["field-vest","soft-paws","cloth-band","red-collar"]
var app: Control
var checks := 0
var failures := 0
var cells := 0
var clock_samples := 0
var save_dir := "user://recovered_run_wardrobe_%s" % Time.get_ticks_usec()

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func settle() -> void:
	await process_frame
	await process_frame

func launch() -> void:
	app=load("res://ui/main.tscn").instantiate()
	app.save_directory=save_dir
	root.add_child(app)
	await settle()

func home(owner: String) -> Button:
	app.go("home")
	await settle()
	for dog: Button in app.screen.dogs:
		if dog.dog_id==owner:
			dog.wander=false
			dog.view.animate=false
			return dog
	ck(false,"missing owned dog in Yard "+owner)
	return null

func bag(owner: String, slot: String, key: String) -> void:
	app.go("bag", {"dog":owner,"slot":slot})
	await settle()
	if not app.screen.item_buttons.has(key):
		ck(false,"missing bag key "+owner+" "+key)
		return
	var button: Button=app.screen.item_buttons[key]
	ck(button.is_visible_in_tree() and not button.disabled,"usable bag "+owner+" "+key)
	button.pressed.emit()
	app.screen.selected_action.pressed.emit()
	await settle()

func paths(plan: Dictionary) -> Array:
	return plan.layers.map(func(t: Texture2D) -> String: return t.resource_path)

func catalog_audit(art: String, dir: String, m: Dictionary, pivot: Vector2) -> void:
	var clip: Dictionary = Db.get_art(art).run
	var source: Dictionary = View._run_source(art)
	ck(View.matches_run_manifest(m,source,clip),"exact native registration "+art)
	ck(m.items.size()==10 and clip.texture.resource_path==m.bodyFile and FileAccess.get_sha256(m.bodyFile)==m.bodySHA256,"exact body and ten items "+art)
	ck(clip.ms==[95,95,95,95] and clip.pivot==pivot and clip.rows==FACING,"native clock/pivot "+art)
	var archive_path := ProjectSettings.globalize_path("res://").path_join("../"+String(m.sourceManifest)).simplify_path()
	ck(FileAccess.get_sha256(archive_path)==m.sourceManifestSHA256,"exact original manifest "+art)
	var archive: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(archive_path))
	ck(archive.reference.sha256==m.bodySHA256 and archive.pivot==null and Array(archive.frameMs).map(func(v: Variant) -> int: return int(v))==( [100,100,100,100] if art=="border-collie" else [95,95,105,105]),"archive distinct from actual native clock "+art)
	for id: String in m.items:
		var info: Dictionary=m.items[id]
		var file: String=dir+"run/"+info.file
		var original:=archive_path.get_base_dir().path_join(info.file)
		ck(FileAccess.get_sha256(file)==info.sha256 and FileAccess.get_sha256(original)==info.sha256 and archive.items[id]==info,"byte-exact original item "+art+" "+id)
		var tex:=load(file) as Texture2D
		ck(tex!=null and tex.get_size()==Vector2(512,512),"native imported layer "+id)
		if tex==null:
			continue
		for i: int in 16:
			var frame: Dictionary=m.frames[i]
			var r:=Rect2i(i%4*128,i/4*128,128,128)
			ck(Rect2i(frame.rect[0],frame.rect[1],frame.rect[2],frame.rect[3])==r and frame.ms==95 and Vector2(frame.pivot[0],frame.pivot[1])==pivot,"actual registered region "+art+" "+id)
			ck(tex.get_image().get_region(r).get_used_rect().has_area(),"nonempty native cell "+art+" "+id)
			cells+=1
	for key: String in ["art","bodySHA256","bodyFile","scope","sourceManifest","sourceManifestSHA256"]:
		var bad:=m.duplicate(true)
		bad[key]="wrong"
		ck(not View.matches_run_manifest(bad,source,clip),"reject bad "+key+" "+art)
	var bad:=m.duplicate(true)
	bad.frames[15].rect=[0,0,128,128]
	ck(not View.matches_run_manifest(bad,source,clip),"reject wrong rectangle "+art)
	bad=m.duplicate(true)
	bad.frames[4].ms=100
	ck(not View.matches_run_manifest(bad,source,clip),"reject archive clock "+art)
	bad=m.duplicate(true)
	bad.pivot=[64,119]
	ck(not View.matches_run_manifest(bad,source,clip),"reject wrong pivot "+art)
	bad=m.duplicate(true)
	bad.directions=["up","left","right","down"]
	ck(not View.matches_run_manifest(bad,source,clip),"reject wrong row order "+art)
	for other: String in ["milo","golden-retriever","vang-battle","border-collie","dachshund","pug"]:
		if other!=art:
			ck(not View.matches_run_manifest(m,source,Db.get_art(other).run),"reject cross-breed "+other+" for "+art)

func motion(dog: Button, dir: String, body: String, pivot: Vector2, item: String) -> void:
	for row: int in 4:
		dog.run_toward(dog.position+MOVES[row]*24.0)
		ck(dog.view.running and dog.view.facing==FACING[row],"actual yard heading "+item)
		for phase: int in 2:
			dog.view.frame_offset=phase
			for ms: float in [0.0,94.99,95.0,189.99,190.0,284.99,285.0,379.99,380.0]:
				dog.view._ms=ms
				var plan: Dictionary=dog.view._draw_plan()
				var col: int=(floori(ms/95.0)+phase)%4
				var scale_by: float=dog.view.size.x/128.0
				if row==0:
					scale_by*=Db.get_art(dog.view.art).down_scale
				var target:=Rect2(Vector2(dog.view.size.x/2.0,dog.view.size.y*0.96)-pivot*scale_by,Vector2(128,128)*scale_by)
				ck(plan.body.resource_path==body and plan.region==Rect2(col*128,row*128,128,128) and plan.target.is_equal_approx(target),"exact native body clock/anchor "+item)
				var expected: Array=[] if item.is_empty() else [dir+"run/"+item+".png"]
				ck(paths(plan)==expected,"synchronized exact wear or bare "+item)
				clock_samples+=1
		dog._stand()
		ck(paths(dog.view._draw_plan())==([] if item.is_empty() else [dir+item+".png"]),"correct idle after stop "+item)

func run() -> void:
	root.size=Vector2i(360,640)
	await launch()
	var p: Player=app.player
	p.state.name="Recovered Run test"
	for owner: String in BREEDS:
		p.state.dogs[owner]=Player._new_dog(1)
	for id: String in View.LEGACY_RUN_ITEMS:
		p.state.bag[id+":1"]=3
	ck(app.save_now()==OK,"isolated save")
	for owner: String in BREEDS:
		var art: String=BREEDS[owner][0]
		var pivot:=Vector2(64,BREEDS[owner][1])
		var dir: String="res://assets/gear/"+art+"/"
		var m: Dictionary=(load(dir+"run/manifest.json") as JSON).data
		catalog_audit(art,dir,m,pivot)
		for id: String in m.items:
			var slot: String=m.items[id].slot
			await bag(owner,slot,id+":1")
			var dog:=await home(owner)
			if dog==null:
				finish()
				return
			ck(p.state.dogs[owner].gear[slot].item==id and dog.view.art==art,"real owner and exact art "+owner+" "+id)
			motion(dog,dir,m.bodyFile,pivot,id)
			await bag(owner,slot,id+":1:worn")
			ck(not p.state.dogs[owner].gear.has(slot),"unequip "+owner+" "+id)
		var bare:=await home(owner)
		if bare==null:
			finish()
			return
		motion(bare,dir,m.bodyFile,pivot,"")
		for id: String in KIT:
			ck(p.equip(owner,m.items[id].slot,id,1).ok,"four-slot kit "+owner+" "+id)
	ck(app.save_now()==OK,"three outfitted owners saved")
	app.free()
	await settle()
	await launch()
	for owner: String in BREEDS:
		var dog:=await home(owner)
		if dog==null:
			finish()
			return
		var art: String=BREEDS[owner][0]
		var dir: String="res://assets/gear/"+art+"/"
		dog.run_toward(dog.position+Vector2.RIGHT*10)
		var order: Array=[]
		for id: String in KIT:
			order.append(dir+"run/"+id+".png")
		ck(paths(dog.view._draw_plan())==order,"four-slot paint order after real reload "+owner)
		for id: String in ["red-collar","rain-coat","leather-vest"]:
			dog.view.setup(art,{"vest":{"item":id,"tier":1}})
			ck(paths(dog.view._draw_plan()).is_empty(),"reject foreign slot/unregistered "+owner+" "+id)
		dog.view.setup(art,{})
		ck(paths(dog.view._draw_plan()).is_empty(),"no ghost after removal "+owner)
		dog._stand()
		ck(paths(dog.view._draw_plan()).is_empty(),"no ghost after stand "+owner)
	ck(cells==480 and clock_samples==2376,"complete all 30 layers and 3 bare motions")
	finish()

func finish() -> void:
	app.free()
	print("%s recovered Run wardrobe: %d checks; %d nonempty registered cells; %d clock samples; %d failures" % ["PASS" if failures==0 else "FAIL", checks,cells,clock_samples,failures])
	quit(0 if failures==0 else 1)
