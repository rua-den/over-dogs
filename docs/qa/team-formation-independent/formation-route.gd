extends SceneTree
## Standalone independent verification through actual release MainScene buttons; no product edits.
const MAIN=preload("res://ui/main.tscn")
const BS=preload("res://ui/battle_screen.gd")
const LOCALE=preload("res://ui/i18n/game_locale.gd")
var app:Control
var err:Array=[]
var checks:=0
var geo:Dictionary={}
var snaps:Array=[]
var output:String
var language:String
var size0:Vector2i
var mode:String
func _initialize()->void:run.call_deferred()
func ck(v:bool,l:String)->bool:
 checks+=1
 if not v:err.append(l);printerr("FORMATION_FAIL ",l)
 return v
func frames(n:int=5)->void:
 for q in n:await process_frame
func rect(n:Control)->Array:
 var r:Rect2=root.get_final_transform()*n.get_global_rect()
 return [r.position.x,r.position.y,r.size.x,r.size.y]
func mark(n:Control,label:String)->void:
 if is_instance_valid(n):geo[label]=rect(n)
func press(n:Button,l:String)->bool:
 if not ck(is_instance_valid(n) and n.is_visible_in_tree() and not n.disabled,l):return false
 mark(n,l);n.pressed.emit();await frames();return true
func snap(l:String)->void:
 if DisplayServer.get_name()=="headless":return
 await frames(2)
 var im=root.get_texture().get_image()
 if ck(im!=null and not im.is_empty() and im.get_size()==size0,"native framebuffer exact "+l):
  var path:=output.path_join(l+".png");ck(im.save_png(path)==OK,"save "+l);snaps.append([l,FileAccess.get_sha256(path)])
func open()->void:
 app=MAIN.instantiate();app.save_directory=output;app.playtest_enabled=false;app.today=func()->String:return "2026-12-24"
 root.add_child(app);await frames(9)
func shut()->void:
 if is_instance_valid(app):app._music.stop();app._sound.stop();app.queue_free();await frames(7)
func hashfile()->String:return FileAccess.get_sha256(output.path_join("save.json"))
func body()->Dictionary:
 var f:=FileAccess.open(output.path_join("save.json"),FileAccess.READ)
 if f==null:return {}
 return JSON.parse_string(JSON.parse_string(f.get_as_text()).body)
func settle_intro(n:Button)->void:
 var end:=Time.get_ticks_msec()+1800
 while n.disabled and Time.get_ticks_msec()<end:await process_frame
func first_yard()->bool:
 if not ck(app.screen_name=="intro","genuine empty slot intro"):return false
 app.screen.name_edit.text="Cún QA"
 if not await press(app.screen.primary_button,"intro-adopt"):return false
 await settle_intro(app.screen.primary_button)
 if not await press(app.screen.primary_button,"intro-feed"):return false
 await settle_intro(app.screen.primary_button)
 if not await press(app.screen.primary_button,"intro-learn"):return false
 if not await press(app.screen.stage_buttons[1],"intro-map-M1"):return false
 if not await press(app.screen.fight_button,"intro-M1-setup"):return false
 var b=app.battle
 if not ck(b!=null and b.stage.id==1,"genuine fresh M1 setup"):return false
 if b.coach_skip!=null and b.coach_skip.visible:await press(b.coach_skip,"intro-skip-coach")
 if not await press(b.start_button,"intro-M1-start"):return false
 b.set_process(false)
 var steps:=0
 while b.mode!=BS.Mode.RESULT and steps<30000:b._process(.025);steps+=1
 if not ck(b.mode==BS.Mode.RESULT and b.sim.outcome=="won" and app.player.state.claimed==1,"real unmodified M1 natural win and earned new dog"):return false
 if not await press(b.result_panel.home_button,"intro-M1-home"):return false
 if app.screen_name=="reward":
  if app.screen.skip_button!=null and app.screen.skip_button.visible:await press(app.screen.skip_button,"fresh-skip-reveal")
  app.screen.finish_reveal()
  if app.screen.home_button!=null:await press(app.screen.home_button,"fresh-reward-home")
 if not ck(app.screen_name=="home","earned first Yard"):return false
 return true
func board(p:Control)->bool:
 if not ck(is_instance_valid(p.find_child("FormationBoard",true,false)) and p.get("board_cells") is Dictionary,"actual new board exists"):return false
 var cells:Dictionary=p.board_cells
 if not ck(cells.size()==15,"15 physical own slots no enemy"):return false
 var last:Rect2
 for c:int in range(15,30):
  if not ck(cells.has(c) and cells[c].name=="FormationCell_%s"%c,"typed owned cell "+str(c)):return false
  var n:Button=cells[c]
  var box:=Rect2(Vector2(rect(n)[0],rect(n)[1]),Vector2(rect(n)[2],rect(n)[3]))
  ck(n.is_visible_in_tree() and not n.disabled and n.accessibility_name!="" and box.has_area(),"populated interactive accessible slot "+str(c))
  var view:=Rect2(Vector2.ZERO,Vector2(size0))
  ck(view.encloses(box) and not box.intersects(Rect2(Vector2(rect(p.primary_button)[0],rect(p.primary_button)[1]),Vector2(rect(p.primary_button)[2],rect(p.primary_button)[3]))),"cell within first viewport and not CTA "+str(c))
  if c>15 and c%5!=0:ck(box.position.x>last.position.x and absf(box.position.y-last.position.y)<2,"natural horizontal row "+str(c))
  if c>15 and c%5==0:ck(box.position.y>=last.end.y-.5,"distinct three rows "+str(c))
  mark(n,"cell-"+str(c));last=box
 geo["draft"]=p.cells.duplicate();await snap("team-entry")
 return true
