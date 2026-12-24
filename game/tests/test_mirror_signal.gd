extends SceneTree
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL mirror/signal: ",why)
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,72):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical prior receipt %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	var p:=fixture();ck(GameData.validate().is_empty(),"valid schema")
	var s:=Progression.stage_for_battle(72);var sq:=p.squad_for_stage(72);var pm:=Progression.foe_pm(72)
	ck(s.name=="Đài tín hiệu" and GameData.stage(72).get("boss")==true and int(GameData.stage(72).tune_pm)==625,"actual boss at authored tune")
	var f:Array[int]=[15,17,19,25,29]
	var b:=DogBattle.create(s,f,sq,pm);b.run()
	ck(b.outcome=="won" and b.reason=="elimination","earned-budget two-flank formation wins")
	var unrecorded:=DogBattle.create(s,f,sq,pm);unrecorded.record_events=false;unrecorded.run()
	ck(unrecorded.result()==b.result(),"record flag does not change result")
	var actor:=sq.size();var side:=-1;var pending:=0;var warns:=0;var guarded:=0;var sides:Array[int]=[];var ordinary:=0
	var cells:Dictionary={}
	for i in f.size():cells[i]=f[i]
	for i in s.foes.size():cells[actor+i]=int(s.foes[i].cell)
	for e:Dictionary in b.events:
		if e.kind=="mirror_warn":
			ck(e.actor==actor and e.effects.all(func(effect:Dictionary)->bool:return effect.kind in ["mirror_pending","focus"]),"boss warn no extra effects")
			pending=int(e.effects[0].to);warns+=1;ck(pending==-side,"warning opposite only")
		if e.kind=="mirror_rotate":
			ck(e.actor==actor and int(e.effects[0].from)==side and int(e.effects[0].to)==pending and e.effects.all(func(effect:Dictionary)->bool:return effect.kind in ["mirror_side","mirror_pending","focus"]),"fixed side flip no extra hit/move")
			side=pending;sides.append(side);pending=0
		if e.actor==actor:
			ck(not e.kind in ["windup","sweep","gust_warn","cable_warn","net_warn"],"no unrelated generic boss charge")
			if e.kind=="attack":ordinary+=1
		for effect:Dictionary in e.effects:
			if effect.kind in ["move","push"]:cells[int(effect.unit)]=int(effect.to)
			if effect.kind=="mirror_guarded":
				guarded+=1
				ck(int(effect.unit)==actor and signi(int(cells[int(e.actor)])%5-int(cells[actor])%5)==side and int(effect.to)==Fx.mul(effect.from,650),"guarded hit uses actual impact cells and current side")
	ck(sides.has(1) and sides.has(-1) and guarded>0 and ordinary>0,"real rotating armor and normal boss attacks exercised")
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
		var seen:Array[int]=[]
		for frame:int in 8400:
			if page.mode==Screen.Mode.RESULT:break
			page._process(.125)
			if token.shown_mirror_pending!=0 and token.shown_hp>0 and not seen.has(token.shown_mirror_pending):
				ck(token.shown_mirror_pending==-token.shown_mirror_side and page.board.danger_cells().is_empty(),"actual armor cue not false damage zone")
				seen.append(token.shown_mirror_pending)
		ck(seen.has(1) and seen.has(-1),"both pending side states displayed")
		ck(page.mode==Screen.Mode.RESULT and page.sim.result()==b.result() and page.sim.events==b.events and page.board.mismatch()=="","exact native speed parity")
		print("SIGNAL72_UI speed=",speed," ticks=",b.tick," result=",b.outcome," sides=",sides," guards=",guarded," ordinary=",ordinary," mismatch=",page.board.mismatch())
		host.remove_child(page);page.free();await process_frame
	var reward:=p.claim_stage(72)
	ck(reward.ok and reward.reward.rice==1540 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.shards=={} and reward.reward.dog=="","exact authored reward no phantom gear")
	ck(not p.claim_stage(72).ok,"no duplicate boss grant")
	var last:=GameData.stage_count();ck(last>=72 and GameData.stage(last+1).is_empty(),"no unauthored next stage")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s mirror/signal %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
