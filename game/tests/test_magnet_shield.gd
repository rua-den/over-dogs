extends SceneTree
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL magnet/shield: ",why)
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,75):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical prior reward %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	var p:=fixture();ck(GameData.validate().is_empty(),"schema")
	var s:=Progression.stage_for_battle(75);var sq:=p.squad_for_stage(75);var pm:=Progression.foe_pm(75)
	ck(s.name=="Trạm chắn" and GameData.stage(75).get("boss")==true and s.magnet_radius==3 and int(GameData.stage(75).tune_pm)==575,"actual boss radius3 and localized tune")
	ck(s.conceal_cells==[6,7,8,11,12,13],"two center strips, side lanes remain clear")
	var mask:=LateTerrain.cell_mask(s.conceal_cells)
	ck(not LateTerrain.visible(mask,22,7) and LateTerrain.visible(mask,12,7) and LateTerrain.visible(mask,25,10),"reused actual adjacency rule, open flanks visible")
	var expected:Array[int]=[1,2,3,5,6,7,8,9,10,11,13,14,15,16,17,18,19,21,22,23,27]
	ck(LateTerrain.magnet_cells(s)==expected,"exact bounded radius3 grid footprint excludes anchor")
	var f:Array[int]=[16,18,15,25,29]
	var b:=DogBattle.create(s,f,sq,pm);b.run()
	ck(b.outcome=="won" and b.reason=="elimination","earned-budget open-lane layout wins")
	var no_shade:=s.duplicate(true);no_shade.erase("conceal_cells")
	var control:=DogBattle.create(no_shade,f,sq,pm);control.run()
	ck(control.events!=b.events and control.result()!=b.result(),"reused conceal strips causally affect battle")
	var unrecorded:=DogBattle.create(s,f,sq,pm);unrecorded.record_events=false;unrecorded.run()
	ck(unrecorded.result()==b.result(),"record flag no effect")
	var actor:=sq.size();var warns:=0;var releases:=0;var pulls:=0;var ordinary:=0;var warned:=false
	var cells:Dictionary={}
	var alive:Dictionary={}
	for i in f.size():cells[i]=f[i];alive[i]=true
	for i in s.foes.size():cells[actor+i]=int(s.foes[i].cell);alive[actor+i]=true
	for e:Dictionary in b.events:
		if e.actor==actor:
			ck(not e.kind in ["windup","sweep","gust_warn","cable_warn","net_warn","mirror_warn"],"boss uses only approved magnet charge")
			if e.kind=="attack":ordinary+=1
		if e.kind=="magnet_warn":
			ck(e.actor==actor and not warned,"actual unique boss warning")
			warns+=1;warned=true
		if e.kind=="magnet_release":
			ck(warned and e.actor==actor,"same boss resolves own warned anchor")
			warned=false;releases+=1
			var occupied:Dictionary={}
			for id in cells:
				if alive[id]:occupied[cells[id]]=true
			var reserved:Dictionary={}
			for effect:Dictionary in e.effects:
				if effect.get("source")=="magnet":
					pulls+=1
					ck(int(effect.unit)<actor and alive[int(effect.unit)] and not occupied.has(int(effect.to)) and not reserved.has(int(effect.to)) and int(effect.from) in expected and LateTerrain.distance(effect.from,effect.to)==1 and LateTerrain.distance(effect.to,12)==LateTerrain.distance(effect.from,12)-1,"snapshot initially free, unique in-range inward pull")
					reserved[int(effect.to)]=true
			ck(e.effects.all(func(effect:Dictionary)->bool:return effect.kind in ["magnet_armed","push","focus"]),"release has no extra attack or fake damage")
		for effect:Dictionary in e.effects:
			if effect.kind in ["move","push"]:cells[int(effect.unit)]=int(effect.to)
			elif effect.kind=="faint":alive[int(effect.unit)]=false
	ck(warns>=releases and pulls>0 and ordinary>0,"actual boss magnet and ordinary attacks both exercised")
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
		var token=page.board.tokens[actor]
		var seen:=false;var cleared:=false
		for frame:int in 8400:
			if page.mode==Screen.Mode.RESULT:break
			page._process(.125)
			if token.shown_magnet_armed and token.shown_hp>0 and not seen:
				ck(page.board.magnet_warning_cells()==expected and page.board.danger_cells().is_empty(),"exact non-damage footprint with conceal backdrop")
				seen=true
			if seen and page.board.magnet_warning_cells().is_empty():cleared=true
		ck(seen and cleared,"native actual warning and clear")
		ck(page.mode==Screen.Mode.RESULT and page.sim.result()==b.result() and page.sim.events==b.events and page.board.mismatch()=="","exact native speed replay")
		print("SHIELD75_UI speed=",speed," ticks=",b.tick," result=",b.outcome," pulls=",pulls," releases=",releases," normal=",ordinary," unshaded_ticks=",control.tick," mismatch=",page.board.mismatch())
		host.remove_child(page);page.free();await process_frame
	var reward:=p.claim_stage(75)
	ck(reward.ok and reward.reward.rice==1600 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={} and reward.reward.dog=="","actual boss reward no phantom item")
	ck(not p.claim_stage(75).ok,"no duplicate boss grant")
	var re:=p.replay_reward(75);ck(re.ok and re.reward=={"rice":480,"stone":3},"exact 30% replay")
	var last:=GameData.stage_count();ck(last>=75 and GameData.stage(last+1).is_empty(),"no fictitious frontier")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s magnet/shield %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
