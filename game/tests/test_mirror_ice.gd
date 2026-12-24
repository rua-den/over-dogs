extends SceneTree
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL mirror/ice: ",why)
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,71):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical prior receipt %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	var p:=fixture();ck(GameData.validate().is_empty(),"valid schema")
	var s:=Progression.stage_for_battle(71);var sq:=p.squad_for_stage(71);var pm:=Progression.foe_pm(71)
	ck(s.name=="Trạm băng" and s.goal=="hold" and GameData.stage(71).get("boss")==false,"real hold normal stage")
	var f:Array[int]=[15,19,17,25,29]
	var b:=DogBattle.create(s,f,sq,pm);b.run()
	ck(b.outcome=="won" and b.reason=="hold-target" and b.hold_ms[0]==DogBattle.HOLD_MS,"actual stake victory not eliminated animation")
	var wrong:Array[int]=[22,16,18,25,29]
	var fail_battle:=DogBattle.create(s,wrong,sq,pm);fail_battle.run()
	ck(fail_battle.outcome=="lost" and fail_battle.hold_ms[1]==DogBattle.HOLD_MS,"wrong formation genuinely loses stake race")
	var side:=1;var pending:=0;var warn:=0;var guards:=0;var sides:Array[int]=[]
	for e:Dictionary in b.events:
		if e.kind=="mirror_warn":
			pending=int(e.effects[0].to);warn+=1;ck(pending==-side,"warn opposite only")
		if e.kind=="mirror_rotate":
			ck(int(e.effects[0].from)==side and int(e.effects[0].to)==pending,"locked rotation")
			side=pending;sides.append(side);pending=0
		for effect:Dictionary in e.effects:
			if effect.kind=="mirror_guarded":guards+=1;ck(int(effect.to)==Fx.mul(effect.from,650),"causal guarded damage")
	ck(sides.has(1) and sides.has(-1) and guards>0,"both actual sides and guard exercised")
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
		var seen: Array[int]=[]
		for frame:int in 8400:
			if page.mode==Screen.Mode.RESULT:break
			page._process(.125)
			if token.shown_mirror_pending!=0 and token.shown_hp>0 and not seen.has(token.shown_mirror_pending):
				ck(token.shown_mirror_pending==-token.shown_mirror_side and page.board.danger_cells().is_empty(),"pending cue only armor, not fake danger area")
				seen.append(token.shown_mirror_pending)
		ck(seen.has(1) and seen.has(-1),"both opposing warnings in native UI")
		ck(page.mode==Screen.Mode.RESULT and page.sim.result()==b.result() and page.sim.events==b.events and page.board.mismatch()=="","native replay parity")
		print("ICE71_UI speed=",speed," ticks=",b.tick," result=",b.outcome," hold=",b.hold_ms," sides=",sides," guards=",guards," mismatch=",page.board.mismatch())
		host.remove_child(page);page.free();await process_frame
	var reward:=p.claim_stage(71)
	ck(reward.ok and reward.reward.rice==1520 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={} and reward.reward.dog=="","actual reward no phantom tier/dog")
	ck(not p.claim_stage(71).ok,"duplicate denied")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s mirror/ice %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
