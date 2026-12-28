extends SceneTree
const MAIN=preload("res://ui/main.tscn")
const BS=preload("res://ui/battle_screen.gd")
var app:Control
var checks:=0
var errors:Array=[]
var data:Dictionary={}
var out:String
func _initialize()->void:run.call_deferred()
func ck(v:bool,l:String)->bool:
 checks+=1
 if not v:errors.append(l);printerr("GUARD_FAIL ",l)
 return v
func frames(n:int=4)->void:
 for i in n:await process_frame
func press(n:Button,l:String)->bool:
 if not ck(is_instance_valid(n) and n.is_visible_in_tree() and not n.disabled,l):return false
 n.pressed.emit();await frames();return true
func sha()->String:return FileAccess.get_sha256(out.path_join("save.json"))
func invalid(idvec:Array,cellvec:Array,l:String)->void:
 var h:=sha();var st:Dictionary=app.state.duplicate(true);var rev:int=app.store.last_revision
 ck(not app.save_team_formation(idvec,cellvec) and app.state==st and sha()==h and app.store.last_revision==rev,l)
func isolate(path:String,seed:String)->void:
 out=path;DirAccess.make_dir_recursive_absolute(out)
 if not ck(not FileAccess.file_exists(out.path_join("save.json")) and DirAccess.copy_absolute(seed,out.path_join("save.json"))==OK,"isolated old save"):return
 app=MAIN.instantiate();app.save_directory=out;app.playtest_enabled=false
 app.today=func()->String:return "2026-12-24"
 root.add_child(app);await frames(8)
func close()->void:
 if is_instance_valid(app):app._music.stop();app._sound.stop();app.queue_free();await frames(5)
func store_guards()->void:
 var t:Array=app.player.state.team.duplicate();var f:Array=app.state.formation.duplicate()
 invalid(t.slice(0,4),f,"only four of five owned refused")
 var dup:Array=t.duplicate();dup[1]=dup[0];invalid(dup,f,"duplicate id refused")
 dup[1]="phantom";invalid(dup,f,"foreign id refused")
 invalid(t,[-1,16,18,25,29],"opponent/negative cell refused")
 invalid(t,[30,16,18,25,29],"out-of-range refused")
 invalid(t,[18,16,18,25,29],"repeated cell refused")
 invalid(t,["22",16,18,25,29],"string rather than integer refused")
 invalid(t,[22,16,18,25],"four saved cells refused")
 var h:=sha();var st:Dictionary=app.state.duplicate(true);var rev:int=app.store.last_revision
 await press(app.screen.team_button,"refusal actual Yard button")
 var p=app.screen;await press(p.dog_buttons.bong,"select reserve");await press(p.board_cells[f[0]],"replace #1")
 var changed:Array=t.duplicate();changed[0]="bong"
 await press(p.board_cells[f[1]],"select slot #2");await press(p.board_cells[15],"move #2")
 var moved:Array=f.duplicate();moved[1]=15
 app.store.blocked_file="save.json"
 await press(p.primary_button,"attempt write; isolated test simulates non-readable existing primary")
 ck(app.screen_name=="team" and p.save_refused and p.cells==moved and p.picked==changed,"refusal keeps unsaved draft visible")
 ck(app.unsaved=="failed" and sha()==h and app.state==st and app.store.last_revision==rev,"refusal does not partially change memory or disk")
 app.store.blocked_file=""
 await press(app.save_button,"actual Retry save button")
 ck(app.screen_name=="home" and app.state.formation==moved and app.player.state.team==changed and app.store.last_revision==rev+1,"retry writes one revision with both")
 var rint:int=app.store.last_revision
 var other=SaveStore.new(out);var os:Dictionary=other.load_state();os.speed=2 if os.speed!=2 else 4
 ck(other.save_state(os)==OK,"second real SaveStore instance writes competing revision")
 var newer:=sha();await press(app.screen.team_button,"start conflict test");p=app.screen
 await press(p.board_cells[moved[0]],"select conflicting token");await press(p.board_cells[17],"attempt separate relocation")
 await press(p.primary_button,"save while other window already wrote")
 ck(app.screen_name=="team" and app.unsaved=="conflict" and app.store.last_revision==rint and sha()==newer and app.state.formation==moved,"newer second store protected on conflict")
 await press(app.save_button,"reload external revision not overwrite")
 ck(app.screen_name=="home" and app.state.speed==os.speed and app.state.formation==moved and sha()==newer,"reload takes the other window's real state")
func maps()->void:
 if app.screen_name!="home":app.go("home");await frames()
 var t:Array=app.player.state.team.duplicate();var ids:Array=app.player.state.dogs.keys()
 # Start from an explicit global placement; every later map invocation must remain read-only.
 var f:Array=[20,24,27,16,29];var base:int=app.store.last_revision
 ck(app.save_team_formation(t,f) and app.store.last_revision==base+1,"set precise globally legal map-conflicting fixture through product save API")
 var untouched:=sha();var state_copy:Dictionary=app.state.duplicate(true)
 for n in [79,80,81,82,83,84,85,86,87,88,89,90,91]:
  app.open_stage(n);await frames(4)
  var b=app.battle;b.finish_loading();var actual:Array=b.formation.duplicate()
  var blocks:Array=b.stage.get("blocked_cells",[]);var uniq:Dictionary={}
  for c in actual:ck(c>=15 and c<30 and c not in blocks and not uniq.has(c),"actual legal cell map"+str(n));uniq[c]=true
  ck(app.state==state_copy and sha()==untouched and b.mode==BS.Mode.SETUP,"open private map does not implicitly persist correction "+str(n))
  var orig=b.get_instance_id();await press(b.team_button,"actual stage Team "+str(n));var p=app.screen
  ck(p.cells.slice(0,actual.size())==actual,"Team reflects actual repaired layout "+str(n))
  for c in blocks:
   if c>=15 and c<30:ck(p.board_cells[c].disabled,"blocked target visibly disabled "+str(n)+"/"+str(c))
  if actual!=f and not f.all(func(c):return c not in blocks):ck(p._adjusted and p._hint.text!="","user told old cells were adjusted "+str(n))
  await press(p.back_button,"real Back not Save "+str(n));b=app.battle
  ck(b!=null and b.get_instance_id()==orig and b.stage.id==n and b.mode==BS.Mode.SETUP and b.formation==actual and app.state==state_copy and sha()==untouched,"restored same native setup without mutation "+str(n))
  data[str(n)]={"canonical":f.duplicate(),"shown":actual,"blocked":blocks}
func run()->void:
 var a=OS.get_cmdline_user_args()
 if a.size()!=3 or not a[0].begins_with("/tmp/od-formation-qa-20261228/"):quit(2);return
 var src:String=a[0];root.size=Vector2i(320,568)
 await isolate(src.path_join("store"),a[1]);await store_guards();await close()
 await isolate(src.path_join("maps"),a[2]);await maps();await close()
 var f=FileAccess.open(src.path_join("guards.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"errors":errors,"map_rows":data})+"\n");f.close()
 print("FORMATION_GUARDS ",checks," errors=",errors);quit(int(not errors.is_empty()))
