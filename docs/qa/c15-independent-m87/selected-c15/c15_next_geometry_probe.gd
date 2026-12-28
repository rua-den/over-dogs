extends SceneTree
## Independent M87 test-data harness. Uses actual DogBattle, not internal objective helper.
const STORES:Array[int]=[20,24,27]
const FREE:Array[int]=[15,16,17,18,19,21,22,23,25,26,28,29]
var checks:=0
var fail:=0
var warnings:=0
var cancels:=0
var steals:=0
var rounds:=0
var events_seen:=0
var ticks_seen:=0
var result_log:FileAccess
var groups:Dictionary={}
var first_examples:Dictionary={}
var branch_row:Dictionary
var pm:int
var event_schema:Dictionary={}
var contrasts:Dictionary={}
var synthetic_results:Dictionary={}
var quick:=false
var reason_won:="supplies_secured"
var reason_lost:="supplies_lost"
var effect_warn:="supply_warn"
var effect_steal:="supply_steal"
var effect_cancel:="supply_cancel"
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:
  fail+=1
  if fail<=20:printerr("ADVISOR_FAIL: ",msg)
func adj(a:int,b:int)->bool:
 @warning_ignore("integer_division")
 return a>=0 and a<30 and b>=0 and b<30 and absi(a/5-b/5)+absi(a%5-b%5)==1
func adjacent_dog(q:Array,idx:int)->bool:
 for u:Dictionary in q:
  if not u.foe and u.hp>0 and adj(u.cell,q[idx].cell):return true
 return false
func state_units(b:DogBattle)->Array:
 var a:Array=[]
 for u:DogUnit in b.units:
  a.append({"foe":u.is_foe,"cell":u.cell,"hp":u.hp,"speed":u.speed,"gauge":u.gauge,"acts":u.acts,"roster":u.roster_id})
 return a
func snapshot_equal(b:DogBattle,q:Array,key:String)->void:
 ck(b.units.size()==q.size(),key+" count")
 for u:DogUnit in b.units:
  var v:Dictionary=q[u.id]
  ck(u.cell==v.cell and u.hp==v.hp and u.gauge==v.gauge and u.acts==v.acts,key+" replay state "+str(u.id)+" got "+str([u.cell,u.hp,u.gauge,u.acts])+" predicted "+str([v.cell,v.hp,v.gauge,v.acts]))
func path_choice(q:Array,idx:int,remaining:Array,walls:Array)->Dictionary:
 # single independently constructed BFS with shortest path+first step per cell.
 var origin:int=q[idx].cell
 var occupied:Dictionary={}
 for u:Dictionary in q:
  if u.hp>0:occupied[u.cell]=true
 for w:int in walls:occupied[w]=true
 occupied.erase(origin)
 var dist:Dictionary={origin:0};var first:Dictionary={origin:-1}
 var todo:Array[int]=[origin]
 var h:=0
 while h<todo.size():
  var c:=todo[h];h+=1
  for t:int in [c+5,c-1,c+1,c-5]:
   if adj(c,t) and not occupied.has(t) and not dist.has(t):
    todo.append(t);dist[t]=int(dist[c])+1;first[t]=t if c==origin else first[c]
 var best:=999;var target:=-1;var step:=-1
 var ordered_remaining:=remaining.duplicate();ordered_remaining.sort()
 for store:int in ordered_remaining:
  # For minimum-distance neighbor, choose earliest discovered in BFS queue.
  for c:int in todo:
   if adj(c,store):
    var d:=int(dist[c])
    if d<best:best=d;target=store;step=first[c]
    break
 return {"dist":best,"target":target,"step":step}
func pending_valid(q:Array,a:int,store:int,remaining:Array)->bool:
 return q[a].hp>0 and store in remaining and adj(q[a].cell,store) and not adjacent_dog(q,a)
func actor_expected(q:Array,cursor:int)->int:
 for i in range(cursor,q.size()):
  if q[i].hp>0 and q[i].gauge>=1000:return i
 return -1
func cell_empty(q:Array,cell:int)->bool:
 for u:Dictionary in q:
  if u.hp>0 and u.cell==cell:return false
 return true
