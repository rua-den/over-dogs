extends SceneTree
## Actual ordinary native MainScene, Map→BattleScreen→receipt via UI handlers.
## Synthetic test-only legacy fixture files; no authored data or battle mutation.
const MAIN:=preload("res://ui/main.tscn")
const BS:=preload("res://ui/battle_screen.gd")
const DAY:="2026-12-27"
const DEFAULT:=[22,16,18,25,29]
const BAD:=[15,17,16,25,21]
const GOOD:=[29,17,16,25,21]
var app:Control
var checks:int=0
var failures:int=0
var output:String=""
var visual:bool=false
var prior:DogBattle
var captures:Array=[]
var attempt_count:int=0
var args:=OS.get_cmdline_user_args()
func _initialize()->void:call_deferred("rail")
func waitframes(n:int=4)->void:
	for i:int in n:await process_frame
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("ROUTE_FAIL ",msg)
	return ok
func push(node:Button,label:String)->bool:
	if not ck(is_instance_valid(node) and node.is_inside_tree() and node.is_visible_in_tree() and not node.disabled,label):return false
	node.pressed.emit()
	await waitframes()
	return true
func take(label:String)->void:
	if not visual:return
	await waitframes(2)
	var im:=root.get_texture().get_image()
	if not ck(im!=null and not im.is_empty() and im.get_size()==Vector2i(root.size),"actual viewport framebuffer "+label):return
	var p:=output.path_join(label+".png")
	ck(im.save_png(p)==OK,"actual PNG "+label)
	captures.append({"file":p.get_file(),"sha256":FileAccess.get_sha256(p),"width":im.get_width(),"height":im.get_height()})
func snapshot_bytes()->PackedByteArray:return var_to_bytes(app.state)
func file_hash()->String:return FileAccess.get_sha256(output.path_join("save.json"))
func rail()->void:
	var ok:=await test_route()
	if is_instance_valid(app):
		app._music.stop();app._sound.stop();app.queue_free()
	await create_timer(0.7).timeout
	await waitframes(15)
	if not output.is_empty():
		var f:=FileAccess.open(output.path_join("native-frames.json"),FileAccess.WRITE)
		if f!=null:f.store_string(JSON.stringify(captures)+"\n");f.close()
	print("%s C15_ACTUAL_ROUTE_QA checks=%d failures=%d attempts=%d frames=%d"%["PASS" if ok and failures==0 else "FAIL",checks,failures,attempt_count,captures.size()])
	quit(0 if ok and failures==0 else 1)
func selected_stage(n:int)->bool:
	if app.screen_name=="home":
		if not await push(app.screen.map_button,"visible home Map"):return false
	if not ck(app.screen_name=="map","actual Map screen"):return false
	if app.screen.selected!=n:
		var chap:int=GameData.stage(n).chapter
		for tab:Button in app.screen.chapter_buttons:
			if int(tab.get_meta("chapter_id"))==chap:
				if not await push(tab,"actual chapter tab"):return false
		if not ck(app.screen.stage_buttons.has(n),"stage marker exists M"+str(n)):return false
		if not await push(app.screen.stage_buttons[n],"enabled M"+str(n)+" map marker"):return false
	if not ck(app.screen.selected==n,"correct stage selected M"+str(n)):return false
	if attempt_count<5:await take("M%d-map-%02d"%[n,attempt_count])
	return await push(app.screen.fight_button,"actual Fight CTA M"+str(n))
func layout(b:BS,target:Array)->bool:
	if not ck(b.formation.size()==target.size(),"actual setup same owned squad count"):return false
	for i:int in target.size():
		if b.formation[i]==target[i]:continue
		var old:int=b.formation[i]
		b.tap_cell(old)
		b.tap_cell(int(target[i]))
		await waitframes(2)
		if b.formation[i]!=target[i]:return ck(false,"actual board placement/swaps failed at index"+str(i))
	return ck(b.formation==target and not b.start_button.disabled,"desired legal layout via real board handler")
