extends SceneTree
## Read only the separately earned v4 save. All three trials per stage start from
## identical untouched bytes; an actual first win supplies the next stage's save.
const Screen := preload("res://ui/battle_screen.gd")
const Sfx := preload("res://ui/battle_fx/sfx.gd")
const SOURCE := "user://qa_earned60/save.json"
const SOURCE63 := "user://qa_earned63/save.json"
const SOURCE66 := "user://qa_earned66/save.json"
const SOURCE69 := "user://qa_earned69/save.json"
const SOURCE70 := "user://qa_earned70/save.json"
const SOURCE72 := "user://qa_earned72/save.json"
const SOURCE75 := "user://qa_earned75/save.json"
const LAYOUTS := [[22,16,18,25,29], [20,16,18,26,28], [16,18,15,25,29]]
const ALTERNATE_LAYOUTS := [[17,16,18,22,27],[15,19,17,25,29],[18,16,20,28,26],[22,20,24,27,17],[15,17,19,25,29],[24,20,22,25,29],[25,26,27,28,29]]
const EDGE_LAYOUTS := [[15,17,19,26,28],[15,17,19,20,24],[19,17,15,29,25]]
const SPEEDS := [1,2,4]
var app: Control
var owned_dirs: Array[String] = []
var failed := false
var old_volume: float

func _initialize() -> void:
	call_deferred("_run")

func frames() -> void:
	for j in 4: await process_frame

func must(ok: bool, why: String) -> bool:
	if not ok:
		printerr("FAIL ", why)
		failed = true
	return ok

func moth_steps(battle: DogBattle) -> Array:
	var out: Array = []
	for e: Dictionary in battle.events:
		if battle.units[int(e.actor)].roster_id!="buom-den": continue
		for fx: Dictionary in e.effects:
			if fx.kind=="move": out.append([e.tick,e.actor,fx.from,fx.to])
	return out


func board_distance(from: int, to: int) -> int:
	return absi(from%5-to%5)+absi(floori(float(from)/5)-floori(float(to)/5))


# Independent snapshot oracle; not a call into the game movement helper.
func expected_magnetic_pulls(occupied: Dictionary, count: int, stage: Dictionary) -> Array:
	var anchor: int=int(stage.magnet_anchor)
	var radius: int=int(stage.magnet_radius)
	var eligible: Array[int]=[]
	for dog in range(count):
		if occupied.has(dog):
			var d := board_distance(int(occupied[dog]),anchor)
			if d>0 and d<=radius: eligible.append(dog)
	eligible.sort_custom(func(a: int,b: int)->bool:
		var da:=board_distance(int(occupied[a]),anchor)
		var db:=board_distance(int(occupied[b]),anchor)
		return a<b if da==db else da<db)
	var reserved: Array[int]=[]
	var out: Array=[]
	for id: int in eligible:
		var from:=int(occupied[id])
		var dx:=anchor%5-from%5
		var dy:=floori(float(anchor)/5)-floori(float(from)/5)
		var steps: Array[int]=[]
		if absi(dx)>=absi(dy):
			if dx!=0: steps.append(from+signi(dx))
			if dy!=0: steps.append(from+5*signi(dy))
		else:
			if dy!=0: steps.append(from+5*signi(dy))
			if dx!=0: steps.append(from+signi(dx))
		for dest in steps:
			if dest<0 or dest>=30 or board_distance(from,dest)!=1 or board_distance(dest,anchor)!=board_distance(from,anchor)-1: continue
			if occupied.values().has(dest) or reserved.has(dest) or dest in stage.get("blocked_cells",[]): continue
			out.append([id,from,dest])
			reserved.append(dest)
			break
	return out


