extends SceneTree
const MAIN=preload("res://ui/main.tscn")
const BS=preload("res://ui/battle_screen.gd")
var app:Control
var errors:Array[String]=[]
var checks:=0
var logrows:Array=[]
var output:String
func _initialize()->void: run.call_deferred()
func ck(ok:bool,label:String)->bool:
 checks+=1
 if not ok:errors.append(label);printerr("FAIL ",label)
 return ok
func frames(n:int=5)->void:
 for i in n:await process_frame
func press(node:Button,label:String)->bool:
 if not ck(is_instance_valid(node) and node.is_visible_in_tree() and not node.disabled,label):return false
 node.pressed.emit()
 await frames()
 return true
func digest()->String:return FileAccess.get_sha256(output.path_join("save.json"))
func route()->void:
 if not ck(app.screen_name=="home" and app.player.state.claimed==68,"old envelope through actual boot"):return
 var team:Array=app.player.state.team.duplicate()
 var form:Array=app.state.formation.duplicate()
 var initial:=digest()
 if not await press(app.screen.team_button,"Yard actual Team entry"):return
 if not ck(app.screen_name=="team","Team screen open"):return
 var p=app.screen
 ck(p.picked==team and p.dog_buttons.size()==10 and p._grid.columns==3,"live026 roster check tiles, no own board")
 ck(p.find_children("*","DogBoard",true,false).is_empty() and p.find_children("*","FoeBoard",true,false).is_empty(),"live026 no board node")
 ck(p.primary_button.text=="Lưu đội","localized footer")
 var inactive:String="bong"
 ck(not team.has(inactive),"valid old inactive candidate")
 await press(p.dog_buttons[inactive],"try reserve when team full")
 ck(p.picked==team,"live026 cannot directly replace at 5/5")
 await press(p.dog_buttons[team[0]],"toggle active dog")
 ck(p.primary_button.disabled,"live026 checkbox requires remove first")
 await press(p.dog_buttons[inactive],"old select replacement")
 ck(not p.primary_button.disabled and p.picked[0]==inactive,"ordered slot replacement old behavior")
 ck(app.player.state.team==team and app.state.formation==form and digest()==initial,"draft never committed before save")
 await press(p.back_button,"discard from Yard")
 ck(app.screen_name=="home" and app.player.state.team==team and app.state.formation==form and digest()==initial,"Yard Back retains exact old saved bytes")
 await press(app.screen.map_button,"open map")
 await press(app.screen.fight_button,"map selected actual M69")
 var b=app.battle
 if not ck(b!=null and b.mode==BS.Mode.SETUP and b.stage.id==69 and b.formation==form,"legal canonical M69 setup uses global formation"):return
 var ids:Array=[]
 for u in b.squad:ids.append(u.id)
 ck(ids==team,"setup order matches dog identities")
 await press(b.team_button,"stage setup actual Team button")
 ck(app.screen_name=="team" and app.screen.args.get("stage")==69,"stage context preserved")
 await press(app.screen.primary_button,"no-op Save in stage")
 b=app.battle
 ck(b!=null and b.stage.id==69 and b.mode==BS.Mode.SETUP and b.formation==form,"no-op returns to same stage preview only")
 logrows.append({"team":team,"formation":form,"stage":b.stage.id,"save_before":initial,"save_after":digest(),"mode":b.mode,"old_board_in_team":false})
func run()->void:
 var args=OS.get_cmdline_user_args()
 if args.size()!=2 or not args[0].begins_with("/tmp/od-formation-qa-20261228/") or not args[1].is_absolute_path():quit(2);return
 output=args[0];DirAccess.make_dir_recursive_absolute(output)
 if not ck(not FileAccess.file_exists(output.path_join("save.json")) and DirAccess.copy_absolute(args[1],output.path_join("save.json"))==OK,"fresh isolated QA file path"):quit(2);return
 root.size=Vector2i(320,568)
 app=MAIN.instantiate();app.save_directory=output;app.playtest_enabled=false;app.today=func()->String:return "2026-12-24"
 root.add_child(app);await frames(8)
 await route()
 var f=FileAccess.open(output.path_join("formation-baseline.json"),FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"errors":errors,"routes":logrows})+"\n");f.close()
 print("FORMATION_BASELINE checks=",checks," errors=",errors)
 app._music.stop();app._sound.stop();app.queue_free();await create_timer(.4).timeout;await frames(7);quit(int(not errors.is_empty()))
