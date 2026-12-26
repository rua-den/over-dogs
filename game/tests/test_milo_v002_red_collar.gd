extends SceneTree
## One fitted Run overlay, actual native Bag and YardDog. Not an organic unlock.
const View:=preload("res://ui/screens/dog_view.gd")
const Db:=preload("res://ui/sprite_db.gd")
const MAIN:=preload("res://ui/main.tscn")
const DIR:="res://assets/gear/milo/"
const BODY:="res://assets/sprites/milo_run.png"
const IDLE:="res://assets/sprites/milo_idle.png"
const LAYER:=DIR+"run/red-collar.png"
const FACING:=["down","left","right","up"]
const MOVES:=[Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]
const KIT:={"vest":"field-vest","paws":"soft-paws","band":"cloth-band","collar":"red-collar"}
const UNSUPPORTED:={"reed-collar":"collar","tin-collar":"collar","field-vest":"vest","leather-vest":"vest","rain-coat":"vest","runner-paws":"paws","leather-paws":"paws","soft-paws":"paws","cloth-band":"band","guard-band":"band","blue-band":"band"}
var checks:=0
var failures:=0
var samples:=0
var app:Control
var path:="user://milo-v002-red-collar-test-%s"%Time.get_ticks_usec()

func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
	return ok

func settle()->void:
	await process_frame
	await process_frame

func mount()->void:
	app=MAIN.instantiate()
	app.save_directory=path
	app.today=func():return "2026-12-26"
	app.playtest_enabled=false;app.bench_enabled=false
	root.add_child(app)
	await settle()

func home()->Button:
	app.go("home")
	await settle()
	for dog:Button in app.screen.dogs:
		dog.wander=false;dog.view.animate=false
		if dog.dog_id=="milo":return dog
	ck(false,"owned Milo in actual Yard")
	return null

func bag(slot:String,key:String)->bool:
	app.go("bag",{"dog":"milo","slot":slot})
	await settle()
	if not ck(app.screen.item_buttons.has(key),"actual item Button "+key):return false
	var button:Button=app.screen.item_buttons[key]
	if not ck(not button.disabled and button.is_visible_in_tree(),"usable Bag Button "+key):return false
	button.pressed.emit()
	app.screen.selected_action.pressed.emit()
	await settle()
	return true

func layer_paths(plan:Dictionary)->Array:
	return plan.layers.map(func(t:Texture2D):return t.resource_path)

