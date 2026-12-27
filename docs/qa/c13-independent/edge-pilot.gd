extends SceneTree
## Independent QA-only fixtures, old dog definitions and real DogBattle.step. No product edits.
var good:=0
var failed:=0
func ck(v:bool,k:String)->void:
	if v: good+=1
	else: failed+=1; printerr("INDEPENDENT_FAIL ",k)
func _init()->void:
	run_all()
	print("INDEPENDENT_COUNTS PASS=",good," FAIL=",failed)
	quit(0 if failed==0 and good>70 else 1)
func roster(count:int)->Array[Dictionary]:
	var p:=Player.new(Player.default_state())
	var ids:=["vang","milo","bap","muc","tuyet"]
	p.state.team=ids.slice(0,count)
	for id: String in p.state.team:
		p.state.dogs[id]=Player._new_dog(1)
	var q:=p.squad_for_stage(99)
	for dog in q:
		dog.speed=1000; dog.start_gauge=0; dog.hp=10000
	return q
func setup(t:Array)->Dictionary:
	var st:=Progression.stage_for_battle(1).duplicate(true)
	st.id=80;st.goal="relay";st.relay={"start":22,"waypoints":t.duplicate()}
	var foe:Dictionary=st.foes[0].duplicate(true)
	foe.cell=0;foe.speed=1;foe.hp=100000;foe.power=1
	st.foes=[foe]
	return st
func arr(items:Array)->Array[int]:
	var f:Array[int]=[];f.assign(items);return f
func play(st:Dictionary, f:Array,q:Array[Dictionary])->DogBattle:
	var err:=DogBattle.check(st,arr(f),q,1000)
	ck(err=="","fixture legality: %s / %s" % [st,err])
	if err!="":return null
	return DogBattle.create(st,arr(f),q,1000)
func rejected(st:Dictionary,f:Array,q:Array[Dictionary],msg:String)->void:
	ck(DogBattle.check(st,arr(f),q,1000)!="",msg)
