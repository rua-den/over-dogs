extends SceneTree
## Genuine MainScene and real control handlers on exact authored M91. No sim,
## inventory, gauge or progression injection. Optional negative receipt tests and
## intentional SaveStore blocked-read probe are explicitly labelled.
const MAIN:=preload("res://ui/main.tscn")
const BS:=preload("res://ui/battle_screen.gd")
const DAY:="2026-12-27"
const LEFT:Array[int]=[24,20,27,22,15]
const RIGHT:Array[int]=[24,20,27,22,19]
const DEFAULT:Array[int]=[22,16,18,25,29]
const GATES:=[11,13]
var app:Control
var checks:=0
var failures:=0
var args:=OS.get_cmdline_user_args()
var output:String=""
var visual:=false
var captures:Array=[]
var geom:Dictionary={}
var rows:Array=[]
var attempt_count:=0
var prior:DogBattle
func _initialize()->void:call_deferred("rail")
func waitframes(n:int=4)->void:
	for i:int in n:await process_frame
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("ROUTE_FAIL ",msg)
	return ok
func take(label:String)->void:
	if not visual:return
	await waitframes(2)
	var im:=root.get_texture().get_image()
	if not ck(im!=null and not im.is_empty() and im.get_size()==Vector2i(root.size),"actual viewport framebuffer "+label):return
	var path:=output.path_join(label+".png")
	ck(im.save_png(path)==OK,"actual compositor PNG "+label)
	captures.append({"file":path.get_file(),"sha256":FileAccess.get_sha256(path),"width":im.get_width(),"height":im.get_height()})
func rect_data(n:Control)->Dictionary:
	var r:=n.get_global_rect()
	var tr:=root.get_final_transform()
	var physical:=tr*r
	return {"logical":[r.position.x,r.position.y,r.size.x,r.size.y],"physical":[physical.position.x,physical.position.y,physical.size.x,physical.size.y],"text":n.text if n is Button else "","accessible":n.accessibility_name}
func mark(n:Control,label:String)->void:
	if is_instance_valid(n):geom[label]=rect_data(n)
func press(n:Button,label:String,record:=true)->bool:
	if not ck(is_instance_valid(n) and n.is_inside_tree() and n.is_visible_in_tree() and not n.disabled,"actual enabled UI button "+label):return false
	if record:mark(n,label)
	n.pressed.emit()
	await waitframes(5)
	return true
func snapshot()->PackedByteArray:return var_to_bytes(app.state)
func savehash()->String:return FileAccess.get_sha256(output.path_join("save.json"))
func exact_gate(f:Array)->Dictionary:
	var d:=0
	if (15 in f)!=(19 in f):d=0 if 15 in f else 1
	return {"desired":d,"open":[d==0,d==1],"pending":-1,"initial":d}
func view_ok(b:BS,g:Dictionary,label:String)->bool:
	return ck(b.board.gate_view.state()==g and not b.board.gate_view.fault,"actual gate observer "+label)
func setup_geometry(b:BS,label:String)->void:
	var centers:Array=[]
	for c:int in range(15,30):
		var p:Vector2=b.board.get_global_transform()*b.board.centre(c)
		var dev:Vector2=root.get_final_transform()*p
		centers.append([c,roundi(p.x),roundi(p.y),roundi(dev.x),roundi(dev.y)])
	geom[label]={"centers":centers,"formation":b.formation.duplicate(),"cell_px":b.board.cell_px,"start":rect_data(b.start_button),"back":rect_data(b.back_button),"width":root.size.x,"height":root.size.y}
func find_tab(id:int)->Button:
	for tab:Button in app.screen.chapter_buttons:
		if int(tab.get_meta("chapter_id"))==id:return tab
	return null