func metadata()->void:
	var m:Dictionary=(load(DIR+"run/manifest.json") as JSON).data
	var source:Dictionary=View._run_source("milo")
	var art:Dictionary=Db.get_art("milo")
	var clip:Dictionary=art.run
	ck(View.matches_run_manifest(m,source,clip),"exact Milo v002 source registration")
	ck(clip.texture.resource_path==BODY and FileAccess.get_sha256(BODY)==View.MILO_V002_BODY_SHA,"byte-exact actual v002 body")
	ck(FileAccess.get_sha256(LAYER)==View.MILO_V002_LAYER_SHA and FileAccess.get_sha256("res://assets/sprites/roster-manifest.json")=="ea8b991aabf952a81b48f4f5ca2bdff7b735edeff4c35c27efe80d74b7c1b94a","byte-exact source layer and unchanged roster")
	ck(clip.cell==256 and clip.texture.get_size()==Vector2(1024,1024) and clip.pivot==Vector2(128,238) and View._milo_equal(clip.ms,[100,100,100,100]) and art.down_scale==0.82,"native 4×4 gait, shared pivot and scale")
	var layer:=load(LAYER) as Texture2D
	if ck(layer!=null and layer.get_size()==Vector2(1024,1024),"exact imported transparent atlas"):
		var im:=layer.get_image()
		for i:int in 16:
			var r:=Rect2i(i%4*256,i/4*256,256,256)
			ck(im.get_region(r).get_used_rect().has_area(),"real imported source cell "+str(i))
	for key:String in ["schema","art","action","scope","sourceManifest","sourceManifestSHA256","bodyFile","bodySHA256","frameDefinitions","sourceClip","cell","pivot","origin","facingScale","directions","frames","items"]:
		var bad:=m.duplicate(true);bad[key]="bad"
		ck(not View.matches_run_manifest(bad,source,clip),"reject changed manifest "+key)
	var bad:=m.duplicate(true);bad.art=[]
	ck(not View.matches_run_manifest(bad,source,clip),"reject non-string art without script error")
	bad=m.duplicate(true);bad.items=[]
	ck(not View.matches_run_manifest(bad,source,clip),"reject non-dictionary item bank")
	bad=m.duplicate(true);bad.items["tin-collar"]=bad.items["red-collar"]
	ck(not View.matches_run_manifest(bad,source,clip),"reject extra item")
	bad=m.duplicate(true);bad.items["red-collar"].slot="vest"
	ck(not View.matches_run_manifest(bad,source,clip),"reject wrong fit slot")
	bad=m.duplicate(true);bad.items["red-collar"].sha256="bad"
	ck(not View.matches_run_manifest(bad,source,clip),"reject unapproved layer hash")
	bad=m.duplicate(true);bad.frames[15].rect=[0,0,256,256]
	ck(not View.matches_run_manifest(bad,source,clip),"reject wrong rect")
	bad=m.duplicate(true);bad.frames[3].ms=95
	ck(not View.matches_run_manifest(bad,source,clip),"reject wrong clock")
	var wrong:=source.duplicate(true);wrong.asset.sha256="classic"
	bad=m.duplicate(true);bad.bodySHA256="classic"
	ck(not View.matches_run_manifest(bad,wrong,clip),"reject matched pair of unapproved body hashes")
	for key:String in ["id","action","scope","loop","asset","directions","cellPx","framesPerDirection","frames"]:
		wrong=source.duplicate(true);wrong[key]="wrong"
		ck(not View.matches_run_manifest(m,wrong,clip),"reject wrong source "+key)
	wrong=source.duplicate(true);wrong.asset.source.gitBlob="classic"
	ck(not View.matches_run_manifest(m,wrong,clip),"reject Classic/wrong body source ID")
	for key:String in ["texture","cell","rows","pivot","ms","facing_ms"]:
		var wrong_clip:=clip.duplicate(true);wrong_clip[key]="wrong"
		ck(not View.matches_run_manifest(m,source,wrong_clip),"reject wrong clip "+key)
	for other:String in ["vang-battle","golden-retriever","border-collie","dachshund","pug"]:
		ck(not View.matches_run_manifest(m,source,Db.get_art(other).run),"reject crossbreed "+other)
	for unregistered:String in UNSUPPORTED:
		ck(not ResourceLoader.exists(DIR+"run/"+unregistered+".png"),"no fabricated Run layer "+unregistered)

func exercise(dog:Button,run_expected:Array,idle_expected:Array)->void:
	var v:Control=dog.view
	for row:int in 4:
		dog.run_toward(dog.position+MOVES[row]*24)
		ck(v.running and v.facing==FACING[row] and v.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"native real YardDog heading and nearest "+FACING[row])
		for phase:int in 2:
			v.frame_offset=phase
			for ms:float in [0.0,99.0,100.0,199.0,200.0,299.0,300.0,399.0,400.0,499.0,500.0,599.0,600.0,699.0,700.0,799.0,800.0]:
				v._ms=ms
				var col:=(floori(ms/100.0)+phase)%4
				var scale_by:float=v.size.x/256.0
				if row==0:scale_by*=0.82
				var target:=Rect2(Vector2(v.size.x/2.0,v.size.y*.96)-Vector2(128,238)*scale_by,Vector2(256,256)*scale_by)
				var plan:Dictionary=v._draw_plan()
				ck(plan.body.resource_path==BODY and plan.region==Rect2(col*256,row*256,256,256) and plan.target.is_equal_approx(target),"native exact body/region/clock/pivot "+FACING[row]+str(ms))
				ck(layer_paths(plan)==run_expected,"synchronized Run layer or exact bare "+FACING[row]+str(ms))
				samples+=1
		dog._stand(true)
		ck(not v.running and v._draw_plan().body.resource_path==IDLE and layer_paths(v._draw_plan())==idle_expected,"real same Idle after stop")

