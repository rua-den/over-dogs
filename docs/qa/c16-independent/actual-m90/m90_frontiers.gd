extends SceneTree
const Battle := preload("res://ui/battle_screen.gd")
const Supply := preload("res://ui/supply_display.gd")
const DEFAULT:Array[int]=[22,16,18,25,29]
const TODAY="2026-12-27"
var checks:=0
var fail:=0
var routes:Array=[]
var fixtures:Array=[]
var observations:int=0
var out:String
var frontier:String
func ck(ok:bool,what:String)->bool:
 checks+=1
 if not ok:
  fail+=1
  if fail<=20:printerr("ADVISOR_FAIL ",what)
 return ok
func settle(n:int=3)->void:
 for i in n:await process_frame
func copy_fixture(source:String,target:String)->void:
 DirAccess.make_dir_recursive_absolute(target)
 ck(DirAccess.copy_absolute(source,target.path_join(SaveStore.MAIN))==OK,"copy synthetic fixture")
func displayed_prefix(b:Control)->void:
 var intact:Dictionary={}
 for c:int in b.stage.supply.cells:intact[c]=true
 var warn:Dictionary={}
 var seen:=0
 var take:int=b.sim.events.size()-b._queue.size()
 for j in range(take):
  for f:Dictionary in b.sim.events[j].effects:
   if f.kind=="supply_warn":warn[f.unit]=f.from;seen+=1
   elif f.kind=="supply_cancel":warn.erase(f.unit);seen+=1
   elif f.kind=="supply_steal":warn.erase(f.unit);intact[f.from]=false;seen+=1
 ck(b.board.supply_view.pending==warn and b.board.supply_view.intact==intact and b.board.supply_view.serial==seen,"actual queue-driven UI prefix, not future state")
 if b._queue.is_empty():ck(b.board.supply_view.mismatch(b.sim).is_empty(),"actual UI equals canonical on drain")
 observations+=1
