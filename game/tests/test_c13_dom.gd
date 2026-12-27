extends SceneTree
## Real first-clear + fresh SaveStore, no hand-crafted battle outcome. Bám chân
## is exercised by the native combat clock on two actual old maps and a no-hazard control.
var checks := 0
var failed := 0
func ck(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL C13 DOM ",label)

func check_arrival(ids: Array) -> void:
	var form: Array[int] = [22,15,19,20,24]
	# Keep the same proven old-roster play through 81; bench the fifth dog at 82.
	var disk := SaveStore.new("user://c13-dom-%s-%d" % [ids.size(),OS.get_process_id()])
	var outer := SaveStore.default_state()
	var p := Player.new(outer.player)
	for n in range(1,79):
		p.claim_stage(n)
		if n==60: p.see("epilogue:vet-sang-sau-gieng-co")
	p.see("epilogue:trai-dat-an-toan")
	p.state.team=["milo","vang","bap","muc","lap"]
	for id: String in p.state.team: p.state.dogs[id]={"level":50,"star":2,"gear":{}}
	for n in range(79,83):
		if n==82:
			p.state.team=ids.duplicate()
			form.resize(ids.size())
		ck(not p.owns_dom() and not p.state.dogs.has("dom") and Challenges.weekly_squad(["dom"]).is_empty(),"no pre-M82 loan or recruit")
		var sim := DogBattle.create(Progression.stage_for_battle(n),form,p.restoration_squad(n,p.state.team),Progression.foe_pm(n))
		ck(sim.run().outcome=="won","canonical real run M%d" % n)
		var r:=p.claim_stage(n,sim)
		ck(r.ok and r.reward.dog==("dom" if n==82 else ""),"stage-specific receipt %d"%n)
		if n==82:
			ck(p.owns_dom() and p.state.dogs.dom.star==1 and p.state.dogs.dom.gear=={},"earned 1-star, bare")
			ck(p.state.team==(ids+["dom"] if ids.size()<5 else ids),"free slot auto-add; full roster unchanged")
			ck(not p.claim_stage(82,sim).ok,"replay cannot recruit again")
			ck(disk.save_state(outer)==OK,"disk writes")
			var fresh := Player.new(disk.load_state().player)
			ck(fresh.owns_dom() and fresh.state.dogs.dom==p.state.dogs.dom,"restart retains known receipt + build")
			ck(Challenges.weekly_squad(["dom"],fresh.owns_dom()).size()==1,"only owner can use late rescue in Weekly")
			var story:=preload("res://ui/story/recruit_relay.gd")
			ck(story.arrival_lines(fresh,"dom").size()==2 and story.retrospective(fresh,82).is_empty(),"unread short rescue, no retrospective yet")
			fresh.see("story:dom")
			ck(story.retrospective(fresh,82).dog=="dom","earned/reviewable story")
			for kind: String in ["before","counter_only","marker_only","wrong_type","missing_ending","range","fraction","not_finite"]:
				var raw := fresh.state.duplicate(true)
				raw.shards.dom=5;raw.focus="dom";raw.team=["dom","milo"]
				match kind:
					"before": raw.claimed=81
					"counter_only": raw.erase("dom_rescue")
					"marker_only": raw.dogs.erase("dom")
					"wrong_type": raw.dom_rescue=1
					"missing_ending": raw.seen.erase("epilogue:trai-dat-an-toan")
					"range": raw.claimed=987
					"fraction": raw.claimed=82.5
					"not_finite": raw.claimed=NAN
				var clean := Player.sanitize(raw)
				ck(not clean.dogs.has("dom") and not clean.shards.has("dom") and "dom" not in clean.team and clean.focus!="dom" and "story:dom" not in clean.seen and not clean.has("dom_rescue"),"unearned stripped "+kind)

func real_hazards() -> void:
	for n: int in [68,74,79]:
		var casts:=0;var stops:=0;var reason:=""
		var team := ["dom","tuyet","bao","bong","may"] if n!=74 else ["dom","may","bao","tuyet"]
		var level := 35 if n!=74 else 45
		var base := [19,27,20,18,24] if n!=74 else [16,27,15,25]
		var squad: Array[Dictionary] = []
		for id: String in team: squad.append(Progression.build_unit(id,{"level":level,"star":1,"gear":{}},{},team))
		for offset in 15:
			var f: Array[int] = []
			for x: int in base: f.append(15+((offset+x-15)%15))
			var stage:=Progression.stage_for_battle(n)
			var b:=DogBattle.create(stage,f,squad,Progression.foe_pm(n))
			var quiet:=DogBattle.create(stage,f,squad,Progression.foe_pm(n))
			quiet.record_events=false
			var result:=b.run();var twin:=quiet.run()
			ck(result==twin,"events do not affect simulation")
			var acts := 0
			for evt: Dictionary in b.events:
				if evt.actor==0: acts+=1
				if evt.skill=="brace":
					casts+=1
					ck(evt.target!=evt.actor and acts%4==0,"different ally on a real fourth own action")
				for e: Dictionary in evt.effects:
					if e.kind=="brace_stop":
						stops+=1
						ck((e.source=="gust" and n==68) or (e.source=="magnet" and n==74),"warned hazard only")
						for other: Dictionary in evt.effects:
							ck(not (other.unit==e.unit and other.kind=="push"),"one real displacement stopped")
						reason="%s@%s"%[e.source,evt.tick]
		print("C13 Bám chân real M",n,": casts=",casts," stops=",stops," example=",reason)
		ck((casts>0 and stops>0) if n!=79 else (casts==0 and stops==0),"real threat vs unthreatened fallback")

func micro(stage_id:int, form:Array[int], level:int=1) -> DogBattle:
	var team:=["dom","muc","bap"];team.resize(form.size())
	var squad:Array[Dictionary]=[]
	for id:String in team: squad.append(Progression.build_unit(id,{"level":level,"star":1,"gear":{}},{},team))
	squad[0].first_skill_pm=1500
	return DogBattle.create(Progression.stage_for_battle(stage_id),form,squad,1000)


func rules() -> void:
	for pair:Array in [[1,10],[15,11],[25,12],[40,13]]:
		var b:=micro(69,[20,15],pair[0]);var caster:=b.units[0];var target:=b.units[1];var storm:=b.units[2]
		b.tick=10; b._gust_turn(storm);caster.charge=3;caster.gauge=1000;b._turn(caster)
		var duration:=int(pair[1])
		ck(target.brace_until==10+duration,"fixed per-tier duration independent of first skill meal "+str(pair))
		ck(caster.skill_used and caster.charge==0 and not b._brace(caster),"no stacking")
		var hp:=target.hp;var cell:=target.cell
		b.tick=target.brace_until-1
		caster.hp=0;b._remove_fallen(caster)
		b._gust_turn(storm)
		ck(target.cell==cell and target.hp<hp and target.brace_until==-1,"last protected tick: caster gone but genuine damage and no slide")
		ck(not b._consume_brace(target,"gust"),"consumed once")
	var expired:=micro(69,[20,15]);var a:=expired.units[0];var t:=expired.units[1];var storm:=expired.units[2]
	expired._gust_turn(storm);ck(expired._brace(a),"valid warned target")
	expired.tick=t.brace_until;expired._gust_turn(storm)
	ck(t.cell==16,"expiry tick itself unprotected")
	var lethal:=micro(69,[20,15]);a=lethal.units[0];t=lethal.units[1];storm=lethal.units[2]
	lethal._gust_turn(storm);lethal._brace(a);t.hp=1;lethal._gust_turn(storm)
	ck(t.hp==0 and t.cell==15 and t.brace_until==-1,"damage precedes displacement; fallen target cannot consume")
	var plain:=micro(79,[20,15]);a=plain.units[0];a.charge=3;a.gauge=1000;plain._turn(a)
	ck(a.charge==0 and not a.skill_used and plain.events.back().skill=="" and plain.events.back().kind in ["attack","move","wait"],"no warning: ordinary fourth action without benefit")
	# Both eligible allies want cell17 towards anchor12. First guarded dog must
	# not reserve the cell he does not use: the second may enter the same release.
	var m:=micro(74,[25,16,18]);var magnet:DogUnit=m.units[3]
	m._magnet_turn(magnet);m.units[1].brace_until=10
	m._magnet_turn(magnet)
	ck(m.units[1].cell==16 and m.units[2].cell==17,"prevented magnet step never reserves tile from next dog")


func _init() -> void:
	check_arrival(["milo","vang","bap","muc","lap"])
	check_arrival(["milo","vang","bap","muc"])
	real_hazards()
	rules()
	print(("FAIL" if failed else "PASS"), " test_c13_dom ",checks," checks, ",failed," failures")
	quit(1 if failed else 0)