func oracle_round(b:DogBattle,key:String)->Dictionary:
 var q:=state_units(b)
 var stores:Array=b.stage.supply.cells.duplicate();stores.sort()
 var intact:Array=stores.duplicate()
 var stolen:Array=[]
 var raiders:Array=[]
 for i in q.size():
  if q[i].foe and q[i].cell in b.stage.supply.raider_starts:raiders.append(i)
 var warned:Dictionary={}
 var start_warn:=warnings;var start_steal:=steals;var start_cancel:=cancels
 var expected_outcome:="";var expected_reason:=""
 var limits:=int(b.stage.get("max_ticks",300))
 while b.outcome=="":
  for u:Dictionary in q:
   if u.hp>0:u.gauge+=u.speed
  var start:=b.events.size()
  b.step();ticks_seen+=1
  var cursor:=0
  for ei in range(start,b.events.size()):
   var e:Dictionary=b.events[ei];var actor:=int(e.actor);events_seen+=1
   ck(expected_outcome=="",key+" extra action after terminal")
   ck(actor==actor_expected(q,cursor),key+" skipped/out-of-order actor "+str(actor))
   ck(int(e.tick)==b.tick,key+" event tick")
   cursor=actor+1
   q[actor].gauge-=1000;q[actor].acts+=1
   var must:="none";var target:=-1;var dest:=-1
   if actor in raiders:
    if adjacent_dog(q,actor):must="intercepted"
    elif warned.has(actor) and pending_valid(q,actor,int(warned[actor]),intact):
     must="steal";target=int(warned[actor])
    else:
     var path:=path_choice(q,actor,intact,b.stage.get("blocked_cells",[]))
     target=path.target;dest=path.step
     if target>=0:must="warn" if int(path.dist)==0 else "step"
     else:must="fallback"
   var new_cancels:Dictionary={}
   var action_kinds:Array=[]
   var actual_target:=-1
   var actor_move:=-1
   var actor_damage:=0
   for fx:Dictionary in e.effects:
    var u:=int(fx.unit);var kind:=str(fx.kind);var before:=int(fx.from);var after:=int(fx.to)
    if kind not in event_schema:event_schema[kind]=fx.duplicate(true)
    ck(u>=0 and u<q.size(),key+" invalid unit")
    if u<0 or u>=q.size():continue
    match kind:
     "move","push":
      ck(before==int(q[u].cell),key+" movement from wrong cell")
      ck(after>=0 and after<30 and after not in b.stage.get("blocked_cells",[]) and cell_empty(q,after),key+" move into occupied or crate")
      q[u].cell=after
      if actor==u:actor_move=after
     "damage","heal":
      ck(before==int(q[u].hp),key+" HP effect discontinuity")
      q[u].hp=after
      if kind=="damage" and q[actor].foe:actor_damage+=1
     "gauge":
      ck(before==int(q[u].gauge),key+" gauge effect discontinuity")
      q[u].gauge=after
     "faint":
      ck(q[u].hp==0,key+" faint without zero HP")
     _:
      if kind==effect_warn:
       warnings+=1
       action_kinds.append(kind)
       actual_target=before
       ck(after==-1 and u==actor and actor in raiders and not warned.has(actor) and pending_valid(q,actor,before,intact),key+" invalid warn")
       warned[u]=before
      elif kind==effect_steal:
       steals+=1
       action_kinds.append(kind)
       actual_target=before
       ck(after==-1,key+" steal schema")
       ck(u==actor and warned.has(u) and int(warned.get(u,-1))==actual_target and pending_valid(q,actor,actual_target,intact),key+" invalid steal")
       warned.erase(u);intact.erase(actual_target);stolen.append(actual_target)
      elif kind==effect_cancel:
       cancels+=1
       ck(warned.has(u) and int(warned.get(u,-1))==before and after==-1 and not new_cancels.has(u),key+" cancel without pending or duplicate")
       new_cancels[u]=int(warned.get(u,-1))
   # Cancellations checked independently after final actor state, before subsequent actor.
   var required_cancel:Dictionary={}
   for u:Variant in warned:
    if not pending_valid(q,int(u),int(warned[u]),intact):required_cancel[u]=warned[u]
   ck(new_cancels==required_cancel,key+" stale/counterfeit cancellation expected "+str(required_cancel)+" actual "+str(new_cancels))
   for u:Variant in new_cancels:warned.erase(u)
   ck(action_kinds.size()<=1,key+" multiple supply actions per ATB")
   if actor in raiders:
    if must=="warn":
     ck(action_kinds==[effect_warn] and actual_target==target and actor_move<0 and actor_damage==0,key+" expected warn "+str(target))
    elif must=="steal":
     ck(action_kinds==[effect_steal] and actual_target==target and actor_move<0 and actor_damage==0,key+" expected steal "+str(target))
    elif must=="step":
     ck(action_kinds.is_empty() and actor_move==dest and actor_damage==0,key+" expected step "+str(dest)+" got "+str(actor_move))
    elif must=="intercepted":
     ck(action_kinds.is_empty() and actor_move<0,key+" theft/movement despite adjacent ally")
    else:
     ck(action_kinds.is_empty(),key+" warn/take while no reachable target")
   var ally_count:=0;var enemy_count:=0
   for u:Dictionary in q:
    if u.hp<=0:continue
    if u.foe:enemy_count+=1
    else:ally_count+=1
   if ally_count==0:expected_outcome="lost";expected_reason="allies_ko"
   elif intact.size()<int(b.stage.supply.keep_min):expected_outcome="lost";expected_reason=reason_lost
   elif enemy_count==0:expected_outcome="won";expected_reason=reason_won
  if expected_outcome=="":
   ck(actor_expected(q,cursor)==-1,key+" remaining due actor omitted")
   if b.tick>=limits:expected_outcome="lost";expected_reason="timeout"
  ck(b.outcome==expected_outcome,key+" wrong terminal actual "+str([b.outcome,b.reason])+" expected "+str([expected_outcome,expected_reason]))
  if expected_outcome!="":ck(b.reason==expected_reason,key+" terminal reason "+b.reason)
  snapshot_equal(b,q,key+" @"+str(b.tick))
  if b.tick>limits:break
 var r:=b.result()
 var result_supply:Dictionary=r.get("supply",{})
 stolen.sort()
 ck(result_supply.get("intact",-1)==intact.size() and result_supply.get("required",-1)==b.stage.supply.keep_min and result_supply.get("stolen_cells",[])==stolen,key+" result supply")
 return {"result":r,"warnings":warnings-start_warn,"cancels":cancels-start_cancel,"steals":steals-start_steal,"stolen":stolen}
