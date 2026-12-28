extends SceneTree
## Independent P027 old91 golden. Real native record-on/off twin every tick,
## explicit old DogUnit properties and prior mechanic fields. Only old <=78 fixture
## advance can be synthetic; late stage squads use archived actual native saves.
const Pacing:=preload("res://tools/balance/pacing.gd")
const DAY:="2026-12-27"
const UNIT_FIELDS=["id","roster_id","name","art","role","tag","pattern","is_foe","max_hp","hp","shield","power_m","speed","range","armor_pm","cell","gauge","acts","facing","windup","net_column","net_caster","cable_caster","cable_armed","gust_caster","gust_index","gust_next","mirror_side","mirror_pending","magnet_caster","magnet_armed","split_caster","split_armed","split_used","split_phase","stake","cuts","mark_turns","mark_pm","focus","skill","skill_pm","first_skill_pm","set4","charge","skill_used","kind","every","first","hit_pm","cut","shield_pm","self_pm","heal_pm","need_pm","splash_pm","fetch_pm","reach","gauge_gain","turns","targets","kill_gauge","kill_any","draws","below_pm","new_mark_pm","duration_ticks","brace_until","shell","summoner","shell_plates","prey_bite","prey_bark","set_canh","set_san","canh_used","canh_shield","san_mask","stat_damage","stat_taken","stat_healed","stat_shielded","stat_gauge_given","stat_gauge_cut","stat_set"]
const BATTLE_FIELDS=["tick","outcome","reason","hold_ms","stakes","stage","_ally_alive","_foe_alive","_current_mask","_light_mask","_cable_span","_hot_mask","_scale_foes","_called_pack","_challenge_start_squad","_restoration_squad","_supply_launch_formation","_supply_receipt_used","_conceal_mask","_scare_rule","paired_holders","paired_ticks","_paired_plates","relay_carrier","relay_next","_route","_committed_destination","_relay_yield_key","_relay_yield_move","_relay_plateau","_relay_strict","supply_intact","supply_pending","supply_raider_ids","_hold","_max_ticks","_grid","_gate_initial","_gate_desired","_gate_pending","_gate_actor","_gate_turn_start","_gate_last_move","_gate_launch_formation","_gate_receipt_used","_gate_preview","_gate_launch_stage","_gate_terminal_result"]
const FORMS:=[[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,29],[17,16,27,19,18],[22,20,24,27,17],[15,17,19,20,24],[15,19,17,25,29],[19,17,15,29,25]]
var selected_art:=""
var failures:=0
var total_ticks:=0
func _initialize()->void:
	run.call_deferred()
func ck(ok:bool,label:String)->bool:
	if not ok:
		failures+=1
		printerr("FAIL ",label)
	return ok
# Duplicate and normalize only the selected coral actor's presentation key. Nothing
# else, including stats, gates, runtime events, old other crab aliases, is normalized.
func normalized(v:Variant)->Variant:
	if v is Dictionary:
		var d:Dictionary={}
		for key:Variant in v:
			if typeof(key)==TYPE_STRING and key=="art" and typeof(v.get("id"))==TYPE_STRING and v.get("id")=="cua-san-ho":
				ck(v[key]==selected_art,"canonical exact coral. Art before normalization")
				d[key]="__cua-san-ho-presentation-only__"
			else:d[key]=normalized(v[key])
		return d
	if v is Array:
		var a:Array=[]
		for item:Variant in v:a.append(normalized(item))
		return a
	return v
func snapshot(b:DogBattle)->Array:
	var out:Array=[]
	for field:String in BATTLE_FIELDS:out.append(normalized(b.get(field)))
	out.append(b.gate_state())
	var us:Array=[]
	for u:DogUnit in b.units:
		var uv:Array=[]
		for field:String in UNIT_FIELDS:
			if field=="art" and u.roster_id=="cua-san-ho":
				ck(u.art==selected_art,"actual coral unit art before normalization")
				uv.append("__cua-san-ho-presentation-only__")
			else:uv.append(u.get(field))
		us.append(uv)
	out.append(us)
	return out
func pair(st:Dictionary,squad:Array[Dictionary],pm:int,key:String)->Array:
	var a:DogBattle
	var b:DogBattle
	var form:Array[int]=[]
	for raw:Array in FORMS:
		form.assign(raw.slice(0,squad.size()))
		a=DogBattle.create(st,form,squad,pm)
		if a!=null:break
	if not ck(a!=null,"legal representative "+key):return []
	b=DogBattle.create(st,form,squad,pm)
	if not ck(b!=null,"same-input twin "+key):return []
	b.record_events=false
	var initial:=JSON.stringify(snapshot(a))
	ck(initial==JSON.stringify(snapshot(b)),"initial equal "+key)
	var chain:String=JSON.stringify([normalized(st),squad,pm,form,initial]).sha256_text()
	while a.outcome=="" and a.tick<DogBattle.MAX_TICKS:
		a.step();b.step()
		var sa:=JSON.stringify(snapshot(a))
		if not ck(sa==JSON.stringify(snapshot(b)),"record-on/off same old state "+key+" tick "+str(a.tick)):return []
		chain=(chain+sa).sha256_text()
	if not ck(a.outcome in ["won","lost"] and a.result()==b.result() and not a.events.is_empty() and b.events.is_empty(),"actual finite old same result "+key):return []
	total_ticks+=a.tick+b.tick
	return [a,b,form,chain]
