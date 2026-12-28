extends SceneTree
var checks := 0
var fails := 0
var base:String
func _initialize(): run.call_deferred()
func ck(v:bool,s:String):
 checks += 1
 if not v:fails+=1;printerr("FAIL ",s)
func frame(n:int=1):
 for i in n:await process_frame
func make(name:String,earned:bool)->Control:
 var dir:=base.path_join(name)
 DirAccess.make_dir_recursive_absolute(dir)
 if earned:ck(DirAccess.copy_absolute(OS.get_environment("OD_FORMATION_FIX"),dir.path_join(SaveStore.MAIN))==OK,"fixture copy")
 var a:Control=load("res://ui/main.tscn").instantiate()
 a.save_directory=dir;a.playtest_enabled=false;a.today=func():return "2026-12-27"
 root.add_child(a);return a
func draft(a:Control)->Control:
 a.go("team")
 var s:Control=a.screen
 var at:int=s.cells[0]
 var to:int=15
 while to in s.cells:to+=1
 var reserve:String=""
 for id:String in a.player.state.dogs:
  if id not in s.picked:reserve=id;break
 ck(not reserve.is_empty(),"has earned bench")
 s.dog_buttons[reserve].pressed.emit()
 s.board_cells[at].pressed.emit()
 ck(s.picked[0]==reserve,"selected bench replaces occupant")
 s.board_cells[at].pressed.emit()
 s.board_cells[to].pressed.emit()
 ck(s.cells[0]==to,"move staged")
 return s
func compare_snapshot(a:Control,expected:Dictionary,msg:String):
 ck(a.state==expected and a.player.state==expected.player,msg)
