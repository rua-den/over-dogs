extends SceneTree
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL wind/lagoon: ",why)
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,68):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical reward constraint %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	var p:=fixture();ck(GameData.validate().is_empty(),"schema")
	var s:=Progression.stage_for_battle(68)
	var f:Array[int]=[16,18,17,26,28]
	var sq:=p.squad_for_stage(68);var pm:=Progression.foe_pm(68)
	ck(s.goal=="hold" and GameData.stage(68).get("boss")==false and GameData.stage(68).chapter==9,"actual hold no phantom boss")
	var b:=DogBattle.create(s,f,sq,pm);b.run()
	ck(b.outcome=="won" and b.reason=="hold-target" and b.hold_ms[0]==DogBattle.HOLD_MS,"real hold victory")
	var next:=0;var locked:=-1;var pushes:=0;var warnings:=0;var indices:Array[int]=[]
	for e:Dictionary in b.events:
		if e.kind=="gust_warn":
			locked=int(e.effects[0].to);ck(locked==next,"authored warning order");next=(next+1)%2;warnings+=1
		if e.kind=="gust_release":
			var index:=int(e.effects[0].from);ck(index==locked and int(e.effects[0].to)==-1,"no retarget")
			indices.append(index);locked=-1
			for effect:Dictionary in e.effects:
				if effect.get("source")=="gust":
					pushes+=1
					@warning_ignore("integer_division")
					ck(int(effect.to)==int(effect.from)+int(s.gust_pattern[index].direction) and int(effect.from)/5==int(s.gust_pattern[index].row) and int(effect.to)/5==int(s.gust_pattern[index].row),"actual correct signed push")
	ck(indices.has(0) and indices.has(1) and pushes>0,"both directions exercised and actual displacement")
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
					var index:int=token.shown_gust_index
					ck(page.board.danger_cells()==LateTerrain.gust_cells(s,index),"UI exact warning row")
					seen.append(index)
		ck(seen.has(0) and seen.has(1),"UI shows both warnings at every speed")
		ck(page.mode==Screen.Mode.RESULT and page.sim.result()==b.result() and page.sim.events==b.events and page.board.mismatch()=="","UI exact event and state parity")
		print("LAGOON_UI speed=",speed," ticks=",b.tick," result=",b.outcome," hold=",b.hold_ms," indices=",indices," pushes=",pushes," mismatch=",page.board.mismatch())
		host.remove_child(page);page.free()
		await process_frame
	var reward:=p.claim_stage(68)
	ck(reward.ok and reward.reward.rice==1460 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={},"no phantom reward")
	ck(not p.claim_stage(68).ok,"no duplicate")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s wind/lagoon %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
