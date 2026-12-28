extends SceneTree
## Actual native MainScene route using test-only old M68 natural win SaveStore.
## No setup/HP/gauge injection. Native UI handlers plus actual simulator ticks.
const MAIN:=preload("res://ui/main.tscn")
const BS:=preload("res://ui/battle_screen.gd")
const DAY:="2026-12-24"
const TARGET:=[17,16,27,19,18]
var app:Control
var output:=""
var captures:Array=[]
var failures:=0
var checks:=0
func _initialize()->void: call_deferred("run")
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("M69_ROUTE_FAIL ",label)
	return ok
func frames(n:int=4)->void:
	for i:int in n:await process_frame
func btn(node:Button,label:String)->bool:
	if not ck(is_instance_valid(node) and node.is_visible_in_tree() and not node.disabled,label):return false
	node.pressed.emit()
	await frames()
	return true
func snap(name:String)->void:
	if DisplayServer.get_name()=="headless":return
	await frames(2)
	var im:=root.get_texture().get_image()
	if not ck(im!=null and not im.is_empty() and im.get_size()==Vector2i(320,568),"actual X11 viewport screenshot "+name):return
	var p:=output.path_join(name+".png")
	ck(im.save_png(p)==OK,"actual raw PNG "+name)
	captures.append({"file":p.get_file(),"sha256":FileAccess.get_sha256(p),"size":[im.get_width(),im.get_height()]})
func write_json(name:String,val:Variant)->void:
	var f:=FileAccess.open(output.path_join(name),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify(val)+"\n");f.close()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=3 or not args[0].begins_with("/tmp/") or not args[1].is_absolute_path() or args[2] not in ["kiln-crab","cua-san-ho"]:
		quit(2);return
	output=args[0];DirAccess.make_dir_recursive_absolute(output)
	var seedsha:=FileAccess.get_sha256(args[1])
	if not ck(not FileAccess.file_exists(output.path_join("save.json")) and DirAccess.copy_absolute(args[1],output.path_join("save.json"))==OK,"isolated old exact seed copy"):
		quit(1);return
	root.size=Vector2i(320,568)
	app=MAIN.instantiate();app.save_directory=output;app.playtest_enabled=false;app.today=func()->String:return DAY
	root.add_child(app);await frames(8)
	var ok:=await route(args[2])
	ck(FileAccess.get_sha256(args[1])==seedsha,"source fixture bytes remain untouched")
	write_json("frames.json",captures)
	print("%s_CUA_SAN_HO_ACTUAL_NATIVE_M69 checks=%d failures=%d frames=%d"%["PASS" if ok and failures==0 else "FAIL",checks,failures,captures.size()])
	if is_instance_valid(app):app._music.stop();app._sound.stop();app.queue_free()
	await create_timer(.7).timeout
	await frames(12)
	quit(0 if ok and failures==0 else 1)
func route(expected:String)->bool:
	if not ck(app.screen_name=="home" and app.player.state.claimed==68 and app.state.formation==[22,16,18,25,29],"actual old cold Yard frontier68, original M68 saved formation"):return false
	await snap("M69-yard-before")
	if not await btn(app.screen.map_button,"actual Yard Map"):return false
	if not ck(app.screen_name=="map" and app.screen.selected==69,"actual Map M69 selected"):return false
	await snap("M69-map")
	if not await btn(app.screen.fight_button,"actual M69 Map Fight button"):return false
	var b:BS=app.battle
	if not ck(b!=null and b.stage.id==69 and b.sim!=null and not b.start_button.disabled,"actual M69 legal Setup"):return false
	var regular:=0;var boss:=0;var wisps:=0
	for u:DogUnit in b.sim.units:
		if u.roster_id=="cua-san-ho":
			regular+=1;ck(u.art==expected,"actual selected regular crab art")
		elif u.roster_id=="ca-duoi-mua-gio":
			boss+=1;ck(u.art==GameData.foe("ca-duoi-mua-gio").art,"actual ray remains original art")
		elif u.roster_id=="co-suong":
			wisps+=1;ck(u.art==GameData.foe("co-suong").art,"actual fog foe remains original art")
	ck(regular==2 and boss==1 and wisps==2,"actual coexist two coral + one ray and two wisps in M69")
	var centers:Array=[]
	for c:int in range(15,30):
		var p:Vector2=b.board.get_global_transform()*b.board.centre(c)
		centers.append([c,roundi(p.x),roundi(p.y)])
	write_json("geometry.json",{"stage":69,"initial":b.formation.duplicate(),"target":TARGET,"width":root.size.x,"height":root.size.y,"centers":centers})
	await snap("M69-setup-initial")
	for i:int in range(TARGET.size()):
		if b.formation[i]==TARGET[i]:continue
		b.tap_cell(b.formation[i]);b.tap_cell(TARGET[i]);await frames(3)
		if not ck(b.formation[i]==TARGET[i],"actual native legal arrangement step "+str(i)):return false
	ck(b.formation==TARGET and not b.start_button.disabled,"actual legal M69 target formation")
	if b._selected>=0:b.tap_cell(b.formation[b._selected])
	await snap("M69-setup-arranged")
	var rice:int=app.player.state.rice;var stone:int=app.player.state.stone;var battles:int=app.state.battles;var team:Array=app.player.state.team.duplicate();var dogs:Dictionary=app.player.state.dogs.duplicate(true)
	if not await btn(b.start_button,"actual M69 Start"):return false
	b.set_process(false)
	var j:=0
	while b.mode!=BS.Mode.RESULT and j<20000:
		b._process(.025);j+=1
		if j==20:await snap("M69-live")
	if not ck(b.mode==BS.Mode.RESULT and b.sim.outcome=="won" and b.sim.tick==208,"actual native natural M69 clear at pinned old same-power outcome"):return false
	ck(app.player.state.claimed==69 and app.state.battles==battles+1 and app.player.state.rice==rice+1480 and app.player.state.stone==stone+10,"actual visible result first canonical receipt exact")
	ck(app.player.state.team==team and app.player.state.dogs==dogs,"same old roster and equipment unchanged")
	write_json("actual-result.json",{"result":b.sim.result(),"formation":b.formation,"rice":app.player.state.rice-rice,"stone":app.player.state.stone-stone,"claimed":app.player.state.claimed,"save_sha256":FileAccess.get_sha256(output.path_join("save.json"))})
	await snap("M69-result")
	if not await btn(b.result_panel.home_button,"actual result Home"):return false
	ck(app.screen_name=="home","actual Yard route")
	await snap("M69-yard-after")
	return failures==0
