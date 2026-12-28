extends SceneTree
## Independent synthetic boundary probes for the real private M87 pilot. They
## explicitly isolate actor turns with gauge/position fixtures. These are not
## naturally played matches, do not change authored files, and owe no rewards.
const DAY:="2026-12-27"
const CELLS:=[20,24,27]
const PROBE_FORM:=[25,29]
var checks:int=0
var failures:int=0
var player:Player
var squad:Array[Dictionary]=[]
var coeff:int=0
func _initialize()->void: run.call_deferred()
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("EDGE_FAIL ",label)
	return ok
func authored(starts:Array=[7],foes:Array=[{"foe":"chuot-lau","cell":7},{"foe":"bo","cell":10},{"foe":"coc","cell":14},{"foe":"doi-kho","cell":2}])->Dictionary:
	return {"id":87,"chapter":15,"name":"Private M87","goal":"supply_guard","tune_pm":400,"blocked_cells":CELLS.duplicate(),"supply":{"cells":CELLS.duplicate(),"keep_min":2,"raider_starts":starts.duplicate()},"foes":foes.duplicate(true)}
func only_rat(start:int=7)->Dictionary:
	return authored([start],[{"foe":"chuot-lau","cell":start}])
func pairs()->Dictionary:
	return authored([7,8],[{"foe":"chuot-lau","cell":7},{"foe":"chuot","cell":8}])
func form(raw:Array)->Array[int]:
	var f:Array[int]=[];f.assign(raw);return f
func party(n:int)->Array[Dictionary]:
	var s:Array[Dictionary]=[];s.assign(squad.slice(0,n));return s
func make(row:Dictionary,raw:Array,record:bool=true)->DogBattle:
	var enc:=Progression.encounter_from_row(row)
	var b:=DogBattle.create(enc,form(raw),party(raw.size()),coeff)
	if not ck(b!=null,"valid private fixture "+str(raw)):return null
	b.record_events=record
	return b
func raider(b:DogBattle,index:int=0)->DogUnit:
	return b.units[int(b.supply_raider_ids[index])]
func place(b:DogBattle,u:DogUnit,dest:int)->bool:
	if not ck(dest>=0 and dest<30 and b._grid[dest]==-1,"synthetic placement must be unoccupied "+str(dest)):return false
	b._move(u,dest,"move")
	return ck(b._grid[dest]==u.id and u.cell==dest,"controlled fixture grid consistent")
func actor_turn(b:DogBattle,ids:Array)->Array:
	# Intentionally controlled actor-ready boundary. No direct supply helper calls.
	var old_tick:int=b.tick
	var counts:Dictionary={}
	var start:int=b.events.size()
	for u:DogUnit in b.units:
		counts[u.id]=u.acts
		u.gauge=1000-u.speed if u.id in ids else -100000
	b.step()
	ck(b.tick==old_tick+1,"exact one simulation tick")
	var executed:int=0
	for u:DogUnit in b.units:
		if not ck(u.acts-counts[u.id] in [0,1],"one action maximum per actor"):continue
		if u.acts>counts[u.id]:
			executed+=1
			ck(u.id in ids,"only explicitly readied actor acted")
	if b.record_events:
		ck(b.events.size()-start==executed,"one actual actor event per earned action")
	return b.events.slice(start)
func effects(events:Array,kind:String)->Array:
	var found:Array=[]
	for e:Dictionary in events:
		for fx:Dictionary in e.effects:
			if fx.kind==kind:found.append({"actor":e.actor,"effect":fx})
	return found
func marker(events:Array,kind:String,actor:int,unit:int,cell:int)->bool:
	var a:=effects(events,kind)
	if a.size()!=1:return false
	var e:Dictionary=a[0]
	return e.actor==actor and e.effect.unit==unit and e.effect.from==cell and e.effect.to==-1 and e.effect.amount==0