func scope()->Dictionary:
 var s:Dictionary=body();s.erase("formation")
 if s.get("player") is Dictionary:s.player.erase("team")
 return s
func route()->bool:
 var fresh:=mode=="fresh"
 if fresh:
  if not await first_yard():return false
 if not ck(app.screen_name=="home" and app.player.state.claimed==(1 if fresh else 68),"correct Yard frontier"):return false
 var team:Array=app.player.state.team.duplicate();var f0:Array=app.state.formation.duplicate();var initial:=hashfile()
 var old:Dictionary=app.state.duplicate(true);var oldscope:=scope()
 if not await press(app.screen.team_button,"yard-team"):return false
 var p=app.screen
 if not await board(p):return false
 var expected_squad:Array=app.player.team_for_stage(2 if fresh else 69)
 ck(p.picked==team and p.cells==f0,"identity and legal positions reflect saved state")
 if fresh:
  ck(team.size()<5 and expected_squad.size()==5,"fresh borrowed identities separated")
  for g in expected_squad.slice(team.size()):ck(not p.dog_buttons.has(g),"guest absent from owned bench "+str(g))
 var empty:int=-1
 for c in range(15,30):
  if c not in f0:empty=c;break
 if not await press(p.board_cells[f0[0]],"cancel-select"):return false
 if not await press(p.board_cells[empty],"cancel-move"):return false
 var expect:Array=f0.duplicate();expect[0]=empty
 if not ck(p.cells==expect and p.picked==team,"move drafted one actual dog"):return false
 ck(app.state==old and hashfile()==initial,"no player or disk writes before Save")
 if not await press(p.back_button,"cancel-back"):return false
 if not ck(app.screen_name=="home" and app.state==old and hashfile()==initial,"Back discards draft whole state and original file"):return false
 if not await press(app.screen.team_button,"yard-reopen-team"):return false
 p=app.screen
 ck(p.cells==f0 and p.picked==team,"reopened clean draft")
 if not await press(p.board_cells[f0[0]],"save-select"):return false
 if not await press(p.board_cells[empty],"save-move"):return false
 if not await press(p.board_cells[expect[0]],"select-swap"):return false
 if not await press(p.board_cells[expect[1]],"do-swap"):return false
 var tmp:int=expect[0];expect[0]=expect[1];expect[1]=tmp
 if not ck(p.cells==expect and p.picked==team,"swap exchanges two positions retains IDs"):return false
 var kept:Array=team.duplicate()
 if not fresh:
  if not ck("bong" in p.dog_buttons and "bong" not in team,"real reserve selected at five"):return false
  for id in p.dog_buttons:mark(p.dog_buttons[id],"bench-"+id)
  var scroll=p.body.get_parent()
  geo["bench-viewport"]=rect(scroll)
  var reserve="bong" if size0.x==412 else "xoay"
  if not await press(p.dog_buttons[reserve],"reserve-active"):return false
  if not await press(p.board_cells[expect[2]],"reserve-to-slot"):return false
  kept[2]=reserve
  if not ck(p.picked==kept and p.cells==expect,"one reserve click then one occupied slot exact replacement at 5/5"):return false
 else:
  var i:int=expected_squad.size()-1;var spare:int=-1
  for c in range(15,30):
   if c not in expect:spare=c;break
  await press(p.board_cells[expect[i]],"guest-select");await press(p.board_cells[spare],"guest-move");expect[i]=spare
  if not ck(p.picked==kept and p.cells==expect,"guest moved while remaining a non-roster identity"):return false
 if not ck(app.state==old and hashfile()==initial,"all changes strictly draft before Save"):return false
 var rev:int=app.store.last_revision
 if not await press(p.primary_button,"save-commit"):return false
 if not ck(app.screen_name=="home" and app.state.formation==expect and app.player.state.team==kept and scope()==oldscope,"save both arrays only; no campaign mutation"):return false
 geo["commit"]={"oldrev":rev,"newrev":app.store.last_revision,"storedCells":body().formation.duplicate(),"storedTeam":body().player.team.duplicate()}
 ck(app.store.last_revision==rev+1 and body().formation.map(func(n):return int(n))==expect and body().player.team==kept,"one actual SaveStore revision writes both")
 var saved:=hashfile()
 await shut();await open()
 geo["coldScreen"]=app.screen_name
 if not ck(app.screen_name in (["home","reward"] if fresh else ["home"]) and app.state.formation==expect and app.player.state.team==kept and hashfile()==saved,"real cold instance recovers both arrays no write"):return false
 if fresh and app.screen_name=="reward":
  if app.screen.skip_button!=null and app.screen.skip_button.is_visible_in_tree():await press(app.screen.skip_button,"cold-claim-skip")
  if app.screen_name=="reward":
   app.screen.finish_reveal();await frames()
   if app.screen.home_button!=null:await press(app.screen.home_button,"cold-claim-yard")
  if not ck(app.screen_name=="home" and app.state.formation==expect and app.player.state.team==kept,"earned M1 unclaimed arrival acknowledged no formation loss"):return false
  saved=hashfile()
 if not await press(app.screen.map_button,"yard-map"):return false
 if not await press(app.screen.fight_button,"map-fight"):return false
 var b=app.battle
 if not ck(b!=null and b.mode==BS.Mode.SETUP and b.stage.id==(2 if fresh else 69) and b.formation==expect,"actual next stage sees exact chosen legal cells"):return false
 var sq:Array=b.squad.map(func(u):return u.id)
 ck(sq==app.player.team_for_stage(b.stage.id) and sq.slice(0,kept.size())==kept,"actual setup dog-to-cell identity parity")
 for at:int in range(15,30):
  var point:Vector2=root.get_final_transform()*(b.board.get_global_transform()*b.board.centre(at))
  geo["setup-point-"+str(at)]=[point.x,point.y]
 mark(b.start_button,"actual-start")
 await snap("next-setup")
 if not await press(b.team_button,"stage-team"):return false
 p=app.screen
 ck(app.screen_name=="team" and p.args.get("stage")==b.stage.id if is_instance_valid(b) else p.args.get("stage")== (2 if fresh else 69),"correct team origin stage")
 var seq:int=app.state.battles
 await press(p.back_button,"stage-cancel")
 b=app.battle
 ck(b!=null and b.mode==BS.Mode.SETUP and b.formation==expect and app.state.battles==seq and hashfile()==saved,"stage Cancel returns correct non-running preview unchanged")
 await press(b.team_button,"stage-team2")
 await press(app.screen.primary_button,"stage-save")
 b=app.battle
 ck(b!=null and b.mode==BS.Mode.SETUP and b.formation==expect and app.state.battles==seq,"stage Save returns correct non-running preview")
 # Touch the actual Stage board first. Returning from Team via Cancel must retain that transient draft.
 var drafted=expect.duplicate()
 var dst=-1
 for c in range(15,30):
  if c not in drafted and c not in b.stage.get("blocked_cells",[]):dst=c;break
 if b._selected>=0:b.tap_cell(b.formation[b._selected])
 b.tap_cell(drafted[0]);b.tap_cell(dst);await frames()
 drafted[0]=dst
 ck(b.formation==drafted,"real stage pending relocation before Team")
 var stage_disk=hashfile()
 await press(b.team_button,"stage-pending-team")
 p=app.screen
 ck(p.cells==drafted,"stage Team opens same pending positions")
 await press(p.back_button,"stage-pending-cancel")
 b=app.battle
 ck(b!=null and b.formation==drafted and b.mode==BS.Mode.SETUP and hashfile()==stage_disk,"stage Team Cancel keeps pre-launch preview and identical canonical bytes")
 geo["expected_cells"]=expect;geo["expected_team"]=kept;geo["expected_squad"]=sq;geo["initial_team"]=team;geo["initial_formation"]=f0;geo["firstEmpty"]=empty
 return true
