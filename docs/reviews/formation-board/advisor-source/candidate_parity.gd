extends SceneTree
# Independent native release-pack tests; layout seeds are synthetic, not a human playthrough.
var rows:Array=[]
var failures:Array=[]
var checks:=0
func ck(v:bool,s:String):
 checks+=1
 if not v:failures.append(s);printerr("FAIL ",s)
func frame(n:int=1):
 for i in n:await process_frame
func _initialize():
 run.call_deferred()
func mk(dst:String)->Control:
 var f:Control=load("res://ui/main.tscn").instantiate()
 f.save_directory=dst;f.playtest_enabled=false;f.today=func():return "2026-12-27"
 root.add_child(f);return f
func run():
 var out:=OS.get_environment("OD_FORMATION_DIR")
 var fix:=OS.get_environment("OD_FORMATION_FIX")
 var dir:=out.path_join("native-save")
 DirAccess.make_dir_recursive_absolute(dir)
 ck(DirAccess.copy_absolute(fix,dir.path_join(SaveStore.MAIN))==OK,"copy earned M90")
 var a:=mk(dir);await frame(3)
 ck(a.player.state.claimed==90 and a.max_open_stage()==91,"earned M90/M91")
 var teams:Array=a.player.state.team.duplicate()
 var s0:Dictionary=a.state.duplicate(true)
 var rev:int=a.store.last_revision
 for cells:Array in [[22,16,18,25,29],[15,17,23,21,28],[20,24,27,16,29],[29,25,18,16,22]]:
  a.state.formation.assign(cells)
  for stage_no in range(1,92):
   a.open_stage(stage_no)
   var b=a.battle
   ck(b!=null and b.stage.id==stage_no,"actual map "+str(stage_no))
   b.set_process(false);b.finish_loading()
   ck(b.sim!=null and b.sim.tick==0,"actual populated setup "+str(stage_no))
   ck(a.state.formation==cells and a.store.last_revision==rev,"no write opening "+str(stage_no))
   var got:Array=b.formation.duplicate()
   var ids:Array=b.squad.map(func(x):return str(x.id))
   ck(ids==teams,"ordered owned 5 "+str(stage_no))
   var blocked:Array=b.stage.get("blocked_cells",[])
   var nblocked:=0
   for v in cells:
    if v in blocked:nblocked+=1
   ck(nblocked>0 or got==cells,"unobstructed preserved "+str(stage_no))
   for v in got:
    ck(v>=15 and v<30 and v not in blocked and got.count(v)==1,"legal actual setup "+str(stage_no))
   rows.append([stage_no,cells.duplicate(),got,ids,b.start_button.disabled,nblocked,b.stage.goal,b.sim.tick])
   a.go("team",{"stage":stage_no})
   ck(a.state.formation==cells and a.store.last_revision==rev,"opening team does not commit "+str(stage_no))
   ck(a.screen.picked==ids and a.screen.cells.slice(0,ids.size())==got, "same exact actual positions visible "+str(stage_no))
   for i in range(15,30):
    ck(a.screen.board_cells[i].disabled==(i in blocked),"same blocked cells "+str(stage_no))
   if nblocked>0:ck(a.screen._adjusted, "disclosed fallback "+str(stage_no))
   a.screen.back()
   ck(a.battle==b,"same retained setup "+str(stage_no))
   ck(a.screen_name=="battle" and a.battle.formation==got and a.state.formation==cells and a.store.last_revision==rev,"cancel restores origin layout "+str(stage_no))
   await frame()
 a.state.formation.assign(s0.formation)
 ck(a.state==s0 and a.store.last_revision==rev,"all browsing has no player/economy/revision changes")
 var group:Dictionary={}
 for r:Array in rows:
  if r[1]!=r[2]: group[str(r[0])]=int(group.get(str(r[0]),0))+1
 var file:=FileAccess.open(out.path_join("rows.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(rows));file.close()
 a.queue_free();await frame(3)
 print("FORMATION_SETUP_BASELINE rows=",rows.size()," sha=",JSON.stringify(rows).sha256_text()," checks=",checks," fails=",failures.size()," adjusted=",group)
 quit(1 if failures else 0)
