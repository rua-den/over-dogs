extends SceneTree
## Generates three synthetic profiles from existing stage receipts and real
## native M78..86 wins, against published patch020 only. NO C15 runtime.
const IDS = [["vang","muc","milo","bap","lap"],["milo","muc","vang","bao","dau"],["bap","may","muc","bong","vang"]]
const STARTERS = ["vang","milo","bap"]
var checks:=0
var fail:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:
  fail+=1;printerr("FAIL: ",msg)
# Existing pacing.gd::spend() without preference score (pref={}); repo's
# level/star/gear APIs only, no edited stats. No sim of M1..77 claimed.
func spend(p:Player)->void:
 var state:=p.state
 for id:String in state.team:
  while p.star_up(id).ok: pass
 var focus:String=state.team[0]
 for id:String in state.team:
  if state.dogs[id].star < state.dogs[focus].star:focus=id
 p.set_focus(focus)
 while true:
  var low:String=state.team[0]
  for id:String in state.team:
   if state.dogs[id].level<state.dogs[low].level:low=id
  if not p.level_up(low).ok:break
 while true:
  var slot:String=GameData.SLOTS[0]
  for other:String in GameData.SLOTS:
   if state.slots[other]<state.slots[slot]:slot=other
  if not p.slot_up(slot).ok:break
 for id:String in state.team:
  for slot:String in GameData.SLOTS:
   var best:=""
   var worn:Dictionary=state.dogs[id].gear.get(slot,{})
   var best_score:int=2*int(worn.get("tier",0))
   for key:String in state.bag:
    var item:=GameData.item(key.get_slice(":",0))
    if item.slot != slot:continue
    var score:=2*int(key.get_slice(":",1))
    if score>best_score:best=key;best_score=score
   if best!="":p.equip(id,slot,best.get_slice(":",0),int(best.get_slice(":",1)))
func formation(z:int,n:int)->Array[int]:
 var f:Array[int]=[];var a:=range(15,30);a.erase(22)
 var rng:=RandomNumberGenerator.new();rng.seed=58071+379*z
 if n in [83,85,86]:
  a=range(15,30);a.erase(16);a.erase(18);f=[16,18]
  for i in 3:f.append(a.pop_at(rng.randi_range(0,a.size()-1)))
  for j in range(4,0,-1):
   var to:=rng.randi_range(0,j);var t:=f[j];f[j]=f[to];f[to]=t
 elif n in [79,80,81,82]:
  for i in 4:f.append(a.pop_at(rng.randi_range(0,a.size()-1)))
  f.insert(z%5,22)
 else:
  a.append(22)
  for i in 5:f.append(a.pop_at(rng.randi_range(0,a.size()-1)))
 return f
func _init()->void:
 ck(GameData.stage_count()==86,"exact old 86 stages")
 var output:=OS.get_environment("OD_ADVISOR_FRONTIERS")
 for ix in IDS.size():
  var d:=output.path_join(str(ix))
  DirAccess.make_dir_recursive_absolute(d)
  var w:=SaveStore.default_state()
  var p:=Player.new(w.player,func()->String:return "2026-12-27")
  p.adopt(STARTERS[ix]);p.claim_daily()
  for n:int in range(1,78):
   if n==61:p.see("epilogue:vet-sang-sau-gieng-co")
   var avail:Array=[]
   for id:String in IDS[ix]:
    if p.state.dogs.has(id):avail.append(id)
   for id:String in p.state.team:
    if avail.size()<mini(5,p.state.dogs.size()) and id not in avail:avail.append(id)
   p.set_team(avail);spend(p)
   ck(p.claim_stage(n).ok,"preparation receipt %d"%n)
  spend(p)
  var authored_receipts:Array=[]
  var original_team:Array=p.state.team.duplicate()
  ck(original_team.size()==5 and "dom" not in original_team,"M77 initial owned five")
  var old_builds:Dictionary={}
  for id:String in original_team:old_builds[id]=p.state.dogs[id].duplicate(true)
  for n in range(78,87):
   var stage:=Progression.stage_for_battle(n)
   var squad:=p.squad_for_stage(n) if n==78 else p.restoration_squad(n,original_team)
   var won:DogBattle
   var chosen:Array[int]=[]
   for z in 64:
    var f:=formation(z,n)
    if DogBattle.check(stage,f,squad,Progression.foe_pm(n))!="":continue
    var b:=DogBattle.create(stage,f,squad,Progression.foe_pm(n))
    if b.run().outcome=="won":
     won=b;chosen=f;break
   ck(won!=null,"real M%d clear profile %d"%[n,ix])
   if won==null:break
   var r:=p.claim_stage(n,won)
   ck(r.ok,"canonical receipt %d"%n)
   ck(r.reward.dog=="" if n!=82 else r.reward.dog=="dom","only authorized M82 arrival")
   if n==78:p.see("epilogue:trai-dat-an-toan")
   if n==82:p.see("story:dom")
   w.formation=chosen.duplicate()
   var line:=[n,won.tick,chosen,r.reward,JSON.stringify(won.events).sha256_text()]
   authored_receipts.append(line)
  ck(p.state.claimed==86 and p.owns_dom() and p.state.dogs.size()>=5,"M86 terminal + ownership")
  ck(p.state.team==original_team,"unchanged active old roster")
  for id:String in original_team:ck(p.state.dogs[id]==old_builds[id],"no spending after M77")
  var save:=SaveStore.new(d);save.load_state()
  ck(save.save_state(w)==OK,"unread frontier saved")
  var unread_copy:=SaveStore.new(d).load_state()
  ck(unread_copy.player.claimed==86,"cold unread frontier")
  var raw_path:=d.path_join("unread.json")
  var raw:=FileAccess.get_file_as_bytes(d.path_join(SaveStore.MAIN))
  var unread:=FileAccess.open(raw_path,FileAccess.WRITE);unread.store_buffer(raw);unread.close()
  p.see("epilogue:vuon-den-sang")
  ck(save.save_state(w)==OK,"acknowledged frontier save")
  var cold:=SaveStore.new(d).load_state()
  ck(cold.player.claimed==86 and cold.player.seen.has("epilogue:vuon-den-sang"),"cold acknowledged frontier")
  var source_receipt:={"source":"native published patch020; simulated seeding of receipts through M77, actual M78..86 wins, no spend after M77; no real user data","starter":STARTERS[ix],"team":original_team,"levels":original_team.map(func(i):return p.state.dogs[i].level),"stars":original_team.map(func(i):return p.state.dogs[i].star),"receipts":authored_receipts,"read_sha256":FileAccess.get_sha256(d.path_join(SaveStore.MAIN)),"unread_sha256":FileAccess.get_sha256(raw_path)}
  var file:=FileAccess.open(d.path_join("fixture-proof.json"),FileAccess.WRITE);file.store_string(JSON.stringify(source_receipt));file.close()
  print("PROFILE_",ix," ",JSON.stringify(source_receipt))
 print("FRONTIERS checks=",checks," failures=",fail)
 quit(1 if fail else 0)
