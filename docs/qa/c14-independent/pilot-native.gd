extends SceneTree
## Independent P1: authentic 019 M82 after reward; actual engine simulations and Player claim.
## The two timeout fixtures explicitly set counter and clock to exercise rare branches,
## not reported as naturally played matches. No product edit, UI claim, promotion or release.
func _init()->void:quit(0 if go() else 1)
func fail(m:String)->bool:printerr("C14_GATE_FAIL ",m);return false
func battle(p:Player,n:int,shape:Array[int])->DogBattle:
	return DogBattle.create(Progression.stage_for_battle(n),shape,p.squad_for_stage(n),Progression.foe_pm(n))
func load_fixture(src:String,dir:String)->Player:
	DirAccess.make_dir_recursive_absolute(dir)
	if DirAccess.copy_absolute(src,dir.path_join("save.json"))!=OK:return null
	return Player.new(SaveStore.new(dir).load_state().player,func()->String:return "2026-12-27")
func go()->bool:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not FileAccess.file_exists(args[0]):return fail("missing canonical M82")
	var p:=load_fixture(args[0],"/tmp/c14-qa-player-83")
	if p==null or int(p.state.claimed)!=82 or not p.owns_dom() or p.state.team.has("dom"):return fail("seed")
	var team:Array=p.state.team.duplicate()
	var dogs:Dictionary=p.state.dogs.duplicate(true)
	var f:Array[int]=[22,16,18,25,29]
	for n in range(83,87):
		var b:=battle(p,n,f)
		if b==null:return fail("invalid old-only default formation M%d"%n)
		var before:=var_to_bytes(p.state)
		if p.claim_stage(n).ok or p.claim_stage(n,b).ok or before!=var_to_bytes(p.state):return fail("early claim")
		var counted:=0
		var resets:=0
		var diff:=0
		while b.outcome=="" and b.tick<300:
			b.step()
			if b.stage.goal=="paired_repair":
				var clear:=true
				for i in 2:
					var h:DogUnit=b.units[b.paired_holders[i]]
					if h.hp<=0 or h.cell!=int(b.stage.paired_plates[i]):clear=false
					for u:DogUnit in b.units:
						if u.is_foe and u.hp>0 and absi(h.cell%5-u.cell%5)+absi(floori(h.cell/5.0)-floori(u.cell/5.0))==1:clear=false
				if not clear and counted>0:resets+=1
				counted=counted+1 if clear else 0
				if b.paired_ticks!=counted:diff+=1
		var endwin:=bool(b.restoration_finished()) and b.outcome=="won"
		print("PILOT_OLD_ONLY M",n," tick=",b.tick," outcome=",b.outcome," reason=",b.reason," pair=",b.paired_ticks," independent_counter_errors=",diff," natural_contest_resets=",resets," hold=",b.hold_ms," legitimateProof=",b.restoration_finished())
		if not endwin or diff>0:return fail("default roster did not naturally clear M%d"%n)
		if b.stage.goal=="paired_repair" and (b.reason!="paired_complete" or counted!=20):return fail("pair first-clear not consecutive")
		if n==84 and not rare_hold(p,f):return fail("M84 timeout branches")
		var result:=p.claim_stage(n,b)
		if not result.ok or int(p.state.claimed)!=n:return fail("actual first receipt M%d"%n)
		var after:=var_to_bytes(p.state)
		if p.claim_stage(n,b).ok or after!=var_to_bytes(p.state):return fail("duplicate receipt")
		if p.state.team!=team or p.state.dogs!=dogs:return fail("changed dog/roster")
		if n==86:print("PILOT_LAST_RECEIPT ",result)
	return true
func rare_hold(p:Player,f:Array[int])->bool:
	for v in [[3000,0,"won"],[0,3000,"lost"],[0,0,"lost"]]:
		var b:=battle(p,84,f)
		var clone:=Player.new(p.state.duplicate(true),func()->String:return "2026-12-27")
		b.tick=299;b.hold_ms.assign([v[0],v[1]])
		# All bodies are in the same unowned/uncontested state for the final tick.
		# Skip action just for this controlled one-tick boundary probe, not the real route.
		for u in b.units:u.gauge=-100000;u.cell=0
		b.step()
		if b.tick!=300 or b.reason!="timeout" or b.outcome!=v[2] or not b.restoration_finished():return false
		var before:=var_to_bytes(clone.state)
		var rr:=clone.claim_stage(84,b)
		if bool(rr.ok)!=(v[2]=="won"):return false
		if not rr.ok and var_to_bytes(clone.state)!=before:return false
		print("M84_ONE_TICK_FIXTURE elapsed=",b.tick," hold=",b.hold_ms," leader=",b.outcome," claim=",rr.ok)
	return true
