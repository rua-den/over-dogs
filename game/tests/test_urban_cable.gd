extends SceneTree
## Actual hold/cable route playback on native BattleScreen, plus fixed-geometry tests.
const Screen := preload("res://ui/battle_screen.gd")
const Pacing := preload("res://tools/balance/pacing.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool, why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL urban/cable: ",why)
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,65):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical reward constraint %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	return p
func dog(id:String)->Dictionary:
	return {"id":id,"hp":300,"power_m":10000,"speed":1,"range":6,"armor_pm":1000,"skill":{},"skill_pm":1000,"set4":"","start_gauge":0}
func turn(b:DogBattle,actor:int)->Dictionary:
	for u in b.units:u.gauge=1000 if u.id==actor else 0
	b.step()
	return b.events.back()
func geometry()->void:
	var stage:Dictionary={"id":"cable","goal":"eliminate","foes":[{"id":"spider","cell":7,"hp":300,"power":10,"speed":1,"range":6,"pattern":"boss"}],"cable_poles":[16,18],"cable_charge_actor":"spider"}
	var dogs:Array[Dictionary]=[dog("a"),dog("b"),dog("edge"),dog("other_row")]
	var pos:Array[int]=[16,18,15,22]
	var b:=DogBattle.create(stage,pos,dogs,1000)
	var warn:=turn(b,4)
	ck(warn.kind=="cable_warn" and b.units[4].cable_armed and warn.effects.size()==1 and int(warn.effects[0].to)==1,"warning harmless and state explicitly armed")
	ck(LateTerrain.cable_span(stage)==[16,17,18],"two inside marker endpoints define fixed inclusive span")
	# Leave a threatened cell and enter a threatened cell before the actual strike.
	b._move(b.units[0],21,"move");b._move(b.units[3],17,"move")
	var strike:=turn(b,4)
	var victims:Array[int]=[]
	for e:Dictionary in strike.effects:
		if e.kind=="damage":victims.append(int(e.unit))
	ck(strike.kind=="cable_strike" and victims==[1,3] and not b.units[4].cable_armed and strike.tick>warn.tick,"strike uses real occupants, no retarget")
	ck(b.units[0].hp==300 and b.units[2].hp==300 and b.units[4].cell==7,"moved-off and edge dogs safe; caster does not teleport")
	var miss:=DogBattle.create(stage,pos,dogs,1000);turn(miss,4)
	miss._move(miss.units[0],21,"move");miss._move(miss.units[1],23,"move")
	var e:=turn(miss,4)
	ck(e.kind=="cable_strike" and e.target==-1 and e.effects.size()==1 and miss.units[4].cell==7,"empty span genuinely misses")
	var normal:=turn(miss,4)
	ck(normal.kind=="attack","ordinary boss acts between fixed-span charges")
	var dead:=DogBattle.create(stage,pos,dogs,1000);turn(dead,4)
	dead._remove_fallen(dead.units[4]); dead.units[4].hp=0; dead._finish("won","elimination")
	var count:=dead.events.size(); dead.step()
	ck(dead.events.size()==count,"terminal or defeated caster cannot discharge")
	for poles:Variant in [[16,16],[18,16],[16,23],[15,19],[16,30],[16,18,22],"16"]:
		var invalid:=stage.duplicate(true);invalid.cable_poles=poles
		ck(not DogBattle.check(invalid,pos,dogs,1000).is_empty(),"malformed span rejected")
	var invalid:=stage.duplicate(true);invalid.cable_charge_actor="absent"
	ck(not DogBattle.check(invalid,pos,dogs,1000).is_empty(),"absent caster rejected")
	invalid=stage.duplicate(true);invalid.net_charge_actor="spider"
	ck(not DogBattle.check(invalid,pos,dogs,1000).is_empty(),"dual charge invalid")