func run_all()->void:
	var q:=roster(1)
	var st:=setup([12,6])
	for n:int in range(1,6):
		var s:=roster(n)
		var slots:=arr([22,16,18,25,29].slice(0,n))
		for idx in range(n):
			var tmp:int=slots[idx];slots[idx]=slots[0];slots[0]=tmp
			var bb:=play(st,slots,s)
			if bb:ck(bb.relay_carrier==idx, "carrier from actual occupied slot: n=%d idx=%d" % [n,idx])
			tmp=slots[idx];slots[idx]=slots[0];slots[0]=tmp
	rejected(st,[21],q,"satchel absent")
	for malformed:Variant in [true,null,0,1,"false"]:
		var invalid:=q.duplicate(true);invalid[0].loaned=malformed
		rejected(st,[22],invalid,"invalid owned metadata: "+str(malformed))
	var no:=q.duplicate(true);no[0].erase("loaned")
	rejected(st,[22],no,"loaned missing")
	for target:Variant in [[],[-1],[30],[22],[12,12],[1.2],[true]]:
		var bad:=setup([6]);bad.relay.waypoints=target
		rejected(bad,[22],q,"invalid target "+str(target))
	for invalid_start:Variant in [-1,5,30,true,22.3]:
		var bad:=st.duplicate(true);bad.relay.start=invalid_start
		rejected(bad,[22],q,"invalid start "+str(invalid_start))
	var badwall:=setup([6]);badwall.blocked_cells=[6];rejected(badwall,[22],q,"waypoint wall")
	var unreachable:=setup([0]);unreachable.foes[0].cell=14;unreachable.blocked_cells=[1,5]
	rejected(unreachable,[22],q,"static unreachable target")
	# Stable cardinal one step per true 250 gauge/tick ATB; try an actual Leap user at charge threshold.
	var serial:=roster(1);serial[0].speed=250;serial[0].skill={"kind":"leap","every":1,"first":1,"reach":4}
	var ref:=""
	for record:bool in [true,false]:
		for mult:int in [1,2,4]:
			var b:=play(st,[22],serial)
			if not b:continue
			b.record_events=record
			var route:=[];var trace:=[]
			while b.outcome=="" and b.tick<300:
				for i in mult:
					if b.outcome!="":break
					var a:=b.units[0];var old:=a.cell;var old_acts:=a.acts;var next:=b.relay_next
					b.step()
					var d:=LateTerrain.distance(old,a.cell)
					ck(d<=1 and (d==0 or a.acts==old_acts+1),"no move without own ATB")
					ck(a.acts==int(b.tick/4),"one full ATB")
					if next!=b.relay_next:
						ck(a.cell==[12,6][next] and d==1,"own exact ordered credit")
					if d>0:route.append(a.cell)
					trace.append([b.tick,a.acts,a.cell,a.gauge,b.relay_next,b.outcome,b.reason])
			ck(b.outcome=="won" and b.reason=="relay_delivered" and b.relay_next==2,"objective win")
			ck(b.events.is_empty() == (not record),"record off")
			var sig:=JSON.stringify([route,trace,b.result()]).sha256_text()
			if ref=="":ref=sig
			ck(sig==ref,"record on/off and sim batching 1/2/4 parity")
	print("EVENT_AND_BATCH_TRACE ",ref)
	# Current propels to first target on first own action. No credit until stepping off and returning.
	var current:=setup([12,6]);current.current_cells=[17]
	var b:=play(current,[22],q)
	if b:
		b.step();ck(b.units[0].cell==12 and b.relay_next==0,"river lands on active -> no free credit")
		b.step();ck(b.units[0].cell!=12 and b.relay_next==0,"forced on active -> step off")
		b.step();ck(b.units[0].cell==12 and b.relay_next==1,"return voluntarily to score once")
	# A normal action by a teammate can wipe the foes; pending delivery and terrain still apply.
	var dual:=roster(2);dual[1].power_m=100000000;dual[1].range=8
	var wipe:=setup([12,6]);wipe.foes[0].hp=1;wipe.hot_cells=[12]
	b=play(wipe,[22,23],dual)
	if b:
		b.step()
		ck(b.units[2].hp==0 and b.outcome=="" and b.relay_next==0,"last enemy KO does not clear")
		var before:=b.units[0].hp
		b.step()
		ck(b.units[0].cell==12 and b.units[0].hp<before and b.relay_next==1,"hot terrain after foe wipe")
		b.run();ck(b.reason=="relay_delivered","delivery resolves after wipe")
	# Current on final cell moves the carrier off, invalidating tentative credit (post-hazards).
	var drift:=setup([17]);drift.current_cells=[17];b=play(drift,[22],q)
	if b:
		b.step();ck(b.units[0].cell==12 and b.relay_next==0 and b.outcome=="","pushed off active -> zero")
	# KO in enemy phase (enemy actually performs a lethal attack on this very tick).
	var lethal:=setup([17]);lethal.foes[0].cell=12;lethal.foes[0].power=100000;lethal.foes[0].speed=1000
	var vulnerable:=roster(1);vulnerable[0].hp=1
	b=play(lethal,[22],vulnerable)
	if b:
		b.step();ck(b.units[0].hp==0 and b.outcome=="lost" and b.reason=="relay_carrier_ko" and b.relay_next==0,"KO after last step wins priority")
	# No path dynamic: four teammates surround start for the entire clock.
	var cage:=roster(5)
	for i in range(1,5):cage[i].speed=1;cage[i].start_gauge=0
	b=play(st,[22,17,21,23,27],cage)
	if b:
		b.run();ck(b.outcome=="lost" and b.reason=="timeout" and b.tick==300 and b.relay_next==0 and b.units[0].cell==22,"no-path ends by 300")
	# Final exact legal ATB on tick 300 vs same unit's first action on tick 301.
	for start_gauge:int in [700,699]:
		var slow:=roster(1);slow[0].speed=1;slow[0].start_gauge=start_gauge
		b=play(setup([17]),[22],slow)
		if b:
			b.run()
			ck(b.tick==300 and b.outcome==("won" if start_gauge==700 else "lost") and b.reason==("relay_delivered" if start_gauge==700 else "timeout"),"tick300 boundary start="+str(start_gauge))
	# Block 7 along the shortest route, replace it with a legal detour; never step into blocked cell.
	var detour:=setup([2,6]);detour.blocked_cells=[7];b=play(detour,[22],q)
	if b:
		var path:=[]
		while b.outcome=="" and b.tick<300:
			b.step();path.append(b.units[0].cell)
		ck(b.reason=="relay_delivered" and 7 not in path and 2 in path and 6 in path,"static wall detour; exact ordered target");print("WALL_ROUTE ",path)
