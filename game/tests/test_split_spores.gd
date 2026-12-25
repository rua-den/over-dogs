extends SceneTree
## Actual first split stage and isolated legal-cell/caster-turn controls.
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL split/spores: ",why)
func dog(id:String)->Dictionary:
	return {"id":id,"hp":300,"power_m":10000,"speed":1,"range":6,"armor_pm":1000,"skill":{},"skill_pm":1000,"set4":"","start_gauge":0}
func turn(b:DogBattle,actor:int)->Dictionary:
	for u in b.units:u.gauge=1000 if u.id==actor else 0
	b.step();return b.events.back()
func spawns(e:Dictionary)->Array:
	return e.effects.filter(func(effect:Dictionary)->bool:return effect.kind=="spawn")
func controlled()->Dictionary:
	return {"id":"split","goal":"eliminate","foes":[{"id":"parent","cell":7,"hp":300,"power":10,"speed":1,"range":6,"pattern":"near"},{"id":"other","cell":4,"hp":300,"power":10,"speed":1,"range":6,"pattern":"near"}],"split_actor":"parent","split_rule":{"foe":"child","template":{"id":"child","hp":50,"power":5,"speed":1,"range":1,"pattern":"near"},"candidate_cells":[11,13],"max_count":1,"warn_actor_turn":2}}
func prepare(b:DogBattle,actor:int)->Dictionary:
	ck(turn(b,actor).kind=="attack","first own turn ordinary")
	var warn:=turn(b,actor)
	ck(warn.kind=="split_warn" and warn.effects.size()==1 and int(warn.effects[0].to)==1 and b.units[actor].split_armed,"second own turn warns only")
	return warn
