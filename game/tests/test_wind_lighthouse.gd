extends SceneTree
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL wind/lighthouse: ",why)
func dog(id:String)->Dictionary:
	return {"id":id,"hp":300,"power_m":10000,"speed":1,"range":6,"armor_pm":1000,"skill":{},"skill_pm":1000,"set4":"","start_gauge":0}
func turn(b:DogBattle,actor:int)->Dictionary:
	for u in b.units:u.gauge=1000 if u.id==actor else 0
	b.step()
	return b.events.back()
func geometry()->void:
	var stage:Dictionary={"id":"bosswind","goal":"eliminate","foes":[{"id":"wind","cell":7,"hp":300,"power":10,"speed":1,"range":6,"pattern":"boss"}],"gust_actor":"wind","gust_pattern":[{"row":3,"direction":1},{"row":4,"direction":-1}]}
	var dogs:Array[Dictionary]=[dog("a"),dog("b"),dog("edge"),dog("safe")]
	var f:Array[int]=[15,16,19,22]
	var b:=DogBattle.create(stage,f,dogs,1000)
	turn(b,4);var strike:=turn(b,4)
	var hit:Array[int]=[]
	for e:Dictionary in strike.effects:
		if e.kind=="damage":hit.append(int(e.unit))
	ck(hit==[0,1,2] and b.units[3].hp==300,"only actual marked row damaged, edge remains unpushed not invulnerable")
	ck(b.units[0].cell==15 and b.units[1].cell==17 and b.units[2].cell==19 and b.units[3].cell==22,"damage then snapshot-safe push")
	turn(b,4);turn(b,4)
	var warn:=turn(b,4)
	ck(warn.kind=="gust_warn" and int(warn.effects[0].to)==1,"second fixed pattern warns opposite row")
	var next:=turn(b,4);ck(next.kind=="gust_release" and int(next.effects[0].from)==1 and b.units[3].cell==21,"second release pushes west on warned row only")
	var death:=DogBattle.create(stage,f,dogs,1000);turn(death,4);death.units[1].hp=1
	turn(death,4)
	ck(death.units[1].hp==0 and death.units[0].cell==15,"newly vacated cell after faint stays blocked by snapshot")
	var all: Array[Dictionary]=[dog("a"),dog("b")]
	var lethal:=DogBattle.create(stage,[16,18],all,1000);turn(lethal,2)
	lethal.units[0].hp=1;lethal.units[1].hp=1
	var last:=turn(lethal,2)
	ck(lethal.outcome=="lost" and last.effects.all(func(e:Dictionary)->bool:return e.get("source")!="gust"),"no movement after lethal terminal")
	var with_other:=stage.duplicate(true);with_other.foes.append({"id":"other","cell":4,"hp":300,"power":10,"speed":1,"range":6,"pattern":"near"})
	var expired:=DogBattle.create(with_other,f,dogs,1000);turn(expired,4);expired._remove_fallen(expired.units[4]);expired.units[4].hp=0
	var count:=expired.events.size()
	for u in expired.units:u.gauge=1000 if u.id==4 else 0
	expired.step()
	ck(expired.outcome=="" and expired.events.size()==count,"dead caster cannot discharge even with battle continuing")
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,69):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical reward constraint %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	geometry()
	var p:=fixture();ck(GameData.validate().is_empty(),"schema")
	var s:=Progression.stage_for_battle(69);var sq:=p.squad_for_stage(69);var pm:=Progression.foe_pm(69)
	ck(s.name=="Hải đăng" and GameData.stage(69).get("boss")==true and int(GameData.stage(69).tune_pm)==575,"authored boss and localized tune")
	# Rear layout disclosed by independent natural-earned balance tests.
	var f:Array[int]=[25,26,27,28,29]
	var b:=DogBattle.create(s,f,sq,pm);b.run()
	ck(b.outcome=="won","earned-budget rear-row layout wins")
	var wrong:Array[int]=[22,16,18,25,29]
	var loss:=DogBattle.create(s,wrong,sq,pm);loss.run();ck(loss.outcome=="lost","concentrated formation remains genuinely hard")
	var locked:=-1;var warns:=0;var releases:=0;var pushes:=0;var damage:=0;var misses:=0;var indices:Array[int]=[]
	for e:Dictionary in b.events:
		if e.kind=="gust_warn":
			locked=int(e.effects[0].to);ck(locked==warns%2,"fixed alternating pattern");warns+=1
		if e.kind=="gust_release":
			var idx:=int(e.effects[0].from);ck(idx==locked and int(e.effects[0].to)==-1,"released same index")
			releases+=1;indices.append(idx);locked=-1
			var count:=0
			for effect:Dictionary in e.effects:
				if effect.kind=="damage":damage+=1;count+=1
				if effect.get("source")=="gust":
					pushes+=1;count+=1
					@warning_ignore("integer_division")
					ck(int(effect.to)==int(effect.from)+int(s.gust_pattern[idx].direction) and int(effect.from)/5==int(s.gust_pattern[idx].row) and int(effect.to)/5==int(s.gust_pattern[idx].row),"actual signed row push")
			misses+=int(count==0)
	ck(indices.has(0) and indices.has(1) and pushes>0 and damage>0 and misses>0,"actual boss both warns, hit, push and genuine empty miss")
	root.size=Vector2i(390,844)
	var host:=Control.new();root.add_child(host);host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var saved_volume:=Sfx.volume;Sfx.volume=0.0
	for speed:int in [1,2,4]:
		var page:=Screen.new();host.add_child(page);page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.build(s,f,sq,pm,speed,host)
		for i in 4:await process_frame
		page.finish_loading()
		for i in 3:await process_frame
		page.set_process(false);page.start_button.pressed.emit();page.skip_intro();page.set_speed(speed)
		var seen:Array[int]=[]
		for frame:int in 8400:
			if page.mode==Screen.Mode.RESULT:break
			page._process(.125)
			for token in page.board.tokens:
				if token.shown_hp>0 and token.shown_gust_index>=0 and not seen.has(token.shown_gust_index):
					var i:int=token.shown_gust_index
					ck(page.board.danger_cells()==LateTerrain.gust_cells(s,i),"UI telegraph exact row")
					seen.append(i)
		ck(seen.has(0) and seen.has(1),"UI replay both warnings")
		ck(page.mode==Screen.Mode.RESULT and page.sim.result()==b.result() and page.sim.events==b.events and page.board.mismatch()=="","UI exact parity")
		print("LIGHTHOUSE_UI speed=",speed," result=",b.outcome," tick=",b.tick," releases=",releases," pushes=",pushes," damage=",damage," misses=",misses," mismatch=",page.board.mismatch())
		host.remove_child(page);page.free();await process_frame
	var reward:=p.claim_stage(69)
	ck(reward.ok and reward.reward.rice==1480 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={},"first reward no phantom gear")
	ck(not p.claim_stage(69).ok,"no duplicate")
	var last:=GameData.stage_count();ck(last>=69 and GameData.stage(last+1).is_empty(),"no fictitious frontier")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s wind/lighthouse %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
