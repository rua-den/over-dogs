extends SceneTree
var checks:=0
var fails:=0
func _initialize(): run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:fails+=1;printerr("FAIL ",msg)
func frames(n:int=2):
 for i in n:await process_frame
func run():
 var out:=OS.get_environment("OD_FORMATION_DIR")
 DirAccess.make_dir_recursive_absolute(out)
 var dest:=out.path_join(SaveStore.MAIN)
 ck(DirAccess.copy_absolute(OS.get_environment("OD_FORMATION_FIX"),dest)==OK,"copy isolated earned fixture")
 var a:Control=load("res://ui/main.tscn").instantiate()
 a.save_directory=out;a.playtest_enabled=false;a.today=func():return "2026-12-27"
 root.add_child(a);await frames(3)
 var initial:Dictionary=a.state.duplicate(true)
 var revision:int=a.store.last_revision
 var bytes:=FileAccess.get_file_as_bytes(dest)
 var labels:Array=["tower","weekly","practice"]
 for mode:String in labels:
  if mode=="tower":a.open_tower(1)
  elif mode=="weekly":a.open_weekly(a.current_week(),["vang","muc","bap","lap","milo"] as Array[String])
  else:a.open_lesson_map(true);a.open_lesson_setup()
  var b:Control=a.battle; b.finish_loading()
  ck(b!=null and a.screen_name=="battle" and b.result_route==mode,"actual side/practice route "+mode)
  ck(not b.team_button.visible,"Side/practice cannot open persisted Team "+mode)
  var f:Array=b.formation.duplicate()
  for at: int in f:ck(at>=15 and at<30 and at not in b.stage.get("blocked_cells",[]) and f.count(at)==1,"valid actual local formation "+mode)
  var old:int=f[0];var target:=15
  while target in f or target in b.stage.get("blocked_cells",[]):target+=1
  b.board.cell_tapped.emit(old);b.board.cell_tapped.emit(target)
  ck(b.formation[0]==target,"local board move "+mode)
  ck(a.state==initial and a.store.last_revision==revision and FileAccess.get_file_as_bytes(dest)==bytes,"local setup no campaign write "+mode)
  a.go_back();await frames(3)
  ck(a.state==initial and a.store.last_revision==revision and FileAccess.get_file_as_bytes(dest)==bytes,"leave no campaign write "+mode)
 a.queue_free();await frames(3)
 print("ADVISOR_SIDE_UI_GUARD checks=",checks," failures=",fails)
 quit(1 if fails else 0)
