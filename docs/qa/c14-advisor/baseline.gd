extends SceneTree
const Pacing = preload("res://tools/balance/pacing.gd")
const IDS = [["vang","muc","milo","bap","lap"],["milo","muc","vang","bao","dau"],["bap","may","muc","bong","vang"]]
const STARTERS = ["vang","milo","bap"]
var checks:=0
var bad:=0
var lines: Array[String]=[]
func check(ok: bool, m:String)->void:
 checks+=1
 if not ok:
  bad+=1
  printerr("FAIL: ",m)
func mk_form(z:int,n:int)->Array[int]:
 var f:Array[int]=[]
 var a:=range(15,30);a.erase(22)
 var rng:=RandomNumberGenerator.new();rng.seed=58071+379*z
 if n>=80:
  for i in 4:
   var at:=rng.randi_range(0,a.size()-1);f.append(a.pop_at(at))
  f.insert(z%5,22)
 else:
  a.append(22)
  for i in 5:
   var at:=rng.randi_range(0,a.size()-1);f.append(a.pop_at(at))
 return f
func profile(ix:int)->void:
 var p:=Player.new(Player.default_state(),func()->String:return "2026-12-27")
 p.adopt(STARTERS[ix]);p.claim_daily()
 for n:int in range(1,78):
  if n==61:p.see("epilogue:vet-sang-sau-gieng-co")
  var avail:Array=[]
  for id:String in IDS[ix]:
   if p.state.dogs.has(id):avail.append(id)
  for id:String in p.state.team:
   if avail.size()<mini(5,p.state.dogs.size()) and id not in avail:avail.append(id)
  p.set_team(avail);Pacing.spend(p,{})
  check(p.claim_stage(n).ok,"preparation receipt %d"%n)
 check(p.state.team.size()==5,"full field")
 print("PROFILE ",ix," team=",p.state.team," levels=",p.state.team.map(func(i):return p.state.dogs[i].level)," stars=",p.state.team.map(func(i):return p.state.dogs[i].star))
 Pacing.spend(p,{})
 for n in range(78,83):
  var stage:=Progression.stage_for_battle(n)
  var squad:=p.squad_for_stage(n) if n==78 else p.restoration_squad(n,p.state.team)
  var win:DogBattle
  for z in 16:
   var f:=mk_form(z,n)
   var b:=DogBattle.create(stage,f,squad,Progression.foe_pm(n))
   if not b: check(false,"no battle");return
   var final:=b.run()
   var q:=DogBattle.create(stage,f,squad,Progression.foe_pm(n))
   q.record_events=false
   check(q.run()==final,"recorder")
   lines.append(str(ix,"|",n,"|",f,"|",JSON.stringify(final),"|",JSON.stringify(b.events).sha256_text()))
   if win==null and final.outcome=="won":win=b
  check(win!=null,"M%d old-only victory profile%d"%[n,ix])
  if win==null:return
  var receipt:=p.claim_stage(n,win)
  check(receipt.ok,"first-clear")
  var digest:=JSON.stringify(p.state,"",true).sha256_text()
  check(not p.claim_stage(n,win).ok and JSON.stringify(p.state,"",true).sha256_text()==digest,"no dup treat")
  if n==78:p.see("epilogue:trai-dat-an-toan")
  lines.append("receipt "+str(ix)+" "+str(n)+" "+JSON.stringify(receipt,"",true)+" "+digest)
 check(p.state.claimed==82 and p.owns_dom(),"saved at M82")
 var f:=FileAccess.open("/tmp/od-c14-adv-profile%d.json"%ix,FileAccess.WRITE)
 if f: f.store_string(JSON.stringify(p.state))
func _init()->void:
 for ix in IDS.size():profile(ix)
 var dst:=FileAccess.open("/tmp/od-c14-adv-baseline-out.txt",FileAccess.WRITE)
 for x in lines:dst.store_line(x)
 print("ADVISOR actual old M78..82 cases=",lines.size()," checks=",checks," failed=",bad," signature=","\n".join(lines).sha256_text())
 quit(1 if bad else 0)