func ack(label:String)->bool:
	if app.screen_name=="home":
		if not await push(app.screen.reward_button,"visible pending reward "+label):return false
	if not ck(app.screen_name=="reward","actual pending reward scene "+label):return false
	await take("story-"+label+"-actual")
	if app.screen.arrivals.size()>0:
		if not await push(app.screen.skip_button,"actual pending arrival/story dismissal "+label):return false
	if app.screen_name=="reward":
		await take("story-"+label+"-after-old-owners")
		if label=="M90":
			var primary:Button=app.screen.primary_button
			var expected_text:="Về bản đồ" if OdLocale.language=="vi" else "Back to map"
			if not ck(is_instance_valid(primary) and primary.text==expected_text and primary.tooltip_text==expected_text and primary.accessibility_name==expected_text,"M90 final map label, tooltip and accessible name"):return false
			var rice:int=app.player.state.rice;var stone:int=app.player.state.stone;var battles:int=app.state.battles
			var shards:Dictionary=app.player.state.shards.duplicate(true)
			await take("M90-final-primary-map-label")
			if not await push(primary,"actual final receipt primary Back to map"):return false
			if not ck(app.screen_name=="map" and app.screen.selected==90 and app.player.state.claimed==90 and app.player.state.seen.has("epilogue:bua-com-chung"),"real M90 final reward acknowledgment returns selected Map M90"):return false
			ck(app.player.state.rice==rice and app.player.state.stone==stone and app.state.battles==battles and app.player.state.shards==shards,"final Map acknowledgement pays nothing twice")
			await take("M90-final-acknowledged-map")
			return failures==0
		if not await push(app.screen.home_button,"actual acknowledge reward"+label):return false
	await take("yard-ack-"+label)
	return ck(app.screen_name=="home","reopened actual Yard "+label)
func private_proof_guards(n:int,b:BS)->bool:
	var state:=snapshot_bytes();var h:=file_hash()
	ck(not app.player.claim_stage(n).ok and snapshot_bytes()==state,"no proof denied without mutation before actual start")
	if prior!=null:ck(not app.player.claim_stage(n,prior).ok and snapshot_bytes()==state,"unrelated previous actual proof denied")
	var f:Array[int]=[];f.assign(b.formation)
	var forged:=DogBattle.create(b.stage.duplicate(true),f,b.squad.duplicate(true),b.foe_pm)
	if not ck(forged!=null,"valid detached test object for forged terminal negative"):return false
	# Deliberate invalid boundary: neither sim step nor terminal action occurred;
	# changing public summary scalars must not pass native receipt verification.
	forged.outcome="won";forged.reason="supplies_secured";forged.tick=1
	ck(not app.player.claim_stage(n,forged).ok and not forged.supply_receipt_consumed() and snapshot_bytes()==state,"forged undecided battle cannot claim or consume")
	app._on_fight_finished({"outcome":"won","reason":"supplies_secured","ticks":1,"supply":{"intact":3,"required":2,"stolen_cells":[]}},n)
	ck(snapshot_bytes()==state and file_hash()==h,"unlaunched fabricated callback no receipt/battle/save")
	return failures==0
