extends SceneTree
## Real stage70 native battle + exact guarded/exposed attack geometry. Natural earned route
## is independently tested by Balance/QC; fixture here spends only canonical prior receipts.
const Screen:=preload("res://ui/battle_screen.gd")
const Pacing:=preload("res://tools/balance/pacing.gd")
const Sfx:=preload("res://ui/battle_fx/sfx.gd")
var passed:=0
var failed:=0
func _initialize()->void:call_deferred("_run")
func ck(ok:bool,why:String)->void:
	if ok:passed+=1
	else:failed+=1;printerr("FAIL mirror/port: ",why)
func dog(id:String)->Dictionary:
	return {"id":id,"hp":300,"power_m":20000,"speed":1,"range":6,"armor_pm":1000,"skill":{},"skill_pm":1000,"set4":"","start_gauge":0}
func turn(b:DogBattle,actor:int)->Dictionary:
	for u in b.units:u.gauge=1000 if u.id==actor else 0
	b.step()
	return b.events.back()
func delta(e:Dictionary)->int:
	var amount:=0
	for effect:Dictionary in e.effects:
		if effect.kind=="damage":amount+=int(effect.amount)
	return amount
func geometry()->void:
	var stage:Dictionary={"id":"mirror","goal":"eliminate","foes":[{"id":"plate","cell":7,"hp":999,"power":10,"speed":1,"range":6,"pattern":"near"}],"mirror_actor":"plate","mirror_initial_side":-1}
	var dogs:Array[Dictionary]=[dog("left"),dog("right"),dog("same")]
	var pos:Array[int]=[15,19,17]
	var b:=DogBattle.create(stage,pos,dogs,1000)
	ck(delta(turn(b,0))==13 and delta(turn(b,1))==20 and delta(turn(b,2))==20,"initial guarded left ×.65, exposed right/same full")
	var warn:=turn(b,3)
	ck(warn.kind=="mirror_warn" and warn.effects.size()==1 and int(warn.effects[0].to)==1 and b.units[3].mirror_side==-1,"warning locks opposite but current plate still active")
	ck(delta(turn(b,0))==13 and delta(turn(b,1))==20,"old side applies during warning")
	var flip:=turn(b,3)
	ck(flip.kind=="mirror_rotate" and flip.effects.size()==2 and flip.tick>warn.tick and b.units[3].mirror_side==1 and b.units[3].mirror_pending==0 and b.units[3].cell==7,"next caster turn rotates only warned side without moving or attacking")
	ck(delta(turn(b,0))==20 and delta(turn(b,1))==13 and delta(turn(b,2))==20,"actual guard reverses")
	ck(turn(b,3).kind=="attack","midcycle normal attack")
	var ordinary:=stage.duplicate(true);ordinary.erase("mirror_actor");ordinary.erase("mirror_initial_side")
	var ctrl:=DogBattle.create(ordinary,pos,dogs,1000)
	ck(delta(turn(ctrl,0))==20,"same hit with mirror disabled reaches full damage")
	var shelled:=stage.duplicate(true);shelled.foes[0].shell=true
	var shell:=DogBattle.create(shelled,pos,dogs,1000)
	ck(delta(turn(shell,0))==11 and delta(turn(shell,1))==17,"mirror applied after preexisting shell reduction")
	var skills:Array[Dictionary]=[dog("left"),dog("right"),dog("same")]
	for d:Dictionary in skills:d.skill={"kind":"herd","every":1,"first":1,"hit_pm":1000}
	var skill:=DogBattle.create(shelled,pos,skills,1000)
	ck(delta(turn(skill,0))==13 and delta(turn(skill,1))==20,"real skill bypasses shell but directional plate still mitigates")
	var low:Array[Dictionary]=[dog("low")]
	low[0].power_m=1
	var weak:=DogBattle.create(stage,[15],low,1000)
	ck(delta(turn(weak,0))==1,"minimum hit 1, never invulnerable")
	var moved:=DogBattle.create(stage,pos,dogs,1000)
	moved._move(moved.units[0],16,"move")
	moved._move(moved.units[3],6,"move")
	ck(delta(turn(moved,0))==20,"same cell-column after actual movement no old cached direction")
	var with_other:=stage.duplicate(true);with_other.foes.append({"id":"other","cell":4,"hp":300,"power":10,"speed":1,"range":6,"pattern":"near"})
	var dead:=DogBattle.create(with_other,pos,dogs,1000);turn(dead,3);dead._remove_fallen(dead.units[3]);dead.units[3].hp=0
	var count:=dead.events.size()
	for u in dead.units:u.gauge=1000 if u.id==3 else 0
	dead.step();ck(dead.outcome=="" and dead.events.size()==count,"dead designated actor never rotates while battle continues")
	for invalid:Variant in [0,2,-2,"left",.5]:
		var bad:=stage.duplicate(true);bad.mirror_initial_side=invalid
		ck(not DogBattle.check(bad,pos,dogs,1000).is_empty(),"invalid guard side rejected")
	var bad:=stage.duplicate(true);bad.mirror_actor="missing"
	ck(not DogBattle.check(bad,pos,dogs,1000).is_empty(),"missing unique actor rejected")
	bad=stage.duplicate(true);bad.gust_actor="plate";bad.gust_pattern=[{"row":3,"direction":1}]
	ck(not DogBattle.check(bad,pos,dogs,1000).is_empty(),"incompatible telegraph rejected")
