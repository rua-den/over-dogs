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
	if is_instance_valid(app):
		app._music.stop()
		app._sound.stop()
		app.queue_free()
	await create_timer(0.7).timeout
	await waitframes(15)
	quit(0 if ok else 1)
func test_route()->bool:
	if args.size()<2 or not args[0].begins_with("/tmp/overdogs-c15-qa-native-") or not FileAccess.file_exists(args[1]):return false
	root.size=Vector2i(320,568)
	var seed_dir:=args[0];DirAccess.make_dir_recursive_absolute(seed_dir)
	if DirAccess.copy_absolute(args[1],seed_dir.path_join("save.json"))!=OK:return false
	app=MAIN.instantiate();app.save_directory=seed_dir;app.playtest_enabled=false;app.today=func()->String:return "2026-12-27"
	root.add_child(app);await waitframes()
	if not ck(app.screen_name in ["home","reward"] and app.player.state.claimed==82 and app.player.owns_dom() and app.player.state.team==["vang","muc","milo","bap","lap"],"frontier reload"):return false
	if not app.player.state.seen.has("story:dom"):
		var team: Array=app.player.state.team.duplicate()
		var dogs: Dictionary=app.player.state.dogs.duplicate(true)
		if app.screen_name=="home":
			if not await push(app.screen.reward_button,"old saved pending reward visible"):return false
		if not ck(app.screen_name=="reward" and app.screen.arrivals.has("dom"),"old story asset still reachable"):return false
		if not await push(app.screen.skip_button,"finish original pending arrival"):return false
		if app.screen_name=="reward":
			if not await push(app.screen.home_button,"original pending reward acknowledged"):return false
		if not ck(app.screen_name=="home","after acknowledging pending story returned to Yard"):return false
		if not ck(app.player.state.seen.has("story:dom") and app.player.state.team==team and app.player.state.dogs==dogs,"kept receipt, gear and prior party"):return false
		print("M82_PENDING_RESCUE_REINSTATED original_story_seen=true no_new_dog=true")
	for n in range(83,87):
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
		if n>=79:
			var untouched:=var_to_bytes(app.player.state)
			if not ck(not app.player.claim_stage(n).ok and var_to_bytes(app.player.state)==untouched,"unplayed/absent receipt rejected without mutation"):return false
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
		if n>=79:
			var stored_native:=var_to_bytes(app.state)
			var rev_before:=FileAccess.get_sha256(seed_dir.path_join("save.json"))
			app._on_fight_finished(b.sim.result(),n)
			if not ck(stored_native==var_to_bytes(app.state) and rev_before==FileAccess.get_sha256(seed_dir.path_join("save.json")),"second delivered callback no save, wallet, story, meal or battle change M"+str(n)):return false
			if not ck(b.sim.restoration_finished() and not app.player.claim_stage(n,b.sim).ok,"canonical proof true, one-time claim"):return false
			print("SINGLE_RECEIPT stage=",n," duplicateCallbackNoop=true saveUnchanged=true noProofDenied=true")
		if not ck(app.player.owns_dom() and app.player.state.dogs.size()==11, "no extra dog"):return false
		var output_path:=seed_dir.path_join("after-%d.json"%n)
		if not ck(DirAccess.copy_absolute(seed_dir.path_join("save.json"),output_path)==OK, "frontier save"):return false
		
		if not await push(b.result_panel.home_button,"result Home"):return false
		if n==86:
			if not await push(app.screen.reward_button,"actual pending rewards"):return false
			if not ck(app.screen_name=="reward","reward screen"):return false
			if app.screen.arrivals.size()>0:
				if not await push(app.screen.skip_button,"dismiss arrival (story tested separately)"):return false
			if not ck(app.screen.home_button!=null,"reward home button exists"):return false
			if not await push(app.screen.home_button,"acknowledge shown reward/epilogue"):return false
			if not ck(app.player.state.seen.has("epilogue:vuon-den-sang") and app.player.state.seen.has("epilogue:trai-dat-an-toan"),"both actual epilogue acknowledgements"):return false
	if not ck(app.player.state.claimed==86 and app.screen_name=="home","end"):return false
	var final_state:=SaveStore.new(seed_dir).load_state()
	var restored:=Player.new(final_state.player)
	if not ck(restored.owns_dom() and restored.state.dogs.dom.star==1 and restored.state.dogs.dom.gear=={} and restored.state.team==["vang","muc","milo","bap","lap"] and restored.state.seen.has("story:dom"),"cold load preserves actual irregular starter and 5 members plus reference dog"):return false
	var dose:Dictionary=restored.state.dogs.dom.duplicate(true)
	print("COLD_SAVE owned=",restored.state.dogs.size()," unchanged_active=",restored.state.team," dom=",dose," rescue=",restored.state.dom_rescue," story_seen=true")
	print("ACTUAL_CAMPAIGN_ROUTE COMPLETE 83..86; reached owned count ",app.player.state.dogs.size()," has_dom=",app.player.state.dogs.has("dom"))
	return stop_count==0