func play(n: int, slot: int, source: String, replay: bool = false, replacement: Array = [], focus_override: String = "") -> Dictionary:
	var dir := "user://qa_zr_%d_%d_%d" % [Time.get_ticks_usec(), n, slot]
	if not must(DirAccess.make_dir_absolute(dir)==OK, "new test directory"): return {}
	owned_dirs.append(dir)
	if not must(DirAccess.copy_absolute(source, dir.path_join(SaveStore.MAIN)) == OK, "copy earned save"): return {}
	var untouched: Dictionary = SaveStore.new(dir).load_state()
	var frozen_day: String = untouched.player.day
	if not must(untouched.player.claimed == (n if replay else n-1), "sequential starting save"): return {}
	app = preload("res://ui/main.tscn").instantiate()
	app.save_directory = dir
	app.today = func() -> String: return frozen_day
	app.playtest_enabled = false
	root.add_child(app)
	await frames()
	if not must(app.store.last_load_status in ["ok","recovered"] and app.player.state.claimed == (n if replay else n-1), "load in product"): return {}
	# A returning v4 player may have unread dog stories / the old stage-60 ending.
	# Acknowledge only through the actual screen; do not write a seen flag.
	if app.screen_name == "reward" and not app.player.unseen_stories().is_empty():
		if not must(is_instance_valid(app.screen.skip_button), "story screen can be dismissed"): return {}
		app.screen.skip_button.pressed.emit()
		await frames()
	if app.screen_name == "reward" and not app.player.unseen_epilogues().is_empty():
		if not must(is_instance_valid(app.screen.primary_button), "see the ending before unlocking next stage"): return {}
		app.screen.primary_button.pressed.emit()
		await frames()
	if not must(app.player.unseen_epilogues().is_empty(), "old ending acknowledged through UI"): return {}
	if not replacement.is_empty():
		if not must(replacement.size()==2 and replacement[0] in app.player.state.team and app.player.state.dogs.has(replacement[1]) and replacement[1] not in app.player.state.team,"real owned substitute"): return {}
		var expected_team: Array = app.player.state.team.duplicate()
		expected_team[expected_team.find(replacement[0])] = replacement[1]
		var before_team: Dictionary = app.player.state.duplicate(true)
		app.go("team")
		await frames()
		app.screen.dog_buttons[replacement[0]].pressed.emit()
		app.screen.dog_buttons[replacement[1]].pressed.emit()
		if not must(not app.screen.primary_button.disabled,"can save legal alternate squad"): return {}
		app.screen.primary_button.pressed.emit()
		await frames()
		if not must(app.player.state.team == expected_team,"actual saved roster substitution"): return {}
		for key: String in ["dogs","bag","rice","stone","shards","slots","coins","treats"]:
			if not must(app.player.state[key]==before_team[key],"team selection never spends "+key): return {}
	if not focus_override.is_empty() and focus_override!=app.player.state.focus:
		if not must(app.player.state.dogs.has(focus_override),"focus is an owned dog"): return {}
		var before_focus: Dictionary = app.player.state.duplicate(true)
		app.go("dog",{"dog":focus_override})
		await frames()
		app.screen.focus_button.pressed.emit()
		await frames()
		before_focus.focus=focus_override
		if not must(app.player.state==before_focus and SaveStore.new(dir).load_state().player.focus==focus_override,"native focus choice saved without spending"): return {}
	var team: Array = app.player.team_for_stage(n)
	if not must(team.size()==5 and team.has("vang"), "five earned dogs incl Vàng"): return {}
	if not must(team.all(func(id: String) -> bool: return app.player.state.dogs.has(id)), "no borrowed dogs"): return {}
	app.go("map", {"stage":n})
	await frames()
	if not must(app.screen.selected == n and not app.screen.fight_button.disabled, "native map-to-stage"): return {}
	var preview: String = app.screen._reward_text(n)
	if n==70:
		if replay:
			var replay_left: int = int(GameData.economy().replay.per_day) - int(app.player.refresh_day().get("replays",0))
			if replay_left>0:
				if not must(preview==OdLocale.text("Thưởng đánh lại: %s cơm + %d đá (còn %d lượt)",["450",3,replay_left]),"stage70 exact replay preview"): return {}
			else:
				if not must("450" not in preview and "hết lượt" in preview,"stage70 capped replay preview"): return {}
		elif not must("1.500" in preview or "1,500" in preview,"stage70 exact first-clear rice preview"): return {}
		if not replay:
			var focus_name: String = app.player.dog_name(app.player.state.focus)
			var vang_name: String = app.player.dog_name("vang")
			var coalesced: bool = focus_name==vang_name and OdLocale.text("%d mảnh %s",[25,vang_name]) in preview
			if not must(coalesced or (OdLocale.text("%d mảnh %s",[10,focus_name]) in preview and OdLocale.text("%d mảnh %s",[15,vang_name]) in preview),"stage70 preview names and shards"): return {}
	if n>=73:
		var first_rice := 100+20*n
		if replay:
			var left: int=int(GameData.economy().replay.per_day)-int(app.player.refresh_day().get("replays",0))
			if left>0 and not must(preview==OdLocale.text("Thưởng đánh lại: %s cơm + %d đá (còn %d lượt)",[Player.group(Progression._mul(first_rice,300)),3,left]),"exact orbit replay preview"): return {}
		else:
			var expected_text := OdLocale.text("Thưởng: ")+OdLocale.text("%s cơm",Player.group(first_rice))+", "+OdLocale.text("%d đá",10)
			if not must(preview==expected_text,"exact orbit first reward preview without shards or gear"): return {}
	app.screen.fight_button.pressed.emit()
	await frames()
	# Verify the next stage cannot be selected or directly opened before the first win.
	if not must(app.max_open_stage()==(mini(n+1,GameData.stage_count()) if replay else n), "exact sequential unlock"): return {}
	var b: Screen = app.battle
	if not must(is_instance_valid(b) and b.stage.id == n, "map launched real battle"): return {}
	b.finish_loading()
	b.set_process(false)
	var cells: Array[int] = []
	cells.assign((LAYOUTS+ALTERNATE_LAYOUTS+EDGE_LAYOUTS)[slot])
	for i in cells.size():
		if b.formation[i] != cells[i]:
			b.tap_cell(b.formation[i])
			b.tap_cell(cells[i])
	if not must(b.formation == cells, "five valid formation cells"): return {}
	var before: Dictionary = app.player.state.duplicate(true)
	var model := DogBattle.create(b.stage, b.formation, b.squad, b.foe_pm)
	if not must(model != null, "create parity simulation"): return {}
	var starting_cells := {}
	for unit: DogUnit in model.units:
		starting_cells[unit.id] = unit.cell
	var golden := model.run()
	var lamp_comparison := {}
	var gust_comparison := {}
	var mirror_comparison := {}
	var magnet_comparison := {}
	var conceal_comparison := {}
	if b.stage.has("light_cells"):
		# A/B with identical earned squad, formation & all other rules. No production data edits.
		var unlit_stage := b.stage.duplicate(true)
		unlit_stage.erase("light_cells")
		var unlit := DogBattle.create(unlit_stage,b.formation,b.squad,b.foe_pm)
		if not must(unlit!=null,"paired stage without light is legal"): return {}
		var dark_result := unlit.run()
		var lit_moves := moth_steps(model)
		var dark_moves := moth_steps(unlit)
		lamp_comparison = {"changed_moth_trace":lit_moves!=dark_moves,"lit_steps":lit_moves,"dark_steps":dark_moves,"dark_outcome":dark_result.outcome,"dark_ticks":dark_result.ticks}
	if b.stage.has("gust_actor") and b.stage.has("gust_pattern"):
		# Paired removal turns caster back into a regular attacker. Measure net rule
		# effect, not a claim that only a single displacement changed.
		var calm := b.stage.duplicate(true)
		calm.erase("gust_actor")
		calm.erase("gust_pattern")
		var no_gust := DogBattle.create(calm,b.formation,b.squad,b.foe_pm)
		if not must(no_gust!=null,"paired stage without gust is legal"): return {}
		var calm_result := no_gust.run()
		var calm_trace := JSON.stringify(no_gust.events).sha256_text()
		var gust_trace := JSON.stringify(model.events).sha256_text()
		gust_comparison = {"changed_event_trace":calm_trace!=gust_trace,"calm_outcome":calm_result.outcome,"calm_ticks":calm_result.ticks,"calm_survivors":calm_result.units_left}
	if b.stage.has("mirror_actor") and b.stage.has("mirror_initial_side"):
		# The caster uses normal turns when mirror configuration is absent.
		var open_stage := b.stage.duplicate(true)
		open_stage.erase("mirror_actor")
		open_stage.erase("mirror_initial_side")
		var no_mirror := DogBattle.create(open_stage,b.formation,b.squad,b.foe_pm)
		if not must(no_mirror!=null,"paired stage without mirror is legal"): return {}
		var open_result := no_mirror.run()
		mirror_comparison={"changed_event_trace":JSON.stringify(model.events).sha256_text()!=JSON.stringify(no_mirror.events).sha256_text(),"open_outcome":open_result.outcome,"open_ticks":open_result.ticks,"open_survivors":open_result.units_left}
	if b.stage.has("magnet_actor"):
		var normal_stage := b.stage.duplicate(true)
		for key in ["magnet_actor","magnet_anchor","magnet_radius"]:normal_stage.erase(key)
		var no_magnet := DogBattle.create(normal_stage,b.formation,b.squad,b.foe_pm)
		if not must(no_magnet!=null,"paired stage without magnet is legal"): return {}
		var normal_result := no_magnet.run()
		magnet_comparison={"changed_event_trace":JSON.stringify(model.events).sha256_text()!=JSON.stringify(no_magnet.events).sha256_text(),"normal_outcome":normal_result.outcome,"normal_ticks":normal_result.ticks,"normal_survivors":normal_result.units_left}
	if n>=73 and b.stage.has("conceal_cells"):
		# Same pull rule and unchanged combat stats; only the existing visibility mask is removed.
		var clear_stage:=b.stage.duplicate(true)
		clear_stage.erase("conceal_cells")
		var no_conceal:=DogBattle.create(clear_stage,b.formation,b.squad,b.foe_pm)
		if not must(no_conceal!=null,"paired stage without conceal is legal"):return {}
		var clear_result:=no_conceal.run()
		conceal_comparison={"changed_event_trace":JSON.stringify(model.events).sha256_text()!=JSON.stringify(no_conceal.events).sha256_text(),"visible_outcome":clear_result.outcome,"visible_ticks":clear_result.ticks,"visible_survivors":clear_result.units_left}
	b.start_button.pressed.emit()
	b.skip_intro()
	b.set_speed(SPEEDS[slot%SPEEDS.size()])
	for i in 16000:
		if b.mode == Screen.Mode.RESULT: break
		b._process(.125)
	if not must(b.mode == Screen.Mode.RESULT and b.board.mismatch().is_empty(), "complete native result and board agreement"): return {}
	if not must(b.sim.result() == golden, "native speed parity with deterministic simulation"): return {}
	var pushes := 0
	var lamps := 0
	var special: Dictionary = {}
	var gust_releases: Array = []
	var pending_gust: Dictionary = {}
	var occupied: Dictionary = starting_cells.duplicate(true)
	var mirror_target := -1
	var mirror_side: int = int(b.stage.get("mirror_initial_side",0))
	var mirror_pending := 0
	var mirror_warn_tick := -1
	var mirror_rotations: Array = []
	var mirror_guards: Array = []
	var magnet_target := -1
	var magnet_pending_tick := -1
	var magnet_releases: Array = []
	if b.stage.has("magnet_actor"):
		for unit: DogUnit in model.units:
			if unit.roster_id==b.stage.magnet_actor: magnet_target=unit.id
	if mirror_side!=0:
		for unit: DogUnit in model.units:
			if unit.roster_id==b.stage.get("mirror_actor"): mirror_target=unit.id
	for e: Dictionary in b.sim.events:
		var impact_cells: Dictionary = occupied.duplicate(true)
		if magnet_target>=0 and e.actor==magnet_target:
			if magnet_pending_tick>=0 and not must(e.kind=="magnet_release","pull releases on caster's next own turn"): return {}
			if e.kind=="magnet_warn":
				if not must(e.effects.size()>=1 and e.effects[0].kind=="magnet_armed" and e.effects[0].from==0 and e.effects[0].to==1,"magnetic warning armed before pull"): return {}
				magnet_pending_tick=e.tick
			if e.kind=="magnet_release":
				if not must(magnet_pending_tick>=0 and e.tick>magnet_pending_tick and e.effects.size()>=1 and e.effects[0].kind=="magnet_armed" and e.effects[0].from==1 and e.effects[0].to==0,"magnetic release after warning"): return {}
				var expected_pulls:=expected_magnetic_pulls(occupied,b.squad.size(),b.stage)
				var actual_pulls: Array=[]
				for fx: Dictionary in e.effects:
					if not must(fx.kind not in ["damage","faint","move"] and (fx.kind!="push" or fx.get("source")=="magnet"),"pull only moves valid living dogs, no direct damage"): return {}
					if fx.get("source")=="magnet":actual_pulls.append([fx.unit,fx.from,fx.to])
				if not must(expected_pulls==actual_pulls,"exact pull order and pre-release occupancy/reservation oracle"): return {}
				magnet_releases.append({"warn":magnet_pending_tick,"release":e.tick,"anchor":b.stage.magnet_anchor,"radius":b.stage.magnet_radius,"pulls":actual_pulls})
				magnet_pending_tick=-1
		if mirror_side!=0 and e.kind=="mirror_warn":
			if not must(e.actor==mirror_target and mirror_pending==0 and e.effects.size()>=1 and e.effects[0].kind=="mirror_pending" and e.effects[0].to==-mirror_side,"mirror warns opposite without flipping early"): return {}
			mirror_pending=-mirror_side
			mirror_warn_tick=e.tick
		if mirror_side!=0 and e.kind=="mirror_rotate":
			if not must(e.actor==mirror_target and mirror_pending==-mirror_side and e.tick>mirror_warn_tick and e.effects.size()>=2 and e.effects[1].kind=="mirror_pending" and e.effects[1].from==mirror_pending and e.effects[1].to==0 and e.effects[0].kind=="mirror_side" and e.effects[0].from==mirror_side and e.effects[0].to==mirror_pending,"mirror flips only locked side after warning"): return {}
			mirror_rotations.append([mirror_warn_tick,e.tick,mirror_side,mirror_pending])
			mirror_side=mirror_pending
			mirror_pending=0
		for fx: Dictionary in e.effects:
			if fx.get("source") == "current": pushes += 1
			if fx.get("source") == "lamp": lamps += 1
			if fx.kind in ["move","push"]: impact_cells[fx.unit]=fx.to
			if fx.kind=="faint": impact_cells.erase(fx.unit)
			if fx.kind=="mirror_guarded":
				if not must(int(fx.unit)==mirror_target and impact_cells.has(e.actor) and impact_cells.has(fx.unit) and signi(int(impact_cells[e.actor])%5-int(impact_cells[fx.unit])%5)==mirror_side and int(fx.to)==Fx.mul(int(fx.from),650) and fx.amount==fx.from-fx.to,"guard reduces fixedpoint by35 percent only guarded world side"): return {}
				mirror_guards.append({"tick":e.tick,"attacker":e.actor,"from_milli":fx.from,"to_milli":fx.to,"side":mirror_side,"attacker_cell":impact_cells[e.actor],"guard_cell":impact_cells[fx.unit]})
			if not must(fx.kind not in ["move","push"] or int(fx.to) not in b.stage.get("blocked_cells",[]),"no move into blocked cell"): return {}
		if e.kind=="gust_warn":
			var effect: Dictionary = e.effects[0]
			if not must(effect.kind=="gust_index" and effect.from==-1 and not pending_gust.has(e.actor),"single gust warning lock"): return {}
			pending_gust[e.actor] = {"index":int(effect.to),"tick":int(e.tick)}
		if e.kind=="gust_release":
			var effect: Dictionary = e.effects[0]
			if not must(pending_gust.has(e.actor) and pending_gust[e.actor].index==effect.from and pending_gust[e.actor].tick<e.tick and effect.to==-1,"gust releases previously signaled row"): return {}
			var pattern: Dictionary = b.stage.gust_pattern[int(effect.from)]
			var moved: Array = []
			var hit: Array = []
			for fx: Dictionary in e.effects:
				if n in [67,68] and not must(fx.kind not in ["damage","faint"],"regular gust does not inflict direct damage"): return {}
				if fx.kind=="damage" and int(fx.amount)>0:
					if not must(occupied.has(fx.unit) and floori(float(occupied[fx.unit])/5)==int(pattern.row),"gust strike damage only on warned row"): return {}
					hit.append([fx.unit,occupied[fx.unit],fx.amount])
				if fx.get("source")=="gust":
					if not must(occupied.has(fx.unit) and occupied[fx.unit]==fx.from and not occupied.values().has(fx.to),"gust snapshot destination originally unoccupied"): return {}
					if not must(floori(float(fx.from)/5)==int(pattern.row) and floori(float(fx.to)/5)==int(pattern.row) and fx.to-fx.from==pattern.direction,"gust moves exactly one cell in warned direction"): return {}
					moved.append([fx.unit,fx.from,fx.to])
			gust_releases.append({"warn_tick":pending_gust[e.actor].tick,"release_tick":e.tick,"row":pattern.row,"direction":pattern.direction,"moves":moved,"hits":hit})
			pending_gust.erase(e.actor)
		if "warn" in String(e.kind) or "cable" in String(e.kind) or "gust" in String(e.kind) or "mirror" in String(e.kind) or "magnet" in String(e.kind):
			special[e.kind] = special.get(e.kind,0)+1
		# Reconstruct pre-action occupancy for the next warning/release proof.
		for fx: Dictionary in e.effects:
			if fx.kind in ["move","push"]: occupied[fx.unit] = fx.to
			if fx.kind=="faint": occupied.erase(fx.unit)
	var result := b.sim.result()
	var won: bool = result.outcome == "won"
	var p: Dictionary = app.player.state
	var delta := [p.rice-before.rice, p.stone-before.stone]
	var expected := [0,0]
	if won:
		if replay:
			var old_count := 0
			for row: Dictionary in before.days:
				if row.day == before.day: old_count = int(row.replays)
			if old_count < int(GameData.economy().replay.per_day):
				expected=[Progression._mul(100+20*n,300), 3]
		else:
			expected=[100+20*n,10]
	if not must(delta == expected, "exact first/replay rice/stone"): return {}
	var shards_delta: Dictionary = {}
	var expected_shards: Dictionary = before.shards.duplicate(true)
	if won and not replay and n==70:
		shards_delta[before.focus] = 10
		shards_delta["vang"] = int(shards_delta.get("vang",0)) + 15
		for id: String in shards_delta: expected_shards[id] = int(expected_shards.get(id,0)) + int(shards_delta[id])
	if not must(p.shards==expected_shards,"exact milestone shards and no duplicate"): return {}
	if n==70 and won:
		if not must(not app._pending.is_empty() and app._pending[-1].reward.get("shards",{})==shards_delta,"result receipt coalesces milestone shards"): return {}
	for key: String in ["bag","dogs","team","slots","coins","treats","focus"]:
		if not must(p[key]==before[key], "no hidden reward/power change: "+key): return {}
	if not must(p.claimed == (n if (won or replay) else n-1), "claim or loss ordering"): return {}
	b.result_panel.list_button.pressed.emit()
	await frames()
	var loaded: Dictionary = SaveStore.new(dir).load_state()
	if not must(loaded.player == p, "disk recovery of earned result"): return {}
	var levels: Array = team.map(func(id: String) -> int: return p.dogs[id].level)
	print(("Z-R " if n<=63 else ("Z-U " if n<=66 else ("Z-N " if n<=69 else ("Z-W " if n<=72 else "Z-O ")))), JSON.stringify({"stage":n,"formation":cells,"team":team,"levels":levels,"speed":SPEEDS[slot%SPEEDS.size()],"outcome":result.outcome,"reason":result.reason,"ticks":result.ticks,"left":result.units_left,"current_moves":pushes,"lamp_moves":lamps,"warning_events":special,"substitution":replacement,"lamp_comparison":lamp_comparison,"gust_comparison":gust_comparison,"gust_releases":gust_releases,"mirror_comparison":mirror_comparison,"mirror_rotations":mirror_rotations,"mirror_guards":mirror_guards,"magnet_comparison":magnet_comparison,"magnet_releases":magnet_releases,"conceal_comparison":conceal_comparison,"save_version":loaded.version,"replay":replay,"focus":p.focus,"shards_delta":shards_delta,"preview":preview,"rice_delta":delta[0],"stone_delta":delta[1],"claimed":p.claimed,"source_sha256":FileAccess.get_sha256(source)}))
	app.free()
	app=null
	return {"won":won,"path":dir.path_join(SaveStore.MAIN),"ticks":result.ticks,"left":result.units_left,"pushes":pushes}