func map91_from_yard(label:String)->bool:
	if not ck(app.screen_name=="home","actual Yard before optional route"):return false
	if not await press(app.screen.map_button,label+"-yard-map"):return false
	if not ck(app.screen_name=="map" and app.screen.selected==90,"post-M90 default Map selected90 (not auto91)"):return false
	var a:=find_tab(15);var b:=find_tab(16)
	if not ck(a!=null and b!=null and not b.disabled,"actual C15+optional C16 chapter controls"):return false
	mark(a,label+"-C15-tab");mark(b,label+"-C16-tab")
	mark(app.screen.chapter_scroll,label+"-chapter-scroll")
	var xa:=a.get_global_rect().intersection(app.screen.chapter_scroll.get_global_rect())
	var xb:=b.get_global_rect().intersection(app.screen.chapter_scroll.get_global_rect())
	ck(xa.size.x>0.5*a.size.x and xb.size.x>0.5*b.size.x,"both C15 and C16 controls physically discoverable without forced selection")
	await take(label+"-map90")
	if not await press(b,label+"-C16-activate"):return false
	if not ck(app.screen_name=="map" and app.screen.selected==91 and app.battle==null,"explicit tab only Map selected91, no auto Start"):return false
	if not ck(app.screen.stage_buttons.has(91),"single actual M91 stage marker"):return false
	if not await press(app.screen.stage_buttons[91],label+"-M91-marker"):return false
	if not ck(app.screen_name=="map" and app.screen.selected==91,"explicit actual M91 marker stays Map"):return false
	await take(label+"-map91")
	return await press(app.screen.fight_button,label+"-fight")
func layout(b:BS,target:Array[int],label:String)->bool:
	var before:=snapshot();var h:=savehash()
	for i:int in target.size():
		if b.formation[i]==target[i]:continue
		var old:int=b.formation[i]
		b.tap_cell(old);await waitframes(3);setup_geometry(b,label+"-selected-"+str(i))
		b.tap_cell(target[i]);await waitframes(3)
		if not ck(b.formation[i]==target[i],"actual board arrange slot "+str(i)):return false
		setup_geometry(b,label+"-moved-"+str(i))
	ck(b.formation==target and b.sim!=null and not b.start_button.disabled and DogBattle.check(b.stage,b.formation,b.squad,b.foe_pm)=="","legal actual setup arrangement "+label)
	ck(not b.sim.gate_launch_valid() and b.sim.outcome=="preview" and not b.sim.restoration_finished(),"actual preview cannot pay "+label)
	ck(snapshot()==before and savehash()==h,"M91 preview arrangement never mutates saved formation/progression")
	view_ok(b,exact_gate(target),label+" preview")
	for c:int in [11,13,15,19]:
		var cell:Button=b.board.cell_buttons[c]
		ck(not cell.accessibility_name.is_empty() and not cell.tooltip_text.is_empty(),"real localized gate/plate accessibility "+str(c))
	setup_geometry(b,label+"-arranged")
	return failures==0
func update_prefix(expected:Dictionary,event:Dictionary)->int:
	var n:=0
	for fx:Dictionary in event.effects:
		match String(fx.kind):
			"gate_select":expected.desired=int(fx.amount);n+=1
			"gate_cancel_defer":expected.pending=-1;n+=1
			"gate_open":expected.open[GATES.find(int(fx.from))]=true;n+=1
			"gate_close":expected.open[GATES.find(int(fx.from))]=false;expected.pending=-1;n+=1
			"gate_defer":expected.pending=int(fx.from);n+=1
	return n