func run():
 base=OS.get_environment("OD_FORMATION_DIR")
 ck(ProjectSettings.get_setting("application/config/version")=="28.12.2026-patch027","exact deployed build version marker")
 # Three independent admission failures plus true durable retry.
 for mode:String in ["blocked","concurrent","future"]:
  var a:=make(mode,true);await frame(2)
  var s:=draft(a);await frame()
  var path:String=a.save_directory.path_join(SaveStore.MAIN)
  var committed:Dictionary=a.state.duplicate(true)
  var ids:Array=s.picked.duplicate();var slots:Array=s.cells.duplicate()
  var acted: Array=[0]
  a.player.acted.connect(func(kind:String,_payload:Dictionary):
   if kind=="team":acted[0]+=1)
  if mode=="concurrent":
   var writer:=SaveStore.new(a.save_directory)
   var other:=writer.load_state()
   other.speed=4 if other.speed!=4 else 1
   ck(writer.save_state(other)==OK,"independent other window save")
  elif mode=="future":
   var f:=FileAccess.open(path,FileAccess.WRITE)
   f.store_string(JSON.stringify({"version":SaveStore.VERSION+1,"opaque":"sentinel"}));f.close()
  else:a.store.blocked_file=SaveStore.MAIN
  var bytes:=FileAccess.get_file_as_bytes(path)
  var rev:int=a.store.last_revision
  s.primary_button.pressed.emit()
  ck(a.screen==s and a.screen_name=="team",mode+" keeps same screen")
  ck(s.save_refused and s.picked==ids and s.cells==slots,mode+" preserves draft")
  compare_snapshot(a,committed,mode+" old committed memory")
  ck(bytes==FileAccess.get_file_as_bytes(path) and a.store.last_revision==rev,mode+" exact disk and revision untouched")
  ck(acted[0]==0,mode+" no success telemetry")
  ck(a.unsaved==("failed" if mode=="blocked" else "conflict"),mode+" correct error type")
  if mode=="blocked":
   a.store.blocked_file=""
   a.save_button.pressed.emit()
   ck(a.screen_name=="home" and a.unsaved=="","retry returns home")
   ck(a.store.last_revision==rev+1 and acted[0]==1,"once actual durable save")
   var loaded:=SaveStore.new(a.save_directory).load_state()
   ck(loaded.player.team==ids and loaded.formation==slots,"cold decode matches both fields")
   var expected:=committed.duplicate(true);expected.player.team=ids;expected.formation=slots
   compare_snapshot(a,expected,"success changes ONLY sanctioned fields")
   ck(loaded==expected,"cold state changes ONLY sanctioned fields")
   for bad:Array in [[15,15,17,18,19],[14,16,17,18,19],[30,16,17,18,19],[15.0,16,17,18,19],[true,16,17,18,19],[15,16,17,18]]:
    ck(not a.save_team_formation(ids,bad),"reject malformed slot array "+str(bad))
   for bad:Array in [[],ids.slice(0,4),[ids[0],ids[0],ids[2],ids[3],ids[4]],["not_owned",ids[1],ids[2],ids[3],ids[4]]]:
    ck(not a.save_team_formation(bad,slots),"reject malformed owned roster")
   ck(a.store.last_revision==rev+1 and acted[0]==1,"invalid no side effects")
  else:
   a.save_button.pressed.emit()
   ck(FileAccess.get_file_as_bytes(path)==bytes,mode+" reload never overwrites")
   ck(a.screen_name!="team",mode+" explicit reload leaves prior draft")
   ck(a.player.state.team!=ids or a.state.formation!=slots,mode+" old failed draft not resurrected")
  a.queue_free();await frame(3)
 # Early actual guest roster; synthetic prerequisite only.
 for stage_no:int in [1,5]:
  var a:=make("guest"+str(stage_no),false);await frame(2)
  a.player.adopt("milo")
  a.player.set_dog_name("Test")
  for i in range(1,stage_no):ck(a.player.claim_stage(i).ok,"synthetic early claim")
  # M5 with only four owned is an old/partial fixture, not normal fresh progression.
  if stage_no==5:
   a.player.state.dogs.erase("lap")
   a.player.state.team.erase("lap")
  ck(a.save_now()==OK,"early checkpoint")
  a.open_stage(stage_no)
  var b:Control=a.battle
  b.finish_loading()
  var expected_ids:Array=b.squad.map(func(u:Dictionary):return u.id)
  var owned:Array=a.player.state.team.duplicate()
  ck(expected_ids.size()==5 and owned.size()<5,"guest filled actual squad")
  if stage_no==5: ck("may" in expected_ids and "may" not in owned,"M5 loaned Mây")
  b.team_button.pressed.emit();await frame()
  var s:Control=a.screen
  ck(s.picked==owned and s._guests==expected_ids.slice(owned.size()),"board guest/owned distinction")
  var guest_idx:=owned.size()
  var guest_cell:int=s.cells[guest_idx]
  var own_cell:int=s.cells[0]
  s.board_cells[guest_cell].pressed.emit(); s.board_cells[own_cell].pressed.emit()
  ck(s.cells[guest_idx]==own_cell and s.cells[0]==guest_cell,"guest physical swap without roster contamination")
  var slots:Array=s.cells.duplicate()
  var rev:int=a.store.last_revision
  s.primary_button.pressed.emit();await frame()
  ck(a.screen_name=="battle" and a.battle.formation==slots and a.player.state.team==owned,"save real battle slots")
  var loaded:=SaveStore.new(a.save_directory).load_state()
  ck(loaded.player.team==owned and loaded.formation==slots and a.store.last_revision==rev+1,"durable owner-only/team slots")
  a.queue_free();await frame(3)
 # C13 local reduced roster, C14/91 local positions; cancellation exactly restores.
 var a:=make("late",true);await frame(2)
 var team:Array=a.player.state.team.duplicate()
 var before:Dictionary=a.state.duplicate(true)
 var rev:int=a.store.last_revision
 a.open_stage(80)
 var b:Control=a.battle
 b.finish_loading()
 var relay_start:int=b.stage.relay.start
 ck(b.restore_relay_layout([team[0]],[relay_start] as Array[int]),"actual C13 one-dog local roster")
 ck(b._reserve.size()==4,"four local reserves")
 b.team_button.pressed.emit();await frame()
 var s:Control=a.screen
 ck(s._full_party_note and s.picked==team,"clearly edits full squad")
 a.go_back();await frame()
 ck(a.battle==b and b._reserve.size()==4 and b.formation==[relay_start] and b.squad.size()==1,"C13 cancel returns exact local roster")
 ck(a.state==before and a.store.last_revision==rev,"C13 cancel no persist")
 for n:int in [83,85,86,91]:
  a.open_stage(n);b=a.battle;b.finish_loading()
  var from:int=b.formation[0]
  var at:int=15
  while at in b.formation or at in b.stage.get("blocked_cells",[]):at+=1
  b.board.cell_tapped.emit(from);b.board.cell_tapped.emit(at)
  ck(b.formation[0]==at,"actual stage local move "+str(n))
  ck(a.state==before,"defer app state prior to launch "+str(n))
  var loc:Array=b.formation.duplicate()
  b.team_button.pressed.emit();await frame();s=a.screen
  ck(s.cells==loc,"paused local slots accurately shown "+str(n))
  s.board_cells[loc[0]].pressed.emit();s.board_cells[loc[1]].pressed.emit()
  a.go_back();await frame()
  ck(a.battle==b and a.battle.formation==loc,"same local setup after cancel "+str(n))
  ck(a.state==before and a.store.last_revision==rev,"no persist while editing/cancel "+str(n))
 # Blocked fallback appears exactly and is explicitly committed only via Save.
 a.state.formation.assign([20,24,27,16,29])
 ck(a.save_now()==OK,"checkpoint collision preset")
 before=a.state.duplicate(true);rev=a.store.last_revision
 for n:int in [87,88,89,90]:
  a.open_stage(n);b=a.battle;b.finish_loading()
  var loc:Array=b.formation.duplicate()
  ck(loc!=before.formation,"old blocked collision reproduced "+str(n))
  b.team_button.pressed.emit();await frame();s=a.screen
  ck(s._adjusted and s.cells==loc and not s._hint.text.is_empty(),"deterministic fallback visible "+str(n))
  ck(a.state==before and a.store.last_revision==rev,"fallback preview no write")
  for at:int in b.stage.blocked_cells:
   if at>=15:ck(s.board_cells[at].disabled,"known crate cell disabled")
  if n<90:
   s.back_button.pressed.emit()
   ck(a.battle==b and b.formation==loc,"cancel fallback preserves same actual board")
  else:
   s.primary_button.pressed.emit();await frame()
   ck(a.battle.formation==loc and a.state.formation==loc and a.store.last_revision==rev+1,"explicit save actual fallback")
   ck(SaveStore.new(a.save_directory).load_state().formation==loc,"explicit authored positions cold load")
 a.queue_free();await frame(3)
 print("ADVISOR_TRANSACTIONS checks=",checks," fails=",fails)
 quit(1 if fails else 0)
