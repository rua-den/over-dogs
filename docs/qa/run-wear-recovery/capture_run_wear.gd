extends SceneTree
## Actual native inventory inputs + actual Home/YardDog real locomotion. Controlled fixture, not a filmed organic unlock.
## CLI after real Godot 4.8 import: --script this.gd -- /absolute/config.json /absolute/output-dir
## XDG_DATA_HOME must contain run-wear-capture. Optional --checks-only on headless creates NO PNG.
const MAIN=preload("res://ui/main.tscn")
const KIT=["field-vest","soft-paws","cloth-band","red-collar"]
const SLOT={"field-vest":"vest","soft-paws":"paws","cloth-band":"band","red-collar":"collar"}
const HEAD=["down","left","right","up"]
const STEP=[Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]
const DAY="2026-12-26"
var app:Control
var path:String
var out:String
var probe:=false
var checks:=0
var failed:=0
var ledger:Array=[]
var completed:Array=[]
func _initialize():run.call_deferred()
func ck(ok:bool,why:String)->bool:
	checks+=1
	if not ok:failed+=1;printerr("FAIL NATIVE WEAR ",why)
	return ok
func frames(n:=5):
	for i in n:await process_frame
func rect(r:Rect2)->Array:return [r.position.x,r.position.y,r.size.x,r.size.y]
func tap(b:Button)->bool:
	if not ck(is_instance_valid(b),"actual Button missing"):return false
	var p:=b.get_parent()
	while is_instance_valid(p):
		if p is ScrollContainer:p.ensure_control_visible(b)
		p=p.get_parent()
	await frames()
	var point:=b.get_global_rect().get_center()
	if not ck(b.is_visible_in_tree() and not b.disabled and root.get_visible_rect().has_point(point),"reachable Button "+str(b.name)+" "+str(b.get_global_rect())):return false
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=point;e.pressed=true
	root.push_input(e,true);e=e.duplicate();e.pressed=false;root.push_input(e,true);await frames()
	return true
func snap(filename:String,meta:Dictionary)->bool:
	meta["file"]=filename+".png";meta["physical_px"]=[root.size.x,root.size.y];meta["driver"]=DisplayServer.get_name()
	if probe:
		meta["file"]="NOT_RUN";meta["sha256"]="NOT_RUN";ledger.append(meta);print("PROBE ",filename);return true
	await frames(2);await RenderingServer.frame_post_draw
	var texture:=root.get_texture()
	if not ck(texture!=null,"actual viewport texture"):return false
	var img:=texture.get_image()
	if not ck(img!=null and img.get_size()==root.size and not img.is_empty(),"actual framebuffer dimensions"):return false
	var colors:Dictionary={}
	for y:int in range(0,img.get_height(),8):
		for x:int in range(0,img.get_width(),8):colors[img.get_pixel(x,y).to_rgba32()]=true
	if not ck(colors.size()>24,"nonblank rendered image"):return false
	var p:=out.path_join(meta.file)
	if not ck(img.save_png(p)==OK,"real PNG write"):return false
	meta["sha256"]=FileAccess.get_sha256(p);meta["sampled_colors"]=colors.size();ledger.append(meta);print("FRAME ",meta.file," ",meta.sha256);return true
func fixture(spec:Dictionary):
	var s:=SaveStore.default_state();var p:=Player.new(s.player,func():return DAY)
	for n:int in range(1,int(spec.stage)+1):ck(p.claim_stage(n).ok,"canonical acquired prefix")
	for id:String in p.unseen_stories():p.see("story:"+id)
	p.state.name="Run wardrobe QA";p.state.imported=true;p.state.sound=false;p.refresh_day()
	ck(p.state.dogs.has(spec.id),"canonical own dog")
	for item:String in KIT:
		p.state.bag[item+":1"]=1
	path="user://run-wear-capture-%d-%s"%[OS.get_process_id(),spec.id]
	ck(not FileAccess.file_exists(path.path_join("save.json")) and SaveStore.new(path).save_state(s)==OK,"separate fixture never overwrites real saves")
