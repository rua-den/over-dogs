extends SceneTree
## Native magnet geometry and actual campaign #73. Budget fixture claims only previous
## canonical rewards; independent Balance/QC owns naturally-played earlier save evidence.
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL magnet/launch: ",why)
func dog(id:String)->Dictionary:
	return {"id":id,"hp":300,"power_m":10000,"speed":1,"range":6,"armor_pm":1000,"skill":{},"skill_pm":1000,"set4":"","start_gauge":0}
func turn(b:DogBattle,actor:int)->Dictionary:
	for u in b.units:u.gauge=1000 if u.id==actor else 0
	b.step();return b.events.back()
func moves(e:Dictionary)->Array:
	return e.effects.filter(func(effect:Dictionary)->bool:return effect.get("source")=="magnet")
func geometry()->void:
	var stage:Dictionary={"id":"magnet","goal":"eliminate","foes":[{"id":"m","cell":7,"hp":300,"power":10,"speed":1,"range":6,"pattern":"near"}],"magnet_actor":"m","magnet_anchor":12,"magnet_radius":2}
	var dogs:Array[Dictionary]=[dog("a"),dog("b"),dog("c"),dog("d"),dog("e")]
	var pos:Array[int]=[15,16,19,22,28]
	var b:=DogBattle.create(stage,pos,dogs,1000)
	b._move(b.units[0],11,"move");b._move(b.units[1],13,"move");b._move(b.units[2],17,"move");b._move(b.units[3],16,"move");b._move(b.units[4],29,"move")
	var warn:=turn(b,5)
	ck(warn.kind=="magnet_warn" and warn.effects.size()==1 and b.units[5].magnet_armed,"warning only arms")
	var release:=turn(b,5);var pulled:=moves(release)
	ck(release.kind=="magnet_release" and release.tick>warn.tick and not b.units[5].magnet_armed,"next actor turn clears warning")
	ck(pulled.size()==1 and pulled[0].unit==0 and pulled[0].from==11 and pulled[0].to==12,"equal-distance tie stable actor id reserves anchor")
	ck(b.units[1].cell==13 and b.units[2].cell==17 and b.units[3].cell==16 and b.units[4].cell==29,"no chain into newly vacant cell; outside safe")
	var fallback:=DogBattle.create(stage,[16,17,25,28,29],dogs,1000)
	turn(fallback,5);var e:=turn(fallback,5);var details:=moves(e)
	ck(details.size()==2 and details[0].unit==1 and details[0].to==12 and details[1].unit==0 and details[1].to==11,"nearer goes first; occupied horizontal falls back vertical without chain")
	var wall:=stage.duplicate(true);wall.blocked_cells=[11]
	var blocked:=DogBattle.create(wall,[16,17,25,28,29],dogs,1000)
	turn(blocked,5);turn(blocked,5)
	ck(blocked.units[0].cell==16,"blocked alternate and originally occupied primary never entered")
	var relocated:=DogBattle.create(stage,[17,19,20,24,29],dogs,1000)
	turn(relocated,5);relocated._move(relocated.units[0],25,"move");relocated._move(relocated.units[1],17,"move")
	turn(relocated,5)
	ck(relocated.units[0].cell==25 and relocated.units[1].cell==12,"actual living occupants sampled at release not warning")
	var empty:=DogBattle.create(stage,[15,19,25,28,29],dogs,1000)
	turn(empty,5);var miss:=turn(empty,5)
	ck(moves(miss).is_empty() and miss.target==-1,"empty affected footprint genuinely misses with no retarget")
	ck(turn(empty,5).kind=="attack","ordinary caster action between pulls")
	var with_other:=stage.duplicate(true);with_other.foes.append({"id":"other","cell":4,"hp":300,"power":10,"speed":1,"range":6,"pattern":"near"})
	var dead:=DogBattle.create(with_other,pos,dogs,1000);turn(dead,5);dead._remove_fallen(dead.units[5]);dead.units[5].hp=0
	var count:=dead.events.size()
	for u in dead.units:u.gauge=1000 if u.id==5 else 0
	dead.step();ck(dead.outcome=="" and dead.events.size()==count,"dead caster never discharges with another foe alive")
	for a:int in [10,12,14]:
		for cell:int in range(30):
			for dest:int in LateTerrain.magnet_steps(cell,a):
				ck(LateTerrain.valid_cell(dest) and LateTerrain.distance(cell,dest)==1 and LateTerrain.distance(dest,a)==LateTerrain.distance(cell,a)-1,"strict one legal step no row wrap")
	for a:Variant in [0,11,30,"12",12.5]:
		var bad:=stage.duplicate(true);bad.magnet_anchor=a
		ck(not DogBattle.check(bad,pos,dogs,1000).is_empty(),"invalid anchor rejected")
	for radius:Variant in [0,1,4,2.5,"2"]:
		var bad:=stage.duplicate(true);bad.magnet_radius=radius
		ck(not DogBattle.check(bad,pos,dogs,1000).is_empty(),"invalid radius rejected")
	var bad:=stage.duplicate(true);bad.magnet_actor="absent"
	ck(not DogBattle.check(bad,pos,dogs,1000).is_empty(),"missing actor rejected")
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,73):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical prior receipt %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	geometry()
	var p:=fixture();ck(GameData.validate().is_empty(),"schema")
	var s:=Progression.stage_for_battle(73);var sq:=p.squad_for_stage(73);var pm:=Progression.foe_pm(73)
	ck(s.name=="Bệ phóng" and GameData.stage(73).chapter==11 and GameData.stage(73).get("boss")==false,"actual initial orbital stage")
	var f:Array[int]=[22,16,18,25,29]
	var b:=DogBattle.create(s,f,sq,pm);b.run();ck(b.outcome=="won","earned-budget layout wins")
	var warns:=0;var releases:=0;var pushes:=0
	for e:Dictionary in b.events:
		if e.kind=="magnet_warn":warns+=1
		elif e.kind=="magnet_release":
			releases+=1
			ck(e.effects.all(func(effect:Dictionary)->bool:return effect.kind in ["magnet_armed","push","focus"]),"non-damaging release")
			for fx:Dictionary in moves(e):
				pushes+=1
				ck(LateTerrain.distance(fx.from,12) in [1,2] and LateTerrain.distance(fx.to,12)==LateTerrain.distance(fx.from,12)-1,"actual inward one-cell displacement")
	ck(warns>=releases and releases>0 and pushes>0,"actual battle pulls")
	var off:=s.duplicate(true);off.erase("magnet_actor");off.erase("magnet_anchor");off.erase("magnet_radius")
	var ctrl:=DogBattle.create(off,f,sq,pm);ctrl.run()
	ck(b.events!=ctrl.events and b.result()!=ctrl.result(),"same inputs no magnet entire cadence alters result/stats")
	print("LAUNCH73 result=",b.outcome," ticks=",b.tick," warns=",warns," releases=",releases," real_pulls=",pushes," disabled_ticks=",ctrl.tick)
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
		var zone:=LateTerrain.magnet_cells(s)
		ck(page.board.magnet_warning_cells()==zone and page.board.danger_cells().is_empty(),"setup shows exact non-damage footprint")
		page.start_button.pressed.emit();page.skip_intro();page.set_speed(speed)
		var armed:=false;var cleared:=false
		var token=page.board.tokens[sq.size()]
		for frame:int in 8400:
			if page.mode==Screen.Mode.RESULT:break
			page._process(.125)
			if token.shown_magnet_armed and token.shown_hp>0 and not armed:
				ck(page.board.magnet_warning_cells()==zone and page.board.danger_cells().is_empty(),"live fixed footprint separate from damage")
				armed=true
			if armed and page.board.magnet_warning_cells().is_empty():cleared=true
		ck(armed and cleared,"actual warning and release at each UI speed")
		ck(page.mode==Screen.Mode.RESULT and page.sim.result()==b.result() and page.sim.events==b.events and page.board.mismatch()=="","native replay exact")
		print("LAUNCH73_UI speed=",speed," ticks=",b.tick," result=",b.outcome," mismatch=",page.board.mismatch())
		host.remove_child(page);page.free();await process_frame
	var reward:=p.claim_stage(73)
	ck(reward.ok and reward.reward.rice==1560 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={} and reward.reward.dog=="","exact reward no phantom tier or new dog")
	ck(not p.claim_stage(73).ok,"duplicate denied")
	var re:=p.replay_reward(73)
	ck(re.ok and re.reward=={"rice":468,"stone":3},"replay exact 30 percent")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s magnet/launch %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
