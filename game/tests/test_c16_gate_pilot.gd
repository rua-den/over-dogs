extends SceneTree
## Private detached M91 only. Natural earned old-frontier witnesses and clearly
## labelled synthetic mutation cases; no campaign/save/user/UI/receipt changes.
const FIX:="res://tests/fixtures/c16-pilot"
const FORM:Array[int]=[22,16,18,25,29]
const PM:=6631
const FIX_SHA:Array[String]=["75f16bd9b440c438e7f563f1d9e48542b3198615552620512e4e78df0868b3d4","2de7923b01e21e5cb469b9c621106db4defe7d0e6182de1d5788e2a10164e2e5","91331f66a987ad1e613defd42e6c6a551c35865d26e9a4fdb832e9519764f1bd"]
var n:=0
var fail:=0

func ck(ok:bool,label:String)->bool:
	n+=1
	if not ok:
		fail+=1
		printerr("FAIL gate pilot ",label)
	return ok

func row(side:String="left")->Dictionary:
	return {"id":91,"name":"C16 detached static M91","goal":"eliminate","tune_pm":404,"blocked_cells":[],"foes":[{"foe":"chuot-lau","cell":6},{"foe":"bo","cell":8},{"foe":"coc","cell":12},{"foe":"doi-kho","cell":2}],"gate_routes":{"gates":[11,13],"plates":[15,19],"initial":side}}

func old_player(profile:int)->Player:
	var base:=FIX.path_join(str(profile))
	ck(FileAccess.get_sha256(base.path_join("save.json"))==FIX_SHA[profile],"exact genuinely earned M90 fixture")
	var p:=Player.new(SaveStore.new(base).load_state().player,func():return "2026-12-27")
	ck(p.state.claimed==90 and p.state.seen.has("epilogue:bua-com-chung"),"actual M90 read state")
	return p

func squad(profile:int=0)->Array[Dictionary]:
	var p:=old_player(profile)
	return p.restoration_squad(90,p.state.team)

func fixture(form:Array[int],side:String="left",profile:int=0)->DogBattle:
	return DogBattle.create(Progression.encounter_from_row(row(side)),form,squad(profile),PM)

func gate_effects(e:Dictionary)->Array:
	return e.effects.filter(func(f:Dictionary)->bool:return f.kind.begins_with("gate_"))

func effect(id:int,kind:String,amount:int,from_cell:int,to_cell:int=-1)->Dictionary:
	return {"unit":id,"kind":kind,"amount":amount,"from":from_cell,"to":to_cell}

func state_check(b:DogBattle)->void:
	var st:=b.gate_state()
	ck(st.desired in [0,1] and st.open[st.desired] and (st.open[0] or st.open[1]),"desired open and never both closed")
	ck(st.open==[b._grid[11]!=-2,b._grid[13]!=-2],"actual grid matches physical gate state")
	ck((st.pending==-1 and not st.open[1-st.desired]) or (st.pending==[11,13][1-st.desired] and st.open[1-st.desired]),"pending opposite only")
	for u:DogUnit in b.units:
		if u.hp>0:ck(b._grid[u.cell]==u.id,"live unit never overwritten by gate")

