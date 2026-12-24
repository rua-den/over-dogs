extends SceneTree
## Native wind geometry and actual #67 encounter. Earned-budget fixture via canonical receipts;
## independent QA owns full natural earned-save UI evidence.
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL wind/pass: ",why)
func dog(id:String)->Dictionary:
	return {"id":id,"hp":300,"power_m":10000,"speed":1,"range":6,"armor_pm":1000,"skill":{},"skill_pm":1000,"set4":"","start_gauge":0}
func turn(b:DogBattle,actor:int)->Dictionary:
	for u in b.units:u.gauge=1000 if u.id==actor else 0
	b.step()
	return b.events.back()
func geometry()->void:
	var stage:Dictionary={"id":"wind","goal":"eliminate","foes":[{"id":"wind","cell":7,"hp":300,"power":10,"speed":1,"range":6,"pattern":"near"}],"gust_actor":"wind","gust_pattern":[{"row":3,"direction":1}]}
	var dogs:Array[Dictionary]=[dog("a"),dog("b"),dog("edge"),dog("safe")]
	var pos:Array[int]=[15,16,19,22]
	var b:=DogBattle.create(stage,pos,dogs,1000)
	var warn:=turn(b,4)
	ck(warn.kind=="gust_warn" and warn.effects.size()==1 and int(warn.effects[0].to)==0 and b.units[4].gust_index==0,"warning announces index without damage")
	var release:=turn(b,4)
	ck(release.kind=="gust_release" and release.tick>warn.tick and int(release.effects[0].from)==0 and int(release.effects[0].to)==-1,"next caster turn resolves same warning")
	ck(b.units[0].cell==15 and b.units[1].cell==17 and b.units[2].cell==19 and b.units[3].cell==22,"snapshot prevents chain; edge and different row safe")
	ck(release.effects.size()==2 and release.effects[1].get("source")=="gust" and release.effects[1].unit==1,"one actual push, no spurious effect")
	var moved:=DogBattle.create(stage,pos,dogs,1000)
	turn(moved,4);moved._move(moved.units[1],21,"move");moved._move(moved.units[3],16,"move")
	turn(moved,4)
	ck(moved.units[3].cell==17 and moved.units[1].cell==21 and moved.units[0].cell==15,"actual row occupants sampled after warning")
	var empty:=DogBattle.create(stage,pos,dogs,1000);turn(empty,4)
	empty._move(empty.units[0],20,"move");empty._move(empty.units[1],21,"move");empty._move(empty.units[2],24,"move")
	var miss:=turn(empty,4)
	ck(miss.kind=="gust_release" and miss.effects.size()==1 and miss.target==-1,"genuine empty-row miss never retargets")
	var wall_stage:=stage.duplicate(true);wall_stage.gust_pattern=[{"row":2,"direction":1}];wall_stage.blocked_cells=[11]
	var wall:=DogBattle.create(wall_stage,pos,dogs,1000);wall._move(wall.units[0],10,"move")
	turn(wall,4);turn(wall,4)
	ck(wall.units[0].cell==10,"blocked snapshot cell cannot be entered")
	var dead:=DogBattle.create(stage,pos,dogs,1000);turn(dead,4)
	dead._remove_fallen(dead.units[4]);dead.units[4].hp=0;dead._finish("won","elimination")
	var count:=dead.events.size();dead.step()
	ck(dead.events.size()==count,"defeated caster/terminal cannot release")
	var normal:=turn(b,4);ck(normal.kind=="attack","caster still attacks between gusts")
	for bad:Variant in [[],[{"row":6,"direction":1}],[{"row":3,"direction":0}],[{"row":3,"direction":2}],[{"row":3,"direction":-1},{"row":3,"direction":1}],["3"],[{"row":3.5,"direction":1}]]:
		var invalid:=stage.duplicate(true);invalid.gust_pattern=bad
		ck(not DogBattle.check(invalid,pos,dogs,1000).is_empty(),"bad gust pattern rejected")
	var invalid:=stage.duplicate(true);invalid.gust_actor="absent"
	ck(not DogBattle.check(invalid,pos,dogs,1000).is_empty(),"missing caster rejected")
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,67):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical reward constraint %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	geometry()
	var p:=fixture()
	ck(GameData.validate().is_empty(),"valid schema")
	var s:=Progression.stage_for_battle(67)
	var squad:=p.squad_for_stage(67)
	var pm:=Progression.foe_pm(67)
	ck(s.name=="Đèo mây" and GameData.stage(67).chapter==9,"authored stage67")
	var formation:Array[int]=[16,18,17,26,28]
	var ref:=DogBattle.create(s,formation,squad,pm);ref.run()
	ck(ref.outcome=="won","earned-budget formation wins")
	var warn:=0;var releases:=0;var pushes:=0;var misses:=0;var warn_tick:=-1
	for e:Dictionary in ref.events:
		if e.kind=="gust_warn":
			warn+=1;warn_tick=int(e.tick)
		if e.kind=="gust_release":
			releases+=1;ck(warn_tick>=0 and int(e.tick)>warn_tick,"actual release follows warning")
			warn_tick=-1
			var hit:Array=e.effects.filter(func(f:Dictionary)->bool:return f.get("source")=="gust")
			pushes+=hit.size();misses+=int(hit.is_empty())
			for f:Dictionary in hit:
				@warning_ignore("integer_division")
				ck(f.kind=="push" and int(f.to)==int(f.from)+1 and int(f.from)/5==3 and int(f.to)/5==3,"east one-cell row displacement")
	ck(warn>=releases and releases>0 and pushes>0,"actual authored gust displacement")
	var off:=s.duplicate(true);off.erase("gust_actor");off.erase("gust_pattern")
	var dry:=DogBattle.create(off,formation,squad,pm);dry.run()
	ck(ref.events!=dry.events and ref.result()!=dry.result(),"same formation no-gust comparison changes real outcome/stat trace")
	print("WIND67 result=",ref.outcome," ticks=",ref.tick," warns=",warn," releases=",releases," pushes=",pushes," misses=",misses," disabled_ticks=",dry.tick)
	root.size=Vector2i(390,844)
	var host:=Control.new();root.add_child(host);host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var saved_volume:=Sfx.volume;Sfx.volume=0.0
	for speed:int in [1,2,4]:
		var b:=Screen.new();host.add_child(b);b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.build(s,formation,squad,pm,speed,host)
		for i in 4:await process_frame
		b.finish_loading()
		for i in 3:await process_frame
		b.set_process(false);b.start_button.pressed.emit();b.skip_intro();b.set_speed(speed)
		var marker:=false
		for frame:int in 8400:
			if b.mode==Screen.Mode.RESULT:break
			b._process(.125)
			if not marker:
				for token in b.board.tokens:
					if token.shown_hp>0 and token.shown_gust_index>=0:
						ck(b.board.danger_cells()==[15,16,17,18,19],"UI danger exactly row3")
						marker=true;break
		ck(marker,"visible warning state at each speed")
		ck(b.mode==Screen.Mode.RESULT and b.sim.result()==ref.result() and b.sim.events==ref.events and b.board.mismatch()=="","actual UI speed replay parity")
		print("WIND67_UI speed=",speed," result=",ref.outcome," ticks=",ref.tick," mismatch=",b.board.mismatch())
		host.remove_child(b);b.free()
		await process_frame
	var reward:=p.claim_stage(67)
	ck(reward.ok and reward.reward.rice==1440 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={},"no phantom item/shards")
	ck(not p.claim_stage(67).ok,"no duplicate reward")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s wind/pass %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