func formation(n:int,rng:RandomNumberGenerator)->Array[int]:
 var a:Array[int]=FREE.duplicate()
 var f:Array[int]=[]
 for i in n:f.append(a.pop_at(rng.randi_range(0,a.size()-1)))
 return f
func fight_one(p:Player,stage:Dictionary,ids:Array,f:Array[int],group:String,key:String,scale:int,full_oracle:bool=true)->Dictionary:
 var value:=p.restoration_squad(86,ids)
 ck(value.size()==ids.size(),key+" canonical owned subset")
 var err:=DogBattle.check(stage,f,value,scale)
 ck(err=="",key+" valid setup rejected "+err)
 if err!="":return {}
 var b:=DogBattle.create(stage,f,value,scale)
 if b==null:ck(false,key+" null battle");return {}
 var observed:Dictionary
 if full_oracle:observed=oracle_round(b,key)
 else:observed={"result":b.run()}
 var other:=DogBattle.create(stage,f,value,scale)
 other.record_events=false
 ck(other.run()==observed.result,key+" record-off diverged")
 var r:Dictionary=observed.result;var cnt:int=int(r.get("supply",{}).get("intact",-1))
 var tally:Dictionary=groups.get(group,{"N":0,"win":0,"lose":0,"intact3":0,"intact2":0,"loss_supply":0,"warned":0,"cancelled":0,"stolen":0,"timeout":0})
 tally.N+=1;tally.win+=int(r.outcome=="won");tally.lose+=int(r.outcome=="lost")
 tally.intact3+=int(cnt==3 and r.outcome=="won");tally.intact2+=int(cnt==2 and r.outcome=="won")
 tally.loss_supply+=int(r.reason==reason_lost);tally.timeout+=int(r.reason=="timeout")
 tally.warned+=int(observed.get("warnings",0));tally.cancelled+=int(observed.get("cancels",0));tally.stolen+=int(observed.get("steals",0))
 groups[group]=tally
 var row={"group":group,"key":key,"formation":f,"ids":ids,"ticks":b.tick,"reason":r.reason,"outcome":r.outcome,"intact":cnt,"warns":observed.get("warnings",0),"cancels":observed.get("cancels",0),"stolen":observed.get("stolen",[]),"events_sha256":JSON.stringify(b.events).sha256_text()}
 if not first_examples.has(group+"/"+r.outcome+"/"+str(cnt)):first_examples[group+"/"+r.outcome+"/"+str(cnt)]=row
 result_log.store_line(JSON.stringify(row));rounds+=1
 return row