func malformed()->void:
	var r:=row()
	var cat:Array=GameData.data().foes.foes
	ck(GameData.validate().is_empty() and GameData.stage_count()==91 and Progression.stage_for_battle(91).has("gate_routes"),"canonical integrated catalog and separate private fixture")
	ck(Progression.foe_pm_with_tune(91,404)==PM,"exact private PM")
	ck(LateTerrain.check_gate_routes(r,cat)=="","valid authored row")
	var compiled:=Progression.encounter_from_row(r)
	ck(compiled.gate_routes==r.gate_routes,"exact deep copied metadata")
	compiled.gate_routes.gates[0]=10
	ck(r.gate_routes.gates[0]==11,"no source alias")
	for v in [null,{},[],{"gates":[11,13],"plates":[15,19]},{"gates":[11,13],"plates":[15,19],"initial":"foo"},{"gates":[11,11],"plates":[15,19],"initial":"left"},{"gates":[11,13],"plates":[15,30],"initial":"left"},{"gates":[true,13],"plates":[15,19],"initial":"left"},{"gates":[11,13],"plates":[15,19],"initial":"left","fake":true}]:
		var bad:=r.duplicate(true);bad.gate_routes=v
		ck(LateTerrain.check_gate_routes(bad,cat)!="" and Progression.encounter_from_row(bad).is_empty(),"malformed route metadata")
	for key in ["mode","hot_cells","current_cells","conceal_cells","relay","supply","summon","first_clear_epilogue"]:
		var bad:=r.duplicate(true);bad[key]=[]
		ck(Progression.encounter_from_row(bad).is_empty(),"foreign metadata "+key)
	for v in [90,92,true,91.5]:
		var bad:=r.duplicate(true);bad.id=v
		ck(Progression.encounter_from_row(bad).is_empty(),"old/future/wrong ID rejected")
	for v in [[11],[13],[10],[15],[6],[0,1,2,3,4]]:
		var bad:=r.duplicate(true);bad.blocked_cells=v
		ck(Progression.encounter_from_row(bad).is_empty(),"private fixed wall geometry")
	for v in [{"foe":"bo","cell":6},{"foe":"chuot-lau","cell":11},{"foe":"missing","cell":6},{"cell":6},{"foe":"chuot-lau","cell":6,"id":"chuot-lau"}]:
		var bad:=r.duplicate(true);bad.foes[0]=v
		ck(Progression.encounter_from_row(bad).is_empty(),"wrong authored ordinary actor")
	var good:=Progression.encounter_from_row(r)
	var s:=squad()
	var wrong:=good.duplicate(true);wrong.foes[0].power+=1
	ck(DogBattle.check(wrong,FORM,s,PM)!="","altered compiled foe rejected")
	ck(DogBattle.check(good,FORM,s,PM+1)!="","private scale drift rejected")
	for v in [true,null,1]:
		var borrowed:=s.duplicate(true);borrowed[0].loaned=v
		ck(DogBattle.check(good,FORM,borrowed,PM)!="","non-owned/invalid unit rejected")
	var old:=Progression.stage_for_battle(90);old.gate_routes=r.gate_routes
	ck(DogBattle.check(old,FORM,s,PM)!="","old stage cannot opt in")
	ck(DogBattle.check(good,FORM,s,PM)=="","valid compiled private retreat")

func initial_state()->void:
	for side:String in ["left","right"]:
		for x:Array in [[FORM,0 if side=="left" else 1],[[15,16,18,25,29],0],[[19,16,18,25,29],1],[[15,19,18,25,29],0 if side=="left" else 1]]:
			var form:Array[int]=[];form.assign(x[0])
			var b:=fixture(form,side)
			if not ck(b!=null,"valid setup"):continue
			var expected:int=x[1]
			ck(b.gate_state()=={"desired":expected,"open":[expected==0,expected==1],"pending":-1,"initial":expected},"canonical both/neither/one plate initial")
			ck(b.events.is_empty() and b.tick==0,"initial board no fake action")
			state_check(b)
			var copy:=b.gate_state();copy.open[expected]=false
			ck(b.gate_state().open[expected],"public gate snapshot not mutable")
	var p:=old_player(0)
	var state:=p.state.duplicate(true)
	var old:=DogBattle.create(Progression.stage_for_battle(90),FORM,p.restoration_squad(90,p.state.team),Progression.foe_pm(90))
	ck(old!=null and old.gate_state().is_empty() and not old.result().has("gate_routes"),"old encounter no gate state")
	var b:=fixture(FORM)
	b.run()
	ck(not p.claim_stage(91,b).ok and p.state==state,"detached private stage cannot pay or unlock")
	ck(not p.replay_reward(91,b).ok and p.state==state,"private replay rejected")

func unit_rows(b:DogBattle)->Array:
	var rows:Array=[]
	for u:DogUnit in b.units:
		rows.append([u.cell,u.hp,u.shield,u.gauge,u.acts,u.charge,u.cuts,u.mark_turns,u.focus,u.skill_used,u.skill_pm,u.shell,u.shell_plates,u.stat_damage,u.stat_taken,u.stat_healed,u.stat_shielded,u.stat_gauge_given,u.stat_gauge_cut,u.stat_set,u.facing])
	return rows