# Independent clone of first earned win73. Never carry daily rewards forward.
func check_fresh_daily_cap(source: String) -> bool:
	var dir := "user://qa_daily73_"+str(Time.get_ticks_usec())
	if not must(DirAccess.make_dir_absolute(dir)==OK,"isolated daily directory"):return false
	owned_dirs.append(dir)
	if not must(DirAccess.copy_absolute(source,dir.path_join(SaveStore.MAIN))==OK,"copy daily fixture"):return false
	var save := SaveStore.new(dir).load_state()
	var day: String = Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(String(save.player.day)+"T00:00:00")+86400)
	app=preload("res://ui/main.tscn").instantiate()
	app.save_directory=dir
	app.today=func()->String:return day
	app.playtest_enabled=false
	root.add_child(app)
	await frames()
	if not must(app.player.state.claimed==73 and app.player.state.day==day,"daily fresh day on earned73"): return false
	app.go("daily")
	await frames()
	var before: Dictionary=app.player.state.duplicate(true)
	var ledger: Dictionary=app.player.daily_status()
	if not must(ledger.split and not ledger.chest and ledger.basis==0 and not app.screen.chest_button.disabled,"unclaimed fresh split ledger"):return false
	app.screen.chest_button.pressed.emit()
	await frames()
	var after: Dictionary=app.player.state
	var paid: Dictionary=app.player.daily_status()
	if not must(after.rice-before.rice==2600 and after.stone-before.stone==60 and int(after.shards.get(before.focus,0))-int(before.shards.get(before.focus,0))==8 and paid.basis==60 and paid.chest,"real fresh chest capped to basis60"):return false
	if not must(app.screen.chest_button.disabled and SaveStore.new(dir).load_state().player==after,"daily chest persisted one time"):return false
	print("ORBIT_DAILY",JSON.stringify({"source":FileAccess.get_sha256(source),"claimed":73,"basis":paid.basis,"rice_delta":after.rice-before.rice,"stone_delta":after.stone-before.stone,"focus_shards":8}))
	app.free()
	app=null
	return true


