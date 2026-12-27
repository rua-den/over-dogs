extends SceneTree
## Independent oracle uses public battle board/events only, not candidate's progress helper.
## Late authored stages must exist. Synthetic placeholder maps are never accepted here.
const PAIR := {83: [11,13],85: [11,13],86: [6,13]}
var check_count:=0
var violations:=0
var notes:Dictionary={}
var progress_samples:Dictionary={}
var totals:Dictionary={}
var outputs:Array=[]
var recorder_pairs:=0
var wet:=0
var atbdiffs:=0
func ck(ok:bool,msg:String)->void:
 check_count+=1
 if not ok:
  violations+=1
  if violations<=12:printerr("ORACLE FAIL: ",msg)

func placements(n:int,seed_ix:int)->Array[int]:
 var rng:=RandomNumberGenerator.new();rng.seed=919531+seed_ix*3197+n*55
 var field:=range(15,30);field.erase(16);field.erase(18)
 var list:Array[int]=[16,18]
 for j in range(2,n):list.append(field.pop_at(rng.randi_range(0,field.size()-1)))
 for j in range(n-1,0,-1):
  var to:=rng.randi_range(0,j);var t:int=list[j];list[j]=list[to];list[to]=t
 return list

func check_round(n:int,s:Dictionary,p:Player,ids:Array,f:Array[int],key:String,pairwise:bool)->Dictionary:
 var squad:=p.restoration_squad(n,ids)
 if squad.size()!=ids.size():
  ck(false,"canonical squad not available %d %s"%[n,ids]);return {}
 if DogBattle.check(s,f,squad,Progression.foe_pm(n))!="":
  ck(false,"original legal formation cannot enter %d %s %s"%[n,f,DogBattle.check(s,f,squad,Progression.foe_pm(n))]);return {}
 var b:=DogBattle.create(s,f,squad,Progression.foe_pm(n))
 var d:=0;var mx:=0;var resets:=0;var actual_gust:=0;var wiped_at:=-1;var reached:=0;var both_seen:=false
 var actual_reset_details:Array=[];var role_ids:=[f.find(16),f.find(18)]
 var roles:Array=PAIR.get(n,[])
 var prev_good_last:=-1
 var adj_after_wipe:=0;var movements:=0;var moved_off:=0
 while b.outcome=="":
  var old_pos:=[b.units[role_ids[0]].cell,b.units[role_ids[1]].cell] if roles.size()==2 else []
  var head:=b.events.size();b.step()
  var foe_count:=0;var near:=false;var cnt:=0
  var up:=true
  if not roles.is_empty():
   for t in 2:
    var u:DogUnit=b.units[role_ids[t]]
    up=up and u.hp>0
    if u.hp>0 and u.cell==roles[t]:cnt+=1
  for u:DogUnit in b.units:
   if u.hp<=0 or not u.is_foe:continue
   foe_count+=1
   if roles.size()==2 and (LateTerrain.distance(u.cell,roles[0])==1 or LateTerrain.distance(u.cell,roles[1])==1):near=true
  if foe_count==0 and wiped_at<0:wiped_at=b.tick
  if roles.size()==2:
   for j in range(head,b.events.size()):
    var e:Dictionary=b.events[j];var nmv:=0
    for fx:Dictionary in e.effects:
     if fx.kind=="push" and fx.get("source")=="gust" and int(fx.unit) in role_ids:
      actual_gust+=1
     if fx.kind=="move" and int(fx.unit)==int(e.actor) and int(e.actor) in role_ids:
      ck(LateTerrain.distance(int(fx.from),int(fx.to))==1,"holder non-cardinal move "+key)
      nmv+=1;movements+=1
      if int(fx.from)==int(roles[role_ids.find(int(e.actor))]):moved_off+=1
    if int(e.actor) in role_ids:ck(nmv<=1,"holder double move "+key)
   var was:=d
   d=d+1 if up and cnt==2 and not near else 0
   if d>0:prev_good_last=b.tick
   if d>mx:mx=d
   if cnt==2:both_seen=true
   if d==0 and was>0:
    resets+=1
    if actual_reset_details.size()<3:actual_reset_details.append([b.tick,was,cnt,near,up])
   if not up:ck(b.outcome=="lost","holder KO not terminal "+key)
   elif d>=20:ck(b.outcome=="won","end of 20th real tick not win "+key)
   elif b.outcome=="won":ck(false,"false win %s tick%d streak%d"%[key,b.tick,d])
   if foe_count==0 and up and b.tick<300 and d<20:ck(b.outcome=="","auto-win/finish after wipe "+key)
  if b.tick>301:ck(false,"nonterminal input");break
 var term:=b.result()
 if not roles.is_empty():
  if b.outcome=="won":ck(d==20 and b.units[role_ids[0]].hp>0 and b.units[role_ids[1]].hp>0,"clear without live exact pair "+key)
  if b.reason=="timeout" and wiped_at>=0 and wiped_at<250 and b.units[role_ids[0]].hp>0 and b.units[role_ids[1]].hp>0:
   ck(false,"stranded with >=50 free ticks after wipe "+key+" "+str(f))
 if pairwise:
  var quiet:=DogBattle.create(s,f,squad,Progression.foe_pm(n));quiet.record_events=false
  ck(quiet.run()==term,"presentation/event mode changes result "+key);recorder_pairs+=1
 var tt:Dictionary=totals.get(str(n),{"N":0,"won":0,"ko":0,"timeout":0,"gust":0,"resets":0,"pushes":0,"prewipe_win":0,"late_wipe":0,"recovery":0,"tmin":999,"tmax":0})
 tt.N+=1;tt.won+=int(b.outcome=="won");tt.ko+=int("ko" in b.reason);tt.timeout+=int("timeout" in b.reason);tt.gust+=actual_gust;tt.resets+=resets
 tt.tmin=mini(tt.tmin,b.tick);tt.tmax=maxi(tt.tmax,b.tick)
 if wiped_at<0 and b.outcome=="won":tt.prewipe_win+=1
 if wiped_at>=250:tt.late_wipe+=1
 if resets>0 and b.outcome=="won":tt.recovery+=1
 totals[str(n)]=tt
 var k:=str(n,"/",ids,"/",b.outcome)
 if not notes.has(k):
  notes[k]={"f":f.duplicate(),"reason":b.reason,"tick":b.tick,"wipe":wiped_at,"first_2":both_seen,"max":mx,"reset":actual_reset_details}
 if n==85 and actual_gust>0 and resets>0 and b.outcome=="won" and not progress_samples.has("M85"):
  progress_samples.M85={"key":key,"f":f,"ids":ids,"tick":b.tick,"gust":actual_gust,"reset":actual_reset_details}
 return {"sim":b,"result":term}
