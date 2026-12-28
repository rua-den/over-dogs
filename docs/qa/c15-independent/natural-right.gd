extends SceneTree
## Independent event-by-event replay for actual frozen RIGHT pilot, no controlled
## unit/cell/gauge mutation. Three original native M86 profile files only.
const DAY:="2026-12-27"
const ROW:={"id":87,"chapter":15,"name":"Kho dưới mái","goal":"supply_guard","tune_pm":400,"tip":"Giữ ít nhất hai thùng. Cún kề chuột sẽ ngắt lượt lấy.","blocked_cells":[20,24,27],"supply":{"cells":[20,24,27],"keep_min":2,"raider_starts":[14]},"foes":[{"foe":"chuot-lau","cell":14},{"foe":"bo","cell":10},{"foe":"coc","cell":7},{"foe":"doi-kho","cell":2}]}
const HASHES:=["95a7886c4e28f3aca325575b1271bf5a92506a4848f0bf099073cefd3b67b916","127b638324ee0ddf014bb50487489606f51f6cad6f7a46740d6707bb7a33b5f1","eb3f162c666ada94865bd653014d538cd30be429cd5d077208668ecae7a738c0"]
const CASES:=[
	[0,5,[22,16,18,25,29],"default-p0",{}],
	[1,5,[22,16,18,25,29],"default-p1",{}],
	[2,5,[22,16,18,25,29],"default-p2",{}],
	[0,4,[22,16,18,25],"4dog-p0",{}],
	[1,3,[22,16,18],"3dog-p1",{}],
	[2,3,[22,16,18],"3dog-p2",{}],
	[1,5,[15,17,16,25,21],"full-loss",{"outcome":"lost","reason":"supplies_lost","ticks":72,"intact":1,"stolen":[24,27],"warn":2,"cancel":0}],
	[1,5,[29,17,16,25,21],"full-win-one-move",{"outcome":"won","reason":"supplies_secured","ticks":64,"intact":3,"stolen":[],"warn":1,"cancel":1}],
	[2,4,[25,17,16,22],"subset-loss",{"outcome":"lost","reason":"supplies_lost","ticks":72,"intact":1,"stolen":[24,27]}],
	[2,4,[25,17,16,29],"subset-win-one-move",{"outcome":"won","reason":"supplies_secured","ticks":96,"intact":3,"stolen":[],"warn":2,"cancel":2}],
]
var checks:int=0
var failures:int=0
var p:Dictionary={}
var hp:Dictionary={}
var gauge:Dictionary={}
var speeds:Dictionary={}
var foe:Dictionary={}
var crates:Dictionary={}
var pending:Dictionary={}
var thieves:Array[int]=[]
var actions:Dictionary={}
var receipts:Array=[]
var raw_event_evidence:Dictionary={}
var warn_count:int=0
var steal_count:int=0
var cancel_count:int=0
var actual_terminal:String=""
func _initialize()->void: run.call_deferred()
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("NATURAL_FAIL ",msg)
	return ok
func distance(a:int,b:int)->int:
	return absi(a%5-b%5)+absi(floori(a/5.0)-floori(b/5.0))
func can_warn(id:int,cell:int)->bool:
	if not p.has(id) or int(hp[id])<=0 or not crates.get(cell,false) or distance(p[id],cell)!=1:return false
	for u:int in p:
		if not foe[u] and hp[u]>0 and distance(p[id],p[u])==1:return false
	return true
func terminal()->String:
	var allies:int=0;var enemies:int=0;var n:int=0
	for u:int in hp:
		if hp[u]>0:
			if foe[u]:enemies+=1
			else:allies+=1
	for cell:int in crates:
		if crates[cell]:n+=1
	if allies==0:return "allies_ko"
	if n<2:return "supplies_lost"
	if enemies==0:return "supplies_secured"
	return ""
func reset(b:DogBattle)->void:
	p.clear();hp.clear();gauge.clear();speeds.clear();foe.clear();pending.clear();crates.clear();actions.clear();thieves.clear()
	warn_count=0;steal_count=0;cancel_count=0;actual_terminal=""
	for cell:int in ROW.supply.cells:crates[cell]=true
	for u:DogUnit in b.units:
		p[u.id]=u.cell;hp[u.id]=u.hp;gauge[u.id]=u.gauge;speeds[u.id]=u.speed;foe[u.id]=u.is_foe;actions[u.id]=0
		if u.is_foe and u.cell in ROW.supply.raider_starts:thieves.append(u.id)
	ck(thieves==b.supply_raider_ids and thieves.size()==1,"independent initial placement maps exact stable raider")