func run()->void:
	root.size=Vector2i(360,640)
	metadata()
	await mount()
	var p:Player=app.player
	p.state.name="Milo v002 Run QA"
	for n:int in [1,2]:ck(p.claim_stage(n).ok,"canonical prefix unlock "+str(n))
	for id:String in p.unseen_stories():p.see("story:"+id)
	ck(p.state.dogs.has("milo"),"owned canonical Milo")
	p.state.bag["red-collar:1"]=1
	for item:String in UNSUPPORTED:p.state.bag[item+":1"]=1
	ck(app.save_now()==OK,"isolated initial save")
	if not await bag("collar","red-collar:1"):finish();return
	var dog:=await home()
	if dog==null:finish();return
	ck(p.state.dogs.milo.gear.collar.item=="red-collar" and dog.view.art=="milo" and layer_paths(dog.view._draw_plan())==[DIR+"red-collar.png"],"actual equip keeps original Idle")
	var before:=JSON.stringify(app.state).sha256_text()
	var disk:=FileAccess.get_sha256(path.path_join("save.json"))
	exercise(dog,[LAYER],[DIR+"red-collar.png"])
	ck(JSON.stringify(app.state).sha256_text()==before and FileAccess.get_sha256(path.path_join("save.json"))==disk,"presentation did not change live/disk state")
	if not await bag("collar","red-collar:1:worn"):finish();return
	dog=await home()
	if dog==null:finish();return
	ck(not p.state.dogs.milo.gear.has("collar"),"actual remove")
	exercise(dog,[],[])
	# Unadmitted items exist in Idle only and never borrow the approved red collar.
	for item:String in UNSUPPORTED:
		var slot:String=UNSUPPORTED[item]
		if not await bag(slot,item+":1"):finish();return
		dog=await home()
		if dog==null:finish();return
		ck(layer_paths(dog.view._draw_plan())==[DIR+item+".png"],"own original Idle "+item)
		dog.run_toward(dog.position+Vector2.RIGHT*24)
		ck(layer_paths(dog.view._draw_plan()).is_empty(),"unsupported Run stays bare "+item)
		dog._stand(true)
		ck(layer_paths(dog.view._draw_plan())==[DIR+item+".png"],"no ghost after stop "+item)
		if not await bag(slot,item+":1:worn"):finish();return
	for slot:String in KIT:
		ck(p.equip("milo",slot,KIT[slot],1).ok,"legitimate four-piece kit "+slot)
	ck(app.save_now()==OK,"equipped kit saved")
	app.free();app=null;await settle()
	await mount()
	dog=await home()
	if dog==null:finish();return
	var idle_order:Array=[]
	for slot:String in View.SLOT_ORDER:idle_order.append(DIR+KIT[slot]+".png")
	ck(layer_paths(dog.view._draw_plan())==idle_order,"all original four Idle wear layers preserved after cold save load")
	exercise(dog,[LAYER],idle_order)
	# Adversarial component input does not become a supported gear mapping.
	dog.run_toward(dog.position+Vector2.RIGHT*24)
	dog.view.setup("milo",{"vest":{"item":"red-collar","tier":1}})
	ck(layer_paths(dog.view._draw_plan()).is_empty(),"wrong slot rejected in Run")
	dog.view.setup("milo",{"collar":{"item":"unknown","tier":1}})
	ck(layer_paths(dog.view._draw_plan()).is_empty(),"unknown item rejected in Run")
	dog.view.setup("milo",{})
	ck(layer_paths(dog.view._draw_plan()).is_empty(),"re-setup no stale Run layer")
	dog._stand(true)
	ck(layer_paths(dog.view._draw_plan()).is_empty(),"no stale layer on stop")
	ck(samples==3*4*2*17,"complete 4-dir × 2 offsets × 2 loops, red/bare/four-item save")
	finish()

func finish()->void:
	if is_instance_valid(app):app.free()
	print("%s Milo v002 one red-collar Run: %d/%d checks, %d native clock samples, %d failures"%["PASS" if failures==0 else "FAIL",checks-failures,checks,samples,failures])
	quit(0 if failures==0 else 1)
