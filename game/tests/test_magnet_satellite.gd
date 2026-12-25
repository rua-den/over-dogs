extends SceneTree
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL magnet/satellite: ",why)
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,74):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical prior reward %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	var p:=fixture();ck(GameData.validate().is_empty(),"schema")
	var s:=Progression.stage_for_battle(74);var sq:=p.squad_for_stage(74);var pm:=Progression.foe_pm(74)
	ck(s.name=="Vành đai vệ tinh" and s.goal=="hold" and GameData.stage(74).get("boss")==false,"actual normal hold stage")
	var f:Array[int]=[16,18,15,25,29]
	var b:=DogBattle.create(s,f,sq,pm);b.run()
	ck(b.outcome=="won" and b.reason=="hold-target" and b.hold_ms[0]==DogBattle.HOLD_MS,"real 20s stake race")
	var warns:=0;var releases:=0;var pulls:=0;var off_stake:=0;var armed:=false
	for e:Dictionary in b.events:
		if e.kind=="magnet_warn":
			ck(not armed,"no duplicated pending warning");armed=true;warns+=1
		if e.kind=="magnet_release":
			ck(armed,"actual release was warned");armed=false;releases+=1
			for effect:Dictionary in e.effects:
				if effect.get("source")=="magnet":
					pulls+=1;off_stake+=int(effect.from in DogBattle.STAKE_CELLS and not int(effect.to) in DogBattle.STAKE_CELLS)
					ck(LateTerrain.distance(effect.to,12)==LateTerrain.distance(effect.from,12)-1,"strict movement toward fixed anchor")
	ck(warns>=releases and pulls>0,"actual pull affects hold battle")
	var off:=s.duplicate(true);off.erase("magnet_actor");off.erase("magnet_anchor");off.erase("magnet_radius")
	var control:=DogBattle.create(off,f,sq,pm);control.run()
	ck(control.result()!=b.result() and control.hold_ms!=b.hold_ms,"same layout no magnet alters real hold time/results")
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
		var token=page.board.tokens[sq.size()]
		var seen:=false;var cleared:=false
		for frame:int in 8400:
			if page.mode==Screen.Mode.RESULT:break
			page._process(.125)
			if token.shown_magnet_armed and token.shown_hp>0 and not seen:
				ck(page.board.magnet_warning_cells()==LateTerrain.magnet_cells(s) and page.board.danger_cells().is_empty(),"real non-damage footprint during hold")
				seen=true
			if seen and page.board.magnet_warning_cells().is_empty():cleared=true
		ck(seen and cleared,"warning/release states")
		ck(page.mode==Screen.Mode.RESULT and page.sim.result()==b.result() and page.sim.events==b.events and page.board.mismatch()=="","exact native replay")
		print("SATELLITE74_UI speed=",speed," ticks=",b.tick," hold=",b.hold_ms," pulls=",pulls," off_stake=",off_stake," disabled_hold=",control.hold_ms," mismatch=",page.board.mismatch())
		host.remove_child(page);page.free();await process_frame
	var reward:=p.claim_stage(74)
	ck(reward.ok and reward.reward.rice==1580 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={} and reward.reward.dog=="","authored reward exact")
	ck(not p.claim_stage(74).ok,"no duplicate")
	var re:=p.replay_reward(74);ck(re.ok and re.reward=={"rice":474,"stone":3},"30% replay")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s magnet/satellite %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