func natural_prefixes()->void:
	var gold:Dictionary=GameData._ints(JSON.parse_string(FileAccess.get_file_as_string(FIX.path_join("m91-prefix-native-golden.json"))))
	ck(gold.size()==4,"four genuine native stock prefixes")
	for label:String in gold:
		var g:Dictionary=gold[label]
		var f:Array[int]=[];f.assign(g.formation)
		var b:=fixture(f,g.initial_side)
		var off:=fixture(f,g.initial_side)
		off.record_events=false
		while b.outcome=="":
			b.step();off.step()
			ck(b.gate_state()==off.gate_state() and b._grid==off._grid and unit_rows(b)==unit_rows(off) and b.outcome==off.outcome,"record/off actual per-tick exact "+label)
			state_check(b)
		ck(b.result()==off.result() and off.events.is_empty(),"record/off terminal exact")
		var expected:Array=g.prefix_canonical_native_events
		if not ck(b.events.size()>=expected.size(),"real prefix exists"):continue
		var prefix:=b.events.slice(0,expected.size())
		ck(prefix.slice(0,prefix.size()-1)==expected.slice(0,expected.size()-1),"all pre-trigger real ordinary events exact "+label)
		var e:Dictionary=prefix.back().duplicate(true)
		var ge:=gate_effects(e)
		e.effects=e.effects.filter(func(fx:Dictionary)->bool:return not fx.kind.begins_with("gate_"))
		ck(e==expected.back(),"trigger ordinary move exact "+label)
		var trigger:Dictionary=g.trigger
		var new_gate:int=13 if g.initial_side=="left" else 11
		var side:int=1 if g.initial_side=="left" else 0
		ck(ge==[effect(trigger.actor,"gate_select",side,trigger.old_open_gate,new_gate),effect(trigger.actor,"gate_open",0,new_gate),effect(trigger.occupant,"gate_defer",0,trigger.old_open_gate)],"actual occupied ally/foe defer same event "+label)
		ck(b.outcome=="won" or b.outcome=="lost","actual ordinary terminal")

## Synthetic edge fixture only: put real units on a controlled legal grid after
## valid create, then force one actor's real ATB turn, not a fake event.
func place(b:DogBattle,positions:Array[int])->void:
	var gates:Dictionary=b.gate_state()
	b._grid.fill(-1)
	for g:int in [0,1]:
		if not gates.open[g]:b._grid[[11,13][g]]=-2
	for i:int in positions.size():
		var u:DogUnit=b.units[i]
		u.cell=positions[i]
		if u.hp>0:
			ck(b._grid[u.cell]==-1,"synthetic legal occupied grid")
			b._grid[u.cell]=u.id

func one_turn(b:DogBattle,id:int)->Dictionary:
	for u:DogUnit in b.units:u.gauge=0
	var u:DogUnit=b.units[id]
	u.kind=DogBattle.Kind.NONE
	u.range=1
	u.gauge=1000-u.speed
	var before:=b.events.size()
	b.step()
	ck(b.events.size()==before+1 and b.events.back().actor==id,"one actual earned actor step")
	return b.events.back()

func sole_path_edges()->void:
	for i:int in 2:
		var form:Array[int]=[];form.assign([15,16,18,25,29] if i==0 else [19,16,18,25,29])
		var b:=fixture(form,"left" if i==0 else "right")
		var pos:Array[int]=[];pos.assign([24,20,10,5,16,0,18,21,1] if i==0 else [20,18,10,5,27,14,19,7,1])
		place(b,pos)
		var e:=one_turn(b,0)
		var old_gate:=11 if i==0 else 13
		var new_gate:=13 if i==0 else 11
		var protected:=2 if i==0 else 5
		ck(e.effects[0].kind=="move" and b.units[0].cell==([19,15][i]),"synthetic sole-path actual alternate own move")
		ck(gate_effects(e)==[effect(0,"gate_select",1-i,old_gate,new_gate),effect(0,"gate_open",0,new_gate),effect(protected,"gate_defer",1,old_gate)],"vacant gate defers first protected actor, both directions")
		ck(b._grid[old_gate]==-1 and b.gate_state().pending==old_gate,"vacant deferred gate stays physically open")
		state_check(b)
		# Remove an actual blocking unit by a real due opponent attack.
		var killer:=5 if i==0 else 1
		var victim:=3 if i==0 else 6
		b.units[killer].power_m=1
		var repeat:=one_turn(b,killer)
		ck(gate_effects(repeat).is_empty() and b.gate_state().pending==old_gate,"same pending gate no duplicate event")
		b.units[victim].hp=1
		b.units[victim].shield=0
		b.units[killer].power_m=100000000
		var close:=one_turn(b,killer)
		ck(b.units[victim].hp==0 and close.effects.any(func(f:Dictionary)->bool:return f.kind=="faint" and f.unit==victim),"actual KO removes route blocker")
		if i==1:
			# The actual stock post-KO assist moves the killer onto the still-open
			# pending gate. Preserve it: occupancy changes *after* the faint.
			ck(b.units[killer].cell==old_gate and close.effects.any(func(f:Dictionary)->bool:return f.kind=="move" and f.get("source")=="assist" and f.to==old_gate),"ordinary post-KO assist preserved")
			ck(gate_effects(close).is_empty() and b.gate_state().pending==old_gate,"still occupied after complete effects; no repeat defer")
			# A further real attack kills the adjacent foe and ordinary assist
			# vacates the gate; closure can then safely follow the same row.
			b.units[5].hp=1
			b.units[5].shield=0
			close=one_turn(b,killer)
			ck(b.units[5].hp==0 and b.units[killer].cell!=old_gate,"real next KO and assist vacate deferred gate")
		ck(gate_effects(close)==[effect(killer,"gate_close",0,old_gate)] and b._grid[old_gate]==-2 and b.gate_state().pending==-1,"safe closure after complete actual effects")
		state_check(b)
	# Reverse desired route while gate pending; same real actor move cancels old defer.
	var b:=fixture([15,16,18,25,29],"left")
	place(b,[24,20,10,5,16,0,18,21,1])
	one_turn(b,0)
	place(b,[20,18,10,5,27,14,19,7,1])
	var reverse:=one_turn(b,0)
	var ge:=gate_effects(reverse)
	ck(ge.size()>=2 and ge[0]==effect(0,"gate_select",0,13,11) and ge[1]==effect(0,"gate_cancel_defer",0,11),"switch-back cancels previously pending gate")
	state_check(b)