func attempt(target:Array[int],kind:String,capture:bool)->bool:
	var b:BS=app.battle
	if not ck(is_instance_valid(b) and b.stage.id==91 and b.stage.has("gate_routes") and b.mode==BS.Mode.SETUP,"actual authored M91 preview; Start separate"):return false
	var label:="M91-"+kind+"-"+str(attempt_count)
	setup_geometry(b,label+"-initial")
	if capture:await take(label+"-initial")
	if not await layout(b,target,label):return false
	if capture:await take(label+"-arranged")
	var pre:=snapshot();var pre_hash:=savehash()
	if kind=="first":
		ck(not app.player.claim_stage(91,b.sim).ok and snapshot()==pre and not b.sim.gate_receipt_consumed(),"native preview cannot settle first receipt")
	app._on_fight_finished({"outcome":"won","reason":"elimination","ticks":1},91)
	ck(snapshot()==pre and savehash()==pre_hash,"unlaunched fabricated host callback denied before state or save")
	var before:Dictionary=app.player.state.duplicate(true)
	var old_battles:int=app.state.battles
	var replay_before:int=app.player.refresh_day().replays
	if not ck(is_instance_valid(b.start_button) and b.start_button.is_visible_in_tree() and not b.start_button.disabled,"actual Start button ready"):return false
	mark(b.start_button,label+"-start")
	b.start_button.pressed.emit()
	b.set_process(false)
	await waitframes(5)
	if not ck(b.mode==BS.Mode.FIGHT and b.sim.gate_launch_valid() and app._restoration_launch==b.sim and app.state.formation==target,"actual Start captured canonical native launch and formation only now"):return false
	var started:=snapshot()
	app._on_fight_finished(b.sim.result(),91)
	ck(snapshot()==started and not b.sim.gate_receipt_consumed(),"unfinished actual host callback denied")
	if prior!=null:
		app._on_fight_finished(prior.result(),91)
		ck(snapshot()==started and not b.sim.gate_receipt_consumed(),"prior actual stale callback cannot settle launched proof")
	var expected:=b.sim.gate_state()
	var serial:int=b.board.gate_view.serial
	var shown:=0;var iter:=0;var gate_events:=0
	var captured:Dictionary={}
	var paused_test:=false
	while b.mode!=BS.Mode.RESULT and iter<20000:
		b._process(0.025);iter+=1
		var played:int=b._seen_events-b._queue.size()
		for i:int in range(shown,played):
			var ev:Dictionary=b.sim.events[i]
			var add:=update_prefix(expected,ev);gate_events+=add
			if capture and add>0:
				for fx:Dictionary in ev.effects:
					if String(fx.kind).begins_with("gate_") and not captured.has(fx.kind):
						captured[fx.kind]=true
		shown=played
		if not view_ok(b,expected,label+" dispatched prefix "+str(played)):return false
		ck(b.board.gate_view.serial==serial+gate_events,"one observer serial per actual dispatched gate effect")
		if capture and not paused_test and played>=4:
			paused_test=true
			await take(label+"-live")
			if not await press(b.pause_button,label+"-pause"):return false
			var t:=b.sim.tick;var se:=b.board.gate_view.serial;var q:=b._queue.size()
			for k:int in 20:b._process(0.05)
			ck(b.sim.tick==t and b.board.gate_view.serial==se and b._queue.size()==q,"pause does not consume future actor/tick/gate")
			await take(label+"-paused")
			if not await press(b.pause_button,label+"-resume"):return false
			if not await press(b.speed_buttons[2],label+"-2x"):return false
		if capture and gate_events>0 and not captured.has("first_frame"):
			captured.first_frame=true;await take(label+"-first-gate-event")
			if not await press(b.speed_buttons[4],label+"-4x"):return false
		if capture and expected.pending>=0 and not captured.has("pending_frame"):
			captured.pending_frame=true;await take(label+"-pending-open")
	if not ck(b.mode==BS.Mode.RESULT and b.sim.restoration_finished() and b.sim.outcome==("lost" if kind=="loss" else "won"),"actual genuine natural terminal and result panel "+label):return false
	ck(b.board.gate_view.state()==b.sim.gate_state() and not b.board.gate_view.fault and b._queue.is_empty(),"terminal gate observer exact after actual queue drained")
	var receipt_rice:int=app.player.state.rice-before.rice;var receipt_stone:int=app.player.state.stone-before.stone
	ck(b.sim.gate_receipt_consumed() and app.state.battles==old_battles+1 and app._restoration_launch==null,"one actual native gate terminal and battle counter")
	if kind=="first":
		ck(app.player.state.claimed==91 and receipt_rice==1920 and receipt_stone==10 and app.player.state.seen.has("epilogue:bua-com-chung") and not app.player.state.seen.has("epilogue:loi-xom-mo-lai"),"one actual first M91 receipt & pending ending")
	elif kind=="loss":
		ck(app.player.state.claimed==90 and receipt_rice==0 and receipt_stone==0 and b.sim.tick==123 and b.sim.result().units_left==0 and not app.player.state.seen.has("epilogue:loi-xom-mo-lai"),"genuine legal five-dog ungeared loss, no claim or reward")
	elif kind=="replay":
		ck(app.player.state.claimed==91 and receipt_rice==576 and receipt_stone==3 and int(app.player.refresh_day().replays)==replay_before+1,"fresh actual replay quota and exact wallet")
	else:
		ck(app.player.state.claimed==91 and receipt_rice==0 and receipt_stone==0 and int(app.player.refresh_day().replays)==replay_before,"real terminal cap consumes without pay")
	ck(app.player.state.dogs==before.dogs and app.player.state.team==before.team and app.player.state.shards==before.shards and app.player.state.bag==before.bag,"all old roster, gear, inventory, shards intact")
	var after:=snapshot();var hash:=savehash()
	app._on_fight_finished(b.sim.result(),91)
	ck(snapshot()==after and savehash()==hash and not app.player.replay_reward(91,b.sim).ok and snapshot()==after,"duplicate terminal host and direct player receipts mutation-free")
	prior=b.sim
	var row:Dictionary={"kind":kind,"formation":target,"result":b.sim.result(),"gate_state":b.sim.gate_state(),"gate_events":gate_events,"rice":receipt_rice,"stone":receipt_stone,"replays":int(app.player.refresh_day().replays),"save_sha":hash}
	rows.append(row)
	if kind=="first":ck(DirAccess.copy_absolute(output.path_join("save.json"),output.path_join("after-91.json"))==OK,"actual earned new native M91 v5 file")
	if capture:await take(label+"-result")
	attempt_count+=1
	return await press(b.result_panel.home_button,label+"-result-home",capture)
