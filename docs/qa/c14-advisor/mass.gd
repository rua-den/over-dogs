extends SceneTree
const TEAM=[["vang","muc","milo","bap","lap"],["milo","muc","vang","bao","dau"],["bap","muc","bong","vang","milo"],["xu","dau","tuyet","may","bao"],["dom","vang","dau","bao","muc"]]
const ORGS=[["vang","muc","milo","bap","lap"],["milo","muc","vang","bao","dau"],["bap","muc","bong","vang","milo"]]
var nd:=0;var bad:=[];var rows:Dictionary={}
func _init()->void:
 for n in [83,85,86]:
  var stage:=Progression.stage_for_battle(n)
  if stage.is_empty():print("NOT_RUN no authored ",n);quit(3);return
  for ix in 5:
   var by:=TEAM[ix] as Array
   var validated:=true
   for id:String in by:
    if GameData.dog(id).is_empty(): validated=false
   if not validated:print("SKIP invalid roster ",by);continue
   var p:Player
   if ix<3:p=Player.new(Player.sanitize(JSON.parse_string(FileAccess.get_file_as_string("/tmp/od-c14-adv-profile%d.json"%ix))))
   for count in [4,5]:
    var ids:Array=by.slice(0,count)
    for tier in [0,1]:
     var squad:Array[Dictionary]=[]
     if tier==0 and ix<3:
      squad=p.restoration_squad(n,ids)
     else:
      var build:Dictionary={"level":35 if tier==0 else 60,"star":3 if tier==0 else 5,"gear":{}}
      for id:String in ids:
       var u:=Progression.build_unit(id,build,{},ids);u.loaned=false;squad.append(u)
     var key:=str(n,"/",ix,"/",count,"/",tier)
     var rr:={"N":0,"W":0,"KO":0,"TO":0,"max":0,"post":0}
     var seen:={}
     for sample in 125:
      var f:Array[int]=[];var rng:=RandomNumberGenerator.new();rng.seed=13571+sample*4241+ix*29+tier*31+n*7+count
      var available:=range(15,30);available.erase(16);available.erase(18)
      f.assign([16,18])
      for j in range(2,count):f.append(available.pop_at(rng.randi_range(0,available.size()-1)))
      for j in range(count-1,0,-1):
       var dest:=rng.randi_range(0,j);var tmp:=f[dest];f[dest]=f[j];f[j]=tmp
      var fk:=str(f);if seen.has(fk):continue
      seen[fk]=true
      var b:=DogBattle.create(stage,f,squad,Progression.foe_pm(n))
      if b==null:bad.append([key,f,"failed enter"]);continue
      b.record_events=false;var w:=-1
      while b.outcome=="":
       b.step()
       if w<0 and b._foe_alive==0:w=b.tick
      rr.N+=1;rr.max=maxi(rr.max,b.tick);nd+=1
      if b.outcome=="won":rr.W+=1
      if b.reason=="holder_ko":rr.KO+=1
      if b.reason=="timeout":
       rr.TO+=1
       if bad.size()<20:bad.append([n,ix,ids,count,tier,f,w,b.reason,b._grid,b.paired_ticks,b.units[b.paired_holders[0]].cell,b.units[b.paired_holders[1]].cell])
      if w>=0:rr.post+=1
     rows[key]=rr
  print("FINISHED M",n," actual=",nd," timeout_examples=",bad.size())
 var out:=FileAccess.open("/tmp/od-c14-adv-mass-results.json",FileAccess.WRITE)
 out.store_string(JSON.stringify({"cases":nd,"groups":rows,"to_or_invalid":bad},"\t"))
 print("MASS cases=",nd," timeouts/invalid examples=",bad)
 quit(0)