func geometry()->void:
	var stage:=controlled()
	var dogs:Array[Dictionary]=[dog("a"),dog("b"),dog("c")]
	var pos:Array[int]=[15,16,19]
	var b:=DogBattle.create(stage,pos,dogs,1000)
	var warn:=prepare(b,3)
	b._move(b.units[0],11,"move")
	var release:=turn(b,3);var born:=spawns(release)
	ck(release.kind=="split_release" and release.tick>warn.tick and not b.units[3].split_armed and b.units[3].split_used,"next own turn clears and consumes once")
	ck(born.size()==1 and int(born[0].to)==13 and b.units.size()==6 and b.units[5].roster_id=="child","occupied first candidate skipped, only second authored cell")
	ck(not b.units[5].split_caster and b.units[5].gauge==0,"recruit cannot split or receive phantom same-tick gauge")
	for k in 6:ck(turn(b,3).kind not in ["split_warn","split_release"],"no repeat")
	var all:=DogBattle.create(stage,pos,dogs,1000);prepare(all,3)
	all._move(all.units[0],11,"move");all._move(all.units[1],13,"move")
	var full:=turn(all,3)
	ck(full.kind=="split_release" and spawns(full).is_empty() and all.units[3].split_used,"full cells consume even no recruits")
	all._move(all.units[0],15,"move");all._move(all.units[1],16,"move")
	for k in 5:ck(turn(all,3).kind not in ["split_warn","split_release"],"no retry after cells become free")
	var wall:=stage.duplicate(true);wall.blocked_cells=[11]
	var blocked:=DogBattle.create(wall,pos,dogs,1000);prepare(blocked,3)
	blocked._move(blocked.units[0],13,"move")
	ck(spawns(turn(blocked,3)).is_empty(),"blocked plus occupied cells release empty")
	var moved:=DogBattle.create(stage,pos,dogs,1000);moved._move(moved.units[0],11,"move");prepare(moved,3)
	moved._move(moved.units[0],15,"move")
	ck(int(spawns(turn(moved,3))[0].to)==11,"authored occupied-at-warn cell becomes available at release")
	var dead:=DogBattle.create(stage,pos,dogs,1000);prepare(dead,3);dead._remove_fallen(dead.units[3]);dead.units[3].hp=0
	var count:=dead.events.size()
	for u in dead.units:u.gauge=1000 if u.id==3 else 0
	dead.step();ck(dead.outcome=="" and dead.events.size()==count and dead.units.size()==5,"dead parent no ghost split while other foe alive")
	for cells:Variant in [[],[11,11],[-1,13],[11,15],"11"]:
		var bad:=stage.duplicate(true);bad.split_rule.candidate_cells=cells
		ck(not DogBattle.check(bad,pos,dogs,1000).is_empty(),"invalid fixed cells rejected")
	for cap:Variant in [0,3,1.5]:
		var bad:=stage.duplicate(true);bad.split_rule.max_count=cap
		ck(not DogBattle.check(bad,pos,dogs,1000).is_empty(),"invalid bounded count")
	var invalid:=stage.duplicate(true);invalid.split_rule.foe="parent"
	ck(not DogBattle.check(invalid,pos,dogs,1000).is_empty(),"recursive parent rejected")
	invalid=stage.duplicate(true);invalid.split_rule.template.id="wrong"
	ck(not DogBattle.check(invalid,pos,dogs,1000).is_empty(),"wrong reserve template rejected")
	invalid=stage.duplicate(true);invalid.mirror_actor="parent";invalid.mirror_initial_side=-1
	ck(not DogBattle.check(invalid,pos,dogs,1000).is_empty(),"ordinary stage cannot combine mirror and split")
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,76):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical prior reward %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	geometry()
	var p:=fixture();ck(GameData.validate().is_empty(),"schema")
	var s:=Progression.stage_for_battle(76);var sq:=p.squad_for_stage(76);var pm:=Progression.foe_pm(76)
	ck(s.name=="Vườn bào tử" and GameData.stage(76).chapter==12 and GameData.stage(76).get("boss")==false,"authored final region first normal stage")
	var f:Array[int]=[16,18,15,25,29]
	var b:=DogBattle.create(s,f,sq,pm);b.run()
	ck(b.outcome=="won","earned-budget formation wins")
	var warns:=0;var releases:=0;var born:=0;var warned:=false
	for e:Dictionary in b.events:
		if e.kind=="split_warn":
			ck(not warned and spawns(e).is_empty(),"actual warn no hatch");warned=true;warns+=1
		if e.kind=="split_release":
			ck(warned,"actual release previously warned");warned=false;releases+=1
			for spawn:Dictionary in spawns(e):
				born+=1;ck(int(spawn.to) in s.split_rule.candidate_cells,"actual hatch within fixed warning")
	ck(warns==1 and releases==1 and born==1,"one real split in authored stage")
	var off:=s.duplicate(true);off.erase("split_actor");off.erase("split_rule")
	var control:=DogBattle.create(off,f,sq,pm);control.run()
	ck(control.events!=b.events and control.result()!=b.result(),"split-off whole cadence changes real result/stat trace")
	print("SPORES76 result=",b.outcome," ticks=",b.tick," warns=",warns," releases=",releases," born=",born," disabled_ticks=",control.tick)
	root.size=Vector2i(390,844)
	var host:=Control.new();root.add_child(host);host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var saved_volume:=Sfx.volume;Sfx.volume=0.0
	for speed:int in [1,2,4]:
		var page:=Screen.new();host.add_child(page);page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.build(s,f,sq,pm,speed,host)
		for i in 4:await process_frame
		page.finish_loading()
		for i in 3:await process_frame
		page.set_process(false)
		ck(page.board.split_marker_cells()==s.split_rule.candidate_cells and page.board.danger_cells().is_empty(),"setup fixed candidate marks separate from damage")
		page.start_button.pressed.emit();page.skip_intro();page.set_speed(speed)
		var token=page.board.tokens[sq.size()]
		var seen:=false;var cleared:=false;var child_seen:=false
		for frame:int in 8400:
			if page.mode==Screen.Mode.RESULT:break
			page._process(.125)
			if token.shown_hp>0 and token.shown_split_armed and not seen:
				ck(page.board.split_warning_cells()==s.split_rule.candidate_cells and page.board.danger_cells().is_empty(),"active fixed hatch marks")
				seen=true
			if seen and token.shown_split_used and page.board.split_marker_cells().is_empty():cleared=true
			if page.board.tokens.size()>sq.size()+s.foes.size():child_seen=true
		ck(seen and cleared and child_seen and page.board.split_marker_cells().is_empty(),"real warning/clear/reinforcement token; no terminal markers")
		ck(page.mode==Screen.Mode.RESULT and page.sim.result()==b.result() and page.sim.events==b.events and page.board.mismatch()=="","exact native speed replay")
		print("SPORES76_UI speed=",speed," ticks=",b.tick," born=",born," result=",b.outcome," mismatch=",page.board.mismatch())
		host.remove_child(page);page.free();await process_frame
	var reward:=p.claim_stage(76)
	ck(reward.ok and reward.reward.rice==1620 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={} and reward.reward.dog=="","actual reward no phantom item")
	ck(not p.claim_stage(76).ok,"no duplicate")
	var re:=p.replay_reward(76);ck(re.ok and re.reward=={"rice":486,"stone":3},"exact 30% replay")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s split/spores %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
