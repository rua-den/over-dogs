extends SceneTree
## Actual Godot framebuffer from real Bag transactions and YardDog native movement.
## Controlled canonical prefix fixture; never claims organically earned unlock or phone FPS.
const MAIN=preload("res://ui/main.tscn")
const DIR="res://assets/gear/milo/"
const BODY="res://assets/sprites/milo_run.png"
const RUN=DIR+"run/red-collar.png"
const HEAD=["down","left","right","up"]
const STEP=[Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]
const DAY="2026-12-26"
var app:Control
var out:String
var path:String
var probe:=false
var checks:=0
var failures:=0
var ledger:Array=[]
var routes:Array=[]
func _initialize():run.call_deferred()
func ck(ok:bool,why:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL MILO CAPTURE ",why)
	return ok
func frames(n:=5):
	for i in n:await process_frame
func wire(r:Rect2)->Array:return [r.position.x,r.position.y,r.size.x,r.size.y]
func paths(plan:Dictionary)->Array:return plan.layers.map(func(t:Texture2D):return t.resource_path)
func tap(b:Button)->bool:
	if not ck(is_instance_valid(b),"actual Button missing"):return false
	var parent:=b.get_parent()
	while is_instance_valid(parent):
		if parent is ScrollContainer:parent.ensure_control_visible(b)
		parent=parent.get_parent()
	await frames()
	var point:=b.get_global_rect().get_center()
	if not ck(b.is_visible_in_tree() and not b.disabled and root.get_visible_rect().has_point(point),"reachable Button "+str(b.name)):return false
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=point;e.pressed=true
	root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true);await frames()
	return true
func snap(file:String,meta:Dictionary)->bool:
	meta["file"]=file+".png";meta["physical_px"]=[root.size.x,root.size.y];meta["driver"]=DisplayServer.get_name()
	if probe:
		meta["file"]="NOT_RUN";meta["sha256"]="NOT_RUN";ledger.append(meta);print("PROBE ",file);return true
	await frames(2);await RenderingServer.frame_post_draw
	var texture:=root.get_texture()
	if not ck(texture!=null,"actual viewport texture"):return false
	var im:=texture.get_image()
	if not ck(im!=null and im.get_size()==root.size and not im.is_empty(),"actual viewport pixel dimensions"):return false
	var colors:Dictionary={}
	for y:int in range(0,im.get_height(),8):
		for x:int in range(0,im.get_width(),8):colors[im.get_pixel(x,y).to_rgba32()]=true
	if not ck(colors.size()>24,"nonblank native image"):return false
	var p:=out.path_join(meta.file)
	if not ck(im.save_png(p)==OK,"real framebuffer PNG write"):return false
	meta["sha256"]=FileAccess.get_sha256(p);meta["sampled_colors"]=colors.size();ledger.append(meta);print("FRAME ",meta.file," ",meta.sha256);return true
func fixture(tag:String):
	var state:=SaveStore.default_state();var p:=Player.new(state.player,func():return DAY)
	for n:int in [1,2]:ck(p.claim_stage(n).ok,"canonical prefix unlock")
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.name=GameData.dog(p.starter_id()).name;p.state.imported=true;p.state.sound=false;p.refresh_day()
	ck(p.state.dogs.has("milo"),"canonically owned Milo")
	p.state.bag["red-collar:1"]=1
	path="user://milo-run-collar-capture-%d-%s"%[OS.get_process_id(),tag]
	ck(not FileAccess.file_exists(path.path_join("save.json")) and SaveStore.new(path).save_state(state)==OK,"unique test-only recovered profile")
func mount():
	if is_instance_valid(app):app.free();await frames(2)
	app=MAIN.instantiate();app.save_directory=path
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false;root.add_child(app);await frames()
	ck(app.screen_name=="home","actual Home")