func attempt(n:int,target:Array,kind:String,detail:Dictionary={})->bool:
	if not await selected_stage(n):return false
	var b:BS=app.battle
	if not ck(is_instance_valid(b) and b.stage.id==n and b.stage.goal=="supply_guard","actual C15 supplied setup"):return false
	if not ck(b.sim!=null and not b.start_button.disabled and DogBattle.check(b.stage,b.formation,b.squad,b.foe_pm).is_empty(),"genuine old saved formation adapted to valid supply setup before any user click"):return false
	var centers:Array=[]
	for cell:int in range(15,30):
		var global_pos:Vector2=b.board.get_global_transform()*b.board.centre(cell)
		centers.append([cell,roundi(global_pos.x),roundi(global_pos.y)])
	print("SETUP_GEOMETRY ",JSON.stringify({"stage":n,"initial":b.formation,"width":root.size.x,"height":root.size.y,"centers":centers}))
	if not await layout(b,target):return false
	# Exercise a real blocked crate tap while one dog selected; the dog must
	# remain in place and valid setup cannot be hidden/invalidated.
	var old_form:=b.formation.duplicate()
	b.tap_cell(b.formation[0]);b.tap_cell(20);await waitframes(2)
	if not ck(b.formation==old_form and b.sim!=null and not b.start_button.disabled,"actual blocked store tap preserves setup"):return false
	# Deselect if the ignored crate tap left selection; toggling cannot move it.
	if b._selected>=0:b.tap_cell(b.formation[b._selected])
	if attempt_count<6:await take("M%d-setup-%02d"%[n,attempt_count])
	if kind in ["first","loss"] and not private_proof_guards(n,b):return false
	var old_claim:int=app.player.state.claimed
	var old_rice:int=app.player.state.rice;var old_stone:int=app.player.state.stone
	var old_shards:Dictionary=app.player.state.shards.duplicate(true)
	var old_roster:Dictionary=app.player.state.dogs.duplicate(true)
	var old_team:Array=app.player.state.team.duplicate()
	var old_battles:int=app.state.battles
	var old_focus:String=app.player.state.focus
	var old_record:Dictionary=app.player.refresh_day()
	var replay_before:int=int(old_record.get("replays",0))
	if not await push(b.start_button,"actual Start on legal setup"):return false
	b.set_process(false)
	var before_launch:=snapshot_bytes()
	# A launched but unfinished native proof and arbitrary result must still
	# not settle the real session or increment battles before an actual result.
	app._on_fight_finished(b.sim.result(),n)
	if not ck(snapshot_bytes()==before_launch and not b.sim.supply_receipt_consumed(),"unfinished actual launched result rejected and not consumed"):return false
	var iter:=0
	var shown_count:int=0
	var markers:Dictionary={}
	while b.mode!=BS.Mode.RESULT and iter<16000:
		b._process(0.025);iter+=1
		if visual and attempt_count<6:
			var played_count:int=b._seen_events-b._queue.size()
			var seen_kind:=""
			for i:int in range(shown_count,played_count):
				var ev:Dictionary=b.sim.events[i]
				for fx:Dictionary in ev.effects:
					if fx.kind in ["supply_warn","supply_steal","supply_cancel"] and not markers.has(fx.kind):
						seen_kind=String(fx.kind);markers[fx.kind]=true
			shown_count=played_count
			if not seen_kind.is_empty():await take("M%d-%s-played-%02d"%[n,seen_kind,attempt_count])
			if iter==20:await take("M%d-live-%02d"%[n,attempt_count])
	if not ck(b.mode==BS.Mode.RESULT and b.sim!=null and b.sim.restoration_finished(),"genuine actual terminal sim & visible result M%d"%n):return false
	var res:=b.sim.result()
	var got_rice:int=app.player.state.rice-old_rice;var got_stone:int=app.player.state.stone-old_stone
	var expected_rice:int=100+20*n
	var should_win:bool=kind!="loss"
	ck(b.sim.outcome==("won" if should_win else "lost"),"natural expected route outcome "+kind)
	ck(res.has("supply") and app.state.battles==old_battles+1 and b.sim.supply_receipt_consumed(),"one real terminal result/battle only, native proof consumed")
	if kind=="first":
		ck(b.sim.reason=="supplies_secured" and res.supply.intact>=2 and app.player.state.claimed==n and got_rice==expected_rice and got_stone==10,"exact first clear rice/stone/progress M"+str(n))
		var shard_delta:=old_shards.duplicate(true)
		if n==90:
			shard_delta[old_focus]=int(shard_delta.get(old_focus,0))+10
			shard_delta["vang"]=int(shard_delta.get("vang",0))+15
		ck(app.player.state.shards==shard_delta,"canonical M90 focus+Vàng shards only")
	elif kind=="loss":
		ck(b.sim.reason=="supplies_lost" and res.supply.intact<2 and app.player.state.claimed==old_claim and got_rice==0 and got_stone==0,"actual two-store loss pays no claim/currency")
		ck(app.player.state.shards==old_shards,"loss no shards")
	elif kind=="replay":
		ck(app.player.state.claimed==old_claim and got_rice==floori((expected_rice*300+500)/1000.0) and got_stone==3,"canonical replay partial rice+3 stone, no first clear")
		ck(int(app.player.refresh_day().replays)==replay_before+1 and app.player.state.shards==old_shards,"real one replay quota only, no shards")
	elif kind=="cap":
		ck(app.player.state.claimed==old_claim and got_rice==0 and got_stone==0 and int(app.player.refresh_day().replays)==replay_before and app.player.state.shards==old_shards,"real win at cap pays no additional currency")
	ck(app.player.state.dogs==old_roster and app.player.state.team==old_team and app.player.owns_dom(),"all original dog/gear/team unchanged")
	for k:String in detail:
		ck(res.get(k)==detail[k] if k!="intact" else res.supply.intact==detail[k],"specific actual witness "+k)
	var after:=snapshot_bytes();var saved:=file_hash()
	app._on_fight_finished(b.sim.result(),n)
	ck(snapshot_bytes()==after and file_hash()==saved,"same terminal callback consumed, no second receipt/save")
	if kind=="first" or kind=="loss":
		ck(not app.player.claim_stage(n,b.sim).ok and snapshot_bytes()==after,"already claimed/actual loss direct proof cannot pay twice")
	if kind in ["first","replay","cap"]:
		ck(not app.player.replay_reward(n,b.sim).ok and snapshot_bytes()==after,"consumed same actual win proof cannot earn another replay")
		ck(not app.player.replay_reward(n).ok and snapshot_bytes()==after,"C15 no-proof direct replay denied without quota/wallet mutation")
	prior=b.sim
	attempt_count+=1
	if kind=="first":
		ck(DirAccess.copy_absolute(output.path_join("save.json"),output.path_join("after-%d.json"%n))==OK,"actual earned receipt file M"+str(n))
	if attempt_count<=6:await take("M%d-result-%02d"%[n,attempt_count])
	print("ACTUAL_C15 ",JSON.stringify({"n":n,"kind":kind,"formation":target,"outcome":b.sim.outcome,"reason":b.sim.reason,"ticks":b.sim.tick,"intact":res.supply.intact,"stolen":res.supply.stolen_cells,"rice":got_rice,"stone":got_stone,"claimed":app.player.state.claimed,"save_sha":saved}))
	if not await push(b.result_panel.home_button,"actual Result→Yard"):return false
	return ck(app.screen_name=="home","actual home after result")
