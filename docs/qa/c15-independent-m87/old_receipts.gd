extends SceneTree
var fail:=0
func ck(cond:bool,what:String)->void:
	if not cond:fail+=1;printerr("FAIL ",what)
func _init()->void:
	var d:=OS.get_environment("OD_ADVISOR_SAVE")
	ck(not d.is_empty(),"save location")
	var store:=SaveStore.new(d)
	var world:=store.load_state()
	var p:=Player.new(world.player,func():return "2026-12-28")
	var report:Array=[]
	for n in range(1,41):
		ck(p.claim_stage(n).ok,"fixture receipt %d"%n)
	p.state.team=["milo","vang","muc","bap","lap"]
	for id:String in p.state.team:
		p.state.dogs[id].level=60;p.state.dogs[id].star=5
	p.state.focus="vang"
	ck(store.save_state(world)==OK,"fixture save")
	for n in range(41,53):
		var row:=Progression.stage_for_battle(n)
		var team:=p.squad_for_stage(n)
		var cells:=SaveStore.DEFAULT_FORMATION.duplicate()
		var fight:=DogBattle.create(row,cells,team,Progression.foe_pm(n))
		var result:=fight.run()
		ck(result.outcome=="won","actual fixture battle "+str(n))
		if result.outcome!="won": continue
		var receipt:=p.claim_stage(n,fight)
		ck(receipt.ok and receipt.reward.rice==100+n*20 and receipt.reward.stone==10,"receipt "+str(n))
		ck(not p.claim_stage(n,fight).ok,"double first clear "+str(n))
		var old:=p.state.duplicate(true)
		var replay:=p.replay_reward(n)
		var eligible:=n<51
		ck(replay.ok==eligible,"replay cap "+str(n))
		if eligible:ck(replay.reward.rice==int((100+n*20)*0.3) and replay.reward.stone==3,"replay payout")
		else:ck(replay.reason=="cap" and p.state==old,"exhausted payment unchanged")
		ck(store.save_state(world)==OK,"post receipts save")
		var s:=SaveStore.new(d);var loaded:=s.load_state()
		ck(s.last_load_status=="ok" and loaded.player==p.state,"canonical cold reopen "+str(n))
		report.append([n,fight.tick,receipt,replay,FileAccess.get_sha256(d.path_join(SaveStore.MAIN)),FileAccess.get_sha256(d.path_join(SaveStore.BACKUP)),JSON.stringify(loaded.player).sha256_text()])
	var b:=FileAccess.open(OS.get_environment("OD_ADVISOR_RECEIPTS"),FileAccess.WRITE)
	b.store_string(JSON.stringify(report));b.close()
	print("ADVISOR_RECEIPTS count=",report.size()," final_claimed=",p.state.claimed," digest=",JSON.stringify(report).sha256_text()," failures=",fail)
	quit(1 if fail else 0)