func fixture()->Player:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-24")
	p.claim_daily()
	for n in range(1,70):
		Pacing.spend(p,{})
		ck(p.claim_stage(n).ok,"canonical reward constraint %d"%n)
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	return p
func _run()->void:
	geometry()
	var p:=fixture();ck(GameData.validate().is_empty(),"schema")
	var s:=Progression.stage_for_battle(70);var sq:=p.squad_for_stage(70);var pm:=Progression.foe_pm(70)
	ck(s.name=="Cảng trung chuyển" and GameData.stage(70).get("boss")==false and GameData.stage(70).chapter==10,"normal milestone no false boss")
	var f:Array[int]=[16,18,17,26,28]
	var b:=DogBattle.create(s,f,sq,pm);b.run();ck(b.outcome=="won","earned-budget formation wins")
	var side:=-1;var pending:=0;var warns:=0;var flips:=0;var mitigated:=0
	for e:Dictionary in b.events:
		if e.kind=="mirror_warn":
			pending=int(e.effects[0].to);ck(pending==-side,"opposite next side");warns+=1
		if e.kind=="mirror_rotate":
			ck(int(e.effects[0].from)==side and int(e.effects[0].to)==pending,"locked flip")
			side=pending;pending=0;flips+=1
		for effect:Dictionary in e.effects:
			if effect.kind=="mirror_guarded":
				mitigated+=1;ck(int(effect.to)==Fx.mul(effect.from,650),"exact causal mitigation")
	ck(warns>=flips and flips>0 and mitigated>0,"actual battle rotates and mitigates")
	var off:=s.duplicate(true);off.erase("mirror_actor");off.erase("mirror_initial_side")
	var ctrl:=DogBattle.create(off,f,sq,pm);ctrl.run()
	ck(b.events!=ctrl.events and b.result()!=ctrl.result(),"same inputs mirror-off genuinely different result/stats")
	print("PORT70 result=",b.outcome," ticks=",b.tick," warn=",warns," flips=",flips," guards=",mitigated," disabled_ticks=",ctrl.tick)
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
		var plate=page.board.tokens[sq.size()]
		ck(plate.shown_mirror_side==-1 and plate.shown_mirror_pending==0,"setup plate visible state")
		page.start_button.pressed.emit();page.skip_intro();page.set_speed(speed)
		plate=page.board.tokens[sq.size()]
		var warned:=false;var changed:=false
		for frame:int in 8400:
			if page.mode==Screen.Mode.RESULT:break
			page._process(.125)
			if plate.shown_mirror_pending==1 and plate.shown_mirror_side==-1:warned=true
			if warned and plate.shown_mirror_side==1 and plate.shown_mirror_pending==0:changed=true
		ck(warned and changed,"real visible pending/flip at each speed")
		ck(page.mode==Screen.Mode.RESULT and page.sim.result()==b.result() and page.sim.events==b.events and page.board.mismatch()=="","native exact event/replay parity")
		print("PORT70_UI speed=",speed," ticks=",b.tick," result=",b.outcome," mismatch=",page.board.mismatch())
		host.remove_child(page);page.free();await process_frame
	var state_before:Dictionary=p.state.duplicate(true)
	p.state.focus="muc";var reward:=p.claim_stage(70)
	ck(reward.ok and reward.reward.rice==1500 and reward.reward.stone==10 and reward.reward.item=="" and reward.reward.tier==0 and reward.reward.dog=="" and reward.reward.shards=={"muc":10,"vang":15},"milestone exact distinct focus +Vàng, no phantom gear")
	ck(not p.claim_stage(70).ok,"no duplicate first reward")
	var shards_before: Dictionary = p.state.shards.duplicate(true)
	var replay:=p.replay_reward(70)
	ck(replay.ok and replay.reward=={"rice":450,"stone":3} and p.state.shards==shards_before,"replay exactly 30% and no first-only shards")
	var same:=Player.new(state_before,func()->String:return "2026-12-24")
	same.state.focus="vang";var coalesced:=same.claim_stage(70)
	ck(coalesced.ok and coalesced.reward.shards=={"vang":25},"same focus coalesces once")
	Sfx.volume=saved_volume;host.free()
	for i in 4:await process_frame
	print("%s mirror/port %d/%d"%["PASS" if failed==0 else "FAIL",passed,passed+failed])
	quit(0 if failed==0 else 1)
