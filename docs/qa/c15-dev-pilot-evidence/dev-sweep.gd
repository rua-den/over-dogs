extends SceneTree
const ROOT="../docs/plans/evidence/frontiers"
const TEMP="/tmp/c15-dev-evidence/fixture-runtime"
func _initialize()->void:
	var row:={"id":87,"chapter":15,"name":"Kho dưới mái","goal":"supply_guard","tune_pm":400,"blocked_cells":[20,24,27],"supply":{"cells":[20,24,27],"keep_min":2,"raider_starts":[7]},"foes":[{"foe":"chuot-lau","cell":7},{"foe":"bo","cell":10},{"foe":"coc","cell":14},{"foe":"doi-kho","cell":2}],"tip":"Giữ ít nhất hai thùng."}
	var encounter:=Progression.encounter_from_row(row)
	var same_forms:Array=[[],[],[]]
	var inp:=FileAccess.open("/tmp/c15-dev-evidence/dev-matrix.jsonl",FileAccess.READ)
	while not inp.eof_reached():
		var line:=inp.get_line()
		if line.is_empty():continue
		var rec: Dictionary=JSON.parse_string(line)
		if int(rec.count)!=5:continue
		if same_forms[int(rec.profile)].size()>=100:continue
		var f:Array[int]=[]
		f.assign(rec.formation)
		same_forms[int(rec.profile)].append(f)
	var trace:=FileAccess.open("/tmp/c15-dev-evidence/dev-sweep.jsonl",FileAccess.WRITE)
	var total:=0
	for i in 3:
		var state:=SaveStore.new(TEMP.path_join(str(i))).load_state()
		var p:=Player.new(state.player,func()->String:return "2026-12-27")
		assert(p.state.claimed==86)
		var squad:=p.restoration_squad(86,p.state.team)
		for tune in [400,500,600,700,800,900,1000,1100,1200]:
			var pm:=Progression.foe_pm_with_tune(87,tune)
			var wins:=0
			var reasons:={}
			var masks:={}
			for f in same_forms[i]:
				var b:=DogBattle.create(encounter,f,squad,pm)
				assert(b!=null)
				b.record_events=false
				var result:=b.run()
				if result.outcome=="won":wins+=1
				var key:String=result.reason
				reasons[key]=int(reasons.get(key,0))+1
				var mask:String=str(result.supply.stolen_cells)
				masks[mask]=int(masks.get(mask,0))+1
				total+=1
				trace.store_line(JSON.stringify({"profile":i,"tune":tune,"formation":f,"outcome":result.outcome,"reason":key,"ticks":result.ticks,"intact":result.supply.intact,"stolen_cells":result.supply.stolen_cells}))
			print("SWEEP ",i," ",tune," wins ",wins,"/100 ",JSON.stringify(reasons)," stolen ",JSON.stringify(masks))
	trace.close()
	print("DEV_SWEEP ",total," comparison fixtures; no changes to authored stage")
	quit(0)
