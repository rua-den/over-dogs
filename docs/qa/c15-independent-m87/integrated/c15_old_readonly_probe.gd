extends SceneTree
var checks:=0
var fail:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:fail+=1;printerr("FAIL ",label)
func hashes(dir:String)->Dictionary:
 var out:Dictionary={}
 for n:String in [SaveStore.MAIN,SaveStore.TEMP,SaveStore.BACKUP]:
  var p:=dir.path_join(n)
  out[n]=FileAccess.get_sha256(p) if FileAccess.file_exists(p) else ""
 return out
func _init()->void:
 var base:=OS.get_environment("C15_OLD_PROBE")
 var results:Array=[]
 ck(GameData.stage_count()==86,"actual previous released PCK")
 for stop:String in SaveStore.STOP_POINTS:
  var p:=base.path_join(stop);var before:=hashes(p)
  var s:=SaveStore.new(p);var loaded:=s.load_state()
  if stop=="tmp_partial":ck(s.last_load_status=="ok" and loaded.player.claimed==86,"incomplete tmp old main readable")
  else:
   ck(s.last_load_status=="newer","future progress any valid slot detected "+stop)
   ck(s.save_state(SaveStore.default_state())==ERR_UNAVAILABLE,"old cannot overwrite future "+stop)
  ck(hashes(p)==before,"no byte change "+stop)
  results.append({"stop":stop,"status":s.last_load_status,"hashes":before})
 var f:=FileAccess.open(base.path_join("readonly-report.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"checks":checks,"failure":fail,"cases":results},"  "));f.close()
 print("OLD_READONLY checks=",checks," fail=",fail);quit(1 if fail else 0)