## No natural forced-push source in fixed M91: this is explicitly unit-only
## tracking edge coverage, not a claim about actual natural switch frequency.
func synthetic_movement_tracking()->void:
	var b:=fixture([15,16,18,25,29],"left")
	place(b,[24,20,10,5,16,0,18,21,1])
	var u:=b.units[0]
	b._move(u,19,"push")
	ck(b.gate_state().desired==0,"external forced push cannot select")
	b._gate_actor=u.id;b._gate_turn_start=u.cell;b._gate_last_move=""
	b._move(u,24,"move")
	b._move(u,19,"push")
	b._gate_after_turn(u)
	ck(b.gate_state().desired==0,"own move then final push does not select")
	b._gate_actor=u.id;b._gate_turn_start=u.cell;b._gate_last_move=""
	b._move(u,24,"move")
	b._move(u,19,"move")
	b._gate_after_turn(u)
	ck(b.gate_state().desired==0,"return to turn-start plate not eligible")
	state_check(b)

func terminal_edge()->void:
	# Labelled synthetic: actual gate switch first, then put a living ally on the
	# pending opposite gate and leave one adjacent foe for real final tick kill.
	var b:=fixture([15,16,18,25,29],"left")
	place(b,[24,20,10,5,16,0,18,21,1])
	one_turn(b,0)
	place(b,[19,20,11,5,16,0,18,21,1])
	for id:int in [5,7,8]:
		b.units[id].hp=0
		b._remove_fallen(b.units[id])
	b.units[6].hp=1
	b.units[6].shield=0
	b.units[0].power_m=100000000
	b.tick=299
	var e:=one_turn(b,0)
	ck(e.tick==300 and b.outcome=="won" and b.reason=="elimination","real final knockout wins inclusive tick300")
	ck(b.units[2].hp>0 and b._grid[11]==2 and b.gate_state().pending==11,"terminal does not wait for occupied pending gate")
	ck(gate_effects(e).is_empty(),"no duplicate defer or forced teleport at terminal")
	state_check(b)


func actual_defaults()->void:
	for profile:int in 3:
		var p:=old_player(profile)
		var before:=p.state.duplicate(true)
		var dogs:=p.restoration_squad(90,p.state.team)
		for side:String in ["left","right"]:
			var b:=DogBattle.create(Progression.encounter_from_row(row(side)),FORM,dogs,PM)
			var off:=DogBattle.create(Progression.encounter_from_row(row(side)),FORM,dogs,PM)
			off.record_events=false
			ck(b.run()==off.run() and b.outcome=="won" and b.tick<=300,"actual default old-owned team no spend, both authored defaults")
		ck(p.state==before and FileAccess.get_sha256(FIX.path_join(str(profile)).path_join("save.json"))==FIX_SHA[profile],"actual old fixture state/bytes unchanged")


func _initialize()->void:
	malformed()
	initial_state()
	natural_prefixes()
	sole_path_edges()
	synthetic_movement_tracking()
	terminal_edge()
	actual_defaults()
	print("%s C16 private route gates: %d/%d, natural stock-prefix witnesses + labelled synthetic occupancy/sole-path edges"%["PASS" if fail==0 else "FAIL",n-fail,n])
	quit(1 if fail else 0)
