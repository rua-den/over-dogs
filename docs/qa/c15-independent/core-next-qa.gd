extends SceneTree
## Independent interim core-only route on real candidate GameData + DogBattle +
## Player + SaveStore. Actual natural bouts, no UI claim. Exact old M86 fixture.
const DAY:="2026-12-27"
const DEFAULT:=[22,16,18,25,29]
var checks:int=0
var failures:int=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("CORE_FAIL ",label)
	return ok
func fight(p:Player,n:int)->DogBattle:
	var f:Array[int]=[];f.assign(DEFAULT)
	var s:=p.restoration_squad(n,p.state.team)
	var sim:=DogBattle.create(Progression.stage_for_battle(n),f,s,Progression.foe_pm(n))
	if sim!=null:sim.run()
	return sim
func run()->void:
	var a:=OS.get_cmdline_user_args()
	if a.size()!=2 or not a[1].begins_with("/tmp/overdogs-c15-qa-core-") or FileAccess.get_sha256(a[0])!="1d94dab240209ab1a690cb61f8e6741df42903aa17593ccdb28e5236023bcd4a":quit(2);return
	var out:String=a[1];DirAccess.make_dir_recursive_absolute(out)
	if DirAccess.copy_absolute(a[0],out.path_join(SaveStore.MAIN))!=OK:quit(2);return
	var store:=SaveStore.new(out);var state:=store.load_state();var p:=Player.new(state.player,func()->String:return DAY)
	if not ck(GameData.stage_count()==90 and p.state.claimed==86 and p.frontier_story_pending() and p.max_open_stage()==86,"old unread gate exact"):quit(1);return
	var before:=var_to_bytes(p.state)
	var locked:=fight(p,87)
	if not ck(locked!=null and locked.outcome=="won","actual detached natural 87 terminal while gate closed"):quit(1);return
	ck(not p.claim_stage(87,locked).ok and not locked.supply_receipt_consumed() and var_to_bytes(p.state)==before,"gate refuses genuine locked terminal proof before ack")
	p.see("epilogue:vuon-den-sang")
	ck(p.max_open_stage()==87 and not p.frontier_story_pending(),"old unchanged story ack opens next")
	ck(store.save_state(state)==OK,"exact old acknowledged state saved")
	ck(DirAccess.copy_absolute(out.path_join(SaveStore.MAIN),out.path_join("before-87.json"))==OK,"actual prior receipt before launch")
	var prior:DogBattle
	for n:int in range(87,91):
		var old:=var_to_bytes(p.state)
		ck(not p.claim_stage(n).ok and var_to_bytes(p.state)==old,"missing proof rejected")
		if prior!=null:ck(not p.claim_stage(n,prior).ok and var_to_bytes(p.state)==old,"stale consumed prior different stage rejected")
		var sim:=fight(p,n)
		if not ck(sim!=null and sim.outcome=="won" and sim.restoration_finished() and sim.result().supply.intact>=2,"real actual natural old-team C15 victory M"+str(n)):quit(1);return
		var rice:int=p.state.rice;var stone:int=p.state.stone
		var dogs:Dictionary=p.state.dogs.duplicate(true);var team:Array=p.state.team.duplicate()
		var shards:Dictionary=p.state.shards.duplicate(true)
		var rr:=p.claim_stage(n,sim)
		ck(rr.ok and sim.supply_receipt_consumed() and p.state.claimed==n and p.state.rice-rice==100+n*20 and p.state.stone-stone==10,"actual one-shot first clear exact grant")
		if n==90:
			shards[p.state.focus]=int(shards.get(p.state.focus,0))+10
			shards["vang"]=int(shards.get("vang",0))+15
		ck(p.state.dogs==dogs and p.state.team==team and p.state.shards==shards,"no new dog or gear, exact shard grant")
		var paid:=var_to_bytes(p.state)
		ck(not p.claim_stage(n,sim).ok and not p.replay_reward(n,sim).ok and not p.replay_reward(n).ok and var_to_bytes(p.state)==paid,"duplicate/stale or absent proof no mutation")
		p.note_daily_fight(DAY,sim);p.meal_fought();state.battles=int(state.battles)+1
		state.formation=DEFAULT.duplicate()
		ck(store.save_state(state)==OK,"actual first-earned SaveStore commit")
		ck(DirAccess.copy_absolute(out.path_join(SaveStore.MAIN),out.path_join("after-%d.json"%n))==OK,"copy actual receipt")
		prior=sim
		print("CORE_M",n," ticks=",sim.tick," intact=",sim.result().supply.intact," reward=",rr.reward," save_sha=",FileAccess.get_sha256(out.path_join("save.json")))
	ck(not p.state.seen.has("epilogue:bua-com-chung") and p.state.claimed==90,"earned new ending not pre-acknowledged")
	var cold:=SaveStore.new(out)
	ck(cold.load_state()==state and cold.last_load_status=="ok","actual cold entire profile state equality")
	print("%s C15_INDEPENDENT_CORE %d/%d no actual UI claim"%["PASS" if failures==0 else "FAIL",checks-failures,checks])
	quit(0 if failures==0 else 1)