func contrasted(p:Player,s:Dictionary,ids:Array,f:Array[int],orig:Dictionary,ix:int)->bool:
 # Only one dog relocates into a free tile; all roles/build/meal unchanged.
 var gid:="P%d/contrast"%ix
 for i in range(f.size()):
  for dest:int in FREE:
   if dest in f:continue
   var a:=f.duplicate();a[i]=dest
   var result:=fight_one(p,s,ids,a,gid,gid+"/"+str(i)+"/"+str(dest),pm)
   if result.is_empty():continue
   if (orig.outcome=="lost" and result.outcome=="won") or (orig.outcome=="won" and (result.outcome!=orig.outcome or result.intact!=orig.intact)):
    contrasts[str(ix)]={"same_order":ids,"original":orig,"new":result,"single_relocation_index":i}
    return true
 return false
func synthetic(stage:Dictionary,value:Array[Dictionary],formation_data:Array[int],k:String,scale:int)->Dictionary:
 var err:=DogBattle.check(stage,formation_data,value,scale)
 ck(err=="","synthetic legal check "+k+" "+err)
 if err!="":return {}
 var b:=DogBattle.create(stage,formation_data,value,scale)
 if b==null:ck(false,k+" null");return {}
 var got:=oracle_round(b,k)
 var other:=DogBattle.create(stage,formation_data,value,scale);other.record_events=false
 ck(got.result==other.run(),k+" record-off parity")
 synthetic_results[k]={"observed":got,"events_sha256":JSON.stringify(b.events).sha256_text()}
 return got
func synthetic_boundaries(p:Player)->void:
 var roster:Array=p.state.team.duplicate()
 var full:=p.restoration_squad(86,roster)
 var norm:=Progression.encounter_from_row(branch_row)
 var default_f:Array[int]=[22,16,18,25,29]
 var blocked_f:Array[int]=[20,16,18,25,29]
 ck(DogBattle.check(norm,blocked_f,full,pm)!="","deployment cannot overlap crate")
 for bad in [
    {"cells":[20,20,27],"keep_min":2,"raider_starts":[7]},
    {"cells":[20,24,30],"keep_min":2,"raider_starts":[7]},
    {"cells":[20,24,27],"keep_min":3,"raider_starts":[7]},
    {"cells":[20,24,27],"keep_min":2,"raider_starts":[10]},
    {"cells":[20,24,27],"keep_min":2,"raider_starts":[7,7]},
    {"cells":[20,24,27],"keep_min":2,"raider_starts":[false]},
    {"cells":[20,24,27],"keep_min":2,"raider_starts":[13]},
    {"cells":[20,24,25],"keep_min":2,"raider_starts":[7]},
    []]:
  var bad_stage:=norm.duplicate(true);bad_stage.supply=bad
  ck(DogBattle.check(bad_stage,default_f,full,pm)!="","malformed private metadata "+str(bad))
 var invalid_default:=norm.duplicate(true);invalid_default.supply.cells=[20,24,25];invalid_default.blocked_cells=[20,24,25]
 var free_alternate:Array[int]=[22,16,18,26,29]
 ck(DogBattle.check(invalid_default,free_alternate,full,pm)!="","crate cannot overlap DEFAULT even if actual layout avoids it")
 var stale:=norm.duplicate(true);stale.goal="eliminate"
 ck(DogBattle.check(stale,default_f,full,pm)!="","new metadata cannot leak other goal")
 var old_wall:=Progression.stage_for_battle(1)
 old_wall.blocked_cells=[20]
 ck(DogBattle.check(old_wall,default_f,full,Progression.foe_pm(1))!="","old goal wall still forbidden allied side")
 var extra_wall:=norm.duplicate(true);extra_wall.blocked_cells.append(26)
 ck(DogBattle.check(extra_wall,default_f,full,pm)!="","non-store wall prohibited allied side")
 var slow:=p.restoration_squad(86,roster.slice(0,1))
 slow[0].speed=1
 slow[0].start_gauge=0
 slow[0].skill={}
 var s:=branch_row.duplicate(true)
 s.foes=[{"foe":"chuot-lau","cell":7}]
 var safe_left:Array[int]=[15]
 var one:=synthetic(Progression.encounter_from_row(s),slow,safe_left,"single-raider-two-thefts",pm)
 ck(not one.is_empty() and one.result.reason==reason_lost and one.steals==2,"one rat can complete two legitimate theft sequences")
 var pair:=s.duplicate(true)
 pair.foes=[{"foe":"chuot-lau","cell":10},{"foe":"chuot-lau","cell":14}]
 pair.supply.raider_starts=[10,14]
 var central:Array[int]=[22]
 var two:=synthetic(Progression.encounter_from_row(pair),slow,central,"two-raider-terminal",pm)
 ck(not two.is_empty() and two.result.reason==reason_lost and two.steals==2,"two rats cause second terminal theft")
 # Exact third basic attack on tick300 at actual easy scale; same legal scenario
 # bounded at 299 proves no premature resolution from intact stores.
 var end:=s.duplicate(true)
 end.foes=[{"foe":"chuot-lau","cell":12}]
 end.supply.raider_starts=[12]
 var victim:=Progression.encounter_from_row(end)
 var three_attack:=slow.duplicate(true)
 three_attack[0].speed=10
 three_attack[0].hp=1000000
 three_attack[0].power_m=25000
 three_attack[0].set4=""
 three_attack[0].start_gauge=0
 three_attack[0].start_shield=0
 three_attack[0].range=1
 var engage:Array[int]=[17]
 var win300:=synthetic(victim,three_attack,engage,"win-actual-tick300",1000)
 ck(not win300.is_empty() and win300.result.outcome=="won" and win300.result.ticks==300,"last permissible action wins")
 var slower:=three_attack.duplicate(true);slower[0].speed=9
 var late:=synthetic(victim,slower,engage,"third-action-beyond-tick300",1000)
 ck(not late.is_empty() and late.result.reason=="timeout" and late.result.ticks==300 and late.steals==0,"untouched crates cannot win / no premature victory")
 var fragile:=slow.duplicate(true)
 fragile[0].hp=1
 fragile[0].set4=""
 fragile[0].start_shield=0
 var wipe:=synthetic(victim,fragile,engage,"allies-ko-with-stores",1000)
 ck(not wipe.is_empty() and wipe.result.reason=="allies_ko" and wipe.steals==0,"wipe outranks intact stores")