func intact(b:DogBattle,n:int,stolen:Array)->bool:
	var s:Dictionary=b.result().get("supply",{})
	return s.get("intact",-1)==n and s.get("required",-1)==2 and s.get("stolen_cells",[])==stolen
func prepare(b:DogBattle,u:DogUnit,cell:int)->bool:
	return b!=null and place(b,u,cell)
func no_duplicate_claim(b:DogBattle)->void:
	var original:=var_to_bytes(player.state)
	ck(not player.claim_stage(87,b).ok and original==var_to_bytes(player.state),"private M87 is not authored and cannot pay or mutate profile")
func malformed()->void:
	var row:=authored()
	var enc:=Progression.encounter_from_row(row)
	ck(enc.get("supply",{})==row.supply,"detached compile copies exact rule")
	enc.supply.cells[0]=21
	ck(row.supply.cells==CELLS,"compiled nested supply is a deep copy")
	enc=Progression.encounter_from_row(row)
	ck(DogBattle.check(enc,form([22,16,18,25,29]),party(5),coeff)=="","canonical private M87 valid")
	var cases:Array=[]
	var e:Dictionary=enc.duplicate(true);e.supply.cells=[20,20,27];cases.append(["duplicate",e])
	e=enc.duplicate(true);e.supply.cells=[20,24,30];cases.append(["offboard",e])
	e=enc.duplicate(true);e.supply.cells=[20,24,27.5];cases.append(["fractional",e])
	e=enc.duplicate(true);e.supply.cells=[true,24,27];cases.append(["bool",e])
	e=enc.duplicate(true);e.supply.keep_min=1;cases.append(["wrong keep",e])
	e=enc.duplicate(true);e.supply.raider_starts=[7,7];cases.append(["duplicate raider",e])
	e=enc.duplicate(true);e.supply.raider_starts=[10];cases.append(["nonrat",e])
	e=enc.duplicate(true);e.supply.raider_starts=[11];cases.append(["empty raider placement",e])
	e=enc.duplicate(true);e.supply.raider_starts=[32];cases.append(["offboard raider",e])
	e=enc.duplicate(true);e.erase("supply");cases.append(["missing supply",e])
	e=enc.duplicate(true);e.goal="eliminate";cases.append(["wrong goal",e])
	e=enc.duplicate(true);e.blocked_cells=[20,24];cases.append(["store not blocked",e])
	e=enc.duplicate(true);e.blocked_cells.append(26);cases.append(["other allied wall",e])
	e=enc.duplicate(true);e.supply.cells=[22,24,27];e.blocked_cells=[22,24,27];cases.append(["default deployment overlap",e])
	e=Progression.encounter_from_row(only_rat(0));e.blocked_cells.append_array([5,6,7,8,9]);cases.append(["static stranded raider",e])
	e=enc.duplicate(true);e.foes[0].range=2;cases.append(["non-melee raider",e])
	for pair:Array in cases:
		ck(DogBattle.check(pair[1],form([22,16,18,25,29]),party(5),coeff)!="","reject "+str(pair[0]))
	ck(DogBattle.check(enc,form([20,16,18,25,29]),party(5),coeff)!="","deny actual formation on crate")
	ck(GameData.stage_count()==86 and GameData.stage(87).is_empty(),"private fixture didn't register a live stage")
