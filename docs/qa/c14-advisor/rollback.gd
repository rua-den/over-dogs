extends SceneTree
## Two genuine Godot program versions share only these generated test saves. No player data.
var fail:=0;var checks:=0
const P="/tmp/od-c14-advisor-rollback-27v2"
func ck(v:bool,m:String)->void:
 checks+=1
 if not v:fail+=1;printerr("FAIL ",m)
func disk(tag:String)->SaveStore:return SaveStore.new(P+"/"+tag)
func state_digest(tag:String)->Dictionary:
 var result:={}
 for file in ["save.json","save.bak.json","save.tmp.json"]:
  var path:String=P+"/"+tag+"/"+file
  if FileAccess.file_exists(path):result[file]=FileAccess.get_sha256(path)
 return result
func fight(p:Player,n:int)->void:
 var f:Array[int]=[];f.assign([21,23,16,18,24] if n<86 else [15,18,16,19,29])
 var sq:=p.restoration_squad(n,p.state.team)
 var b:=DogBattle.create(Progression.stage_for_battle(n),f,sq,Progression.foe_pm(n))
 ck(b!=null,"authored battle exists")
 if b==null:return
 var final:=b.run()
 ck(final.outcome=="won","native win M%d"%n)
 var r:=p.claim_stage(n,b)
 ck(r.ok and r.reward.dog=="","canonical receipt M%d"%n)
 var snap:=JSON.stringify(p.state,"",true);ck(not p.claim_stage(n,b).ok and JSON.stringify(p.state,"",true)==snap,"no duplicate payment")
func _init()->void:
 var mode:=OS.get_cmdline_user_args()[0]
 var tags:Array=["M83","M86"]
 for stop:String in SaveStore.STOP_POINTS:tags.append(stop)
 if mode=="old-make":
  ck(GameData.stage_count()==82,"real prior game")
  var source:=Player.sanitize(JSON.parse_string(FileAccess.get_file_as_string("/tmp/od-c14-adv-profile0.json")))
  ck(source.claimed==82 and source.dom_rescue,"real earned old fixture")
  for tag:String in tags:
   var out:=SaveStore.default_state();out.player=source.duplicate(true)
   var st:=disk(tag);ck(st.save_state(out)==OK,"fresh M82 "+tag)
   var readback:=disk(tag).load_state();ck(readback.player.claimed==82,"reopen old")
 elif mode=="new-play":
  ck(GameData.stage_count()==86,"real pilot")
  for tag:String in tags:
   var st:=disk(tag);var outer:=st.load_state();var p:=Player.new(outer.player,func()->String:return "2026-12-27")
   ck(st.last_load_status=="ok" and p.state.claimed==82 and p.owns_dom(),"canonical old save imports")
   var last:int=83 if tag=="M83" else 86
   var at85:Dictionary={};var at86:Dictionary={}
   for n in range(83,last+1):
    fight(p,n)
    if n==85:at85=p.state.duplicate(true)
    if n==86:at86=p.state.duplicate(true)
    if n==86 and tag in SaveStore.STOP_POINTS:st.stop_after=tag
    var rc:=st.save_state(outer)
    if st.stop_after!="":
     ck(rc==ERR_SKIP,"injected stop reached "+tag)
    else:ck(rc==OK,"game wrote "+str(n))
   if tag in SaveStore.STOP_POINTS:
    var recovered:=disk(tag);var loaded:=recovered.load_state();var q:=Player.new(loaded.player)
    ck(recovered.last_load_status in ["ok","recovered"] and q.state.claimed in [85,86],"interrupted recovery")
    var expected:Dictionary=at85 if q.state.claimed==85 else at86
    ck(JSON.stringify(q.state,"",true)==JSON.stringify(expected,"",true),"exact recovered account "+tag)
    var replayed:bool=q.state.claimed==85
    if replayed:fight(q,86)
    ck(JSON.stringify(q.state,"",true)==JSON.stringify(at86,"",true),"no reward growth after replay "+tag)
    ck(recovered.save_state(loaded)==OK,"stable return")
    print("interruption ",tag," replay=",replayed)
   var printout:=FileAccess.open(P+"/"+tag+"-hash.json",FileAccess.WRITE)
   printout.store_string(JSON.stringify(state_digest(tag),"",true))
   printout.close()
 elif mode=="old-bounce":
  ck(GameData.stage_count()==82,"reverted actual patch019")
  for tag:String in tags:
   var before:=state_digest(tag)
   var old:=disk(tag);var result:=old.load_state()
   ck(old.last_load_status=="newer","reads as newer, not corrupted "+tag)
   ck(old.save_state(result)==ERR_UNAVAILABLE,"no downgrade write "+tag)
   ck(state_digest(tag)==before,"bytes unchanged "+tag)
 elif mode=="new-return":
  ck(GameData.stage_count()==86,"return real pilot")
  for tag:String in tags:
   var expected:Variant=JSON.parse_string(FileAccess.get_file_as_string(P+"/"+tag+"-hash.json"))
   var st:=disk(tag);var actual:=st.load_state();var p:=Player.new(actual.player)
   ck(state_digest(tag)==expected and st.last_load_status in ["ok","recovered"],"unchanged concrete file bytes "+tag)
   ck(p.state.claimed==(83 if tag=="M83" else 86) and p.owns_dom(),"late frontier and recruit available "+tag)
   ck(p.state.team==["vang","muc","milo","bap","lap"] and not p.state.dogs.milo.gear.is_empty(),"team and gear preserved "+tag)
 print("ADVISOR actual save mode=",mode," checks=",checks," failed=",fail)
 quit(1 if fail else 0)