func load_archived(path:String,claimed:int,base:String)->Dictionary:
	var dir:="user://"+base+"-"+str(claimed)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	ck(DirAccess.copy_absolute(path,ProjectSettings.globalize_path(dir.path_join(SaveStore.MAIN)))==OK,"copy actual archived isolated fixture"+str(claimed))
	var s:=SaveStore.new(dir).load_state()
	ck(not s.is_empty() and s.player.claimed==claimed,"native verified old archive save "+str(claimed))
	return s
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var home:=OS.get_environment("XDG_DATA_HOME").simplify_path()
	if args.size()!=6 or not args[0].is_absolute_path() or not home.get_file().begins_with("p027-old91-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):
		printerr("FAIL isolated baseline arguments");quit(2);return
	if not ck(GameData.stage_count()==91,"no production campaign append and exactly authored old91"):quit(1);return
	selected_art=args[5]
	if not ck(selected_art in ["kiln-crab","cua-san-ho"] and GameData.foe("cua-san-ho").art==selected_art,"exact candidate selected art pin"):quit(1);return
	var files:Array=[load_archived(args[1],82,"archived"),load_archived(args[2],86,"archived"),load_archived(args[3],90,"archived"),load_archived(args[4],91,"archived")]
	if failures:quit(1);return
	var p:=Player.new(Player.default_state(),func()->String:return DAY)
	p.claim_daily()
	var rows:Array=[]
	for n:int in range(1,92):
		var early:bool=n<=78
		if early:Pacing.spend(p,{})
		var src:Player=p if early else Player.new(files[0 if n<=82 else 1 if n<=86 else 2 if n<=90 else 3].player.duplicate(true),func()->String:return DAY)
		var st:=Progression.stage_for_battle(n)
		var sq:=src.squad_for_stage(n)
		var coeff:=Progression.foe_pm(n)
		var trial:=pair(st,sq,coeff,"M"+str(n))
		if trial.is_empty():quit(1);return
		var a:DogBattle=trial[0];var b:DogBattle=trial[1]
		var pa:=Player.new(src.state.duplicate(true),func()->String:return DAY)
		var pb:=Player.new(src.state.duplicate(true),func()->String:return DAY)
		pa.note_daily_fight(DAY,a);pb.note_daily_fight(DAY,b)
		pa.meal_fought();pb.meal_fought()
		var ra:Dictionary={};var rb:Dictionary={}
		if a.outcome=="won":
			ra=pa.claim_stage(n,a) if early else pa.replay_reward(n,a)
			rb=pb.claim_stage(n,b) if early else pb.replay_reward(n,b)
		ck(ra==rb and pa.state==pb.state,"exact receipt/player state record on/off M"+str(n))
		var fixture_advance:Dictionary={}
		if early:
			fixture_advance=p.claim_stage(n)
			ck(fixture_advance.ok,"explicit synthetic early progression only M"+str(n))
			if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
		rows.append({"key":"M"+str(n),"formation":trial[2],"result":a.result(),"ticks":a.tick,"input":JSON.stringify([normalized(st),sq,coeff]).sha256_text(),"chain":trial[3],"events":JSON.stringify(a.events).sha256_text(),"final":JSON.stringify(snapshot(a)).sha256_text(),"receipt":ra,"after":JSON.stringify(pa.state).sha256_text(),"early_fixture_advance":fixture_advance})
	var src:=Player.new(files[3].player.duplicate(true),func()->String:return DAY)
	for side:String in ["tower","weekly"]:
		var week:int=2900
		var n:int=int(src.state.tower_cleared)+1
		var st:Dictionary=Challenges.tower_stage(91,int(src.state.tower_cleared),n) if side=="tower" else Challenges.weekly_stage(91,week)
		var sq:Array[Dictionary]=src.tower_squad() if side=="tower" else Challenges.weekly_squad(src.state.team,src.owns_dom())
		var trial:=pair(st,sq,int(st.foe_pm),side)
		if trial.is_empty():quit(1);return
		var a:DogBattle=trial[0];var b:DogBattle=trial[1]
		var pa:=Player.new(src.state.duplicate(true),func()->String:return DAY)
		var pb:=Player.new(src.state.duplicate(true),func()->String:return DAY)
		var ra:Dictionary=pa.claim_tower(a) if side=="tower" else pa.claim_weekly(week,a)
		var rb:Dictionary=pb.claim_tower(b) if side=="tower" else pb.claim_weekly(week,b)
		ck(ra==rb and pa.state==pb.state,"exact old side-mode result receipt and state "+side)
		rows.append({"key":side,"formation":trial[2],"result":a.result(),"ticks":a.tick,"input":JSON.stringify([normalized(st),sq,int(st.foe_pm)]).sha256_text(),"chain":trial[3],"events":JSON.stringify(a.events).sha256_text(),"final":JSON.stringify(snapshot(a)).sha256_text(),"receipt":ra,"after":JSON.stringify(pa.state).sha256_text()})
	ck(rows.size()==93,"all old91 plus tower and weekly")
	var f:=FileAccess.open(args[0],FileAccess.WRITE)
	if f==null:quit(1);return
	f.store_string(JSON.stringify(rows)+"\n");f.close()
	print("%s P027_OLD91_AND_SIDE_NATIVE_PAIRS rows=%d battles=%d ticks=%d failures=%d"%["PASS" if failures==0 else "FAIL",rows.size(),rows.size()*2,total_ticks,failures])
	quit(0 if failures==0 else 1)