func equip(remove:bool)->bool:
	app.go("bag",{"dog":"milo","slot":"collar"});await frames()
	if not await tap(app.screen.item_buttons.get("red-collar:1:worn" if remove else "red-collar:1")):return false
	if not await tap(app.screen.selected_action):return false
	var gear:Dictionary=app.player.state.dogs.milo.gear
	return ck(not gear.has("collar") if remove else gear.get("collar",{}).get("item")=="red-collar","actual pointer Bag "+("remove" if remove else "equip"))
func home()->Button:
	app.go("home");await frames()
	var yard:Control=app.screen;yard.set_process(false)
	var dog:Button
	for d:Button in yard.dogs:
		d.wander=false;d.set_process(false);d.view.set_process(false)
		if d.dog_id=="milo":dog=d
	if not ck(dog!=null and dog.view.art=="milo","real chosen YardDog Milo"):return null
	return dog
func stage_position(dog:Button)->Vector2:
	var yard:Control=app.screen;var area:Rect2=dog.area
	var best:=dog.position;var score:=-1.0
	for fy:float in [.22,.40,.58,.76]:
		for fx:float in [.18,.35,.52,.69,.82]:
			var at:=area.position+(area.size-dog.size)*Vector2(fx,fy)
			if not area.encloses(Rect2(at-Vector2(18,18),dog.size+Vector2(36,36))):continue
			var near:=10000.0
			for other:Button in yard.dogs:
				if other!=dog:near=minf(near,other.position.distance_to(at))
			if near>score:score=near;best=at
	ck(score>=42.0,"separated actual Yard at original scale")
	return best
func meta(dog:Button,phase:String,row:int,col:int)->Dictionary:
	var v:Control=dog.view;var plan:Dictionary=v._draw_plan()
	return {"dog":"milo","phase":phase,"direction":HEAD[row],"frame":col,"clock_ms":v._ms,"rect":wire(v.get_global_rect()),"source":wire(plan.region),"target":wire(plan.target),"layers":paths(plan),"body":plan.body.resource_path,"yard_position":[dog.position.x,dog.position.y],"staged":true}
func body_ok(dog:Button,row:int,col:int,wear:Array)->bool:
	var v:Control=dog.view;var plan:Dictionary=v._draw_plan()
	var scale_by:float=v.size.x/256.0
	if row==0:scale_by*=.82
	var target:=Rect2(Vector2(v.size.x/2.0,v.size.y*.96)-Vector2(128,238)*scale_by,Vector2(256,256)*scale_by)
	return ck(v.running and v.facing==HEAD[row] and v.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST and plan.body.resource_path==BODY and plan.region==Rect2(col*256,row*256,256,256) and plan.target.is_equal_approx(target) and paths(plan)==wear,"native same body/pose/pivot/clock/layer "+HEAD[row]+str(col))
func heading(dog:Button,best:Vector2,row:int):
	dog.place(dog.area,best);dog.wander=true;dog.busy=false;dog._target=best+STEP[row]*18;dog._wait=0.0
	dog.run_toward(dog._target);dog.view.animate=true;dog.view.frame_offset=0;dog.view._frame=0;dog.view._ms=0.0