func mount():
	if is_instance_valid(app):app.free();await frames(2)
	app=MAIN.instantiate();app.save_directory=path
	app.today=func():return DAY
	app.playtest_enabled=false;app.bench_enabled=false;root.add_child(app);await frames()
	ck(app.screen_name=="home","mount actual Home")
func equip_kit(spec:Dictionary)->bool:
	for item:String in KIT:
		var slot:String=SLOT[item]
		app.go("bag",{"dog":spec.id,"slot":slot});await frames()
		var b:Button=app.screen.item_buttons.get(item+":1")
		if not await tap(b):return false
		var action:Button=app.screen.selected_action
		if not await tap(action):return false
		if not ck(app.player.state.dogs[spec.id].gear.get(slot,{}).get("item","")==item,"actual Bag equip "+item):return false
	return true
func paths(plan:Dictionary)->Array:return plan.layers.map(func(t:Texture2D):return t.resource_path)
func capture(spec:Dictionary,lang:String,px:Vector2i)->bool:
	root.size=px;await frames();OdLocale.change(lang)
	fixture(spec);await mount()
	if not ck(app.screen_name=="home","normal Home"):return false
	if not await equip_kit(spec):return false
	var id:String=spec.id;var art:String=spec.art;var prefix:="%s-%dx%d-%s"%[lang,px.x,px.y,id]
	var dogdir:="res://assets/gear/%s/"%art;var order:Array=[]
	for item:String in KIT:order.append(dogdir+"run/"+item+".png")
	app.go("bag",{"dog":id,"slot":"vest"});await frames()
	var wear:Control=app.screen.find_child("WornDogPreview",true,false)
	if not ck(wear!=null and wear.art==art and wear.layer_count()==4,"real Bag preview with 4 actual fitted items"):return false
	await snap(prefix+"-bag",{"dog":id,"art":art,"phase":"bag","rect":rect(wear.get_global_rect()),"layers":paths(wear._draw_plan())})
	ck(app.save_now()==OK,"isolated equipped kit saved")
	await mount()
	if not ck(app.screen_name=="home","cold load actual yard"):return false
	var yard:Control=app.screen;yard.set_process(false)
	var dog:Button
	for d:Button in yard.dogs:
		d.wander=false;d.set_process(false);d.view.set_process(false)
		if d.dog_id==id:dog=d
	if not ck(dog!=null and dog.view.art==art,"cold actual owned YardDog"):return false
	var v:Control=dog.view;var area:Rect2=dog.area
	# Review staging uses the actual YardDog.place and native yard bounds. No hidden
	# siblings, background swaps, resized sprite, or fabricated movement.
	var best:=dog.position;var score:=-1.0
	for fy:float in [.22,.40,.58,.76]:
		for fx:float in [.18,.35,.52,.69,.82]:
			var at:=area.position+(area.size-dog.size)*Vector2(fx,fy)
			if not area.encloses(Rect2(at-Vector2(18,18),dog.size+Vector2(36,36))):continue
			var near:=10000.0
			for other:Button in yard.dogs:
				if other!=dog:near=minf(near,other.position.distance_to(at))
			if near>score:score=near;best=at
	if not ck(score>=42.0,"safe real-scale staged yard space"):return false
	dog.place(area,best);dog._stand(true);v.facing="right";v.frame_offset=0;v._ms=0.0;await frames()
	var bare:Dictionary=v._draw_plan()
	var idle_order:Array=[]
	for item:String in KIT:idle_order.append(dogdir+item+".png")
	if not ck(paths(bare)==idle_order,"real 4-slot idle wear"):return false
	await snap(prefix+"-idle",{"dog":id,"art":art,"phase":"idle","rect":rect(v.get_global_rect()),"body":bare.body.resource_path,"layers":paths(bare),"staged":true})
	var stable:=JSON.stringify(app.state).sha256_text();var disk:=FileAccess.get_sha256(path.path_join("save.json"))
	for row:int in 4:
		dog.place(area,best);dog.wander=true;dog.busy=false;dog._target=best+STEP[row]*18.0;dog._wait=0.0
		dog.run_toward(dog._target);v.animate=true;v.frame_offset=0;v._frame=0;v._ms=0.0
		if not ck(v.running and v.facing==HEAD[row],"native requested facing "+HEAD[row]):return false
		for col:int in 4:
			var plan:Dictionary=v._draw_plan()
			if not ck(plan.body.resource_path=="res://assets/sprites/%s_run.webp"%art and plan.region==Rect2(col*128,row*128,128,128) and paths(plan)==order,"native moving pose and exact four synced overlays "+HEAD[row]+" "+str(col)):return false
			var before:Vector2=dog.position
			await snap(prefix+"-"+HEAD[row]+"-f"+str(col),{"dog":id,"art":art,"phase":"running","direction":HEAD[row],"frame":col,"clock_ms":v._ms,"rect":rect(v.get_global_rect()),"body":plan.body.resource_path,"layers":paths(plan),"source":rect(plan.region),"target":rect(plan.target),"yard_position":[dog.position.x,dog.position.y],"staged":true})
			dog._process(.095);v._process(.095)
			if not ck(dog.position.distance_to(before)>0.1 and area.grow(.01).encloses(Rect2(dog.position,dog.size)),"native real lap movement inside actual yard"):return false
		if not ck(v._draw_plan().region==Rect2(0,row*128,128,128),"native 380ms wrap"):return false
		dog._stand(true)
	if not ck(stable==JSON.stringify(app.state).sha256_text() and disk==FileAccess.get_sha256(path.path_join("save.json")),"presentation never mutates save/live inventory"):return false
	completed.append({"dog":id,"lang":lang,"px":[px.x,px.y],"frames":16,"native_wraps":4,"actual_bag":true,"actual_cold_reload":true})
	app.free();app=null;await frames();return true
