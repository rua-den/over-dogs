extends SceneTree
const ROOT="../docs/plans/evidence/frontiers"
const TEMP="/tmp/c15-dev-evidence/fixture-runtime"
func _initialize()->void:
	var row:={"id":87,"chapter":15,"name":"Kho dưới mái","goal":"supply_guard","tune_pm":400,"blocked_cells":[20,24,27],"supply":{"cells":[20,24,27],"keep_min":2,"raider_starts":[7]},"foes":[{"foe":"chuot-lau","cell":7},{"foe":"bo","cell":10},{"foe":"coc","cell":14},{"foe":"doi-kho","cell":2}],"tip":"Giữ ít nhất hai thùng."}
	var encounter:=Progression.encounter_from_row(row)
	var pm:=Progression.foe_pm_with_tune(87,400)
	var focus:=FileAccess.open("/tmp/c15-dev-evidence/dev-matrix.jsonl",FileAccess.WRITE)
	var checks:=0
	for i in 3:
		var src:=ROOT.path_join(str(i)).path_join("save.json")
		var dst:=TEMP.path_join(str(i))
		DirAccess.make_dir_recursive_absolute(dst)
		DirAccess.copy_absolute(src,dst.path_join("save.json"))
		var state:=SaveStore.new(dst).load_state()
		var p:=Player.new(state.player,func()->String:return "2026-12-27")
		assert(p.state.claimed==86)
		var party:Array=p.state.team
		var before:=JSON.stringify(p.state)
		var rng:=RandomNumberGenerator.new()
		rng.seed=61123+i*202402
		for count in [5,4]:
			var ids:=party.slice(0,count)
			var squad:=p.restoration_squad(86,ids)
			var seen:={}
			var wins:=0
			var reasons:={}
			var masks:={}
			while seen.size() < (300 if count==5 else 100):
				var ai: Array[int] = [15,16,17,18,19,21,22,23,25,26,28,29]
				var f: Array[int]=[]
				for z in count:f.append(ai.pop_at(rng.randi_range(0,ai.size()-1)))
				if seen.has(str(f)):continue
				seen[str(f)]=1
				var b:=DogBattle.create(encounter,f,squad,pm)
				assert(b!=null)
				b.record_events=false
				var result:=b.run()
				if result.outcome=="won":wins+=1
				var key:String=result.reason
				reasons[key]=int(reasons.get(key,0))+1
				var mask:String=str(result.supply.stolen_cells)
				masks[mask]=int(masks.get(mask,0))+1
				focus.store_line(JSON.stringify({"profile":i,"count":count,"ids":ids,"formation":f,"outcome":result.outcome,"reason":key,"ticks":result.ticks,"intact":result.supply.intact,"stolen_cells":result.supply.stolen_cells}))
				checks+=1
			print("PROFILE ",i," count ",count," wins ",wins,"/",seen.size()," reasons ",JSON.stringify(reasons)," stolen ",JSON.stringify(masks))
		assert(before==JSON.stringify(p.state) and FileAccess.get_sha256(src)==FileAccess.get_sha256(dst.path_join("save.json")))
	focus.close()
	print("DEV_MATRIX ",checks," actual private fixtures")
	quit(0)