func run()->void:
 var a:=OS.get_cmdline_user_args()
 if a.size()!=5 or not a[0].begins_with("/tmp/od-formation-qa-20261228/") or a[2] not in ["old","fresh"] or a[3] not in ["vi","en"] or a[4] not in ["320","412","desktop"]:quit(2);return
 output=a[0];mode=a[2];language=a[3];size0=Vector2i(320,568) if a[4]=="320" else (Vector2i(412,915) if a[4]=="412" else Vector2i(1024,768))
 DirAccess.make_dir_recursive_absolute(output)
 if FileAccess.file_exists(output.path_join("save.json")):printerr("isolated output already contains a save");quit(2);return
 if mode=="old" and not ck(FileAccess.get_sha256(a[1])=="650318bb47d066f5054ced9585c96139d1e7a61c6a1481973aecfed13802be9b" and DirAccess.copy_absolute(a[1],output.path_join("save.json"))==OK,"exact M68 v5 old save"):quit(2);return
 LOCALE.preference_path=output.path_join("locale.cfg");LOCALE.change(language)
 root.size=size0;await open()
 var ok:=await route();await shut()
 var f:=FileAccess.open(output.path_join("proof.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"w":size0.x,"h":size0.y,"lang":language,"mode":mode,"checks":checks,"errors":err,"geom":geo,"snaps":snaps,"pass":ok and err.is_empty()})+"\n");f.close()
 print("FORMATION_NATIVE ",mode," ",language," ",size0," checks=",checks," errors=",err)
 quit(int(not ok or not err.is_empty()))