func fight(app:Control,n:int,desired:Array[int],expected:String,trap_pause:bool=false)->Dictionary:
 app.open_stage(n)
 await settle(3)
 var b:Control=app.battle
 if not ck(b!=null,"actual OpenStage "+str(n)):return {}
 b.set_process(false);b.finish_loading()
 await settle(3)
 ck(b.mode==Battle.Mode.SETUP and b.sim.tick==0 and not b.start_button.disabled,"setup ready")
 ck(b.stage.goal=="supply_guard" and b.board.supply_view.intact.size()==3 and b.board.supply_view.pending.is_empty(),"actual crate preview")
 var setup_saved:Variant=app.state.formation.duplicate()
 # Directly selecting a known legal fixture formation drives real board setup;
 # test actual input separately, and then use production Start and signals.
 b.reset_formation()
 if desired!=DEFAULT:
  b.formation.assign(desired);b._refresh_setup()
 ck(b.formation==desired,"frozen fixture formation loaded")
 var before_layout:Array=b.formation.duplicate()
 b.tap_cell(desired[0]);b.tap_cell(20)
 ck(b.formation==before_layout,"cannot deploy over blocked supply")
 b.tap_cell(desired[0])
 var before:Dictionary=app.player.state.duplicate(true)
 var before_battles:=int(app.state.battles)
 var rice_before:int=before.rice;var stone_before:int=before.stone
 var claim_before:int=before.claimed
 b.start_button.pressed.emit()
 ck(b.mode==Battle.Mode.FIGHT and app._restoration_launch==b.sim and b.sim.restoration_formation()==b.formation,"actual Start records exact native launched proof")
 app._on_fight_finished({"outcome":"won","reason":"supplies_secured","supply":{"intact":3}},n)
 ck(app.player.state==before and int(app.state.battles)==before_battles and not b.sim.supply_receipt_consumed(),"forged early callback no receipt or counters")
 var did_pause:=false
 for frame in 12000:
  b._process(0.25)
  if is_instance_valid(b) and b.mode in [Battle.Mode.FIGHT,Battle.Mode.ENDING,Battle.Mode.RESULT]:
   displayed_prefix(b)
  if trap_pause and not did_pause and not b.board.supply_view.pending.is_empty() and b.mode==Battle.Mode.FIGHT:
   did_pause=true
   var snap:Dictionary=b.board.supply_view.pending.duplicate(true)
   var old_tick:int=b.sim.tick
   b.set_paused(true)
   for j in 5:b._process(.25)
   ck(b.sim.tick==old_tick and b.board.supply_view.pending==snap,"pause freezes actual pending observer")
   b.set_paused(false)
  if b.mode==Battle.Mode.RESULT:break
 ck(b.mode==Battle.Mode.RESULT,"actual result screen reached")
 var terminal:Dictionary=b.sim.result()
 ck(terminal.reason==expected and b.sim.restoration_finished() and b.sim.supply_receipt_consumed(),"actual terminal reason and exactly-once consumption "+str([n,expected]))
 ck(int(app.state.battles)==before_battles+1,"one actual battle counter")
 ck(b.result_panel.reason_label.text==Supply.result_line(terminal,b.sim),"actual result UI text tied to real result")
 var post:Dictionary=app.player.state.duplicate(true)
 b.fight_finished.emit(terminal)
 ck(app.player.state==post and int(app.state.battles)==before_battles+1,"duplicate actual callback cannot pay/alter counters")
 if terminal.outcome=="won":
  var expected_rice:=100+20*n
  if n<=claim_before:expected_rice=int(expected_rice*.3)
  ck(int(post.rice)==rice_before+expected_rice and int(post.stone)==stone_before+(10 if n>claim_before else 3),"actual UI settlement amount")
  ck(int(post.claimed)==maxi(n,claim_before),"exact claimed")
  if n==90 and claim_before==89:
   var sh:Dictionary={}
   sh[post.focus]=10;sh.vang=int(sh.get("vang",0))+15
   for k:Variant in sh:ck(int(post.shards.get(k,0))-int(before.shards.get(k,0))==sh[k],"existing M90 every10 shards "+str(k))
 else:
  ck(int(post.claimed)==claim_before and int(post.rice)==rice_before and int(post.stone)==stone_before,"true supplies-loss no payout")
 ck(post.dogs==before.dogs and post.team==before.team and post.slots==before.slots,"actual no character/gear change")
 var reopened:=SaveStore.new(app.save_directory).load_state()
 ck(reopened.player==app.player.state and reopened.version==5,"actual UI cold save canonical")
 var effect_counts:Dictionary={}
 for e:Dictionary in b.sim.events:
  for fx:Dictionary in e.effects:
   if str(fx.kind).begins_with("supply_"):effect_counts[fx.kind]=int(effect_counts.get(fx.kind,0))+1
 if trap_pause:ck(did_pause,"witness actually showed pending warning")
 var record:={"stage":n,"formation":desired,"result":terminal,"effects":effect_counts,"events_sha256":JSON.stringify(b.sim.events).sha256_text(),"receipt":app._pending.back() if terminal.outcome=="won" and not app._pending.is_empty() else {},"disk_sha256":FileAccess.get_sha256(app.save_directory.path_join(SaveStore.MAIN))}
 routes.append(record)
 return record