func replay_tick(b:DogBattle,quiet:DogBattle,start:int)->void:
	for u:int in hp:
		if hp[u]>0:gauge[u]+=speeds[u]
	var prev:int=-1
	for idx:int in range(start,b.events.size()):
		var e:Dictionary=b.events[idx];var a:int=e.actor
		if not ck(e.tick==b.tick and p.has(a) and hp[a]>0 and gauge[a]>=1000 and a>prev and actual_terminal=="","actual eligible, once-only stable ATB actor order"):
			return
		prev=a;gauge[a]-=1000;actions[a]+=1
		var native_action_count:int=0
		var supply_action_count:int=0
		for fx:Dictionary in e.effects:
			var id:int=fx.unit;var kind:String=fx.kind
			if not ck(p.has(id),"actor effect references stable original unit"):return
			if kind in ["move","push"]:
				native_action_count+=1
				ck(p[id]==fx.from and fx.to>=0 and fx.to<30 and not crates.has(fx.to),"real movement continuous; blocked crates never occupied")
				p[id]=fx.to
			elif kind in ["damage","heal"]:
				native_action_count+=1
				ck(hp[id]==fx.from and fx.to>=0,"independent raw HP effect continuity")
				hp[id]=fx.to
			elif kind=="faint":
				ck(hp[id]==0,"faint only actual zero-HP")
			elif kind=="gauge":
				ck(gauge[id]==fx.from,"independent ATB effect continuity")
				gauge[id]=fx.to
			elif kind in ["supply_warn","supply_steal","supply_cancel"]:
				var cell:int=fx.from
				ck(id in thieves and crates.has(cell) and fx.to==-1 and fx.amount==0,"exact designated actor/target schema")
				if kind=="supply_warn":
					ck(id==a and not pending.has(id) and can_warn(id,cell),"warn uses actual earned eligible adjacent uncontested turn")
					pending[id]=cell;warn_count+=1;supply_action_count+=1
				elif kind=="supply_steal":
					ck(id==a and pending.get(id,-1)==cell and can_warn(id,cell),"take requires same live pending target and second earned uncontested turn")
					crates[cell]=false;pending.erase(id);steal_count+=1;supply_action_count+=1
				else:
					ck(pending.get(id,-1)==cell and not can_warn(id,cell),"cancel only truly invalid after actual movement/HP/store effect")
					pending.erase(id);cancel_count+=1
		ck(supply_action_count<=1 and (supply_action_count==0 or native_action_count==0),"one supply action cannot combine any movement/hit")
		for id:int in pending:ck(can_warn(id,pending[id]),"no stale pending survives complete actor boundary")
		actual_terminal=terminal()
		if actual_terminal!="":ck(idx==b.events.size()-1,"decision terminates same tick before any later actor")
	for u:DogUnit in b.units:
		ck(hp[u.id]==u.hp and p[u.id]==u.cell and gauge[u.id]==u.gauge and actions[u.id]==u.acts,"independent HP/cell/gauge/own turns match actual after tick")
		var q:DogUnit=quiet.units[u.id]
		ck([u.hp,u.cell,u.gauge,u.acts,u.shield,u.charge,u.skill_used,u.focus,u.mark_turns,u.facing]==[q.hp,q.cell,q.gauge,q.acts,q.shield,q.charge,q.skill_used,q.focus,q.mark_turns,q.facing],"quiet recorded twin actual per-tick units exact")
	ck(crates==b.supply_intact and pending==b.supply_pending and quiet.supply_intact==crates and quiet.supply_pending==pending,"independent terminal state vs both actual sims")
	ck(b.tick==quiet.tick and b.result()==quiet.result() and quiet.events.is_empty(),"record-off same-input full actual result each tick")