func story_cold()->bool:
	if not ck(app.screen_name=="reward" and app.player.frontier_story_pending() and app.max_open_stage()==90 and app.player.state.claimed==90,"actual old unread M90 cold story gate"):return false
	var h:=savehash()
	await take("M90-cold-unread")
	app.open_stage(91);ck(app.screen_name=="reward" and app.battle==null,"actual host direct M91 remains closed before story ack")
	ck(savehash()==h,"unread entry rejection no save")
	if not await press(app.screen.primary_button,"M90-cold-ack"):return false
	ck(app.screen_name=="home" and app.max_open_stage()==91 and app.player.state.seen.has("epilogue:bua-com-chung"),"actual cold M90 epilogue_only ack returns Yard and optional91 opens")
	await take("M90-cold-ack-yard")
	return failures==0
func failed_story_ack()->bool:
	var h:=savehash()
	ck(app.screen_name=="reward" and app.max_open_stage()==90,"actual unread old fixture for blocked save")
	app.store.blocked_file=SaveStore.MAIN
	if not await press(app.screen.primary_button,"M90-failed-save-ack"):return false
	ck(app.unsaved!="" and app.max_open_stage()==90 and savehash()==h,"actual failed M90 acknowledgement cannot open M91 or overwrite old save")
	app.open_stage(91);ck(app.battle==null and app.screen_name=="reward","actual host remains locked until successful retry")
	await take("M90-ack-save-failed")
	app.store.blocked_file=""
	if not await press(app.screen.primary_button,"M90-retry-save"):return false
	ck(app.unsaved=="" and app.max_open_stage()==91 and app.player.state.seen.has("epilogue:bua-com-chung"),"actual legitimate save retry unlocks optional M91 only after persistence")
	var cold:=SaveStore.new(output).load_state();ck(cold.player.seen.has("epilogue:bua-com-chung") and cold.player.claimed==90,"actual cold persisted M90 ack")
	return failures==0
