extends SceneTree
## Two real layouts from the first three old-roster progression profiles. Natural
## fight state only. No fixtures that move or damage units after the fight starts.
const Pacing := preload("res://tools/balance/pacing.gd")
const IDS := ["milo","muc","vang","bao","dau"]
var checks := 0
var failed := 0

func ck(ok:bool, why:String)->void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL relay vacancy: ",why)

func _init()->void:
	var p:=Player.new(Player.default_state(),func()->String:return "2026-12-27")
	p.adopt("milo")
	p.claim_daily()
	for n:int in range(1,78):
		if n==61: p.see("epilogue:vet-sang-sau-gieng-co")
		var owned: Array=[]
		for id:String in IDS:
			if p.state.dogs.has(id): owned.append(id)
		for id:String in p.state.team:
			if owned.size()<mini(5,p.state.dogs.size()) and id not in owned: owned.append(id)
		p.set_team(owned)
		Pacing.spend(p,{})
		p.claim_stage(n)
	p.set_team(IDS)
	Pacing.spend(p,{})
	for n:int in [81,82]:
		var form: Array[int]=[];form.assign([17,16,27,22,25] if n==81 else [27,22,17,15,16])
		var b:=DogBattle.create(Progression.stage_for_battle(n),form,p.restoration_squad(n,IDS),Progression.foe_pm(n))
		var wipe:=-1;var yields:=0
		while b.outcome=="":
			var start:=b.events.size()
			b.step()
			if b._foe_alive==0 and wipe<0: wipe=b.tick
			for k in range(start,b.events.size()):
				var e:=b.events[k]
				for fx:Dictionary in e.effects:
					if fx.get("source")=="relay_yield":
						ck(wipe>0 and fx.unit==e.actor and e.kind=="move" and e.skill=="" and e.effects.size()==1,"one move, own turn, only after wipe")
						ck(LateTerrain.distance(fx.from,fx.to)==1 and not fx.to in b.stage.get("blocked_cells",[]),"one legal cardinal cell")
						yields+=1
		ck(wipe==(64 if n==81 else 95) and b.reason=="relay_delivered" and b.relay_next==b.stage.relay.waypoints.size() and b.tick<200 and yields>0,"real thread of helpers reaches final marker")
		print("C13 vacancy M%d wipe=%d yields=%d finish=%d" % [n,wipe,yields,b.tick])
	print(("FAIL" if failed else "PASS")," test_c13_relay_vacancy: ",checks," checks")
	quit(1 if failed else 0)