func sequential(record:bool)->Dictionary:
	var b:=make(authored(),PROBE_FORM,record)
	if b==null:return {}
	var r:=raider(b)
	if not place(b,r,15):return {}
	var first:=actor_turn(b,[r.id])
	ck(r.acts==1 and r.gauge==0 and r.cell==15 and intact(b,3,[]) and b.supply_pending.get(r.id,-1)==20,"first owned turn warns only, no theft or advance")
	if record:
		ck(marker(first,"supply_warn",r.id,r.id,20) and effects(first,"supply_steal").is_empty(),"one native warn event, no steal")
	var second:=actor_turn(b,[r.id])
	ck(r.acts==2 and r.gauge==0 and intact(b,2,[20]) and b._grid[20]==-2 and not b.supply_pending.has(r.id),"second earned turn steals only, crate still collision")
	if record:ck(marker(second,"supply_steal",r.id,r.id,20),"one actual steal event")
	ck(b.outcome=="","one stolen legal, no early loss")
	if not place(b,r,23):return {}
	var third:=actor_turn(b,[r.id])
	ck(r.acts==3 and r.gauge==0 and intact(b,2,[20]) and b.supply_pending.get(r.id,-1)==24,"same thief freshly warns a second crate only")
	if record:ck(marker(third,"supply_warn",r.id,r.id,24),"one second-store warning")
	var late:DogUnit=b.units[b.units.size()-1]
	var old_acts:int=late.acts
	var fourth:=actor_turn(b,[r.id,late.id])
	ck(r.acts==4 and r.gauge==0 and intact(b,1,[20,24]) and b._grid[24]==-2 and b.outcome=="lost" and b.reason=="supplies_lost","second natural actor theft terminal immediately")
	ck(late.acts==old_acts,"later same-tick ordinary foe not allowed to act after loss")
	if record:ck(marker(fourth,"supply_steal",r.id,r.id,24) and fourth.size()==1,"loss actor receipt has only decisive turn")
	else:ck(b.events.is_empty(),"record-off stores no events")
	no_duplicate_claim(b)
	return {"result":b.result(),"pending":b.supply_pending.duplicate(),"intact":b.supply_intact.duplicate(),"thief_acts":r.acts,"thief_cell":r.cell,"thief_gauge":r.gauge}
func adjacent_edges()->void:
	var b:=make(only_rat(),[25,29])
	if b==null:return
	var r:=raider(b)
	if not place(b,r,19):return
	var w:=actor_turn(b,[r.id])
	ck(marker(w,"supply_warn",r.id,r.id,24) and b.supply_pending[r.id]==24,"row-wrap 19→20 is not adjacent; actual crate24 selected")
	b=make(only_rat(),[21,29])
	if b==null:return
	r=raider(b)
	if not place(b,r,15):return
	w=actor_turn(b,[r.id])
	ck(marker(w,"supply_warn",r.id,r.id,20),"diagonal dog21 does not interrupt thief15")
func interrupt_actual_advance()->void:
	var b:=make(only_rat(),[17,29])
	if b==null:return
	var r:=raider(b);var a:DogUnit=b.units[0]
	if not place(b,r,15):return
	a.kind=DogBattle.Kind.NONE;a.range=1
	var w:=actor_turn(b,[r.id])
	ck(marker(w,"supply_warn",r.id,r.id,20),"pre-intercept valid warning")
	var i:=actor_turn(b,[a.id])
	ck(a.cell==16 and marker(i,"supply_cancel",a.id,r.id,20) and not b.supply_pending.has(r.id) and intact(b,3,[]),"actual ally advance to cardinal neighbor cancels in ally event")
	var hp_before:int=a.hp+a.shield
	var next:=actor_turn(b,[r.id])
	ck(a.hp+a.shield<hp_before and effects(next,"supply_steal").is_empty() and effects(next,"supply_warn").is_empty() and intact(b,3,[]) and r.gauge==0,"interrupted raider executes one stock adjacent attack instead")
	# Controlled departure isolates the next post-action state. Warning was
	# already canceled by the actual earlier ally movement, not by this fixture.
	if not place(b,a,17):return
	var fresh:=actor_turn(b,[r.id])
	ck(marker(fresh,"supply_warn",r.id,r.id,20) and intact(b,3,[]),"after intercept leaves, must freshly warn, cannot resume stolen turn")
	var steal:=actor_turn(b,[r.id])
	ck(marker(steal,"supply_steal",r.id,r.id,20) and intact(b,2,[20]),"fresh next turn may steal again")
