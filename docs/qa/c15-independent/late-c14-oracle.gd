extends SceneTree
## Frozen public patch021 compatibility for C14 late four stages, actual native earned fixture inputs.
## Seed files from actual MainScene M83–86 first-clear transactions, archived M82 entry.
const FIELDS := ["id","roster_id","name","art","role","tag","pattern","is_foe","max_hp","hp","shield","power_m","speed","range","armor_pm","cell","gauge","acts","facing","windup","net_column","net_caster","cable_caster","cable_armed","gust_caster","gust_index","gust_next","mirror_side","mirror_pending","magnet_caster","magnet_armed","split_caster","split_armed","split_used","split_phase","stake","cuts","mark_turns","mark_pm","focus","skill","skill_pm","first_skill_pm","set4","charge","skill_used","kind","every","first","hit_pm","cut","shield_pm","self_pm","heal_pm","need_pm","splash_pm","fetch_pm","reach","gauge_gain","turns","targets","kill_gauge","kill_any","draws","below_pm","new_mark_pm","duration_ticks","brace_until","shell","summoner","shell_plates","prey_bite","prey_bark","set_canh","set_san","canh_used","canh_shield","san_mask","stat_damage","stat_taken","stat_healed","stat_shielded","stat_gauge_given","stat_gauge_cut","stat_set"]
const LAYOUTS := [[22,16,18,25,29],[20,16,18,26,28],[16,18,15,25,22]]
func _init() -> void:
	quit(0 if probe() else 1)
func probe() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("/tmp/overdogs-c15-qa-native-"): return false
	var cases:=0
	var ticks:=0
	var all_rows:=PackedStringArray()
	for n in range(83,87):
		var input_path:=str(args[0]).path_join("after-%d.json"%(n-1))
		if not FileAccess.file_exists(input_path):return false
		var scratch:=str(args[0]).path_join("probe-%d"%n)
		DirAccess.make_dir_recursive_absolute(scratch)
		if DirAccess.copy_absolute(input_path,scratch.path_join("save.json"))!=OK:return false
		var raw:=SaveStore.new(scratch).load_state()
		if not raw.has("player"):return false
		var player:=Player.new(raw.player,func()->String:return "2026-12-27")
		if int(player.state.claimed)!=n-1 or not player.owns_dom() or player.state.team.has("dom"):return false
		var squad:=player.squad_for_stage(n)
		var data:=Progression.stage_for_battle(n)
		var coeff:=Progression.foe_pm(n)
		for layout:Array in LAYOUTS:
			var f:Array[int]=[]; f.assign(layout)
			var b:=DogBattle.create(data,f,squad,coeff)
			if b==null:return false
			var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256)
			h.update(var_to_bytes([squad,data,coeff,f]))
			while b.outcome=="" and b.tick<DogBattle.MAX_TICKS:
				b.step()
				var units:Array=[]
				for u:DogUnit in b.units:
					var snapshot:Array=[]
					for key in FIELDS:snapshot.append(u.get(key))
					units.append(snapshot)
				h.update(var_to_bytes([b.tick,b.hold_ms,b.stakes,b.relay_carrier,b.relay_next,b.paired_holders,b.paired_ticks,units]))
			if b.outcome=="":return false
			var claim:Dictionary={}
			var p_copy:=Player.new(raw.player.duplicate(true),func()->String:return "2026-12-27")
			if b.outcome=="won":
				claim=p_copy.claim_stage(n,b)
				if not claim.ok or int(p_copy.state.claimed)!=n:return false
				var before:=var_to_bytes(p_copy.state)
				if p_copy.claim_stage(n,b).ok or before!=var_to_bytes(p_copy.state):return false
			h.update(var_to_bytes([b.events,b.result(),claim,p_copy.state]))
			var row:="%d/%s/%s/%d/%s"%[n,str(f),b.outcome,b.tick,h.finish().hex_encode()]
			print("C14_GOLD_ROW ",row)
			all_rows.append(row);ticks+=b.tick;cases+=1
	print("C14_GOLD_SUMMARY cases=",cases," ticks=",ticks," sha256=","\n".join(all_rows).sha256_text())
	return cases==12 and ticks>0
