extends SceneTree
## This is an explicit synthetic compact late roster, not a natural late-game save.
const MAIN=preload("res://ui/main.tscn")
var errs:Array=[]
var n:=0
func ck(v:bool,l:String):
 n+=1
 if not v:errs.append(l);printerr("SPARSE_FAIL ",l)
 return v
func frames(k:int=5):
 for i in k:await process_frame
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=2 or not args[0].begins_with("/tmp/od-formation-qa-20261228/"):quit(2);return
 var out:String=args[0];DirAccess.make_dir_recursive_absolute(out)
 var save=out.path_join("save.json")
 if FileAccess.file_exists(save) or DirAccess.copy_absolute(args[1],save)!=OK:quit(2);return
 var a=MAIN.instantiate();a.save_directory=out;a.playtest_enabled=false
 a.today=func()->String:return "2026-12-24"
 root.add_child(a);await frames()
 var owned=["vang","muc"]
 for id in a.player.state.dogs.keys():
  if id not in owned:a.player.state.dogs.erase(id)
 a.player.state.team=owned.duplicate();a.player.state.focus=owned[0]
 var canonical:Array=[22,16,18,25,29]
 if not ck(a.player.valid_team(owned) and a.save_team_formation(owned,canonical),"actual game saved sparse fixture"):quit(1);return
 var s1=a.state.duplicate(true);var hash0=FileAccess.get_sha256(save)
 for stage in [78,79,82,86,87,89,91]:
  a.open_stage(stage);await frames();var b=a.battle
  ck(b.stage.id==stage and b.mode==0,"actual requested late setup "+str(stage))
  var ids:Array=b.squad.map(func(u):return str(u.id));var before:Array=b.formation.duplicate()
  ck(ids.size()==(5 if stage==78 else 2) and before.size()==ids.size(),"ordinary stages fill to five, after M78 no invented guest "+str(stage))
  b.team_button.pressed.emit();await frames()
  var p=a.screen
  ck(p.picked==owned and p.dog_buttons.size()==2 and p.cells.size()==5 and p._guests.size()==(3 if stage==78 else 0),"compact bench excludes guests and stores 5 cell slots "+str(stage))
  for j in range(ids.size()):ck(p.dog_at(before[j])==ids[j],"effective labeled identity "+str(stage)+"/"+ids[j])
  if stage>78:
   for j in range(2,5):ck(p.dog_at(p.cells[j])=="","unused padding rendered empty, not invented dog "+str(stage))
  p.back_button.pressed.emit();await frames()
  ck(a.battle==b and a.battle.formation==before and FileAccess.get_sha256(save)==hash0 and a.state==s1,"returned canonical unchanged "+str(stage))
 a._music.stop();a._sound.stop();a.queue_free();await frames(9)
 var w=FileAccess.open(out.path_join("sparse-proof.json"),FileAccess.WRITE);w.store_string(JSON.stringify({"fixture":"synthetic two-owned late save made with actual SaveStore; real native boards","checks":n,"errors":errs})+"\n");w.close()
 print("SPARSE_GUARDS ",n," errors=",errs);quit(int(not errs.is_empty()))