func _run()->void:
	geometry()
	var p:=fixture()
	ck(GameData.validate().is_empty(),"valid catalog %s"%[GameData.validate()])
	root.size=Vector2i(390,844)
	var host:=Control.new();root.add_child(host);host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var saved_volume:=Sfx.volume;Sfx.volume=0.0
	for n:int in [65,66]:
		Pacing.spend(p,{})
		var stage:=Progression.stage_for_battle(n)
		ck(GameData.stage(n).chapter==8 and GameData.stage(n).get("boss")==bool(n==66),"correct route and boss marker")
		var squad:=p.squad_for_stage(n)
		var pm:=Progression.foe_pm(n)
		var formation:Array[int]=[16,18,17,26,28]
		if n==66:formation=[15,19,17,20,24]
		var ref:=DogBattle.create(stage,formation,squad,pm);ref.run()
		ck(ref.outcome=="won","earned-budget authored win stage%d"%n)
		if n==65:ck(ref.hold_ms[0]==DogBattle.HOLD_MS and ref.reason=="hold-target","actual stake victory")
		var warns:=0;var strikes:=0;var misses:=0;var damage:=0;var lamps:=0;var warned_tick:=-1
		for e:Dictionary in ref.events:
			if e.kind=="cable_warn":
				warns+=1;warned_tick=int(e.tick)
				ck(e.effects[0].kind=="cable_armed" and int(e.effects[0].to)==1,"actual warning state")
			if e.kind=="cable_strike":
				strikes+=1
				ck(warned_tick>=0 and int(e.tick)>warned_tick and e.effects[0].kind=="cable_armed" and int(e.effects[0].to)==0,"strike after prior warning")
				warned_tick=-1
				var hits:Array=e.effects.filter(func(f:Dictionary)->bool:return f.kind=="damage")
				damage+=hits.size();misses+=int(hits.is_empty())
			for f:Dictionary in e.effects:
				if f.get("source")=="lamp":lamps+=1
		if n==66:
			ck(warns>=strikes and strikes>0 and damage>0 and misses>0,"real cable warnings, hits, and empty misses")
			var centre:Array[int]=[22,16,18,25,29]
			var harder:=DogBattle.create(stage,centre,squad,pm);harder.run()
			ck(harder.outcome=="lost","concentrated wrong formation loses without reward")
		for speed:int in [1,2,4]:
			var b:=Screen.new();host.add_child(b);b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.build(stage,formation,squad,pm,speed,host)
			for f in 4:await process_frame
			b.finish_loading()
			for f in 3:await process_frame
			b.set_process(false);b.start_button.pressed.emit();b.skip_intro();b.set_speed(speed)
			var marker:=false
			for frame:int in 8400:
				if b.mode==Screen.Mode.RESULT:break
				b._process(.125)
				if n==66 and not marker:
					for token in b.board.tokens:
						if token.shown_hp>0 and token.shown_cable_armed:
							ck(b.board.danger_cells()==[16,17,18],"UI warning exactly 3 cells excludes both flanks")
							marker=true;break
			ck(n!=66 or marker,"warning visible on replay at speed%d"%speed)
			ck(b.mode==Screen.Mode.RESULT and b.sim.result()==ref.result() and b.sim.events==ref.events and b.board.mismatch()=="","native UI exact replay stage%d speed%d"%[n,speed])
			print("URBAN_UI stage=",n," speed=",speed," result=",ref.outcome," ticks=",ref.tick," lamps=",lamps," warns=",warns," strikes=",strikes," hits=",damage," misses=",misses," mismatch=",b.board.mismatch())
			host.remove_child(b);b.free()
			await process_frame
		var reward:=p.claim_stage(n)
		ck(reward.ok and reward.reward.rice==100+20*n and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={},"authored reward, no phantom drop: %d"%n)
		ck(not p.claim_stage(n).ok,"no duplicate reward %d"%n)
	var last := GameData.stage_count()
	ck(last>=66 and GameData.stage(last+1).is_empty(),"no fictitious frontier beyond authored stages")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s urban/cable %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
