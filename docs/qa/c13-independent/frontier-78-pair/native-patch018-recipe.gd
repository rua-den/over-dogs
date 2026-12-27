extends SceneTree
## Test MainScene actual campaign entry/button handlers/results/receipts; skip no fight.
const MAIN:=preload("res://ui/main.tscn")
const BS:=preload("res://ui/battle_screen.gd")
var app:Control
var stop_count:=0
var args:=OS.get_cmdline_user_args()
func _initialize()->void:call_deferred("rail")
func waitframes(n:=4)->void:
	for i in n:await process_frame
func ck(v:bool,msg:String)->bool:
	if not v:stop_count+=1;printerr("ROUTE_FAIL ",msg)
	return v
func push(node:Button,label:String)->bool:
	if not ck(is_instance_valid(node) and node.is_inside_tree() and node.is_visible_in_tree() and not node.disabled,label):return false
	node.pressed.emit()
	await waitframes()
	return true
func rail()->void:
	var ok:=await test_route()
	if is_instance_valid(app):app.queue_free()
	await waitframes(15)
	quit(0 if ok else 1)
func test_route()->bool:
	if args.size()<2 or not args[0].begins_with("/tmp/overdogs-c13-qa-native-") or not args[1].begins_with("/tmp/overdogs-c13-qa-frontier77/"):return false
	root.size=Vector2i(320,568)
	var seed_dir:=args[0];DirAccess.make_dir_recursive_absolute(seed_dir)
	if DirAccess.copy_absolute(args[1],seed_dir.path_join("save.json"))!=OK:return false
	app=MAIN.instantiate();app.save_directory=seed_dir;app.playtest_enabled=false;app.today=func()->String:return "2026-12-27"
	root.add_child(app);await waitframes()
	if not ck(app.screen_name=="home" and app.player.state.claimed==77 and app.player.state.dogs.size()<=12,"frontier reload"):return false
	for n in range(78,79):
		if not ck(app.screen_name=="home","home before "+str(n)):return false
		if not await push(app.screen.map_button,"visible yard map"):return false
		if not ck(app.screen_name=="map","map reached"):return false
		if app.screen.selected!=n:
			var chapter:int=GameData.stage(n).chapter
			for tab:Button in app.screen.chapter_buttons:
				if int(tab.get_meta("chapter_id"))==chapter:
					if not await push(tab,"chapter tab"):return false
			if not await push(app.screen.stage_buttons[n],"enabled stage marker"):return false
		if not ck(app.screen.selected==n,"correct map selected "+str(n)):return false
		if not await push(app.screen.fight_button,"map fight "+str(n)):return false
		var b:BS=app.battle
		if not ck(is_instance_valid(b) and b.stage.id==n,"entered correct setup"):return false
		var used:Array=b.formation.duplicate()
		if not await push(b.start_button,"real setup start"):return false
		b.set_process(false)
		var iter:=0
		while b.mode!=BS.Mode.RESULT and iter<4000:
			b._process(0.25);iter+=1
		if not ck(is_instance_valid(b.sim) and b.mode==BS.Mode.RESULT,"native battle reached Result "+str(n)):return false
		var res:=b.sim.result()
		print("ACTUAL_CAMPAIGN stage=",n," cells=",used," old_team=",app.player.state.team," outcome=",b.sim.outcome," reason=",b.sim.reason," ticks=",b.sim.tick," relay=",res.get("relay",{})," claimed=",app.player.state.claimed)
		if not ck(b.sim.outcome=="won" and app.player.state.claimed==n,"actual first clear and claim "+str(n)):return false
		var output_path:=seed_dir.path_join("after-%d.json"%n)
		if not ck(DirAccess.copy_absolute(seed_dir.path_join("save.json"),output_path)==OK, "frontier save"):return false
		if n==78 and not ck(app.max_open_stage()==78,"before visual epilogue acknowledgement no C13"):return false
		if not await push(b.result_panel.home_button,"result Home"):return false
		if n==78 or n==82:
			if not await push(app.screen.reward_button,"actual pending rewards"):return false
			if not ck(app.screen_name=="reward","reward screen"):return false
			if app.screen.arrivals.size()>0:
				if not await push(app.screen.skip_button,"dismiss arrival (story tested separately)"):return false
			if not ck(app.screen.home_button!=null,"reward home button exists"):return false
			if not await push(app.screen.home_button,"acknowledge shown reward/epilogue"):return false
			if n==78 and not ck(app.max_open_stage()==78 and app.player.state.seen.has("epilogue:trai-dat-an-toan"),"acknowledgement actually unlocked"):return false
	if not ck(DirAccess.copy_absolute(seed_dir.path_join("save.json"),seed_dir.path_join("after-78-ack.json"))==OK,"old paired-save export"):return false
	print("OFFICIAL_OLD_M78 paired unread/acknowledged: ",FileAccess.get_sha256(seed_dir.path_join("after-78.json"))," ",FileAccess.get_sha256(seed_dir.path_join("after-78-ack.json")))
	return stop_count==0