func run_route()->bool:
	if args.size()<4 or not args[0].begins_with("/tmp/overdogs-c16-qa-native-") or not FileAccess.file_exists(args[1]) or args[2] not in ["unread","read","fail-ack","loss-recover"]:return false
	output=args[0];visual=args[3]=="framebuffer"
	root.size=Vector2i(320,568) if args.size()<6 or args[5]!="large" else Vector2i(412,915)
	DirAccess.make_dir_recursive_absolute(output)
	var seedsha:=FileAccess.get_sha256(args[1])
	if DirAccess.copy_absolute(args[1],output.path_join("save.json"))!=OK:return false
	if args[2]=="loss-recover":
		# Authentic historical P0 read fixture; ordinary owned equip action only.
		var ss:=SaveStore.new(output)
		var s:=ss.load_state()
		var p:=Player.new(s.player,func()->String:return DAY)
		var rice:int=p.state.rice;var stone:int=p.state.stone
		for id:String in p.state.team:
			for slot:String in ["band","collar","paws","vest"]:
				ck(p.equip(id,slot,"").ok,"actual ordinary unequip "+id+" "+slot)
		ck(p.state.rice==rice and p.state.stone==stone and p.state.team==["vang","muc","milo","bap","lap"],"legal unchanged ordered five-dog wallet/team")
		ck(JSON.stringify(p.squad_for_stage(91)).sha256_text()=="fb312d65dc0e8b5c176d14f0ea71d0dc8d5a10f0d212b6922a6f9676b32ac868","exact Advisor natural low-gear old squad receipt")
		ck(ss.save_state(s)==OK,"actual legal old v5 fixture saved by real SaveStore")
		ck(DirAccess.copy_absolute(output.path_join("save.json"),output.path_join("low-gear-source.json"))==OK,"actual legal low-gear old fixture for Web")
	if args.size()>=5 and args[4]=="en":
		OdLocale.preference_path=output.path_join("locale.cfg")
		if not ck(OdLocale.change("en")==OK,"isolated native English preference"):return false
	app=MAIN.instantiate();app.save_directory=output;app.playtest_enabled=false;app.today=func()->String:return DAY
	root.add_child(app);await waitframes(10)
	ck(GameData.stage_count()==91 and GameData.stage(92).is_empty() and app.player.state.claimed==90 and app.player.owns_dom(),"exact old earned M90 v5 and singleton candidate")
	if args[2]=="fail-ack":return await failed_story_ack()
	if args[2]=="unread":
		if not await story_cold():return false
	else:
		ck(app.screen_name=="home" and not app.player.frontier_story_pending() and app.max_open_stage()==91,"actual read old M90 cold Yard, no repeated story")
	if not ck(app.screen_name=="home","Yard before optional M91"):return false
	var text_expected:="Chơi lại màn 90" if OdLocale.language=="vi" else "Replay stage 90"
	ck(app.screen.primary_button.text==text_expected,"Yard primary remains replay90 (not auto91) actual wording")
	await take("M90-yard-replay90")
	if not await press(app.screen.primary_button,"M90-yard-replay90-button"):return false
	ck(app.battle!=null and app.battle.stage.id==90 and app.battle.mode==BS.Mode.SETUP,"actual Yard primary opens old90 not optional91")
	await take("M90-replay90-setup")
	if not await press(app.battle.back_button,"M90-back-from-preview"):return false
	if app.screen_name=="map":
		if not await press(app.screen.back_button,"M90-map-back-to-yard"):return false
	if not ck(app.screen_name=="home" and app.player.state.claimed==90,"return Yard before optional first win remains old90"):return false
	if not await map91_from_yard("optional-entry"):return false
	ck(DirAccess.copy_absolute(output.path_join("save.json"),output.path_join("before-91.json"))==OK,"exact actual pre-M91 eligible old native v5 file")
	var first_form:Array[int]=LEFT if app.player.state.team==["vang","muc","milo","bap","lap"] else DEFAULT
	if args[2]=="loss-recover":
		if not await attempt(LEFT,"loss",true):return false
		ck(app.screen_name=="home" and app.player.state.claimed==90,"actual after loss returns old Yard, M91 still unclaimed")
		await take("M91-loss-yard-retry")
		if not await map91_from_yard("loss-retry-entry"):return false
		ck(app.battle.formation==LEFT,"actual persisted prior failed formation stays exact")
		first_form=RIGHT
	if not await attempt(first_form,"first",true):return false
	if args[2]=="loss-recover":
		ck(rows.size()==2 and int(rows[1].result.ticks)==114 and rows[1].result.units_left==4,"one actual Lạp15→19 relocation wins exact114t/4 without gear change")
	if not ck(app.screen_name=="home","actual Yard after new first result"):return false
	await take("M91-yard-first-pending")
	if not await press(app.screen.reward_button,"M91-first-receipt"):return false
	if not ck(app.screen_name=="reward","actual new first receipt & ending"):return false
	if app.screen.arrivals.size()>0:
		return ck(false,"new M91 must not recruit another dog")
	await take("M91-ending-receipt")
	var expected_text:="Về bản đồ" if OdLocale.language=="vi" else "Back to map"
	ck(app.screen.primary_button.text==expected_text and app.screen.primary_button.accessibility_name==expected_text,"actual finite M91 receipt Back to map and accessibility")
	var rice:int=app.player.state.rice;var stone:int=app.player.state.stone
	if not await press(app.screen.primary_button,"M91-ending-back-to-map"):return false
	ck(app.screen_name=="map" and app.screen.selected==91 and app.player.state.seen.has("epilogue:loi-xom-mo-lai") and app.player.state.rice==rice and app.player.state.stone==stone,"actual M91 final acknowledgment selects M91 map and no double pay")
	ck(DirAccess.copy_absolute(output.path_join("save.json"),output.path_join("acknowledged-91.json"))==OK,"actual acknowledged M91 v5")
	await take("M91-ack-map91")
	# Old M90 still explicitly replayable; verify map tab/marker before returning.
	var old_tab:=find_tab(15)
	if not await press(old_tab,"M91-M90-tab-preserved"):return false
	ck(app.screen.stage_buttons.has(90),"old M90 marker remains")
	if not await press(app.screen.stage_buttons[90],"M91-M90-marker-preserved"):return false
	ck(app.screen.selected==90 and not app.screen.fight_button.disabled,"old M90 remains replayable after optional ending")
	if not await press(app.screen.back_button,"M91-map-back-yard"):return false
	ck(app.screen_name=="home" and app.player.state.claimed==91,"Yard after optional ending")
	var max_replays:int=10 if args[2]=="unread" else 0 if args[2]=="loss-recover" else 1
	for i:int in range(max_replays):
		if not await press(app.screen.primary_button,"M91-replay-launch-"+str(i),i==0):return false
		var form:Array[int]=RIGHT if app.player.state.team==["vang","muc","milo","bap","lap"] else DEFAULT
		if not await attempt(form,"replay",i==0):return false
	if max_replays==10:
		if not await press(app.screen.primary_button,"M91-cap-launch"):return false
		if not await attempt(first_form,"cap",false):return false
	var cold:=SaveStore.new(output).load_state()
	ck(cold.player==app.player.state and cold.player.claimed==91 and cold.player.seen.has("epilogue:loi-xom-mo-lai"),"cold actual v5 save equals final live player")
	await take("M91-cold-final-state")
	ck(FileAccess.get_sha256(args[1])==seedsha,"original historical fixture immutable")
	return failures==0
func rail()->void:
	var ok:=await run_route()
	if is_instance_valid(app):
		app._music.stop();app._sound.stop();app.queue_free()
	await create_timer(0.7).timeout
	await waitframes(10)
	if not output.is_empty():
		for name:String in ["native-frames","geometry","route-results"]:
			var f:=FileAccess.open(output.path_join(name+".json"),FileAccess.WRITE)
			if f!=null:f.store_string(JSON.stringify(captures if name=="native-frames" else geom if name=="geometry" else rows)+"\n");f.close()
	print("%s C16_AUTHORED_ACTUAL_ROUTE checks=%d failures=%d attempts=%d frames=%d"%["PASS" if ok and failures==0 else "FAIL",checks,failures,attempt_count,captures.size()])
	quit(0 if ok and failures==0 else 1)
