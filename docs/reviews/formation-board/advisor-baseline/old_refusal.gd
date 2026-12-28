extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var out:=OS.get_environment("OD_FORMATION_DIR")
 var dir:=out.path_join("refusal-save")
 DirAccess.make_dir_recursive_absolute(dir)
 var file:=dir.path_join(SaveStore.MAIN)
 if DirAccess.copy_absolute(OS.get_environment("OD_FORMATION_FIX"),file)!=OK:quit(1);return
 var before:=FileAccess.get_sha256(file)
 var a:Control=load("res://ui/main.tscn").instantiate()
 a.save_directory=dir;a.playtest_enabled=false;a.today=func():return "2026-12-27"
 root.add_child(a);await process_frame
 var team:Array=a.state.player.team.duplicate()
 var rev:int=a.store.last_revision
 a.go("team")
 var bench:=""
 for id:String in a.player.state.dogs:
  if id not in team:bench=id;break
 var s=a.screen
 var leave:String=team[0]
 s.dog_buttons[leave].pressed.emit()
 s.dog_buttons[bench].pressed.emit()
 var draft:Array=s.picked.duplicate()
 a.store.blocked_file=SaveStore.MAIN
 s.primary_button.pressed.emit()
 var live:Array=a.state.player.team.duplicate()
 print("BASELINE_REFUSE ",JSON.stringify({"screen":a.screen_name,"stateChanged":live!=team,"diskUnchanged":FileAccess.get_sha256(file)==before,"revUnchanged":a.store.last_revision==rev,"kind":a.unsaved,"draftKeptOnTeam":a.screen_name=="team","changedDog":[leave,bench],"actualMatchesDraft":live==draft,"toast":a.toast_text()}))
 var ok=a.screen_name!="team" and live==draft and live!=team and FileAccess.get_sha256(file)==before and a.store.last_revision==rev
 a.queue_free();await process_frame;await process_frame;quit(0 if ok else 1)
