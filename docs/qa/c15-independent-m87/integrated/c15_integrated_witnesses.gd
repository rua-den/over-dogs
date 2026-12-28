extends SceneTree
var checks:=0
var bad:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:bad+=1;printerr("FAIL ",label)
func data(path:String)->Dictionary:
 var src:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
 return GameData._ints(src) if src is Dictionary else {}
func _init()->void:
 var work:=OS.get_environment("C15_WITNESS_WORK")
 var fixture_dir:=OS.get_environment("C15_FRONTIERS")
 var recipe:=data(work.path_join("C15_SELECTED_ROWS.json"))
 var reports:Dictionary={87:"c15-route-right/report.json",88:"c15-plan-88/report.json",89:"c15-plan-89-side/report.json",90:"c15-plan-90-screen-quick/report.json"}
 var traces:Array=[]
 for row:Dictionary in recipe.rows:
  var n:int=row.id
  var authored:=GameData.stage(n)
  for key:String in ["id","chapter","name","boss","goal","foes","tune_pm","blocked_cells","supply"]:ck(authored.get(key)==row.get(key),"exact integrated authored "+str([n,key]))
  if n==90:ck(authored.get("first_clear_epilogue")==recipe.pending_final_story_epilogue,"exact neutral closing story")
  var stage:=Progression.stage_for_battle(n)
  var scale:=Progression.foe_pm(n)
  var r:=data(work.path_join(reports[n]))
  ck(not stage.is_empty() and scale==r.foe_pm,"exact selected recipe/scale "+str(n))
  if stage.is_empty():continue
  for ix in 3:
   var w:=SaveStore.new(fixture_dir.path_join(str(ix))).load_state()
   var p:=Player.new(w.player,func():return "2026-12-27")
   var ids:Array=p.state.team.duplicate()
   var s:=p.restoration_squad(86,ids)
   var f:Array[int]=[22,16,18,25,29]
   var b:=DogBattle.create(stage,f,s,scale)
   var out:=b.run()
   ck(b.restoration_finished() and out.outcome=="won" and out.supply.intact==3 and b.tick==recipe.native_all_3_intact_default_tick_by_profile[str(n)][ix],"actual default row "+str([n,ix]))
   var warning_count:=0
   for e:Dictionary in b.events:
    for fx:Dictionary in e.effects:
     if fx.kind=="supply_warn":warning_count+=1
   ck(warning_count==0,"actual default warning count")
   var contrast:Dictionary=r.same_power_contrasts[str(ix)]
   var pairs:Array=[]
   for item:Dictionary in [contrast.original,contrast.new]:
    var cells:Array[int]=[];cells.assign(item.formation)
    var q:=DogBattle.create(stage,cells,s,scale);var result:=q.run()
    var sha:=JSON.stringify(q.events).sha256_text()
    ck(q.restoration_finished() and result.outcome==item.outcome and result.supply.intact==item.intact and q.tick==item.ticks and sha==item.events_sha256,"exact contrast rerun "+str([n,ix]))
    pairs.append({"cells":cells,"result":result,"actual_events":q.events,"events_sha256":sha})
   traces.append({"stage":n,"profile":ix,"same_owned_squad":s,"same_squad_sha256":JSON.stringify(s).sha256_text(),"default_ticks":b.tick,"default_intact":out.supply.intact,"default_warnings":warning_count,"paired_strategies":pairs})
 var out:=FileAccess.open(work.path_join("C15_INTEGRATED_WITNESSES.json"),FileAccess.WRITE)
 out.store_string(JSON.stringify({"checks":checks,"failures":bad,"witnesses":traces},"  "));out.close()
 print("SELECTED WITNESS ",traces.size()," pairs with actual events, checks=",checks," bad=",bad)
 quit(1 if bad else 0)
