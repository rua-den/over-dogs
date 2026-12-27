extends SceneTree
## QA fixture, never touches a user's data. Artificial frontier via old canonical claims/spending.
const Pacing:=preload("res://tools/balance/pacing.gd")
const DAY:="2026-12-27"
func _init()->void:
	quit(0 if build() else 1)
func build()->bool:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or not str(args[0]).begins_with("/tmp/overdogs-c13-qa-frontier"):return false
	var st:=SaveStore.default_state();var p:=Player.new(st.player,func()->String:return DAY)
	p.set_dog_name("Vàng");p.see("fed");p.state.sound=false;p.state.imported=true;p.claim_daily()
	for n in range(1,78):
		Pacing.spend(p,{})
		if not p.claim_stage(n).ok:return false
		if n==60:p.see("epilogue:vet-sang-sau-gieng-co")
	Pacing.spend(p,{})
	for id:String in p.unseen_stories():p.see("story:"+id)
	var stage:=Progression.stage_for_battle(78)
	var scale:=Progression.foe_pm(78)
	var dogs:=p.squad_for_stage(78)
	var rng:=RandomNumberGenerator.new();rng.seed=780082
	var form:Array[int]=[22,16,18,25,29]
	var found:=false
	for index in range(1501):
		var b:=DogBattle.create(stage,form,dogs,scale)
		if not b:return false
		b.record_events=false
		b.run()
		if b.outcome=="won":
			print("REAL_M78_PREFLIGHT ticks=",b.tick," cells=",form," squads=",p.state.team," sampled=",index+1," foe_pm=",scale)
			found=true;break
		var pile:=range(15,30);form.clear()
		for j in dogs.size():form.append(pile.pop_at(rng.randi_range(0,pile.size()-1)))
	if not found:printerr("NO_WIN_WITH_UNBOOSTED_PROFILE");return false
	st.formation=form;st.speed=4
	var store:=SaveStore.new(args[0])
	if store.save_state(st)!=OK:return false
	var disk:=SaveStore.new(args[0]);var reload:=disk.load_state()
	if disk.last_load_status!="ok" or reload.version!=5 or reload.player.claimed!=77 or reload.player.dogs.has("dom"):return false
	print("OLD_BASELINE_SAVE v=",reload.version," claimed=",reload.player.claimed," seen78=",p.unseen_epilogues().size()," file_sha256=",FileAccess.get_sha256(str(args[0]).path_join("save.json")))
	return true