func _init()->void:
 quick=OS.get_environment("C15_ORACLE_QUICK")=="1"
 var output:=OS.get_environment("C15_ORACLE_OUT")
 var dir:=OS.get_environment("C15_FRONTIERS")
 if output.is_empty() or dir.is_empty():printerr("Missing fixture/output parameters");quit(2);return
 result_log=FileAccess.open(output.path_join("cases.jsonl"),FileAccess.WRITE)
 ck(GameData.stage_count()==86,"no authored stage append")
 ck(GameData.validate().is_empty(),"old production registry")
 var n:=int(OS.get_environment("C15_ROUTE_VARIANT"))
 branch_row={"id":n,"chapter":15,"name":"Detached planning fixture","goal":"supply_guard","tune_pm":400,"blocked_cells":STORES.duplicate(),"supply":{"cells":STORES.duplicate(),"keep_min":2,"raider_starts":[]}}
 if n==88:
  branch_row.foes=[{"foe":"chuot-lau","cell":10},{"foe":"chuot","cell":14},{"foe":"bo","cell":7},{"foe":"qua","cell":2}]
  branch_row.supply.raider_starts=[10,14];branch_row.tune_pm=404
 elif n==89:
  branch_row.foes=[{"foe":"chuot-lau","cell":6},{"foe":"chuot-lau","cell":8},{"foe":"coc","cell":10},{"foe":"bo","cell":14},{"foe":"doi-kho","cell":2}]
  branch_row.supply.raider_starts=[6,8];branch_row.blocked_cells.append_array([11,13]);branch_row.tune_pm=405
 elif n==90:
  branch_row.foes=[{"foe":"chuot","cell":10},{"foe":"chuot-lau","cell":14},{"foe":"chuot-lau","cell":7},{"foe":"bo","cell":0},{"foe":"qua","cell":4}]
  branch_row.supply.raider_starts=[7,10,14];branch_row.tune_pm=400
 else:printerr("explicit detached stage 88/89/90 required");quit(2);return
 var geometry:=OS.get_environment("C15_GEOMETRY")
 if geometry=="M89-side":
  branch_row.foes[0].cell=10;branch_row.foes[1].cell=14;branch_row.foes[2].cell=6;branch_row.foes[3].cell=8
  branch_row.supply.raider_starts=[10,14]
 elif geometry=="M90-center-forward":
  branch_row.foes[2].cell=12;branch_row.supply.raider_starts=[10,12,14]
 elif geometry=="M90-support-screen":
  branch_row.foes[3].cell=11;branch_row.foes[4].cell=13
 else:printerr("invalid geometry proposal");quit(2);return
 var stage:=Progression.encounter_from_row(branch_row)
 ck(stage.has("supply"),"normalized detached supply row")
 if not stage.has("supply"):printerr("invalid authored row");quit(3);return
 var eco:Dictionary=GameData.economy().foe_pm
 pm=1000
 for i in range(2,n+1):pm=Progression._mul(pm,int(eco.early_pm if i<=eco.early_last else eco.late_pm))
 if n%int(eco.boss_every)==0:pm=Progression._mul(pm,int(eco.boss_pm))
 pm=Progression._mul(pm,int(branch_row.tune_pm))
 ck(pm==Progression.foe_pm_with_tune(n,branch_row.tune_pm),"detached exact canonical scale including M90 multiplier")
 var starting:Array[int]=[22,16,18,25,29]
 for ix in 3:
  var save:=SaveStore.new(dir.path_join(str(ix)))
  var world:=save.load_state();var p:=Player.new(world.player,func():return "2026-12-27")
  ck(p.state.claimed==86 and p.owns_dom() and p.state.seen.has("epilogue:vuon-den-sang"),"authentic previous frontier")
  var state_digest:=JSON.stringify(p.state).sha256_text()
  var ids:Array=p.state.team.duplicate()
  ck("dom" not in ids and ids.size()==5,"old-only active team")
  var rng:=RandomNumberGenerator.new();rng.seed=1597639+ix*3358
  var fullseen:Dictionary={}
  var contrast_seed:Dictionary={}
  var group:="P%d/full"%ix
  for attempt in (8 if quick else 300):
   var f:=starting.duplicate() if attempt==0 else formation(5,rng)
   while fullseen.has(str(f)):f=formation(5,rng)
   fullseen[str(f)]=true
   var row:=fight_one(p,stage,ids,f,group,str(ix)+"/full/"+str(attempt),pm)
   if not row.is_empty() and (row.intact<3 or row.outcome=="lost") and (contrast_seed.is_empty() or (row.outcome=="lost" and contrast_seed.outcome!="lost")):contrast_seed=row
  if contrast_seed.is_empty():
   contrast_seed=fight_one(p,stage,ids,starting, "P%d/contrast-anchor"%ix,"anchor",pm)
  if not contrast_seed.is_empty() and not quick:
   var prev:Array[int]=[];prev.assign(contrast_seed.formation)
   contrasted(p,stage,ids,prev,contrast_seed,ix)
  for count in [4]:
   var smallseen:Dictionary={}
   for attempt in (50 if OS.get_environment("C15_PLAN_QUICK")=="1" else 100):
    var small:=formation(count,rng)
    while smallseen.has(str(small)):small=formation(count,rng)
    smallseen[str(small)]=true
    fight_one(p,stage,ids.slice(0,count),small,"P%d/%ddog"%[ix,count],str(ix)+"/"+str(count)+"/"+str(attempt),pm)
  var alternate:=Player.new(p.state.duplicate(true),func():return "2026-12-27")
  var alt_ids:=ids.duplicate();alt_ids[4]="dom"
  ck(alternate.set_team(alt_ids).ok,"optional owned dog only")
  for h in (20 if OS.get_environment("C15_PLAN_QUICK")=="1" else 50):
   var a:=formation(5,rng)
   fight_one(alternate,stage,alt_ids,a,"P%d/optional-dom"%ix,"dom/"+str(ix)+"/"+str(h),pm)
  # No campaign receipt or player mutation on private M87.
  ck(not p.claim_stage(n).ok and JSON.stringify(p.state).sha256_text()==state_digest,"private stage never writes or awards")
 result_log.close()
 var out:={"route_variant":OS.get_environment("C15_ROUTE_VARIANT"),"geometry":OS.get_environment("C15_GEOMETRY"),"draft_recipe":branch_row,"checks":checks,"fail":fail,"actual_rounds":rounds,"record_off_matches":rounds,"observed_ticks":ticks_seen,"actors":events_seen,"warning_effects":warnings,"cancel_effects":cancels,"steal_effects":steals,"foe_pm":pm,"groups":groups,"representatives":first_examples,"event_examples":event_schema,"same_power_contrasts":contrasts,"synthetic_results":synthetic_results}
 var w:=FileAccess.open(output.path_join("report.json"),FileAccess.WRITE);w.store_string(JSON.stringify(out,"  "));w.close()
 print("C15_PILOT_ORACLE ",JSON.stringify(out))
 quit(1 if fail else 0)