func simultaneous_same_target()->void:
	var b:=make(pairs(),[25,29])
	if b==null:return
	var a:=raider(b,0);var r:=raider(b,1)
	if not place(b,a,15) or not place(b,r,21):return
	var w1:=actor_turn(b,[a.id]);var w2:=actor_turn(b,[r.id])
	ck(marker(w1,"supply_warn",a.id,a.id,20) and marker(w2,"supply_warn",r.id,r.id,20),"two distinct actual actors warn same still-intact crate")
	var out:=actor_turn(b,[a.id,r.id])
	ck(marker(out,"supply_steal",a.id,a.id,20) and marker(out,"supply_cancel",a.id,r.id,20),"first thief steals, second warning canceled in first actor event")
	ck(out.size()==2 and r.acts==2 and a.acts==2 and intact(b,2,[20]) and not b.supply_pending.has(r.id),"same-tick second thief acts but cannot duplicate theft")
func kill_warning(last_tick:bool)->void:
	var b:=make(only_rat(),[17,29])
	if b==null:return
	var a:DogUnit=b.units[0];var r:=raider(b)
	if not place(b,r,15):return
	a.kind=DogBattle.Kind.NONE;a.range=2
	var w:=actor_turn(b,[r.id])
	ck(marker(w,"supply_warn",r.id,r.id,20),"warning precedes controlled KO")
	r.hp=1;r.shield=0
	if last_tick:b.tick=299
	var won:=actor_turn(b,[a.id,r.id])
	ck(r.hp==0 and b.outcome=="won" and b.reason=="supplies_secured" and intact(b,3,[]) and not b.supply_pending.has(r.id),"actual ally KO wins, no stale warning or later ready theft")
	ck(marker(won,"supply_cancel",a.id,r.id,20) and effects(won,"supply_steal").is_empty() and won.size()==1,"KO cancels pending state within decisive action before future actors")
	if last_tick:ck(b.tick==300,"last valid tick300 action qualifies before timeout")
	no_duplicate_claim(b)
func timeout_and_wipe()->void:
	var b:=make(only_rat(),[25,29])
	if b==null:return
	b.tick=299
	actor_turn(b,[])
	ck(b.tick==300 and b.outcome=="lost" and b.reason=="timeout" and intact(b,3,[]),"intact stores alone do not win unresolved timeout")
	b=make(only_rat(),[25])
	if b==null:return
	var a:DogUnit=b.units[0];var r:=raider(b)
	if not place(b,r,26):return
	a.hp=1;a.shield=0
	actor_turn(b,[r.id])
	ck(a.hp==0 and b.outcome=="lost" and b.reason=="allies_ko" and intact(b,3,[]),"actual final ally KO loses even all stores intact")
func actual_herd_displacement()->void:
	var b:=make(only_rat(),[29,17])
	if b==null:return
	var r:=raider(b);var a:DogUnit=b.units[1]
	if not place(b,r,15):return
	ck(a.roster_id=="muc" and a.kind==DogBattle.Kind.HERD,"actual Mực stock HERD skill fixture")
	# Deliberate controlled range and HP to isolate real displacement (not balance).
	a.range=2;a.charge=maxi(a.first,a.every)
	r.hp=100000;r.max_hp=100000;r.shield=0
	var w:=actor_turn(b,[r.id])
	ck(marker(w,"supply_warn",r.id,r.id,20),"pre-displacement genuine warning")
	var hit:=actor_turn(b,[a.id])
	var pushes:=effects(hit,"push")
	ck(pushes.size()==1 and pushes[0].actor==a.id and pushes[0].effect.unit==r.id and pushes[0].effect.from==15 and pushes[0].effect.to==16 and r.cell==16,"actual Mực HERD moved warned raider away from crate")
	ck(marker(hit,"supply_cancel",a.id,r.id,20) and not b.supply_pending.has(r.id) and intact(b,3,[]),"post-real skill displacement cancels pending exactly once")
	if not place(b,r,15):return
	var again:=actor_turn(b,[r.id])
	ck(marker(again,"supply_warn",r.id,r.id,20) and intact(b,3,[]),"return to old tile after displacement needs full new warn turn")
