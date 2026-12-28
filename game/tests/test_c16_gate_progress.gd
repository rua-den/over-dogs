extends SceneTree
## Actual canonical M91 settlement and earned old M90 save, not a mock result.
const FIX:="res://tests/fixtures/c16-pilot"
const FORM:Array[int]=[22,16,18,25,29]
const DAY:="2026-12-27"
var count:=0
var fails:=0
var today:Variant=DAY

func ck(ok:bool,label:String)->bool:
	count+=1
	if not ok:
		fails+=1
		printerr("FAIL C16 progression ",label)
	return ok

func actual(p:Player,ids:Array=[])->DogBattle:
	var roster:Array=p.state.team if ids.is_empty() else ids
	var form:Array[int]=[]
	form.assign(FORM.slice(0,roster.size()))
	var b:=DogBattle.create(Progression.stage_for_battle(91),form,p.restoration_squad(91,roster),Progression.foe_pm(91))
	if b!=null: b.run()
	return b

func run()->void:
	ck(GameData.validate().is_empty() and GameData.stage_count()==91 and GameData.stage(92).is_empty(),"validated singleton")
	ck(Progression.foe_pm(91)==6631 and GameData.DOG_IDS.size()==13,"same scale and roster")
	var original:=FIX.path_join("0/unread.json")
	var original_hash:=FileAccess.get_sha256(original)
	var read_hash:=FileAccess.get_sha256(FIX.path_join("0/save.json"))
	ck(original_hash=="d3a4ad854301115bade3119c772768c663d0bff5fdcf47b282ffd795efc2d5cb" and read_hash=="75f16bd9b440c438e7f563f1d9e48542b3198615552620512e4e78df0868b3d4","immutable genuinely earned unread/read M90 fixtures")
	var scratch:=OS.get_user_data_dir().path_join("c16-native-proof-%d"%OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(scratch)
	ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(original),scratch.path_join(SaveStore.MAIN))==OK,"copy actual old unread save")
	var store:=SaveStore.new(scratch)
	var world:=store.load_state()
	var p:=Player.new(world.player,func()->Variant:return today)
	ck(store.last_load_status=="ok" and p.state.claimed==90 and world.version==5 and p.frontier_story_pending() and p.max_open_stage()==90,"actual unread M90 gate")
	ck(FileAccess.get_sha256(scratch.path_join(SaveStore.MAIN))==original_hash,"old save open no writes")
	var before:=p.state.duplicate(true)
	ck(p.frontier_reason()=="Đọc đoạn kết Bữa cơm chung để mở lối xóm tùy chọn.","canonical reason")
	var attempt:=actual(p)
	if not ck(attempt!=null and attempt.outcome=="won" and attempt.restoration_finished(),"real canonical terminal no-spend"):return
	ck(p.claim_stage(91,attempt).reason=="epilogue_pending" and not attempt.gate_receipt_consumed() and p.state==before,"unread cannot claim")
	p.see("epilogue:bua-com-chung")
	ck(p.max_open_stage()==91 and not p.frontier_story_pending(),"read allows optional M91")
	ck(store.save_state(world)==OK and SaveStore.new(scratch).load_state().player==p.state,"ack persisted")
	before=p.state.duplicate(true)
	var canonical:=Progression.stage_for_battle(91)
	var squad:=p.restoration_squad(91,p.state.team)
	var preview:=DogBattle.setup_view(canonical,FORM,squad,6631)
	ck(preview!=null and preview.outcome=="preview" and not preview.gate_launch_valid() and not preview.restoration_finished() and not preview.consume_gate_receipt(),"setup honest nonpayable")
	ck(not p.claim_stage(91,preview).ok and not p.claim_stage(91).ok and p.state==before,"no preview payout")
	var incomplete:=DogBattle.create(canonical,FORM,squad,6631)
	ck(incomplete.gate_launch_valid() and not incomplete.restoration_finished() and not p.claim_stage(91,incomplete).ok and p.state==before,"real nonterminal cannot pay")
	var foreign:=canonical.duplicate(true);foreign.name="noncanonical"
	var foreign_sim:=DogBattle.create(foreign,FORM,squad,6631);foreign_sim.run()
	foreign_sim.stage=canonical.duplicate(true)
	ck(not p.claim_stage(91,foreign_sim).ok and p.state==before,"detached then edited stage cannot pay")
	var forged:=actual(p)
	forged.reason="timeout"
	ck(not forged.restoration_finished() and not p.claim_stage(91,forged).ok and p.state==before,"mutated terminal summary rejected")
	var changed:=actual(p)
	changed.units[0].stat_damage+=1
	ck(not changed.restoration_finished() and not p.claim_stage(91,changed).ok and p.state==before,"edited result rejected")
	var b:=actual(p)
	if not ck(b!=null and b.outcome=="won" and b.restoration_finished() and p.restoration_attempt_matches(91,b),"genuine fresh terminal"):return
	ck(b.restoration_formation()==FORM and not b.supply_receipt_consumed() and not b.consume_supply_receipt(),"gate separate from supply token")
	var result:=b.result()
	var got:=p.claim_stage(91,b)
	ck(got.ok and got.reward=={"rice":1920,"stone":10,"shards":{},"item":"","tier":0,"dog":""},"exact first reward")
	before.claimed=91;before.rice+=1920;before.stone+=10
	ck(p.state==before and b.gate_receipt_consumed() and b.restoration_finished() and b.result()==result,"one immutable genuine first receipt")
	ck(not p.claim_stage(91,b).ok and not p.replay_reward(91,b).ok and p.state==before,"same proof duplicate no state changes")
	var ep:=p.unseen_epilogues()
	ck(ep.size()==1 and ep[0].id=="loi-xom-mo-lai" and ep[0].stage==91,"single optional closing story")
	ck(store.save_state(world)==OK and SaveStore.new(scratch).load_state().player==p.state,"first receipt cold v5")
	p.see("epilogue:loi-xom-mo-lai")
	ck(p.max_open_stage()==91 and p.unseen_epilogues().is_empty(),"no further mandatory chapter")
	var day:=p.refresh_day()
	before=p.state.duplicate(true)
	var replay:=actual(p)
	ck(replay!=null and replay.outcome=="won","real new replay")
	got=p.replay_reward(91,replay)
	ck(got.ok and got.reward=={"rice":576,"stone":3} and replay.gate_receipt_consumed(),"canonical replay share")
	before.rice+=576;before.stone+=3;before.days.back().replays+=1
	ck(p.state==before and not p.replay_reward(91,replay).ok and p.state==before,"replay once no extra progress or goods")
	day.replays=10
	var capped:=actual(p);before=p.state.duplicate(true)
	ck(p.replay_reward(91,capped).reason=="cap" and capped.gate_receipt_consumed() and p.state==before,"real capped replay consumed")
	day.replays=0
	ck(not p.replay_reward(91,capped).ok and day.replays==0,"cap proof cannot later pay")
	today=null
	var unclocked:=actual(p);before=p.state.duplicate(true)
	ck(p.replay_reward(91,unclocked).reason=="clock" and unclocked.gate_receipt_consumed() and p.state==before,"real no-clock replay consumed")
	today=DAY
	ck(not p.replay_reward(91,unclocked).ok and p.state==before,"clock proof cannot later pay")
	var one:Array=[p.state.team[0]]
	var loss:=actual(p,one)
	if ck(loss!=null and loss.outcome=="lost" and loss.restoration_finished(),"real no-spend subset loss"):
		ck(not p.replay_reward(91,loss).ok and not loss.gate_receipt_consumed() and p.state==before,"loss never pays")
		ck(loss.consume_gate_receipt() and loss.gate_receipt_consumed() and not loss.consume_gate_receipt(),"host loss attempt once")
	ck(store.save_state(world)==OK and SaveStore.new(scratch).load_state().player==p.state,"cold replay/closing state exact")
	ck(FileAccess.get_sha256(original)==original_hash and FileAccess.get_sha256(FIX.path_join("0/save.json"))==read_hash,"both old genuine fixtures unchanged")

func _initialize()->void:
	run()
	print("%s C16 canonical progression: %d/%d"%["PASS" if fails==0 else "FAIL",count-fails,count])
	quit(1 if fails else 0)