func _init()->void:
 if GameData.stage_count()<86:
  print("NOT_RUN: actual C14 authored rows M83–86 not present");quit(3);return
 var counts:Dictionary={}
 for ix in 3:
  var source:Variant=JSON.parse_string(FileAccess.get_file_as_string("/tmp/od-c14-adv-profile%d.json"%ix))
  if not source is Dictionary:
   ck(false,"missing authentic patch019 profile");continue
  var p:=Player.new(Player.sanitize(source),func()->String:return "2026-12-27")
  var start:=p.state.duplicate(true);ck(p.state.claimed==82 and p.owns_dom(),"candidate did not import M82/Đốm")
  for n in range(83,87):
   var stage:=Progression.stage_for_battle(n)
   var victory:DogBattle
   for ksize in [2,3,4,5]:
    var active:Array=p.state.team.slice(0,ksize)
    var uniq:Dictionary={}
    for h in 28:
     var f:=placements(ksize,h+500*ix)
     var key:=str(ix,"/",n,"/",active,"/",f)
     if uniq.has(key):continue
     uniq[key]=true
     var v:=check_round(n,stage,p,active,f,key,h%9==0)
     if v.is_empty():continue
     if v.result.outcome=="won" and ksize==5 and victory==null:victory=v.sim
   ck(victory!=null,"no old-only full squad victory /"+str(ix,"/",n))
   if victory==null:continue
   var r:=p.claim_stage(n,victory)
   ck(r.ok,"canonical reward refused "+str(r)+"/"+str(n))
   if r.ok:
    ck(r.reward.get("dog","")=="","new unwanted recruit")
    var paid:=JSON.stringify(p.state,"",true)
    ck(not p.claim_stage(n,victory).ok and JSON.stringify(p.state,"",true)==paid,"repeat receipt mutations")
   if n==86:ck(p.owns_dom() and p.state.claimed==86 and p.state.team==start.team and p.state.dogs==start.dogs,"progress changed party/roles/stats or didn't finish")
 print("ADVISOR_GAMEPLAY=",JSON.stringify({"engine":Engine.get_version_info().string,"scenes":totals,"record_off_ab":recorder_pairs,"new_gameplay_assertions":check_count,"violations":violations,"examples":progress_samples}))
 var out:=FileAccess.open("/tmp/od-c14-adv-case-results.json",FileAccess.WRITE)
 if out:out.store_string(JSON.stringify({"totals":totals,"examples":notes,"progress":progress_samples,"checks":check_count,"failed":violations},"\t"))
 quit(1 if violations>0 else 0)