func path_tie_and_dynamic_fallback()->void:
	var b:=make(only_rat(),[15,19])
	if b==null:return
	var r:=raider(b)
	if not place(b,r,26):return
	ck(marker(actor_turn(b,[r.id]),"supply_warn",r.id,r.id,27),"warn isolated lower crate")
	ck(marker(actor_turn(b,[r.id]),"supply_steal",r.id,r.id,27) and intact(b,2,[27]),"actual first lower crate theft")
	if not place(b,r,17):return
	var tie:=actor_turn(b,[r.id])
	ck(r.cell==22 and effects(tie,"move").size()==1 and effects(tie,"supply_warn").is_empty(),"equal-distance stores choose lower store, stock forward first step")
	var approach:=actor_turn(b,[r.id])
	ck(r.cell==21 and effects(approach,"move").size()==1 and effects(approach,"supply_warn").is_empty(),"one legal left approach toward lower-numbered store")
	ck(marker(actor_turn(b,[r.id]),"supply_warn",r.id,r.id,20),"equal shortest route selects crate20 not24")
	var trapped:=authored([7],[{"foe":"chuot-lau","cell":7},{"foe":"bo","cell":2},{"foe":"bo","cell":6},{"foe":"bo","cell":8},{"foe":"bo","cell":12}])
	b=make(trapped,[25,29])
	if b==null:return
	r=raider(b)
	var stalled:=actor_turn(b,[r.id])
	ck(stalled.size()==1 and r.cell==7 and r.acts==1 and r.gauge==0 and intact(b,3,[]) and b.supply_pending.is_empty() and stalled[0].kind=="wait","no reachable target falls back to one ordinary wait, no path teleport/free turn")
	var blocker:DogUnit
	for u:DogUnit in b.units:
		if u.cell==12:blocker=u
	if blocker==null or not place(b,blocker,0):return
	var release:=actor_turn(b,[r.id])
	ck(r.cell==12 and r.acts==2 and effects(release,"move").size()==1,"dynamic route reopens on next real actor action")
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var home:=OS.get_environment("XDG_DATA_HOME").simplify_path()
	if args.size()!=1 or not FileAccess.file_exists(args[0]) or not home.get_file().begins_with("c15-edge-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):
		printerr("EDGE_FAIL isolated test-only fixture required");quit(2);return
	var dir:="user://c15-edge-fixture"
	DirAccess.make_dir_recursive_absolute(dir)
	if DirAccess.copy_absolute(args[0],dir.path_join(SaveStore.MAIN))!=OK:quit(2);return
	var state:=SaveStore.new(dir).load_state()
	player=Player.new(state.player,func()->String:return DAY)
	ck(player.state.claimed==86 and player.state.team.size()==5 and player.owns_dom() and not player.state.team.has("dom"),"real preexisting M86 owned roster, no boosted build")
	squad=player.restoration_squad(86,player.state.team)
	ck(squad.size()==5,"canonical exact M86 owned builds")
	coeff=floori((Progression.foe_pm(87)*400+500)/1000.0)
	ck(coeff>0,"explicit private stage tune avoids missing M87 falling back to1000")
	malformed()
	var recorded:=sequential(true);var quiet:=sequential(false)
	ck(not recorded.is_empty() and recorded==quiet,"record-on/off matched controlled final state, no event-driven rules")
	adjacent_edges()
	interrupt_actual_advance()
	actual_herd_displacement()
	path_tie_and_dynamic_fallback()
	simultaneous_same_target()
	kill_warning(false)
	kill_warning(true)
	timeout_and_wipe()
	print("%s C15_PRIVATE_EDGE_QA checks=%d failures=%d no authored stage no claim; controlled actor-state probes only"%["PASS" if failures==0 else "FAIL",checks,failures])
	quit(0 if failures==0 else 1)
