extends SceneTree
## Independent C16 detached-pilot gate oracle: replay real actor effects on external
## occupancy and BFS, compare gate and native state after each actual tick and record-
## off twin. Explicit synthetic adjustments only for narrow safety edge witnesses.
const DAY:="2026-12-27"
const GATES:Array[int]=[11,13]
const PLATES:Array[int]=[15,19]
const PM:=6631
const DEFAULT:Array[int]=[22,16,18,25,29]
const FORMS:=[[22,16,18,25,29],[15,16,18,25,29],[19,16,18,25,29],[15,19,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[29,17,16,25,21],[15,17,16,25,21],[15,17,19,25,29]]
const UNIT_FIELDS=["id","roster_id","name","art","role","tag","pattern","is_foe","max_hp","hp","shield","power_m","speed","range","armor_pm","cell","gauge","acts","facing","windup","net_column","net_caster","cable_caster","cable_armed","gust_caster","gust_index","gust_next","mirror_side","mirror_pending","magnet_caster","magnet_armed","split_caster","split_armed","split_used","split_phase","stake","cuts","mark_turns","mark_pm","focus","skill","skill_pm","first_skill_pm","set4","charge","skill_used","kind","every","first","hit_pm","cut","shield_pm","self_pm","heal_pm","need_pm","splash_pm","fetch_pm","reach","gauge_gain","turns","targets","kill_gauge","kill_any","draws","below_pm","new_mark_pm","duration_ticks","brace_until","shell","summoner","shell_plates","prey_bite","prey_bark","set_canh","set_san","canh_used","canh_shield","san_mask","stat_damage","stat_taken","stat_healed","stat_shielded","stat_gauge_given","stat_gauge_cut","stat_set"]
const GATE_KINDS:=["gate_select","gate_cancel_defer","gate_open","gate_close","gate_defer"]
var checks:=0
var failures:=0
var event_count:=0
var gate_counts:Dictionary={}
var traces:Array=[]
func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
	return ok
func authored(initial:String="left")->Dictionary:
	return {"id":91,"name":"Chốt cửa đầu ngõ","chapter":16,"goal":"eliminate","tune_pm":404,"blocked_cells":[],"foes":[{"foe":"chuot-lau","cell":6},{"foe":"bo","cell":8},{"foe":"coc","cell":12},{"foe":"doi-kho","cell":2}],"gate_routes":{"gates":[11,13],"plates":[15,19],"initial":initial}}
func make(p:Player,form:Array[int],initial:String="left")->DogBattle:
	var stage:=Progression.encounter_from_row(authored(initial))
	var sq:=p.squad_for_stage(90)
	return DogBattle.create(stage,form,sq,PM)
func initial_expected(form:Array[int],initial:String)->Dictionary:
	var desired:=0 if initial=="left" else 1
	if (15 in form)!=(19 in form):desired=0 if 15 in form else 1
	return {"desired":desired,"open":[desired==0,desired==1],"pending":-1,"initial":desired}
func pos_snapshot(b:DogBattle)->Array:
	var out:Array=[]
	for u:DogUnit in b.units:out.append({"cell":u.cell,"hp":u.hp,"foe":u.is_foe})
	return out
func old_snapshot(b:DogBattle)->Array:
	var out:Array=[]
	for u:DogUnit in b.units:
		var row:Array=[]
		for field:String in UNIT_FIELDS:row.append(u.get(field))
		out.append(row)
	return [b.tick,b.outcome,b.reason,b.result(),b._grid,b.gate_state(),out,b._ally_alive,b._foe_alive]
func neigh(c:int)->Array[int]:
	var out:Array[int]=[]
	for p:int in [c-5,c+5,c-1 if c%5 else -1,c+1 if c%5<4 else -1]:
		if p>=0 and p<30:out.append(p)
	return out
func occupant(live:Array,cell:int)->int:
	for i:int in live.size():
		if int(live[i].hp)>0 and int(live[i].cell)==cell:return i
	return -1
func reaches(live:Array,opened:Array,who:int,extra:int)->bool:
	if live[who].hp<=0:return false
	var start:int=live[who].cell
	var seen:Dictionary={start:true}
	var q:Array[int]=[start]
	while not q.is_empty():
		var c:int=q.pop_front()
		for d:int in neigh(c):
			var other:=occupant(live,d)
			if other>=0:
				if live[other].foe!=live[who].foe:return true
				continue
			if d==extra or (d==11 and not opened[0]) or (d==13 and not opened[1]) or seen.has(d):continue
			seen[d]=true;q.append(d)
	return false
func effect(actor:int,kind:String,amount:int,from:int,to:int)->Dictionary:
	return {"unit":actor,"kind":kind,"amount":amount,"from":from,"to":to}
func replay_event(ev:Dictionary,live:Array,g:Dictionary,tag:String)->void:
	var actor:int=ev.actor
	var before:int=live[actor].cell
	var last_kind:=""
	var last_to:=-1
	var got:Array=[]
	for fx:Dictionary in ev.effects:
		var kind:String=fx.kind
		var i:int=fx.unit
		if kind in GATE_KINDS:
			got.append(fx);gate_counts[kind]=int(gate_counts.get(kind,0))+1;continue
		ck(got.is_empty(),"gate effects strictly last within same completed actor "+tag)
		if kind in ["damage","heal"]:
			ck(int(live[i].hp)==int(fx.from),"effect previous HP "+tag)
			live[i].hp=int(fx.to)
		elif kind=="faint":
			ck(int(live[i].hp)==0,"actual faint only at hp zero "+tag)
		elif kind in ["move","push"]:
			var new:int=fx.to
			ck(int(live[i].cell)==int(fx.from) and occupant(live,new)<0 and not (new==11 and not g.open[0]) and not (new==13 and not g.open[1]),"ordinary native movement never through closed gate/occupied cell "+tag)
			live[i].cell=new
			if i==actor:last_kind=kind;last_to=new
		elif kind=="spawn":
			ck(false,"no authored spawn in private pilot "+tag)
	var expected:Array=[]
	var side:int=PLATES.find(int(live[actor].cell))
	if not live[actor].foe and int(live[actor].hp)>0 and last_kind=="move" and last_to==int(live[actor].cell) and before!=last_to and side>=0 and side!=int(g.desired):
		expected.append(effect(actor,"gate_select",side,GATES[g.desired],GATES[side]))
		g.desired=side
		if int(g.pending)==GATES[side]:
			expected.append(effect(actor,"gate_cancel_defer",0,GATES[side],-1));g.pending=-1
	if not g.open[g.desired]:
		expected.append(effect(actor,"gate_open",0,GATES[g.desired],-1));g.open[g.desired]=true
	var opposite:int=1-int(g.desired)
	if g.open[opposite]:
		var closing:int=GATES[opposite]
		var protected:int=occupant(live,closing)
		var why:=0
		if protected<0:
			for i:int in live.size():
				if reaches(live,g.open,i,-1) and not reaches(live,g.open,i,closing):
					protected=i;why=1;break
		if protected>=0:
			if int(g.pending)!=closing:
				expected.append(effect(protected,"gate_defer",why,closing,-1));g.pending=closing
		else:
			expected.append(effect(actor,"gate_close",0,closing,-1));g.open[opposite]=false;g.pending=-1
	ck(got==expected,"exact independent gate event oracle "+tag+" tick "+str(ev.tick)+" actor "+str(actor)+" got "+str(got)+" expected "+str(expected))
	ck(g.open[0] or g.open[1],"never both closed "+tag)
	event_count+=1
func same_native(b:DogBattle,live:Array,g:Dictionary,tag:String)->void:
	ck(pos_snapshot(b)==live and b.gate_state()==g,"external independent replay equals real live positions/hp/gates "+tag)
	for i:int in range(30):
		var expect:=occupant(live,i)
		if i==11 and not g.open[0]:expect=-2
		if i==13 and not g.open[1]:expect=-2
		ck(b._grid[i]==expect,"physical grid cell parity "+tag+" "+str(i))
func twin_step(a:DogBattle,b:DogBattle,live:Array,g:Dictionary,tag:String)->Array:
	var prev:int=a.events.size()
	a.step();b.step()
	ck(old_snapshot(a)==old_snapshot(b) and b.events.is_empty(),"record-on/off actual physics/ATB/gates parity "+tag)
	var evs:=a.events.slice(prev)
	for ev:Dictionary in evs:replay_event(ev,live,g,tag)
	same_native(a,live,g,tag)
	return evs
func isolated_pos(b:DogBattle,cells:Array)->void:
	## Explicit synthetic private edge setup only, no production fixture/claim.
	ck(cells.size()==b.units.size() and len_set(cells)==cells.size(),"synthetic unique cells")
	var g:=b.gate_state()
	b._grid.fill(-1)
	for i:int in [0,1]:
		if not g.open[i]:b._grid[GATES[i]]=-2
	for i:int in b.units.size():
		var u:DogUnit=b.units[i]
		ck(b._grid[int(cells[i])]==-1,"synthetic on open cells only")
		u.cell=int(cells[i]);u.kind=DogBattle.Kind.NONE;u.range=1;u.speed=1;u.gauge=0;u.pattern="near";u.focus=-1
		b._grid[u.cell]=u.id
func len_set(xs:Array)->int:
	var d:Dictionary={}
	for x in xs:d[x]=true
	return d.size()
func ready(a:DogBattle,b:DogBattle,ids:Array)->void:
	for q:DogBattle in [a,b]:
		for u:DogUnit in q.units:u.gauge=999 if u.id in ids else 0
func has_gate(evs:Array,kind:String,amount:int=-99,unit:int=-99)->bool:
	for e:Dictionary in evs:
		for f:Dictionary in e.effects:
			if f.kind==kind and (amount==-99 or f.amount==amount) and (unit==-99 or f.unit==unit):return true
	return false
func edge_pair(p:Player,cells:Array,tag:String)->Array:
	var a:=make(p,DEFAULT);var b:=make(p,DEFAULT)
	if not ck(a!=null and b!=null,"canonical valid synthetic source "+tag):return []
	b.record_events=false
	isolated_pos(a,cells);isolated_pos(b,cells)
	var g:=initial_expected(DEFAULT,"left")
	ck(a.gate_state()==g and b.gate_state()==g,"canonical initial left gates "+tag)
	return [a,b,pos_snapshot(a),g]
func exercise_edges(p:Player)->void:
	# Actual earned ordinary move into right plate, left occupied by ally.
	var x:=edge_pair(p,[24,11,25,26,27,14,0,1,2],"occupied ally")
	var a:DogBattle=x[0];var b:DogBattle=x[1];var live:Array=x[2];var g:Dictionary=x[3]
	ready(a,b,[0]);var e:=twin_step(a,b,live,g,"occupied ally")
	ck(a.units[0].cell==19 and has_gate(e,"gate_select",1,0) and has_gate(e,"gate_defer",0,1) and a.gate_state().open==[true,true],"actual move selects and defers occupied allied ID")
	ready(a,b,[0]);e=twin_step(a,b,live,g,"standing attack while deferred")
	ck(not has_gate(e,"gate_defer") and not has_gate(e,"gate_select"),"idempotent pending/no repeated defer on standing action")
	ready(a,b,[1]);e=twin_step(a,b,live,g,"occupant vacates on own actual move")
	ck(a.units[1].cell!=11 and has_gate(e,"gate_close") and a.gate_state().open==[false,true],"actual vacant opposite closure")
	# Opposite gate occupied by a live foe, then an actual actor KO vacates it.
	x=edge_pair(p,[24,10,25,26,27,14,11,0,2],"occupied foe KO")
	a=x[0];b=x[1];live=x[2];g=x[3]
	ready(a,b,[0]);e=twin_step(a,b,live,g,"occupied foe")
	ck(has_gate(e,"gate_defer",0,6) and a.gate_state().pending==11,"actual foe occupancy defers")
	for q:DogBattle in [a,b]:
		q.units[1].power_m=100000000;q.units[6].hp=1;q.units[6].shield=0
	live[6].hp=1
	ready(a,b,[1]);e=twin_step(a,b,live,g,"actual KO vacates gate")
	ck(a.units[6].hp==0 and has_gate(e,"gate_close") and a.gate_state().open==[false,true],"KO closure after completed real actor")
	# Vacant closing gate is sole route for stable actor6; actual other actor moves
	# and reopens graph connectivity, then deferred opposite gate closes.
	x=edge_pair(p,[24,21,29,17,28,14,10,15,5],"sole route")
	a=x[0];b=x[1];live=x[2];g=x[3]
	ready(a,b,[0]);e=twin_step(a,b,live,g,"sole route protected")
	ck(has_gate(e,"gate_defer",1,6) and occupant(live,11)<0 and a.gate_state().open==[true,true],"actual vacant sole route protection")
	ready(a,b,[7]);e=twin_step(a,b,live,g,"sole route clears")
	ck(a.units[7].cell==20 and has_gate(e,"gate_close") and a.gate_state().open==[false,true],"actual graph opens and late closure")
	# Switch-back while previous gate deferred: no extra select or event duplication.
	x=edge_pair(p,[24,11,20,26,27,14,10,0,2],"switch back")
	a=x[0];b=x[1];live=x[2];g=x[3]
	ready(a,b,[0]);e=twin_step(a,b,live,g,"switch-back first")
	ck(has_gate(e,"gate_defer",0,1),"switch-back prerequisite")
	ready(a,b,[2]);e=twin_step(a,b,live,g,"switch-back second")
	ck(a.units[2].cell==15 and has_gate(e,"gate_select",0,2) and has_gate(e,"gate_cancel_defer",0,2) and a.gate_state().desired==0,"actual opposite plate switch cancels previous pending")
	# Both due on same tick in stable actor order, not two fake extra turns.
	x=edge_pair(p,[24,11,20,26,27,14,10,0,2],"multiple same tick")
	a=x[0];b=x[1];live=x[2];g=x[3]
	ready(a,b,[0,2]);e=twin_step(a,b,live,g,"two same tick actor actions")
	ck(e.size()==2 and e[0].actor==0 and e[1].actor==2 and e[0].tick==e[1].tick and a.gate_state().desired==0,"native same-tick order")
	# Genuine external force from real synthetic gust release, landing on plate19.
	x=edge_pair(p,[18,25,26,27,28,14,0,1,2],"forced push")
	a=x[0];b=x[1];live=x[2];g=x[3]
	for q:DogBattle in [a,b]:
		q.stage.gust_pattern=[{"row":3,"direction":1}];q.units[5].gust_caster=true;q.units[5].gust_index=0
	ready(a,b,[5]);e=twin_step(a,b,live,g,"external push onto alternate plate")
	ck(a.units[0].cell==19 and not has_gate(e,"gate_select") and a.gate_state().desired==0 and e[0].kind=="gust_release","native external push never activates")
	ready(a,b,[0]);e=twin_step(a,b,live,g,"standing upon pushed plate")
	ck(not has_gate(e,"gate_select"),"standing still no activation")
	# Same actor voluntary step then external terrain displacement before gate reconcile.
	x=edge_pair(p,[24,25,26,27,28,9,0,1,2],"own move then forced")
	a=x[0];b=x[1];live=x[2];g=x[3]
	for q:DogBattle in [a,b]:q._current_mask=1<<19
	ready(a,b,[0]);e=twin_step(a,b,live,g,"compound own step forced off plate")
	ck(a.units[0].cell==14 and not has_gate(e,"gate_select") and a.gate_state().desired==0,"final voluntary destination required, not pass-through")
	# Actual final foe KO on inclusive tick300 with allied occupant of deferred gate.
	x=edge_pair(p,[24,11,25,26,27,14,0,1,2],"terminal deferred")
	a=x[0];b=x[1];live=x[2];g=x[3]
	ready(a,b,[0]);e=twin_step(a,b,live,g,"terminal prior actual defer")
	ck(has_gate(e,"gate_defer",0,1),"terminal prerequisite")
	for q:DogBattle in [a,b]:
		for i:int in [6,7,8]:
			q.units[i].hp=0;q._grid[q.units[i].cell]=-1
		q._foe_alive=1;q.tick=299;q.units[0].power_m=100000000;q.units[5].hp=1;q.units[5].shield=0
	for i:int in [6,7,8]:live[i].hp=0
	live[5].hp=1
	ready(a,b,[0]);e=twin_step(a,b,live,g,"inclusive terminal tick300")
	ck(a.outcome=="won" and a.reason=="elimination" and a.tick==300 and a.gate_state().pending==11 and a.gate_state().open==[true,true],"legitimate final KO no extra wait on deferred occupied gate")
func validate(p:Player)->void:
	var good:=authored()
	var cat:Array=GameData.data().foes.foes
	ck(LateTerrain.check_gate_routes(good,cat,false)=="","actual authored canonical gate validator")
	var st:=Progression.encounter_from_row(good)
	ck(not st.is_empty() and st.has("gate_routes") and int(st.id)==91 and st.goal=="eliminate","detached compiled exact")
	ck(LateTerrain.check_gate_routes(st,cat,true)=="","actual compiled gate validator")
	var sq:=p.squad_for_stage(90)
	ck(DogBattle.check(st,DEFAULT,sq,PM)=="","exact core canonical create")
	var bad_rows:Array=[]
	for v in [null,{},[],{"gates":[11,11],"plates":[15,19],"initial":"left"},{"gates":[11,13],"plates":[15,15],"initial":"left"},{"gates":[11,30],"plates":[15,19],"initial":"left"},{"gates":[11,13],"plates":[15,19],"initial":"none"},{"gates":[11,13],"plates":[5,19],"initial":"left"}]:
		var z:=good.duplicate(true);z.gate_routes=v;bad_rows.append(z)
	for k:String in ["relay","supply","paired_plates","gust_pattern","current_cells","conceal_cells","hot_cells","light_cells","scare"]:
		var z:=good.duplicate(true);z[k]=[1];bad_rows.append(z)
	var z:=good.duplicate(true);z.id=90;bad_rows.append(z)
	z=good.duplicate(true);z.max_ticks=299;bad_rows.append(z)
	z=good.duplicate(true);z.blocked_cells=[11];bad_rows.append(z)
	z=good.duplicate(true);z.foes[0].cell=11;bad_rows.append(z)
	z=good.duplicate(true);z.foes[0].foe="cua-dong";bad_rows.append(z)
	for row:Dictionary in bad_rows:
		ck(LateTerrain.check_gate_routes(row,cat,false)!="" or Progression.encounter_from_row(row).is_empty(),"malformed detached authored reject "+str(row))
		ck(Progression.encounter_from_row(row).is_empty(),"no compile malformed gate "+str(row))
	var compiled:=st.duplicate(true);compiled.id=90
	ck(DogBattle.create(compiled,DEFAULT,sq,PM)==null,"old canonical stage gate metadata forbidden")
	var loan:=sq.duplicate(true);loan[0].loaned=true
	ck(DogBattle.create(st,DEFAULT,loan,PM)==null,"borrowed/private unowned not accepted")
	for initial:String in ["left","right"]:
		for raw:Array in FORMS:
			var f:Array[int]=[];f.assign(raw)
			var a:=make(p,f,initial)
			ck(a!=null and a.gate_state()==initial_expected(f,initial),"actual deterministic both/neither/one initial plate")
			if a!=null:same_native(a,pos_snapshot(a),a.gate_state(),"initial actual grid")
	ck(GameData.stage_count()==90 and GameData.stage(91).is_empty(),"private no authored campaign append")
func natural(p:Player,profile:int)->void:
	for raw:Array in FORMS:
		var f:Array[int]=[];f.assign(raw)
		var a:=make(p,f);var b:=make(p,f)
		if not ck(a!=null and b!=null,"actual old owned party valid detached M91"):continue
		b.record_events=false
		var live:=pos_snapshot(a);var g:=initial_expected(f,"left")
		var ev0:int=event_count
		while a.outcome=="" and a.tick<300:twin_step(a,b,live,g,"natural P"+str(profile)+" "+str(f))
		var before:=p.state.duplicate(true)
		ck(a.outcome in ["won","lost"] and a.result()==b.result() and a.restoration_finished() and not p.restoration_attempt_matches(91,a),"true finite private terminal, no canonical payable receipt")
		var claim:=p.claim_stage(91,a);var replay:=p.replay_reward(91,a)
		ck(not claim.ok and not replay.ok and p.state==before,"private M91 no pay/no saved mutation")
		traces.append({"profile":profile,"formation":f,"result":a.result(),"gate_state":a.gate_state(),"events":a.events,"actions":event_count-ev0})
func load_p(path:String,id:int)->Player:
	var dir:="user://c16-qa-fixture-"+str(id)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	ck(DirAccess.copy_absolute(path,ProjectSettings.globalize_path(dir.path_join(SaveStore.MAIN)))==OK,"exact prepared archived M90 native copy")
	var raw:=SaveStore.new(dir).load_state()
	ck(not raw.is_empty() and raw.player.claimed==90,"actual normalized native old M90 archive")
	return Player.new(raw.player,func()->String:return DAY)
func canonical_json(value:Variant)->Variant:
	if value is float:
		ck(value==floorf(value),"all archived event numbers must be exact integers")
		return int(value)
	if value is Array:return value.map(func(v):return canonical_json(v))
	if value is Dictionary:
		var d:Dictionary={}
		for k in value:d[k]=canonical_json(value[k])
		return d
	return value
func normal(ev:Dictionary)->Dictionary:
	var z:=ev.duplicate(true)
	z.effects=z.effects.filter(func(f):return not f.kind in GATE_KINDS)
	return z
func actual_witness(p:Player,f:Array[int],authored_side:String,label:String)->Dictionary:
	var a:=make(p,f,authored_side);var b:=make(p,f,authored_side)
	b.record_events=false
	var live:=pos_snapshot(a);var g:=initial_expected(f,authored_side)
	while a.outcome=="" and a.tick<300:twin_step(a,b,live,g,label)
	var st:=Progression.encounter_from_row(authored(authored_side))
	var chosen:int=initial_expected(f,authored_side).desired
	st.erase("gate_routes")
	st.blocked_cells=[GATES[1-chosen]]
	var squad:=p.squad_for_stage(90)
	var stock:=DogBattle.create(st,f,squad,PM)
	stock.run()
	ck(a.outcome=="won" and stock.outcome=="won" and a.restoration_finished() and not p.restoration_attempt_matches(91,a),"actual winning private non-payable dynamic and stock witness "+label)
	var old:Dictionary=p.state.duplicate(true)
	ck(not p.claim_stage(91,a).ok and not p.replay_reward(91,a).ok and p.state==old,"private no production award "+label)
	var normal_rows:=a.events.map(func(ev):return normal(ev))
	var first:Dictionary={}
	for i:int in range(mini(normal_rows.size(),stock.events.size())):
		if normal_rows[i]!=stock.events[i]:
			first={"index":i,"dynamic":normal_rows[i],"stock":stock.events[i]};break
	return {"label":label,"formation":f,"authored":authored_side,"initial":chosen,"squad_sha":JSON.stringify(squad).sha256_text(),"dynamic":a.result(),"stock":stock.result(),"gate_state":a.gate_state(),"dynamic_events":a.events,"stock_events":stock.events,"first_divergence":first}
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var home:=OS.get_environment("XDG_DATA_HOME").simplify_path()
	if args.size()!=4 or not home.get_file().begins_with("c16-edge-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):quit(2);return
	var players:Array[Player]=[]
	for i:int in range(3):players.append(load_p(args[i+1],i))
	var rows:Array=[]
	for spec:Array in [
		[0,[15,29,18,16,26],"left","one-cell-a"],[0,[15,29,28,16,26],"left","one-cell-b"],
		[0,[24,20,27,22,15],"left","plate-left"],[0,[24,20,27,22,19],"left","plate-right"],
		[2,[22,16,18,25,29],"left","same-default-left"],[2,[22,16,18,25,29],"right","same-default-right"]]:
		var f:Array[int]=[];f.assign(spec[1])
		rows.append(actual_witness(players[spec[0]],f,spec[2],spec[3]))
	ck(rows[0].squad_sha==rows[1].squad_sha and rows[0].dynamic.ticks==58 and rows[1].dynamic.ticks==71 and rows[0].stock.ticks==rows[1].stock.ticks and rows[0].stock.ticks==71,"only one Milo initial relocation makes actual gate-dependent 58/71, static both71")
	ck(rows[2].squad_sha==rows[3].squad_sha and rows[2].dynamic.ticks==79 and rows[3].dynamic.ticks==88 and rows[2].initial==0 and rows[3].initial==1,"same power switch plate15/19 gives 79/88")
	ck(rows[4].squad_sha==rows[5].squad_sha and rows[4].formation==rows[5].formation and rows[4].dynamic.ticks==105 and rows[5].dynamic.ticks==71,"same exact layout and power alternative initial route gives 105/71")
	var golden:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/c16-pilot/m91-prefix-native-golden.json"))
	var prefix:Array=[]
	for k:String in golden:
		var x:Dictionary=golden[k];var f:Array[int]=[];f.assign(x.formation)
		var row:=actual_witness(players[x.profile],f,x.initial_side,k)
		var expected:Array=x.prefix_canonical_native_events
		var normal_rows:Array=row.dynamic_events.slice(0,expected.size()).map(func(e):return normal(e))
		ck(normal_rows==canonical_json(expected),"exact old real non-gate prefix "+k)
		var trigger:Dictionary=x.trigger
		var last:Dictionary=row.dynamic_events[expected.size()-1]
		ck(last.actor==int(trigger.actor) and last.tick==int(trigger.tick) and has_gate([last],"gate_select") and has_gate([last],"gate_open") and has_gate([last],"gate_defer",0,int(trigger.occupant)),"same actual pre-existing trigger actor and occupancy defer "+k)
		prefix.append(row)
	var f:=FileAccess.open(args[0],FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failures":failures,"same_power_witnesses":rows,"native_prefixes":prefix,"events":event_count})+"\n")
	f.close()
	print("%s C16_WITNESS_INDEPENDENT checks=%d failed=%d pairs=6 prefixes=%d actor_events=%d"%["PASS" if failures==0 else "FAIL",checks,failures,prefix.size(),event_count])
	quit(0 if failures==0 else 1)