func run():
	var args:=OS.get_cmdline_user_args();probe="--checks-only" in args;var home:=OS.get_environment("XDG_DATA_HOME")
	if args.size()<2 or not args[0].is_absolute_path() or not args[1].is_absolute_path() or home.is_empty() or not home.contains("run-wear-capture") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or ((DisplayServer.get_name()=="headless")!=probe):
		printerr("FAIL isolated profile / appropriate renderer required");quit(2);return
	var config:Variant=JSON.parse_string(FileAccess.get_file_as_string(args[0]));out=args[1]
	if not config is Dictionary or not config.has("dogs") or not config.has("surface") or DirAccess.make_dir_recursive_absolute(out)!=OK:quit(2);return
	OdLocale.preference_path="user://run-qa-locale.cfg"
	var s:Dictionary=config.surface;var px:=Vector2i(s.px[0],s.px[1])
	for spec:Dictionary in config.dogs:await capture(spec,s.lang,px)
	if is_instance_valid(app):app.free();await frames(3)
	ck(completed.size()==config.dogs.size() and ledger.size()==18*config.dogs.size(),"all configured real UI/pose captures")
	var f:=FileAccess.open(out.path_join("run-wear-report.json"),FileAccess.WRITE)
	if f==null:failed+=1
	else:f.store_string(JSON.stringify({"native_framebuffer":not probe,"fixture":"Canonical synthetic sequential dog acquisition; actual Bag pointer equips and cold Home, controlled real YardDog locomotion at original native 95ms clock, no organic-play claim. Only target staged using native place; other live dogs remain visible.","checks":checks,"failures":failed,"completed":completed,"frames":ledger},"\t"));f.close()
	print("RUN_WEAR_CAPTURE ",("CHECKS_ONLY" if probe else "NATIVE_FRAMEBUFFER")," checks=",checks," failures=",failed," dogs=",completed.size()," captures=",ledger.size())
	quit(0 if failed==0 else 1)
