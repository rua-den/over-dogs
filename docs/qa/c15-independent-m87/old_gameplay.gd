extends SceneTree
func _init() -> void:
	var p:=Player.new(Player.default_state(),func():return "2026-12-28")
	var ids:=["milo","vang","muc","bap","lap"]
	p.state.dogs.clear()
	p.state.team=ids.duplicate()
	for id:String in ids: p.state.dogs[id]={"level":26,"star":1,"gear":{}}
	p.state.focus="vang"
	var tested:=0; var ev_total:=0; var ticks_total:=0; var rows:Array=[]; var skipped:Array=[]; var insects:=0
	var b:=FileAccess.open(OS.get_environment("OD_ADVISOR_ROWS"),FileAccess.WRITE)
	assert(b!=null)
	for n in range(1,GameData.stage_count()+1):
		var row:=Progression.stage_for_battle(n)
		var squad:=p.squad_for_stage(n)
		var local_insects:=0
		for item:Dictionary in row.foes:
			if item.get("id","")=="chau-chau": local_insects+=1
		insects+=local_insects
		for f:Array in [[22,16,18,25,29],[22,18,16,29,25]]:
			var form:Array[int]=[];form.assign(f)
			var err:=DogBattle.check(row,form,squad,Progression.foe_pm(n))
			if not err.is_empty(): skipped.append([n,f,err]);continue
			var sim:=DogBattle.create(row,form,squad,Progression.foe_pm(n))
			var result:=sim.run()
			var fast:=DogBattle.create(row,form,squad,Progression.foe_pm(n))
			fast.record_events=false
			if fast.run()!=result: printerr("record mismatch ",n);quit(2);return
			var evsha=JSON.stringify(sim.events).sha256_text()
			var digest=JSON.stringify(result).sha256_text()
			ev_total+=sim.events.size();ticks_total+=sim.tick;tested+=1
			var trace:=[n,form,sim.events.size(),sim.tick,evsha,digest,local_insects,sim.outcome,sim.reason]
			b.store_line(JSON.stringify(trace));rows.append(trace)
	if tested<150 or insects!=20: printerr("COVERAGE GAP ",tested," ",insects);quit(3);return
	print("ADVISOR_BASELINE fights=",tested," stages=",GameData.stage_count()," events=",ev_total," ticks=",ticks_total," insect placements=",insects," aggregate=",JSON.stringify(rows).sha256_text()," skipped=",JSON.stringify(skipped))
	quit()