func run()->void:
 out=OS.get_environment("C15_INTEGRATED_OUT");frontier=OS.get_environment("C15_FRONTIERS")
 if out.is_empty() or frontier.is_empty():quit(2);return
 ck(GameData.stage_count()==90 and GameData.validate().is_empty(),"exact actual campaign 90")
 for ix in 3:
  var source:=frontier.path_join(str(ix)).path_join("unread.json")
  var path:=out.path_join("main-"+str(ix))
  var srcsha:=FileAccess.get_sha256(source)
  copy_fixture(source,path)
  var app:Control=load("res://ui/main.tscn").instantiate()
  app.save_directory=path;app.playtest_enabled=false;app.today=func():return TODAY
  root.add_child(app)
  await settle(5)
  ck(app.player.frontier_story_pending() and app.max_open_stage()==86,"actual unread M86 gate")
  app.open_stage(87)
  ck(app.battle==null,"cannot use UI to bypass old story gate")
  ck(app.screen_name=="reward","old unread stories screen")
  if app.screen.skip_button!=null and is_instance_valid(app.screen.skip_button):app.screen.skip_button.pressed.emit()
  await settle(3)
  ck(app.screen_name=="reward" and app.screen.home_button!=null,"actual Vườn đèn epilogue screen")
  app.screen.home_button.pressed.emit()
  await settle(3)
  ck(app.max_open_stage()==87 and not app.player.frontier_story_pending(),"actual epilogue click opens M87")
  var first_old:Dictionary=app.player.state.duplicate(true)
  if ix==1:
   var losing:Array[int]=[15,17,16,25,21]
   var a:=await fight(app,87,losing,"supplies_lost",true)
   ck(a.get("result",{}).get("supply",{}).get("intact")==1,"known ordinary loss both crates")
   var recovered:Array[int]=[29,17,16,25,21]
   var z:=await fight(app,87,recovered,"supplies_secured",true)
   ck(z.get("result",{}).get("supply",{}).get("intact")==3 and z.get("effects",{}).get("supply_cancel")==1,"actual recovered native warning/cancel")
  else:
   await fight(app,87,DEFAULT,"supplies_secured")
  for n in range(88,91):await fight(app,n,DEFAULT,"supplies_secured")
  ck(app.player.state.claimed==90 and app.player.state.dogs==first_old.dogs and app.player.state.team==first_old.team,"same owned old roster clear C15")
  ck(app.player.unseen_epilogues().size()==1 and app.player.unseen_epilogues()[0].id=="bua-com-chung","canonical ending pending")
  ck(app.player.state.claimed==90 and app.max_open_stage()==90,"finite published campaign ends90")
  ck(app.player.state.slots==first_old.slots and app.player.state.bag==first_old.bag,"no new upgrade/gear spending")
  var dest:=out.path_join("fixtures").path_join(str(ix))
  DirAccess.make_dir_recursive_absolute(dest)
  var disk:=path.path_join(SaveStore.MAIN)
  var unread:=dest.path_join("unread.json")
  var read:=dest.path_join("save.json")
  ck(DirAccess.copy_absolute(disk,unread)==OK,"save genuine unread M90 before CTA")
  var before_ack:Dictionary=app.player.state.duplicate(true)
  app.show_pending_rewards()
  await settle(4)
  ck(app.screen_name=="reward" and app.screen.primary_button!=null,"actual final map CTA")
  ck(app.screen.primary_button.text==OdLocale.text("Về bản đồ"),"honest final CTA exact")
  app.screen.primary_button.pressed.emit()
  await settle(4)
  ck(app.screen_name=="map" and app.screen.selected==90 and app.battle==null,"actual acknowledgment stays map90 no autofight")
  ck(app.player.unseen_epilogues().is_empty() and app.player.state.seen.has("epilogue:bua-com-chung"),"actual ending click seen once")
  before_ack.seen.append("epilogue:bua-com-chung")
  ck(app.player.state==before_ack,"only seen flag changes on CTA")
  ck(SaveStore.new(path).load_state().player==app.player.state,"ack persisted actual native save")
  ck(DirAccess.copy_absolute(disk,read)==OK,"save genuine read M90")
  ck(FileAccess.get_sha256(source)==srcsha,"original M86 fixture untouched")
  fixtures.append({"profile":ix,"m86_unread_source_sha":srcsha,"m90_read_sha":FileAccess.get_sha256(read),"m90_unread_sha":FileAccess.get_sha256(unread),"team":app.player.state.team,"dogs":app.player.state.dogs,"slots":app.player.state.slots,"meal":app.player.state.get("meal",{}),"claimed":app.player.state.claimed,"read_ack_only":true})
  app.queue_free();await settle(4)
 var f:=FileAccess.open(out.path_join("report.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"checks":checks,"failures":fail,"actual_ui_routes":routes.size(),"display_prefix_observations":observations,"routes":routes,"fixtures":fixtures,"headless_functional":true}, "  "));f.close()
 print("INTEGRATED_C15_ADVISOR routes=",routes.size()," display_prefixes=",observations," checks=",checks," fail=",fail)
 quit(1 if fail else 0)
func _initialize()->void:
 run.call_deferred()