func _run() -> void:
	old_volume = Sfx.volume
	Sfx.volume = 0
	var first_stage := 61
	var last_stage := 61
	var keep63 := false
	var keep66 := false
	var keep69 := false
	var keep70 := false
	var keep72 := false
	var keep75 := false
	var check_replay_stage := 0
	var all_zn_layouts := false
	var both_focus70 := false
	var replay_cap70 := false
	var all_zw_layouts := false
	var all_zo_layouts := false
	var daily73 := false
	var try_alternates := false
	var rear65 := false
	var alternative_squad66 := false
	var edge_neighbors66 := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--end="): last_stage = int(arg.get_slice("=",1))
		if arg == "--from63": first_stage = 64; last_stage = maxi(last_stage,64)
		if arg == "--from66": first_stage = 67; last_stage = maxi(last_stage,67)
		if arg == "--from69": first_stage = 70; last_stage = maxi(last_stage,70)
		if arg == "--from72": first_stage = 73; last_stage = maxi(last_stage,73)
		if arg == "--keep-earned66": keep66 = true
		if arg == "--keep-earned69": keep69 = true
		if arg == "--keep-earned70": keep70 = true
		if arg == "--keep-earned72": keep72 = true
		if arg == "--keep-earned75": keep75 = true
		if arg == "--keep-earned63": keep63 = true
		if arg == "--check-replay64": check_replay_stage = 64
		if arg == "--check-replay67": check_replay_stage = 67
		if arg == "--check-replay70": check_replay_stage = 70
		if arg == "--check-replay73": check_replay_stage = 73
		if arg == "--check-both-focus70": both_focus70 = true
		if arg == "--check-replay-cap70": replay_cap70 = true
		if arg == "--all-zw-layouts": all_zw_layouts = true
		if arg == "--all-zo-layouts": all_zo_layouts = true
		if arg == "--check-daily73": daily73=true
		if arg == "--all-zn-layouts": all_zn_layouts = true
		if arg == "--try-alternates": try_alternates = true
		if arg == "--extra-rear65": rear65 = true
		if arg == "--test-owned-squads66": alternative_squad66 = true
		if arg == "--edge-neighbors66": edge_neighbors66 = true
	var original := SOURCE if first_stage==61 else (SOURCE63 if first_stage==64 else (SOURCE66 if first_stage==67 else (SOURCE69 if first_stage==70 else SOURCE72)))
	var source := original
	if must(last_stage >= first_stage and last_stage <= 75 and GameData.stage_count()>=last_stage, "bounded sample endpoint") and must(FileAccess.file_exists(source), "missing isolated earned fixture"):
		var hash0 := FileAccess.get_sha256(original)
		for n in range(first_stage,last_stage+1):
			var next_source := ""
			var winning_slot := -1
			for j in LAYOUTS.size():
				var result := await play(n,j,source)
				if failed: break
				# Predetermined order, no favorable stats/loot shopping between stages.
				if result.won and next_source.is_empty(): next_source = result.path; winning_slot=j
			if not failed and n==65 and rear65:
				# Separate rear-rank formation to see whether the lamp changes paths before cọc.
				var result := await play(n,LAYOUTS.size()+ALTERNATE_LAYOUTS.size()-1,source)
				if not failed and result.won and next_source.is_empty():
					next_source=result.path
					winning_slot=LAYOUTS.size()+ALTERNATE_LAYOUTS.size()-1
			if not failed and next_source.is_empty() and try_alternates and not ((all_zn_layouts and n>=67) or (all_zw_layouts and n>=70) or (all_zo_layouts and n>=73)):
				for j in range(LAYOUTS.size(),LAYOUTS.size()+ALTERNATE_LAYOUTS.size()):
					var result := await play(n,j,source)
					if failed: break
					if result.won: next_source = result.path; winning_slot=j; break
			if ((all_zn_layouts and n>=67) or (all_zw_layouts and n>=70) or (all_zo_layouts and n>=73)) and not failed:
				for j in range(LAYOUTS.size(),LAYOUTS.size()+ALTERNATE_LAYOUTS.size()+EDGE_LAYOUTS.size()):
					var result := await play(n,j,source)
					if failed: break
					if result.won and next_source.is_empty(): next_source=result.path; winning_slot=j
			if edge_neighbors66 and n==66 and not failed:
				for j in range(LAYOUTS.size()+ALTERNATE_LAYOUTS.size(),LAYOUTS.size()+ALTERNATE_LAYOUTS.size()+EDGE_LAYOUTS.size()):
					var result := await play(n,j,source)
					if failed: break
					if result.won and next_source.is_empty(): next_source=result.path; winning_slot=j
			if alternative_squad66 and n==66 and not failed:
				# Optional: try existing lower-level reserves; not used to amend the earned source.
				for replacement: Array in [["lap","xu"],["muc","bong"]]:
					for j in [0,LAYOUTS.size()+4]:
						var result := await play(n,j,source,false,replacement)
						if failed: break
						if result.won and next_source.is_empty(): next_source=result.path; winning_slot=j
					if failed: break
			if failed or not must(not next_source.is_empty(), "all tested pre-declared formations lose stage %d" % n): break
			if n==70 and both_focus70:
				# Repeat winning layout from the exact pre-win bytes, switch focus only.
				var vang_win := await play(n,winning_slot,source,false,[],"vang")
				if failed or not must(vang_win.won,"Vàng focus does not alter battle result"): break
				var vang_replay := await play(n,winning_slot,vang_win.path,true)
				if failed or not must(vang_replay.won,"Vàng focus replay keeps zero shard award"): break
			source=next_source
			if n==73 and daily73 and not await check_fresh_daily_cap(source):break
			if n==70 and keep70:
				if must(not FileAccess.file_exists(SOURCE70),"refuse overwrite earned70 fixture") and must(DirAccess.make_dir_recursive_absolute(SOURCE70.get_base_dir())==OK,"fixture output directory") and must(DirAccess.copy_absolute(source,SOURCE70)==OK,"freeze actual first stage70 win"):
					print("EARNED_FIXTURE claimed=70 sha256=",FileAccess.get_sha256(SOURCE70))
			if n==check_replay_stage or (n==70 and replay_cap70):
				var rerun := await play(n,winning_slot,source,true)
				if failed or not must(rerun.won,"retained winning formation must win replay"): break
				if n==70 and replay_cap70:
					for j in range(2,12):
						rerun = await play(n,winning_slot,rerun.path,true)
						if failed or not must(rerun.won,"same formation wins each replay even when cap reached"): break
		must(hash0==FileAccess.get_sha256(original),"original source save untouched")
		if not failed and keep63:
			if must(last_stage==63, "keep63 only for exact stage63") and must(not FileAccess.file_exists(SOURCE63), "refuse overwrite earned fixture") and must(DirAccess.make_dir_recursive_absolute(SOURCE63.get_base_dir())==OK, "fixture output directory") and must(DirAccess.copy_absolute(source,SOURCE63)==OK, "freeze actual stage63 win"):
				print("EARNED_FIXTURE claimed=63 sha256=",FileAccess.get_sha256(SOURCE63))
		if not failed and keep66:
			if must(last_stage==66, "keep66 only for exact stage66") and must(not FileAccess.file_exists(SOURCE66), "refuse overwrite earned fixture") and must(DirAccess.make_dir_recursive_absolute(SOURCE66.get_base_dir())==OK, "fixture output directory") and must(DirAccess.copy_absolute(source,SOURCE66)==OK, "freeze actual stage66 win"):
				print("EARNED_FIXTURE claimed=66 sha256=",FileAccess.get_sha256(SOURCE66))
		if not failed and keep69:
			if must(last_stage==69, "keep69 only for exact stage69") and must(not FileAccess.file_exists(SOURCE69), "refuse overwrite earned fixture") and must(DirAccess.make_dir_recursive_absolute(SOURCE69.get_base_dir())==OK, "fixture output directory") and must(DirAccess.copy_absolute(source,SOURCE69)==OK, "freeze actual stage69 win"):
				print("EARNED_FIXTURE claimed=69 sha256=",FileAccess.get_sha256(SOURCE69))
		if not failed and keep72:
			if must(last_stage==72,"keep72 only for exact stage72") and must(not FileAccess.file_exists(SOURCE72),"refuse overwrite earned fixture") and must(DirAccess.make_dir_recursive_absolute(SOURCE72.get_base_dir())==OK,"fixture output directory") and must(DirAccess.copy_absolute(source,SOURCE72)==OK,"freeze actual stage72 win"):
				print("EARNED_FIXTURE claimed=72 sha256=",FileAccess.get_sha256(SOURCE72))
		if not failed and keep75:
			if must(last_stage==75,"keep75 only for exact stage75") and must(not FileAccess.file_exists(SOURCE75),"refuse overwrite earned fixture") and must(DirAccess.make_dir_recursive_absolute(SOURCE75.get_base_dir())==OK,"fixture output directory") and must(DirAccess.copy_absolute(source,SOURCE75)==OK,"freeze actual stage75 win"):
				print("EARNED_FIXTURE claimed=75 sha256=",FileAccess.get_sha256(SOURCE75))
	if is_instance_valid(app): app.free()
	Sfx.volume=old_volume
	for dir: String in owned_dirs:
		for file: String in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(file))
		DirAccess.remove_absolute(dir)
	print(("Z-R " if first_stage<=63 else ("Z-U " if first_stage<=66 else ("Z-N " if first_stage<=69 else ("Z-W " if first_stage<=72 else "Z-O ")))), "FAIL" if failed else "PASS", " through ", last_stage)
	for i in 30: await process_frame
	quit(1 if failed else 0)
