extends SceneTree
# Synthetic boundary/unit fixtures: state preparation only. Never used as proof of genuine progression.
var checks:=0
var failures:=0
func ck(value:bool,why:String)->void:
 checks+=1
 if not value:failures+=1;printerr("FAIL: ",why)
func squad()->Array[Dictionary]:
 var ids:=["milo","muc","vang"];var units:Array[Dictionary]=[]
 for id:String in ids:
  var u:=Progression.build_unit(id,{"level":30,"star":3,"gear":{}},{},ids)
  u.loaned=false;units.append(u)
 return units
func stage()->Dictionary:
 var s:=Progression.stage_for_battle(83)
 var foe:Dictionary=s.foes[0].duplicate(true);foe.cell=1;foe.range=3;foe.pattern="near";foe.power=100000;s.foes=[foe]
 return s
func fixture(cells:Array[int],ticks:int,streak:int)->DogBattle:
 var b:=DogBattle.create(stage(),[16,18,29],squad(),1000)
 b._grid.fill(-1)
 for i in b.units.size():
  var u:=b.units[i];u.cell=cells[i];u.gauge=-100000;b._grid[cells[i]]=i
 b.paired_ticks=streak;b.tick=ticks
 return b
func _init()->void:
 var s:=stage();var sq:=squad()
 var few:Array[Dictionary]=[sq[0]]
 ck(DogBattle.check(s,[16],few,1000)!="","single-holder live start blocked")
 var missing:=DogBattle.setup_view(s,[16],few,1000)
 ck(missing!=null and missing.paired_holders==[0,-1] and missing.outcome=="preview","single-holder editable preview")
 missing.step();ck(missing.tick==0 and not missing.restoration_finished(),"preview inert")
 sq[1].loaned=true
 ck(DogBattle.check(s,[16,18,23],sq,1000)!="","borrowed holder live start blocked")
 var v:=DogBattle.setup_view(s,[16,18,23],sq,1000)
 ck(v!=null and v.paired_holders==[0,-1] and v.outcome=="preview","borrowed not shown as confirmed holder")
 ck(DogBattle.check(s,[22,16,23],sq,1000)!="","missing start")
 for reg in ["dup","float","count","hold","wall","isolated"]:
  var mal:=s.duplicate(true)
  match reg:
   "dup":mal.paired_plates=[11,11]
   "float":mal.paired_plates=[11.5,13]
   "count":mal.paired_need_ticks=19
   "hold":mal.goal="hold"
   "wall":mal.blocked_cells=[11]
   "isolated":mal.blocked_cells=[5,11,1,7];mal.paired_plates=[6,13]
  ck(DogBattle.check(mal,[16,18,23],squad(),1000)!="","invalid "+reg+" rejected")
 var a:=fixture([11,13,29,1],298,18)
 a.step();ck(a.tick==299 and a.paired_ticks==19 and a.outcome=="","nineteen ≠ victory")
 a.step();ck(a.tick==300 and a.outcome=="won" and a.reason=="paired_complete" and a.restoration_finished(),"20th complete inclusive last tick")
 var b:=fixture([11,13,29,1],299,18)
 b.step();ck(b.paired_ticks==19 and b.outcome=="lost" and b.reason=="timeout","19th inclusive last tick timeout")
 var c:=fixture([11,13,29,10],100,19)
 c.step();ck(c.paired_ticks==0 and c.outcome=="","cardinal contest at 19 resets")
 var e:=fixture([11,13,29,5],100,19)
 e.step();ck(e.outcome=="won","diagonal only does not contest")
 var f:=fixture([13,11,29,1],20,19)
 f.step();ck(f.paired_ticks==0 and f.outcome=="","swapped holder identities don't count")
 var g:=fixture([12,13,11,1],20,19)
 g.step();ck(g.paired_ticks==0 and g.outcome=="","spare ally on vacated plate not owner")
 var h:=fixture([11,13,29,1],299,19)
 h.units[0].hp=1;h.units[3].gauge=1000
 h.step()
 ck(h.units[0].hp==0 and h.outcome=="lost" and h.reason=="holder_ko" and h.paired_ticks==0 and h.restoration_finished(),"real stock enemy attack KO wins tie vs lamps and timeout")
 var i:=fixture([11,13,29,1],0,0)
 i.units[3].hp=0;i._foe_alive=0
 i._grid[1]=-1
 for _k in range(19):i.step()
 ck(i.tick==19 and i.paired_ticks==19 and i.outcome=="","after wipe no premature end")
 i.step();ck(i.paired_ticks==20 and i.outcome=="won" and i.reason=="paired_complete","postwipe still needs all 20 actual ticks")
 print("ADVISOR synthetic entry and boundary checks ",checks," failed ",failures)
 quit(1 if failures else 0)
