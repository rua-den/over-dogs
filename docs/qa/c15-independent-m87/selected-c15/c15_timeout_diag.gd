extends SceneTree
func _init()->void:
 var d:=OS.get_environment("C15_FRONTIERS").path_join("2")
 var w:=SaveStore.new(d).load_state();var p:=Player.new(w.player,func():return "2026-12-27")
 var roster:Array=p.state.team.duplicate()
 for id:String in roster:
  for s:String in GameData.SLOTS:
   if p.state.dogs[id].gear.has(s):p.equip(id,s,"")
 var row:={"id":90,"chapter":15,"name":"original rejected M90 timeout probe","goal":"supply_guard","tune_pm":400,"blocked_cells":[20,24,27],"supply":{"cells":[20,24,27],"keep_min":2,"raider_starts":[7,10,14]},"foes":[{"foe":"chuot","cell":10},{"foe":"chuot-lau","cell":14},{"foe":"chuot-lau","cell":7},{"foe":"bo","cell":0},{"foe":"qua","cell":4}]}
 var stage:=Progression.encounter_from_row(row)
 var format:Array[int]=[19,29,26,17,28]
 var b:=DogBattle.create(stage,format,p.restoration_squad(86,roster),6635)
 var snapshots:Array=[]
 while b.outcome=="":
  b.step()
  if b.tick%10==0 or b.outcome!="":
   var live:Array=[]
   for u:DogUnit in b.units:
    if u.hp>0:live.append({"id":u.id,"roster":u.roster_id,"foe":u.is_foe,"cell":u.cell,"hp":u.hp,"range":u.range,"gauge":u.gauge,"acts":u.acts})
   snapshots.append({"tick":b.tick,"live":live,"supply":b.result().get("supply",{})})
 var out:={"result":b.result(),"events_sha256":JSON.stringify(b.events).sha256_text(),"snapshots":snapshots,"events":b.events}
 var f:=FileAccess.open(OS.get_environment("C15_ORACLE_OUT"),FileAccess.WRITE);f.store_string(JSON.stringify(out,"  "));f.close()
 print("DIAG ",JSON.stringify(b.result())," sha=",out.events_sha256," live=",snapshots.back())
 quit()