func route(lang:String,px:Vector2i):
	root.size=px;await frames()
	if not ck(OdLocale.change(lang)==OK and OdLocale.language==lang and TranslationServer.get_locale()==lang,"requested locale"):return
	var pre:="%s-%dx%d-milo"%[lang,px.x,px.y]
	fixture(pre);await mount()
	var dog:=await home()
	if dog==null:return
	var best:=stage_position(dog)
	for row:int in 4:
		heading(dog,best,row)
		if not body_ok(dog,row,0,[]):return
		await snap(pre+"-bare-"+HEAD[row]+"-f0",meta(dog,"bare",row,0))
		dog._stand(true)
	if not await equip(false):return
	var wear:Control=app.screen.find_child("WornDogPreview",true,false)
	if not ck(wear!=null and wear.art=="milo" and wear.layer_count()==1 and paths(wear._draw_plan())==[DIR+"red-collar.png"],"real Bag own Idle preview"):return
	await snap(pre+"-bag",{"phase":"bag","dog":"milo","layers":paths(wear._draw_plan()),"rect":wire(wear.get_global_rect())})
	ck(app.save_now()==OK,"actual equipped save")
	await mount()
	dog=await home()
	if dog==null:return
	best=stage_position(dog)
	dog.place(dog.area,best);dog._stand(true);dog.view.facing="right";dog.view.frame_offset=0;dog.view._ms=0.0
	if not ck(paths(dog.view._draw_plan())==[DIR+"red-collar.png"],"cold reload actual Idle collar"):return
	await snap(pre+"-idle",meta(dog,"idle",2,0))
	var state:=JSON.stringify(app.state).sha256_text();var disk:=FileAccess.get_sha256(path.path_join("save.json"))
	for row:int in 4:
		heading(dog,best,row)
		for col:int in 4:
			if not body_ok(dog,row,col,[RUN]):return
			var before:Vector2=dog.position
			await snap(pre+"-red-"+HEAD[row]+"-f"+str(col),meta(dog,"run",row,col))
			dog._process(.1);dog.view._process(.1)
			if not ck(dog.position.distance_to(before)>0.1 and dog.area.grow(.01).encloses(Rect2(dog.position,dog.size)),"real native YardDog motion inside bounds"):return
		if not body_ok(dog,row,0,[RUN]):return
		dog._stand(true)
	if not ck(state==JSON.stringify(app.state).sha256_text() and disk==FileAccess.get_sha256(path.path_join("save.json")),"presentation never mutates save/inventory"):return
	if not await equip(true):return
	dog=await home()
	if dog==null:return
	best=stage_position(dog);heading(dog,best,2)
	if not body_ok(dog,2,0,[]):return
	await snap(pre+"-removed-right-f0",meta(dog,"removed",2,0))
	dog._stand(true)
	ck(paths(dog.view._draw_plan()).is_empty(),"removed remains clear after stop")
	routes.append({"lang":lang,"size":[px.x,px.y],"bare_directions":4,"fitted_frames":16,"native_400ms_wraps":4,"actual_Bag_equip_remove":true,"cold_save_reload":true})
	app.free();app=null;await frames()
func run():
	var args:=OS.get_cmdline_user_args();probe="--checks-only" in args
	var home_dir:=OS.get_environment("XDG_DATA_HOME")
	if args.is_empty() or not args[0].is_absolute_path() or home_dir.is_empty() or not home_dir.contains("milo-run-collar-capture") or not ProjectSettings.globalize_path("user://").begins_with(home_dir+"/") or (DisplayServer.get_name()=="headless")!=probe:
		printerr("FAIL MILO CAPTURE separate test profile and actual renderer/checks-only required");quit(2);return
	out=args[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:quit(2);return
	OdLocale.preference_path="user://milo-collar-locale.cfg"
	for cfg:Array in [["vi",Vector2i(320,568)],["en",Vector2i(412,915)]]:
		await route(cfg[0],cfg[1])
	if is_instance_valid(app):app.free();await frames(3)
	ck(routes.size()==2 and ledger.size()==46,"both native routes and all 46 requested frames")
	var f:=FileAccess.open(out.path_join("milo-collar-report.json"),FileAccess.WRITE)
	if f==null:failures+=1
	else:f.store_string(JSON.stringify({"native_framebuffer":not probe,"fixture":"canonical synthetic prefix, actual pointer Bag equip/remove, real cold save and staged native YardDog movement and 400ms clock; no organic progression or mobile FPS assertion", "checks":checks,"failures":failures,"routes":routes,"frames":ledger},"\t"));f.close()
	print("MILO_COLLAR_CAPTURE ",("CHECKS_ONLY" if probe else "NATIVE_FRAMEBUFFER")," checks=",checks," failures=",failures," routes=",routes.size()," captures=",ledger.size())
	quit(0 if failures==0 else 1)