func one(entry:Array,base:String,enc:Dictionary,coeff:int)->void:
	var ix:int=entry[0];var n:int=entry[1];var raw:Array=entry[2];var name:String=entry[3];var expected:Dictionary=entry[4]
	var src:=base.path_join(str(ix)).path_join("save.json")
	if not ck(FileAccess.get_sha256(src)==HASHES[ix],"exact archived native M86 profile hash "+name):return
	var dir:="user://natural-"+name
	DirAccess.make_dir_recursive_absolute(dir)
	if DirAccess.copy_absolute(src,dir.path_join(SaveStore.MAIN))!=OK:return
	var state:=SaveStore.new(dir).load_state()
	var owner:=Player.new(state.player,func()->String:return DAY)
	var ids:Array=owner.state.team.slice(0,n)
	ck(owner.state.claimed==86 and owner.owns_dom() and not ids.has("dom"),"old progression, actual owned ordered subset")
	var squad:=owner.restoration_squad(86,ids)
	var f:Array[int]=[];f.assign(raw)
	var b:=DogBattle.create(enc.duplicate(true),f,squad,coeff)
	var q:=DogBattle.create(enc.duplicate(true),f,squad,coeff)
	if not ck(b!=null and q!=null and squad.size()==n,"real legal detached fixture "+name):return
	q.record_events=false
	reset(b)
	while b.outcome=="" and b.tick<300:
		var start:int=b.events.size()
		b.step();q.step();replay_tick(b,q,start)
	var want:=terminal()
	if want=="":want="timeout"
	var outcome:="won" if want=="supplies_secured" else "lost"
	var stolen:Array[int]=[]
	for cell:int in crates:
		if not crates[cell]:stolen.append(cell)
	stolen.sort()
	ck(b.reason==want and b.outcome==outcome and b.tick<=300,"independent winner from actual replay "+name)
	ck(b.result().supply=={"intact":3-stolen.size(),"required":2,"stolen_cells":stolen},"independent supply result exact "+name)
	var before:=var_to_bytes(owner.state)
	ck(not owner.claim_stage(87,b).ok and var_to_bytes(owner.state)==before and not b.restoration_finished(),"private stage cannot pay anything")
	var summary:Dictionary={"name":name,"profile":ix,"ids":ids,"formation":f,"outcome":b.outcome,"reason":b.reason,"ticks":b.tick,"intact":3-stolen.size(),"stolen":stolen,"warn":warn_count,"steal":steal_count,"cancel":cancel_count,"events":b.events.size(),"event_sha256":JSON.stringify(b.events).sha256_text(),"squad_sha256":JSON.stringify(squad).sha256_text()}
	for k:String in expected:ck(summary[k]==expected[k],"specific known natural witness "+name+" "+k+" expected="+str(expected[k])+" actual="+str(summary[k]))
	ck(FileAccess.get_sha256(src)==HASHES[ix],"old source save unmodified")
	receipts.append(summary)
	raw_event_evidence[name]=b.events
	print("NATURAL_CASE ",JSON.stringify(summary))
func run()->void:
	var args:=OS.get_cmdline_user_args();var home:=OS.get_environment("XDG_DATA_HOME").simplify_path()
	if args.size()!=3 or not home.get_file().begins_with("c15-natural-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):quit(2);return
	var archived:Variant=JSON.parse_string(FileAccess.get_file_as_string(args[2]))
	if not ck(FileAccess.get_sha256(args[2])=="38abcc2d29ed16295f37a7b1c3f204675ffe2d7bd6649a920d469507ca1e8b3c" and JSON.stringify(archived)==JSON.stringify(JSON.parse_string(JSON.stringify(ROW))),"exact OC-pinned raw file and normalized JSON fixture including teaching tip"):quit(2);return
	var catalog:Variant=GameData.data().foes.foes
	ck(GameData.stage_count()==86 and GameData.stage(87).is_empty(),"private row not production")
	ck(LateTerrain.check_supply(ROW,catalog)=="","exact selected RIGHT detached authored static contract")
	var enc:=Progression.encounter_from_row(ROW)
	ck(LateTerrain.check_supply(enc,catalog,true)=="","exact compiled RIGHT normalized validation")
	var coeff:int=Progression.foe_pm_with_tune(87,400)
	ck(coeff==5855,"exact approved private M87 native multiplier")
	for entry:Array in CASES:one(entry,args[0],enc,coeff)
	ck(receipts.size()==CASES.size(),"complete natural fixture cases")
	if receipts.size()==CASES.size():
		for j:int in [6,8]:ck(receipts[j].squad_sha256==receipts[j+1].squad_sha256 and receipts[j].ids==receipts[j+1].ids,"same party/power loss→one relocation win")
		for i:int in 3:ck(receipts[i].outcome=="won","actual default old team clears right private M87")
	var f:=FileAccess.open(args[1],FileAccess.WRITE)
	if f==null:quit(2);return
	f.store_string(JSON.stringify({"row":ROW,"coeff":coeff,"checks":checks,"failures":failures,"receipts":receipts,"raw_events":raw_event_evidence})+"\n");f.close()
	print("%s C15_NATURAL_RIGHT_QA cases=%d checks=%d failures=%d no authored stage"%["PASS" if failures==0 else "FAIL",receipts.size(),checks,failures])
	quit(0 if failures==0 else 1)
