extends SceneTree
## Bounded, real DogBattle/Player/SaveStore route from immutable old M86 fixture.
## No UI claims; independent integration QA exercises actual MainScene.
const LossHint := preload("res://meta/loss_hint.gd")
const TODAY := "2026-12-27"
const FROZEN_FORMATION: Array[int] = [22,16,18,25,29]
var checks:=0
var fails:=0
func ck(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL C15 progression ",label)
	return ok

func fight(p: Player,n: int,form: Array[int]=FROZEN_FORMATION) -> DogBattle:
	var b:=DogBattle.create(Progression.stage_for_battle(n),form,p.restoration_squad(n,p.state.team),Progression.foe_pm(n))
	if b==null: return null
	b.run()
	return b

func run() -> void:
	var src:=ProjectSettings.globalize_path("res://").path_join("../docs/plans/evidence/frontiers/0")
	var original:=src.path_join("unread.json")
	var source_sha:=FileAccess.get_sha256(original)
	ck(source_sha=="1d94dab240209ab1a690cb61f8e6741df42903aa17593ccdb28e5236023bcd4a", "immutable old unread fixture SHA")
	var work:=OS.get_user_data_dir().path_join("c15-dev-progress-%d"%OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(work)
	ck(DirAccess.copy_absolute(original,work.path_join(SaveStore.MAIN))==OK, "copy exact old unread fixture")
	var store:=SaveStore.new(work)
	var world:=store.load_state()
	var p:=Player.new(world.player,func()->String:return TODAY)
	ck(store.last_load_status=="ok" and world.version==5 and p.state.claimed==86 and p.owns_dom(), "actual v5 M86 old save & 13-dog registry")
	ck(p.state.dogs.size()>=5 and GameData.DOG_IDS.size()==13, "no extra dogs")
	ck(FileAccess.get_sha256(work.path_join(SaveStore.MAIN))==source_sha, "old v5 load read-only")
	ck(p.frontier_story_pending() and p.max_open_stage()==86 and p.frontier_reason()=="Đọc đoạn kết Vườn đèn để mở Bữa cơm chung.", "unread old garden ending gates M87")
	var before:=p.state.duplicate(true)
	ck(p.claim_stage(87).reason=="epilogue_pending" and p.state==before,"unread new entry cannot pay")
	ck(GameData.stage_count()==91 and GameData.stage(91).has("gate_routes") and GameData.validate().is_empty(),"exact contiguous campaign")
	for n:int in range(87,91):
		ck(Progression.foe_pm(n)==[5855,6085,6278,6635][n-87],"exact selected actual stage PM")
	p.see("epilogue:vuon-den-sang")
	ck(p.max_open_stage()==87 and not p.frontier_story_pending(),"old read ending opens M87")
	ck(store.save_state(world)==OK,"save acknowledgement before new stage")
	ck(SaveStore.new(work).load_state().player==p.state,"cold acknowledged old profile")
	var source_hashes: Array[String]=[]
	for n:int in range(87,91):
		ck(p.max_open_stage()==n, "exact sequential frontier")
		var before_stage:=p.state.duplicate(true)
		ck(not p.claim_stage(n).ok and p.state==before_stage,"no proof no receipt")
		var b:=fight(p,n)
		if not ck(b!=null and b.outcome=="won" and b.result().supply.intact==3,"actual default no-upgrade clear M%d"%n): return
		ck(b.restoration_finished() and p.restoration_attempt_matches(n,b) and b.restoration_formation()==FROZEN_FORMATION and not b.supply_receipt_consumed(),"exact native launch and terminal proof")
		if n==87:
			var wrong:=Progression.stage_for_battle(n).duplicate(true)
			wrong.name="not canonical"
			var wrong_sim:=DogBattle.create(wrong,FROZEN_FORMATION,p.restoration_squad(n,p.state.team),Progression.foe_pm(n))
			wrong_sim.run()
			ck(not p.claim_stage(n,wrong_sim).ok and p.state==before_stage,"modified encounter cannot pay")
		var result:=b.result()
		var got:=p.claim_stage(n,b)
		var expected: Dictionary={"rice":100+20*n,"stone":10,"shards":{},"item":"","tier":0,"dog":""}
		if n==90:
			expected.shards[p.state.focus]=10
			expected.shards.vang=int(expected.shards.get("vang",0))+15
		ck(got.ok and got.reward==expected,"canonical first clear existing formula M%d"%n)
		before_stage.claimed=n
		before_stage.rice+=expected.rice
		before_stage.stone+=10
		for id:String in expected.shards: before_stage.shards[id]=int(before_stage.shards.get(id,0))+int(expected.shards[id])
		ck(p.state==before_stage,"no other state changes (dogs, slots, gear, meal, etc.)")
		ck(b.supply_receipt_consumed() and b.restoration_finished() and b.result()==result,"consumed proof preserves actual terminal analysis")
		ck(not p.claim_stage(n,b).ok and not p.replay_reward(n,b).ok and p.state==before_stage,"duplicate and replay of first receipt rejected")
		ck(store.save_state(world)==OK and SaveStore.new(work).load_state().player==p.state,"actual cold v5 receipt")
		source_hashes.append(FileAccess.get_sha256(work.path_join(SaveStore.MAIN)))
	ck(source_hashes.size()==4 and p.state.claimed==90 and p.max_open_stage()==90,"new finite frontier")
	var ep:=p.unseen_epilogues()
	ck(ep.size()==1 and ep[0].id=="bua-com-chung" and ep[0].stage==90,"canonical M90 story pending once")
	p.see("epilogue:bua-com-chung")
	ck(p.unseen_epilogues().is_empty(),"story acknowledges independently of reward")
	var rec:=p.refresh_day()
	var before_replay:=p.state.duplicate(true)
	ck(not p.replay_reward(90).ok and p.state==before_replay,"no proof cannot pay new replay")
	var replay:=fight(p,90)
	if not ck(replay!=null and replay.outcome=="won","new genuine replay"):return
	var payout:=p.replay_reward(90,replay)
	ck(payout.ok and payout.reward=={"rice":570,"stone":3},"exact replay economics")
	ck(p.state.rice==int(before_replay.rice)+570 and p.state.stone==int(before_replay.stone)+3 and rec.replays==int(before_replay.days.back().replays)+1,"only one replay share")
	var paid:=p.state.duplicate(true)
	ck(not p.replay_reward(90,replay).ok and p.state==paid,"same fresh replay not reusable")
	rec.replays=10
	var capped:=fight(p,90)
	ck(capped!=null and capped.outcome=="won","actual cap terminal proof")
	var prev:=p.state.duplicate(true)
	ck(p.replay_reward(90,capped).reason=="cap" and capped.supply_receipt_consumed() and p.state==prev,"cap consumes attempt, no payout")
	rec.replays=0
	ck(not p.replay_reward(90,capped).ok and rec.replays==0,"already capped proof cannot pay later")
	ck(FileAccess.get_sha256(original)==source_sha,"original fixture never mutated")
	ck(store.save_state(world)==OK and SaveStore.new(work).load_state().player==p.state,"new v5 replay and seen flags survive cold open")
	var hint:=LossHint.new(Progression.stage_for_battle(87),FROZEN_FORMATION,p.restoration_squad(87,p.state.team),Progression.foe_pm(87),[{"dog":"vang"}])
	for item:Dictionary in hint._queue:
		ck(not item.has("dog") and DogBattle.check(Progression.stage_for_battle(87),item.cells,item.squad,Progression.foe_pm(87))=="","supply hint only legal same-power formations")

func _initialize() -> void:
	run()
	print("%s C15 canonical progression: %d/%d"%["PASS" if fails==0 else "FAIL",checks-fails,checks])
	quit(1 if fails else 0)