func test_route()->bool:
	if args.size()<3 or not args[0].begins_with("/tmp/overdogs-c15-qa-native-") or not FileAccess.file_exists(args[1]) or args[2] not in ["full","loss-recover"]:return false
	output=args[0];visual=args.size()>=4 and args[3]=="framebuffer"
	var input_sha:=FileAccess.get_sha256(args[1])
	root.size=Vector2i(320,568)
	if args.size()>=5 and args[4]=="large":root.size=Vector2i(412,915)
	DirAccess.make_dir_recursive_absolute(output)
	if DirAccess.copy_absolute(args[1],output.path_join("save.json"))!=OK:return false
	if args.size()>=6 and args[5]=="en":
		OdLocale.preference_path=output.path_join("locale.cfg")
		if not ck(OdLocale.change("en")==OK,"isolated actual English language preference"):return false
	app=MAIN.instantiate();app.save_directory=output;app.playtest_enabled=false;app.today=func()->String:return DAY
	root.add_child(app);await waitframes()
	if not ck(GameData.stage_count()==91 and app.player.state.claimed==86 and app.player.owns_dom(),"exact previous M86 owned frontier, 91 authored singleton candidate"):return false
	var pending:bool=not app.player.state.seen.has("epilogue:vuon-den-sang")
	if pending:
		if not ck(app.player.frontier_story_pending() and app.max_open_stage()==86 and app.screen_name=="reward","unread M86 story gate stays closed, genuine cold reward"):return false
		await take("M86-pending-story")
		app.open_stage(87)
		ck(app.screen_name=="reward" and app.battle==null,"actual host direct stage entry refused before acknowledgement")
		if not await ack("M86"):return false
	else:
		if not ck(not app.player.frontier_story_pending() and app.max_open_stage()==87 and app.player.unseen_epilogues().is_empty(),"read M86 has no repeat epilogue and opens M87 immediately"):return false
		if app.screen_name=="reward":
			if not ck(app.player.unseen_stories().size()>0,"old unrelated unread dog stories explain cold reward"):return false
			print("PREEXISTING_OLD_DOG_STORY_GATE_ONLY ",app.player.unseen_stories())
			if not await ack("old-dog-stories-read-M86"):return false
		elif not ck(app.screen_name=="home","old read fixture either actual Yard or unrelated dog stories"):return false
	if not ck(app.max_open_stage()==87 and app.player.state.seen.has("epilogue:vuon-den-sang"),"actual M87 unlock only after acknowledgement"):return false
	ck(DirAccess.copy_absolute(output.path_join("save.json"),output.path_join("before-87.json"))==OK,"exact old M86 active pre-launch save")
	if args[2]=="loss-recover":
		if not ck(app.player.state.team==["milo","muc","vang","bao","dau"],"exact P1 same-power witness"):return false
		if not await attempt(87,BAD,"loss",{"ticks":72,"intact":1}):return false
		if not await attempt(87,GOOD,"first",{"ticks":64,"intact":3}):return false
		ck(FileAccess.get_sha256(args[1])==input_sha,"source prior native fixture immutable")
		return failures==0
	for n:int in range(87,91):
		if not await attempt(n,DEFAULT,"first"):return false
	ck(app.player.state.claimed==90 and not app.player.state.seen.has("epilogue:bua-com-chung"),"actual M90 reward pending story no fake acknowledgement")
	if not await ack("M90"):return false
	ck(app.player.state.seen.has("epilogue:bua-com-chung") and app.max_open_stage()==91,"actual M90 story acknowledged once and optional M91 now unlocked")
	ck(DirAccess.copy_absolute(output.path_join("save.json"),output.path_join("acknowledged-90.json"))==OK,"actual cold read M90 save")
	var day:Dictionary=app.player.refresh_day()
	var allowance:int=int(GameData.economy().replay.per_day)-int(day.replays)
	ck(allowance>=0 and allowance<=10,"known existing replay quota")
	if allowance>0:
		if not await attempt(90,DEFAULT,"replay"):return false
	for i:int in maxi(0,allowance-1):
		if not await attempt(87,DEFAULT,"replay"):return false
	if not await attempt(87,DEFAULT,"cap"):return false
	var cold:=SaveStore.new(output)
	var s:=cold.load_state()
	ck(cold.last_load_status=="ok" and s.player.claimed==90 and s.player==app.state.player,"cold native final state exactly matches persisted wallet/team/story")
	ck(FileAccess.get_sha256(args[1])==input_sha,"original old fixture unmodified")
	return failures==0
