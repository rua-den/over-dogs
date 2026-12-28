extends SceneTree
const DFLT:Array[int]=[22,16,18,25,29]
var ck_count:=0
var fail:=0
func ck(ok:bool,label:String)->void:
 ck_count+=1
 if not ok:fail+=1;printerr("FAIL ",label)
func hashes(dir:String)->Dictionary:
 var out:Dictionary={}
 for n:String in [SaveStore.MAIN,SaveStore.TEMP,SaveStore.BACKUP]:
  var p:=dir.path_join(n)
  out[n]=FileAccess.get_sha256(p) if FileAccess.file_exists(p) else ""
 return out
func copy_all(src:String,dst:String)->void:
 DirAccess.make_dir_recursive_absolute(dst)
 for n:String in [SaveStore.MAIN,SaveStore.TEMP,SaveStore.BACKUP]:
  if FileAccess.file_exists(src.path_join(n)):ck(DirAccess.copy_absolute(src.path_join(n),dst.path_join(n))==OK,"copy exact artifact "+n)
func receive(p:Player)->Dictionary:
 var b:=DogBattle.create(Progression.stage_for_battle(87),DFLT,p.restoration_squad(87,p.state.team),Progression.foe_pm(87))
 b.run()
 ck(b.outcome=="won" and b.restoration_finished(),"real native proof");return p.claim_stage(87,b)
func _init()->void:
 var source:=OS.get_environment("C15_FRONTIERS").path_join("0")
 var root_dir:=OS.get_environment("C15_ROLLBACK")
 var report:Array=[]
 for stop:String in SaveStore.STOP_POINTS:
  var dest:=root_dir.path_join(stop)
  copy_all(source,dest)
  var store:=SaveStore.new(dest)
  var world:=store.load_state();var p:=Player.new(world.player,func():return "2026-12-27")
  ck(world.version==5 and p.state.claimed==86 and p.max_open_stage()==87,"actual old read fixture")
  var old:=p.state.duplicate(true)
  var result:=receive(p)
  ck(result.ok and result.reward.rice==1840,"legitimate first clear reward")
  var expected:=p.state.duplicate(true)
  store.stop_after=stop
  ck(store.save_state(world)==ERR_SKIP,"injected native write interruption "+stop)
  var snapshot:=hashes(dest)
  copy_all(dest,root_dir.path_join("old_probe").path_join(stop))
  var reopen:=SaveStore.new(dest)
  var loaded:=reopen.load_state();var player:=Player.new(loaded.player,func():return "2026-12-27")
  var old_expected:=stop in ["tmp_partial","tmp_written","tmp_verified","backup_removed"]
  ck(player.state.claimed==(86 if old_expected else 87),"canonical recovery frontier "+stop)
  if old_expected:
   ck(player.state==old,"recover exact previous player")
   ck(receive(player).ok,"fresh proof after actual unsaved first attempt")
  else:
   ck(player.state==expected,"paid once through surviving slot")
   ck(not player.claim_stage(87).ok,"no duplicate on recovered state")
  ck(player.state==expected,"exactly one final reward")
  ck(reopen.save_state(loaded)==OK,"cold resave");
  ck(SaveStore.new(dest).load_state().player==expected,"cold verified exactly-once")
  report.append({"stop":stop,"before_recovery_sha":snapshot,"recovered_frontier":86 if old_expected else 87,"recovered_state_sha":JSON.stringify(player.state).sha256_text(),"final_sha":hashes(dest)})
 var f:=FileAccess.open(root_dir.path_join("report.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"checks":ck_count,"failure":fail,"cases":report},"  "));f.close()
 print("C15_ROLLBACK checks=",ck_count," failures=",fail)
 quit(1 if fail else 0)
