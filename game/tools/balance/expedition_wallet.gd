extends SceneTree
## Balance-only progression probe using historical M90 save copies in memory.
## Only actual wins credit exactly the first-clear quote, once; this is not the
## production settlement API or persistence proof. Real Player methods buy upgrades.
## No save is written, no synthetic funds, no campaign replay, no farm.
const END_WAVE := 60


func _initialize() -> void:
	var paths := OS.get_cmdline_user_args()
	if paths.is_empty():
		quit(1)
		return
	for path: String in paths:
		var store := SaveStore.new(path)
		var saved := store.load_state()
		if saved.player.claimed!=90:
			printerr("expected earned M90 fixture")
			quit(1)
			return
		_probe(saved,path.get_file())
	quit()


func _battle(stage: Dictionary, player: Player, alternatives: Array) -> Dictionary:
	var squad := player.tower_squad()
	for raw: Array in alternatives:
		var placement: Array[int] = []
		placement.assign(raw.slice(0,squad.size()))
		var sim := DogBattle.create(stage,placement,squad,stage.foe_pm)
		if sim==null: return {}
		sim.record_events=false
		var r := sim.run()
		if r.outcome=="won": return {"formation":placement,"result":r}
	return {}


func _wallet(player: Player) -> Dictionary:
	return {"rice":player.state.rice,"stone":player.state.stone,"stars":player.state.shards.duplicate(true),
		"levels":player.state.team.map(func(id:String)->int:return player.state.dogs[id].level),
		"slots":player.state.slots.duplicate(true)}


func _spend(player: Player) -> Array:
	var ops := []
	# Prioritise shared attack slots, then buy lowest affordable levels for each dog.
	for slot: String in ["collar","band","vest","paws"]:
		while true:
			var cost := Progression.slot_cost(player.state.slots[slot])
			var before: int = player.state.stone
			if not player.slot_up(slot).ok: break
			assert(before-player.state.stone==cost)
			ops.append({"kind":"slot","id":slot,"new":player.state.slots[slot],"spent":cost})
	for id: String in player.state.team:
		while true:
			var cost := Progression.star_cost(player.state.dogs[id].star)
			if not player.star_up(id).ok: break
			ops.append({"kind":"star","id":id,"new":player.state.dogs[id].star,"spent":cost})
	while true:
		var ranked: Array = player.state.team.duplicate()
		ranked.sort_custom(func(a:String,b:String)->bool:return player.state.dogs[a].level<player.state.dogs[b].level if player.state.dogs[a].level!=player.state.dogs[b].level else a<b)
		var did := false
		for id: String in ranked:
			var before: int = player.state.rice
			var cost := Progression.level_cost(player.state.dogs[id].level)
			if player.level_up(id).ok:
				assert(before-player.state.rice==cost)
				ops.append({"kind":"level","id":id,"new":player.state.dogs[id].level,"spent":cost})
				did=true
				break
		if not did: break
	return ops


func _probe(saved: Dictionary, label: String) -> void:
	var player := Player.new(saved.player.duplicate(true))
	var options := [saved.formation, [17,16,18,25,29], [16,18,19,25,27], [17,18,15,24,26]]
	var first_wall := 0
	var last_clear := 0
	var rows := []
	var opening := _wallet(player)
	var total_credit := {"rice":0,"stone":0}
	var spent := {"rice":0,"stone":0}
	for wave: int in range(1, END_WAVE+1):
		var s := Expedition.stage(Expedition.SEED,wave)
		var attempt := _battle(s,player,options)
		var before := _wallet(player)
		var upgrades := []
		if attempt.is_empty():
			if first_wall==0: first_wall=wave
			upgrades=_spend(player)
			for op: Dictionary in upgrades:
				if op.kind=="level": spent.rice+=op.spent
				if op.kind=="slot": spent.stone+=op.spent
			attempt=_battle(s,player,options)
		if attempt.is_empty():
			rows.append({"wave":wave,"outcome":"lost-no-affordable-upgrade-wins","opening":before,"upgrades":upgrades,"remaining":_wallet(player)})
			break
		var quote := Expedition.reward(wave)
		assert(last_clear+1==wave and attempt.result.outcome=="won")
		player.state.rice+=quote.rice
		player.state.stone+=quote.stone
		total_credit.rice+=quote.rice
		total_credit.stone+=quote.stone
		last_clear=wave
		rows.append({"wave":wave,"outcome":"won","ticks":attempt.result.ticks,"survivors":attempt.result.units_left,"formation":attempt.formation,
			"opening":before,"upgrades":upgrades,"actual_win_quote":quote,"remaining":_wallet(player)})
	var ending := _wallet(player)
	assert(opening.rice+total_credit.rice-spent.rice==ending.rice)
	assert(opening.stone+total_credit.stone-spent.stone==ending.stone)
	print(JSON.stringify({"fixture":label,"opening":opening,"first_wall":first_wall,"last_clear":last_clear,"first_unresolved":last_clear+1 if last_clear<END_WAVE else 0,
		"credit":total_credit,"spent":spent,"ending":ending,"rows":rows,"campaign_fallback_readonly_probe":_campaign_fallback(player, options)}))

## Existing ordinary replay remains a recovery path after the budget-only wall.
## Work on a separate in-memory copy, one real M69 victory, no ledger changes to
## the first-clear-only expedition probe above.
func _campaign_fallback(from: Player, alternatives: Array) -> Dictionary:
	var fixture_day: String = from.state.day
	var copy := Player.new(from.state.duplicate(true),func()->String:return fixture_day)
	var previous := copy.state.duplicate(true)
	var squad := copy.squad_for_stage(69)
	var encounter := Progression.stage_for_battle(69)
	var pm := Progression.foe_pm(69)
	for raw: Array in alternatives:
		var cells: Array[int] = []
		cells.assign(raw.slice(0,squad.size()))
		var b := DogBattle.create(encounter,cells,squad,pm)
		if b==null: continue
		b.record_events=false
		var result := b.run()
		if result.outcome!="won": continue
		var receipt := copy.replay_reward(69)
		var rice_delta: int = copy.state.rice-previous.rice
		var stone_delta: int = copy.state.stone-previous.stone
		assert(receipt.ok and rice_delta==444 and stone_delta==3)
		return {"outcome":"won","ticks":result.ticks,"rice":rice_delta,"stone":stone_delta,"cap_per_day":GameData.economy().replay.per_day}
	return {"outcome":"not-won-in-sampled-formations"}
