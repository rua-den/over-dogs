extends SceneTree
## Native canonical progression/receipts; no hand-crafted battle outcomes or fake rewards.
var checks := 0
var failures := 0
var save_dir := "user://c13-frontier-%d" % OS.get_process_id()

func ck(test: bool, name: String) -> void:
	checks += 1
	if not test:
		failures += 1
		printerr("FAIL C13: ",name)

func _init() -> void:
	var store := SaveStore.new(save_dir)
	var state := SaveStore.default_state()
	var p := Player.new(state.player)
	for n in range(1,79):
		ck(p.claim_stage(n).ok,"earned existing stage %d"%n)
		if n == 60:
			ck(p.frontier_story_pending() and p.max_open_stage()==60,"original sixty gate")
			p.see("epilogue:vet-sang-sau-gieng-co")
	ck(GameData.validate().is_empty(),"whole authored catalog validates")
	ck(GameData.stage_count()==91 and GameData.stage(82).chapter==13 and GameData.stage(83).chapter==14 and GameData.stage(91).has("gate_routes"),"finite, append-only garden and restoration catalog")
	ck(p.frontier_story_pending() and p.max_open_stage()==78 and p.claim_stage(79).reason=="epilogue_pending","no shortcut before 78 ending")
	ck(store.save_state(state)==OK,"persist unread ending")
	var root_ui := preload("res://ui/main.tscn").instantiate()
	root_ui.player = p
	p.see("epilogue:trai-dat-an-toan")
	root_ui.unsaved = "unsaved"
	ck(root_ui.max_open_stage()==78 and p.max_open_stage()==79,"in-memory acknowledgement alone cannot start stage79")
	root_ui.unsaved = ""
	ck(root_ui.max_open_stage()==79 and store.save_state(state)==OK,"saved ack unlocks 79")
	root_ui.free()
	p.state.team=["milo","vang","bap","muc","lap"]
	for id: String in p.state.team: p.state.dogs[id]={"level":50,"star":2,"gear":{}}
	var form: Array[int]=[22,15,19,20,24]
	var untouched := p.state.duplicate(true)
	ck(not p.claim_stage(79).ok and p.state==untouched,"no new grant from stage integer alone")
	for n: int in range(79,83):
		var stage := Progression.stage_for_battle(n)
		var units := p.squad_for_stage(n)
		var pm := Progression.foe_pm(n)
		var active := DogBattle.create(stage,form,units,pm)
		ck(active != null and not p.claim_stage(n,active).ok,"no receipt from unplayed valid stage")
		if n>=80:
			var off: Array[int]=[21,15,19,20,24]
			var original_stage := stage.duplicate(true)
			var original_units := units.duplicate(true)
			var view := DogBattle.setup_view(stage,off,units,pm)
			ck(view!=null and view.relay_carrier==-1 and view.units.size()==units.size()+stage.foes.size(),"editable off-marker preview with actual units")
			var settled_preview := view.run()
			view.step()
			ck(settled_preview.outcome=="preview" and settled_preview.reason=="setup_only" and view.tick==0 and view.events.is_empty() and not p.claim_stage(n,view).ok,"preview cannot tick, win or claim")
			var guest := units.duplicate(true)
			guest[0].loaned=true
			view=DogBattle.setup_view(stage,form,guest,pm)
			ck(view!=null and view.relay_carrier==-1 and DogBattle.check(stage,form,guest,pm)!="","guest preview allowed, actual run disallowed")
			ck(stage==original_stage and units==original_units and DogBattle.check(stage,form,units,pm)=="","original squad unchanged; actual start restored")
		var terminal := active.run()
		print("C13 real M",n," pm=",pm," ",terminal.reason," @",terminal.ticks," roster=",p.state.team)
		ck(terminal.outcome=="won","five old dogs can clear actual M%d"%n)
		var wrong := DogBattle.create(stage,form,units,1)
		wrong.run()
		ck(not p.claim_stage(n,wrong).ok,"wrong scale cannot pay")
		var changed := units.duplicate(true)
		changed[0].hp+=1
		wrong=DogBattle.create(stage,form,changed,pm)
		wrong.run()
		ck(not p.claim_stage(n,wrong).ok,"altered roster stats cannot pay")
		var genuine := p.claim_stage(n,active)
		ck(genuine.ok and p.state.claimed==n,"earned first clear %d"%n)
		var paid := p.state.duplicate(true)
		ck(not p.claim_stage(n,active).ok and paid==p.state,"cannot duplicate receipt")
		ck(store.save_state(state)==OK and SaveStore.new(save_dir).load_state().player.claimed==n,"earned first clear survives fresh read")
	var subset := p.restoration_squad(82,["milo","vang"])
	ck(subset.size()==2 and p.restoration_squad(82,["vang","milo"]).is_empty() and p.restoration_squad(82,["milo","milo"]).is_empty(),"order, ownership, unique IDs")
	var solo := p.restoration_squad(82,["milo"])
	ck(solo.size()==1 and (solo[0].hp!=p.squad_for_stage(82)[0].hp or solo[0].power_m!=p.squad_for_stage(82)[0].power_m),"reserve bench does not lend synergy")
	var two: Array[int]=[22,19]
	var sim := DogBattle.create(Progression.stage_for_battle(82),two,subset,Progression.foe_pm(82))
	ck(p.restoration_attempt_matches(82,sim) and p.state.team==["milo","vang","bap","muc","lap"],"canonical subset accepted, saved team not changed")
	if failures==0: print("PASS test_c13_restoration_progress: ",checks)
	quit(1 if failures else 0)
