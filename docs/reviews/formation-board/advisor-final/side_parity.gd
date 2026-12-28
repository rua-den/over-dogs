extends SceneTree
const FORM:Array[int]=[17,16,27,19,18]
const FORM2:Array[int]=[22,16,18,25,29]
const WEEK_TEAM:Array[String]=["vang","muc","bap","lap","milo"]
const TODAY="2026-12-27"
var checks:=0
var fails:=0
var output:FileAccess
var ticks:=0
var events:=0
var pairs:=0
func ck(v:bool,s:String)->bool:
 checks+=1
 if not v:fails+=1;printerr("SIDE_FAIL ",s)
 return v
func sh(v:Variant)->String:return JSON.stringify(v).sha256_text()
func pair(stage:Dictionary,squad:Array[Dictionary],form:Array[int])->DogBattle:
 var a:=DogBattle.create(stage,form,squad,int(stage.foe_pm));var b:=DogBattle.create(stage,form,squad,int(stage.foe_pm))
 if not ck(a!=null and b!=null,"actual canonical side native launch"):return null
 b.record_events=false
 var r:=a.run();var t:=b.run()
 ck(r==t and b.events.is_empty(),"side actual recorded/off state")
 pairs+=1;ticks+=a.tick;events+=a.events.size()
 return a
func record(profile:int,stage:Dictionary,form:Array[int],squad:Array[Dictionary],b:DogBattle,receipt:Dictionary={},state_sha:String="")->void:
 output.store_line(JSON.stringify({"profile":profile,"mode":stage.mode,"id":stage.id,"formation":form,"stage_sha":sh(stage),"squad_sha":sh(squad),"tick":b.tick,"events_sha":sh(b.events),"result":b.result(),"receipt":receipt,"state_sha":state_sha}))
func protected(p:Player)->Dictionary:
 var d:=p.state.duplicate(true)
 for k:String in ["coins","treats","tower_cleared","weekly_last_paid"]:
  d.erase(k)
 return d
func _initialize()->void:
 var root_path:=OS.get_environment("OD_SIDE_FIX")
 var save_root:=OS.get_environment("OD_SIDE_SAVES")
 output=FileAccess.open(OS.get_environment("OD_SIDE_OUT"),FileAccess.WRITE)
 ck(output!=null and GameData.stage_count()==91 and GameData.validate().is_empty(),"exact actual live campaign/side schema")
 for profile in 3:
  var source:=root_path.path_join(str(profile)).path_join("save.json")
  var path:=save_root.path_join(str(profile))
  DirAccess.make_dir_recursive_absolute(path)
  var source_sha:=FileAccess.get_sha256(source)
  ck(DirAccess.copy_absolute(source,path.path_join(SaveStore.MAIN))==OK,"actual earned save copy")
  var store:=SaveStore.new(path);var world:=store.load_state()
  var p:=Player.new(world.player,func():return TODAY)
  ck(world.version==5 and p.state.claimed==90 and p.state.tower_cleared==0 and p.state.weekly_last_paid==-1 and FileAccess.get_sha256(path.path_join(SaveStore.MAIN))==source_sha,"actual v5 no writes on load")
  var old:=protected(p)
  var total_coins:=0;var total_treats:=0
  # Side training actual normalized legal old owned progress, not user file.
  for floor_n in range(1,31):
   var st:=Challenges.tower_stage(p.state.claimed,p.state.tower_cleared,floor_n)
   var squad:=p.tower_squad()
   if not ck(not st.is_empty(),"actual sequential unlocked tower floor " + str(floor_n)):break
   var a:=pair(st,squad,FORM);var b:=pair(st,squad,FORM2)
   if not ck(a!=null and b!=null,"actual paired tower instances"):break
   var win:=a if a.outcome=="won" else b
   var form:=FORM if a.outcome=="won" else FORM2
   var before:=p.state.duplicate(true)
   var r:=p.claim_tower(win)
   if not ck(win.outcome=="won" and r.ok and r.first_clear and r.cleared==floor_n,"owned actual tower first win floor "+str(floor_n)):break
   total_coins+=floor_n+4;total_treats+=int(floor_n%5==0)
   ck(p.state.coins==total_coins and p.state.treats==total_treats and p.state.tower_cleared==floor_n,"canonical side reward totals")
   var after:=p.state.duplicate(true)
   var replay:=p.claim_tower(win)
   ck(replay.ok and not replay.first_clear and p.state==after,"same proof tower replay no payout")
   ck(store.save_state(world)==OK and SaveStore.new(path).load_state().player==after,"tower side cold exact after first/replay")
   record(profile,st,FORM,squad,a,r if form==FORM else {},sh(after))
   record(profile,st,FORM2,squad,b,r if form==FORM2 else {},sh(after))
   if floor_n<30:ck(protected(p)==old,"campaign/gear/meal unchanged by tower floor")
   else:
    ck(p.state.dogs.has("tuyet") and not old.dogs.has("tuyet") and p.state.team==old.team and p.state.claimed==old.claimed,"actual Tuyết once, no team/frontier change")
    var x:=protected(p);x.dogs.erase("tuyet")
    ck(x==old,"tower grants only designated dog + side currencies")
  ck(p.state.tower_cleared==30 and total_coins==585 and total_treats==6,"all30 actual tower floors reached")
  var past:=protected(p)
  for week in range(4):
   var st:=Challenges.weekly_stage(p.state.claimed,week)
   var squad:=Challenges.weekly_squad(WEEK_TEAM,p.owns_dom())
   var a:=pair(st,squad,FORM);var b:=pair(st,squad,FORM2)
   if not ck(a!=null and b!=null,"weekly actual paired instances"):break
   var win:=a if a.outcome=="won" else b
   var form:=FORM if a.outcome=="won" else FORM2
   var r:=p.claim_weekly(week,win)
   ck(win.outcome=="won" and r.ok and r.first_clear and r.last_paid==week and r.treats==2,"weekly actual normalized real first")
   var after:=p.state.duplicate(true)
   ck(p.claim_weekly(week,win).ok and not p.claim_weekly(week,win).first_clear and p.state==after,"weekly same week no duplicate")
   ck(not p.claim_weekly(week+1,win).ok and p.state==after,"stale actual proof rejected")
   ck(protected(p)==past and p.state.coins==585 and p.state.treats==6+2*(week+1),"weekly isolated side currencies")
   ck(store.save_state(world)==OK and SaveStore.new(path).load_state().player==after,"weekly actual cold exact")
   record(profile,st,FORM,squad,a,r if form==FORM else {},sh(after));record(profile,st,FORM2,squad,b,r if form==FORM2 else {},sh(after))
  ck(p.state.claimed==90 and p.state.weekly_last_paid==3 and p.state.treats==14 and FileAccess.get_sha256(source)==source_sha,"old earned fixture unchanged, side save exact")
 print("P027_SIDE_PAIRS ",pairs," ticks=",ticks," events=",events," checks=",checks," failures=",fails)
 quit(1 if fails else 0)
